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
import { Band } from '../../core/outputs/band';
import {
    DEFAULT_PERIOD0,
    DEFAULT_RMS_LENGTH,
    JackAndJillParams,
    defaultParams,
    jackAndJillBandMnemonic,
    jackAndJillJillMnemonic,
    jackAndJillMnemonic,
    jackAndJillOscMnemonic,
} from './params';

export { JackAndJillOutput } from './output';
export {
    DEFAULT_PERIOD0,
    DEFAULT_RMS_LENGTH,
    JackAndJillParams,
    Params,
    defaultParams,
    formatNumber,
    jackAndJillBandMnemonic,
    jackAndJillJillMnemonic,
    jackAndJillMnemonic,
    jackAndJillOscMnemonic,
} from './params';

const SQRT_TWO = Math.sqrt(2.0);
const OMEGA_FACTOR = SQRT_TWO * Math.PI;
const MIN_PERIOD0 = 2.0;
const MIN_RMS_LENGTH = 1;
const ROC_CEILING = 2.0;
const PERIOD_FEEDBACK_WEIGHT = 0.5;

const ALLOWED_KEYS = new Set<string>([
    'period0',
    'rmsLength',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

/** Scalar outputs produced by one observation of JackAndJill. */
export interface JackAndJillResult {
    readonly jack: number;
    readonly jill: number;
    readonly osc: number;
}

/** Validated parameters resolved on a JackAndJill instance. */
export interface ResolvedJackAndJillParams {
    readonly period0: number;
    readonly rmsLength: number;
}

/** Diagnostic snapshot of committed JackAndJill streaming state. */
export interface JackAndJillState {
    readonly acceptedSamples: number;
    readonly diffCount: number;
    readonly jackPeriod: number;
    readonly jillPeriod: number;
    readonly jackRms: number;
    readonly jillRms: number;
    readonly jackRoc: number;
    readonly jillRoc: number;
}

function unavailableOutput(): JackAndJillResult {
    return {
        jack: Number.NaN,
        jill: Number.NaN,
        osc: Number.NaN,
    };
}

function validatePeriod0(candidate: unknown): number {
    if (typeof candidate !== 'number' || !Number.isFinite(candidate) || candidate < MIN_PERIOD0) {
        throw new Error('period0 must be finite and >= 2.0');
    }
    return candidate;
}

function validateRmsLength(candidate: unknown): number {
    if (typeof candidate !== 'number' || !Number.isInteger(candidate) || candidate < MIN_RMS_LENGTH) {
        throw new Error('rmsLength must be an integer >= 1');
    }
    return candidate;
}

function validateSample(candidate: unknown): number {
    if (typeof candidate !== 'number') {
        throw new Error('sample must be a number');
    }
    if (!Number.isNaN(candidate) && !Number.isFinite(candidate)) {
        throw new Error('sample must be finite or NaN');
    }
    return candidate;
}

function superSmootherCoefficients(period: number): [number, number, number] {
    const omega = OMEGA_FACTOR / period;
    const poleRadius = Math.exp(-omega);
    const coeffC1 = poleRadius === 0.0 ? 0.0 : 2.0 * poleRadius * Math.cos(omega);
    const coeffC2 = poleRadius * poleRadius;
    const coeffA0 = ((1.0 - coeffC1) + coeffC2) / 2.0;
    return [coeffA0, coeffC1, coeffC2];
}

interface SmootherPreview {
    readonly output: number;
    readonly cachedPeriod: number;
    readonly coeffA0: number;
    readonly coeffC1: number;
    readonly coeffC2: number;
}

class SuperSmoother {
    private readonly initialPeriod: number;
    private cachedPeriod: number;
    private coeffA0 = 0.0;
    private coeffC1 = 0.0;
    private coeffC2 = 0.0;
    private validBars = 0;
    private previousInput = 0.0;
    private previousOutput1 = 0.0;
    private previousOutput2 = 0.0;

    public constructor(initialPeriod: number) {
        this.initialPeriod = initialPeriod;
        this.cachedPeriod = initialPeriod;
        this.reset();
    }

    public reset(): void {
        this.cachedPeriod = this.initialPeriod;
        const [a0, c1, c2] = superSmootherCoefficients(this.initialPeriod);
        this.coeffA0 = a0;
        this.coeffC1 = c1;
        this.coeffC2 = c2;
        this.validBars = 0;
        this.previousInput = 0.0;
        this.previousOutput1 = 0.0;
        this.previousOutput2 = 0.0;
    }

    public preview(price: number, period: number): SmootherPreview {
        const nextBars = this.validBars + 1;
        let nextPeriod = this.cachedPeriod;
        let nextA0 = this.coeffA0;
        let nextC1 = this.coeffC1;
        let nextC2 = this.coeffC2;

        let output: number;
        if (nextBars < 4) {
            output = price;
        } else {
            if (period !== nextPeriod) {
                nextPeriod = period;
                [nextA0, nextC1, nextC2] = superSmootherCoefficients(period);
            }
            output =
                (nextA0 * (price + this.previousInput) + nextC1 * this.previousOutput1) -
                nextC2 * this.previousOutput2;
        }

        return {
            output,
            cachedPeriod: nextPeriod,
            coeffA0: nextA0,
            coeffC1: nextC1,
            coeffC2: nextC2,
        };
    }

    public commit(price: number, previewed: SmootherPreview): void {
        this.validBars += 1;
        this.cachedPeriod = previewed.cachedPeriod;
        this.coeffA0 = previewed.coeffA0;
        this.coeffC1 = previewed.coeffC1;
        this.coeffC2 = previewed.coeffC2;
        this.previousInput = price;
        this.previousOutput2 = this.previousOutput1;
        this.previousOutput1 = previewed.output;
    }
}

/** John F. Ehlers' Jack and Jill (JNJ) indicator (TASC December 2026). */
export class JackAndJill implements Indicator {
    public readonly parameters: ResolvedJackAndJillParams;

    private readonly mnemonicValue: string;
    private readonly descriptionValue: string;
    private readonly mnemonicJill: string;
    private readonly descriptionJill: string;
    private readonly mnemonicOsc: string;
    private readonly descriptionOsc: string;
    private readonly mnemonicBand: string;
    private readonly descriptionBand: string;

    private readonly barComponentFunc: (bar: Bar) => number;
    private readonly quoteComponentFunc: (quote: Quote) => number;
    private readonly tradeComponentFunc: (trade: Trade) => number;

    private readonly jackSmoother: SuperSmoother;
    private readonly jillSmoother: SuperSmoother;
    private readonly jackDiffRing: Float64Array;
    private readonly jillDiffRing: Float64Array;

    private count = 0;
    private currentJackPeriod: number;
    private currentJillPeriod: number;
    private jackRms = 0.0;
    private jillRms = 0.0;
    private jackRoc = 0.0;
    private jillRoc = 0.0;
    private previousJack = 0.0;
    private previousJill = 0.0;
    private hasPrevious = false;
    private ringNext = 0;
    private diffCount = 0;
    private lastOutput: JackAndJillResult = unavailableOutput();

    public static default(): JackAndJill {
        return new JackAndJill(defaultParams());
    }

    public static fromParams(params?: JackAndJillParams): JackAndJill {
        return new JackAndJill(params);
    }

    public constructor(params?: JackAndJillParams) {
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
        } else if (params === null) {
            throw new Error('params cannot be null');
        }

        const period0 = validatePeriod0(params?.period0 ?? DEFAULT_PERIOD0);
        const rmsLength = validateRmsLength(params?.rmsLength ?? DEFAULT_RMS_LENGTH);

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

        this.parameters = { period0, rmsLength };
        this.jackSmoother = new SuperSmoother(period0);
        this.jillSmoother = new SuperSmoother(period0);
        this.jackDiffRing = new Float64Array(rmsLength);
        this.jillDiffRing = new Float64Array(rmsLength);
        this.currentJackPeriod = period0;
        this.currentJillPeriod = period0;

        this.barComponentFunc = barComponentValue(barComp);
        this.quoteComponentFunc = quoteComponentValue(quoteComp);
        this.tradeComponentFunc = tradeComponentValue(tradeComp);

        const resolvedParams: JackAndJillParams = {
            period0,
            rmsLength,
            barComponent: barComp,
            quoteComponent: quoteComp,
            tradeComponent: tradeComp,
        };
        this.mnemonicValue = jackAndJillMnemonic(resolvedParams);
        this.descriptionValue = `Jack and Jill ${this.mnemonicValue}`;
        this.mnemonicJill = jackAndJillJillMnemonic(resolvedParams);
        this.descriptionJill = `Jack and Jill contra-adaptive smoother ${this.mnemonicJill}`;
        this.mnemonicOsc = jackAndJillOscMnemonic(resolvedParams);
        this.descriptionOsc = `Jack and Jill oscillator ${this.mnemonicOsc}`;
        this.mnemonicBand = jackAndJillBandMnemonic(resolvedParams);
        this.descriptionBand = `Jack and Jill band ${this.mnemonicBand}`;

        this.reset();
    }

    public get mnemonic(): string {
        return this.mnemonicValue;
    }

    public get description(): string {
        return this.descriptionValue;
    }

    public get period0(): number {
        return this.parameters.period0;
    }

    public get rmsLength(): number {
        return this.parameters.rmsLength;
    }

    public get warmupBars(): number {
        return this.parameters.rmsLength;
    }

    public get samplesSeen(): number {
        return this.count;
    }

    public get jackPeriod(): number {
        return this.currentJackPeriod;
    }

    public get jillPeriod(): number {
        return this.currentJillPeriod;
    }

    public get jack(): number {
        return this.lastOutput.jack;
    }

    public get jill(): number {
        return this.lastOutput.jill;
    }

    public get osc(): number {
        return this.lastOutput.osc;
    }

    public get output(): JackAndJillResult {
        return this.lastOutput;
    }

    public get state(): JackAndJillState {
        return {
            acceptedSamples: this.count,
            diffCount: this.diffCount,
            jackPeriod: this.currentJackPeriod,
            jillPeriod: this.currentJillPeriod,
            jackRms: this.jackRms,
            jillRms: this.jillRms,
            jackRoc: this.jackRoc,
            jillRoc: this.jillRoc,
        };
    }

    public reset(): void {
        this.jackSmoother.reset();
        this.jillSmoother.reset();
        this.count = 0;
        this.currentJackPeriod = this.parameters.period0;
        this.currentJillPeriod = this.parameters.period0;
        this.jackRms = 0.0;
        this.jillRms = 0.0;
        this.jackRoc = 0.0;
        this.jillRoc = 0.0;
        this.previousJack = 0.0;
        this.previousJill = 0.0;
        this.hasPrevious = false;
        this.jackDiffRing.fill(0.0);
        this.jillDiffRing.fill(0.0);
        this.ringNext = 0;
        this.diffCount = 0;
        this.lastOutput = unavailableOutput();
    }

    public isPrimed(): boolean {
        return this.diffCount >= this.parameters.rmsLength;
    }

    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.JackAndJill,
            this.mnemonicValue,
            this.descriptionValue,
            [
                { mnemonic: this.mnemonicValue, description: this.descriptionValue },
                { mnemonic: this.mnemonicJill, description: this.descriptionJill },
                { mnemonic: this.mnemonicOsc, description: this.descriptionOsc },
                { mnemonic: this.mnemonicBand, description: this.descriptionBand },
            ],
        );
    }

    public update(candidate: number): JackAndJillResult {
        const sample = validateSample(candidate);
        if (Number.isNaN(sample)) {
            return unavailableOutput();
        }

        const jackPreview = this.jackSmoother.preview(sample, this.currentJackPeriod);
        const jillPreview = this.jillSmoother.preview(sample, this.currentJillPeriod);
        const jack = jackPreview.output;
        const jill = jillPreview.output;
        if (!Number.isFinite(jack) || !Number.isFinite(jill)) {
            throw new Error('smoother arithmetic overflowed');
        }

        if (!this.hasPrevious) {
            this.jackSmoother.commit(sample, jackPreview);
            this.jillSmoother.commit(sample, jillPreview);
            this.previousJack = jack;
            this.previousJill = jill;
            this.hasPrevious = true;
            this.count += 1;
            const unprimed = unavailableOutput();
            this.lastOutput = unprimed;
            return unprimed;
        }

        const jackDiff = jack - this.previousJack;
        const jillDiff = jill - this.previousJill;
        if (!Number.isFinite(jackDiff) || !Number.isFinite(jillDiff)) {
            throw new Error('difference arithmetic overflowed');
        }

        const capacity = this.parameters.rmsLength;
        const slot = this.ringNext;
        const prospectiveDiffCount = this.diffCount < capacity ? this.diffCount + 1 : capacity;

        if (prospectiveDiffCount < capacity) {
            this.jackSmoother.commit(sample, jackPreview);
            this.jillSmoother.commit(sample, jillPreview);
            this.previousJack = jack;
            this.previousJill = jill;
            this.jackDiffRing[slot] = jackDiff;
            this.jillDiffRing[slot] = jillDiff;
            this.ringNext = (slot + 1) % capacity;
            this.diffCount = prospectiveDiffCount;
            this.count += 1;
            const unprimed = unavailableOutput();
            this.lastOutput = unprimed;
            return unprimed;
        }

        let jackSumSq = 0.0 + jackDiff * jackDiff;
        let jillSumSq = 0.0 + jillDiff * jillDiff;
        for (let offset = 1; offset < capacity; offset += 1) {
            const ringIndex = (slot + capacity - offset) % capacity;
            const jackEntry = this.jackDiffRing[ringIndex];
            const jillEntry = this.jillDiffRing[ringIndex];
            jackSumSq = jackSumSq + jackEntry * jackEntry;
            jillSumSq = jillSumSq + jillEntry * jillEntry;
        }
        if (!Number.isFinite(jackSumSq) || !Number.isFinite(jillSumSq)) {
            throw new Error('rms sum of squares overflowed');
        }

        let nextJackRms = this.jackRms;
        if (jackSumSq !== 0.0) {
            nextJackRms = Math.sqrt(jackSumSq / capacity);
        }
        let nextJillRms = this.jillRms;
        if (jillSumSq !== 0.0) {
            nextJillRms = Math.sqrt(jillSumSq / capacity);
        }

        let nextJackRoc = this.jackRoc;
        if (nextJackRms !== 0.0) {
            nextJackRoc = Math.abs(jackDiff / nextJackRms);
        }
        if (nextJackRoc > ROC_CEILING) {
            nextJackRoc = ROC_CEILING;
        }

        let nextJillRoc = this.jillRoc;
        if (nextJillRms !== 0.0) {
            nextJillRoc = Math.abs(jillDiff / nextJillRms);
        }
        if (nextJillRoc > ROC_CEILING) {
            nextJillRoc = ROC_CEILING;
        }

        const jackFactor = 1.0 - PERIOD_FEEDBACK_WEIGHT * nextJackRoc;
        let nextJackPeriod = (this.parameters.period0 * jackFactor) * jackFactor;
        if (nextJackPeriod < MIN_PERIOD0) {
            nextJackPeriod = MIN_PERIOD0;
        }

        const jillFactor = 1.0 + PERIOD_FEEDBACK_WEIGHT * nextJillRoc;
        const nextJillPeriod = (this.parameters.period0 * jillFactor) * jillFactor;

        const osc = jack - jill;
        if (!Number.isFinite(nextJackPeriod) || !Number.isFinite(nextJillPeriod) || !Number.isFinite(osc)) {
            throw new Error('indicator arithmetic overflowed');
        }

        this.jackSmoother.commit(sample, jackPreview);
        this.jillSmoother.commit(sample, jillPreview);
        this.previousJack = jack;
        this.previousJill = jill;
        this.jackDiffRing[slot] = jackDiff;
        this.jillDiffRing[slot] = jillDiff;
        this.ringNext = (slot + 1) % capacity;
        this.diffCount = prospectiveDiffCount;
        this.count += 1;
        this.jackRms = nextJackRms;
        this.jillRms = nextJillRms;
        this.jackRoc = nextJackRoc;
        this.jillRoc = nextJillRoc;
        this.currentJackPeriod = nextJackPeriod;
        this.currentJillPeriod = nextJillPeriod;

        const computed: JackAndJillResult = { jack, jill, osc };
        this.lastOutput = computed;
        return computed;
    }

    private wrapEntity(timestamp: Date, computed: JackAndJillResult): IndicatorOutput {
        const s0 = new Scalar();
        s0.time = timestamp;
        s0.value = computed.jack;

        const s1 = new Scalar();
        s1.time = timestamp;
        s1.value = computed.jill;

        const s2 = new Scalar();
        s2.time = timestamp;
        s2.value = computed.osc;

        const band = new Band();
        band.time = timestamp;
        if (Number.isNaN(computed.jack) || Number.isNaN(computed.jill)) {
            band.lower = Number.NaN;
            band.upper = Number.NaN;
        } else {
            band.lower = Math.min(computed.jack, computed.jill);
            band.upper = Math.max(computed.jack, computed.jill);
        }

        return [s0, s1, s2, band];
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
