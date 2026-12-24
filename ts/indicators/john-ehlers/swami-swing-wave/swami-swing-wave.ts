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
import { SwamiSwingWaveParams, defaultParams, swamiSwingWaveMnemonic } from './params.js';

const allowedParameters = new Set(['minPeriod', 'maxPeriod', 'delta', 'barComponent', 'quoteComponent', 'tradeComponent']);

class PeriodState {
    private readonly alpha: number;
    private readonly gain: number;
    private readonly feedback: number;
    private readonly bandPassHistory: Float64Array;
    private bandPassPrevious = 0;
    private bandPassOlder = 0;

    public constructor(period: number, delta: number) {
        const beta = Math.cos(2 * Math.PI / period);
        const gamma = 1 / Math.cos(4 * Math.PI * delta / period);
        const alpha = gamma - Math.sqrt(gamma * gamma - 1);
        if (!(alpha > 0 && alpha < 1)) {
            throw new Error('delta must yield representably stable band-pass poles');
        }
        this.alpha = alpha;
        this.gain = 0.5 * (1 - alpha);
        this.feedback = beta * (1 + alpha);
        this.bandPassHistory = new Float64Array(period);
    }

    public reset(): void {
        // Each window is overwritten by actual observations before it is read.
        this.bandPassPrevious = this.bandPassOlder = 0;
    }

    public update(difference: number, filteredIndex: number): void {
        const previous = this.bandPassPrevious;
        const older = this.bandPassOlder;
        const bandPass = this.gain * difference + this.feedback * previous - this.alpha * older;
        this.bandPassPrevious = bandPass;
        this.bandPassOlder = previous;
        this.bandPassHistory[filteredIndex % this.bandPassHistory.length] = bandPass;
    }

    public value(): number {
        let lower = this.bandPassPrevious;
        let upper = this.bandPassPrevious;
        for (const bandPass of this.bandPassHistory) {
            lower = Math.min(lower, bandPass);
            upper = Math.max(upper, bandPass);
        }
        const spread = upper - lower;
        if (spread <= 1e-12) {
            // The NinjaTrader BPF uses the previous raw filter value here.
            return this.bandPassOlder;
        }
        return Math.min(1, Math.max(0, (this.bandPassPrevious - lower) / spread));
    }
}

/** Stream swing positions across an inclusive bank of cycle periods. */
export class SwamiSwingWave implements Indicator {
    private readonly params: SwamiSwingWaveParams & ReturnType<typeof defaultParams>;
    private readonly mnemonic: string;
    private readonly barFunc: (sample: Bar) => number;
    private readonly quoteFunc: (sample: Quote) => number;
    private readonly tradeFunc: (sample: Trade) => number;
    private readonly periods: PeriodState[];
    private pricePrevious = 0;
    private priceOlder = 0;
    private count = 0;

    public constructor(params: SwamiSwingWaveParams = {}) {
        if (params === null || typeof params !== 'object' || Array.isArray(params)) {
            throw new Error('SWASW parameters must be an object');
        }
        for (const [key, value] of Object.entries(params)) {
            if (!allowedParameters.has(key) || value === null) {
                throw new Error(`invalid SWASW parameter '${key}'`);
            }
        }
        const defaults = defaultParams();
        const {
            minPeriod = defaults.minPeriod, maxPeriod = defaults.maxPeriod, delta = defaults.delta,
            barComponent = DefaultBarComponent, quoteComponent = DefaultQuoteComponent, tradeComponent = DefaultTradeComponent,
        } = params;
        if (!Number.isSafeInteger(minPeriod) || !Number.isSafeInteger(maxPeriod) || minPeriod < 3 || maxPeriod < minPeriod) {
            throw new Error('require integer periods maxPeriod >= minPeriod >= 3');
        }
        if (maxPeriod > Number.MAX_SAFE_INTEGER - 2) {
            throw new Error('SWASW history is too large');
        }
        if (!Number.isFinite(delta) || !(delta > 0 && delta < minPeriod / 8)) {
            throw new Error('delta must satisfy 0 < delta < minPeriod/8');
        }
        for (const [component, choices] of [
            [barComponent, BarComponent], [quoteComponent, QuoteComponent], [tradeComponent, TradeComponent],
        ] as const) {
            if (!Number.isInteger(component) || !Object.hasOwn(choices, component)) {
                throw new Error('invalid SWASW input component');
            }
        }
        this.params = { ...params, minPeriod, maxPeriod, delta };
        this.mnemonic = swamiSwingWaveMnemonic(this.params);
        this.barFunc = barComponentValue(barComponent);
        this.quoteFunc = quoteComponentValue(quoteComponent);
        this.tradeFunc = tradeComponentValue(tradeComponent);
        this.periods = Array.from({ length: maxPeriod - minPeriod + 1 }, (_, i) => new PeriodState(minPeriod + i, delta));
    }

    /** Return the configuration. */
    public get parameters(): Readonly<typeof this.params> { return { ...this.params }; }

    /** Return the number of accepted samples before the first full column. */
    public get warmupBars(): number { return this.params.maxPeriod + 1; }

    /** Return the number of accepted samples since reset. */
    public get samplesSeen(): number { return this.count; }

    /** Report whether the full period bank is available. */
    public isPrimed(): boolean { return this.count > this.warmupBars; }

    /** Restore the input history and recursive seeds. */
    public reset(): void {
        this.count = this.pricePrevious = this.priceOlder = 0;
        for (const period of this.periods) {
            period.reset();
        }
    }

    /** Describe the SWASW heatmap. */
    public metadata(): IndicatorMetadata {
        const description = `Swami Swing Wave (SWASW) ${this.mnemonic}`;
        return buildMetadata(IndicatorIdentifier.SwamiSwingWave, this.mnemonic, description,
            [{ mnemonic: this.mnemonic, description }]);
    }

    /** Consume one sample and return an independently owned heatmap column. */
    public update(sample: number, time: Date = new Date(0)): Heatmap {
        const { minPeriod, maxPeriod } = this.params;
        if (Number.isNaN(sample)) {
            return Heatmap.newEmptyHeatmap(time, minPeriod, maxPeriod, 1);
        }
        if (!Number.isFinite(sample)) {
            throw new Error('price must be finite or NaN');
        }

        const filteredIndex = this.count - 2;
        if (filteredIndex >= 0) {
            const difference = sample - this.priceOlder;
            for (const period of this.periods) {
                period.update(difference, filteredIndex);
            }
        }
        this.priceOlder = this.pricePrevious;
        this.pricePrevious = sample;
        this.count++;
        if (!this.isPrimed()) {
            return Heatmap.newEmptyHeatmap(time, minPeriod, maxPeriod, 1);
        }
        const values: number[] = [];
        let valueMin = Infinity;
        let valueMax = -Infinity;
        for (const period of this.periods) {
            const value = period.value();
            values.push(value);
            valueMin = Math.min(valueMin, value);
            valueMax = Math.max(valueMax, value);
        }
        return Heatmap.newHeatmap(time, minPeriod, maxPeriod, 1, valueMin, valueMax, values);
    }

    public updateScalar(sample: Scalar): IndicatorOutput {
        return [this.update(sample.value, sample.time)];
    }

    public updateBar(sample: Bar): IndicatorOutput {
        return [this.update(this.barFunc(sample), sample.time)];
    }

    public updateQuote(sample: Quote): IndicatorOutput {
        return [this.update(this.quoteFunc(sample), sample.time)];
    }

    public updateTrade(sample: Trade): IndicatorOutput {
        return [this.update(this.tradeFunc(sample), sample.time)];
    }
}
