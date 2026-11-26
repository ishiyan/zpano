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
import { Heatmap } from '../../core/outputs/heatmap';
import { GriffithsSpectrumOutput } from './output';
import {
    GriffithsSpectrumParams,
    defaultParams,
    griffithsSpectrumInstantaneousPeriodMnemonic,
    griffithsSpectrumMnemonic,
} from './params';

export {
    GriffithsSpectrumOutput,
    GriffithsSpectrumParams,
    defaultParams,
    griffithsSpectrumInstantaneousPeriodMnemonic,
    griffithsSpectrumMnemonic,
};

const SQRT_TWO = Math.sqrt(2.0);
const TWO_PI = 2.0 * Math.PI;
const AGC_DECAY = 0.991;
const INITIAL_PEAK = 0.1;
const POWER_SCALE = 0.1;
const POWER_MEMORY = 0.9;
const ARRAY_LIMIT = 99;

const ALLOWED_KEYS = new Set<string>([
    'lowerBound',
    'upperBound',
    'length',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

export interface SpectrumOutput {
    readonly heatmap: Heatmap;
    readonly instantaneousPeriod: number;
}

export interface SpectrumState {
    readonly acceptedSamples: number;
    readonly highPass: number;
    readonly filtered: number;
    readonly peak: number;
    readonly signal: number;
    readonly fittedValue: number;
    readonly coefficients: readonly number[];
    readonly power: readonly number[];
}

export interface ResolvedGriffithsSpectrumParams {
    readonly lowerBound: number;
    readonly upperBound: number;
    readonly length: number;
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

function validateSample(value: unknown): number {
    if (typeof value !== 'number') {
        throw new Error('input must be a real number; NaN may mark missing data');
    }
    if (!Number.isFinite(value) && !Number.isNaN(value)) {
        throw new Error('input must not be infinite');
    }
    return value;
}

function cloneSpectrumOutput(source: SpectrumOutput): SpectrumOutput {
    if (source.heatmap.isEmpty()) {
        return {
            heatmap: Heatmap.newEmptyHeatmap(
                source.heatmap.time,
                source.heatmap.parameterFirst,
                source.heatmap.parameterLast,
                source.heatmap.parameterResolution,
            ),
            instantaneousPeriod: source.instantaneousPeriod,
        };
    }
    return {
        heatmap: Heatmap.newHeatmap(
            source.heatmap.time,
            source.heatmap.parameterFirst,
            source.heatmap.parameterLast,
            source.heatmap.parameterResolution,
            source.heatmap.valueMin,
            source.heatmap.valueMax,
            source.heatmap.values.slice(),
        ),
        instantaneousPeriod: source.instantaneousPeriod,
    };
}

/** Ehlers' Griffiths Spectrum indicator (January 2025 article). */
export class GriffithsSpectrum implements Indicator {
    public readonly parameters: ResolvedGriffithsSpectrumParams;
    private readonly binsCount: number;
    private readonly muStep: number;
    private readonly primeCount: number;
    private readonly hp1: number;
    private readonly hp2: number;
    private readonly hp3: number;
    private readonly ss1: number;
    private readonly ss2: number;
    private readonly ss3: number;
    private readonly cosines: number[][];
    private readonly sines: number[][];
    private readonly mnemonicValue: string;
    private readonly descriptionValue: string;
    private readonly mnemonicIP: string;
    private readonly descriptionIP: string;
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
    private signal = 0.0;
    private fittedValue = 0.0;
    private history: number[] = [];
    private coefficients: number[] = [];
    private power: number[] = [];
    private lastOutput!: SpectrumOutput;

    public static default(): GriffithsSpectrum {
        return new GriffithsSpectrum(defaultParams());
    }

    public static fromParams(params?: GriffithsSpectrumParams): GriffithsSpectrum {
        return new GriffithsSpectrum(params);
    }

    public constructor(params?: GriffithsSpectrumParams) {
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
            params?.lowerBound ?? 10,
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
        const length = validateIntegerInRange(params?.length ?? 40, 'length', 2, ARRAY_LIMIT);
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

        this.parameters = { lowerBound, upperBound, length };
        this.binsCount = upperBound - lowerBound + 1;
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

        this.cosines = new Array<number[]>(this.binsCount);
        this.sines = new Array<number[]>(this.binsCount);
        for (let binIndex = 0; binIndex < this.binsCount; binIndex++) {
            const period = lowerBound + binIndex;
            const cosineRow = new Array<number>(length + 1).fill(0.0);
            const sineRow = new Array<number>(length + 1).fill(0.0);
            for (let tap = 1; tap <= length; tap++) {
                const angle = (TWO_PI * tap) / period;
                cosineRow[tap] = Math.cos(angle);
                sineRow[tap] = Math.sin(angle);
            }
            this.cosines[binIndex] = cosineRow;
            this.sines[binIndex] = sineRow;
        }

        this.barComponentFunc = barComponentValue(barComp);
        this.quoteComponentFunc = quoteComponentValue(quoteComp);
        this.tradeComponentFunc = tradeComponentValue(tradeComp);

        const resolvedParams: GriffithsSpectrumParams = {
            lowerBound,
            upperBound,
            length,
            barComponent: barComp,
            quoteComponent: quoteComp,
            tradeComponent: tradeComp,
        };
        this.mnemonicValue = griffithsSpectrumMnemonic(resolvedParams);
        this.descriptionValue = `Griffiths spectrum ${this.mnemonicValue}`;
        this.mnemonicIP = griffithsSpectrumInstantaneousPeriodMnemonic(resolvedParams);
        this.descriptionIP = `Griffiths spectrum instantaneous period ${this.mnemonicIP}`;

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

    public get warmupBars(): number {
        return this.primeCount - 1;
    }

    public get samplesSeen(): number {
        return this.count;
    }

    public get state(): SpectrumState {
        return {
            acceptedSamples: this.count,
            highPass: this.hpPrevious,
            filtered: this.lpPrevious,
            peak: this.peak,
            signal: this.signal,
            fittedValue: this.fittedValue,
            coefficients: this.coefficients.slice(),
            power: this.power.slice(),
        };
    }

    public get output(): SpectrumOutput {
        return cloneSpectrumOutput(this.lastOutput);
    }

    private unavailableOutput(time: Date): SpectrumOutput {
        return {
            heatmap: Heatmap.newEmptyHeatmap(
                time,
                this.parameters.lowerBound,
                this.parameters.upperBound,
                1.0,
            ),
            instantaneousPeriod: Number.NaN,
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
        this.signal = 0.0;
        this.fittedValue = 0.0;
        this.history = new Array<number>(this.parameters.length).fill(0.0);
        this.coefficients = new Array<number>(this.parameters.length + 2).fill(0.0);
        this.power = new Array<number>(this.binsCount).fill(0.0);
        this.lastOutput = this.unavailableOutput(new Date(0));
    }

    public isPrimed(): boolean {
        return this.count >= this.primeCount;
    }

    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.GriffithsSpectrum,
            this.mnemonicValue,
            this.descriptionValue,
            [
                { mnemonic: this.mnemonicValue, description: this.descriptionValue },
                { mnemonic: this.mnemonicIP, description: this.descriptionIP },
            ],
        );
    }

    public update(value: number, time: Date = new Date(0)): SpectrumOutput {
        const sample = validateSample(value);
        if (Number.isNaN(sample)) {
            return this.unavailableOutput(time);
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
        let nextSignal = this.signal;
        if (nextPeak !== 0.0) {
            nextSignal = filtered / nextPeak;
        }
        if (!Number.isFinite(nextPeak) || !Number.isFinite(nextSignal)) {
            throw new Error('input causes non-finite AGC arithmetic; state was not changed');
        }

        const length = this.parameters.length;
        const nextHistory = new Array<number>(length);
        nextHistory[0] = nextSignal;
        for (let historyIndex = 1; historyIndex < length; historyIndex++) {
            nextHistory[historyIndex] = this.history[historyIndex - 1];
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
                throw new Error(
                    'input causes non-finite adaptive coefficient arithmetic; state was not changed',
                );
            }
        }

        const rawPower = new Array<number>(this.binsCount);
        for (let binIndex = 0; binIndex < this.binsCount; binIndex++) {
            const cosineRow = this.cosines[binIndex];
            const sineRow = this.sines[binIndex];
            let realPart = 0.0;
            let imaginaryPart = 0.0;
            for (let tap = 1; tap <= length; tap++) {
                const coefficient = nextCoefficients[tap];
                realPart += coefficient * cosineRow[tap];
                imaginaryPart += coefficient * sineRow[tap];
            }
            const denominator = (1.0 - realPart) * (1.0 - realPart) + imaginaryPart * imaginaryPart;
            if (denominator <= 0.0 || !Number.isFinite(denominator)) {
                throw new Error('all-pole spectrum denominator is not finite and positive');
            }
            const powerBin = POWER_SCALE / denominator;
            if (!Number.isFinite(powerBin)) {
                throw new Error('all-pole spectrum power overflowed');
            }
            rawPower[binIndex] = powerBin;
        }

        const smoothedPower = new Array<number>(this.binsCount);
        let maximumPower = 0.0;
        for (let binIndex = 0; binIndex < this.binsCount; binIndex++) {
            const powerBin = rawPower[binIndex] + POWER_MEMORY * this.power[binIndex];
            smoothedPower[binIndex] = powerBin;
            if (binIndex === 0 || powerBin > maximumPower) {
                maximumPower = powerBin;
            }
        }
        if (maximumPower !== 0.0) {
            for (let binIndex = 0; binIndex < this.binsCount; binIndex++) {
                smoothedPower[binIndex] /= maximumPower;
                if (!Number.isFinite(smoothedPower[binIndex])) {
                    throw new Error('normalized spectrum power overflowed');
                }
            }
        }

        let peakMaximum = 0.0;
        let peakPeriod = this.parameters.lowerBound;
        for (let binIndex = 0; binIndex < this.binsCount; binIndex++) {
            const powerBin = smoothedPower[binIndex];
            if (powerBin > peakMaximum) {
                peakMaximum = powerBin;
                peakPeriod = this.parameters.lowerBound + binIndex;
            }
        }

        this.count = nextCount;
        this.priceOlder = this.pricePrevious;
        this.pricePrevious = sample;
        this.hpOlder = this.hpPrevious;
        this.hpPrevious = highPass;
        this.lpOlder = this.lpPrevious;
        this.lpPrevious = filtered;
        this.peak = nextPeak;
        this.signal = nextSignal;
        this.fittedValue = fitted;
        this.history = nextHistory;
        this.coefficients = nextCoefficients;
        this.power = smoothedPower;

        if (this.isPrimed()) {
            let valueMin = smoothedPower[0];
            let valueMax = smoothedPower[0];
            for (let binIndex = 1; binIndex < smoothedPower.length; binIndex++) {
                const cell = smoothedPower[binIndex];
                if (cell < valueMin) valueMin = cell;
                if (cell > valueMax) valueMax = cell;
            }
            this.lastOutput = {
                heatmap: Heatmap.newHeatmap(
                    time,
                    this.parameters.lowerBound,
                    this.parameters.upperBound,
                    1.0,
                    valueMin,
                    valueMax,
                    smoothedPower.slice(),
                ),
                instantaneousPeriod: peakPeriod,
            };
        } else {
            this.lastOutput = this.unavailableOutput(time);
        }

        return cloneSpectrumOutput(this.lastOutput);
    }

    private wrapEntity(time: Date, result: SpectrumOutput): IndicatorOutput {
        const ipScalar = new Scalar();
        ipScalar.time = time;
        ipScalar.value = result.instantaneousPeriod;
        return [result.heatmap, ipScalar];
    }

    public updateScalar(sample: Scalar): IndicatorOutput {
        return this.wrapEntity(sample.time, this.update(sample.value, sample.time));
    }

    public updateBar(sample: Bar): IndicatorOutput {
        return this.wrapEntity(
            sample.time,
            this.update(this.barComponentFunc(sample), sample.time),
        );
    }

    public updateQuote(sample: Quote): IndicatorOutput {
        return this.wrapEntity(
            sample.time,
            this.update(this.quoteComponentFunc(sample), sample.time),
        );
    }

    public updateTrade(sample: Trade): IndicatorOutput {
        return this.wrapEntity(
            sample.time,
            this.update(this.tradeComponentFunc(sample), sample.time),
        );
    }
}
