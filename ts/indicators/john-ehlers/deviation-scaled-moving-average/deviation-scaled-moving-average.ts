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
import { DeviationScaledMovingAverageOutput } from './output';
import {
    DeviationScaledMovingAverageParams,
    defaultParams,
    deviationScaledMovingAverageMnemonic,
} from './params';

export {
    DeviationScaledMovingAverageOutput,
    DeviationScaledMovingAverageParams,
    defaultParams,
    deviationScaledMovingAverageMnemonic,
};

const SQRT_TWO = Math.sqrt(2.0);
const PI = Math.PI;
const ALPHA_SCALE = 5.0;

const ALLOWED_KEYS = new Set<string>([
    'period',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

/** Immutable diagnostic snapshot of committed internal DSMA state. */
export interface DeviationScaledMovingAverageState {
    readonly zeros: number;
    readonly filtered: number;
    readonly rms: number;
    readonly scaledFiltered: number;
    readonly alpha: number;
    readonly recursiveDsma: number;
    readonly dsma: number;
}

/** Resolved numeric parameters for DeviationScaledMovingAverage. */
export interface ResolvedDeviationScaledMovingAverageParams {
    readonly period: number;
}

function emptyState(): DeviationScaledMovingAverageState {
    return {
        zeros: Number.NaN,
        filtered: Number.NaN,
        rms: Number.NaN,
        scaledFiltered: Number.NaN,
        alpha: Number.NaN,
        recursiveDsma: Number.NaN,
        dsma: Number.NaN,
    };
}

function validatePeriod(candidate: unknown): number {
    if (typeof candidate !== 'number' || !Number.isInteger(candidate) || candidate < 1) {
        throw new Error('period must be an integer >= 1');
    }
    return candidate;
}

function superSmootherCoefficients(period: number): readonly [number, number, number] {
    const angle = (SQRT_TWO * PI) / (0.5 * period);
    const a1 = Math.exp(-angle);
    const c2 = 2.0 * a1 * Math.cos(angle);
    const c3 = -a1 * a1;
    const c1 = 1.0 - c2 - c3;
    if (
        !(
            a1 > 0.0 &&
            a1 < 1.0 &&
            c1 > 0.0 &&
            Number.isFinite(c1) &&
            Number.isFinite(c2) &&
            Number.isFinite(c3)
        )
    ) {
        throw new Error('period must yield representable stable coefficients');
    }
    return [c1, c2, c3];
}

function validateSample(candidate: unknown): number {
    if (typeof candidate !== 'number') {
        throw new Error('sample must be a real number; NaN may mark missing data');
    }
    if (!Number.isFinite(candidate) && !Number.isNaN(candidate)) {
        throw new Error('sample must be finite or NaN');
    }
    return candidate;
}

/**
 * Ehlers' Deviation-Scaled Moving Average (`DSMA`) from TASC July 2018 / Mesa 2018.
 */
export class DeviationScaledMovingAverage extends LineIndicator {
    public readonly parameters: ResolvedDeviationScaledMovingAverageParams;

    private readonly c1: number;
    private readonly c2: number;
    private readonly c3: number;
    private readonly filterRing: Float64Array;

    private filterHead = 0;
    private filterCount = 0;
    private acceptedSamples = 0;
    private previousPrice = 0.0;
    private twoBarsAgoPrice = 0.0;
    private zeros1 = 0.0;
    private filt1 = 0.0;
    private filt2 = 0.0;
    private scaled = 0.0;
    private dsma = 0.0;
    private currentValue = Number.NaN;
    private stateSnapshot: DeviationScaledMovingAverageState = emptyState();

    public static default(): DeviationScaledMovingAverage {
        return new DeviationScaledMovingAverage(defaultParams());
    }

    public static fromParams(
        params?: DeviationScaledMovingAverageParams,
    ): DeviationScaledMovingAverage {
        return new DeviationScaledMovingAverage(params);
    }

    public constructor(params?: DeviationScaledMovingAverageParams) {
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

        const period = validatePeriod(params?.period ?? 40);
        const [c1, c2, c3] = superSmootherCoefficients(period);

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

        this.parameters = { period };
        this.c1 = c1;
        this.c2 = c2;
        this.c3 = c3;
        this.filterRing = new Float64Array(period);

        this.mnemonic = deviationScaledMovingAverageMnemonic({
            period,
            barComponent: params?.barComponent,
            quoteComponent: params?.quoteComponent,
            tradeComponent: params?.tradeComponent,
        });
        this.description = `Deviation-Scaled Moving Average ${this.mnemonic}`;
        this.barComponent = params?.barComponent;
        this.quoteComponent = params?.quoteComponent;
        this.tradeComponent = params?.tradeComponent;
        this.reset();
    }

    /** Clears streaming state while preserving configuration and coefficients. */
    public reset(): void {
        this.filterRing.fill(0.0);
        this.filterHead = 0;
        this.filterCount = 0;
        this.acceptedSamples = 0;
        this.previousPrice = 0.0;
        this.twoBarsAgoPrice = 0.0;
        this.zeros1 = 0.0;
        this.filt1 = 0.0;
        this.filt2 = 0.0;
        this.scaled = 0.0;
        this.dsma = 0.0;
        this.currentValue = Number.NaN;
        this.primed = false;
        this.stateSnapshot = emptyState();
    }

    public get period(): number {
        return this.parameters.period;
    }

    public get smoothPeriod(): number {
        return 0.5 * this.parameters.period;
    }

    public get warmupBars(): number {
        return this.parameters.period + 1;
    }

    public get samplesSeen(): number {
        return this.acceptedSamples;
    }

    public get value(): number {
        return this.currentValue;
    }

    public get output(): number {
        return this.currentValue;
    }

    public get state(): DeviationScaledMovingAverageState {
        return this.stateSnapshot;
    }

    /** Describes the output data of the indicator. */
    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.DeviationScaledMovingAverage,
            this.mnemonic,
            this.description,
            [{ mnemonic: this.mnemonic, description: this.description }],
        );
    }

    /** Consumes one scalar sample and returns the published DSMA value. */
    public update(sample: number): number {
        const price = validateSample(sample);
        if (Number.isNaN(price)) {
            return Number.NaN;
        }

        if (this.acceptedSamples === 0) {
            this.previousPrice = price;
            this.acceptedSamples = 1;
            this.currentValue = Number.NaN;
            return Number.NaN;
        }
        if (this.acceptedSamples === 1) {
            this.twoBarsAgoPrice = this.previousPrice;
            this.previousPrice = price;
            this.acceptedSamples = 2;
            this.currentValue = Number.NaN;
            return Number.NaN;
        }

        const zeros = price - this.twoBarsAgoPrice;
        const pair = zeros + this.zeros1;
        if (!Number.isFinite(zeros) || !Number.isFinite(pair)) {
            throw new Error('two-bar difference arithmetic must remain finite');
        }

        const filtered = (this.c1 * pair) / 2.0 + this.c2 * this.filt1 + this.c3 * this.filt2;
        if (!Number.isFinite(filtered)) {
            throw new Error('SuperSmoother arithmetic must remain finite');
        }

        const period = this.parameters.period;
        let power = 0.0 + filtered * filtered;
        if (!Number.isFinite(power)) {
            throw new Error('RMS square accumulation must remain finite');
        }

        const priorCount = this.filterCount < period - 1 ? this.filterCount : period - 1;
        let cursor = this.filterHead;
        for (let step = 0; step < priorCount; step += 1) {
            const entry = this.filterRing[cursor];
            power = power + entry * entry;
            if (!Number.isFinite(power)) {
                throw new Error('RMS square accumulation must remain finite');
            }
            cursor = cursor === 0 ? period - 1 : cursor - 1;
        }

        const rms = Math.sqrt(power / period);
        let scaled = this.scaled;
        if (rms !== 0.0) {
            scaled = filtered / rms;
        }
        const alpha = (Math.abs(scaled) * ALPHA_SCALE) / period;
        const dsma = alpha * price + (1.0 - alpha) * this.dsma;
        if (!Number.isFinite(scaled) || !Number.isFinite(alpha) || !Number.isFinite(dsma)) {
            throw new Error('adaptive EMA arithmetic must remain finite');
        }

        const nextHead = this.filterCount === 0 ? 0 : (this.filterHead + 1) % period;
        const nextCount = this.filterCount < period ? this.filterCount + 1 : period;
        const isPrimedNow = nextCount === period;
        const publishedValue = isPrimedNow ? dsma : Number.NaN;

        this.filterRing[nextHead] = filtered;
        this.filterHead = nextHead;
        this.filterCount = nextCount;
        this.twoBarsAgoPrice = this.previousPrice;
        this.previousPrice = price;
        this.acceptedSamples += 1;
        this.zeros1 = zeros;
        this.filt2 = this.filt1;
        this.filt1 = filtered;
        this.scaled = scaled;
        this.dsma = dsma;
        this.primed = isPrimedNow;
        this.currentValue = publishedValue;
        this.stateSnapshot = {
            zeros,
            filtered,
            rms,
            scaledFiltered: scaled,
            alpha,
            recursiveDsma: dsma,
            dsma: publishedValue,
        };

        return publishedValue;
    }
}
