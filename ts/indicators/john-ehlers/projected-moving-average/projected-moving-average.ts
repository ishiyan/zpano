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
import { ProjectedMovingAverageOutput } from './output';
import {
    Params,
    ProjectedMovingAverageParams,
    defaultParams,
    projectedMovingAverageMnemonic,
    projectedMovingAveragePredictionMnemonic,
    projectedMovingAverageSlopeMnemonic,
    projectedMovingAverageSlopePredictionMnemonic,
    projectedMovingAverageSmaMnemonic,
} from './params';

export {
    Params,
    ProjectedMovingAverageOutput,
    ProjectedMovingAverageParams,
    defaultParams,
    projectedMovingAverageMnemonic,
    projectedMovingAveragePredictionMnemonic,
    projectedMovingAverageSlopeMnemonic,
    projectedMovingAverageSlopePredictionMnemonic,
    projectedMovingAverageSmaMnemonic,
};

const SLOPE_HISTORY_CAPACITY = 4;

const ALLOWED_KEYS = new Set<string>([
    'length',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

/** Resolved configuration parameters of ProjectedMovingAverage. */
export interface ResolvedProjectedMovingAverageParams {
    readonly length: number;
}

/** Five scalar outputs emitted per sample by ProjectedMovingAverage. */
export interface ProjectedMovingAverageResult {
    readonly pma: number;
    readonly slope: number;
    readonly prediction: number;
    readonly slopePrediction: number;
    readonly sma: number;
}

/** Diagnostic snapshot of committed internal PMA state. */
export interface ProjectedMovingAverageState {
    readonly acceptedSamples: number;
    readonly validSlopes: number;
    readonly pma: number;
    readonly slope: number;
    readonly prediction: number;
    readonly slopePrediction: number;
    readonly sma: number;
}

function unavailableOutput(): ProjectedMovingAverageResult {
    return {
        pma: NaN,
        slope: NaN,
        prediction: NaN,
        slopePrediction: NaN,
        sma: NaN,
    };
}

function validateLength(lengthValue: unknown): number {
    if (typeof lengthValue !== 'number' || !Number.isInteger(lengthValue) || lengthValue < 2) {
        throw new Error('length must be an integer >= 2');
    }
    return lengthValue;
}

function validateSample(sampleValue: unknown): number {
    if (typeof sampleValue !== 'number') {
        throw new Error('sample must be a number');
    }
    if (!Number.isFinite(sampleValue) && !Number.isNaN(sampleValue)) {
        throw new Error('sample must be finite or NaN');
    }
    return sampleValue;
}

/** Ehlers' March 2025 Projected Moving Average (PMA) indicator. */
export class ProjectedMovingAverage implements Indicator {
    public readonly parameters: ResolvedProjectedMovingAverageParams;
    private readonly mnemonicText: string;
    private readonly descriptionText: string;
    private readonly mnemonicSlope: string;
    private readonly descriptionSlope: string;
    private readonly mnemonicPrediction: string;
    private readonly descriptionPrediction: string;
    private readonly mnemonicSlopePrediction: string;
    private readonly descriptionSlopePrediction: string;
    private readonly mnemonicSma: string;
    private readonly descriptionSma: string;
    private readonly barComponentFunc: (bar: Bar) => number;
    private readonly quoteComponentFunc: (quote: Quote) => number;
    private readonly tradeComponentFunc: (trade: Trade) => number;

    private readonly priceRing: Float64Array;
    private nextSlot = 0;
    private count = 0;
    private readonly slopeRing = new Float64Array(SLOPE_HISTORY_CAPACITY);
    private slopeHead = 0;
    private validSlopes = 0;
    private lastOutput: ProjectedMovingAverageResult = unavailableOutput();

    public static default(): ProjectedMovingAverage {
        return new ProjectedMovingAverage(defaultParams());
    }

    public static fromParams(params?: ProjectedMovingAverageParams): ProjectedMovingAverage {
        return new ProjectedMovingAverage(params);
    }

    public constructor(params?: ProjectedMovingAverageParams) {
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
        this.priceRing = new Float64Array(length);
        this.barComponentFunc = barComponentValue(barComp);
        this.quoteComponentFunc = quoteComponentValue(quoteComp);
        this.tradeComponentFunc = tradeComponentValue(tradeComp);

        const resolvedParams: ProjectedMovingAverageParams = {
            length,
            barComponent: barComp,
            quoteComponent: quoteComp,
            tradeComponent: tradeComp,
        };
        this.mnemonicText = projectedMovingAverageMnemonic(resolvedParams);
        this.descriptionText = `Projected moving average ${this.mnemonicText}`;
        this.mnemonicSlope = projectedMovingAverageSlopeMnemonic(resolvedParams);
        this.descriptionSlope = `Projected moving average slope ${this.mnemonicSlope}`;
        this.mnemonicPrediction = projectedMovingAveragePredictionMnemonic(resolvedParams);
        this.descriptionPrediction = `Projected moving average prediction ${this.mnemonicPrediction}`;
        this.mnemonicSlopePrediction = projectedMovingAverageSlopePredictionMnemonic(resolvedParams);
        this.descriptionSlopePrediction = `Projected moving average slope prediction ${this.mnemonicSlopePrediction}`;
        this.mnemonicSma = projectedMovingAverageSmaMnemonic(resolvedParams);
        this.descriptionSma = `Projected moving average SMA ${this.mnemonicSma}`;
    }

    public reset(): void {
        this.priceRing.fill(0.0);
        this.nextSlot = 0;
        this.count = 0;
        this.slopeRing.fill(0.0);
        this.slopeHead = 0;
        this.validSlopes = 0;
        this.lastOutput = unavailableOutput();
    }

    public get length(): number {
        return this.parameters.length;
    }

    public get warmupBars(): number {
        return this.parameters.length - 1;
    }

    public get predictionWarmupBars(): number {
        return this.parameters.length + 1;
    }

    public get slopePredictionWarmupBars(): number {
        return this.parameters.length + 3;
    }

    public get samplesSeen(): number {
        return this.count;
    }

    public get value(): number {
        return this.lastOutput.pma;
    }

    public get pma(): number {
        return this.lastOutput.pma;
    }

    public get slope(): number {
        return this.lastOutput.slope;
    }

    public get prediction(): number {
        return this.lastOutput.prediction;
    }

    public get slopePrediction(): number {
        return this.lastOutput.slopePrediction;
    }

    public get sma(): number {
        return this.lastOutput.sma;
    }

    public get output(): ProjectedMovingAverageResult {
        return this.lastOutput;
    }

    public get state(): ProjectedMovingAverageState {
        return {
            acceptedSamples: this.count,
            validSlopes: this.validSlopes,
            pma: this.lastOutput.pma,
            slope: this.lastOutput.slope,
            prediction: this.lastOutput.prediction,
            slopePrediction: this.lastOutput.slopePrediction,
            sma: this.lastOutput.sma,
        };
    }

    public isPrimed(): boolean {
        return this.count >= this.parameters.length;
    }

    public isPredictionPrimed(): boolean {
        return this.validSlopes >= 3;
    }

    public isSlopePredictionPrimed(): boolean {
        return this.validSlopes >= 5;
    }

    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.ProjectedMovingAverage,
            this.mnemonicText,
            this.descriptionText,
            [
                { mnemonic: this.mnemonicText, description: this.descriptionText },
                { mnemonic: this.mnemonicSlope, description: this.descriptionSlope },
                { mnemonic: this.mnemonicPrediction, description: this.descriptionPrediction },
                {
                    mnemonic: this.mnemonicSlopePrediction,
                    description: this.descriptionSlopePrediction,
                },
                { mnemonic: this.mnemonicSma, description: this.descriptionSma },
            ],
        );
    }

    public update(sampleValue: number): ProjectedMovingAverageResult {
        const sample = validateSample(sampleValue);
        if (Number.isNaN(sample)) {
            return unavailableOutput();
        }

        const length = this.parameters.length;
        const prospectiveNext = (this.nextSlot + 1) % length;
        const prospectiveCount = this.count + 1;
        if (prospectiveCount < length) {
            this.priceRing[this.nextSlot] = sample;
            this.nextSlot = prospectiveNext;
            this.count = prospectiveCount;
            this.lastOutput = unavailableOutput();
            return this.lastOutput;
        }

        let sx = 0.0;
        let sy = 0.0;
        let sxx = 0.0;
        let sxy = 0.0;
        for (let count = 1; count <= length; count++) {
            const observed =
                count === 1
                    ? sample
                    : this.priceRing[(prospectiveNext + length - count) % length];
            sx = sx + count;
            sy = sy + observed;
            sxx = sxx + count * count;
            sxy = sxy + count * observed;
        }

        const numerator = length * sxy - sx * sy;
        const denominator = length * sxx - sx * sx;
        const slope = -numerator / denominator;
        const sma = sy / length;
        const pma = sma + (slope * length) / 2.0;

        if (!Number.isFinite(slope) || !Number.isFinite(sma) || !Number.isFinite(pma)) {
            throw new Error('projected moving average arithmetic overflowed');
        }

        let prediction = NaN;
        if (this.validSlopes >= 2) {
            const slopeLagTwo = this.slopeRing[(this.slopeHead + 2) % SLOPE_HISTORY_CAPACITY];
            prediction = pma + 0.5 * (slope - slopeLagTwo) * length;
            if (!Number.isFinite(prediction)) {
                throw new Error('projected moving average prediction overflowed');
            }
        }

        let slopePrediction = NaN;
        if (this.validSlopes >= 4) {
            const slopeLagFour = this.slopeRing[this.slopeHead];
            slopePrediction = 1.5 * slope - 0.5 * slopeLagFour;
            if (!Number.isFinite(slopePrediction)) {
                throw new Error('projected moving average slope prediction overflowed');
            }
        }

        const computed: ProjectedMovingAverageResult = {
            pma,
            slope,
            prediction,
            slopePrediction,
            sma,
        };

        this.priceRing[this.nextSlot] = sample;
        this.nextSlot = prospectiveNext;
        this.count = prospectiveCount;
        this.slopeRing[this.slopeHead] = slope;
        this.slopeHead = (this.slopeHead + 1) % SLOPE_HISTORY_CAPACITY;
        this.validSlopes += 1;
        this.lastOutput = computed;
        return computed;
    }

    private wrapEntity(time: Date, computed: ProjectedMovingAverageResult): IndicatorOutput {
        const makeScalar = (scalarValue: number): Scalar => {
            const scalar = new Scalar();
            scalar.time = time;
            scalar.value = scalarValue;
            return scalar;
        };
        return [
            makeScalar(computed.pma),
            makeScalar(computed.slope),
            makeScalar(computed.prediction),
            makeScalar(computed.slopePrediction),
            makeScalar(computed.sma),
        ];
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
