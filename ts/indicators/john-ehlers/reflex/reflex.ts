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
import { ReflexOutput } from './output';
import { ReflexParams, defaultParams, reflexMnemonic } from './params';

export { ReflexOutput, ReflexParams, defaultParams, reflexMnemonic };

const SQRT_TWO = Math.sqrt(2.0);
const PI = Math.PI;

const ALLOWED_KEYS = new Set<string>([
    'length',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

/** Immutable diagnostic snapshot of committed internal Reflex state. */
export interface ReflexState {
    readonly filtered: number;
    readonly slope: number;
    readonly rawAverage: number;
    readonly meanSquare: number;
    readonly reflex: number;
}

/** Resolved numeric parameters for Reflex. */
export interface ResolvedReflexParams {
    readonly length: number;
}

function emptyState(): ReflexState {
    return {
        filtered: Number.NaN,
        slope: Number.NaN,
        rawAverage: Number.NaN,
        meanSquare: 0.0,
        reflex: Number.NaN,
    };
}

function validateLength(candidate: unknown): number {
    if (typeof candidate !== 'number' || !Number.isInteger(candidate) || candidate < 1) {
        throw new Error('length must be a positive integer');
    }
    return candidate;
}

function superSmootherCoefficients(length: number): readonly [number, number, number] {
    const smoothingPeriod = 0.5 * length;
    const angle = (SQRT_TWO * PI) / smoothingPeriod;
    const a1 = Math.exp(-angle);
    const b1 = 2.0 * a1 * Math.cos(angle);
    const c2 = b1;
    const c3 = -a1 * a1;
    const c1 = 1.0 - c2 - c3;
    if (
        !(
            a1 > 0.0 &&
            a1 < 1.0 &&
            c1 > 0.0 &&
            Number.isFinite(c1) &&
            Number.isFinite(c2) &&
            Number.isFinite(c3)
        )
    ) {
        throw new Error('length must produce numerically resolvable stable smoother coefficients');
    }
    return [c1, c2, c3];
}

function validateSample(candidate: unknown): number {
    if (typeof candidate !== 'number') {
        throw new Error('sample must be a real number; NaN may mark missing data');
    }
    if (!Number.isFinite(candidate) && !Number.isNaN(candidate)) {
        throw new Error('sample must be finite or NaN');
    }
    return candidate;
}

/**
 * Ehlers' Reflex (`REFL`) chord-detrended, RMS-normalized oscillator from TASC February 2020.
 */
export class Reflex extends LineIndicator {
    public readonly parameters: ResolvedReflexParams;

    private readonly c1: number;
    private readonly c2: number;
    private readonly c3: number;
    private readonly filterRing: Float64Array;

    private filterHead = 0;
    private filterCount = 0;
    private acceptedSamples = 0;
    private previousPrice = 0.0;
    private filt1 = 0.0;
    private filt2 = 0.0;
    private meanSquare = 0.0;
    private lastOutput = 0.0;
    private currentValue = Number.NaN;
    private stateSnapshot: ReflexState = emptyState();

    public static default(): Reflex {
        return new Reflex(defaultParams());
    }

    public static fromParams(params?: ReflexParams): Reflex {
        return new Reflex(params);
    }

    public constructor(params?: ReflexParams) {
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

        const length = validateLength(params?.length ?? 20);
        const [c1, c2, c3] = superSmootherCoefficients(length);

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

        this.parameters = { length };
        this.c1 = c1;
        this.c2 = c2;
        this.c3 = c3;
        this.filterRing = new Float64Array(length);

        this.mnemonic = reflexMnemonic({
            length,
            barComponent: params?.barComponent,
            quoteComponent: params?.quoteComponent,
            tradeComponent: params?.tradeComponent,
        });
        this.description = `Reflex ${this.mnemonic}`;
        this.barComponent = params?.barComponent;
        this.quoteComponent = params?.quoteComponent;
        this.tradeComponent = params?.tradeComponent;
        this.reset();
    }

    /** Clears streaming state while preserving configuration and coefficients. */
    public reset(): void {
        this.filterRing.fill(0.0);
        this.filterHead = 0;
        this.filterCount = 0;
        this.acceptedSamples = 0;
        this.previousPrice = 0.0;
        this.filt1 = 0.0;
        this.filt2 = 0.0;
        this.meanSquare = 0.0;
        this.lastOutput = 0.0;
        this.currentValue = Number.NaN;
        this.primed = false;
        this.stateSnapshot = emptyState();
    }

    public get length(): number {
        return this.parameters.length;
    }

    public get smoothingPeriod(): number {
        return 0.5 * this.parameters.length;
    }

    public get warmupBars(): number {
        return this.parameters.length + 1;
    }

    public get samplesSeen(): number {
        return this.acceptedSamples;
    }

    public get value(): number {
        return this.currentValue;
    }

    public get output(): number {
        return this.currentValue;
    }

    public get state(): ReflexState {
        return this.stateSnapshot;
    }

    /** Describes the output data of the indicator. */
    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.Reflex,
            this.mnemonic,
            this.description,
            [{ mnemonic: this.mnemonic, description: this.description }],
        );
    }

    /** Consumes one scalar sample and returns the published Reflex value. */
    public update(sample: number): number {
        const price = validateSample(sample);
        if (Number.isNaN(price)) {
            return Number.NaN;
        }

        if (this.acceptedSamples === 0) {
            this.previousPrice = price;
            this.acceptedSamples = 1;
            this.currentValue = Number.NaN;
            return Number.NaN;
        }

        const pricePair = price + this.previousPrice;
        const filtered = (this.c1 * pricePair) / 2.0 + this.c2 * this.filt1 + this.c3 * this.filt2;
        if (!Number.isFinite(pricePair) || !Number.isFinite(filtered)) {
            throw new Error('SuperSmoother arithmetic must remain finite');
        }

        const length = this.parameters.length;
        let slope = Number.NaN;
        let rawAverage = Number.NaN;
        let meanSquare = this.meanSquare;
        let publishedValue = Number.NaN;
        let storedOutput = this.lastOutput;
        let isPrimedNow = this.primed;

        if (this.filterCount === length) {
            const oldestIndex = (this.filterHead + 1) % length;
            slope = (this.filterRing[oldestIndex] - filtered) / length;
            let total = 0.0;
            let cursor = this.filterHead;
            for (let count = 1; count <= length; count += 1) {
                const lagFiltered = this.filterRing[cursor];
                total = total + (filtered + count * slope) - lagFiltered;
                cursor = cursor === 0 ? length - 1 : cursor - 1;
            }
            rawAverage = total / length;
            meanSquare = 0.04 * rawAverage * rawAverage + 0.96 * this.meanSquare;
            if (
                !Number.isFinite(slope) ||
                !Number.isFinite(rawAverage) ||
                !Number.isFinite(meanSquare)
            ) {
                throw new Error('distance sum and mean square must remain finite');
            }
            if (meanSquare !== 0.0) {
                storedOutput = rawAverage / Math.sqrt(meanSquare);
            }
            publishedValue = storedOutput;
            if (!Number.isFinite(publishedValue)) {
                throw new Error('normalized output must remain finite');
            }
            isPrimedNow = true;
        }

        const nextHead = this.filterCount === 0 ? 0 : (this.filterHead + 1) % length;
        const nextCount = this.filterCount < length ? this.filterCount + 1 : length;

        this.filterRing[nextHead] = filtered;
        this.filterHead = nextHead;
        this.filterCount = nextCount;
        this.primed = isPrimedNow;
        this.previousPrice = price;
        this.acceptedSamples += 1;
        this.filt2 = this.filt1;
        this.filt1 = filtered;
        this.meanSquare = meanSquare;
        this.lastOutput = storedOutput;
        this.currentValue = publishedValue;
        this.stateSnapshot = {
            filtered,
            slope,
            rawAverage,
            meanSquare,
            reflex: publishedValue,
        };
        return publishedValue;
    }
}
