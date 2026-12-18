import { Bar } from '../../../entities/bar.js';
import { barComponentMnemonic, barComponentValue, DefaultBarComponent } from '../../../entities/bar-component.js';
import { Quote } from '../../../entities/quote.js';
import { quoteComponentMnemonic, quoteComponentValue, DefaultQuoteComponent } from '../../../entities/quote-component.js';
import { Scalar } from '../../../entities/scalar.js';
import { Trade } from '../../../entities/trade.js';
import { tradeComponentMnemonic, tradeComponentValue, DefaultTradeComponent } from '../../../entities/trade-component.js';
import { buildMetadata } from '../../core/build-metadata.js';
import { Indicator } from '../../core/indicator.js';
import { IndicatorIdentifier } from '../../core/indicator-identifier.js';
import { IndicatorMetadata } from '../../core/indicator-metadata.js';
import { IndicatorOutput } from '../../core/indicator-output.js';
import { defaultParams, HilbertTransformerIndicatorParams, hilbertTransformerIndicatorMnemonic } from './params.js';

export { HilbertTransformerIndicatorOutput } from './output.js';
export { defaultParams, HilbertTransformerIndicatorParams, hilbertTransformerIndicatorMnemonic } from './params.js';

const PEAK_DECAY = 0.991;
const NAME = 'Hilbert Transformer Indicator (HTI)';
const COEFFICIENT_ERROR = 'periods must yield resolvable stable filter coefficients';
const OVERFLOW_ERROR = 'Hilbert Transformer Indicator arithmetic overflowed';
const ALLOWED_PARAMETERS = new Set([
    'highpassPeriod', 'smoothingPeriod', 'quadraturePeriod', 'smoothImaginary',
    'barComponent', 'quoteComponent', 'tradeComponent',
]);

/** Real and Imaginary outputs from one observation. */
export interface HilbertTransformerIndicatorResult {
    readonly real: number;
    readonly imaginary: number;
}

/** Snapshot of the committed filter and normalization state. */
export interface HilbertTransformerIndicatorState extends HilbertTransformerIndicatorResult {
    readonly highPass: number;
    readonly filtered: number;
    readonly inPhasePeak: number;
    readonly rawDifference: number;
    readonly quadraturePeak: number;
    readonly normalizedQuadrature: number;
}

type Coefficients = readonly [c1: number, c2: number, c3: number];

const ZERO_STATE: HilbertTransformerIndicatorState = {
    highPass: 0, filtered: 0, inPhasePeak: 0, real: 0, rawDifference: 0,
    quadraturePeak: 0, normalizedQuadrature: 0, imaginary: 0,
};

function unavailableOutput(): HilbertTransformerIndicatorResult {
    return { real: Number.NaN, imaginary: Number.NaN };
}

function smootherCoefficients(period: number): Coefficients {
    const angle = Math.SQRT2 * Math.PI / period;
    const damping = Math.exp(-angle);
    const c2 = 2.0 * damping * Math.cos(angle);
    const c3 = -damping * damping;
    const c1 = 1.0 - c2 - c3;
    if (!(0 < damping && damping < 1 && c1 > 0)) {
        throw new Error(COEFFICIENT_ERROR);
    }
    return [c1, c2, c3];
}

function applySmoother(
    [c1, c2, c3]: Coefficients, input: number, previousInput: number, previousOutput: number, olderOutput: number,
): number {
    return c1 * (input + previousInput) / 2.0 + c2 * previousOutput + c3 * olderOutput;
}

/** Streams Ehlers' in-phase and quadrature series (Cycle Analytics for Traders, Chapter 14). */
export class HilbertTransformerIndicator implements Indicator {
    private readonly resolved: Readonly<Required<HilbertTransformerIndicatorParams>>;
    private readonly mnemonic: string;
    private readonly barFunc: (sample: Bar) => number;
    private readonly quoteFunc: (sample: Quote) => number;
    private readonly tradeFunc: (sample: Trade) => number;
    private readonly highPass0: number;
    private readonly highPass1: number;
    private readonly highPass2: number;
    private readonly roofCoefficients: Coefficients;
    private readonly quadratureCoefficients: Coefficients;

    private acceptedSamples = 0;
    private previousSample = 0;
    private olderSample = 0;
    private olderHighPass = 0;
    private olderFiltered = 0;
    private olderImaginary = 0;
    private currentState = ZERO_STATE;

    public constructor(params: HilbertTransformerIndicatorParams = {}) {
        if (params === null || typeof params !== 'object' || Array.isArray(params)) {
            throw new Error('params must be an object');
        }
        for (const [key, value] of Object.entries(params)) {
            if (!ALLOWED_PARAMETERS.has(key) || value === null) {
                throw new Error(`invalid Hilbert Transformer Indicator parameter '${key}'`);
            }
        }

        const defaults = defaultParams();
        const {
            highpassPeriod = defaults.highpassPeriod, smoothingPeriod = defaults.smoothingPeriod,
            quadraturePeriod = defaults.quadraturePeriod, smoothImaginary = defaults.smoothImaginary,
            barComponent = DefaultBarComponent, quoteComponent = DefaultQuoteComponent, tradeComponent = DefaultTradeComponent,
        } = params;
        if (!Number.isFinite(highpassPeriod) || highpassPeriod < 5) {
            throw new Error('highpassPeriod must be finite and at least 5');
        }
        if (!Number.isFinite(smoothingPeriod) || smoothingPeriod < 2) {
            throw new Error('smoothingPeriod must be finite and at least 2');
        }
        if (!Number.isFinite(quadraturePeriod) || quadraturePeriod < 2) {
            throw new Error('quadraturePeriod must be finite and at least 2');
        }
        if (typeof smoothImaginary !== 'boolean') {
            throw new Error('smoothImaginary must be a boolean');
        }

        const angle = (2.0 * Math.PI) / (Math.SQRT2 * highpassPeriod);
        const cosine = Math.cos(angle);
        const alpha = (cosine + Math.sin(angle) - 1.0) / cosine;
        const pole = 1.0 - alpha;
        if (!(0 < pole && pole < 1)) {
            throw new Error(COEFFICIENT_ERROR);
        }
        const gain = 1.0 - alpha / 2.0;
        this.highPass0 = gain * gain;
        this.highPass1 = 2.0 * pole;
        this.highPass2 = pole * pole;
        this.roofCoefficients = smootherCoefficients(smoothingPeriod);
        this.quadratureCoefficients = smootherCoefficients(quadraturePeriod);

        if (barComponentMnemonic(barComponent) === '??') {
            throw new Error('invalid barComponent');
        }
        if (quoteComponentMnemonic(quoteComponent) === '??') {
            throw new Error('invalid quoteComponent');
        }
        if (tradeComponentMnemonic(tradeComponent) === '??') {
            throw new Error('invalid tradeComponent');
        }
        this.resolved = {
            highpassPeriod, smoothingPeriod, quadraturePeriod, smoothImaginary, barComponent, quoteComponent, tradeComponent,
        };
        this.barFunc = barComponentValue(barComponent);
        this.quoteFunc = quoteComponentValue(quoteComponent);
        this.tradeFunc = tradeComponentValue(tradeComponent);
        this.mnemonic = hilbertTransformerIndicatorMnemonic(this.resolved);
    }

    /** The resolved initialization parameters. */
    public get parameters(): Readonly<Required<HilbertTransformerIndicatorParams>> {
        return { ...this.resolved };
    }

    /** The number of accepted observations with unavailable public outputs. */
    public get warmupBars(): number {
        return this.resolved.smoothImaginary ? 4 : 3;
    }

    /** The number of accepted observations since initialization or reset. */
    public get samplesSeen(): number {
        return this.acceptedSamples;
    }

    public isPrimed(): boolean {
        return this.acceptedSamples > this.warmupBars;
    }

    /** The committed diagnostic snapshot, including during warm-up. */
    public get state(): HilbertTransformerIndicatorState {
        return { ...this.currentState };
    }

    /** The last accepted public output. */
    public get output(): HilbertTransformerIndicatorResult {
        if (!this.isPrimed()) {
            return unavailableOutput();
        }
        const { real, imaginary } = this.currentState;
        return { real, imaginary };
    }

    /** The last accepted public Real value. */
    public get real(): number {
        return this.output.real;
    }

    /** The last accepted public Imaginary value. */
    public get imaginary(): number {
        return this.output.imaginary;
    }

    /** Clears the histories and restarts the warm-up. */
    public reset(): void {
        this.acceptedSamples = 0;
        this.previousSample = 0;
        this.olderSample = 0;
        this.olderHighPass = 0;
        this.olderFiltered = 0;
        this.olderImaginary = 0;
        this.currentState = ZERO_STATE;
    }

    public metadata(): IndicatorMetadata {
        const argumentsText = this.mnemonic.slice('hti'.length);
        return buildMetadata(IndicatorIdentifier.HilbertTransformerIndicator, this.mnemonic, `${NAME} ${this.mnemonic}`, [
            { mnemonic: `hti-real${argumentsText}`, description: `${NAME} Real` },
            { mnemonic: `hti-imaginary${argumentsText}`, description: `${NAME} Imaginary` },
        ]);
    }

    /** Advances one observation, or returns two NaNs for a missing observation. */
    public update(sample: number): HilbertTransformerIndicatorResult {
        if (Number.isNaN(sample)) {
            return unavailableOutput();
        }
        if (!Number.isFinite(sample)) {
            throw new Error('sample must be finite or NaN');
        }

        const previous = this.currentState;
        const highPass = this.highPass0 * (sample - 2.0 * this.previousSample + this.olderSample)
            + this.highPass1 * previous.highPass - this.highPass2 * this.olderHighPass;
        const filtered = applySmoother(this.roofCoefficients, highPass, previous.highPass, previous.filtered, this.olderFiltered);
        if (!Number.isFinite(highPass) || !Number.isFinite(filtered)) {
            throw new Error(OVERFLOW_ERROR);
        }

        const inPhasePeak = Math.max(PEAK_DECAY * previous.inPhasePeak, Math.abs(filtered));
        const real = inPhasePeak !== 0 ? filtered / inPhasePeak : previous.real;
        const rawDifference = real - previous.real;
        const quadraturePeak = Math.max(PEAK_DECAY * previous.quadraturePeak, Math.abs(rawDifference));
        const normalizedQuadrature = quadraturePeak !== 0 ? rawDifference / quadraturePeak : previous.normalizedQuadrature;
        const imaginary = this.resolved.smoothImaginary
            ? applySmoother(this.quadratureCoefficients, normalizedQuadrature, previous.normalizedQuadrature,
                previous.imaginary, this.olderImaginary)
            : normalizedQuadrature;
        if (![inPhasePeak, real, rawDifference, quadraturePeak, normalizedQuadrature, imaginary].every(Number.isFinite)) {
            throw new Error(OVERFLOW_ERROR);
        }

        this.olderSample = this.previousSample;
        this.previousSample = sample;
        this.olderHighPass = previous.highPass;
        this.olderFiltered = previous.filtered;
        this.olderImaginary = previous.imaginary;
        this.currentState = { highPass, filtered, inPhasePeak, real, rawDifference, quadraturePeak, normalizedQuadrature, imaginary };
        this.acceptedSamples++;
        return this.output;
    }

    public updateScalar(sample: Scalar): IndicatorOutput {
        return this.updateEntity(sample.time, sample.value);
    }

    public updateBar(sample: Bar): IndicatorOutput {
        return this.updateEntity(sample.time, this.barFunc(sample));
    }

    public updateQuote(sample: Quote): IndicatorOutput {
        return this.updateEntity(sample.time, this.quoteFunc(sample));
    }

    public updateTrade(sample: Trade): IndicatorOutput {
        return this.updateEntity(sample.time, this.tradeFunc(sample));
    }

    private updateEntity(time: Date, sample: number): IndicatorOutput {
        const { real, imaginary } = this.update(sample);
        return [new Scalar({ time, value: real }), new Scalar({ time, value: imaginary })];
    }
}
