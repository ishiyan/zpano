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
import { RoofedAutocorrelation } from '../roofed-autocorrelation.js';
import { InverseFisherOutput } from './output.js';
import {
    defaultParams, InverseFisherAdaptiveStochasticParams, inverseFisherAdaptiveStochasticMnemonic,
} from './params.js';

const periodogramDecay = 0.995;
const unavailable: InverseFisherOutput = Object.freeze({ value: NaN, trigger: NaN, dominantCycle: NaN, lookbackLength: NaN });
const allowedParameters = new Set([
    'minPeriod', 'maxPeriod', 'averagingLength', 'highpassPeriod', 'smoothingPeriod',
    'barComponent', 'quoteComponent', 'tradeComponent',
]);

/** Applies an inverse Fisher transform to Ehlers' roofed, full-cycle adaptive Stochastic (listings 11-2 and 15-2). */
export class InverseFisherAdaptiveStochastic implements Indicator {
    private readonly params: ReturnType<typeof defaultParams> & InverseFisherAdaptiveStochasticParams;
    private readonly required: number;
    private readonly mnemonic: string;
    private readonly barFunc: (sample: Bar) => number;
    private readonly quoteFunc: (sample: Quote) => number;
    private readonly tradeFunc: (sample: Trade) => number;
    private readonly cycle: RoofedAutocorrelation;
    private ratio = 0;
    private previousValue = 0;
    private base1 = 0;
    private base2 = 0;
    private count = 0;
    private lastOutput = unavailable;

    /** Creates IFAST with the supplied parameters and fills omitted fields with defaults. */
    public constructor(params: InverseFisherAdaptiveStochasticParams = {}) {
        if (params === null || typeof params !== 'object' || Array.isArray(params)) {
            throw new Error('params must be an object');
        }
        for (const [key, value] of Object.entries(params)) {
            if (!allowedParameters.has(key) || value === null) {
                throw new Error(`invalid IFAST parameter '${key}'`);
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
                throw new Error('invalid IFAST input component');
            }
        }

        this.cycle = new RoofedAutocorrelation(
            minPeriod, maxPeriod, averagingLength, highpassPeriod, smoothingPeriod, periodogramDecay, "IFAST",
        );
        this.required = this.cycle.required;
        this.params = {
            minPeriod, maxPeriod, averagingLength, highpassPeriod, smoothingPeriod,
            barComponent, quoteComponent, tradeComponent,
        };
        this.barFunc = barComponentValue(barComponent ?? DefaultBarComponent);
        this.quoteFunc = quoteComponentValue(quoteComponent ?? DefaultQuoteComponent);
        this.tradeFunc = tradeComponentValue(tradeComponent ?? DefaultTradeComponent);
        this.mnemonic = inverseFisherAdaptiveStochasticMnemonic(this.params);
    }

    /** Returns a copy of the configuration. */
    public parameters(): InverseFisherAdaptiveStochasticParams { return { ...this.params }; }

    /** Returns the number of accepted observations preceding the first output. */
    public warmupBars(): number { return this.required - 1; }

    /** Returns the number of accepted observations since reset. */
    public samplesSeen(): number { return this.count; }

    /** Reports whether the indicator has received its required history. */
    public isPrimed(): boolean { return this.count >= this.required; }

    /** Returns the most recent accepted output. */
    public output(): InverseFisherOutput { return this.lastOutput; }

    /** Restores the zero prehistory while retaining the configuration. */
    public reset(): void {
        this.cycle.reset();
        this.ratio = this.previousValue = this.base1 = this.base2 = 0;
        this.count = 0;
        this.lastOutput = unavailable;
    }

    /** Processes one sample and publishes the four outputs together. */
    public update(sample: number): InverseFisherOutput {
        if (Number.isNaN(sample)) {
            return unavailable;
        }
        if (!Number.isFinite(sample)) {
            throw new Error('sample must be finite or NaN');
        }
        const candidate = this.cycle.prepare(sample);
        const { history, dominantCycle } = candidate;
        const lookbackLength = Math.floor(dominantCycle - 1) + 1;
        let highest = history[0], lowest = history[0];
        for (let j = 0; j < lookbackLength; j++) {
            highest = Math.max(highest, history[j]);
            lowest = Math.min(lowest, history[j]);
        }
        const denominator = highest - lowest;
        const ratio = denominator !== 0 ? (history[0] - lowest) / denominator : this.ratio;
        const base = this.cycle.smooth(ratio, this.ratio, this.base1, this.base2);
        if (!Number.isFinite(denominator) || !Number.isFinite(ratio) || !Number.isFinite(base)) {
            throw new Error('adaptive Stochastic arithmetic overflowed');
        }

        const exponent = 2 * 3 * (2 * (base - 0.5));
        if (!Number.isFinite(exponent)) {
            throw new Error('inverse Fisher transform arithmetic overflowed');
        }
        let value = 1;
        if (exponent <= 700) {
            const exponential = Math.exp(exponent);
            value = (exponential - 1) / (exponential + 1);
        }
        // The trigger uses the prior transform even when that bar was still warming up.
        const trigger = 0.9 * this.previousValue;

        this.cycle.commit(sample, candidate);
        this.ratio = ratio;
        this.previousValue = value;
        this.base2 = this.base1;
        this.base1 = base;
        this.count++;
        if (this.isPrimed()) {
            this.lastOutput = Object.freeze({ value, trigger, dominantCycle, lookbackLength });
        }
        return this.lastOutput;
    }

    /** Describes the oscillator, trigger, and adaptive lengths. */
    public metadata(): IndicatorMetadata {
        const description = `Inverse Fisher Adaptive Stochastic (IFAST) ${this.mnemonic}`;
        const suffix = this.mnemonic.slice('ifast'.length);
        return buildMetadata(IndicatorIdentifier.InverseFisherAdaptiveStochastic, this.mnemonic, description, [
            { mnemonic: this.mnemonic, description },
            { mnemonic: `ifast-trig${suffix}`, description: 'Delayed inverse Fisher trigger' },
            { mnemonic: `ifast-dc${suffix}`, description: 'Dominant cycle in bars' },
            { mnemonic: `ifast-lb${suffix}`, description: 'Stochastic lookback length in bars' },
        ]);
    }

    private updateEntity(time: Date, sample: number): IndicatorOutput {
        const { value, trigger, dominantCycle, lookbackLength } = this.update(sample);
        return [value, trigger, dominantCycle, lookbackLength].map(value => new Scalar({ time, value }));
    }

    public updateScalar(sample: Scalar): IndicatorOutput { return this.updateEntity(sample.time, sample.value); }
    public updateBar(sample: Bar): IndicatorOutput { return this.updateEntity(sample.time, this.barFunc(sample)); }
    public updateQuote(sample: Quote): IndicatorOutput { return this.updateEntity(sample.time, this.quoteFunc(sample)); }
    public updateTrade(sample: Trade): IndicatorOutput { return this.updateEntity(sample.time, this.tradeFunc(sample)); }
}
