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
import { CycleState, RoofedAutocorrelation } from '../roofed-autocorrelation.js';
import { AdaptiveOutput } from './output.js';
import {
    defaultParams, AdaptiveStochasticParams, adaptiveStochasticMnemonic,
} from './params.js';

const periodogramDecay = 0.995;
const unavailable: AdaptiveOutput = Object.freeze({ value: NaN, dominantCycle: NaN, lookbackLength: NaN });
const allowedParameters = new Set([
    'minPeriod', 'maxPeriod', 'averagingLength', 'highpassPeriod', 'smoothingPeriod',
    'barComponent', 'quoteComponent', 'tradeComponent',
]);

/** Committed diagnostics, including during warmup. */
export interface AdaptiveState {
    readonly cycle: CycleState;
    readonly lookbackLength: number;
    readonly rawRatio: number;
    readonly value: number;
    readonly denominator: number;
}

/** Smooths the Stochastic ratio over the full dominant cycle of roofed prices (Listing 11-2). */
export class AdaptiveStochastic implements Indicator {
    private readonly params: ReturnType<typeof defaultParams> & AdaptiveStochasticParams;
    private readonly required: number;
    private readonly mnemonic: string;
    private readonly barFunc: (sample: Bar) => number;
    private readonly quoteFunc: (sample: Quote) => number;
    private readonly tradeFunc: (sample: Trade) => number;
    private readonly cycle: RoofedAutocorrelation;
    private ratio = 0;
    private denominator = 0;
    private value1 = 0;
    private value2 = 0;
    private lookbackLength: number;
    private count = 0;
    private lastOutput = unavailable;

    /** Creates ADASTO with the supplied parameters and fills omitted fields with defaults. */
    public constructor(params: AdaptiveStochasticParams = {}) {
        if (params === null || typeof params !== 'object' || Array.isArray(params)) {
            throw new Error('params must be an object');
        }
        for (const [key, value] of Object.entries(params)) {
            if (!allowedParameters.has(key) || value === null) {
                throw new Error(`invalid ADASTO parameter '${key}'`);
            }
        }
        const defaults = defaultParams();
        const {
            minPeriod = defaults.minPeriod, maxPeriod = defaults.maxPeriod,
            averagingLength = defaults.averagingLength, highpassPeriod = defaults.highpassPeriod,
            smoothingPeriod = defaults.smoothingPeriod, barComponent, quoteComponent, tradeComponent,
        } = params;
        for (const [component, enumeration] of [
            [barComponent, BarComponent], [quoteComponent, QuoteComponent], [tradeComponent, TradeComponent],
        ] as const) {
            if (component !== undefined && (typeof component !== 'number' || enumeration[component] === undefined)) {
                throw new Error('invalid ADASTO input component');
            }
        }

        this.cycle = new RoofedAutocorrelation(
            minPeriod, maxPeriod, averagingLength, highpassPeriod, smoothingPeriod, periodogramDecay, 'ADASTO',
        );
        this.required = this.cycle.required;
        this.lookbackLength = minPeriod;
        this.params = {
            minPeriod, maxPeriod, averagingLength, highpassPeriod, smoothingPeriod,
            barComponent, quoteComponent, tradeComponent,
        };
        this.barFunc = barComponentValue(barComponent ?? DefaultBarComponent);
        this.quoteFunc = quoteComponentValue(quoteComponent ?? DefaultQuoteComponent);
        this.tradeFunc = tradeComponentValue(tradeComponent ?? DefaultTradeComponent);
        this.mnemonic = adaptiveStochasticMnemonic(this.params);
    }

    /** Returns a copy of the configuration. */
    public parameters(): AdaptiveStochasticParams { return { ...this.params }; }

    /** Returns the number of accepted observations preceding the first output. */
    public warmupBars(): number { return this.required - 1; }

    /** Returns the number of accepted observations since reset. */
    public samplesSeen(): number { return this.count; }

    /** Reports whether the indicator has received its required history. */
    public isPrimed(): boolean { return this.count >= this.required; }

    /** Returns the most recent accepted output. */
    public output(): AdaptiveOutput { return this.lastOutput; }

    /** Returns a snapshot of the latest committed diagnostics. */
    public state(): AdaptiveState {
        return {
            cycle: this.cycle.state(),
            lookbackLength: this.lookbackLength,
            rawRatio: this.ratio,
            value: this.value1,
            denominator: this.denominator,
        };
    }

    /** Restores the zero prehistory while retaining the configuration. */
    public reset(): void {
        this.cycle.reset();
        this.ratio = this.denominator = this.value1 = this.value2 = 0;
        this.lookbackLength = this.params.minPeriod;
        this.count = 0;
        this.lastOutput = unavailable;
    }

    private stochasticRatio(history: Float64Array, lookbackLength: number): [number, number] {
        let highest = history[0];
        let lowest = history[0];
        for (let i = 1; i < lookbackLength; i++) {
            const sample = history[i];
            if (sample > highest) highest = sample;
            if (sample < lowest) lowest = sample;
        }
        const denominator = highest - lowest;
        const ratio = denominator !== 0 ? (history[0] - lowest) / denominator : this.ratio;
        return [ratio, denominator];
    }

    /** Processes one sample and publishes the three outputs together. */
    public update(sample: number): AdaptiveOutput {
        if (Number.isNaN(sample)) {
            return unavailable;
        }
        if (!Number.isFinite(sample)) {
            throw new Error('sample must be finite or NaN');
        }
        const candidate = this.cycle.prepare(sample);
        const { history, dominantCycle } = candidate;
        const lookbackLength = Math.floor(dominantCycle - 1) + 1;
        const [ratio, denominator] = this.stochasticRatio(history, lookbackLength);
        const value = this.cycle.smooth(ratio, this.ratio, this.value1, this.value2);
        if (!Number.isFinite(denominator) || !Number.isFinite(ratio) || !Number.isFinite(value)) {
            throw new Error('adaptive Stochastic arithmetic overflowed');
        }

        this.cycle.commit(sample, candidate);
        this.ratio = ratio;
        this.denominator = denominator;
        this.value2 = this.value1;
        this.value1 = value;
        this.lookbackLength = lookbackLength;
        this.count++;
        if (this.isPrimed()) {
            this.lastOutput = Object.freeze({ value, dominantCycle, lookbackLength });
        }
        return this.lastOutput;
    }

    /** Describes the oscillator and its two adaptive lengths. */
    public metadata(): IndicatorMetadata {
        const description = `Adaptive Stochastic (ADASTO) ${this.mnemonic}`;
        const suffix = this.mnemonic.slice('adasto'.length);
        return buildMetadata(IndicatorIdentifier.AdaptiveStochastic, this.mnemonic, description, [
            { mnemonic: this.mnemonic, description },
            { mnemonic: `adasto-dc${suffix}`, description: 'Dominant cycle in bars' },
            { mnemonic: `adasto-lb${suffix}`, description: 'Stochastic lookback length in bars' },
        ]);
    }

    private updateEntity(time: Date, sample: number): IndicatorOutput {
        const { value, dominantCycle, lookbackLength } = this.update(sample);
        return [value, dominantCycle, lookbackLength].map(value => new Scalar({ time, value }));
    }

    public updateScalar(sample: Scalar): IndicatorOutput { return this.updateEntity(sample.time, sample.value); }
    public updateBar(sample: Bar): IndicatorOutput { return this.updateEntity(sample.time, this.barFunc(sample)); }
    public updateQuote(sample: Quote): IndicatorOutput { return this.updateEntity(sample.time, this.quoteFunc(sample)); }
    public updateTrade(sample: Trade): IndicatorOutput { return this.updateEntity(sample.time, this.tradeFunc(sample)); }
}
