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
import { AutoCorrelationReversalsOutput } from './output';
import {
    AutoCorrelationReversalsParams,
    AutoCorrelationReversalsSource,
    Params,
    Source,
    autoCorrelationReversalsMnemonic,
    autoCorrelationReversalsSignChangesMnemonic,
    defaultParams,
    formatNumber,
} from './params';

export {
    AutoCorrelationReversalsOutput,
    AutoCorrelationReversalsParams,
    AutoCorrelationReversalsSource,
    Params,
    Source,
    autoCorrelationReversalsMnemonic,
    autoCorrelationReversalsSignChangesMnemonic,
    defaultParams,
    formatNumber,
};

const TWO_PI = 2.0 * Math.PI;
const SQRT_TWO = Math.SQRT2;
const BOOK_HIGHPASS_PERIOD = 48.0;
const MAX_HISTORY_LENGTH = 1_000_000;

const ALLOWED_KEYS = new Set<string>([
    'minLag',
    'maxLag',
    'averagingLength',
    'highpassPeriod',
    'smoothingPeriod',
    'signChangeThreshold',
    'source',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

/** Paired output returned by AutoCorrelationReversals.update(). */
export interface AutoCorrelationReversalsResult {
    readonly reversal: number;
    readonly signChanges: number;
}

/** Immutable diagnostic snapshot of committed internal roofing and correlation state. */
export interface AutoCorrelationReversalsState {
    readonly highPass: number;
    readonly filtered: number;
    readonly correlations: readonly number[];
    readonly previousCorrelations: readonly number[];
    readonly signChanges: number;
    readonly reversal: number;
}

/** Resolved numeric parameters for AutoCorrelationReversals. */
export interface ResolvedAutoCorrelationReversalsParams {
    readonly minLag: number;
    readonly maxLag: number;
    readonly averagingLength: number;
    readonly highpassPeriod: number;
    readonly smoothingPeriod: number;
    readonly signChangeThreshold: number;
    readonly source: AutoCorrelationReversalsSource;
}

interface RoofCoefficients {
    readonly hp0: number;
    readonly hp1: number;
    readonly hp2: number;
    readonly ss1: number;
    readonly ss2: number;
    readonly ss3: number;
}

function validateInteger(candidate: unknown, fieldName: string, minimum: number): number {
    if (
        typeof candidate !== 'number' ||
        !Number.isInteger(candidate) ||
        candidate < minimum ||
        candidate > MAX_HISTORY_LENGTH
    ) {
        throw new Error(`${fieldName} must be an integer >= ${minimum}`);
    }
    return candidate;
}

function validateReal(candidate: unknown, fieldName: string, minimum: number): number {
    if (typeof candidate !== 'number' || !Number.isFinite(candidate) || candidate < minimum) {
        throw new Error(`${fieldName} must be a finite real >= ${minimum}`);
    }
    return candidate;
}

function validateSource(candidate: unknown): AutoCorrelationReversalsSource {
    if (candidate === AutoCorrelationReversalsSource.Book) {
        return AutoCorrelationReversalsSource.Book;
    }
    if (candidate === AutoCorrelationReversalsSource.ConfiguredHighpass) {
        return AutoCorrelationReversalsSource.ConfiguredHighpass;
    }
    throw new Error("source must be 'book' or 'configured-highpass'");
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

function computeRoofCoefficients(highpassPeriod: number, smoothingPeriod: number): RoofCoefficients {
    const angle = TWO_PI / (SQRT_TWO * highpassPeriod);
    const cosine = Math.cos(angle);
    const alpha = (cosine + Math.sin(angle) - 1.0) / cosine;
    const pole = 1.0 - alpha;
    const attenuation = Math.exp((-SQRT_TWO * Math.PI) / smoothingPeriod);
    const hp0 = (1.0 - alpha / 2.0) * (1.0 - alpha / 2.0);
    const hp1 = 2.0 * pole;
    const hp2 = pole * pole;
    const ss2 = 2.0 * attenuation * Math.cos((SQRT_TWO * Math.PI) / smoothingPeriod);
    const ss3 = -attenuation * attenuation;
    const ss1 = 1.0 - ss2 - ss3;

    if (
        !(pole > 0.0 && pole < 1.0 && attenuation > 0.0 && attenuation < 1.0 && ss1 > 0.0) ||
        !Number.isFinite(hp0) ||
        !Number.isFinite(hp1) ||
        !Number.isFinite(hp2) ||
        !Number.isFinite(ss1) ||
        !Number.isFinite(ss2) ||
        !Number.isFinite(ss3)
    ) {
        throw new Error('periods must produce finite resolvable stable coefficients');
    }

    return { hp0, hp1, hp2, ss1, ss2, ss3 };
}

/**
 * Ehlers' Autocorrelation Reversals (`ACR`) indicator from Cycle Analytics for Traders (2013), Listing 8-4.
 */
export class AutoCorrelationReversals implements Indicator {
    public readonly parameters: ResolvedAutoCorrelationReversalsParams;

    private readonly effectiveHighpass: number;
    private readonly historyLength: number;
    private readonly activeLagCount: number;
    private readonly hp0: number;
    private readonly hp1: number;
    private readonly hp2: number;
    private readonly ss1: number;
    private readonly ss2: number;
    private readonly ss3: number;
    private readonly mnemonicValue: string;
    private readonly descriptionValue: string;
    private readonly mnemonicSignChanges: string;
    private readonly descriptionSignChanges: string;
    private readonly barComponentFunc: (bar: Bar) => number;
    private readonly quoteComponentFunc: (quote: Quote) => number;
    private readonly tradeComponentFunc: (trade: Trade) => number;

    private x1 = 0.0;
    private x2 = 0.0;
    private h1 = 0.0;
    private h2 = 0.0;
    private f1 = 0.0;
    private f2 = 0.0;
    private historyValues: Float64Array = new Float64Array(0);
    private correlationValues: Float64Array = new Float64Array(0);
    private previousCorrelationValues: Float64Array = new Float64Array(0);
    private latestSignChanges = 0;
    private latestReversal = 0.0;
    private count = 0;
    private lastOutput: AutoCorrelationReversalsResult = {
        reversal: Number.NaN,
        signChanges: Number.NaN,
    };

    public static default(): AutoCorrelationReversals {
        return new AutoCorrelationReversals(defaultParams());
    }

    public static fromParams(params?: AutoCorrelationReversalsParams): AutoCorrelationReversals {
        return new AutoCorrelationReversals(params);
    }

    public constructor(params?: AutoCorrelationReversalsParams) {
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

        const minLag = validateInteger(params?.minLag ?? 3, 'minLag', 3);
        const maxLag = validateInteger(params?.maxLag ?? 48, 'maxLag', minLag);
        const averagingLength = validateInteger(params?.averagingLength ?? 3, 'averagingLength', 0);
        const highpassPeriod = validateReal(params?.highpassPeriod ?? 48.0, 'highpassPeriod', 5.0);
        const smoothingPeriod = validateReal(params?.smoothingPeriod ?? 10.0, 'smoothingPeriod', 2.0);
        const signChangeThreshold = validateInteger(
            params?.signChangeThreshold ?? 24,
            'signChangeThreshold',
            0,
        );
        const source = validateSource(params?.source ?? AutoCorrelationReversalsSource.Book);

        const windowTail = averagingLength > 0 ? averagingLength : maxLag;
        const historyLength = maxLag + windowTail;
        if (!Number.isSafeInteger(historyLength) || historyLength <= 0 || historyLength > MAX_HISTORY_LENGTH) {
            throw new Error('history length exceeds maximum supported limit');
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

        const effectiveHighpass =
            source === AutoCorrelationReversalsSource.Book
                ? BOOK_HIGHPASS_PERIOD
                : highpassPeriod;
        const coefficients = computeRoofCoefficients(effectiveHighpass, smoothingPeriod);

        this.parameters = {
            minLag,
            maxLag,
            averagingLength,
            highpassPeriod,
            smoothingPeriod,
            signChangeThreshold,
            source,
        };
        this.effectiveHighpass = effectiveHighpass;
        this.historyLength = historyLength;
        this.activeLagCount = maxLag - minLag + 1;
        this.hp0 = coefficients.hp0;
        this.hp1 = coefficients.hp1;
        this.hp2 = coefficients.hp2;
        this.ss1 = coefficients.ss1;
        this.ss2 = coefficients.ss2;
        this.ss3 = coefficients.ss3;
        this.barComponentFunc = barComponentValue(barComp);
        this.quoteComponentFunc = quoteComponentValue(quoteComp);
        this.tradeComponentFunc = tradeComponentValue(tradeComp);

        const resolvedParams: AutoCorrelationReversalsParams = {
            minLag,
            maxLag,
            averagingLength,
            highpassPeriod,
            smoothingPeriod,
            signChangeThreshold,
            source,
            barComponent: params?.barComponent,
            quoteComponent: params?.quoteComponent,
            tradeComponent: params?.tradeComponent,
        };
        this.mnemonicValue = autoCorrelationReversalsMnemonic(resolvedParams);
        this.descriptionValue = `Autocorrelation reversals ${this.mnemonicValue}`;
        this.mnemonicSignChanges = autoCorrelationReversalsSignChangesMnemonic(resolvedParams);
        this.descriptionSignChanges = `Autocorrelation reversals sign changes ${this.mnemonicSignChanges}`;

        this.reset();
    }

    public get minLag(): number {
        return this.parameters.minLag;
    }

    public get maxLag(): number {
        return this.parameters.maxLag;
    }

    public get averagingLength(): number {
        return this.parameters.averagingLength;
    }

    public get highpassPeriod(): number {
        return this.parameters.highpassPeriod;
    }

    public get effectiveHighpassPeriod(): number {
        return this.effectiveHighpass;
    }

    public get smoothingPeriod(): number {
        return this.parameters.smoothingPeriod;
    }

    public get signChangeThreshold(): number {
        return this.parameters.signChangeThreshold;
    }

    public get source(): AutoCorrelationReversalsSource {
        return this.parameters.source;
    }

    public get warmupBars(): number {
        return this.historyLength;
    }

    public get samplesSeen(): number {
        return this.count;
    }

    public get reversal(): number {
        return this.lastOutput.reversal;
    }

    public get signChanges(): number {
        return this.lastOutput.signChanges;
    }

    public get output(): AutoCorrelationReversalsResult {
        return {
            reversal: this.lastOutput.reversal,
            signChanges: this.lastOutput.signChanges,
        };
    }

    public get state(): AutoCorrelationReversalsState {
        return {
            highPass: this.h1,
            filtered: this.f1,
            correlations: Array.from(this.correlationValues),
            previousCorrelations: Array.from(this.previousCorrelationValues),
            signChanges: this.latestSignChanges,
            reversal: this.latestReversal,
        };
    }

    public reset(): void {
        this.x1 = 0.0;
        this.x2 = 0.0;
        this.h1 = 0.0;
        this.h2 = 0.0;
        this.f1 = 0.0;
        this.f2 = 0.0;
        this.historyValues = new Float64Array(this.historyLength);
        this.correlationValues = new Float64Array(this.activeLagCount);
        this.previousCorrelationValues = new Float64Array(this.activeLagCount);
        this.latestSignChanges = 0;
        this.latestReversal = 0.0;
        this.count = 0;
        this.lastOutput = {
            reversal: Number.NaN,
            signChanges: Number.NaN,
        };
    }

    public isPrimed(): boolean {
        return this.count > this.historyLength;
    }

    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.AutoCorrelationReversals,
            this.mnemonicValue,
            this.descriptionValue,
            [
                { mnemonic: this.mnemonicValue, description: this.descriptionValue },
                {
                    mnemonic: this.mnemonicSignChanges,
                    description: this.descriptionSignChanges,
                },
            ],
        );
    }

    public update(sample: number): AutoCorrelationReversalsResult {
        const price = validateSample(sample);
        if (Number.isNaN(price)) {
            return {
                reversal: Number.NaN,
                signChanges: Number.NaN,
            };
        }

        const high =
            this.hp0 * (price - 2.0 * this.x1 + this.x2) +
            this.hp1 * this.h1 -
            this.hp2 * this.h2;
        const filtered =
            (this.ss1 * (high + this.h1)) / 2.0 +
            this.ss2 * this.f1 +
            this.ss3 * this.f2;
        if (!Number.isFinite(high) || !Number.isFinite(filtered)) {
            throw new Error('roofing arithmetic overflowed');
        }

        const nextHistory = new Float64Array(this.historyLength);
        nextHistory[0] = filtered;
        nextHistory.set(this.historyValues.subarray(0, this.historyLength - 1), 1);

        const previous = new Float64Array(this.correlationValues);
        const correlations = new Float64Array(previous);
        const configuredWindow = this.parameters.averagingLength;
        const minLag = this.parameters.minLag;

        for (let index = 0; index < this.activeLagCount; index++) {
            const lag = minLag + index;
            const window = configuredWindow > 0 ? configuredWindow : lag;
            let sumX = 0.0;
            let sumY = 0.0;
            let sumXX = 0.0;
            let sumXY = 0.0;
            let sumYY = 0.0;
            for (let offset = 0; offset < window; offset++) {
                const sampleX = nextHistory[offset]!;
                const sampleY = nextHistory[lag + offset]!;
                sumX = sumX + sampleX;
                sumY = sumY + sampleY;
                sumXX = sumXX + sampleX * sampleX;
                sumXY = sumXY + sampleX * sampleY;
                sumYY = sumYY + sampleY * sampleY;
            }

            const denominator =
                (window * sumXX - sumX * sumX) * (window * sumYY - sumY * sumY);
            if (
                !Number.isFinite(sumX) ||
                !Number.isFinite(sumY) ||
                !Number.isFinite(sumXX) ||
                !Number.isFinite(sumXY) ||
                !Number.isFinite(sumYY) ||
                !Number.isFinite(denominator)
            ) {
                throw new Error('indicator arithmetic overflowed');
            }
            if (denominator > 0.0) {
                correlations[index] =
                    (window * sumXY - sumX * sumY) / Math.sqrt(denominator);
            }
            correlations[index] = 0.5 * (correlations[index]! + 1.0);
            if (!Number.isFinite(correlations[index]!)) {
                throw new Error('indicator arithmetic overflowed');
            }
        }

        let crossingCount = 0;
        for (let index = 0; index < this.activeLagCount; index++) {
            const currentValue = correlations[index]!;
            const previousValue = previous[index]!;
            if (
                (currentValue > 0.5 && previousValue < 0.5) ||
                (currentValue < 0.5 && previousValue > 0.5)
            ) {
                crossingCount += 1;
            }
        }

        const reversal =
            crossingCount > this.parameters.signChangeThreshold ? 1.0 : 0.0;

        this.x2 = this.x1;
        this.x1 = price;
        this.h2 = this.h1;
        this.h1 = high;
        this.f2 = this.f1;
        this.f1 = filtered;
        this.historyValues = nextHistory;
        this.correlationValues = correlations;
        this.previousCorrelationValues = previous;
        this.latestSignChanges = crossingCount;
        this.latestReversal = reversal;
        this.count += 1;

        const computed: AutoCorrelationReversalsResult = this.isPrimed()
            ? { reversal, signChanges: crossingCount }
            : { reversal: Number.NaN, signChanges: Number.NaN };
        this.lastOutput = computed;
        return {
            reversal: computed.reversal,
            signChanges: computed.signChanges,
        };
    }

    private wrapEntity(time: Date, computed: AutoCorrelationReversalsResult): IndicatorOutput {
        const reversalScalar = new Scalar();
        reversalScalar.time = time;
        reversalScalar.value = computed.reversal;

        const signChangesScalar = new Scalar();
        signChangesScalar.time = time;
        signChangesScalar.value = computed.signChanges;

        return [reversalScalar, signChangesScalar];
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
