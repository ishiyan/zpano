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
import { RecursiveMedianFilterOutput } from './output';
import {
    Params,
    RecursiveMedianFilterParams,
    defaultParams,
    formatNumber,
    recursiveMedianFilterMnemonic,
} from './params';

export {
    Params,
    RecursiveMedianFilterOutput,
    RecursiveMedianFilterParams,
    defaultParams,
    formatNumber,
    recursiveMedianFilterMnemonic,
};

const MEDIAN_LENGTH = 5;
const WARMUP_BARS = MEDIAN_LENGTH - 1;
const MIN_LOWPASS_PERIOD = 4.0;

const ALLOWED_KEYS = new Set<string>([
    'lowpassPeriod',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

export interface RecursiveMedianFilterState {
    readonly acceptedSamples: number;
    readonly windowCount: number;
    readonly recursiveMedian: number;
}

export interface ResolvedRecursiveMedianFilterParams {
    readonly lowpassPeriod: number;
}

function validateLowpassPeriod(candidate: unknown): number {
    if (typeof candidate !== 'number' || !Number.isFinite(candidate) || candidate <= MIN_LOWPASS_PERIOD) {
        throw new Error('lowpassPeriod must be a finite real strictly greater than 4');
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

function sort5(values: Float64Array): void {
    for (let outer = 1; outer < MEDIAN_LENGTH; outer++) {
        const current = values[outer];
        let inner = outer - 1;
        while (inner >= 0 && values[inner] > current) {
            values[inner + 1] = values[inner];
            inner -= 1;
        }
        values[inner + 1] = current;
    }
}

/** Ehlers' Recursive Median Filter (RMF) indicator (TASC March 2018). */
export class RecursiveMedianFilter extends LineIndicator {
    public readonly parameters: ResolvedRecursiveMedianFilterParams;
    private readonly alpha: number;

    private readonly prices = new Float64Array(MEDIAN_LENGTH);
    private windowCount = 0;
    private writeIndex = 0;
    private count = 0;
    private recursiveMedian = 0.0;
    private currentValue = Number.NaN;

    public static default(): RecursiveMedianFilter {
        return new RecursiveMedianFilter(defaultParams());
    }

    public static fromParams(params?: RecursiveMedianFilterParams): RecursiveMedianFilter {
        return new RecursiveMedianFilter(params);
    }

    public constructor(params?: RecursiveMedianFilterParams) {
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

        const lowpassPeriod = validateLowpassPeriod(params?.lowpassPeriod ?? 12.0);

        const angle = (2.0 * Math.PI) / lowpassPeriod;
        const cosine = Math.cos(angle);
        const alpha = (cosine + Math.sin(angle) - 1.0) / cosine;
        if (!Number.isFinite(alpha) || alpha <= 0.0 || alpha >= 1.0) {
            throw new Error('lowpassPeriod must produce a representable coefficient in (0, 1)');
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

        this.parameters = { lowpassPeriod };
        this.alpha = alpha;

        this.mnemonic = recursiveMedianFilterMnemonic({
            lowpassPeriod,
            barComponent: params?.barComponent,
            quoteComponent: params?.quoteComponent,
            tradeComponent: params?.tradeComponent,
        });
        this.description = `Recursive median filter ${this.mnemonic}`;
        this.barComponent = params?.barComponent;
        this.quoteComponent = params?.quoteComponent;
        this.tradeComponent = params?.tradeComponent;
        this.reset();
    }

    /** Clears streaming state while preserving configuration and coefficients. */
    public reset(): void {
        this.prices.fill(0.0);
        this.windowCount = 0;
        this.writeIndex = 0;
        this.count = 0;
        this.recursiveMedian = 0.0;
        this.currentValue = Number.NaN;
        this.primed = false;
    }

    public get lowpassPeriod(): number {
        return this.parameters.lowpassPeriod;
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

    public get state(): RecursiveMedianFilterState {
        return {
            acceptedSamples: this.count,
            windowCount: this.windowCount,
            recursiveMedian: this.recursiveMedian,
        };
    }

    /** Describes the output data of the indicator. */
    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.RecursiveMedianFilter,
            this.mnemonic,
            this.description,
            [{ mnemonic: this.mnemonic, description: this.description }],
        );
    }

    /** Updates the Recursive Median Filter with one scalar observation. */
    public update(sample: number): number {
        const price = validateSample(sample);
        if (Number.isNaN(price)) {
            return Number.NaN;
        }

        const writeSlot = this.writeIndex;
        const nextWrite = (writeSlot + 1) % MEDIAN_LENGTH;
        const nextCount = this.windowCount < MEDIAN_LENGTH ? this.windowCount + 1 : MEDIAN_LENGTH;

        if (nextCount < MEDIAN_LENGTH) {
            this.prices[writeSlot] = price;
            this.writeIndex = nextWrite;
            this.windowCount = nextCount;
            this.count += 1;
            this.recursiveMedian = 0.0;
            this.primed = false;
            this.currentValue = Number.NaN;
            return Number.NaN;
        }

        const ordered = new Float64Array(this.prices);
        ordered[writeSlot] = price;
        sort5(ordered);
        const medianPrice = ordered[2];

        const nextRM = this.alpha * medianPrice + (1.0 - this.alpha) * this.recursiveMedian;
        if (!Number.isFinite(nextRM)) {
            throw new Error('indicator arithmetic overflowed');
        }

        this.prices[writeSlot] = price;
        this.writeIndex = nextWrite;
        this.windowCount = nextCount;
        this.count += 1;
        this.recursiveMedian = nextRM;
        this.primed = true;
        this.currentValue = nextRM;
        return nextRM;
    }
}
