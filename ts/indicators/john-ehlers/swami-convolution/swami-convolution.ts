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
import { SwamiConvolutionParams, defaultParams, swamiConvolutionMnemonic } from './params.js';

const allowedParameters = new Set([
    'minPeriod', 'maxPeriod', 'shortestCyclePeriod', 'longestCyclePeriod',
    'barComponent', 'quoteComponent', 'tradeComponent',
]);

/** One owned column and its per-period diagnostics in ascending period order. */
export interface SwamiConvolutionResult {
    readonly heatmap: Heatmap;
    readonly correlation: number[];
    readonly strength: number[];
    readonly direction: number[];
}

/** Streams Ehlers' Listing 13-1 signed correlation heatmap. */
export class SwamiConvolution implements Indicator {
    /** Optional chart displacement from calculation time. */
    public static readonly displayOffsetBars = -4;

    private readonly params: SwamiConvolutionParams & ReturnType<typeof defaultParams>;
    private readonly mnemonic: string;
    private readonly barFunc: (sample: Bar) => number;
    private readonly quoteFunc: (sample: Quote) => number;
    private readonly tradeFunc: (sample: Trade) => number;
    private readonly roof: RoofFilter;
    private readonly history: Float64Array;
    private readonly correlation: number[];
    private count = 0;

    public constructor(params: SwamiConvolutionParams = {}) {
        if (params === null || typeof params !== 'object' || Array.isArray(params)) {
            throw new Error('SWACON parameters must be an object');
        }
        for (const [key, value] of Object.entries(params)) {
            if (!allowedParameters.has(key) || value === null) {
                throw new Error(`invalid SWACON parameter '${key}'`);
            }
        }
        const defaults = defaultParams();
        const {
            minPeriod = defaults.minPeriod, maxPeriod = defaults.maxPeriod,
            shortestCyclePeriod = defaults.shortestCyclePeriod, longestCyclePeriod = defaults.longestCyclePeriod,
            barComponent = DefaultBarComponent, quoteComponent = DefaultQuoteComponent, tradeComponent = DefaultTradeComponent,
        } = params;
        if (!Number.isSafeInteger(minPeriod) || !Number.isSafeInteger(maxPeriod) ||
            minPeriod < 3 || maxPeriod < minPeriod || maxPeriod > Number.MAX_SAFE_INTEGER - 2) {
            throw new Error('require integer periods maxPeriod >= minPeriod >= 3');
        }
        for (const [component, choices] of [
            [barComponent, BarComponent], [quoteComponent, QuoteComponent], [tradeComponent, TradeComponent],
        ] as const) {
            if (!Number.isInteger(component) || !Object.hasOwn(choices, component)) {
                throw new Error('invalid SWACON input component');
            }
        }

        this.params = { ...params, minPeriod, maxPeriod, shortestCyclePeriod, longestCyclePeriod };
        this.mnemonic = swamiConvolutionMnemonic(this.params);
        this.barFunc = barComponentValue(barComponent);
        this.quoteFunc = quoteComponentValue(quoteComponent);
        this.tradeFunc = tradeComponentValue(tradeComponent);
        this.roof = new RoofFilter(longestCyclePeriod, shortestCyclePeriod, true, 2.0);
        this.history = new Float64Array(maxPeriod);
        this.correlation = new Array<number>(maxPeriod - minPeriod + 1).fill(0);
    }

    /** Return the configuration. */
    public get parameters(): Readonly<typeof this.params> { return { ...this.params }; }

    /** Count the accepted samples preceding the first full column. */
    public get warmupBars(): number { return this.params.maxPeriod + 1; }

    /** Count the accepted samples since reset. */
    public get samplesSeen(): number { return this.count; }

    public isPrimed(): boolean { return this.count > this.warmupBars; }

    /** Restore zero-seeded filter and correlation histories. */
    public reset(): void {
        this.roof.reset();
        this.history.fill(0);
        this.correlation.fill(0);
        this.count = 0;
    }

    public metadata(): IndicatorMetadata {
        const description = `Swami Convolution (SWACON) ${this.mnemonic}`;
        return buildMetadata(IndicatorIdentifier.SwamiConvolution, this.mnemonic, description, [
            { mnemonic: this.mnemonic, description },
        ]);
    }

    private updateCorrelation(filtered: number): void {
        const history = this.history;
        const retained = Math.min(this.count - 2, history.length - 1);
        history.copyWithin(1, 0, retained);
        history[0] = filtered;

        const minimum = this.params.minPeriod;
        for (let period = minimum; period <= retained + 1; period++) {
            let sumX = 0;
            let sumY = 0;
            let sumXX = 0;
            let sumXY = 0;
            let sumYY = 0;
            for (let j = 0; j < period; j++) {
                const x = history[j];
                const y = history[period - 1 - j];
                sumX += x;
                sumY += y;
                sumXX += x * x;
                sumXY += x * y;
                sumYY += y * y;
            }
            const product = (period * sumXX - sumX * sumX) * (period * sumYY - sumY * sumY);
            // The listing retains the previous correlation for a degenerate window.
            if (product > 0) {
                this.correlation[period - minimum] = (period * sumXY - sumX * sumY) / Math.sqrt(product);
            }
        }
    }

    private emptyResult(time: Date): SwamiConvolutionResult {
        return {
            heatmap: Heatmap.newEmptyHeatmap(time, this.params.minPeriod, this.params.maxPeriod, 1),
            correlation: [],
            strength: [],
            direction: [],
        };
    }

    /** Consume a sample and return the heatmap and its diagnostics. */
    public update(sample: number, time: Date = new Date(0)): SwamiConvolutionResult {
        if (Number.isNaN(sample)) {
            return this.emptyResult(time);
        }
        if (!Number.isFinite(sample)) {
            throw new Error('price must be finite or NaN');
        }

        let highpass = 0;
        let filtered = 0;
        if (this.count >= 2) {
            const candidate = this.roof.candidate(sample);
            highpass = candidate.high;
            filtered = candidate.filtered;
            this.updateCorrelation(filtered);
        }
        this.roof.commit(sample, highpass, filtered);
        this.count++;
        if (!this.isPrimed()) {
            return this.emptyResult(time);
        }

        const values: number[] = [];
        const strength: number[] = [];
        const direction: number[] = [];
        let valueMin = Infinity;
        let valueMax = -Infinity;
        const { minPeriod, maxPeriod } = this.params;
        for (let i = 0; i < this.correlation.length; i++) {
            const period = minPeriod + i;
            const exponential = Math.exp(3 * this.correlation[i]);
            const magnitude = (1 + (exponential - 1) / (exponential + 1)) / 2;
            const sign = this.history[Math.floor(period / 2)] < filtered ? 1 : -1;
            const value = sign * magnitude;
            strength.push(magnitude);
            direction.push(sign);
            values.push(value);
            valueMin = Math.min(valueMin, value);
            valueMax = Math.max(valueMax, value);
        }
        const heatmap = Heatmap.newHeatmap(time, minPeriod, maxPeriod, 1, valueMin, valueMax, values);
        return { heatmap, correlation: this.correlation.slice(), strength, direction };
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
