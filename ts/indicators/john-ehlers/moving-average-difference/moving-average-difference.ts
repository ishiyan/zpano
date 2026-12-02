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
import { MovingAverageDifferenceOutput } from './output';
import {
    MovingAverageDifferenceParams,
    defaultParams,
    movingAverageDifferenceMnemonic,
} from './params';

export {
    MovingAverageDifferenceOutput,
    MovingAverageDifferenceParams,
    defaultParams,
    movingAverageDifferenceMnemonic,
};

const ALLOWED_KEYS = new Set<string>([
    'shortLength',
    'longLength',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

/** Immutable diagnostic snapshot of committed internal MAD state. */
export interface MovingAverageDifferenceState {
    readonly shortAverage: number;
    readonly longAverage: number;
    readonly difference: number;
    readonly mad: number;
}

/** Resolved numeric parameters for MovingAverageDifference. */
export interface ResolvedMovingAverageDifferenceParams {
    readonly shortLength: number;
    readonly longLength: number;
}

function emptyState(): MovingAverageDifferenceState {
    return {
        shortAverage: Number.NaN,
        longAverage: Number.NaN,
        difference: Number.NaN,
        mad: Number.NaN,
    };
}

function validateLength(candidate: unknown, fieldName: string): number {
    if (typeof candidate !== 'number' || !Number.isInteger(candidate) || candidate < 1) {
        throw new Error(`${fieldName} must be a positive integer`);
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
 * Ehlers' Moving Average Difference (`MAD`) percentage SMA spread oscillator from TASC October 2021.
 */
export class MovingAverageDifference extends LineIndicator {
    public readonly parameters: ResolvedMovingAverageDifferenceParams;

    private readonly capacity: number;
    private readonly prices: Float64Array;

    private priceCount = 0;
    private nextIndex = 0;
    private acceptedSamples = 0;
    private currentValue = Number.NaN;
    private stateSnapshot: MovingAverageDifferenceState = emptyState();

    public static default(): MovingAverageDifference {
        return new MovingAverageDifference(defaultParams());
    }

    public static fromParams(params?: MovingAverageDifferenceParams): MovingAverageDifference {
        return new MovingAverageDifference(params);
    }

    public constructor(params?: MovingAverageDifferenceParams) {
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

        const shortLength = validateLength(params?.shortLength ?? 8, 'shortLength');
        const longLength = validateLength(params?.longLength ?? 23, 'longLength');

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

        const capacity = Math.max(shortLength, longLength);
        this.parameters = { shortLength, longLength };
        this.capacity = capacity;
        this.prices = new Float64Array(capacity);
        this.primed = false;

        this.mnemonic = movingAverageDifferenceMnemonic({
            shortLength,
            longLength,
            barComponent: params?.barComponent,
            quoteComponent: params?.quoteComponent,
            tradeComponent: params?.tradeComponent,
        });
        this.description = `Moving Average Difference ${this.mnemonic}`;
        this.barComponent = params?.barComponent;
        this.quoteComponent = params?.quoteComponent;
        this.tradeComponent = params?.tradeComponent;
    }

    /** Clears streaming state while preserving configuration. */
    public reset(): void {
        this.prices.fill(0.0);
        this.priceCount = 0;
        this.nextIndex = 0;
        this.acceptedSamples = 0;
        this.primed = false;
        this.currentValue = Number.NaN;
        this.stateSnapshot = emptyState();
    }

    public get shortLength(): number {
        return this.parameters.shortLength;
    }

    public get longLength(): number {
        return this.parameters.longLength;
    }

    public get warmupBars(): number {
        return this.capacity - 1;
    }

    public get samplesSeen(): number {
        return this.acceptedSamples;
    }

    public get value(): number {
        return this.currentValue;
    }

    public get shortAverage(): number {
        return this.stateSnapshot.shortAverage;
    }

    public get longAverage(): number {
        return this.stateSnapshot.longAverage;
    }

    public get difference(): number {
        return this.stateSnapshot.difference;
    }

    public get state(): MovingAverageDifferenceState {
        return { ...this.stateSnapshot };
    }

    public isPrimed(): boolean {
        return this.primed;
    }

    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.MovingAverageDifference,
            this.mnemonic,
            this.description,
            [{ mnemonic: this.mnemonic, description: this.description }],
        );
    }

    private computeAverage(
        newestPrice: number,
        newCount: number,
        writeIndex: number,
        windowLength: number,
    ): number {
        if (newCount < windowLength) {
            return Number.NaN;
        }
        let sum = 0.0 + newestPrice;
        const capacity = this.capacity;
        for (let lag = 1; lag < windowLength; lag++) {
            const ringIndex = (writeIndex + capacity - lag) % capacity;
            sum = sum + this.prices[ringIndex]!;
        }
        if (!Number.isFinite(sum)) {
            throw new Error('SMA sum must be finite');
        }
        return sum / windowLength;
    }

    /** Consumes one scalar sample and returns the percentage MAD value. */
    public update(sample: number): number {
        const price = validateSample(sample);
        if (Number.isNaN(price)) {
            return Number.NaN;
        }

        const capacity = this.capacity;
        const writeIndex = this.nextIndex;
        const newCount = this.priceCount < capacity ? this.priceCount + 1 : capacity;
        const newNext = (writeIndex + 1) % capacity;
        const nowPrimed = newCount === capacity;

        const shortAverage = this.computeAverage(
            price,
            newCount,
            writeIndex,
            this.parameters.shortLength,
        );
        const longAverage = this.computeAverage(
            price,
            newCount,
            writeIndex,
            this.parameters.longLength,
        );

        let difference = Number.NaN;
        let madValue = Number.NaN;
        if (nowPrimed) {
            difference = shortAverage - longAverage;
            if (!Number.isFinite(difference)) {
                throw new Error('MAD difference must be finite');
            }
            if (longAverage !== 0.0) {
                madValue = (100.0 * difference) / longAverage;
                if (!Number.isFinite(madValue)) {
                    throw new Error('MAD output must be finite');
                }
            }
        }

        this.prices[writeIndex] = price;
        this.priceCount = newCount;
        this.nextIndex = newNext;
        this.acceptedSamples += 1;
        this.primed = nowPrimed;
        this.currentValue = madValue;
        this.stateSnapshot = {
            shortAverage,
            longAverage,
            difference,
            mad: madValue,
        };
        return madValue;
    }
}
