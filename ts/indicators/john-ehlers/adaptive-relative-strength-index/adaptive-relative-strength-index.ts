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
    defaultParams, AdaptiveRelativeStrengthIndexParams, adaptiveRelativeStrengthIndexMnemonic,
} from './params.js';

const periodogramDecay = 0.991;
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

/** Smooths the RSI of roofed prices over half the estimated dominant cycle (Listing 11-1). */
export class AdaptiveRelativeStrengthIndex implements Indicator {
    private readonly params: ReturnType<typeof defaultParams> & AdaptiveRelativeStrengthIndexParams;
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

    /** Creates ADARSI with the supplied parameters and fills omitted fields with defaults. */
    public constructor(params: AdaptiveRelativeStrengthIndexParams = {}) {
        if (params === null || typeof params !== 'object' || Array.isArray(params)) {
            throw new Error('params must be an object');
        }
        for (const [key, value] of Object.entries(params)) {
            if (!allowedParameters.has(key) || value === null) {
                throw new Error(`invalid ADARSI parameter '${key}'`);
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
                throw new Error('invalid ADARSI input component');
            }
        }

        this.cycle = new RoofedAutocorrelation(
            minPeriod, maxPeriod, averagingLength, highpassPeriod, smoothingPeriod, periodogramDecay, 'ADARSI',
        );
        this.required = Math.max(this.cycle.required, Math.floor(maxPeriod / 2) + 2);
        this.lookbackLength = Math.floor(minPeriod / 2);
        this.params = {
            minPeriod, maxPeriod, averagingLength, highpassPeriod, smoothingPeriod,
            barComponent, quoteComponent, tradeComponent,
        };
        this.barFunc = barComponentValue(barComponent ?? DefaultBarComponent);
        this.quoteFunc = quoteComponentValue(quoteComponent ?? DefaultQuoteComponent);
        this.tradeFunc = tradeComponentValue(tradeComponent ?? DefaultTradeComponent);
        this.mnemonic = adaptiveRelativeStrengthIndexMnemonic(this.params);
    }

    /** Returns a copy of the configuration. */
    public parameters(): AdaptiveRelativeStrengthIndexParams { return { ...this.params }; }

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
        this.lookbackLength = Math.floor(this.params.minPeriod / 2);
        this.count = 0;
        this.lastOutput = unavailable;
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
        const lookbackLength = Math.trunc(dominantCycle / 2 - 1) + 1;
        let up = 0, down = 0;
        for (let j = 0; j < lookbackLength; j++) {
            const newer = history[j], older = history[j + 1];
            if (newer > older) {
                up += newer - older;
            } else if (newer < older) {
                down += older - newer;
            }
        }
        const denominator = up + down;
        const ratio = denominator !== 0 ? up / denominator : this.ratio;
        let value = this.value1;
        // The previous ratio was computed with that bar's own lookback.
        if (denominator !== 0 && this.denominator !== 0) {
            value = this.cycle.smooth(ratio, this.ratio, this.value1, this.value2);
        }
        if (!Number.isFinite(denominator) || !Number.isFinite(ratio) || !Number.isFinite(value)) {
            throw new Error('adaptive RSI arithmetic overflowed');
        }

        this.cycle.commit(sample, candidate);
        this.ratio = ratio;
        this.denominator = denominator;
        // Advance both output lags even when zero movement holds the value.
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
        const description = `Adaptive Relative Strength Index (ADARSI) ${this.mnemonic}`;
        const suffix = this.mnemonic.slice('adarsi'.length);
        return buildMetadata(IndicatorIdentifier.AdaptiveRelativeStrengthIndex, this.mnemonic, description, [
            { mnemonic: this.mnemonic, description },
            { mnemonic: `adarsi-dc${suffix}`, description: 'Dominant cycle in bars' },
            { mnemonic: `adarsi-lb${suffix}`, description: 'RSI lookback length in bars' },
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
