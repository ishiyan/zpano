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
import { SyntheticOscillatorOutput } from './output';
import {
    SyntheticOscillatorParams,
    defaultParams,
    formatNumber,
    syntheticOscillatorMnemonic,
} from './params';

export {
    SyntheticOscillatorOutput,
    SyntheticOscillatorParams,
    defaultParams,
    formatNumber,
    syntheticOscillatorMnemonic,
};

const PI = Math.PI;
const SQRT_TWO = Math.sqrt(2.0);
const TWO_PI = 2.0 * PI;
const DEGREES_TO_RADIANS = PI / 180.0;
const MIN_PERIOD = 1.0;
const HANN_LENGTH = 12;
const RMS_LENGTH = 100;
const WARMUP_BARS = (HANN_LENGTH - 1) + (RMS_LENGTH - 1);

const ALLOWED_KEYS = new Set<string>([
    'lowerBound',
    'upperBound',
    'length',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

type BiquadKind = 'highpass' | 'supersmoother' | 'ultimatesmoother';

interface BiquadCoefficients {
    readonly b: number;
    readonly square: number;
    readonly gain: number;
    readonly kind: BiquadKind;
}

interface BiquadState {
    readonly count: number;
    readonly price1: number;
    readonly price2: number;
    readonly output1: number;
    readonly output2: number;
}

interface RmsPreview {
    readonly rmsValue: number;
    readonly primed: boolean;
    readonly writeSquare: number;
    readonly nextCount: number;
    readonly nextIndex: number;
    readonly nextLastRms: number;
}

/** Immutable diagnostic snapshot of committed internal SYOSC state. */
export interface SyntheticOscillatorState {
    readonly hann: number;
    readonly highpass: number;
    readonly lowpass: number;
    readonly real: number;
    readonly roc: number;
    readonly imag: number;
    readonly denominator: number;
    readonly dominantCycle: number;
    readonly bandpass: number;
    readonly phaseDegrees: number;
    readonly synth: number;
}

/** Resolved numeric parameters for SyntheticOscillator. */
export interface ResolvedSyntheticOscillatorParams {
    readonly lowerBound: number;
    readonly upperBound: number;
    readonly length: number;
}

function toRadians(degrees: number): number {
    return degrees * DEGREES_TO_RADIANS;
}

function validateReal(candidate: unknown, name: string, minimum: number): number {
    if (typeof candidate !== 'number' || !Number.isFinite(candidate) || candidate < minimum) {
        throw new Error(`${name} must be a finite real >= ${minimum}`);
    }
    return candidate;
}

function validateLength(candidate: unknown): number {
    if (typeof candidate !== 'number' || !Number.isInteger(candidate) || candidate < 1) {
        throw new Error('length must be a positive integer >= 1');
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

function makeBiquadCoefficients(period: number, kind: BiquadKind): BiquadCoefficients {
    const theta = (SQRT_TWO * PI) / period;
    const radius = Math.exp(-theta);
    const b = 2.0 * radius * Math.cos(theta);
    const square = radius * radius;
    const gain = kind === 'supersmoother'
        ? (1.0 - b + square) / 2.0
        : (1.0 + b + square) / 4.0;
    if (!Number.isFinite(b) || !Number.isFinite(square) || !Number.isFinite(gain)) {
        throw new Error('period must yield finite second-order filter coefficients');
    }
    return { b, square, gain, kind };
}

function stepBiquad(
    coefficients: BiquadCoefficients,
    state: BiquadState,
    price: number,
): [number, BiquadState] {
    if (!Number.isFinite(price)) {
        throw new Error('biquad input must be finite');
    }

    let output: number;
    if (state.count < 3) {
        output = coefficients.kind === 'highpass' ? 0.0 : price;
    } else if (coefficients.kind === 'highpass') {
        output = coefficients.gain * (price - 2.0 * state.price1 + state.price2)
            + coefficients.b * state.output1
            - coefficients.square * state.output2;
    } else if (coefficients.kind === 'supersmoother') {
        output = coefficients.gain * (price + state.price1)
            + coefficients.b * state.output1
            - coefficients.square * state.output2;
    } else {
        output = (1.0 - coefficients.gain) * price
            + (2.0 * coefficients.gain - coefficients.b) * state.price1
            - (coefficients.gain - coefficients.square) * state.price2
            + coefficients.b * state.output1
            - coefficients.square * state.output2;
    }

    if (!Number.isFinite(output)) {
        throw new Error('biquad output must be finite');
    }

    return [
        output,
        {
            count: state.count + 1,
            price1: price,
            price2: state.price1,
            output1: output,
            output2: state.output1,
        },
    ];
}

function previewRms(
    squares: Float64Array,
    count: number,
    nextIndex: number,
    lastRms: number,
    sample: number,
): RmsPreview {
    if (!Number.isFinite(sample)) {
        throw new Error('RMS input must be finite');
    }
    const square = sample * sample;
    if (!Number.isFinite(square)) {
        throw new Error('squared RMS input must be finite');
    }

    const updatedCount = count < RMS_LENGTH ? count + 1 : RMS_LENGTH;
    const updatedNext = (nextIndex + 1) % RMS_LENGTH;
    if (updatedCount < RMS_LENGTH) {
        return {
            rmsValue: Number.NaN,
            primed: false,
            writeSquare: square,
            nextCount: updatedCount,
            nextIndex: updatedNext,
            nextLastRms: lastRms,
        };
    }

    let total = 0.0;
    for (let lag = 0; lag < RMS_LENGTH; lag++) {
        const term = lag === 0
            ? square
            : squares[(updatedNext + RMS_LENGTH - 1 - lag) % RMS_LENGTH];
        total += term;
    }
    if (!Number.isFinite(total)) {
        throw new Error('RMS sum must be finite');
    }

    const updatedLastRms = total !== 0.0 ? Math.sqrt(total / RMS_LENGTH) : lastRms;
    return {
        rmsValue: updatedLastRms,
        primed: true,
        writeSquare: square,
        nextCount: updatedCount,
        nextIndex: updatedNext,
        nextLastRms: updatedLastRms,
    };
}

const EMPTY_BIQUAD: BiquadState = {
    count: 0,
    price1: 0.0,
    price2: 0.0,
    output1: 0.0,
    output2: 0.0,
};

/** Ehlers' Synthetic Oscillator bounded oscillator (SYOSC). */
export class SyntheticOscillator extends LineIndicator {
    public readonly parameters: ResolvedSyntheticOscillatorParams;
    private readonly midpointValue: number;
    private readonly hannWeights: Float64Array;
    private readonly hannCoefficient: number;
    private readonly measurementHpCoeffs: BiquadCoefficients;
    private readonly measurementLpCoeffs: BiquadCoefficients;
    private readonly timingHpCoeffs: BiquadCoefficients;
    private readonly timingLpCoeffs: BiquadCoefficients;

    private hannPrices = new Float64Array(HANN_LENGTH);
    private hannCount = 0;
    private hannNext = 0;

    private measurementHpState: BiquadState = EMPTY_BIQUAD;
    private measurementLpState: BiquadState = EMPTY_BIQUAD;
    private timingHpState: BiquadState = EMPTY_BIQUAD;
    private timingLpState: BiquadState = EMPTY_BIQUAD;

    private rmsRealSquares = new Float64Array(RMS_LENGTH);
    private rmsRealCount = 0;
    private rmsRealNext = 0;
    private rmsRealLast = 0.0;

    private rmsImagSquares = new Float64Array(RMS_LENGTH);
    private rmsImagCount = 0;
    private rmsImagNext = 0;
    private rmsImagLast = 0.0;

    private count = 0;
    private realValue = 0.0;
    private imagValue = 0.0;
    private dominantCycleValue = 0.0;
    private bandpassValue = 0.0;
    private phaseValue = 0.0;
    private synthValue = 0.0;
    private currentValue = Number.NaN;
    private snapshotState: SyntheticOscillatorState = {
        hann: Number.NaN,
        highpass: Number.NaN,
        lowpass: Number.NaN,
        real: 0.0,
        roc: 0.0,
        imag: 0.0,
        denominator: 0.0,
        dominantCycle: 0.0,
        bandpass: 0.0,
        phaseDegrees: 0.0,
        synth: 0.0,
    };

    public static default(): SyntheticOscillator {
        return new SyntheticOscillator(defaultParams());
    }

    public static fromParams(params?: SyntheticOscillatorParams): SyntheticOscillator {
        return new SyntheticOscillator(params);
    }

    public constructor(params?: SyntheticOscillatorParams) {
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

        const lowerBound = validateReal(params?.lowerBound ?? 15.0, 'lowerBound', MIN_PERIOD);
        const upperBound = validateReal(params?.upperBound ?? 25.0, 'upperBound', MIN_PERIOD);
        if (lowerBound > upperBound) {
            throw new Error('lowerBound must not exceed upperBound');
        }
        const length = validateLength(params?.length ?? 4);

        const product = lowerBound * upperBound;
        if (!Number.isFinite(product)) {
            throw new Error('bound product must be finite');
        }
        const midpoint = Math.sqrt(product);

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

        const hannWeights = new Float64Array(HANN_LENGTH);
        let hannCoefficient = 0.0;
        for (let step = 1; step <= HANN_LENGTH; step++) {
            const weight = 1.0 - Math.cos(toRadians((360.0 * step) / (HANN_LENGTH + 1)));
            hannWeights[step - 1] = weight;
            hannCoefficient += weight;
        }

        this.parameters = { lowerBound, upperBound, length };
        this.midpointValue = midpoint;
        this.hannWeights = hannWeights;
        this.hannCoefficient = hannCoefficient;
        this.measurementHpCoeffs = makeBiquadCoefficients(upperBound, 'highpass');
        this.measurementLpCoeffs = makeBiquadCoefficients(lowerBound, 'supersmoother');
        this.timingHpCoeffs = makeBiquadCoefficients(midpoint, 'highpass');
        this.timingLpCoeffs = makeBiquadCoefficients(midpoint, 'ultimatesmoother');

        this.mnemonic = syntheticOscillatorMnemonic({
            lowerBound,
            upperBound,
            length,
            barComponent: params?.barComponent,
            quoteComponent: params?.quoteComponent,
            tradeComponent: params?.tradeComponent,
        });
        this.description = `Synthetic Oscillator ${this.mnemonic}`;
        this.barComponent = params?.barComponent;
        this.quoteComponent = params?.quoteComponent;
        this.tradeComponent = params?.tradeComponent;
        this.reset();
    }

    /** Clears streaming state while preserving configuration and filter coefficients. */
    public reset(): void {
        this.hannPrices.fill(0.0);
        this.hannCount = 0;
        this.hannNext = 0;

        this.measurementHpState = EMPTY_BIQUAD;
        this.measurementLpState = EMPTY_BIQUAD;
        this.timingHpState = EMPTY_BIQUAD;
        this.timingLpState = EMPTY_BIQUAD;

        this.rmsRealSquares.fill(0.0);
        this.rmsRealCount = 0;
        this.rmsRealNext = 0;
        this.rmsRealLast = 0.0;

        this.rmsImagSquares.fill(0.0);
        this.rmsImagCount = 0;
        this.rmsImagNext = 0;
        this.rmsImagLast = 0.0;

        this.count = 0;
        this.realValue = 0.0;
        this.imagValue = 0.0;
        this.dominantCycleValue = 0.0;
        this.bandpassValue = 0.0;
        this.phaseValue = 0.0;
        this.synthValue = 0.0;
        this.currentValue = Number.NaN;
        this.primed = false;
        this.snapshotState = {
            hann: Number.NaN,
            highpass: Number.NaN,
            lowpass: Number.NaN,
            real: 0.0,
            roc: 0.0,
            imag: 0.0,
            denominator: 0.0,
            dominantCycle: 0.0,
            bandpass: 0.0,
            phaseDegrees: 0.0,
            synth: 0.0,
        };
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

    public get midpoint(): number {
        return this.midpointValue;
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

    public get state(): SyntheticOscillatorState {
        return { ...this.snapshotState };
    }

    /** Describes the output data of the indicator. */
    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.SyntheticOscillator,
            this.mnemonic,
            this.description,
            [{ mnemonic: this.mnemonic, description: this.description }],
        );
    }

    /** Updates the Synthetic Oscillator with one scalar observation. */
    public update(sample: number): number {
        const price = validateSample(sample);
        if (Number.isNaN(price)) {
            return Number.NaN;
        }

        const oldReal = this.realValue;
        const oldImag = this.imagValue;
        const oldBandpass = this.bandpassValue;
        const oldSynth = this.synthValue;

        const hannWriteIndex = this.hannNext;
        const nextHannCount = this.hannCount < HANN_LENGTH ? this.hannCount + 1 : HANN_LENGTH;
        const nextHannNext = (hannWriteIndex + 1) % HANN_LENGTH;
        const hannPrimed = nextHannCount === HANN_LENGTH;

        let hannValue = Number.NaN;
        if (hannPrimed) {
            let hannSum = 0.0;
            for (let lag = 0; lag < HANN_LENGTH; lag++) {
                const term = lag === 0
                    ? price
                    : this.hannPrices[(nextHannNext + HANN_LENGTH - 1 - lag) % HANN_LENGTH];
                const product = this.hannWeights[lag] * term;
                if (!Number.isFinite(product)) {
                    throw new Error('Hann weighted term must be finite');
                }
                hannSum += product;
            }
            if (!Number.isFinite(hannSum)) {
                throw new Error('Hann sum must be finite');
            }
            hannValue = hannSum / this.hannCoefficient;
            if (!Number.isFinite(hannValue)) {
                throw new Error('Hann output must be finite');
            }
        }

        let highpassValue = Number.NaN;
        let lowpassValue = Number.NaN;
        let nextMeasurementHp = this.measurementHpState;
        let nextMeasurementLp = this.measurementLpState;
        let nextReal = oldReal;
        let rmsRealPreview: RmsPreview | undefined;

        if (hannPrimed) {
            [highpassValue, nextMeasurementHp] = stepBiquad(
                this.measurementHpCoeffs,
                this.measurementHpState,
                hannValue,
            );
            [lowpassValue, nextMeasurementLp] = stepBiquad(
                this.measurementLpCoeffs,
                this.measurementLpState,
                highpassValue,
            );
            rmsRealPreview = previewRms(
                this.rmsRealSquares,
                this.rmsRealCount,
                this.rmsRealNext,
                this.rmsRealLast,
                lowpassValue,
            );
            if (rmsRealPreview.primed && rmsRealPreview.rmsValue !== 0.0) {
                nextReal = lowpassValue / rmsRealPreview.rmsValue;
                if (!Number.isFinite(nextReal)) {
                    throw new Error('normalized real channel must be finite');
                }
            }
        }

        const roc = nextReal - oldReal;
        if (!Number.isFinite(roc)) {
            throw new Error('real rate of change must be finite');
        }

        const rmsImagPreview = previewRms(
            this.rmsImagSquares,
            this.rmsImagCount,
            this.rmsImagNext,
            this.rmsImagLast,
            roc,
        );
        let nextImag = oldImag;
        if (rmsImagPreview.primed && rmsImagPreview.rmsValue !== 0.0) {
            nextImag = roc / rmsImagPreview.rmsValue;
            if (!Number.isFinite(nextImag)) {
                throw new Error('normalized imaginary channel must be finite');
            }
        }

        const denominator = (nextReal - oldReal) * nextImag - (nextImag - oldImag) * nextReal;
        if (!Number.isFinite(denominator)) {
            throw new Error('cycle denominator must be finite');
        }

        let nextDominantCycle = this.dominantCycleValue;
        if (denominator !== 0.0) {
            const energy = nextReal * nextReal + nextImag * nextImag;
            if (!Number.isFinite(energy)) {
                throw new Error('phasor energy must be finite');
            }
            nextDominantCycle = (TWO_PI * energy) / denominator;
            if (Number.isNaN(nextDominantCycle)) {
                throw new Error('dominant cycle estimate must not be NaN');
            }
        }
        if (nextDominantCycle < this.parameters.lowerBound) {
            nextDominantCycle = this.parameters.lowerBound;
        }
        if (nextDominantCycle > this.parameters.upperBound) {
            nextDominantCycle = this.parameters.upperBound;
        }

        const [timingHighpass, nextTimingHp] = stepBiquad(
            this.timingHpCoeffs,
            this.timingHpState,
            price,
        );
        const [bandpassValue, nextTimingLp] = stepBiquad(
            this.timingLpCoeffs,
            this.timingLpState,
            timingHighpass,
        );

        let nextPhase = this.phaseValue + 360.0 / nextDominantCycle;
        if (!Number.isFinite(nextPhase)) {
            throw new Error('phase angle must be finite');
        }
        if (bandpassValue > 0.0 && oldBandpass <= 0.0) {
            nextPhase = 180.0 / nextDominantCycle;
        }
        if (bandpassValue < 0.0 && oldBandpass >= 0.0) {
            nextPhase = 180.0 + 180.0 / nextDominantCycle;
        }

        let synthValue = Math.sin(toRadians(nextPhase));
        if (nextPhase > 0.0 && nextPhase < 90.0 && synthValue < oldSynth) {
            synthValue = oldSynth;
        }
        if (nextPhase > 180.0 && nextPhase < 270.0 && synthValue > oldSynth) {
            synthValue = oldSynth;
        }

        // Commit all stages atomically after every arithmetic check succeeds.
        this.hannPrices[hannWriteIndex] = price;
        this.hannCount = nextHannCount;
        this.hannNext = nextHannNext;

        this.measurementHpState = nextMeasurementHp;
        this.measurementLpState = nextMeasurementLp;
        if (rmsRealPreview !== undefined) {
            this.rmsRealSquares[this.rmsRealNext] = rmsRealPreview.writeSquare;
            this.rmsRealCount = rmsRealPreview.nextCount;
            this.rmsRealNext = rmsRealPreview.nextIndex;
            this.rmsRealLast = rmsRealPreview.nextLastRms;
        }

        this.rmsImagSquares[this.rmsImagNext] = rmsImagPreview.writeSquare;
        this.rmsImagCount = rmsImagPreview.nextCount;
        this.rmsImagNext = rmsImagPreview.nextIndex;
        this.rmsImagLast = rmsImagPreview.nextLastRms;

        this.timingHpState = nextTimingHp;
        this.timingLpState = nextTimingLp;

        this.realValue = nextReal;
        this.imagValue = nextImag;
        this.dominantCycleValue = nextDominantCycle;
        this.bandpassValue = bandpassValue;
        this.phaseValue = nextPhase;
        this.synthValue = synthValue;
        this.count += 1;

        this.snapshotState = {
            hann: hannValue,
            highpass: highpassValue,
            lowpass: lowpassValue,
            real: nextReal,
            roc,
            imag: nextImag,
            denominator,
            dominantCycle: nextDominantCycle,
            bandpass: bandpassValue,
            phaseDegrees: nextPhase,
            synth: synthValue,
        };

        const isPrimedNow = this.rmsRealCount === RMS_LENGTH && this.rmsImagCount === RMS_LENGTH;
        this.primed = isPrimedNow;
        const published = isPrimedNow ? synthValue : Number.NaN;
        this.currentValue = published;
        return published;
    }
}
