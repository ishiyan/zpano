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
    DEFAULT_LENGTH,
    DEFAULT_SMOOTH_PERIOD,
    DEFAULT_TRIGGER_PERIOD,
    ReversionIndexParams,
    defaultParams,
    reversionIndexBandMnemonic,
    reversionIndexMnemonic,
    reversionIndexSmoothMnemonic,
    reversionIndexTriggerMnemonic,
} from './params';

export { ReversionIndexOutput } from './output';
export {
    DEFAULT_LENGTH,
    DEFAULT_SMOOTH_PERIOD,
    DEFAULT_TRIGGER_PERIOD,
    Params,
    ReversionIndexParams,
    defaultParams,
    formatNumber,
    reversionIndexBandMnemonic,
    reversionIndexMnemonic,
    reversionIndexSmoothMnemonic,
    reversionIndexTriggerMnemonic,
} from './params';

const MIN_LENGTH = 1;
const ARTICLE_SQRT_TWO = 1.414;
const ARTICLE_PI_LITERAL = 3.14159;
const DEG_TO_RAD = Math.PI / 180.0;

const ALLOWED_KEYS = new Set<string>([
    'length',
    'smoothPeriod',
    'triggerPeriod',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

/** Three scalar outputs produced on a single sample by ReversionIndex. */
export interface ReversionIndexResult {
    readonly ratio: number;
    readonly smooth: number;
    readonly trigger: number;
}

/** Immutable diagnostic snapshot of committed internal ReversionIndex state. */
export interface ReversionIndexState {
    readonly acceptedSamples: number;
    readonly windowCount: number;
    readonly retainedRatio: number;
    readonly smoothValidBars: number;
    readonly triggerValidBars: number;
}

/** Resolved, validated parameter values stored on ReversionIndex. */
export interface ResolvedReversionIndexParams {
    readonly length: number;
    readonly smoothPeriod: number;
    readonly triggerPeriod: number;
}

function unavailableOutput(): ReversionIndexResult {
    return {
        ratio: Number.NaN,
        smooth: Number.NaN,
        trigger: Number.NaN,
    };
}

function validateLength(candidate: unknown): number {
    if (typeof candidate !== 'number' || !Number.isInteger(candidate) || candidate < MIN_LENGTH) {
        throw new Error('length must be an integer >= 1');
    }
    return candidate;
}

function validatePeriod(candidate: unknown, name: string): number {
    if (typeof candidate !== 'number' || !Number.isFinite(candidate) || candidate <= 0.0) {
        throw new Error(`${name} must be finite and > 0`);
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
    const poleRadius = Math.exp((-ARTICLE_SQRT_TWO * ARTICLE_PI_LITERAL) / period);
    let coeffC1 = 0.0;
    if (poleRadius !== 0.0) {
        const angle = ((ARTICLE_SQRT_TWO * 180.0) / period) * DEG_TO_RAD;
        coeffC1 = 2.0 * poleRadius * Math.cos(angle);
    }
    const coeffC2 = poleRadius * poleRadius;
    const coeffA0 = (1.0 - coeffC1 + coeffC2) / 2.0;
    return [coeffA0, coeffC1, coeffC2];
}

class SuperSmoother {
    private readonly coeffA0: number;
    private readonly coeffC1: number;
    private readonly coeffC2: number;
    private validBarsCount = 0;
    private previousInput = 0.0;
    private previousOutput1 = 0.0;
    private previousOutput2 = 0.0;

    public constructor(period: number) {
        const [a0, c1, c2] = superSmootherCoefficients(period);
        this.coeffA0 = a0;
        this.coeffC1 = c1;
        this.coeffC2 = c2;
    }

    public get validBars(): number {
        return this.validBarsCount;
    }

    public reset(): void {
        this.validBarsCount = 0;
        this.previousInput = 0.0;
        this.previousOutput1 = 0.0;
        this.previousOutput2 = 0.0;
    }

    public preview(value: number): number {
        if (this.validBarsCount + 1 < 4) {
            return value;
        }
        return (
            this.coeffA0 * (value + this.previousInput) +
            this.coeffC1 * this.previousOutput1 -
            this.coeffC2 * this.previousOutput2
        );
    }

    public commit(value: number, output: number): void {
        this.validBarsCount += 1;
        this.previousInput = value;
        this.previousOutput2 = this.previousOutput1;
        this.previousOutput1 = output;
    }
}

/** John F. Ehlers' Reversion Index (REVI) indicator (TASC January 2026). */
export class ReversionIndex implements Indicator {
    public readonly parameters: ResolvedReversionIndexParams;

    private readonly mnemonicValue: string;
    private readonly descriptionValue: string;
    private readonly mnemonicSmooth: string;
    private readonly descriptionSmooth: string;
    private readonly mnemonicTrigger: string;
    private readonly descriptionTrigger: string;
    private readonly mnemonicBand: string;
    private readonly descriptionBand: string;

    private readonly barComponentFunc: (bar: Bar) => number;
    private readonly quoteComponentFunc: (quote: Quote) => number;
    private readonly tradeComponentFunc: (trade: Trade) => number;

    private readonly smoothSmoother: SuperSmoother;
    private readonly triggerSmoother: SuperSmoother;
    private readonly prices: Float64Array;

    private nextSlot = 0;
    private windowCount = 0;
    private acceptedCount = 0;
    private retainedRatio = 0.0;
    private latestOutput: ReversionIndexResult = unavailableOutput();

    public static default(): ReversionIndex {
        return new ReversionIndex(defaultParams());
    }

    public static fromParams(params?: ReversionIndexParams): ReversionIndex {
        return new ReversionIndex(params);
    }

    public constructor(params?: ReversionIndexParams) {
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

        const length = validateLength(params?.length ?? DEFAULT_LENGTH);
        const smoothPeriod = validatePeriod(
            params?.smoothPeriod ?? DEFAULT_SMOOTH_PERIOD,
            'smoothPeriod',
        );
        const triggerPeriod = validatePeriod(
            params?.triggerPeriod ?? DEFAULT_TRIGGER_PERIOD,
            'triggerPeriod',
        );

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

        this.parameters = { length, smoothPeriod, triggerPeriod };
        this.smoothSmoother = new SuperSmoother(smoothPeriod);
        this.triggerSmoother = new SuperSmoother(triggerPeriod);
        this.prices = new Float64Array(length + 1);

        this.barComponentFunc = barComponentValue(barComp);
        this.quoteComponentFunc = quoteComponentValue(quoteComp);
        this.tradeComponentFunc = tradeComponentValue(tradeComp);

        const resolvedParams: ReversionIndexParams = {
            length,
            smoothPeriod,
            triggerPeriod,
            barComponent: barComp,
            quoteComponent: quoteComp,
            tradeComponent: tradeComp,
        };
        this.mnemonicValue = reversionIndexMnemonic(resolvedParams);
        this.descriptionValue = `Reversion Index ${this.mnemonicValue}`;
        this.mnemonicSmooth = reversionIndexSmoothMnemonic(resolvedParams);
        this.descriptionSmooth = `Reversion Index smooth ${this.mnemonicSmooth}`;
        this.mnemonicTrigger = reversionIndexTriggerMnemonic(resolvedParams);
        this.descriptionTrigger = `Reversion Index trigger ${this.mnemonicTrigger}`;
        this.mnemonicBand = reversionIndexBandMnemonic(resolvedParams);
        this.descriptionBand = `Reversion Index band ${this.mnemonicBand}`;

        this.reset();
    }

    public get mnemonic(): string {
        return this.mnemonicValue;
    }

    public get description(): string {
        return this.descriptionValue;
    }

    public get length(): number {
        return this.parameters.length;
    }

    public get smoothPeriod(): number {
        return this.parameters.smoothPeriod;
    }

    public get triggerPeriod(): number {
        return this.parameters.triggerPeriod;
    }

    public get warmupBars(): number {
        return this.parameters.length;
    }

    public get samplesSeen(): number {
        return this.acceptedCount;
    }

    public get ratio(): number {
        return this.latestOutput.ratio;
    }

    public get smooth(): number {
        return this.latestOutput.smooth;
    }

    public get trigger(): number {
        return this.latestOutput.trigger;
    }

    public get lastOutput(): ReversionIndexResult {
        return this.latestOutput;
    }

    public get state(): ReversionIndexState {
        return {
            acceptedSamples: this.acceptedCount,
            windowCount: this.windowCount,
            retainedRatio: this.retainedRatio,
            smoothValidBars: this.smoothSmoother.validBars,
            triggerValidBars: this.triggerSmoother.validBars,
        };
    }

    public reset(): void {
        this.smoothSmoother.reset();
        this.triggerSmoother.reset();
        this.prices.fill(0.0);
        this.nextSlot = 0;
        this.windowCount = 0;
        this.acceptedCount = 0;
        this.retainedRatio = 0.0;
        this.latestOutput = unavailableOutput();
    }

    public isPrimed(): boolean {
        return this.windowCount >= this.prices.length;
    }

    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.ReversionIndex,
            this.mnemonicValue,
            this.descriptionValue,
            [
                { mnemonic: this.mnemonicValue, description: this.descriptionValue },
                { mnemonic: this.mnemonicSmooth, description: this.descriptionSmooth },
                { mnemonic: this.mnemonicTrigger, description: this.descriptionTrigger },
                { mnemonic: this.mnemonicBand, description: this.descriptionBand },
            ],
        );
    }

    public update(candidate: number): ReversionIndexResult {
        const sample = validateSample(candidate);
        if (Number.isNaN(sample)) {
            return unavailableOutput();
        }

        const capacity = this.prices.length;
        const slot = this.nextSlot;

        if (this.windowCount < this.parameters.length) {
            this.prices[slot] = sample;
            this.nextSlot = (slot + 1) % capacity;
            this.windowCount += 1;
            this.acceptedCount += 1;
            const unprimed = unavailableOutput();
            this.latestOutput = unprimed;
            return unprimed;
        }

        let deltaSum = 0.0;
        let absDeltaSum = 0.0;
        for (let offset = 0; offset < this.parameters.length; offset += 1) {
            const current =
                offset === 0 ? sample : this.prices[(slot + capacity - offset) % capacity];
            const previous = this.prices[(slot + capacity - offset - 1) % capacity];

            // Preserve exact published parenthesization: (deltaSum + current) - previous.
            deltaSum = (deltaSum + current) - previous;
            absDeltaSum = absDeltaSum + Math.abs(current - previous);
        }

        if (!Number.isFinite(deltaSum) || !Number.isFinite(absDeltaSum)) {
            throw new Error('displacement window arithmetic overflowed');
        }

        let nextRatio = this.retainedRatio;
        if (absDeltaSum !== 0.0) {
            nextRatio = deltaSum / absDeltaSum;
        }
        if (!Number.isFinite(nextRatio)) {
            throw new Error('reversion ratio arithmetic overflowed');
        }

        const smooth = this.smoothSmoother.preview(nextRatio);
        const trigger = this.triggerSmoother.preview(nextRatio);
        if (!Number.isFinite(smooth) || !Number.isFinite(trigger)) {
            throw new Error('smoother arithmetic overflowed');
        }

        this.prices[slot] = sample;
        this.nextSlot = (slot + 1) % capacity;
        this.windowCount = capacity;
        this.acceptedCount += 1;
        this.retainedRatio = nextRatio;
        this.smoothSmoother.commit(nextRatio, smooth);
        this.triggerSmoother.commit(nextRatio, trigger);

        const computed: ReversionIndexResult = {
            ratio: nextRatio,
            smooth,
            trigger,
        };
        this.latestOutput = computed;
        return computed;
    }

    private wrapEntity(timestamp: Date, computed: ReversionIndexResult): IndicatorOutput {
        const s0 = new Scalar();
        s0.time = timestamp;
        s0.value = computed.ratio;

        const s1 = new Scalar();
        s1.time = timestamp;
        s1.value = computed.smooth;

        const s2 = new Scalar();
        s2.time = timestamp;
        s2.value = computed.trigger;

        const band = new Band();
        band.time = timestamp;
        if (Number.isNaN(computed.smooth) || Number.isNaN(computed.trigger)) {
            band.lower = Number.NaN;
            band.upper = Number.NaN;
        } else {
            band.lower = Math.min(computed.smooth, computed.trigger);
            band.upper = Math.max(computed.smooth, computed.trigger);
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
