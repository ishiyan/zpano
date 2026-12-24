import { Bar } from '../../../entities/bar.js';
import { BarComponent, barComponentValue } from '../../../entities/bar-component.js';
import { Quote } from '../../../entities/quote.js';
import { DefaultQuoteComponent, QuoteComponent, quoteComponentValue } from '../../../entities/quote-component.js';
import { Scalar } from '../../../entities/scalar.js';
import { Trade } from '../../../entities/trade.js';
import { DefaultTradeComponent, TradeComponent, tradeComponentValue } from '../../../entities/trade-component.js';
import { buildMetadata } from '../../core/build-metadata.js';
import { Indicator } from '../../core/indicator.js';
import { IndicatorIdentifier } from '../../core/indicator-identifier.js';
import { IndicatorMetadata } from '../../core/indicator-metadata.js';
import { IndicatorOutput } from '../../core/indicator-output.js';
import { Heatmap } from '../../core/outputs/heatmap.js';
import { SwamiMarketModeParams, defaultParams, swamiMarketModeMnemonic } from './params.js';

const allowedParameters = new Set([
    'minPeriod', 'maxPeriod', 'delta', 'fraction', 'peakAverageLength',
    'barComponent', 'quoteComponent', 'tradeComponent',
]);

/** One owned column and its diagnostics in ascending period order. */
export interface SwamiMarketModeResult {
    readonly heatmap: Heatmap;
    readonly mean: number[];
    readonly upper: number[];
    readonly lower: number[];
}

/** Sum newest to oldest, preserving the reference's rounding order. */
function windowAverage(history: Float64Array, newest: number): number {
    let sum = 0;
    for (let i = newest; i >= 0; i--) {
        sum += history[i];
    }
    for (let i = history.length - 1; i > newest; i--) {
        sum += history[i];
    }
    return sum / history.length;
}

class PeriodState {
    private readonly alpha: number;
    private readonly gain: number;
    private readonly feedback: number;
    private bandPassPrevious = 0;
    private bandPassOlder = 0;
    private peak = 0;
    private valley = 0;
    public readonly bandPassHistory: Float64Array;
    public readonly peakHistory: Float64Array;
    public readonly valleyHistory: Float64Array;

    public constructor(period: number, delta: number, peakAverageLength: number) {
        const beta = Math.cos(2 * Math.PI / period);
        const gamma = 1 / Math.cos(4 * Math.PI * delta / period);
        const alpha = gamma - Math.sqrt(gamma * gamma - 1);
        if (!(alpha > 0 && alpha < 1)) {
            throw new Error('delta must yield representably stable band-pass poles');
        }
        this.alpha = alpha;
        this.gain = 0.5 * (1 - alpha);
        this.feedback = beta * (1 + alpha);
        this.bandPassHistory = new Float64Array(2 * period);
        this.peakHistory = new Float64Array(peakAverageLength);
        this.valleyHistory = new Float64Array(peakAverageLength);
    }

    public reset(): void {
        // Fresh observations overwrite every window element before publication.
        this.bandPassPrevious = this.bandPassOlder = this.peak = this.valley = 0;
    }

    public update(difference: number, filteredIndex: number, extremumIndex: number): void {
        const previous = this.bandPassPrevious;
        const older = this.bandPassOlder;
        const bandPass = this.gain * difference + this.feedback * previous - this.alpha * older;
        // Today's value confirms yesterday's strict extremum.
        if (previous > bandPass && previous > older) {
            this.peak = previous;
        }
        if (previous < bandPass && previous < older) {
            this.valley = previous;
        }
        this.bandPassOlder = previous;
        this.bandPassPrevious = bandPass;
        this.bandPassHistory[filteredIndex % this.bandPassHistory.length] = bandPass;
        this.peakHistory[extremumIndex] = this.peak;
        this.valleyHistory[extremumIndex] = this.valley;
    }
}

/** Streams the market regime for each period in an inclusive bank. */
export class SwamiMarketMode implements Indicator {
    private readonly params: SwamiMarketModeParams & ReturnType<typeof defaultParams>;
    private readonly mnemonic: string;
    private readonly barFunc: (sample: Bar) => number;
    private readonly quoteFunc: (sample: Quote) => number;
    private readonly tradeFunc: (sample: Trade) => number;
    private readonly periods: PeriodState[];
    private pricePrevious = 0;
    private priceOlder = 0;
    private count = 0;

    public constructor(params: SwamiMarketModeParams = {}) {
        if (params === null || typeof params !== 'object' || Array.isArray(params)) {
            throw new Error('SWAMAM parameters must be an object');
        }
        for (const [key, value] of Object.entries(params)) {
            if (!allowedParameters.has(key) || value === null) {
                throw new Error(`invalid SWAMAM parameter '${key}'`);
            }
        }
        const defaults = defaultParams();
        const {
            minPeriod = defaults.minPeriod, maxPeriod = defaults.maxPeriod,
            delta = defaults.delta, fraction = defaults.fraction, peakAverageLength = defaults.peakAverageLength,
            barComponent = BarComponent.Median, quoteComponent = DefaultQuoteComponent, tradeComponent = DefaultTradeComponent,
        } = params;
        if (!Number.isSafeInteger(minPeriod) || !Number.isSafeInteger(maxPeriod) || minPeriod < 3 || maxPeriod < minPeriod) {
            throw new Error('require integer periods maxPeriod >= minPeriod >= 3');
        }
        if (!Number.isSafeInteger(peakAverageLength) || peakAverageLength < 1) {
            throw new Error('peakAverageLength must be a positive integer');
        }
        if (Math.max(2 * maxPeriod, peakAverageLength) > Number.MAX_SAFE_INTEGER - 2) {
            throw new Error('SWAMAM history is too large');
        }
        if (!Number.isFinite(delta) || !(delta > 0 && delta < minPeriod / 8)) {
            throw new Error('delta must satisfy 0 < delta < minPeriod/8');
        }
        if (!Number.isFinite(fraction) || fraction <= 0) {
            throw new Error('fraction must be finite and positive');
        }
        for (const [component, choices] of [
            [barComponent, BarComponent], [quoteComponent, QuoteComponent], [tradeComponent, TradeComponent],
        ] as const) {
            if (!Number.isInteger(component) || !Object.hasOwn(choices, component)) {
                throw new Error('invalid SWAMAM input component');
            }
        }
        this.params = { ...params, minPeriod, maxPeriod, delta, fraction, peakAverageLength };
        this.mnemonic = swamiMarketModeMnemonic(this.params);
        this.barFunc = barComponentValue(barComponent);
        this.quoteFunc = quoteComponentValue(quoteComponent);
        this.tradeFunc = tradeComponentValue(tradeComponent);
        this.periods = Array.from({ length: maxPeriod - minPeriod + 1 },
            (_, i) => new PeriodState(minPeriod + i, delta, peakAverageLength));
    }

    /** Return the configuration. */
    public get parameters(): Readonly<typeof this.params> { return { ...this.params }; }

    /** Count the accepted samples preceding the first full column. */
    public get warmupBars(): number {
        return Math.max(2 * this.params.maxPeriod, this.params.peakAverageLength) + 1;
    }

    /** Count the accepted samples since reset. */
    public get samplesSeen(): number { return this.count; }

    public isPrimed(): boolean { return this.count > this.warmupBars; }

    /** Restore the input history and recursive seeds. */
    public reset(): void {
        this.count = this.pricePrevious = this.priceOlder = 0;
        for (const period of this.periods) {
            period.reset();
        }
    }

    public metadata(): IndicatorMetadata {
        const description = `Swami Market Mode (SWAMAM) ${this.mnemonic}`;
        return buildMetadata(IndicatorIdentifier.SwamiMarketMode, this.mnemonic, description, [
            { mnemonic: this.mnemonic, description },
        ]);
    }

    private emptyResult(time: Date): SwamiMarketModeResult {
        const { minPeriod, maxPeriod } = this.params;
        return { heatmap: Heatmap.newEmptyHeatmap(time, minPeriod, maxPeriod, 1), mean: [], upper: [], lower: [] };
    }

    /** Consume one sample and return the heatmap and its diagnostics. */
    public update(sample: number, time: Date = new Date(0)): SwamiMarketModeResult {
        if (Number.isNaN(sample)) {
            return this.emptyResult(time);
        }
        if (!Number.isFinite(sample)) {
            throw new Error('price must be finite or NaN');
        }

        const { minPeriod, maxPeriod, fraction, peakAverageLength } = this.params;
        const filteredIndex = this.count - 2;
        const extremumIndex = filteredIndex % peakAverageLength;
        if (filteredIndex >= 0) {
            const difference = sample - this.priceOlder;
            for (const period of this.periods) {
                period.update(difference, filteredIndex, extremumIndex);
            }
        }
        this.priceOlder = this.pricePrevious;
        this.pricePrevious = sample;
        this.count++;
        if (!this.isPrimed()) {
            return this.emptyResult(time);
        }

        const values: number[] = [], means: number[] = [], uppers: number[] = [], lowers: number[] = [];
        let valueMin = 1;
        let valueMax = 0;
        for (const period of this.periods) {
            const mean = windowAverage(period.bandPassHistory, filteredIndex % period.bandPassHistory.length);
            const upper = fraction * windowAverage(period.peakHistory, extremumIndex);
            const lower = fraction * windowAverage(period.valleyHistory, extremumIndex);
            const value = mean > upper ? 1 : mean < lower ? 0 : 0.5;
            values.push(value);
            means.push(mean);
            uppers.push(upper);
            lowers.push(lower);
            valueMin = Math.min(valueMin, value);
            valueMax = Math.max(valueMax, value);
        }
        const heatmap = Heatmap.newHeatmap(time, minPeriod, maxPeriod, 1, valueMin, valueMax, values);
        return { heatmap, mean: means, upper: uppers, lower: lowers };
    }

    public updateScalar(sample: Scalar): IndicatorOutput {
        return [this.update(sample.value, sample.time).heatmap];
    }

    public updateBar(sample: Bar): IndicatorOutput {
        return [this.update(this.barFunc(sample), sample.time).heatmap];
    }

    public updateQuote(sample: Quote): IndicatorOutput {
        return [this.update(this.quoteFunc(sample), sample.time).heatmap];
    }

    public updateTrade(sample: Trade): IndicatorOutput {
        return [this.update(this.tradeFunc(sample), sample.time).heatmap];
    }
}
