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
import { CorrelationTrendOutput, Output } from './output';
import {
    CorrelationTrendParams,
    Params,
    correlationTrendMnemonic,
    defaultParams,
} from './params';

export {
    CorrelationTrendOutput,
    CorrelationTrendParams,
    Output,
    Params,
    correlationTrendMnemonic,
    defaultParams,
};

const ALLOWED_KEYS = new Set<string>([
    'length',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

/** Immutable diagnostic snapshot of committed internal CorrelationTrend state. */
export interface CorrelationTrendState {
    readonly sumX: number;
    readonly sumY: number;
    readonly sumXX: number;
    readonly sumXY: number;
    readonly sumYY: number;
    readonly numerator: number;
    readonly priceVarianceTerm: number;
    readonly timeVarianceTerm: number;
    readonly correlation: number;
    readonly varianceValid: boolean;
}

/** Resolved numeric parameters for CorrelationTrend. */
export interface ResolvedCorrelationTrendParams {
    readonly length: number;
}

function emptyState(): CorrelationTrendState {
    return {
        sumX: Number.NaN,
        sumY: Number.NaN,
        sumXX: Number.NaN,
        sumXY: Number.NaN,
        sumYY: Number.NaN,
        numerator: Number.NaN,
        priceVarianceTerm: Number.NaN,
        timeVarianceTerm: Number.NaN,
        correlation: Number.NaN,
        varianceValid: false,
    };
}

function validateLength(candidate: unknown): number {
    if (typeof candidate !== 'number' || !Number.isInteger(candidate) || candidate < 1) {
        throw new Error('length must be a positive integer');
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
 * Ehlers' Correlation Trend (`CORT`) Pearson price-versus-time correlation indicator from TASC May 2020.
 */
export class CorrelationTrend extends LineIndicator {
    public readonly parameters: ResolvedCorrelationTrendParams;

    private readonly windowLength: number;
    private readonly prices: Float64Array;

    private priceCount = 0;
    private nextSlot = 0;
    private acceptedSamples = 0;
    private storedCorrelation = 0.0;
    private currentValue = Number.NaN;
    private stateSnapshot: CorrelationTrendState = emptyState();

    public static default(): CorrelationTrend {
        return new CorrelationTrend(defaultParams());
    }

    public static fromParams(params?: CorrelationTrendParams): CorrelationTrend {
        return new CorrelationTrend(params);
    }

    public constructor(params?: CorrelationTrendParams) {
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
        this.windowLength = length;
        this.prices = new Float64Array(length);
        this.primed = false;

        this.mnemonic = correlationTrendMnemonic({
            length,
            barComponent: params?.barComponent,
            quoteComponent: params?.quoteComponent,
            tradeComponent: params?.tradeComponent,
        });
        this.description = `Correlation trend ${this.mnemonic}`;
        this.barComponent = params?.barComponent;
        this.quoteComponent = params?.quoteComponent;
        this.tradeComponent = params?.tradeComponent;
    }

    /** Clears streaming state while preserving configuration. */
    public reset(): void {
        this.prices.fill(0.0);
        this.priceCount = 0;
        this.nextSlot = 0;
        this.acceptedSamples = 0;
        this.primed = false;
        this.storedCorrelation = 0.0;
        this.currentValue = Number.NaN;
        this.stateSnapshot = emptyState();
    }

    public get length(): number {
        return this.parameters.length;
    }

    public get warmupBars(): number {
        return this.windowLength - 1;
    }

    public get samplesSeen(): number {
        return this.acceptedSamples;
    }

    public get value(): number {
        return this.currentValue;
    }

    public get state(): CorrelationTrendState {
        return { ...this.stateSnapshot };
    }

    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.CorrelationTrend,
            this.mnemonic,
            this.description,
            [{ mnemonic: this.mnemonic, description: this.description }],
        );
    }

    /** Consumes one scalar sample and returns the Pearson correlation value. */
    public update(sample: number): number {
        const price = validateSample(sample);
        if (Number.isNaN(price)) {
            return Number.NaN;
        }

        const length = this.windowLength;
        const writeSlot = this.nextSlot;
        const newCount = this.priceCount < length ? this.priceCount + 1 : length;
        const newNext = (writeSlot + 1) % length;

        if (newCount < length) {
            this.prices[writeSlot] = price;
            this.priceCount = newCount;
            this.nextSlot = newNext;
            this.acceptedSamples += 1;
            this.primed = false;
            this.currentValue = Number.NaN;
            return Number.NaN;
        }

        let sumX = 0.0;
        let sumY = 0.0;
        let sumXX = 0.0;
        let sumXY = 0.0;
        let sumYY = 0.0;
        for (let lag = 0; lag < length; lag++) {
            const sampleX = lag === 0 ? price : this.prices[(writeSlot + length - lag) % length]!;
            const sampleY = -lag;
            sumX = sumX + sampleX;
            sumY = sumY + sampleY;
            sumXX = sumXX + sampleX * sampleX;
            sumXY = sumXY + sampleX * sampleY;
            sumYY = sumYY + sampleY * sampleY;
        }

        const priceVariance = length * sumXX - sumX * sumX;
        const timeVariance = length * sumYY - sumY * sumY;
        const numerator = length * sumXY - sumX * sumY;
        if (
            !Number.isFinite(sumX) ||
            !Number.isFinite(sumY) ||
            !Number.isFinite(sumXX) ||
            !Number.isFinite(sumXY) ||
            !Number.isFinite(sumYY) ||
            !Number.isFinite(priceVariance) ||
            !Number.isFinite(timeVariance) ||
            !Number.isFinite(numerator)
        ) {
            throw new Error('correlation sums and variance terms must remain finite');
        }

        let correlation = this.storedCorrelation;
        const varianceValid = priceVariance > 0.0 && timeVariance > 0.0;
        if (varianceValid) {
            const product = priceVariance * timeVariance;
            if (!Number.isFinite(product) || product <= 0.0) {
                throw new Error('positive variance product must be finite and resolvable');
            }
            correlation = numerator / Math.sqrt(product);
            if (!Number.isFinite(correlation)) {
                throw new Error('normalized correlation must remain finite');
            }
        }

        this.prices[writeSlot] = price;
        this.priceCount = newCount;
        this.nextSlot = newNext;
        this.acceptedSamples += 1;
        this.primed = true;
        this.storedCorrelation = correlation;
        this.currentValue = correlation;
        this.stateSnapshot = {
            sumX,
            sumY,
            sumXX,
            sumXY,
            sumYY,
            numerator,
            priceVarianceTerm: priceVariance,
            timeVarianceTerm: timeVariance,
            correlation,
            varianceValid,
        };

        return correlation;
    }
}
