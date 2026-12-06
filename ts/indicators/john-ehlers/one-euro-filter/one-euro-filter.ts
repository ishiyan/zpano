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
import { OneEuroFilterOutput } from './output';
import {
    DEFAULT_BETA,
    DEFAULT_PERIOD_MIN,
    OneEuroFilterParams,
    Params,
    defaultParams,
    formatNumber,
    oneEuroFilterMnemonic,
} from './params';

export {
    DEFAULT_BETA,
    DEFAULT_PERIOD_MIN,
    OneEuroFilterOutput,
    OneEuroFilterParams,
    Params,
    defaultParams,
    formatNumber,
    oneEuroFilterMnemonic,
};

const PERIOD_DX = 10.0;
const WARMUP_BARS = 0;

const ALLOWED_KEYS = new Set<string>([
    'periodMin',
    'beta',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

export interface OneEuroFilterState {
    readonly samplesSeen: number;
    readonly previousPrice: number | null;
    readonly smoothedDx: number;
    readonly smoothed: number;
    readonly cutoff: number | null;
    readonly alpha: number | null;
}

export interface ResolvedOneEuroFilterParams {
    readonly periodMin: number;
    readonly beta: number;
}

function validatePeriodMin(candidate: unknown): number {
    if (typeof candidate !== 'number' || !Number.isFinite(candidate) || candidate <= 0.0) {
        throw new Error('periodMin must be finite and greater than zero');
    }
    return candidate;
}

function validateBeta(candidate: unknown): number {
    if (typeof candidate !== 'number' || !Number.isFinite(candidate)) {
        throw new Error('beta must be finite');
    }
    return candidate;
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

/** Ehlers' period-based One Euro Filter (OEF) indicator (TASC December 2025). */
export class OneEuroFilter extends LineIndicator {
    public readonly parameters: ResolvedOneEuroFilterParams;
    public readonly alphaDx: number;

    private count = 0;
    private priorPrice: number | null = null;
    private derivativeEma = 0.0;
    private smoothedPrice = Number.NaN;
    private currentValue = Number.NaN;
    private currentCutoff: number | null = null;
    private currentAlpha: number | null = null;

    public static default(): OneEuroFilter {
        return new OneEuroFilter(defaultParams());
    }

    public static fromParams(params?: OneEuroFilterParams): OneEuroFilter {
        return new OneEuroFilter(params);
    }

    public constructor(params?: OneEuroFilterParams) {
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

        const periodMin = validatePeriodMin(params?.periodMin ?? DEFAULT_PERIOD_MIN);
        const beta = validateBeta(params?.beta ?? DEFAULT_BETA);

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

        this.parameters = { periodMin, beta };
        this.alphaDx = (2.0 * Math.PI) / (4.0 * Math.PI + PERIOD_DX);

        this.mnemonic = oneEuroFilterMnemonic({
            periodMin,
            beta,
            barComponent: params?.barComponent,
            quoteComponent: params?.quoteComponent,
            tradeComponent: params?.tradeComponent,
        });
        this.description = `One Euro filter ${this.mnemonic}`;
        this.barComponent = params?.barComponent;
        this.quoteComponent = params?.quoteComponent;
        this.tradeComponent = params?.tradeComponent;
        this.reset();
    }

    /** Clears all streaming state while preserving configuration. */
    public reset(): void {
        this.count = 0;
        this.priorPrice = null;
        this.derivativeEma = 0.0;
        this.smoothedPrice = Number.NaN;
        this.currentValue = Number.NaN;
        this.currentCutoff = null;
        this.currentAlpha = null;
        this.primed = false;
    }

    public get periodMin(): number {
        return this.parameters.periodMin;
    }

    public get beta(): number {
        return this.parameters.beta;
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

    public get smoothedDx(): number {
        return this.derivativeEma;
    }

    public get cutoff(): number | null {
        return this.currentCutoff;
    }

    public get alpha(): number | null {
        return this.currentAlpha;
    }

    public get state(): OneEuroFilterState {
        return {
            samplesSeen: this.count,
            previousPrice: this.priorPrice,
            smoothedDx: this.derivativeEma,
            smoothed: this.smoothedPrice,
            cutoff: this.currentCutoff,
            alpha: this.currentAlpha,
        };
    }

    /** Describes the output data of the indicator. */
    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.OneEuroFilter,
            this.mnemonic,
            this.description,
            [{ mnemonic: this.mnemonic, description: this.description }],
        );
    }

    /** Updates the One Euro Filter with one scalar observation. */
    public update(sample: number): number {
        const price = validateSample(sample);
        if (Number.isNaN(price)) {
            return Number.NaN;
        }

        if (this.priorPrice === null) {
            this.priorPrice = price;
            this.derivativeEma = 0.0;
            this.smoothedPrice = price;
            this.currentValue = price;
            this.currentCutoff = null;
            this.currentAlpha = null;
            this.count = 1;
            this.primed = true;
            return price;
        }

        const diff = price - this.priorPrice;
        const smoothedDx = this.alphaDx * diff + (1.0 - this.alphaDx) * this.derivativeEma;
        const cutoff = this.parameters.periodMin + this.parameters.beta * Math.abs(smoothedDx);
        if (!Number.isFinite(smoothedDx) || !Number.isFinite(cutoff) || cutoff <= 0.0) {
            throw new Error('adaptive cutoff must be finite and greater than zero');
        }

        const alpha = (2.0 * Math.PI) / (4.0 * Math.PI + cutoff);
        const smoothed = alpha * price + (1.0 - alpha) * this.smoothedPrice;
        if (!Number.isFinite(smoothed)) {
            throw new Error('filtered output must be finite');
        }

        this.priorPrice = price;
        this.derivativeEma = smoothedDx;
        this.smoothedPrice = smoothed;
        this.currentValue = smoothed;
        this.currentCutoff = cutoff;
        this.currentAlpha = alpha;
        this.count += 1;
        this.primed = true;
        return smoothed;
    }
}
