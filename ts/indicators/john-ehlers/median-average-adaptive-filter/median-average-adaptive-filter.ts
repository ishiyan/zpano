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
import { MedianAverageAdaptiveFilterOutput } from './output';
import {
    DEFAULT_THRESHOLD,
    MedianAverageAdaptiveFilterParams,
    Params,
    defaultParams,
    formatNumber,
    medianAverageAdaptiveFilterMnemonic,
} from './params';

export {
    DEFAULT_THRESHOLD,
    MedianAverageAdaptiveFilterOutput,
    MedianAverageAdaptiveFilterParams,
    Params,
    defaultParams,
    formatNumber,
    medianAverageAdaptiveFilterMnemonic,
};

const SEARCH_LENGTH = 39;
const WARMUP_BARS = SEARCH_LENGTH - 1;
const MINIMUM_OUTPUT_LENGTH = 3;
const INITIAL_DISCREPANCY = 0.2;
const PRICE_HISTORY_LIMIT = 4;

const ALLOWED_KEYS = new Set<string>([
    'threshold',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

export interface MedianAverageAdaptiveFilterState {
    readonly samplesSeen: number;
    readonly previousPrices: readonly number[];
    readonly smoothedHistory: readonly number[];
    readonly candidateEma: number;
    readonly filtered: number;
    readonly selectedLength: number | null;
    readonly evaluatedLength: number | null;
    readonly trialCount: number;
    readonly discrepancy: number | null;
    readonly alpha: number | null;
}

export interface ResolvedMedianAverageAdaptiveFilterParams {
    readonly threshold: number;
}

function validateThreshold(candidate: unknown): number {
    if (typeof candidate !== 'number' || !Number.isFinite(candidate) || candidate < 0.0) {
        throw new Error('threshold must be a finite nonnegative real number');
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

function sortAscending(values: Float64Array, count: number): void {
    for (let outer = 1; outer < count; outer++) {
        const current = values[outer];
        let inner = outer - 1;
        while (inner >= 0 && values[inner] > current) {
            values[inner + 1] = values[inner];
            inner -= 1;
        }
        values[inner + 1] = current;
    }
}

/** Ehlers' Median-Average Adaptive Filter (MAAF) indicator (TASC March 2005). */
export class MedianAverageAdaptiveFilter extends LineIndicator {
    public readonly parameters: ResolvedMedianAverageAdaptiveFilterParams;

    private readonly prices = new Float64Array(PRICE_HISTORY_LIMIT);
    private priceCount = 0;
    private readonly smoothed = new Float64Array(SEARCH_LENGTH);
    private smoothedCount = 0;
    private count = 0;
    private candidate = 0.0;
    private filtered = 0.0;
    private currentValue = Number.NaN;
    private currentSelectedLength: number | null = null;
    private currentEvaluatedLength: number | null = null;
    private currentTrialCount = 0;
    private currentDiscrepancy: number | null = null;
    private currentAlpha: number | null = null;

    public static default(): MedianAverageAdaptiveFilter {
        return new MedianAverageAdaptiveFilter(defaultParams());
    }

    public static fromParams(params?: MedianAverageAdaptiveFilterParams): MedianAverageAdaptiveFilter {
        return new MedianAverageAdaptiveFilter(params);
    }

    public constructor(params?: MedianAverageAdaptiveFilterParams) {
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

        const threshold = validateThreshold(params?.threshold ?? DEFAULT_THRESHOLD);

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

        this.parameters = { threshold };

        this.mnemonic = medianAverageAdaptiveFilterMnemonic({
            threshold,
            barComponent: params?.barComponent,
            quoteComponent: params?.quoteComponent,
            tradeComponent: params?.tradeComponent,
        });
        this.description = `Median-average adaptive filter ${this.mnemonic}`;
        this.barComponent = params?.barComponent;
        this.quoteComponent = params?.quoteComponent;
        this.tradeComponent = params?.tradeComponent;
        this.reset();
    }

    /** Clears all streaming state while preserving configuration. */
    public reset(): void {
        this.prices.fill(0.0);
        this.priceCount = 0;
        this.smoothed.fill(0.0);
        this.smoothedCount = 0;
        this.count = 0;
        this.candidate = 0.0;
        this.filtered = 0.0;
        this.currentValue = Number.NaN;
        this.currentSelectedLength = null;
        this.currentEvaluatedLength = null;
        this.currentTrialCount = 0;
        this.currentDiscrepancy = null;
        this.currentAlpha = null;
        this.primed = false;
    }

    public get threshold(): number {
        return this.parameters.threshold;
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

    public get selectedLength(): number | null {
        return this.currentSelectedLength;
    }

    public get evaluatedLength(): number | null {
        return this.currentEvaluatedLength;
    }

    public get trialCount(): number {
        return this.currentTrialCount;
    }

    public get discrepancy(): number | null {
        return this.currentDiscrepancy;
    }

    public get alpha(): number | null {
        return this.currentAlpha;
    }

    public get state(): MedianAverageAdaptiveFilterState {
        return {
            samplesSeen: this.count,
            previousPrices: Array.from(this.prices.subarray(0, this.priceCount)),
            smoothedHistory: Array.from(this.smoothed.subarray(0, this.smoothedCount)),
            candidateEma: this.candidate,
            filtered: this.filtered,
            selectedLength: this.currentSelectedLength,
            evaluatedLength: this.currentEvaluatedLength,
            trialCount: this.currentTrialCount,
            discrepancy: this.currentDiscrepancy,
            alpha: this.currentAlpha,
        };
    }

    /** Describes the output data of the indicator. */
    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.MedianAverageAdaptiveFilter,
            this.mnemonic,
            this.description,
            [{ mnemonic: this.mnemonic, description: this.description }],
        );
    }

    /** Updates the Median-Average Adaptive Filter with one scalar observation. */
    public update(sample: number): number {
        const price = validateSample(sample);
        if (Number.isNaN(price)) {
            return Number.NaN;
        }

        const barNumber = this.count + 1;
        const nextPrices = new Float64Array(PRICE_HISTORY_LIMIT);
        nextPrices[0] = price;
        for (let slot = 0; slot < PRICE_HISTORY_LIMIT - 1 && slot < this.priceCount; slot++) {
            nextPrices[slot + 1] = this.prices[slot];
        }
        const nextPriceCount = this.priceCount < PRICE_HISTORY_LIMIT ? this.priceCount + 1 : PRICE_HISTORY_LIMIT;

        let smooth = 0.0;
        if (barNumber >= PRICE_HISTORY_LIMIT) {
            smooth = (nextPrices[0] + 2.0 * nextPrices[1] + 2.0 * nextPrices[2] + nextPrices[3]) / 6.0;
        }
        if (!Number.isFinite(smooth)) {
            throw new Error('non-finite smoother arithmetic; state was not changed');
        }

        const nextSmoothed = new Float64Array(SEARCH_LENGTH);
        nextSmoothed[0] = smooth;
        for (let slot = 0; slot < SEARCH_LENGTH - 1 && slot < this.smoothedCount; slot++) {
            nextSmoothed[slot + 1] = this.smoothed[slot];
        }
        const nextSmoothedCount = this.smoothedCount < SEARCH_LENGTH ? this.smoothedCount + 1 : SEARCH_LENGTH;

        if (barNumber < SEARCH_LENGTH) {
            this.prices.set(nextPrices);
            this.priceCount = nextPriceCount;
            this.smoothed.set(nextSmoothed);
            this.smoothedCount = nextSmoothedCount;
            this.count = barNumber;
            this.primed = false;
            this.currentValue = Number.NaN;
            return Number.NaN;
        }

        let length = SEARCH_LENGTH;
        let discrepancy = INITIAL_DISCREPANCY;
        const previousCandidate = this.candidate;
        let candidate = previousCandidate;
        let evaluatedLength: number | null = null;
        let trials = 0;
        const scratch = new Float64Array(SEARCH_LENGTH);

        while (discrepancy > this.parameters.threshold) {
            const trialAlpha = 2.0 / (length + 1.0);
            scratch.set(nextSmoothed.subarray(0, length));
            sortAscending(scratch, length);
            const medianValue = scratch[Math.floor(length / 2)];

            candidate = trialAlpha * smooth + (1.0 - trialAlpha) * previousCandidate;
            if (!Number.isFinite(candidate)) {
                throw new Error('non-finite trial EMA; state was not changed');
            }

            if (medianValue !== 0.0) {
                discrepancy = Math.abs(medianValue - candidate) / medianValue;
                if (!Number.isFinite(discrepancy)) {
                    throw new Error('non-finite discrepancy; state was not changed');
                }
            }
            evaluatedLength = length;
            trials += 1;
            length -= 2;
            if (length <= 0) {
                break;
            }
        }

        const selectedLength = Math.max(length, MINIMUM_OUTPUT_LENGTH);
        const outputAlpha = 2.0 / (selectedLength + 1.0);
        const filtered = outputAlpha * smooth + (1.0 - outputAlpha) * this.filtered;
        if (!Number.isFinite(filtered)) {
            throw new Error('non-finite output EMA; state was not changed');
        }

        this.prices.set(nextPrices);
        this.priceCount = nextPriceCount;
        this.smoothed.set(nextSmoothed);
        this.smoothedCount = nextSmoothedCount;
        this.candidate = candidate;
        this.filtered = filtered;
        this.count = barNumber;
        this.primed = true;
        this.currentValue = filtered;
        this.currentSelectedLength = selectedLength;
        this.currentEvaluatedLength = evaluatedLength;
        this.currentTrialCount = trials;
        this.currentDiscrepancy = discrepancy;
        this.currentAlpha = outputAlpha;
        return filtered;
    }
}
