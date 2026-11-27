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
import { HurstCoefficientOutput } from './output';
import {
    HurstCoefficientParams,
    defaultParams,
    formatNumber,
    hurstCoefficientMnemonic,
} from './params';

export {
    HurstCoefficientOutput,
    HurstCoefficientParams,
    defaultParams,
    formatNumber,
    hurstCoefficientMnemonic,
};

const SQRT_TWO_PI = Math.sqrt(2.0) * Math.PI;
const LN_TWO = Math.log(2.0);
const MIN_SMOOTHING_PERIOD = 2.0;

const ALLOWED_KEYS = new Set<string>([
    'length',
    'smoothingPeriod',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

export interface HurstCoefficientState {
    readonly acceptedSamples: number;
    readonly n1: number;
    readonly n2: number;
    readonly n3: number;
    readonly dimension: number;
    readonly hurst: number;
    readonly value: number;
    readonly dimensionUpdated: boolean;
}

export interface ResolvedHurstCoefficientParams {
    readonly length: number;
    readonly smoothingPeriod: number;
}

function validateEvenLength(candidate: unknown): number {
    if (
        typeof candidate !== 'number' ||
        !Number.isSafeInteger(candidate) ||
        candidate < 2 ||
        candidate % 2 !== 0
    ) {
        throw new Error('length must be an even integer >= 2');
    }
    return candidate;
}

function validateReal(candidate: unknown, name: string, minimum: number): number {
    if (typeof candidate !== 'number' || !Number.isFinite(candidate) || candidate < minimum) {
        throw new Error(`${name} must be a finite real >= ${minimum}`);
    }
    return candidate;
}

function superSmootherCoefficients(smoothingPeriod: number): readonly [number, number, number] {
    const angle = SQRT_TWO_PI / smoothingPeriod;
    const aFactor = Math.exp(-angle);
    const c2 = 2.0 * aFactor * Math.cos(angle);
    const c3 = -aFactor * aFactor;
    const c1 = 1.0 - c2 - c3;
    if (
        !(
            aFactor > 0.0 &&
            aFactor < 1.0 &&
            c1 > 0.0 &&
            Number.isFinite(c1) &&
            Number.isFinite(c2) &&
            Number.isFinite(c3)
        )
    ) {
        throw new Error('smoothing period must yield resolvable stable coefficients');
    }
    return [c1, c2, c3];
}

function validateSample(candidate: unknown): number {
    if (typeof candidate !== 'number') {
        throw new Error('sample must be a number');
    }
    if (!Number.isFinite(candidate) && !Number.isNaN(candidate)) {
        throw new Error('sample must be finite or NaN');
    }
    return candidate;
}

/**
 * Ehlers' Hurst Coefficient (`HURST`) from Cycle Analytics for Traders, Chapter 6, Listing 6-1.
 */
export class HurstCoefficient extends LineIndicator {
    public readonly parameters: ResolvedHurstCoefficientParams;

    private readonly halfLength: number;
    private readonly c1: number;
    private readonly c2: number;
    private readonly c3: number;
    private readonly history: Float64Array;

    private count = 0;
    private n1 = 0.0;
    private n2 = 0.0;
    private n3 = 0.0;
    private dimension = 0.0;
    private hurst = 0.0;
    private y1 = 0.0;
    private y2 = 0.0;
    private dimensionUpdated = false;
    private currentValue = Number.NaN;

    public static default(): HurstCoefficient {
        return new HurstCoefficient(defaultParams());
    }

    public static fromParams(params?: HurstCoefficientParams): HurstCoefficient {
        return new HurstCoefficient(params);
    }

    public constructor(params?: HurstCoefficientParams) {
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

        const length = validateEvenLength(params?.length ?? 30);
        const smoothingPeriod = validateReal(
            params?.smoothingPeriod ?? 20.0,
            'smoothingPeriod',
            MIN_SMOOTHING_PERIOD,
        );
        const [c1, c2, c3] = superSmootherCoefficients(smoothingPeriod);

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

        this.parameters = { length, smoothingPeriod };
        this.halfLength = length / 2;
        this.c1 = c1;
        this.c2 = c2;
        this.c3 = c3;
        this.history = new Float64Array(length);

        this.mnemonic = hurstCoefficientMnemonic({
            length,
            smoothingPeriod,
            barComponent: params?.barComponent,
            quoteComponent: params?.quoteComponent,
            tradeComponent: params?.tradeComponent,
        });
        this.description = `Hurst Coefficient ${this.mnemonic}`;
        this.barComponent = params?.barComponent;
        this.quoteComponent = params?.quoteComponent;
        this.tradeComponent = params?.tradeComponent;
        this.reset();
    }

    /** Clears streaming state while preserving configuration and coefficients. */
    public reset(): void {
        this.history.fill(0.0);
        this.count = 0;
        this.n1 = 0.0;
        this.n2 = 0.0;
        this.n3 = 0.0;
        this.dimension = 0.0;
        this.hurst = 0.0;
        this.y1 = 0.0;
        this.y2 = 0.0;
        this.dimensionUpdated = false;
        this.currentValue = Number.NaN;
        this.primed = false;
    }

    public get length(): number {
        return this.parameters.length;
    }

    public get smoothingPeriod(): number {
        return this.parameters.smoothingPeriod;
    }

    public get warmupBars(): number {
        return this.parameters.length;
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

    public get state(): HurstCoefficientState {
        return {
            acceptedSamples: this.count,
            n1: this.n1,
            n2: this.n2,
            n3: this.n3,
            dimension: this.dimension,
            hurst: this.hurst,
            value: this.y1,
            dimensionUpdated: this.dimensionUpdated,
        };
    }

    /** Describes the output data of the indicator. */
    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.HurstCoefficient,
            this.mnemonic,
            this.description,
            [{ mnemonic: this.mnemonic, description: this.description }],
        );
    }

    /** Updates the Hurst Coefficient with one scalar observation. */
    public update(sample: number): number {
        const price = validateSample(sample);
        if (Number.isNaN(price)) {
            return Number.NaN;
        }

        const windowLength = this.parameters.length;
        const half = this.halfLength;

        let recentHigh = price;
        let recentLow = price;
        for (let index = 1; index < half; index += 1) {
            const entry = this.history[index - 1];
            if (entry > recentHigh) {
                recentHigh = entry;
            }
            if (entry < recentLow) {
                recentLow = entry;
            }
        }
        const n1 = (recentHigh - recentLow) / half;

        let olderHigh = this.history[half - 1];
        let olderLow = olderHigh;
        for (let index = half + 1; index < windowLength; index += 1) {
            const entry = this.history[index - 1];
            if (entry > olderHigh) {
                olderHigh = entry;
            }
            if (entry < olderLow) {
                olderLow = entry;
            }
        }
        const n2 = (olderHigh - olderLow) / half;

        const fullHigh = olderHigh > recentHigh ? olderHigh : recentHigh;
        const fullLow = olderLow < recentLow ? olderLow : recentLow;
        const n3 = (fullHigh - fullLow) / windowLength;

        let dimension = this.dimension;
        const updated = n1 > 0.0 && n2 > 0.0 && n3 > 0.0;
        if (updated) {
            dimension = 0.5 * ((Math.log(n1 + n2) - Math.log(n3)) / LN_TWO + this.dimension);
        }
        const hurst = 2.0 - dimension;
        const candidateValue =
            (this.c1 * (hurst + this.hurst)) / 2.0 + this.c2 * this.y1 + this.c3 * this.y2;

        if (
            !Number.isFinite(n1) ||
            !Number.isFinite(n2) ||
            !Number.isFinite(n3) ||
            !Number.isFinite(dimension) ||
            !Number.isFinite(hurst) ||
            !Number.isFinite(candidateValue)
        ) {
            throw new Error('indicator arithmetic overflowed');
        }

        this.history.copyWithin(1, 0, windowLength - 1);
        this.history[0] = price;
        this.n1 = n1;
        this.n2 = n2;
        this.n3 = n3;
        this.dimension = dimension;
        this.hurst = hurst;
        this.dimensionUpdated = updated;
        this.y2 = this.y1;
        this.y1 = candidateValue;
        this.count += 1;

        if (this.count > windowLength) {
            this.primed = true;
            this.currentValue = candidateValue;
            return candidateValue;
        }

        this.primed = false;
        this.currentValue = Number.NaN;
        return Number.NaN;
    }
}
