import { Bar } from '../../../entities/bar';
import {
    BarComponent,
    DefaultBarComponent,
    barComponentMnemonic,
    barComponentValue,
} from '../../../entities/bar-component';
import { Quote } from '../../../entities/quote';
import {
    DefaultQuoteComponent,
    QuoteComponent,
    quoteComponentMnemonic,
    quoteComponentValue,
} from '../../../entities/quote-component';
import { Scalar } from '../../../entities/scalar';
import { Trade } from '../../../entities/trade';
import {
    DefaultTradeComponent,
    TradeComponent,
    tradeComponentMnemonic,
    tradeComponentValue,
} from '../../../entities/trade-component';
import { buildMetadata } from '../../core/build-metadata';
import { Indicator } from '../../core/indicator';
import { IndicatorIdentifier } from '../../core/indicator-identifier';
import { IndicatorMetadata } from '../../core/indicator-metadata';
import { IndicatorOutput } from '../../core/indicator-output';
import { BandPassIndicatorOutput } from './output';
import {
    BandPassIndicatorParams,
    Params,
    bandPassIndicatorMnemonic,
    bandPassIndicatorTriggerMnemonic,
    defaultParams,
    formatNumber,
} from './params';

export {
    BandPassIndicatorOutput,
    BandPassIndicatorParams,
    Params,
    bandPassIndicatorMnemonic,
    bandPassIndicatorTriggerMnemonic,
    defaultParams,
    formatNumber,
};

const TWO_PI = 2.0 * Math.PI;
const AGC_DECAY = 0.991;
const PRIME_COUNT = 4;

const ALLOWED_KEYS = new Set<string>([
    'period',
    'bandwidth',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

export interface BandPassOutput {
    readonly signal: number;
    readonly trigger: number;
}

export interface BandPassState {
    readonly acceptedSamples: number;
    readonly highPass: number;
    readonly bandPass: number;
    readonly peak: number;
    readonly signal: number;
    readonly trigger: number;
}

export interface ResolvedBandPassIndicatorParams {
    readonly period: number;
    readonly bandwidth: number;
}

function validateReal(value: unknown, name: string, minimum: number): number {
    if (typeof value !== 'number' || !Number.isFinite(value) || value < minimum) {
        throw new Error(`${name} must be a finite real >= ${minimum}`);
    }
    return value;
}

function highPassAlpha(angle: number): number {
    const cosine = Math.cos(angle);
    const value = (cosine + Math.sin(angle) - 1.0) / cosine;
    if (!(value > 0.0 && value < 2.0)) {
        throw new Error('period must yield a resolvable stable high-pass pole');
    }
    return value;
}

function validateSample(value: unknown): number {
    if (typeof value !== 'number') {
        throw new Error('input must be a real number; NaN may mark missing data');
    }
    if (!Number.isFinite(value) && !Number.isNaN(value)) {
        throw new Error('input must not be infinite');
    }
    return value;
}

/** Ehlers' Band-Pass Indicator (Cycle Analytics for Traders, Chapter 5, Listing 5-1). */
export class BandPassIndicator implements Indicator {
    public readonly parameters: ResolvedBandPassIndicatorParams;
    private readonly frontGain: number;
    private readonly frontPole: number;
    private readonly triggerGain: number;
    private readonly triggerPole: number;
    private readonly beta: number;
    private readonly bpAlpha: number;
    private readonly mnemonicValue: string;
    private readonly descriptionValue: string;
    private readonly mnemonicTrigger: string;
    private readonly descriptionTrigger: string;
    private readonly barComponentFunc: (bar: Bar) => number;
    private readonly quoteComponentFunc: (quote: Quote) => number;
    private readonly tradeComponentFunc: (trade: Trade) => number;

    private count = 0;
    private pricePrevious = 0.0;
    private hpPrevious = 0.0;
    private hpOlder = 0.0;
    private bpPrevious = 0.0;
    private bpOlder = 0.0;
    private peak = 0.0;
    private signalState = 0.0;
    private triggerState = 0.0;
    private lastOutput: BandPassOutput = { signal: Number.NaN, trigger: Number.NaN };

    public static default(): BandPassIndicator {
        return new BandPassIndicator(defaultParams());
    }

    public static fromParams(params?: BandPassIndicatorParams): BandPassIndicator {
        return new BandPassIndicator(params);
    }

    public constructor(params?: BandPassIndicatorParams) {
        if (params !== undefined && params !== null) {
            if (typeof params !== 'object' || Array.isArray(params)) {
                throw new Error('params must be an object');
            }
            for (const key of Object.keys(params)) {
                if (!ALLOWED_KEYS.has(key)) {
                    throw new Error(`unsupported parameter '${key}'`);
                }
                if ((params as Record<string, unknown>)[key] === null) {
                    throw new Error(`parameter '${key}' cannot be null`);
                }
            }
        }

        const period = validateReal(params?.period ?? 20, 'period', 6.0);
        const bandwidth = validateReal(params?.bandwidth ?? 0.3, 'bandwidth', 0.0);
        if (!(bandwidth > 0.0 && bandwidth < period / 6.0)) {
            throw new Error('bandwidth must satisfy 0 < bandwidth < period/6');
        }

        const barComp = params?.barComponent ?? DefaultBarComponent;
        const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
        const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
        if (typeof barComp !== 'number' || barComponentMnemonic(barComp) === '??') {
            throw new Error('invalid barComponent');
        }
        if (typeof quoteComp !== 'number' || quoteComponentMnemonic(quoteComp) === '??') {
            throw new Error('invalid quoteComponent');
        }
        if (typeof tradeComp !== 'number' || tradeComponentMnemonic(tradeComp) === '??') {
            throw new Error('invalid tradeComponent');
        }

        const frontAlpha = highPassAlpha((TWO_PI * 0.25 * bandwidth) / period);
        const triggerAlpha = highPassAlpha((TWO_PI * 1.5 * bandwidth) / period);
        const frontGain = 1.0 + frontAlpha / 2.0;
        const frontPole = 1.0 - frontAlpha;
        const triggerGain = 1.0 + triggerAlpha / 2.0;
        const triggerPole = 1.0 - triggerAlpha;
        const beta = Math.cos(TWO_PI / period);
        const gamma = 1.0 / Math.cos((TWO_PI * bandwidth) / period);
        const bpAlpha = gamma - Math.sqrt(gamma * gamma - 1.0);
        if (
            !(
                bpAlpha > 0.0 &&
                bpAlpha < 1.0 &&
                Math.abs(frontPole) < 1.0 &&
                Math.abs(triggerPole) < 1.0
            )
        ) {
            throw new Error('parameters must yield resolvable stable filter poles');
        }

        this.parameters = { period, bandwidth };
        this.frontGain = frontGain;
        this.frontPole = frontPole;
        this.triggerGain = triggerGain;
        this.triggerPole = triggerPole;
        this.beta = beta;
        this.bpAlpha = bpAlpha;

        this.barComponentFunc = barComponentValue(barComp);
        this.quoteComponentFunc = quoteComponentValue(quoteComp);
        this.tradeComponentFunc = tradeComponentValue(tradeComp);

        const resolvedParams: BandPassIndicatorParams = {
            period,
            bandwidth,
            barComponent: barComp,
            quoteComponent: quoteComp,
            tradeComponent: tradeComp,
        };
        this.mnemonicValue = bandPassIndicatorMnemonic(resolvedParams);
        this.descriptionValue = `Band-pass indicator ${this.mnemonicValue}`;
        this.mnemonicTrigger = bandPassIndicatorTriggerMnemonic(resolvedParams);
        this.descriptionTrigger = `Band-pass indicator trigger ${this.mnemonicTrigger}`;

        this.reset();
    }

    public get period(): number {
        return this.parameters.period;
    }

    public get bandwidth(): number {
        return this.parameters.bandwidth;
    }

    public get warmupBars(): number {
        return PRIME_COUNT - 1;
    }

    public get samplesSeen(): number {
        return this.count;
    }

    public get signal(): number {
        return this.lastOutput.signal;
    }

    public get trigger(): number {
        return this.lastOutput.trigger;
    }

    public get output(): BandPassOutput {
        return {
            signal: this.lastOutput.signal,
            trigger: this.lastOutput.trigger,
        };
    }

    public get state(): BandPassState {
        return {
            acceptedSamples: this.count,
            highPass: this.hpPrevious,
            bandPass: this.bpPrevious,
            peak: this.peak,
            signal: this.signalState,
            trigger: this.triggerState,
        };
    }

    public reset(): void {
        this.count = 0;
        this.pricePrevious = 0.0;
        this.hpPrevious = 0.0;
        this.hpOlder = 0.0;
        this.bpPrevious = 0.0;
        this.bpOlder = 0.0;
        this.peak = 0.0;
        this.signalState = 0.0;
        this.triggerState = 0.0;
        this.lastOutput = { signal: Number.NaN, trigger: Number.NaN };
    }

    public isPrimed(): boolean {
        return this.count >= PRIME_COUNT;
    }

    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.BandPassIndicator,
            this.mnemonicValue,
            this.descriptionValue,
            [
                { mnemonic: this.mnemonicValue, description: this.descriptionValue },
                { mnemonic: this.mnemonicTrigger, description: this.descriptionTrigger },
            ],
        );
    }

    public update(value: number): BandPassOutput {
        const sample = validateSample(value);
        if (Number.isNaN(sample)) {
            return { signal: Number.NaN, trigger: Number.NaN };
        }

        const highPass =
            this.frontGain * (sample - this.pricePrevious) +
            this.frontPole * this.hpPrevious;
        const alpha = this.bpAlpha;
        let bandPass =
            0.5 * (1.0 - alpha) * (highPass - this.hpOlder) +
            this.beta * (1.0 + alpha) * this.bpPrevious -
            alpha * this.bpOlder;
        if (this.count < 2) {
            bandPass = 0.0;
        }

        let nextPeak = AGC_DECAY * this.peak;
        if (Math.abs(bandPass) > nextPeak) {
            nextPeak = Math.abs(bandPass);
        }
        const nextSignal =
            nextPeak !== 0.0 ? bandPass / nextPeak : this.signalState;
        const nextTrigger =
            this.triggerGain * (nextSignal - this.signalState) +
            this.triggerPole * this.triggerState;

        if (
            !Number.isFinite(highPass) ||
            !Number.isFinite(bandPass) ||
            !Number.isFinite(nextPeak) ||
            !Number.isFinite(nextSignal) ||
            !Number.isFinite(nextTrigger)
        ) {
            throw new Error('indicator arithmetic overflowed');
        }

        this.pricePrevious = sample;
        this.hpOlder = this.hpPrevious;
        this.hpPrevious = highPass;
        this.bpOlder = this.bpPrevious;
        this.bpPrevious = bandPass;
        this.peak = nextPeak;
        this.signalState = nextSignal;
        this.triggerState = nextTrigger;
        this.count += 1;

        if (this.isPrimed()) {
            this.lastOutput = { signal: nextSignal, trigger: nextTrigger };
        } else {
            this.lastOutput = { signal: Number.NaN, trigger: Number.NaN };
        }
        return {
            signal: this.lastOutput.signal,
            trigger: this.lastOutput.trigger,
        };
    }

    private wrapEntity(time: Date, computed: BandPassOutput): IndicatorOutput {
        const signalScalar = new Scalar();
        signalScalar.time = time;
        signalScalar.value = computed.signal;

        const triggerScalar = new Scalar();
        triggerScalar.time = time;
        triggerScalar.value = computed.trigger;

        return [signalScalar, triggerScalar];
    }

    public updateScalar(sample: Scalar): IndicatorOutput {
        return this.wrapEntity(sample.time, this.update(sample.value));
    }

    public updateBar(sample: Bar): IndicatorOutput {
        return this.wrapEntity(sample.time, this.update(this.barComponentFunc(sample)));
    }

    public updateQuote(sample: Quote): IndicatorOutput {
        return this.wrapEntity(sample.time, this.update(this.quoteComponentFunc(sample)));
    }

    public updateTrade(sample: Trade): IndicatorOutput {
        return this.wrapEntity(sample.time, this.update(this.tradeComponentFunc(sample)));
    }
}
