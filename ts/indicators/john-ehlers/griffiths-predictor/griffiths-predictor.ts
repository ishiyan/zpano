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
import { GriffithsPredictorOutput } from './output';
import {
    GriffithsPredictorMode,
    GriffithsPredictorParams,
    defaultParams,
    griffithsPredictorMnemonic,
    griffithsPredictorPredictionMnemonic,
} from './params';

export {
    GriffithsPredictorMode,
    GriffithsPredictorOutput,
    GriffithsPredictorParams,
    defaultParams,
    griffithsPredictorMnemonic,
    griffithsPredictorPredictionMnemonic,
};

const SQRT_TWO = Math.sqrt(2.0);
const AGC_DECAY = 0.991;
const INITIAL_PEAK = 0.1;
const ARRAY_LIMIT = 200;

const ALLOWED_KEYS = new Set<string>([
    'lowerBound',
    'upperBound',
    'length',
    'barsForward',
    'predictorMode',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

export interface PredictorOutput {
    readonly signal: number;
    readonly prediction: number;
}

export interface PredictorState {
    readonly acceptedSamples: number;
    readonly highPass: number;
    readonly filtered: number;
    readonly peak: number;
    readonly signal: number;
    readonly fittedValue: number;
    readonly coefficients: readonly number[];
}

export interface ResolvedGriffithsPredictorParams {
    readonly lowerBound: number;
    readonly upperBound: number;
    readonly length: number;
    readonly barsForward: number;
    readonly predictorMode: GriffithsPredictorMode;
}

function validateIntegerInRange(
    value: unknown,
    name: string,
    minimum: number,
    maximum: number,
): number {
    if (typeof value !== 'number' || !Number.isInteger(value) || value < minimum || value > maximum) {
        throw new Error(`${name} must be an integer in [${minimum}, ${maximum}]`);
    }
    return value;
}

function validateMode(value: unknown): GriffithsPredictorMode {
    if (value === GriffithsPredictorMode.Article) {
        return GriffithsPredictorMode.Article;
    }
    if (value === GriffithsPredictorMode.TradeStation) {
        return GriffithsPredictorMode.TradeStation;
    }
    throw new Error(`predictorMode must be 'article' or 'tradestation'`);
}

function validateSample(value: unknown): number {
    if (typeof value !== 'number') {
        throw new Error('input must be a real number; NaN may mark missing data');
    }
    if (!Number.isFinite(value) && !Number.isNaN(value)) {
        throw new Error('input must not be infinite');
    }
    return value;
}

/** Ehlers' Griffiths Predictor indicator (January 2025 article). */
export class GriffithsPredictor implements Indicator {
    public readonly parameters: ResolvedGriffithsPredictorParams;
    private readonly muStep: number;
    private readonly primeCount: number;
    private readonly hp1: number;
    private readonly hp2: number;
    private readonly hp3: number;
    private readonly ss1: number;
    private readonly ss2: number;
    private readonly ss3: number;
    private readonly mnemonicValue: string;
    private readonly descriptionValue: string;
    private readonly mnemonicPred: string;
    private readonly descriptionPred: string;
    private readonly barComponentFunc: (bar: Bar) => number;
    private readonly quoteComponentFunc: (quote: Quote) => number;
    private readonly tradeComponentFunc: (trade: Trade) => number;

    private count = 0;
    private pricePrevious = 0.0;
    private priceOlder = 0.0;
    private hpPrevious = 0.0;
    private hpOlder = 0.0;
    private lpPrevious = 0.0;
    private lpOlder = 0.0;
    private peak = INITIAL_PEAK;
    private signalValue = 0.0;
    private fittedValue = 0.0;
    private historyValues: number[] = [];
    private coefficients: number[] = [];
    private lastOutput: PredictorOutput = { signal: Number.NaN, prediction: Number.NaN };

    public static default(): GriffithsPredictor {
        return new GriffithsPredictor(defaultParams());
    }

    public static fromParams(params?: GriffithsPredictorParams): GriffithsPredictor {
        return new GriffithsPredictor(params);
    }

    public constructor(params?: GriffithsPredictorParams) {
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
        }

        const lowerBound = validateIntegerInRange(
            params?.lowerBound ?? 18,
            'lowerBound',
            3,
            ARRAY_LIMIT,
        );
        const upperBound = validateIntegerInRange(
            params?.upperBound ?? 40,
            'upperBound',
            4,
            ARRAY_LIMIT,
        );
        const length = validateIntegerInRange(
            params?.length ?? 18,
            'length',
            2,
            ARRAY_LIMIT,
        );
        const barsForward = validateIntegerInRange(
            params?.barsForward ?? 2,
            'barsForward',
            1,
            ARRAY_LIMIT,
        );
        const resolvedMode = validateMode(
            params?.predictorMode ?? GriffithsPredictorMode.Article,
        );
        if (lowerBound >= upperBound) {
            throw new Error('lowerBound must be strictly less than upperBound');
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

        this.parameters = {
            lowerBound,
            upperBound,
            length,
            barsForward,
            predictorMode: resolvedMode,
        };
        this.muStep = 1.0 / length;
        this.primeCount = Math.max(4, length);

        const hpAngle = (SQRT_TWO * Math.PI) / upperBound;
        const hpAlpha = Math.exp(-hpAngle);
        this.hp2 = 2.0 * hpAlpha * Math.cos(hpAngle);
        this.hp3 = -hpAlpha * hpAlpha;
        this.hp1 = (1.0 + this.hp2 - this.hp3) / 4.0;

        const ssAngle = (SQRT_TWO * Math.PI) / lowerBound;
        const ssAlpha = Math.exp(-ssAngle);
        this.ss2 = 2.0 * ssAlpha * Math.cos(ssAngle);
        this.ss3 = -ssAlpha * ssAlpha;
        this.ss1 = 1.0 - this.ss2 - this.ss3;

        this.barComponentFunc = barComponentValue(barComp);
        this.quoteComponentFunc = quoteComponentValue(quoteComp);
        this.tradeComponentFunc = tradeComponentValue(tradeComp);

        const resolvedParams: GriffithsPredictorParams = {
            lowerBound,
            upperBound,
            length,
            barsForward,
            predictorMode: resolvedMode,
            barComponent: barComp,
            quoteComponent: quoteComp,
            tradeComponent: tradeComp,
        };
        this.mnemonicValue = griffithsPredictorMnemonic(resolvedParams);
        this.descriptionValue = `Griffiths predictor ${this.mnemonicValue}`;
        this.mnemonicPred = griffithsPredictorPredictionMnemonic(resolvedParams);
        this.descriptionPred = `Griffiths predictor prediction ${this.mnemonicPred}`;

        this.reset();
    }

    public get lowerBound(): number {
        return this.parameters.lowerBound;
    }

    public get upperBound(): number {
        return this.parameters.upperBound;
    }

    public get length(): number {
        return this.parameters.length;
    }

    public get barsForward(): number {
        return this.parameters.barsForward;
    }

    public get predictorMode(): GriffithsPredictorMode {
        return this.parameters.predictorMode;
    }

    public get warmupBars(): number {
        return this.primeCount - 1;
    }

    public get samplesSeen(): number {
        return this.count;
    }

    public get signal(): number {
        return this.lastOutput.signal;
    }

    public get prediction(): number {
        return this.lastOutput.prediction;
    }

    public get output(): PredictorOutput {
        return {
            signal: this.lastOutput.signal,
            prediction: this.lastOutput.prediction,
        };
    }

    public get state(): PredictorState {
        return {
            acceptedSamples: this.count,
            highPass: this.hpPrevious,
            filtered: this.lpPrevious,
            peak: this.peak,
            signal: this.signalValue,
            fittedValue: this.fittedValue,
            coefficients: this.coefficients.slice(),
        };
    }

    public reset(): void {
        this.count = 0;
        this.pricePrevious = 0.0;
        this.priceOlder = 0.0;
        this.hpPrevious = 0.0;
        this.hpOlder = 0.0;
        this.lpPrevious = 0.0;
        this.lpOlder = 0.0;
        this.peak = INITIAL_PEAK;
        this.signalValue = 0.0;
        this.fittedValue = 0.0;
        this.historyValues = new Array<number>(this.parameters.length).fill(0.0);
        this.coefficients = new Array<number>(this.parameters.length + 1).fill(0.0);
        this.lastOutput = { signal: Number.NaN, prediction: Number.NaN };
    }

    public isPrimed(): boolean {
        return this.count >= this.primeCount;
    }

    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.GriffithsPredictor,
            this.mnemonicValue,
            this.descriptionValue,
            [
                { mnemonic: this.mnemonicValue, description: this.descriptionValue },
                { mnemonic: this.mnemonicPred, description: this.descriptionPred },
            ],
        );
    }

    public update(value: number): PredictorOutput {
        const sample = validateSample(value);
        if (Number.isNaN(sample)) {
            return { signal: Number.NaN, prediction: Number.NaN };
        }

        const nextCount = this.count + 1;
        let highPass = 0.0;
        let filtered = 0.0;
        if (nextCount >= 4) {
            highPass =
                this.hp1 * (sample - 2.0 * this.pricePrevious + this.priceOlder) +
                this.hp2 * this.hpPrevious +
                this.hp3 * this.hpOlder;
            filtered =
                this.ss1 * ((highPass + this.hpPrevious) / 2.0) +
                this.ss2 * this.lpPrevious +
                this.ss3 * this.lpOlder;
            if (!Number.isFinite(highPass) || !Number.isFinite(filtered)) {
                throw new Error('input causes non-finite filter arithmetic; state was not changed');
            }
        }

        let nextPeak = AGC_DECAY * this.peak;
        if (Math.abs(filtered) > nextPeak) {
            nextPeak = Math.abs(filtered);
        }
        let nextSignal = this.signalValue;
        if (nextPeak !== 0.0) {
            nextSignal = filtered / nextPeak;
        }
        if (!Number.isFinite(nextSignal)) {
            throw new Error('normalized signal overflowed');
        }

        const length = this.parameters.length;
        const nextHistory = new Array<number>(length);
        nextHistory[0] = nextSignal;
        for (let index = 1; index < length; index++) {
            nextHistory[index] = this.historyValues[index - 1];
        }

        const window = new Array<number>(length + 1).fill(0.0);
        for (let tap = 1; tap <= length; tap++) {
            window[tap] = nextHistory[length - tap];
        }

        let fitted = 0.0;
        for (let tap = 1; tap <= length; tap++) {
            fitted += window[length - tap] * this.coefficients[tap];
        }
        const errorTerm = window[length] - fitted;
        const nextCoefficients = this.coefficients.slice();
        for (let tap = 1; tap <= length; tap++) {
            nextCoefficients[tap] += this.muStep * errorTerm * window[length - tap];
            if (!Number.isFinite(nextCoefficients[tap])) {
                throw new Error('adaptive coefficient calculation overflowed');
            }
        }

        const forecastWindow = window.slice();
        let prediction = 0.0;
        const isTradeStation =
            this.parameters.predictorMode === GriffithsPredictorMode.TradeStation;
        for (let advance = 1; advance <= this.parameters.barsForward; advance++) {
            prediction = 0.0;
            for (let tap = 1; tap <= length; tap++) {
                prediction += forecastWindow[length + 1 - tap] * nextCoefficients[tap];
            }
            if (isTradeStation) {
                for (let index = advance; index <= length - advance; index++) {
                    forecastWindow[index] = forecastWindow[index + 1];
                }
            }
            for (let index = 1; index < length; index++) {
                forecastWindow[index] = forecastWindow[index + 1];
            }
            forecastWindow[length] = prediction;
        }
        if (!Number.isFinite(prediction)) {
            throw new Error('forecast overflowed; shorten barsForward');
        }

        this.count = nextCount;
        this.priceOlder = this.pricePrevious;
        this.pricePrevious = sample;
        this.hpOlder = this.hpPrevious;
        this.hpPrevious = highPass;
        this.lpOlder = this.lpPrevious;
        this.lpPrevious = filtered;
        this.peak = nextPeak;
        this.signalValue = nextSignal;
        this.fittedValue = fitted;
        this.historyValues = nextHistory;
        this.coefficients = nextCoefficients;

        if (this.isPrimed()) {
            this.lastOutput = { signal: nextSignal, prediction };
        } else {
            this.lastOutput = { signal: Number.NaN, prediction: Number.NaN };
        }
        return {
            signal: this.lastOutput.signal,
            prediction: this.lastOutput.prediction,
        };
    }

    private wrapEntity(time: Date, computed: PredictorOutput): IndicatorOutput {
        const signalScalar = new Scalar();
        signalScalar.time = time;
        signalScalar.value = computed.signal;

        const predScalar = new Scalar();
        predScalar.time = time;
        predScalar.value = computed.prediction;

        return [signalScalar, predScalar];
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
