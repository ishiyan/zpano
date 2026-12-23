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
import { RoofFilter } from '../roof-filter.js';
import { defaultParams, SwamiStochasticParams, swamiStochasticMnemonic } from './params.js';

const allowedParameters = new Set([
    'variant', 'minPeriod', 'maxPeriod', 'rangeAlpha', 'outputAlpha', 'shortestCyclePeriod', 'longestCyclePeriod',
    'barComponent', 'quoteComponent', 'tradeComponent',
]);

interface Bin {
    numerator: number;
    denominator: number;
    ratio: number;
    value: number;
    previousValue: number;
}

function emptyBin(): Bin {
    return { numerator: 0, denominator: 0, ratio: 0, value: 0, previousValue: 0 };
}

/** Streams a classic or roofed stochastic bank over an inclusive range of periods. */
export class SwamiStochastic implements Indicator {
    private readonly params: SwamiStochasticParams & ReturnType<typeof defaultParams> & { minPeriod: number };
    private readonly mnemonic: string;
    private readonly barFunc: (sample: Bar) => number;
    private readonly quoteFunc: (sample: Quote) => number;
    private readonly tradeFunc: (sample: Trade) => number;
    private readonly history: Float64Array;
    private readonly roof?: RoofFilter;
    private bins: Bin[];
    private nextBins: Bin[];
    private count = 0;

    public constructor(params: SwamiStochasticParams = {}) {
        if (params === null || typeof params !== 'object' || Array.isArray(params)) {
            throw new Error('params must be an object');
        }
        for (const [key, value] of Object.entries(params)) {
            if (!allowedParameters.has(key) || value === null) {
                throw new Error(`invalid SWASTO parameter '${key}'`);
            }
        }
        const defaults = defaultParams();
        const {
            variant = defaults.variant, maxPeriod = defaults.maxPeriod, rangeAlpha = defaults.rangeAlpha, outputAlpha = defaults.outputAlpha,
            shortestCyclePeriod = defaults.shortestCyclePeriod, longestCyclePeriod = defaults.longestCyclePeriod,
            barComponent = DefaultBarComponent, quoteComponent = DefaultQuoteComponent, tradeComponent = DefaultTradeComponent,
        } = params;
        if (variant !== 'classic_2012' && variant !== 'roofed_2013') {
            throw new Error('unknown SWASTO variant');
        }
        const classic = variant === 'classic_2012';
        const minPeriod = params.minPeriod ?? (classic ? 6 : 5);
        if (!Number.isSafeInteger(minPeriod) || !Number.isSafeInteger(maxPeriod) ||
            minPeriod < 2 || maxPeriod < minPeriod || maxPeriod > Number.MAX_SAFE_INTEGER - 5) {
            throw new Error('require integer periods maxPeriod >= minPeriod >= 2');
        }
        if (!Number.isFinite(rangeAlpha) || !Number.isFinite(outputAlpha) ||
            !(rangeAlpha > 0 && rangeAlpha <= 1 && outputAlpha > 0 && outputAlpha <= 1)) {
            throw new Error('rangeAlpha and outputAlpha must be in (0, 1]');
        }
        if (!Number.isFinite(shortestCyclePeriod) || !Number.isFinite(longestCyclePeriod) ||
            shortestCyclePeriod < 2 || longestCyclePeriod <= shortestCyclePeriod) {
            throw new Error('require finite longestCyclePeriod > shortestCyclePeriod >= 2');
        }
        if (classic && (shortestCyclePeriod !== 10 || longestCyclePeriod !== 48)) {
            throw new Error('cycle periods do not configure classic_2012');
        }
        if (!classic && (rangeAlpha !== 0.5 || outputAlpha !== 0.2)) {
            throw new Error('EMA weights do not configure roofed_2013');
        }
        for (const [component, choices] of [
            [barComponent, BarComponent], [quoteComponent, QuoteComponent], [tradeComponent, TradeComponent],
        ] as const) {
            if (!Number.isInteger(component) || !Object.hasOwn(choices, component)) {
                throw new Error('invalid SWASTO input component');
            }
        }

        this.params = { minPeriod, maxPeriod, variant, rangeAlpha, outputAlpha, shortestCyclePeriod, longestCyclePeriod,
            barComponent: params.barComponent, quoteComponent: params.quoteComponent, tradeComponent: params.tradeComponent };
        this.mnemonic = swamiStochasticMnemonic(this.params);
        this.barFunc = barComponentValue(barComponent);
        this.quoteFunc = quoteComponentValue(quoteComponent);
        this.tradeFunc = tradeComponentValue(tradeComponent);
        this.history = new Float64Array(maxPeriod - 1);
        if (!classic) {
            this.roof = new RoofFilter(longestCyclePeriod, shortestCyclePeriod, true);
        }
        const width = maxPeriod - minPeriod + 1;
        this.bins = Array.from({ length: width }, emptyBin);
        this.nextBins = Array.from({ length: width }, emptyBin);
    }

    /** Return the resolved configuration. */
    public get parameters(): Readonly<typeof this.params> { return { ...this.params }; }

    /** Count the accepted samples preceding the first full column. */
    public get warmupBars(): number { return this.params.maxPeriod + (this.roof === undefined ? -1 : 3); }

    /** Count the accepted samples since reset. */
    public get samplesSeen(): number { return this.count; }

    public isPrimed(): boolean { return this.count > this.warmupBars; }

    /** Clear sample history and restore the zero-seeded recurrences. */
    public reset(): void {
        this.count = 0;
        this.history.fill(0);
        for (let i = 0; i < this.bins.length; i++) {
            this.bins[i] = emptyBin();
            this.nextBins[i] = emptyBin();
        }
        this.roof?.reset();
    }

    public metadata(): IndicatorMetadata {
        const description = `Swami Stochastic (SWASTO) ${this.mnemonic}`;
        return buildMetadata(IndicatorIdentifier.SwamiStochastic, this.mnemonic, description, [
            { mnemonic: this.mnemonic, description },
        ]);
    }

    private updateClassic(state: Bin, nextState: Bin, distance: number, span: number): void {
        const { rangeAlpha, outputAlpha } = this.params;
        const numerator = rangeAlpha * distance + (1 - rangeAlpha) * state.numerator;
        const denominator = rangeAlpha * span + (1 - rangeAlpha) * state.denominator;
        const value = denominator !== 0
            ? outputAlpha * (numerator / denominator) + (1 - outputAlpha) * state.value
            : state.value;
        if (!Number.isFinite(numerator) || !Number.isFinite(denominator) || !Number.isFinite(value)) {
            throw new Error('SWASTO arithmetic overflowed');
        }
        nextState.numerator = numerator;
        nextState.denominator = denominator;
        nextState.value = value;
    }

    private updateBank(current: number, historyCount: number): void {
        // Extending the window by one observation gives the extrema for the next period.
        let high = current;
        let low = current;
        const available = Math.min(historyCount, this.history.length);
        for (let i = 0; i < available; i++) {
            const older = this.history[i];
            high = Math.max(high, older);
            low = Math.min(low, older);
            const period = i + 2;
            if (period < this.params.minPeriod) {
                continue;
            }
            const index = period - this.params.minPeriod;
            const state = this.bins[index];
            const nextState = this.nextBins[index];
            const distance = current - low;
            const span = high - low;
            if (!Number.isFinite(distance) || !Number.isFinite(span)) {
                throw new Error('SWASTO arithmetic overflowed');
            }
            if (this.roof === undefined) {
                this.updateClassic(state, nextState, distance, span);
                continue;
            }
            const ratio = span !== 0 ? distance / span : 0.5;
            const value = this.roof.smooth(ratio, state.ratio, state.value, state.previousValue);
            if (!Number.isFinite(value)) {
                throw new Error('SWASTO arithmetic overflowed');
            }
            nextState.ratio = ratio;
            nextState.previousValue = state.value;
            nextState.value = Math.min(1, Math.max(0, value));
        }
        this.history.copyWithin(1, 0, Math.min(available, this.history.length - 1));
        this.history[0] = current;
        const previousBins = this.bins;
        this.bins = this.nextBins;
        this.nextBins = previousBins;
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
            this.updateBank(sample, this.count);
        } else if (this.count < 2) {
            this.roof.commit(sample, 0, 0);
        } else {
            const { high, filtered } = this.roof.candidate(sample);
            this.updateBank(filtered, this.count - 2);
            this.roof.commit(sample, high, filtered);
        }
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
