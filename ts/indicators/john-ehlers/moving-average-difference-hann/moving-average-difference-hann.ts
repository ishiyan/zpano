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
import { MovingAverageDifferenceHannOutput } from './output';
import {
    MovingAverageDifferenceHannParams,
    defaultParams,
    formatNumber,
    movingAverageDifferenceHannMnemonic,
} from './params';

export {
    MovingAverageDifferenceHannOutput,
    MovingAverageDifferenceHannParams,
    defaultParams,
    formatNumber,
    movingAverageDifferenceHannMnemonic,
};

const MAX_WINDOW_LENGTH = 1_000_000;
const DEGREES_TO_RADIANS = Math.PI / 180.0;

const ALLOWED_KEYS = new Set<string>([
    'shortLength',
    'dominantCycle',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

/** Immutable diagnostic snapshot of committed internal MADH state. */
export interface MovingAverageDifferenceHannState {
    readonly shortFilter: number;
    readonly longFilter: number;
    readonly difference: number;
    readonly madh: number;
}

/** Resolved numeric parameters for MovingAverageDifferenceHann. */
export interface ResolvedMovingAverageDifferenceHannParams {
    readonly shortLength: number;
    readonly dominantCycle: number;
    readonly longLength: number;
}

export interface HannKernel {
    readonly weights: Float64Array;
    readonly coefficient: number;
}

function emptyState(): MovingAverageDifferenceHannState {
    return {
        shortFilter: Number.NaN,
        longFilter: Number.NaN,
        difference: Number.NaN,
        madh: 0.0,
    };
}

/** Builds the 1-based interior Hann FIR weights and normalization coefficient. */
export function buildHannKernel(windowLength: number): HannKernel {
    const weights = new Float64Array(windowLength);
    let coefficient = 0.0;
    const denominator = windowLength + 1;
    for (let count = 1; count <= windowLength; count++) {
        const angleRadians = ((360.0 * count) / denominator) * DEGREES_TO_RADIANS;
        const weight = 1.0 - Math.cos(angleRadians);
        weights[count - 1] = weight;
        coefficient = coefficient + weight;
    }
    return { weights, coefficient };
}

function validateShortLength(candidate: unknown): number {
    if (
        typeof candidate !== 'number' ||
        !Number.isInteger(candidate) ||
        candidate < 1 ||
        candidate > MAX_WINDOW_LENGTH
    ) {
        throw new Error('shortLength must be a positive integer');
    }
    return candidate;
}

function validateDominantCycle(candidate: unknown): number {
    if (typeof candidate !== 'number' || !Number.isFinite(candidate) || candidate < 1.0) {
        throw new Error('dominantCycle must be finite and at least 1.0');
    }
    return candidate;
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
 * Ehlers' Moving Average Difference-Hann (`MADH`) percentage Hann-FIR oscillator from TASC November 2021.
 */
export class MovingAverageDifferenceHann extends LineIndicator {
    public readonly parameters: ResolvedMovingAverageDifferenceHannParams;

    private readonly shortWeights: Float64Array;
    private readonly shortCoefficient: number;
    private readonly longWeights: Float64Array;
    private readonly longCoefficient: number;
    private readonly prices: Float64Array;

    private priceCount = 0;
    private nextIndex = 0;
    private acceptedSamples = 0;
    private persistedMadh = 0.0;
    private currentValue = Number.NaN;
    private stateSnapshot: MovingAverageDifferenceHannState = emptyState();

    public static default(): MovingAverageDifferenceHann {
        return new MovingAverageDifferenceHann(defaultParams());
    }

    public static fromParams(
        params?: MovingAverageDifferenceHannParams,
    ): MovingAverageDifferenceHann {
        return new MovingAverageDifferenceHann(params);
    }

    public constructor(params?: MovingAverageDifferenceHannParams) {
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

        const shortLength = validateShortLength(params?.shortLength ?? 8);
        const dominantCycle = validateDominantCycle(params?.dominantCycle ?? 27);
        const combinedLength = shortLength + dominantCycle / 2.0;
        if (!Number.isFinite(combinedLength) || combinedLength > MAX_WINDOW_LENGTH) {
            throw new Error('derived longLength must be finite and within bounds');
        }
        const longLength = Math.trunc(combinedLength);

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

        const shortKernel = buildHannKernel(shortLength);
        const longKernel = buildHannKernel(longLength);

        this.parameters = { shortLength, dominantCycle, longLength };
        this.shortWeights = shortKernel.weights;
        this.shortCoefficient = shortKernel.coefficient;
        this.longWeights = longKernel.weights;
        this.longCoefficient = longKernel.coefficient;
        this.prices = new Float64Array(longLength);
        this.primed = false;

        this.mnemonic = movingAverageDifferenceHannMnemonic({
            shortLength,
            dominantCycle,
            barComponent: params?.barComponent,
            quoteComponent: params?.quoteComponent,
            tradeComponent: params?.tradeComponent,
        });
        this.description = `Moving Average Difference Hann ${this.mnemonic}`;
        this.barComponent = params?.barComponent;
        this.quoteComponent = params?.quoteComponent;
        this.tradeComponent = params?.tradeComponent;
    }

    /** Clears streaming state while preserving configuration and initial MADH(0). */
    public reset(): void {
        this.prices.fill(0.0);
        this.priceCount = 0;
        this.nextIndex = 0;
        this.acceptedSamples = 0;
        this.primed = false;
        this.persistedMadh = 0.0;
        this.currentValue = Number.NaN;
        this.stateSnapshot = emptyState();
    }

    public get shortLength(): number {
        return this.parameters.shortLength;
    }

    public get dominantCycle(): number {
        return this.parameters.dominantCycle;
    }

    public get longLength(): number {
        return this.parameters.longLength;
    }

    public get warmupBars(): number {
        return this.parameters.longLength - 1;
    }

    public get samplesSeen(): number {
        return this.acceptedSamples;
    }

    public get value(): number {
        return this.currentValue;
    }

    public get shortFilter(): number {
        return this.stateSnapshot.shortFilter;
    }

    public get longFilter(): number {
        return this.stateSnapshot.longFilter;
    }

    public get difference(): number {
        return this.stateSnapshot.difference;
    }

    public get state(): MovingAverageDifferenceHannState {
        return { ...this.stateSnapshot };
    }

    public isPrimed(): boolean {
        return this.primed;
    }

    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.MovingAverageDifferenceHann,
            this.mnemonic,
            this.description,
            [{ mnemonic: this.mnemonic, description: this.description }],
        );
    }

    private computeFilter(
        newestPrice: number,
        newCount: number,
        writeIndex: number,
        weights: Float64Array,
        coefficient: number,
    ): number {
        const windowLength = weights.length;
        if (newCount < windowLength) {
            return Number.NaN;
        }
        let total = 0.0 + weights[0]! * newestPrice;
        const capacity = this.parameters.longLength;
        for (let lag = 1; lag < windowLength; lag++) {
            const ringIndex = (writeIndex + capacity - lag) % capacity;
            total = total + weights[lag]! * this.prices[ringIndex]!;
        }
        if (!Number.isFinite(total)) {
            throw new Error('weighted filter sum must be finite');
        }
        const normalized = coefficient !== 0.0 ? total / coefficient : total;
        if (!Number.isFinite(normalized)) {
            throw new Error('normalized filter value must be finite');
        }
        return normalized;
    }

    /** Consumes one scalar sample and returns the percentage MADH value. */
    public update(sample: number): number {
        const price = validateSample(sample);
        if (Number.isNaN(price)) {
            return Number.NaN;
        }

        const capacity = this.parameters.longLength;
        const writeIndex = this.nextIndex;
        const newCount = this.priceCount < capacity ? this.priceCount + 1 : capacity;
        const newNext = (writeIndex + 1) % capacity;
        const nowPrimed = newCount === capacity;

        const shortFilter = this.computeFilter(
            price,
            newCount,
            writeIndex,
            this.shortWeights,
            this.shortCoefficient,
        );
        const longFilter = this.computeFilter(
            price,
            newCount,
            writeIndex,
            this.longWeights,
            this.longCoefficient,
        );

        let difference = Number.NaN;
        let nextMadh = this.persistedMadh;
        let published = Number.NaN;
        if (nowPrimed) {
            difference = shortFilter - longFilter;
            if (!Number.isFinite(difference)) {
                throw new Error('MADH difference must be finite');
            }
            if (longFilter !== 0.0) {
                const candidate = (100.0 * difference) / longFilter;
                if (!Number.isFinite(candidate)) {
                    throw new Error('MADH output must be finite');
                }
                nextMadh = candidate;
            }
            published = nextMadh;
        }

        this.prices[writeIndex] = price;
        this.priceCount = newCount;
        this.nextIndex = newNext;
        this.acceptedSamples += 1;
        this.primed = nowPrimed;
        this.persistedMadh = nextMadh;
        this.currentValue = published;
        this.stateSnapshot = {
            shortFilter,
            longFilter,
            difference,
            madh: nextMadh,
        };
        return published;
    }
}
