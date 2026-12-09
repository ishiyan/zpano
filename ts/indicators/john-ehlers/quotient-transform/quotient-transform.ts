import {
    DefaultBarComponent,
    barComponentMnemonic,
} from '../../../entities/bar-component';
import {
    DefaultQuoteComponent,
    quoteComponentMnemonic,
} from '../../../entities/quote-component';
import {
    DefaultTradeComponent,
    tradeComponentMnemonic,
} from '../../../entities/trade-component';
import { buildMetadata } from '../../core/build-metadata';
import { IndicatorIdentifier } from '../../core/indicator-identifier';
import { IndicatorMetadata } from '../../core/indicator-metadata';
import { LineIndicator } from '../../core/line-indicator';
import { QuotientTransformOutput } from './output';
import {
    DEFAULT_K,
    DEFAULT_LOWPASS_PERIOD,
    Params,
    QuotientTransformParams,
    defaultParams,
    formatNumber,
    quotientTransformMnemonic,
} from './params';

export {
    DEFAULT_K,
    DEFAULT_LOWPASS_PERIOD,
    Params,
    QuotientTransformOutput,
    QuotientTransformParams,
    defaultParams,
    formatNumber,
    quotientTransformMnemonic,
};

const HIGHPASS_PERIOD = 100.0;
const PEAK_DECAY = 0.991;
const MIN_LOWPASS_PERIOD = 2.0;
const WARMUP_BARS = 4;

const ALLOWED_KEYS = new Set<string>([
    'lowpassPeriod',
    'k',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

export interface QuotientTransformState {
    readonly samplesSeen: number;
    readonly price1: number;
    readonly price2: number;
    readonly hp1: number;
    readonly hp2: number;
    readonly filt1: number;
    readonly filt2: number;
    readonly peak: number;
    readonly normalized: number;
}

export interface ResolvedQuotientTransformParams {
    readonly lowpassPeriod: number;
    readonly k: number;
}

function validateLowpassPeriod(candidate: unknown): number {
    if (typeof candidate !== 'number' || !Number.isFinite(candidate) || candidate < MIN_LOWPASS_PERIOD) {
        throw new Error('lowpassPeriod must be finite and at least 2 bars');
    }
    return Object.is(candidate, -0) ? 0 : candidate;
}

function validateK(candidate: unknown): number {
    if (typeof candidate !== 'number' || !Number.isFinite(candidate) || candidate <= -1.0 || candidate >= 1.0) {
        throw new Error('k must be finite and strictly between -1 and 1');
    }
    return Object.is(candidate, -0) ? 0 : candidate;
}

function validateSample(candidate: unknown): number {
    if (typeof candidate !== 'number') {
        throw new Error('sample must be finite or NaN');
    }
    if (!Number.isFinite(candidate) && !Number.isNaN(candidate)) {
        throw new Error('sample must be finite or NaN');
    }
    return candidate;
}

/** Applies (x + k) / (k * x + 1) directly to an oscillator bounded in [-1, 1]. */
export function quotientTransform(normalizedInput: number, k: number = DEFAULT_K): number {
    const validatedK = validateK(k);
    if (typeof normalizedInput !== 'number') {
        throw new Error('normalizedInput must be in [-1, 1] or NaN');
    }
    if (Number.isNaN(normalizedInput)) {
        return Number.NaN;
    }
    if (!Number.isFinite(normalizedInput) || normalizedInput < -1.0 || normalizedInput > 1.0) {
        throw new Error('normalizedInput must be in [-1, 1] or NaN');
    }
    return (normalizedInput + validatedK) / (validatedK * normalizedInput + 1.0);
}

export const applyQuotientTransform = quotientTransform;

/** Ehlers' Quotient Transform / Early-Onset Trend Indicator (QUOTR, TASC August 2014). */
export class QuotientTransform extends LineIndicator {
    public readonly parameters: ResolvedQuotientTransformParams;

    private readonly hpGain: number;
    private readonly hpDecay: number;
    private readonly c1: number;
    private readonly c2: number;
    private readonly c3: number;

    private count = 0;
    private price1 = 0.0;
    private price2 = 0.0;
    private hp1 = 0.0;
    private hp2 = 0.0;
    private filt1 = 0.0;
    private filt2 = 0.0;
    private peak = 0.0;
    private normalized = 0.0;
    private currentValue = Number.NaN;

    public static default(): QuotientTransform {
        return new QuotientTransform(defaultParams());
    }

    public static fromParams(params?: QuotientTransformParams): QuotientTransform {
        return new QuotientTransform(params);
    }

    public constructor(params?: QuotientTransformParams) {
        super();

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

        const lowpassPeriod = validateLowpassPeriod(params?.lowpassPeriod ?? DEFAULT_LOWPASS_PERIOD);
        const k = validateK(params?.k ?? DEFAULT_K);

        const barComponent = params?.barComponent ?? DefaultBarComponent;
        const quoteComponent = params?.quoteComponent ?? DefaultQuoteComponent;
        const tradeComponent = params?.tradeComponent ?? DefaultTradeComponent;
        if (typeof barComponent !== 'number' || barComponentMnemonic(barComponent) === '??') {
            throw new Error('invalid barComponent');
        }
        if (typeof quoteComponent !== 'number' || quoteComponentMnemonic(quoteComponent) === '??') {
            throw new Error('invalid quoteComponent');
        }
        if (typeof tradeComponent !== 'number' || tradeComponentMnemonic(tradeComponent) === '??') {
            throw new Error('invalid tradeComponent');
        }

        const hpAngle = (Math.sqrt(2.0) * Math.PI) / HIGHPASS_PERIOD;
        const tangent = Math.tan(hpAngle / 2.0);
        const alpha1 = (2.0 * tangent) / (1.0 + tangent);
        const hpGain = 1.0 - alpha1 / 2.0;
        const hpDecay = 1.0 - alpha1;

        const angle = (Math.sqrt(2.0) * Math.PI) / lowpassPeriod;
        const a1 = Math.exp(-angle);
        const c2 = 2.0 * a1 * Math.cos(angle);
        const c3 = -a1 * a1;
        const c1 = 1.0 - c2 - c3;
        if (
            !Number.isFinite(hpGain) ||
            !Number.isFinite(hpDecay) ||
            !Number.isFinite(c1) ||
            !Number.isFinite(c2) ||
            !Number.isFinite(c3)
        ) {
            throw new Error('parameters must yield finite filter coefficients');
        }

        this.parameters = { lowpassPeriod, k };
        this.hpGain = hpGain;
        this.hpDecay = hpDecay;
        this.c1 = c1;
        this.c2 = c2;
        this.c3 = c3;

        this.mnemonic = quotientTransformMnemonic({
            lowpassPeriod,
            k,
            barComponent: params?.barComponent,
            quoteComponent: params?.quoteComponent,
            tradeComponent: params?.tradeComponent,
        });
        this.description = `Quotient Transform ${this.mnemonic}`;
        this.barComponent = params?.barComponent;
        this.quoteComponent = params?.quoteComponent;
        this.tradeComponent = params?.tradeComponent;
        this.reset();
    }

    /** Clears all streaming state while preserving configuration. */
    public reset(): void {
        this.count = 0;
        this.price1 = 0.0;
        this.price2 = 0.0;
        this.hp1 = 0.0;
        this.hp2 = 0.0;
        this.filt1 = 0.0;
        this.filt2 = 0.0;
        this.peak = 0.0;
        this.normalized = 0.0;
        this.currentValue = Number.NaN;
        this.primed = false;
    }

    public get lowpassPeriod(): number {
        return this.parameters.lowpassPeriod;
    }

    public get k(): number {
        return this.parameters.k;
    }

    public get warmupBars(): number {
        return WARMUP_BARS;
    }

    public get samplesSeen(): number {
        return this.count;
    }

    public get value(): number {
        return this.currentValue;
    }

    public get output(): number {
        return this.currentValue;
    }

    public get state(): QuotientTransformState {
        return {
            samplesSeen: this.count,
            price1: this.price1,
            price2: this.price2,
            hp1: this.hp1,
            hp2: this.hp2,
            filt1: this.filt1,
            filt2: this.filt2,
            peak: this.peak,
            normalized: this.normalized,
        };
    }

    /** Describes the output data of the indicator. */
    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.QuotientTransform,
            this.mnemonic,
            this.description,
            [{ mnemonic: this.mnemonic, description: this.description }],
        );
    }

    /** Updates the Quotient Transform indicator with one scalar observation. */
    public update(sample: number): number {
        const price = validateSample(sample);
        if (Number.isNaN(price)) {
            return Number.NaN;
        }

        let hp = 0.0;
        let filt = 0.0;
        let peak = 0.0;
        let normalized = this.normalized;

        if (this.count >= 2) {
            const secondDifference = price - 2.0 * this.price1 + this.price2;
            if (!Number.isFinite(secondDifference)) {
                throw new Error('second difference must be finite');
            }
            hp =
                this.hpGain * this.hpGain * secondDifference +
                2.0 * this.hpDecay * this.hp1 -
                this.hpDecay * this.hpDecay * this.hp2;
            if (!Number.isFinite(hp)) {
                throw new Error('highpass output must be finite');
            }

            const hpSum = hp + this.hp1;
            if (!Number.isFinite(hpSum)) {
                throw new Error('highpass input sum must be finite');
            }
            filt = (this.c1 * hpSum) / 2.0 + this.c2 * this.filt1 + this.c3 * this.filt2;
            if (!Number.isFinite(filt)) {
                throw new Error('supersmoother output must be finite');
            }

            peak = Math.max(PEAK_DECAY * this.peak, Math.abs(filt));
            if (peak !== 0.0) {
                normalized = filt / peak;
            }
        }

        const quotient = (normalized + this.parameters.k) / (this.parameters.k * normalized + 1.0);
        if (!Number.isFinite(quotient)) {
            throw new Error('quotient output must be finite');
        }

        this.price2 = this.price1;
        this.price1 = price;
        this.hp2 = this.hp1;
        this.hp1 = hp;
        this.filt2 = this.filt1;
        this.filt1 = filt;
        this.peak = peak;
        this.normalized = normalized;
        this.count += 1;

        if (this.count > WARMUP_BARS) {
            this.primed = true;
            this.currentValue = quotient;
            return quotient;
        }
        this.primed = false;
        this.currentValue = Number.NaN;
        return Number.NaN;
    }
}
