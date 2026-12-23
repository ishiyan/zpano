import { Bar } from '../../../entities/bar.js';
import { BarComponent, DefaultBarComponent, barComponentValue } from '../../../entities/bar-component.js';
import { Quote } from '../../../entities/quote.js';
import { QuoteComponent, DefaultQuoteComponent, quoteComponentValue } from '../../../entities/quote-component.js';
import { Scalar } from '../../../entities/scalar.js';
import { Trade } from '../../../entities/trade.js';
import { TradeComponent, DefaultTradeComponent, tradeComponentValue } from '../../../entities/trade-component.js';
import { buildMetadata } from '../../core/build-metadata.js';
import { Indicator } from '../../core/indicator.js';
import { IndicatorIdentifier } from '../../core/indicator-identifier.js';
import { IndicatorMetadata } from '../../core/indicator-metadata.js';
import { IndicatorOutput } from '../../core/indicator-output.js';
import { Heatmap } from '../../core/outputs/heatmap.js';
import { defaultParams, SwamiRelativeStrengthIndexParams, swamiRelativeStrengthIndexMnemonic } from './params.js';

const allowedParameters = new Set([
    'variant', 'minPeriod', 'maxPeriod', 'alpha', 'contrast', 'shortestCyclePeriod', 'longestCyclePeriod',
    'barComponent', 'quoteComponent', 'tradeComponent',
]);

interface Bin {
    netChange: number;
    absoluteChange: number;
    ratio: number;
    value: number;
    previousValue: number;
}

function emptyBin(): Bin {
    return { netChange: 0, absoluteChange: 0, ratio: 0, value: 0, previousValue: 0 };
}

class Roofing {
    readonly gain: number;
    readonly pole: number;
    readonly c1: number;
    readonly c2: number;
    readonly c3: number;
    readonly history: Float64Array;
    highpass1 = 0;
    highpass2 = 0;
    filtered1 = 0;
    filtered2 = 0;

    constructor(shortest: number, longest: number, maximum: number) {
        const angle = Math.SQRT2 * Math.PI / longest;
        if (!(angle > 0 && angle < Math.PI)) {
            throw new Error('high-pass angle must be strictly between zero and pi');
        }
        const tangent = Math.tan(angle / 2);
        const highpassAlpha = 2 * tangent / (1 + tangent);
        this.gain = 1 - highpassAlpha / 2;
        this.pole = 1 - highpassAlpha;
        const smootherAngle = Math.SQRT2 * Math.PI / shortest;
        const decay = Math.exp(-smootherAngle);
        this.c2 = 2 * decay * Math.cos(smootherAngle);
        this.c3 = -decay * decay;
        this.c1 = 1 - this.c2 - this.c3;
        if (!(Math.abs(this.pole) < 1 && decay > 0 && decay < 1 && this.c1 > 0)) {
            throw new Error('cycle periods must yield stable roofing coefficients');
        }
        this.history = new Float64Array(maximum);
    }

    reset(): void {
        this.highpass1 = this.highpass2 = this.filtered1 = this.filtered2 = 0;
        this.history.fill(0);
    }
}

/** Streams a classic or roofed RSI bank over an inclusive range of periods. */
export class SwamiRelativeStrengthIndex implements Indicator {
    private readonly params: SwamiRelativeStrengthIndexParams & ReturnType<typeof defaultParams> & { minPeriod: number };
    private readonly mnemonic: string;
    private readonly barFunc: (sample: Bar) => number;
    private readonly quoteFunc: (sample: Quote) => number;
    private readonly tradeFunc: (sample: Trade) => number;
    private readonly complement: number;
    private readonly roof?: Roofing;
    private bins: Bin[];
    private nextBins: Bin[];
    private count = 0;
    private price1 = 0;
    private price2 = 0;

    public constructor(params: SwamiRelativeStrengthIndexParams = {}) {
        if (params === null || typeof params !== 'object' || Array.isArray(params)) {
            throw new Error('params must be an object');
        }
        for (const [key, value] of Object.entries(params)) {
            if (!allowedParameters.has(key) || value === null) {
                throw new Error(`invalid SWARSI parameter '${key}'`);
            }
        }
        const defaults = defaultParams();
        const {
            variant = defaults.variant, maxPeriod = defaults.maxPeriod, alpha = defaults.alpha, contrast = defaults.contrast,
            shortestCyclePeriod = defaults.shortestCyclePeriod, longestCyclePeriod = defaults.longestCyclePeriod,
            barComponent = DefaultBarComponent, quoteComponent = DefaultQuoteComponent, tradeComponent = DefaultTradeComponent,
        } = params;
        if (variant !== 'classic_2012' && variant !== 'roofed_2013') {
            throw new Error('unknown SWARSI variant');
        }
        const classic = variant === 'classic_2012';
        const minPeriod = params.minPeriod ?? (classic ? 12 : 5);
        if (!Number.isSafeInteger(minPeriod) || !Number.isSafeInteger(maxPeriod) ||
            minPeriod < 1 || maxPeriod < minPeriod || maxPeriod > Number.MAX_SAFE_INTEGER - 5) {
            throw new Error('require integer periods maxPeriod >= minPeriod >= 1');
        }
        if (!(alpha > 0 && alpha <= 1) || !Number.isFinite(alpha) ||
            !Number.isFinite(contrast) || contrast < 0) {
            throw new Error('require alpha in (0, 1] and finite contrast >= 0');
        }
        if (!Number.isFinite(shortestCyclePeriod) || !Number.isFinite(longestCyclePeriod) ||
            shortestCyclePeriod < 2 || longestCyclePeriod <= shortestCyclePeriod) {
            throw new Error('require finite longestCyclePeriod > shortestCyclePeriod >= 2');
        }
        if (classic && (shortestCyclePeriod !== 10 || longestCyclePeriod !== 48)) {
            throw new Error('cycle periods do not configure classic_2012');
        }
        if (!classic && (alpha !== 0.33 || contrast !== 4)) {
            throw new Error('alpha and contrast do not configure roofed_2013');
        }
        for (const [component, choices] of [
            [barComponent, BarComponent], [quoteComponent, QuoteComponent], [tradeComponent, TradeComponent],
        ] as const) {
            if (!Number.isInteger(component) || !Object.hasOwn(choices, component)) {
                throw new Error('invalid SWARSI input component');
            }
        }

        this.params = { minPeriod, maxPeriod, variant, alpha, contrast, shortestCyclePeriod, longestCyclePeriod,
            barComponent: params.barComponent, quoteComponent: params.quoteComponent, tradeComponent: params.tradeComponent };
        this.mnemonic = swamiRelativeStrengthIndexMnemonic(this.params);
        this.barFunc = barComponentValue(barComponent);
        this.quoteFunc = quoteComponentValue(quoteComponent);
        this.tradeFunc = tradeComponentValue(tradeComponent);
        this.complement = alpha === 0.33 ? 0.67 : 1 - alpha;
        if (!classic) {
            this.roof = new Roofing(shortestCyclePeriod, longestCyclePeriod, maxPeriod);
        }
        const width = maxPeriod - minPeriod + 1;
        this.bins = Array.from({ length: width }, emptyBin);
        this.nextBins = Array.from({ length: width }, emptyBin);
    }

    /** Return the resolved configuration. */
    public get parameters(): Readonly<typeof this.params> { return { ...this.params }; }

    /** Count the accepted samples preceding the first full column. */
    public get warmupBars(): number { return this.params.maxPeriod + (this.roof === undefined ? 0 : 4); }

    /** Count the accepted samples since reset. */
    public get samplesSeen(): number { return this.count; }

    public isPrimed(): boolean { return this.count > this.warmupBars; }

    /** Clear sample history and restore the zero-seeded recurrences. */
    public reset(): void {
        this.count = this.price1 = this.price2 = 0;
        for (let i = 0; i < this.bins.length; i++) {
            this.bins[i] = emptyBin();
            this.nextBins[i] = emptyBin();
        }
        this.roof?.reset();
    }

    public metadata(): IndicatorMetadata {
        const description = `Swami Relative Strength Index (SWARSI) ${this.mnemonic}`;
        return buildMetadata(IndicatorIdentifier.SwamiRelativeStrengthIndex, this.mnemonic, description, [
            { mnemonic: this.mnemonic, description },
        ]);
    }

    private updateClassic(price: number): void {
        if (this.count === 0) {
            return;
        }
        const difference = price - this.price1;
        for (let index = 0; index < this.bins.length; index++) {
            const state = this.bins[index];
            const weight = 1 / (this.params.minPeriod + index);
            const netChange = state.netChange + weight * (difference - state.netChange);
            const absoluteChange = state.absoluteChange + weight * (Math.abs(difference) - state.absoluteChange);
            const ratio = absoluteChange !== 0 ? netChange / absoluteChange : 0;
            const value = this.params.alpha * (this.params.contrast * ratio + 1) / 2 + this.complement * state.value;
            if (!Number.isFinite(netChange) || !Number.isFinite(absoluteChange) || !Number.isFinite(value)) {
                throw new Error('SWARSI arithmetic overflowed');
            }
            const nextState = this.nextBins[index];
            nextState.netChange = netChange;
            nextState.absoluteChange = absoluteChange;
            nextState.value = Math.min(1, Math.max(0, value));
        }
    }

    private updateRoofed(price: number, roof: Roofing): void {
        if (this.count < 2) {
            return;
        }
        const difference = price - 2 * this.price1 + this.price2;
        const highpass = roof.gain * roof.gain * difference +
            2 * roof.pole * roof.highpass1 - roof.pole * roof.pole * roof.highpass2;
        const filtered = roof.c1 * (highpass + roof.highpass1) / 2 +
            roof.c2 * roof.filtered1 + roof.c3 * roof.filtered2;
        if (!Number.isFinite(highpass) || !Number.isFinite(filtered)) {
            throw new Error('SWARSI arithmetic overflowed');
        }

        // Each longer window extends the same newest-first sums by one change.
        let gains = 0;
        let losses = 0;
        let newer = filtered;
        const available = Math.min(this.count - 2, roof.history.length);
        for (let i = 0; i < available; i++) {
            const older = roof.history[i];
            if (newer > older) {
                gains += newer - older;
            } else if (newer < older) {
                losses += older - newer;
            }
            newer = older;
            const period = i + 1;
            if (period < this.params.minPeriod) {
                continue;
            }
            const index = period - this.params.minPeriod;
            const state = this.bins[index];
            const changeSum = gains + losses;
            const ratio = changeSum !== 0 ? gains / changeSum : state.ratio;
            const value = roof.c1 * (ratio + state.ratio) / 2 +
                roof.c2 * state.value + roof.c3 * state.previousValue;
            if (!Number.isFinite(changeSum) || !Number.isFinite(value)) {
                throw new Error('SWARSI arithmetic overflowed');
            }
            const nextState = this.nextBins[index];
            nextState.ratio = ratio;
            nextState.previousValue = state.value;
            nextState.value = Math.min(1, Math.max(0, value));
        }

        roof.history.copyWithin(1, 0, Math.min(available, roof.history.length - 1));
        roof.history[0] = filtered;
        roof.highpass2 = roof.highpass1;
        roof.highpass1 = highpass;
        roof.filtered2 = roof.filtered1;
        roof.filtered1 = filtered;
    }

    /** Consume a scalar price and return its heatmap column. */
    public update(sample: number, time: Date = new Date(0)): Heatmap {
        const { minPeriod, maxPeriod } = this.params;
        if (Number.isNaN(sample)) {
            return Heatmap.newEmptyHeatmap(time, minPeriod, maxPeriod, 1);
        }
        if (!Number.isFinite(sample)) {
            throw new Error('price must be finite or NaN');
        }
        if (this.roof === undefined) {
            this.updateClassic(sample);
        } else {
            this.updateRoofed(sample, this.roof);
        }
        const previousBins = this.bins;
        this.bins = this.nextBins;
        this.nextBins = previousBins;
        this.price2 = this.price1;
        this.price1 = sample;
        this.count++;

        if (!this.isPrimed()) {
            return Heatmap.newEmptyHeatmap(time, minPeriod, maxPeriod, 1);
        }
        const values = this.bins.map(state => state.value);
        let valueMin = values[0];
        let valueMax = valueMin;
        for (const value of values) {
            valueMin = Math.min(valueMin, value);
            valueMax = Math.max(valueMax, value);
        }
        return Heatmap.newHeatmap(time, minPeriod, maxPeriod, 1, valueMin, valueMax, values);
    }

    public updateScalar(sample: Scalar): IndicatorOutput { return [this.update(sample.value, sample.time)]; }

    public updateBar(sample: Bar): IndicatorOutput { return [this.update(this.barFunc(sample), sample.time)]; }

    public updateQuote(sample: Quote): IndicatorOutput { return [this.update(this.quoteFunc(sample), sample.time)]; }

    public updateTrade(sample: Trade): IndicatorOutput { return [this.update(this.tradeFunc(sample), sample.time)]; }
}
