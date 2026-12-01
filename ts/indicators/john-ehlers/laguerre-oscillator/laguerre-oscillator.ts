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
import { LaguerreOscillatorOutput } from './output';
import {
    LaguerreOscillatorParams,
    defaultParams,
    formatNumber,
    laguerreOscillatorMnemonic,
} from './params';

export {
    LaguerreOscillatorOutput,
    LaguerreOscillatorParams,
    defaultParams,
    formatNumber,
    laguerreOscillatorMnemonic,
};

const SQRT_TWO = Math.sqrt(2.0);
const MIN_LENGTH = 1.0;
const PASSTHROUGH_COUNT = 3;
const RMS_LENGTH = 100;
const WARMUP_BARS = 99;

const ALLOWED_KEYS = new Set<string>([
    'length',
    'gamma',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

/** Immutable diagnostic snapshot of committed internal LGOSC state. */
export interface LaguerreOscillatorState {
    readonly acceptedSamples: number;
    readonly price1: number;
    readonly price2: number;
    readonly output1: number;
    readonly output2: number;
    readonly l0: number;
    readonly l1: number;
    readonly signal: number;
    readonly rmsCount: number;
    readonly rmsNext: number;
    readonly squares: readonly number[];
    readonly rmsState: number;
    readonly outputState: number;
    readonly rms: number;
}

/** Resolved numeric parameters for LaguerreOscillator. */
export interface ResolvedLaguerreOscillatorParams {
    readonly length: number;
    readonly gamma: number;
}

function validateLength(candidate: unknown): number {
    if (typeof candidate !== 'number' || !Number.isFinite(candidate) || candidate < MIN_LENGTH) {
        throw new Error('length must be a finite real >= 1');
    }
    return candidate;
}

function validateGamma(candidate: unknown): number {
    if (typeof candidate !== 'number' || !Number.isFinite(candidate) || candidate < 0.0 || candidate >= 1.0) {
        throw new Error('gamma must be a finite real in [0, 1)');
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

function smootherCoefficients(length: number): readonly [number, number, number] {
    const angle = (SQRT_TWO * Math.PI) / length;
    const attenuation = Math.exp(-angle);
    const coeff2 = 2.0 * attenuation * Math.cos(angle);
    const coeff3 = -attenuation * attenuation;
    const coeff1 = (1.0 + coeff2 - coeff3) / 4.0;
    if (!Number.isFinite(coeff1) || !Number.isFinite(coeff2) || !Number.isFinite(coeff3)) {
        throw new Error('length must yield finite Ultimate Smoother coefficients');
    }
    return [coeff1, coeff2, coeff3];
}

/** Ehlers' Laguerre Oscillator (LGOSC). */
export class LaguerreOscillator extends LineIndicator {
    public readonly parameters: ResolvedLaguerreOscillatorParams;
    private readonly coeff1: number;
    private readonly coeff2: number;
    private readonly coeff3: number;

    private count = 0;
    private price1 = 0.0;
    private price2 = 0.0;
    private output1 = 0.0;
    private output2 = 0.0;
    private l0Value = 0.0;
    private l1Value = 0.0;
    private signalValue = 0.0;
    private squares: number[] = new Array<number>(RMS_LENGTH).fill(0.0);
    private rmsCount = 0;
    private rmsNext = 0;
    private rmsState = 0.0;
    private outputState = 0.0;
    private rmsValue = Number.NaN;
    private currentValue = Number.NaN;

    public static default(): LaguerreOscillator {
        return new LaguerreOscillator(defaultParams());
    }

    public static fromParams(params?: LaguerreOscillatorParams): LaguerreOscillator {
        return new LaguerreOscillator(params);
    }

    public constructor(params?: LaguerreOscillatorParams) {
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

        const length = validateLength(params?.length ?? 30.0);
        const gamma = validateGamma(params?.gamma ?? 0.5);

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

        const [coeff1, coeff2, coeff3] = smootherCoefficients(length);

        this.parameters = { length, gamma };
        this.coeff1 = coeff1;
        this.coeff2 = coeff2;
        this.coeff3 = coeff3;

        this.mnemonic = laguerreOscillatorMnemonic({
            length,
            gamma,
            barComponent: params?.barComponent,
            quoteComponent: params?.quoteComponent,
            tradeComponent: params?.tradeComponent,
        });
        this.description = `Laguerre Oscillator ${this.mnemonic}`;
        this.barComponent = params?.barComponent;
        this.quoteComponent = params?.quoteComponent;
        this.tradeComponent = params?.tradeComponent;
        this.reset();
    }

    /** Clears streaming state while preserving configuration and coefficients. */
    public reset(): void {
        this.count = 0;
        this.price1 = 0.0;
        this.price2 = 0.0;
        this.output1 = 0.0;
        this.output2 = 0.0;
        this.l0Value = 0.0;
        this.l1Value = 0.0;
        this.signalValue = 0.0;
        this.squares = new Array<number>(RMS_LENGTH).fill(0.0);
        this.rmsCount = 0;
        this.rmsNext = 0;
        this.rmsState = 0.0;
        this.outputState = 0.0;
        this.rmsValue = Number.NaN;
        this.currentValue = Number.NaN;
        this.primed = false;
    }

    public get length(): number {
        return this.parameters.length;
    }

    public get gamma(): number {
        return this.parameters.gamma;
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

    public get l0(): number {
        return this.l0Value;
    }

    public get l1(): number {
        return this.l1Value;
    }

    public get signal(): number {
        return this.signalValue;
    }

    public get rms(): number {
        return this.rmsValue;
    }

    public get state(): LaguerreOscillatorState {
        return {
            acceptedSamples: this.count,
            price1: this.price1,
            price2: this.price2,
            output1: this.output1,
            output2: this.output2,
            l0: this.l0Value,
            l1: this.l1Value,
            signal: this.signalValue,
            rmsCount: this.rmsCount,
            rmsNext: this.rmsNext,
            squares: this.squares.slice(),
            rmsState: this.rmsState,
            outputState: this.outputState,
            rms: this.rmsValue,
        };
    }

    /** Describes the output data of the indicator. */
    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.LaguerreOscillator,
            this.mnemonic,
            this.description,
            [{ mnemonic: this.mnemonic, description: this.description }],
        );
    }

    /** Consumes one scalar sample and returns the Laguerre Oscillator value. */
    public update(sample: number): number {
        const price = validateSample(sample);
        if (Number.isNaN(price)) {
            return Number.NaN;
        }

        let nextL0: number;
        if (this.count < PASSTHROUGH_COUNT) {
            nextL0 = price;
        } else {
            nextL0 =
                (1.0 - this.coeff1) * price +
                (2.0 * this.coeff1 - this.coeff2) * this.price1 -
                (this.coeff1 + this.coeff3) * this.price2 +
                this.coeff2 * this.output1 +
                this.coeff3 * this.output2;
            if (!Number.isFinite(nextL0)) {
                throw new Error('Ultimate Smoother output must be finite');
            }
        }

        const gamma = this.parameters.gamma;
        const nextL1 = -gamma * nextL0 + this.l0Value + gamma * this.l1Value;
        if (!Number.isFinite(nextL1)) {
            throw new Error('Laguerre allpass stage output must be finite');
        }

        const nextSignal = nextL0 - nextL1;
        if (!Number.isFinite(nextSignal)) {
            throw new Error('Laguerre oscillator difference must be finite');
        }

        const square = nextSignal * nextSignal;
        if (!Number.isFinite(square)) {
            throw new Error('squared Laguerre oscillator difference must be finite');
        }

        const writeIndex = this.rmsNext;
        const updatedRmsCount =
            this.rmsCount >= RMS_LENGTH ? RMS_LENGTH : this.rmsCount + 1;
        const updatedRmsNext = (writeIndex + 1) % RMS_LENGTH;

        let nextRmsState = this.rmsState;
        let nextOutputState = this.outputState;
        let rmsOutput = Number.NaN;
        let published = Number.NaN;

        if (updatedRmsCount === RMS_LENGTH) {
            let sumSquares = 0.0 + square;
            for (let lag = 1; lag < RMS_LENGTH; lag++) {
                const ringIndex = (writeIndex + RMS_LENGTH - lag) % RMS_LENGTH;
                sumSquares = sumSquares + this.squares[ringIndex];
            }
            if (!Number.isFinite(sumSquares)) {
                throw new Error('RMS squared sum must be finite');
            }

            if (sumSquares !== 0.0) {
                nextRmsState = Math.sqrt(sumSquares / RMS_LENGTH);
            }
            rmsOutput = nextRmsState;

            if (nextRmsState !== 0.0) {
                const candidateOutput = nextSignal / nextRmsState;
                if (!Number.isFinite(candidateOutput)) {
                    throw new Error('normalized Laguerre Oscillator output must be finite');
                }
                nextOutputState = candidateOutput;
            }
            published = nextOutputState;
        }

        this.squares[writeIndex] = square;
        this.rmsCount = updatedRmsCount;
        this.rmsNext = updatedRmsNext;
        this.rmsState = nextRmsState;
        this.outputState = nextOutputState;
        this.price2 = this.price1;
        this.price1 = price;
        this.output2 = this.output1;
        this.output1 = nextL0;
        this.l0Value = nextL0;
        this.l1Value = nextL1;
        this.signalValue = nextSignal;
        this.rmsValue = rmsOutput;
        this.count += 1;
        this.primed = this.count > WARMUP_BARS;
        this.currentValue = published;
        return published;
    }
}
