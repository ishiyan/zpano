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
import { DecyclerOscillatorOutput } from './output';
import {
    DecyclerOscillatorParams,
    decyclerOscillatorMnemonic,
    defaultParams,
    formatNumber,
} from './params';

export {
    DecyclerOscillatorOutput,
    DecyclerOscillatorParams,
    decyclerOscillatorMnemonic,
    defaultParams,
    formatNumber,
};

const TWO_PI = 2.0 * Math.PI;
const SQRT_TWO = Math.sqrt(2.0);
const PRIME_COUNT = 3;
const MIN_PERIOD = 5.0;

const ALLOWED_KEYS = new Set<string>([
    'highpassPeriod1',
    'highpassPeriod2',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

export interface DecyclerOscillatorState {
    readonly acceptedSamples: number;
    readonly highPass1: number;
    readonly highPass2: number;
    readonly value: number;
}

export interface ResolvedDecyclerOscillatorParams {
    readonly highpassPeriod1: number;
    readonly highpassPeriod2: number;
}

function validateReal(candidate: unknown, name: string, minimum: number): number {
    if (typeof candidate !== 'number' || !Number.isFinite(candidate) || candidate < minimum) {
        throw new Error(`${name} must be a finite real >= ${minimum}`);
    }
    return candidate;
}

function highPassAlpha(angle: number): number {
    const cosine = Math.cos(angle);
    const alphaValue = (cosine + Math.sin(angle) - 1.0) / cosine;
    if (!(alphaValue > 0.0 && alphaValue < 2.0 && Number.isFinite(alphaValue))) {
        throw new Error('period must yield a resolvable stable high-pass pole');
    }
    return alphaValue;
}

function twoPoleCoefficients(period: number): readonly [number, number, number] {
    const alphaValue = highPassAlpha(TWO_PI / (SQRT_TWO * period));
    const pole = 1.0 - alphaValue;
    if (!(pole > 0.0 && pole < 1.0 && Number.isFinite(pole))) {
        throw new Error('period must yield resolvable stable two-pole high-pass');
    }
    const halfComplement = 1.0 - alphaValue / 2.0;
    return [halfComplement * halfComplement, 2.0 * pole, pole * pole];
}

function validateSample(candidate: unknown): number {
    if (typeof candidate !== 'number') {
        throw new Error('input must be a real number; NaN may mark missing data');
    }
    if (!Number.isFinite(candidate) && !Number.isNaN(candidate)) {
        throw new Error('input must be finite or NaN');
    }
    return candidate;
}

/** Ehlers' Decycler Oscillator (`DCCLOSC`) subtracting two two-pole high-pass filters. */
export class DecyclerOscillator extends LineIndicator {
    public readonly parameters: ResolvedDecyclerOscillatorParams;
    private readonly hp1C0: number;
    private readonly hp1C1: number;
    private readonly hp1C2: number;
    private readonly hp2C0: number;
    private readonly hp2C1: number;
    private readonly hp2C2: number;

    private count = 0;
    private previousClose = 0.0;
    private olderClose = 0.0;
    private hp1Lag1 = 0.0;
    private hp1Lag2 = 0.0;
    private hp2Lag1 = 0.0;
    private hp2Lag2 = 0.0;
    private internalValue = 0.0;
    private currentValue = Number.NaN;

    public static default(): DecyclerOscillator {
        return new DecyclerOscillator(defaultParams());
    }

    public static fromParams(params?: DecyclerOscillatorParams): DecyclerOscillator {
        return new DecyclerOscillator(params);
    }

    public constructor(params?: DecyclerOscillatorParams) {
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

        const highpassPeriod1 = validateReal(
            params?.highpassPeriod1 ?? 30.0,
            'highpassPeriod1',
            MIN_PERIOD,
        );
        const highpassPeriod2 = validateReal(
            params?.highpassPeriod2 ?? 60.0,
            'highpassPeriod2',
            MIN_PERIOD,
        );
        const [hp1C0, hp1C1, hp1C2] = twoPoleCoefficients(highpassPeriod1);
        const [hp2C0, hp2C1, hp2C2] = twoPoleCoefficients(highpassPeriod2);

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

        this.parameters = { highpassPeriod1, highpassPeriod2 };
        this.hp1C0 = hp1C0;
        this.hp1C1 = hp1C1;
        this.hp1C2 = hp1C2;
        this.hp2C0 = hp2C0;
        this.hp2C1 = hp2C1;
        this.hp2C2 = hp2C2;

        this.mnemonic = decyclerOscillatorMnemonic({
            highpassPeriod1,
            highpassPeriod2,
            barComponent: params?.barComponent,
            quoteComponent: params?.quoteComponent,
            tradeComponent: params?.tradeComponent,
        });
        this.description = `Decycler Oscillator ${this.mnemonic}`;
        this.barComponent = params?.barComponent;
        this.quoteComponent = params?.quoteComponent;
        this.tradeComponent = params?.tradeComponent;
        this.reset();
    }

    /** Clears streaming state while preserving configuration and coefficients. */
    public reset(): void {
        this.count = 0;
        this.previousClose = 0.0;
        this.olderClose = 0.0;
        this.hp1Lag1 = 0.0;
        this.hp1Lag2 = 0.0;
        this.hp2Lag1 = 0.0;
        this.hp2Lag2 = 0.0;
        this.internalValue = 0.0;
        this.currentValue = Number.NaN;
        this.primed = false;
    }

    public get highpassPeriod1(): number {
        return this.parameters.highpassPeriod1;
    }

    public get highpassPeriod2(): number {
        return this.parameters.highpassPeriod2;
    }

    public get warmupBars(): number {
        return PRIME_COUNT - 1;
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

    public get state(): DecyclerOscillatorState {
        return {
            acceptedSamples: this.count,
            highPass1: this.hp1Lag1,
            highPass2: this.hp2Lag1,
            value: this.internalValue,
        };
    }

    /** Describes the output data of the indicator. */
    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.DecyclerOscillator,
            this.mnemonic,
            this.description,
            [{ mnemonic: this.mnemonic, description: this.description }],
        );
    }

    /** Updates the Decycler Oscillator with one scalar observation. */
    public update(sample: number): number {
        const price = validateSample(sample);
        if (Number.isNaN(price)) {
            return Number.NaN;
        }

        const difference = price - 2.0 * this.previousClose + this.olderClose;
        const candidateHP1 =
            this.hp1C0 * difference + this.hp1C1 * this.hp1Lag1 - this.hp1C2 * this.hp1Lag2;
        const candidateHP2 =
            this.hp2C0 * difference + this.hp2C1 * this.hp2Lag1 - this.hp2C2 * this.hp2Lag2;
        const candidateValue = candidateHP2 - candidateHP1;
        if (
            !Number.isFinite(difference) ||
            !Number.isFinite(candidateHP1) ||
            !Number.isFinite(candidateHP2) ||
            !Number.isFinite(candidateValue)
        ) {
            throw new Error('indicator arithmetic overflowed');
        }

        this.olderClose = this.previousClose;
        this.previousClose = price;
        this.hp1Lag2 = this.hp1Lag1;
        this.hp1Lag1 = candidateHP1;
        this.hp2Lag2 = this.hp2Lag1;
        this.hp2Lag1 = candidateHP2;
        this.internalValue = candidateValue;
        this.count += 1;

        if (this.count >= PRIME_COUNT) {
            this.primed = true;
            this.currentValue = candidateValue;
            return candidateValue;
        }

        this.primed = false;
        this.currentValue = Number.NaN;
        return Number.NaN;
    }
}
