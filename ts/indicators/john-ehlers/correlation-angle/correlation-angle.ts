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
import { CorrelationAngleOutput } from './output';
import {
    CorrelationAngleParams,
    Params,
    correlationAngleImagMnemonic,
    correlationAngleMnemonic,
    correlationAngleRealMnemonic,
    correlationAngleStateMnemonic,
    defaultParams,
    formatNumber,
} from './params';

export {
    CorrelationAngleOutput,
    CorrelationAngleParams,
    Params,
    correlationAngleImagMnemonic,
    correlationAngleMnemonic,
    correlationAngleRealMnemonic,
    correlationAngleStateMnemonic,
    defaultParams,
    formatNumber,
};

const PI = Math.PI;
const MAX_PERIOD_LENGTH = 1_000_000;

const ALLOWED_KEYS = new Set<string>([
    'period',
    'inputPeriod',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

/** Four scalar outputs returned by CorrelationAngle.update(). */
export interface CorrelationAngleResult {
    readonly angle: number;
    readonly state: number;
    readonly real: number;
    readonly imag: number;
}

/** Immutable snapshot of committed internal CorrelationAngle state. */
export interface CorrelationAngleState {
    readonly acceptedSamples: number;
    readonly angle: number;
    readonly state: number;
    readonly real: number;
    readonly imag: number;
}

/** Resolved numeric parameters for CorrelationAngle. */
export interface ResolvedCorrelationAngleParams {
    readonly period: number;
    readonly inputPeriod: number;
}

function validateInteger(candidate: unknown, fieldName: string, minimum: number): number {
    if (
        typeof candidate !== 'number' ||
        !Number.isInteger(candidate) ||
        candidate < minimum ||
        candidate > MAX_PERIOD_LENGTH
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

function validateSample(candidate: unknown): number {
    if (typeof candidate !== 'number') {
        throw new Error('sample must be a real number');
    }
    if (!Number.isFinite(candidate) && !Number.isNaN(candidate)) {
        throw new Error('sample must be finite or NaN');
    }
    return candidate;
}

function unavailableResult(): CorrelationAngleResult {
    return {
        angle: Number.NaN,
        state: Number.NaN,
        real: Number.NaN,
        imag: Number.NaN,
    };
}

function phaseStep(
    realValue: number,
    imagValue: number,
    previousAngle: number,
): [number, number] {
    let angleValue = previousAngle;
    if (imagValue !== 0.0) {
        angleValue = 90.0 + (180.0 / PI) * Math.atan(realValue / imagValue);
    }
    if (imagValue > 0.0) {
        angleValue = angleValue - 180.0;
    }
    if (previousAngle - angleValue < 270.0 && angleValue < previousAngle) {
        angleValue = previousAngle;
    }

    let stateValue = 0.0;
    if (Math.abs(angleValue - previousAngle) < 9.0 && angleValue < 0.0) {
        stateValue = -1.0;
    }
    if (Math.abs(angleValue - previousAngle) < 9.0 && angleValue >= 0.0) {
        stateValue = 1.0;
    }
    return [angleValue, stateValue];
}

/** Ehlers' June 2020 Correlation Angle (CORA) indicator. */
export class CorrelationAngle implements Indicator {
    private readonly parameters: ResolvedCorrelationAngleParams;
    private readonly mnemonicValue: string;
    private readonly descriptionValue: string;
    private readonly mnemonicState: string;
    private readonly descriptionState: string;
    private readonly mnemonicReal: string;
    private readonly descriptionReal: string;
    private readonly mnemonicImag: string;
    private readonly descriptionImag: string;
    private readonly cosine: Float64Array;
    private readonly negativeSine: Float64Array;
    private readonly barComponentFunc: (bar: Bar) => number;
    private readonly quoteComponentFunc: (quote: Quote) => number;
    private readonly tradeComponentFunc: (trade: Trade) => number;

    private priceRing: Float64Array = new Float64Array(0);
    private nextSlot = 0;
    private count = 0;
    private realState = 0.0;
    private imagState = 0.0;
    private angleState = 0.0;
    private lastOutput: CorrelationAngleResult = unavailableResult();

    public static default(): CorrelationAngle {
        return new CorrelationAngle(defaultParams());
    }

    public static fromParams(params?: CorrelationAngleParams): CorrelationAngle {
        return new CorrelationAngle(params);
    }

    public constructor(params?: CorrelationAngleParams) {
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

        const period = validateInteger(params?.period ?? 20, 'period', 1);
        const inputPeriod = validateReal(params?.inputPeriod ?? 20.0, 'inputPeriod', 0.0);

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

        this.parameters = { period, inputPeriod };
        this.cosine = new Float64Array(period);
        this.negativeSine = new Float64Array(period);
        for (let lag = 0; lag < period; lag += 1) {
            const argument = (2.0 * PI * lag) / period;
            this.cosine[lag] = Math.cos(argument);
            this.negativeSine[lag] = -Math.sin(argument);
        }

        this.barComponentFunc = barComponentValue(barComp);
        this.quoteComponentFunc = quoteComponentValue(quoteComp);
        this.tradeComponentFunc = tradeComponentValue(tradeComp);

        const resolvedParams: CorrelationAngleParams = {
            period,
            inputPeriod,
            barComponent: params?.barComponent,
            quoteComponent: params?.quoteComponent,
            tradeComponent: params?.tradeComponent,
        };
        this.mnemonicValue = correlationAngleMnemonic(resolvedParams);
        this.descriptionValue = `Correlation angle ${this.mnemonicValue}`;
        this.mnemonicState = correlationAngleStateMnemonic(resolvedParams);
        this.descriptionState = `Correlation angle state ${this.mnemonicState}`;
        this.mnemonicReal = correlationAngleRealMnemonic(resolvedParams);
        this.descriptionReal = `Correlation angle real ${this.mnemonicReal}`;
        this.mnemonicImag = correlationAngleImagMnemonic(resolvedParams);
        this.descriptionImag = `Correlation angle imaginary ${this.mnemonicImag}`;

        this.reset();
    }

    public get period(): number {
        return this.parameters.period;
    }

    public get inputPeriod(): number {
        return this.parameters.inputPeriod;
    }

    public get warmupBars(): number {
        return this.parameters.period - 1;
    }

    public get samplesSeen(): number {
        return this.count;
    }

    public get angle(): number {
        return this.lastOutput.angle;
    }

    public get marketState(): number {
        return this.lastOutput.state;
    }

    public get real(): number {
        return this.lastOutput.real;
    }

    public get imag(): number {
        return this.lastOutput.imag;
    }

    public get output(): CorrelationAngleResult {
        return {
            angle: this.lastOutput.angle,
            state: this.lastOutput.state,
            real: this.lastOutput.real,
            imag: this.lastOutput.imag,
        };
    }

    public get state(): CorrelationAngleState {
        return {
            acceptedSamples: this.count,
            angle: this.lastOutput.angle,
            state: this.lastOutput.state,
            real: this.lastOutput.real,
            imag: this.lastOutput.imag,
        };
    }

    public reset(): void {
        this.priceRing = new Float64Array(this.parameters.period);
        this.nextSlot = 0;
        this.count = 0;
        this.realState = 0.0;
        this.imagState = 0.0;
        this.angleState = 0.0;
        this.lastOutput = unavailableResult();
    }

    public isPrimed(): boolean {
        return this.count >= this.parameters.period;
    }

    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.CorrelationAngle,
            this.mnemonicValue,
            this.descriptionValue,
            [
                { mnemonic: this.mnemonicValue, description: this.descriptionValue },
                { mnemonic: this.mnemonicState, description: this.descriptionState },
                { mnemonic: this.mnemonicReal, description: this.descriptionReal },
                { mnemonic: this.mnemonicImag, description: this.descriptionImag },
            ],
        );
    }

    private correlateWindow(
        latestPrice: number,
        template: Float64Array,
        previousComponent: number,
    ): number {
        const period = this.parameters.period;
        const nextSlot = this.nextSlot;
        let sumX = 0.0;
        let sumY = 0.0;
        let sumXX = 0.0;
        let sumXY = 0.0;
        let sumYY = 0.0;

        for (let lag = 0; lag < period; lag += 1) {
            const sampleX =
                lag === 0
                    ? latestPrice
                    : this.priceRing[(nextSlot + period - lag) % period];
            const sampleY = template[lag];
            sumX = sumX + sampleX;
            sumY = sumY + sampleY;
            sumXX = sumXX + sampleX * sampleX;
            sumXY = sumXY + sampleX * sampleY;
            sumYY = sumYY + sampleY * sampleY;
        }

        const priceVariance = period * sumXX - sumX * sumX;
        const templateVariance = period * sumYY - sumY * sumY;
        const numerator = period * sumXY - sumX * sumY;
        if (
            !Number.isFinite(sumX) ||
            !Number.isFinite(sumY) ||
            !Number.isFinite(sumXX) ||
            !Number.isFinite(sumXY) ||
            !Number.isFinite(sumYY) ||
            !Number.isFinite(numerator) ||
            !Number.isFinite(priceVariance) ||
            !Number.isFinite(templateVariance)
        ) {
            throw new Error('correlation sums must remain finite');
        }

        let correlationValue = previousComponent;
        if (priceVariance > 0.0 && templateVariance > 0.0) {
            const product = priceVariance * templateVariance;
            if (!Number.isFinite(product) || product <= 0.0) {
                throw new Error('positive correlation variance product must be finite and resolvable');
            }
            correlationValue = numerator / Math.sqrt(product);
            if (!Number.isFinite(correlationValue)) {
                throw new Error('correlation must remain finite');
            }
        }
        return correlationValue;
    }

    public update(sample: number): CorrelationAngleResult {
        const validatedSample = validateSample(sample);
        if (Number.isNaN(validatedSample)) {
            return unavailableResult();
        }

        const prospectiveCount = this.count + 1;
        let effectivePrice = validatedSample;
        if (this.parameters.inputPeriod !== 0.0) {
            const argument = (2.0 * PI * prospectiveCount) / this.parameters.inputPeriod;
            if (!Number.isFinite(argument)) {
                throw new Error('synthetic sinusoid argument must remain finite');
            }
            effectivePrice = Math.sin(argument);
        }

        const period = this.parameters.period;
        if (prospectiveCount < period) {
            this.priceRing[this.nextSlot] = effectivePrice;
            this.nextSlot = (this.nextSlot + 1) % period;
            this.count = prospectiveCount;
            this.lastOutput = unavailableResult();
            return unavailableResult();
        }

        const realValue = this.correlateWindow(effectivePrice, this.cosine, this.realState);
        const imagValue = this.correlateWindow(effectivePrice, this.negativeSine, this.imagState);
        const [angleValue, stateValue] = phaseStep(realValue, imagValue, this.angleState);
        if (!Number.isFinite(angleValue)) {
            throw new Error('phase angle must remain finite');
        }

        this.priceRing[this.nextSlot] = effectivePrice;
        this.nextSlot = (this.nextSlot + 1) % period;
        this.count = prospectiveCount;
        this.realState = realValue;
        this.imagState = imagValue;
        this.angleState = angleValue;

        const computed: CorrelationAngleResult = {
            angle: angleValue,
            state: stateValue,
            real: realValue,
            imag: imagValue,
        };
        this.lastOutput = computed;
        return {
            angle: computed.angle,
            state: computed.state,
            real: computed.real,
            imag: computed.imag,
        };
    }

    private wrapEntity(time: Date, computed: CorrelationAngleResult): IndicatorOutput {
        const angleScalar = new Scalar();
        angleScalar.time = time;
        angleScalar.value = computed.angle;

        const stateScalar = new Scalar();
        stateScalar.time = time;
        stateScalar.value = computed.state;

        const realScalar = new Scalar();
        realScalar.time = time;
        realScalar.value = computed.real;

        const imagScalar = new Scalar();
        imagScalar.time = time;
        imagScalar.value = computed.imag;

        return [angleScalar, stateScalar, realScalar, imagScalar];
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
