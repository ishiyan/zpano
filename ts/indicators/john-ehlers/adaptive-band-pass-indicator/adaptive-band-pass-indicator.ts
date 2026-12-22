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
import { BandPassOutput } from './output.js';
import {
    defaultParams, AdaptiveBandPassIndicatorParams, adaptiveBandPassIndicatorMnemonic,
} from './params.js';

const periodogramDecay = 0.995;
const tuningFactor = 0.9;
const peakDecay = 0.991;
const leadPeakDecay = 0.93;
const leadGain = 1.3;
const leadScale = 0.7;
const twoPi = 2 * Math.PI;
const unavailable: BandPassOutput = Object.freeze({ signal: NaN, trigger: NaN, dominantCycle: NaN, tunedPeriod: NaN });
const allowedParameters = new Set([
    'minPeriod', 'maxPeriod', 'averagingLength', 'highpassPeriod', 'smoothingPeriod', 'bandwidth',
    'barComponent', 'quoteComponent', 'tradeComponent',
]);

/** Committed diagnostics, including during warmup. */
export interface BandPassState {
    readonly cycle: CycleState;
    readonly bandPass: number;
    readonly peak: number;
    readonly signal: number;
    readonly trigger: number;
    readonly tunedPeriod: number;
    readonly lead: number;
    readonly leadPeak: number;
    readonly leadSignal: number;
}

function bandPassAlpha(bandwidth: number, tunedPeriod: number): number {
    const gamma = 1.0 / Math.cos(twoPi * bandwidth / tunedPeriod);
    return gamma - Math.sqrt(gamma * gamma - 1.0);
}

/** Tunes a band-pass resonator to the estimated dominant cycle (Listing 11-4). */
export class AdaptiveBandPassIndicator implements Indicator {
    private readonly params: ReturnType<typeof defaultParams> & AdaptiveBandPassIndicatorParams;
    private readonly required: number;
    private readonly mnemonic: string;
    private readonly barFunc: (sample: Bar) => number;
    private readonly quoteFunc: (sample: Quote) => number;
    private readonly tradeFunc: (sample: Trade) => number;
    private readonly cycle: RoofedAutocorrelation;
    private bandPass1 = 0;
    private bandPass2 = 0;
    private signal1 = 0;
    private signal2 = 0;
    private signal3 = 0;
    private peak = 0;
    private trigger = 0;
    private tunedPeriod: number;
    private lead = 0;
    private leadPeak = 0;
    private leadSignal = 0;
    private count = 0;
    private lastOutput = unavailable;

    /** Creates ADABPI with the supplied parameters and fills omitted fields with defaults. */
    public constructor(params: AdaptiveBandPassIndicatorParams = {}) {
        if (params === null || typeof params !== 'object' || Array.isArray(params)) {
            throw new Error('params must be an object');
        }
        for (const [key, value] of Object.entries(params)) {
            if (!allowedParameters.has(key) || value === null) {
                throw new Error(`invalid ADABPI parameter '${key}'`);
            }
        }
        const defaults = defaultParams();
        const {
            minPeriod = defaults.minPeriod, maxPeriod = defaults.maxPeriod,
            averagingLength = defaults.averagingLength, highpassPeriod = defaults.highpassPeriod,
            smoothingPeriod = defaults.smoothingPeriod, bandwidth = defaults.bandwidth,
            barComponent, quoteComponent, tradeComponent,
        } = params;
        for (const [component, enumeration] of [
            [barComponent, BarComponent], [quoteComponent, QuoteComponent], [tradeComponent, TradeComponent],
        ] as const) {
            if (component !== undefined && (typeof component !== 'number' || enumeration[component] === undefined)) {
                throw new Error('invalid ADABPI input component');
            }
        }

        if (!Number.isFinite(bandwidth) || !(bandwidth > 0 && bandwidth < tuningFactor * minPeriod / 4)) {
            throw new Error('bandwidth must satisfy 0 < bandwidth < 0.9 * minPeriod / 4');
        }
        for (const period of [minPeriod, maxPeriod]) {
            const alpha = bandPassAlpha(bandwidth, tuningFactor * period);
            if (!(alpha > 0 && alpha < 1)) {
                throw new Error('bandwidth must yield resolvable stable band-pass poles');
            }
        }
        this.cycle = new RoofedAutocorrelation(
            minPeriod, maxPeriod, averagingLength, highpassPeriod, smoothingPeriod, periodogramDecay, 'ADABPI',
        );
        this.required = Math.max(this.cycle.required, 4);
        this.tunedPeriod = tuningFactor * minPeriod;
        this.params = {
            minPeriod, maxPeriod, averagingLength, highpassPeriod, smoothingPeriod, bandwidth,
            barComponent, quoteComponent, tradeComponent,
        };
        this.barFunc = barComponentValue(barComponent ?? DefaultBarComponent);
        this.quoteFunc = quoteComponentValue(quoteComponent ?? DefaultQuoteComponent);
        this.tradeFunc = tradeComponentValue(tradeComponent ?? DefaultTradeComponent);
        this.mnemonic = adaptiveBandPassIndicatorMnemonic(this.params);
    }

    /** Returns a copy of the configuration. */
    public parameters(): AdaptiveBandPassIndicatorParams { return { ...this.params }; }

    /** Returns the number of accepted observations preceding the first output. */
    public warmupBars(): number { return this.required - 1; }

    /** Returns the number of accepted observations since reset. */
    public samplesSeen(): number { return this.count; }

    /** Reports whether the indicator has received its required history. */
    public isPrimed(): boolean { return this.count >= this.required; }

    /** Returns the most recent accepted output. */
    public output(): BandPassOutput { return this.lastOutput; }

    /** Returns a snapshot of the latest committed diagnostics. */
    public state(): BandPassState {
        return {
            cycle: this.cycle.state(),
            bandPass: this.bandPass1,
            peak: this.peak,
            signal: this.signal1,
            trigger: this.trigger,
            tunedPeriod: this.tunedPeriod,
            lead: this.lead,
            leadPeak: this.leadPeak,
            leadSignal: this.leadSignal,
        };
    }

    /** Restores the zero prehistory while retaining the configuration. */
    public reset(): void {
        this.cycle.reset();
        this.bandPass1 = this.bandPass2 = this.peak = 0;
        this.signal1 = this.signal2 = this.signal3 = 0;
        this.trigger = this.lead = this.leadPeak = this.leadSignal = 0;
        this.tunedPeriod = tuningFactor * this.params.minPeriod;
        this.count = 0;
        this.lastOutput = unavailable;
    }

    /** Processes one sample and publishes the four outputs together. */
    public update(sample: number): BandPassOutput {
        if (Number.isNaN(sample)) {
            return unavailable;
        }
        if (!Number.isFinite(sample)) {
            throw new Error('sample must be finite or NaN');
        }
        const candidate = this.cycle.prepare(sample);
        const { history, dominantCycle } = candidate;
        const tunedPeriod = tuningFactor * dominantCycle;
        const beta = Math.cos(twoPi / tunedPeriod);
        const alpha = bandPassAlpha(this.params.bandwidth, tunedPeriod);
        if (!(alpha > 0 && alpha < 1)) {
            throw new Error('adaptive band-pass poles lost numerical resolution');
        }

        let bandPass = 0.5 * (1.0 - alpha) * (history[0] - history[2])
            + beta * (1.0 + alpha) * this.bandPass1 - alpha * this.bandPass2;
        if (this.count < 2) bandPass = 0;
        const peak = Math.max(peakDecay * this.peak, Math.abs(bandPass));
        const signal = peak !== 0 ? bandPass / peak : this.signal1;
        const trigger = tuningFactor * this.signal1;
        const lead = leadGain * (signal + this.signal1 - this.signal2 - this.signal3) / 4.0;
        const leadPeak = Math.max(leadPeakDecay * this.leadPeak, Math.abs(lead));
        const leadSignal = leadPeak !== 0 ? leadScale * lead / leadPeak : this.leadSignal;
        if (!Number.isFinite(bandPass) || !Number.isFinite(peak) || !Number.isFinite(signal)
            || !Number.isFinite(trigger) || !Number.isFinite(lead) || !Number.isFinite(leadPeak)
            || !Number.isFinite(leadSignal)) {
            throw new Error('adaptive band-pass arithmetic overflowed');
        }

        this.cycle.commit(sample, candidate);
        this.bandPass2 = this.bandPass1;
        this.bandPass1 = bandPass;
        this.signal3 = this.signal2;
        this.signal2 = this.signal1;
        this.signal1 = signal;
        this.peak = peak;
        this.trigger = trigger;
        this.tunedPeriod = tunedPeriod;
        this.lead = lead;
        this.leadPeak = leadPeak;
        this.leadSignal = leadSignal;
        this.count++;
        if (this.isPrimed()) {
            this.lastOutput = Object.freeze({ signal, trigger, dominantCycle, tunedPeriod });
        }
        return this.lastOutput;
    }

    /** Describes the oscillator, trigger, and periods. */
    public metadata(): IndicatorMetadata {
        const description = `Adaptive Band-Pass Indicator (ADABPI) ${this.mnemonic}`;
        const suffix = this.mnemonic.slice('adabpi'.length);
        return buildMetadata(IndicatorIdentifier.AdaptiveBandPassIndicator, this.mnemonic, description, [
            { mnemonic: this.mnemonic, description },
            { mnemonic: `adabpi-trig${suffix}`, description: 'Delayed signal trigger' },
            { mnemonic: `adabpi-dc${suffix}`, description: 'Dominant cycle in bars' },
            { mnemonic: `adabpi-tp${suffix}`, description: 'Tuned resonator period in bars' },
        ]);
    }

    private updateEntity(time: Date, sample: number): IndicatorOutput {
        const { signal, trigger, dominantCycle, tunedPeriod } = this.update(sample);
        return [signal, trigger, dominantCycle, tunedPeriod].map(value => new Scalar({ time, value }));
    }

    public updateScalar(sample: Scalar): IndicatorOutput { return this.updateEntity(sample.time, sample.value); }
    public updateBar(sample: Bar): IndicatorOutput { return this.updateEntity(sample.time, this.barFunc(sample)); }
    public updateQuote(sample: Quote): IndicatorOutput { return this.updateEntity(sample.time, this.quoteFunc(sample)); }
    public updateTrade(sample: Trade): IndicatorOutput { return this.updateEntity(sample.time, this.tradeFunc(sample)); }
}
