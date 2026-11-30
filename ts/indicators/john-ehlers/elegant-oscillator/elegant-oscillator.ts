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
import { ElegantOscillatorOutput } from './output';
import {
    ElegantOscillatorParams,
    defaultParams,
    elegantOscillatorMnemonic,
    formatNumber,
} from './params';

export {
    ElegantOscillatorOutput,
    ElegantOscillatorParams,
    defaultParams,
    elegantOscillatorMnemonic,
    formatNumber,
};

const SQRT_TWO = Math.sqrt(2.0);
const MIN_BAND_EDGE = 1.0;
const DERIVATIVE_LAG = 2;
const RMS_LENGTH = 50;
const WARMUP_BARS = 51;

const ALLOWED_KEYS = new Set<string>([
    'bandEdge',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

/** Immutable diagnostic snapshot of committed internal ELOSC state. */
export interface ElegantOscillatorState {
    readonly acceptedSamples: number;
    readonly price1: number;
    readonly price2: number;
    readonly rmsCount: number;
    readonly rmsNext: number;
    readonly squares: readonly number[];
    readonly ifish1: number;
    readonly ss1: number;
    readonly ss2: number;
    readonly derivative: number;
    readonly rms: number;
    readonly normalizedDerivative: number;
    readonly inverseFisher: number;
    readonly superSmoother: number;
}

/** Resolved numeric parameters for ElegantOscillator. */
export interface ResolvedElegantOscillatorParams {
    readonly bandEdge: number;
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

/** Ehlers' Elegant Oscillator (ELOSC). */
export class ElegantOscillator extends LineIndicator {
    public readonly parameters: ResolvedElegantOscillatorParams;
    private readonly c1: number;
    private readonly c2: number;
    private readonly c3: number;

    private count = 0;
    private price1 = 0.0;
    private price2 = 0.0;
    private squares: number[] = new Array<number>(RMS_LENGTH).fill(0.0);
    private rmsCount = 0;
    private rmsNext = 0;
    private ifish1 = 0.0;
    private ss1 = 0.0;
    private ss2 = 0.0;
    private derivative = Number.NaN;
    private rms = Number.NaN;
    private normalizedDerivative = 0.0;
    private inverseFisher = 0.0;
    private superSmoother = 0.0;
    private currentValue = Number.NaN;

    public static default(): ElegantOscillator {
        return new ElegantOscillator(defaultParams());
    }

    public static fromParams(params?: ElegantOscillatorParams): ElegantOscillator {
        return new ElegantOscillator(params);
    }

    public constructor(params?: ElegantOscillatorParams) {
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

        const bandEdge = validateReal(params?.bandEdge ?? 20.0, 'bandEdge', MIN_BAND_EDGE);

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

        const angle = (SQRT_TWO * Math.PI) / bandEdge;
        const a1 = Math.exp(-angle);
        const c2 = 2.0 * a1 * Math.cos(angle);
        const c3 = -a1 * a1;
        const c1 = 1.0 - c2 - c3;
        if (!Number.isFinite(c1) || !Number.isFinite(c2) || !Number.isFinite(c3)) {
            throw new Error('bandEdge must yield finite smoother coefficients');
        }

        this.parameters = { bandEdge };
        this.c1 = c1;
        this.c2 = c2;
        this.c3 = c3;

        this.mnemonic = elegantOscillatorMnemonic({
            bandEdge,
            barComponent: params?.barComponent,
            quoteComponent: params?.quoteComponent,
            tradeComponent: params?.tradeComponent,
        });
        this.description = `Elegant Oscillator ${this.mnemonic}`;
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
        this.squares = new Array<number>(RMS_LENGTH).fill(0.0);
        this.rmsCount = 0;
        this.rmsNext = 0;
        this.ifish1 = 0.0;
        this.ss1 = 0.0;
        this.ss2 = 0.0;
        this.derivative = Number.NaN;
        this.rms = Number.NaN;
        this.normalizedDerivative = 0.0;
        this.inverseFisher = 0.0;
        this.superSmoother = 0.0;
        this.currentValue = Number.NaN;
        this.primed = false;
    }

    public get bandEdge(): number {
        return this.parameters.bandEdge;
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

    public get state(): ElegantOscillatorState {
        return {
            acceptedSamples: this.count,
            price1: this.price1,
            price2: this.price2,
            rmsCount: this.rmsCount,
            rmsNext: this.rmsNext,
            squares: this.squares.slice(),
            ifish1: this.ifish1,
            ss1: this.ss1,
            ss2: this.ss2,
            derivative: this.derivative,
            rms: this.rms,
            normalizedDerivative: this.normalizedDerivative,
            inverseFisher: this.inverseFisher,
            superSmoother: this.superSmoother,
        };
    }

    /** Describes the output data of the indicator. */
    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.ElegantOscillator,
            this.mnemonic,
            this.description,
            [{ mnemonic: this.mnemonic, description: this.description }],
        );
    }

    /** Updates the Elegant Oscillator with one scalar observation. */
    public update(sample: number): number {
        const price = validateSample(sample);
        if (Number.isNaN(price)) {
            return Number.NaN;
        }

        let derivative = Number.NaN;
        let rms = Number.NaN;
        let normalizedDerivative = 0.0;
        let inverseFisher = 0.0;
        const hasDerivative = this.count >= DERIVATIVE_LAG;
        let square = 0.0;
        const writeIndex = this.rmsNext;
        let updatedRmsCount = this.rmsCount;
        let updatedRmsNext = this.rmsNext;

        if (hasDerivative) {
            derivative = price - this.price2;
            if (!Number.isFinite(derivative)) {
                throw new Error('two-bar price difference must be finite');
            }
            square = derivative * derivative;
            if (!Number.isFinite(square)) {
                throw new Error('squared price difference must be finite');
            }

            updatedRmsCount = this.rmsCount >= RMS_LENGTH ? RMS_LENGTH : this.rmsCount + 1;
            updatedRmsNext = (writeIndex + 1) % RMS_LENGTH;

            if (updatedRmsCount === RMS_LENGTH) {
                let sumSquares = 0.0 + square;
                for (let lag = 1; lag < RMS_LENGTH; lag++) {
                    const ringIndex = (writeIndex + RMS_LENGTH - lag) % RMS_LENGTH;
                    sumSquares = sumSquares + this.squares[ringIndex];
                }
                if (!Number.isFinite(sumSquares)) {
                    throw new Error('RMS squared sum must be finite');
                }

                rms = sumSquares !== 0.0 ? Math.sqrt(sumSquares / RMS_LENGTH) : 0.0;
                if (rms !== 0.0) {
                    normalizedDerivative = derivative / rms;
                    if (!Number.isFinite(normalizedDerivative)) {
                        throw new Error('normalized derivative must be finite');
                    }
                }

                const exponential = Math.exp(2.0 * normalizedDerivative);
                if (!Number.isFinite(exponential)) {
                    throw new Error('inverse Fisher exponential must be finite');
                }
                inverseFisher = (exponential - 1.0) / (exponential + 1.0);
                if (!Number.isFinite(inverseFisher)) {
                    throw new Error('inverse Fisher value must be finite');
                }
            }
        }

        let superSmoother = 0.0;
        if (this.count >= DERIVATIVE_LAG) {
            const ifishSum = inverseFisher + this.ifish1;
            if (!Number.isFinite(ifishSum)) {
                throw new Error('inverse Fisher sum must be finite');
            }
            superSmoother =
                (this.c1 * ifishSum) / 2.0 + this.c2 * this.ss1 + this.c3 * this.ss2;
            if (!Number.isFinite(superSmoother)) {
                throw new Error('SuperSmoother output must be finite');
            }
        }

        if (hasDerivative) {
            this.squares[writeIndex] = square;
            this.rmsCount = updatedRmsCount;
            this.rmsNext = updatedRmsNext;
        }
        this.price2 = this.price1;
        this.price1 = price;
        this.ifish1 = inverseFisher;
        this.ss2 = this.ss1;
        this.ss1 = superSmoother;
        this.count += 1;
        this.derivative = derivative;
        this.rms = rms;
        this.normalizedDerivative = normalizedDerivative;
        this.inverseFisher = inverseFisher;
        this.superSmoother = superSmoother;

        const isPrimedNow = this.count > WARMUP_BARS;
        this.primed = isPrimedNow;
        const published = isPrimedNow ? superSmoother : Number.NaN;
        this.currentValue = published;
        return published;
    }
}
