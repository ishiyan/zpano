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
    defaultParams, AdaptiveCommodityChannelIndexParams, adaptiveCommodityChannelIndexMnemonic,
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
    readonly mean: number;
    readonly rms: number;
}

/** Smooths the historical-residual RMS CCI over the full dominant cycle of roofed prices (Listing 11-3). */
export class AdaptiveCommodityChannelIndex implements Indicator {
    private readonly params: ReturnType<typeof defaultParams> & AdaptiveCommodityChannelIndexParams;
    private readonly required: number;
    private readonly mnemonic: string;
    private readonly barFunc: (sample: Bar) => number;
    private readonly quoteFunc: (sample: Quote) => number;
    private readonly tradeFunc: (sample: Trade) => number;
    private readonly cycle: RoofedAutocorrelation;
    private readonly meanHistory: Float64Array;
    private rms = 0;
    private ratio = 0;
    private denominator = 0;
    private value1 = 0;
    private value2 = 0;
    private lookbackLength: number;
    private count = 0;
    private lastOutput = unavailable;

    /** Creates ADACCI with the supplied parameters and fills omitted fields with defaults. */
    public constructor(params: AdaptiveCommodityChannelIndexParams = {}) {
        if (params === null || typeof params !== 'object' || Array.isArray(params)) {
            throw new Error('params must be an object');
        }
        for (const [key, value] of Object.entries(params)) {
            if (!allowedParameters.has(key) || value === null) {
                throw new Error(`invalid ADACCI parameter '${key}'`);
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
                throw new Error('invalid ADACCI input component');
            }
        }

        this.cycle = new RoofedAutocorrelation(
            minPeriod, maxPeriod, averagingLength, highpassPeriod, smoothingPeriod, periodogramDecay, 'ADACCI',
        );
        this.required = Math.max(this.cycle.required, 2 * maxPeriod - 1);
        this.meanHistory = new Float64Array(maxPeriod);
        this.lookbackLength = minPeriod;
        this.params = {
            minPeriod, maxPeriod, averagingLength, highpassPeriod, smoothingPeriod,
            barComponent, quoteComponent, tradeComponent,
        };
        this.barFunc = barComponentValue(barComponent ?? DefaultBarComponent);
        this.quoteFunc = quoteComponentValue(quoteComponent ?? DefaultQuoteComponent);
        this.tradeFunc = tradeComponentValue(tradeComponent ?? DefaultTradeComponent);
        this.mnemonic = adaptiveCommodityChannelIndexMnemonic(this.params);
    }

    /** Returns a copy of the configuration. */
    public parameters(): AdaptiveCommodityChannelIndexParams { return { ...this.params }; }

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
            mean: this.meanHistory[0],
            rms: this.rms,
        };
    }

    /** Restores the zero prehistory while retaining the configuration. */
    public reset(): void {
        this.cycle.reset();
        this.meanHistory.fill(0);
        this.rms = 0;
        this.ratio = this.denominator = this.value1 = this.value2 = 0;
        this.lookbackLength = this.params.minPeriod;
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
        const lookbackLength = Math.floor(dominantCycle - 1) + 1;
        let mean = 0;
        for (let index = 0; index < lookbackLength; index++) {
            mean += history[index];
        }
        // The listing uses the real period as the divisor.
        mean /= dominantCycle;

        const deviation = history[0] - mean;
        let energy = deviation * deviation;
        for (let index = 1; index < lookbackLength; index++) {
            // Earlier prices are paired with the means computed on those bars.
            const residual = history[index] - this.meanHistory[index - 1];
            energy += residual * residual;
        }
        const rms = Math.sqrt(energy / dominantCycle);
        const denominator = 0.015 * rms;
        const ratio = denominator !== 0 ? deviation / denominator : this.ratio;
        const value = this.cycle.smooth(ratio, this.ratio, this.value1, this.value2);
        if (!Number.isFinite(mean) || !Number.isFinite(rms) || !Number.isFinite(denominator)
            || !Number.isFinite(ratio) || !Number.isFinite(value)) {
            throw new Error('adaptive CCI arithmetic overflowed');
        }

        this.cycle.commit(sample, candidate);
        this.meanHistory.copyWithin(1, 0, -1);
        this.meanHistory[0] = mean;
        this.rms = rms;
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
        const description = `Adaptive Commodity Channel Index (ADACCI) ${this.mnemonic}`;
        const suffix = this.mnemonic.slice('adacci'.length);
        return buildMetadata(IndicatorIdentifier.AdaptiveCommodityChannelIndex, this.mnemonic, description, [
            { mnemonic: this.mnemonic, description },
            { mnemonic: `adacci-dc${suffix}`, description: 'Dominant cycle in bars' },
            { mnemonic: `adacci-lb${suffix}`, description: 'CCI lookback length in bars' },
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
