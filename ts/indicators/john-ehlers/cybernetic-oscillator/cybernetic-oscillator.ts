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
import { CyberneticOscillatorOutput } from './output';
import {
    CyberneticOscillatorParams,
    cyberneticOscillatorMnemonic,
    defaultParams,
    formatNumber,
} from './params';

export {
    CyberneticOscillatorOutput,
    CyberneticOscillatorParams,
    cyberneticOscillatorMnemonic,
    defaultParams,
    formatNumber,
};

const SQRT_TWO = Math.sqrt(2.0);
const MIN_PERIOD = 1.0;
const STARTUP_BARS = 3;
const RMS_LENGTH = 100;
const WARMUP_BARS = 99;

const ALLOWED_KEYS = new Set<string>([
    'highpassLength',
    'lowpassLength',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

/** Immutable diagnostic snapshot of committed internal CYOSC state. */
export interface CyberneticOscillatorState {
    readonly acceptedSamples: number;
    readonly price1: number;
    readonly price2: number;
    readonly hp1: number;
    readonly hp2: number;
    readonly lp1: number;
    readonly lp2: number;
    readonly rmsCount: number;
    readonly rmsNext: number;
    readonly squares: readonly number[];
    readonly rmsState: number;
    readonly outputState: number;
    readonly highpass: number;
    readonly smoothed: number;
    readonly rms: number;
}

/** Resolved numeric parameters for CyberneticOscillator. */
export interface ResolvedCyberneticOscillatorParams {
    readonly highpassLength: number;
    readonly lowpassLength: number;
}

function validateReal(candidate: unknown, name: string, minimum: number): number {
    if (typeof candidate !== 'number' || !Number.isFinite(candidate) || candidate < minimum) {
        throw new Error(`${name} must be a finite real >= ${minimum}`);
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

function filterCoefficients(
    period: number,
    isHighpass: boolean,
): readonly [number, number, number] {
    const angle = (SQRT_TWO * Math.PI) / period;
    const attenuation = Math.exp(-angle);
    const coeff2 = 2.0 * attenuation * Math.cos(angle);
    const coeff3 = -attenuation * attenuation;
    const coeff1 = isHighpass
        ? (1.0 + coeff2 - coeff3) / 4.0
        : 1.0 - coeff2 - coeff3;
    if (!Number.isFinite(coeff1) || !Number.isFinite(coeff2) || !Number.isFinite(coeff3)) {
        throw new Error('period must yield finite filter coefficients');
    }
    return [coeff1, coeff2, coeff3];
}

/** Ehlers' Cybernetic Oscillator (CYOSC). */
export class CyberneticOscillator extends LineIndicator {
    public readonly parameters: ResolvedCyberneticOscillatorParams;
    private readonly hpCoeff1: number;
    private readonly hpCoeff2: number;
    private readonly hpCoeff3: number;
    private readonly lpCoeff1: number;
    private readonly lpCoeff2: number;
    private readonly lpCoeff3: number;

    private count = 0;
    private price1 = 0.0;
    private price2 = 0.0;
    private hp1 = 0.0;
    private hp2 = 0.0;
    private lp1 = 0.0;
    private lp2 = 0.0;
    private squares: number[] = new Array<number>(RMS_LENGTH).fill(0.0);
    private rmsCount = 0;
    private rmsNext = 0;
    private rmsState = 0.0;
    private outputState = 0.0;
    private highpassValue = 0.0;
    private smoothedValue = 0.0;
    private rmsValue = Number.NaN;
    private currentValue = Number.NaN;

    public static default(): CyberneticOscillator {
        return new CyberneticOscillator(defaultParams());
    }

    public static fromParams(params?: CyberneticOscillatorParams): CyberneticOscillator {
        return new CyberneticOscillator(params);
    }

    public constructor(params?: CyberneticOscillatorParams) {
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

        const highpassLength = validateReal(
            params?.highpassLength ?? 30.0,
            'highpassLength',
            MIN_PERIOD,
        );
        const lowpassLength = validateReal(
            params?.lowpassLength ?? 20.0,
            'lowpassLength',
            MIN_PERIOD,
        );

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

        const [hpCoeff1, hpCoeff2, hpCoeff3] = filterCoefficients(highpassLength, true);
        const [lpCoeff1, lpCoeff2, lpCoeff3] = filterCoefficients(lowpassLength, false);

        this.parameters = { highpassLength, lowpassLength };
        this.hpCoeff1 = hpCoeff1;
        this.hpCoeff2 = hpCoeff2;
        this.hpCoeff3 = hpCoeff3;
        this.lpCoeff1 = lpCoeff1;
        this.lpCoeff2 = lpCoeff2;
        this.lpCoeff3 = lpCoeff3;

        this.mnemonic = cyberneticOscillatorMnemonic({
            highpassLength,
            lowpassLength,
            barComponent: params?.barComponent,
            quoteComponent: params?.quoteComponent,
            tradeComponent: params?.tradeComponent,
        });
        this.description = `Cybernetic Oscillator ${this.mnemonic}`;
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
        this.hp1 = 0.0;
        this.hp2 = 0.0;
        this.lp1 = 0.0;
        this.lp2 = 0.0;
        this.squares = new Array<number>(RMS_LENGTH).fill(0.0);
        this.rmsCount = 0;
        this.rmsNext = 0;
        this.rmsState = 0.0;
        this.outputState = 0.0;
        this.highpassValue = 0.0;
        this.smoothedValue = 0.0;
        this.rmsValue = Number.NaN;
        this.currentValue = Number.NaN;
        this.primed = false;
    }

    public get highpassLength(): number {
        return this.parameters.highpassLength;
    }

    public get lowpassLength(): number {
        return this.parameters.lowpassLength;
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

    public get highpass(): number {
        return this.highpassValue;
    }

    public get smoothed(): number {
        return this.smoothedValue;
    }

    public get rms(): number {
        return this.rmsValue;
    }

    public get state(): CyberneticOscillatorState {
        return {
            acceptedSamples: this.count,
            price1: this.price1,
            price2: this.price2,
            hp1: this.hp1,
            hp2: this.hp2,
            lp1: this.lp1,
            lp2: this.lp2,
            rmsCount: this.rmsCount,
            rmsNext: this.rmsNext,
            squares: this.squares.slice(),
            rmsState: this.rmsState,
            outputState: this.outputState,
            highpass: this.highpassValue,
            smoothed: this.smoothedValue,
            rms: this.rmsValue,
        };
    }

    /** Describes the output data of the indicator. */
    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.CyberneticOscillator,
            this.mnemonic,
            this.description,
            [{ mnemonic: this.mnemonic, description: this.description }],
        );
    }

    /** Consumes one scalar sample and returns the Cybernetic Oscillator value. */
    public update(sample: number): number {
        const price = validateSample(sample);
        if (Number.isNaN(price)) {
            return Number.NaN;
        }

        let highpassOutput = 0.0;
        if (this.count >= STARTUP_BARS) {
            const secondDifference = price - 2.0 * this.price1 + this.price2;
            if (!Number.isFinite(secondDifference)) {
                throw new Error('highpass price difference must be finite');
            }
            highpassOutput =
                this.hpCoeff1 * secondDifference +
                this.hpCoeff2 * this.hp1 +
                this.hpCoeff3 * this.hp2;
            if (!Number.isFinite(highpassOutput)) {
                throw new Error('highpass output must be finite');
            }
        }

        let lowpassOutput = 0.0;
        if (this.count < STARTUP_BARS) {
            lowpassOutput = highpassOutput;
        } else {
            const highpassSum = highpassOutput + this.hp1;
            if (!Number.isFinite(highpassSum)) {
                throw new Error('SuperSmoother input sum must be finite');
            }
            lowpassOutput =
                (this.lpCoeff1 * highpassSum) / 2.0 +
                this.lpCoeff2 * this.lp1 +
                this.lpCoeff3 * this.lp2;
            if (!Number.isFinite(lowpassOutput)) {
                throw new Error('SuperSmoother output must be finite');
            }
        }

        const square = lowpassOutput * lowpassOutput;
        if (!Number.isFinite(square)) {
            throw new Error('squared SuperSmoother output must be finite');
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
                nextOutputState = lowpassOutput / nextRmsState;
                if (!Number.isFinite(nextOutputState)) {
                    throw new Error('normalized Cybernetic Oscillator output must be finite');
                }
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
        this.hp2 = this.hp1;
        this.hp1 = highpassOutput;
        this.lp2 = this.lp1;
        this.lp1 = lowpassOutput;
        this.count += 1;
        this.highpassValue = highpassOutput;
        this.smoothedValue = lowpassOutput;
        this.rmsValue = rmsOutput;
        this.primed = this.count > WARMUP_BARS;
        this.currentValue = published;
        return published;
    }
}
