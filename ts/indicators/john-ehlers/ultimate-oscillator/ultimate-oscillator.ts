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
import { UltimateOscillatorOutput } from './output';
import {
    UltimateOscillatorParams,
    defaultParams,
    formatNumber,
    ultimateOscillatorMnemonic,
} from './params';

export {
    UltimateOscillatorOutput,
    UltimateOscillatorParams,
    defaultParams,
    formatNumber,
    ultimateOscillatorMnemonic,
};

const SQRT_TWO = Math.sqrt(2.0);
const MIN_BAND_EDGE = 1.0;
const MIN_BANDWIDTH = 1.4;
const STARTUP_ZERO_COUNT = 3;
const RMS_LENGTH = 100;
const WARMUP_BARS = RMS_LENGTH - 1;

const ALLOWED_KEYS = new Set<string>([
    'bandEdge',
    'bandwidth',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

export interface UltimateOscillatorState {
    readonly samplesSeen: number;
    readonly price1: number;
    readonly price2: number;
    readonly longOutput1: number;
    readonly longOutput2: number;
    readonly shortOutput1: number;
    readonly shortOutput2: number;
    readonly rmsCount: number;
    readonly rmsNext: number;
    readonly lastRms: number;
    readonly lastOutput: number;
}

export interface ResolvedUltimateOscillatorParams {
    readonly bandEdge: number;
    readonly bandwidth: number;
    readonly longPeriod: number;
}

interface HighPassCoefficients {
    readonly c1: number;
    readonly c2: number;
    readonly c3: number;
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

function computeHighPassCoefficients(period: number): HighPassCoefficients {
    const angle = (SQRT_TWO * Math.PI) / period;
    const a1 = Math.exp(-angle);
    const c2 = 2.0 * a1 * Math.cos(angle);
    const c3 = -a1 * a1;
    const c1 = (1.0 + c2 - c3) / 4.0;
    if (!Number.isFinite(c1) || !Number.isFinite(c2) || !Number.isFinite(c3)) {
        throw new Error('high-pass coefficients must be finite');
    }
    return { c1, c2, c3 };
}

/** Ehlers' April 2025 Ultimate Oscillator (ULOSC). */
export class UltimateOscillator extends LineIndicator {
    public readonly parameters: ResolvedUltimateOscillatorParams;
    private readonly longC1: number;
    private readonly longC2: number;
    private readonly longC3: number;
    private readonly shortC1: number;
    private readonly shortC2: number;
    private readonly shortC3: number;

    private readonly rmsSquares = new Float64Array(RMS_LENGTH);
    private count = 0;
    private price1 = 0.0;
    private price2 = 0.0;
    private longOutput1 = 0.0;
    private longOutput2 = 0.0;
    private shortOutput1 = 0.0;
    private shortOutput2 = 0.0;
    private rmsNext = 0;
    private rmsCount = 0;
    private lastRms = 0.0;
    private lastOutput = 0.0;
    private currentValue = Number.NaN;

    public static default(): UltimateOscillator {
        return new UltimateOscillator(defaultParams());
    }

    public static fromParams(params?: UltimateOscillatorParams): UltimateOscillator {
        return new UltimateOscillator(params);
    }

    public constructor(params?: UltimateOscillatorParams) {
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
        const bandwidth = validateReal(params?.bandwidth ?? 2.0, 'bandwidth', MIN_BANDWIDTH);
        const longPeriod = bandwidth * bandEdge;
        if (!Number.isFinite(longPeriod)) {
            throw new Error('bandwidth * bandEdge must be finite');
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

        const longCoeffs = computeHighPassCoefficients(longPeriod);
        const shortCoeffs = computeHighPassCoefficients(bandEdge);

        this.parameters = { bandEdge, bandwidth, longPeriod };
        this.longC1 = longCoeffs.c1;
        this.longC2 = longCoeffs.c2;
        this.longC3 = longCoeffs.c3;
        this.shortC1 = shortCoeffs.c1;
        this.shortC2 = shortCoeffs.c2;
        this.shortC3 = shortCoeffs.c3;

        this.mnemonic = ultimateOscillatorMnemonic({
            bandEdge,
            bandwidth,
            barComponent: params?.barComponent,
            quoteComponent: params?.quoteComponent,
            tradeComponent: params?.tradeComponent,
        });
        this.description = `Ultimate Oscillator ${this.mnemonic}`;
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
        this.longOutput1 = 0.0;
        this.longOutput2 = 0.0;
        this.shortOutput1 = 0.0;
        this.shortOutput2 = 0.0;
        this.rmsSquares.fill(0.0);
        this.rmsNext = 0;
        this.rmsCount = 0;
        this.lastRms = 0.0;
        this.lastOutput = 0.0;
        this.currentValue = Number.NaN;
        this.primed = false;
    }

    public get bandEdge(): number {
        return this.parameters.bandEdge;
    }

    public get bandwidth(): number {
        return this.parameters.bandwidth;
    }

    public get longPeriod(): number {
        return this.parameters.longPeriod;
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

    public get state(): UltimateOscillatorState {
        return {
            samplesSeen: this.count,
            price1: this.price1,
            price2: this.price2,
            longOutput1: this.longOutput1,
            longOutput2: this.longOutput2,
            shortOutput1: this.shortOutput1,
            shortOutput2: this.shortOutput2,
            rmsCount: this.rmsCount,
            rmsNext: this.rmsNext,
            lastRms: this.lastRms,
            lastOutput: this.lastOutput,
        };
    }

    /** Describes the output data of the indicator. */
    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.UltimateOscillatorEhlers,
            this.mnemonic,
            this.description,
            [{ mnemonic: this.mnemonic, description: this.description }],
        );
    }

    /** Updates Ehlers' Ultimate Oscillator with one scalar observation. */
    public update(sample: number): number {
        const price = validateSample(sample);
        if (Number.isNaN(price)) {
            return Number.NaN;
        }

        let hp1 = 0.0;
        let hp2 = 0.0;
        if (this.count >= STARTUP_ZERO_COUNT) {
            const secondDifference = price - 2.0 * this.price1 + this.price2;
            hp1 =
                this.longC1 * secondDifference +
                this.longC2 * this.longOutput1 +
                this.longC3 * this.longOutput2;
            hp2 =
                this.shortC1 * secondDifference +
                this.shortC2 * this.shortOutput1 +
                this.shortC3 * this.shortOutput2;
        }

        if (!Number.isFinite(hp1) || !Number.isFinite(hp2)) {
            throw new Error('indicator high-pass arithmetic overflowed');
        }

        const signal = hp1 - hp2;
        if (!Number.isFinite(signal)) {
            throw new Error('indicator signal arithmetic overflowed');
        }

        const square = signal * signal;
        if (!Number.isFinite(square)) {
            throw new Error('indicator RMS square overflowed');
        }

        const writeIndex = this.rmsNext;
        const nextRmsNext = (writeIndex + 1) % RMS_LENGTH;
        const nextRmsCount = this.rmsCount < RMS_LENGTH ? this.rmsCount + 1 : RMS_LENGTH;

        let nextRms = this.lastRms;
        let nextOutput = this.lastOutput;
        let published = Number.NaN;

        if (nextRmsCount === RMS_LENGTH) {
            let total = 0.0 + square;
            for (let lag = 1; lag < RMS_LENGTH; lag++) {
                const ringIndex = (writeIndex + RMS_LENGTH - lag) % RMS_LENGTH;
                total = total + this.rmsSquares[ringIndex];
            }
            if (!Number.isFinite(total)) {
                throw new Error('indicator RMS window sum overflowed');
            }
            if (total !== 0.0) {
                nextRms = Math.sqrt(total / RMS_LENGTH);
            }
            if (nextRms !== 0.0) {
                nextOutput = signal / nextRms;
            }
            if (!Number.isFinite(nextOutput)) {
                throw new Error('indicator normalized output overflowed');
            }
            published = nextOutput;
        }

        this.rmsSquares[writeIndex] = square;
        this.rmsNext = nextRmsNext;
        this.rmsCount = nextRmsCount;
        this.lastRms = nextRms;
        this.lastOutput = nextOutput;
        this.price2 = this.price1;
        this.price1 = price;
        this.longOutput2 = this.longOutput1;
        this.longOutput1 = hp1;
        this.shortOutput2 = this.shortOutput1;
        this.shortOutput1 = hp2;
        this.count += 1;
        this.primed = nextRmsCount === RMS_LENGTH;
        this.currentValue = published;
        return published;
    }
}
