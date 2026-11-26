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
import { GriffithsDominantCycleOutput } from './output';
import {
    GriffithsDominantCycleParams,
    defaultParams,
    griffithsDominantCycleMnemonic,
} from './params';

export {
    GriffithsDominantCycleOutput,
    GriffithsDominantCycleParams,
    defaultParams,
    griffithsDominantCycleMnemonic,
};

const SQRT_TWO = Math.sqrt(2.0);
const TWO_PI = 2.0 * Math.PI;
const AGC_DECAY = 0.991;
const INITIAL_PEAK = 0.1;
const POWER_SCALE = 0.1;
const MAX_CYCLE_CHANGE = 2.0;
const ARRAY_LIMIT = 200;

const ALLOWED_KEYS = new Set<string>([
    'lowerBound',
    'upperBound',
    'length',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

export interface DominantCycleState {
    readonly acceptedSamples: number;
    readonly highPass: number;
    readonly filtered: number;
    readonly peak: number;
    readonly signal: number;
    readonly fittedValue: number;
    readonly coefficients: readonly number[];
    readonly power: readonly number[];
    readonly cycle: number;
}

export interface ResolvedGriffithsDominantCycleParams {
    readonly lowerBound: number;
    readonly upperBound: number;
    readonly length: number;
}

function validateIntegerInRange(
    candidate: unknown,
    name: string,
    minimum: number,
    maximum: number,
): number {
    if (
        typeof candidate !== 'number' ||
        !Number.isInteger(candidate) ||
        candidate < minimum ||
        candidate > maximum
    ) {
        throw new Error(`${name} must be an integer in [${minimum}, ${maximum}]`);
    }
    return candidate;
}

function validateSample(candidate: unknown): number {
    if (typeof candidate !== 'number') {
        throw new Error('input must be a real number; NaN may mark missing data');
    }
    if (!Number.isFinite(candidate) && !Number.isNaN(candidate)) {
        throw new Error('input must not be infinite');
    }
    return candidate;
}

/** Ehlers' Griffiths Dominant Cycle indicator (January 2025 article). */
export class GriffithsDominantCycle extends LineIndicator {
    public readonly parameters: ResolvedGriffithsDominantCycleParams;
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
    private historyValues: number[] = [];
    private coefficients: number[] = [];
    private power: number[] = [];
    private cycle = 0.0;
    private currentValue = Number.NaN;

    public static default(): GriffithsDominantCycle {
        return new GriffithsDominantCycle(defaultParams());
    }

    public static fromParams(params?: GriffithsDominantCycleParams): GriffithsDominantCycle {
        return new GriffithsDominantCycle(params);
    }

    public constructor(params?: GriffithsDominantCycleParams) {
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

        this.mnemonic = griffithsDominantCycleMnemonic(params);
        this.description = `Griffiths dominant cycle ${this.mnemonic}`;
        this.barComponent = params?.barComponent;
        this.quoteComponent = params?.quoteComponent;
        this.tradeComponent = params?.tradeComponent;
        this.reset();
    }

    /** Clears streaming state while preserving configuration. */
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
        this.historyValues = new Array<number>(this.parameters.length).fill(0.0);
        this.coefficients = new Array<number>(this.parameters.length + 1).fill(0.0);
        this.power = new Array<number>(this.binsCount).fill(0.0);
        this.cycle = 0.0;
        this.currentValue = Number.NaN;
        this.primed = false;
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

    public get value(): number {
        return this.currentValue;
    }

    public get state(): DominantCycleState {
        return {
            acceptedSamples: this.count,
            highPass: this.hpPrevious,
            filtered: this.lpPrevious,
            peak: this.peak,
            signal: this.signal,
            fittedValue: this.fittedValue,
            coefficients: this.coefficients.slice(),
            power: this.power.slice(),
            cycle: this.cycle,
        };
    }

    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.GriffithsDominantCycle,
            this.mnemonic,
            this.description,
            [{ mnemonic: this.mnemonic, description: this.description }],
        );
    }

    public update(sample: number): number {
        const price = validateSample(sample);
        if (Number.isNaN(price)) {
            return Number.NaN;
        }

        const nextCount = this.count + 1;
        let highPass = 0.0;
        let filtered = 0.0;
        if (nextCount >= 4) {
            highPass =
                this.hp1 * (price - 2.0 * this.pricePrevious + this.priceOlder) +
                this.hp2 * this.hpPrevious +
                this.hp3 * this.hpOlder;
            filtered =
                (this.ss1 * (highPass + this.hpPrevious)) / 2.0 +
                this.ss2 * this.lpPrevious +
                this.ss3 * this.lpOlder;
            if (!Number.isFinite(highPass) || !Number.isFinite(filtered)) {
                throw new Error('filter calculation overflowed; input magnitude is too large');
            }
        }

        let nextPeak = AGC_DECAY * this.peak;
        if (Math.abs(filtered) > nextPeak) {
            nextPeak = Math.abs(filtered);
        }
        const nextSignal = nextPeak !== 0.0 ? filtered / nextPeak : this.signal;
        if (!Number.isFinite(nextPeak) || !Number.isFinite(nextSignal)) {
            throw new Error('AGC calculation overflowed');
        }

        const length = this.parameters.length;
        const nextHistory = new Array<number>(length);
        nextHistory[0] = nextSignal;
        for (let offset = 1; offset < length; offset++) {
            nextHistory[offset] = this.historyValues[offset - 1];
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
            const denominator =
                (1.0 - realPart) * (1.0 - realPart) + imaginaryPart * imaginaryPart;
            if (denominator <= 0.0 || !Number.isFinite(denominator)) {
                throw new Error('all-pole spectrum denominator is not finite and positive');
            }
            const powerBin = POWER_SCALE / denominator;
            if (!Number.isFinite(powerBin)) {
                throw new Error('all-pole spectrum power overflowed');
            }
            rawPower[binIndex] = powerBin;
        }

        let peakMaximum = 0.0;
        let peakPeriod = this.parameters.lowerBound;
        for (let binIndex = 0; binIndex < this.binsCount; binIndex++) {
            const powerBin = rawPower[binIndex];
            if (powerBin > peakMaximum) {
                peakMaximum = powerBin;
                peakPeriod = this.parameters.lowerBound + binIndex;
            }
        }

        let nextCycle = peakPeriod;
        if (nextCycle > this.cycle + MAX_CYCLE_CHANGE) {
            nextCycle = this.cycle + MAX_CYCLE_CHANGE;
        }
        if (nextCycle < this.cycle - MAX_CYCLE_CHANGE) {
            nextCycle = this.cycle - MAX_CYCLE_CHANGE;
        }

        this.count = nextCount;
        this.priceOlder = this.pricePrevious;
        this.pricePrevious = price;
        this.hpOlder = this.hpPrevious;
        this.hpPrevious = highPass;
        this.lpOlder = this.lpPrevious;
        this.lpPrevious = filtered;
        this.peak = nextPeak;
        this.signal = nextSignal;
        this.fittedValue = fitted;
        this.historyValues = nextHistory;
        this.coefficients = nextCoefficients;
        this.power = rawPower;
        this.cycle = nextCycle;
        this.primed = this.count >= this.primeCount;

        if (this.primed) {
            this.currentValue = nextCycle;
            return nextCycle;
        }

        this.currentValue = Number.NaN;
        return Number.NaN;
    }
}
