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
import { DecyclerOutput } from './output';
import {
    DecyclerParams,
    decyclerMnemonic,
    defaultParams,
    formatNumber,
} from './params';

export {
    DecyclerOutput,
    DecyclerParams,
    decyclerMnemonic,
    defaultParams,
    formatNumber,
};

const TWO_PI = 2.0 * Math.PI;
const PRIME_COUNT = 2;
const MIN_CUTOFF = 5.0;

const ALLOWED_KEYS = new Set<string>([
    'cutoff',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

export interface DecyclerState {
    readonly acceptedSamples: number;
    readonly previousClose: number;
    readonly value: number;
}

export interface ResolvedDecyclerParams {
    readonly cutoff: number;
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
        throw new Error('cutoff must yield a resolvable stable high-pass pole');
    }
    return alphaValue;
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

/** Ehlers' single-pole Decycler low-pass trend filter (DCCL). */
export class Decycler extends LineIndicator {
    public readonly parameters: ResolvedDecyclerParams;
    private readonly gain: number;
    private readonly pole: number;

    private count = 0;
    private previousClose = 0.0;
    private previousValue = 0.0;
    private currentValue = Number.NaN;

    public static default(): Decycler {
        return new Decycler(defaultParams());
    }

    public static fromParams(params?: DecyclerParams): Decycler {
        return new Decycler(params);
    }

    public constructor(params?: DecyclerParams) {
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

        const cutoff = validateReal(params?.cutoff ?? 60.0, 'cutoff', MIN_CUTOFF);
        const alphaValue = highPassAlpha(TWO_PI / cutoff);
        const gain = alphaValue / 2.0;
        const pole = 1.0 - alphaValue;
        if (!(pole > 0.0 && pole < 1.0 && Number.isFinite(pole))) {
            throw new Error('cutoff must yield a resolvable stable low-pass pole');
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

        this.parameters = { cutoff };
        this.gain = gain;
        this.pole = pole;

        this.mnemonic = decyclerMnemonic({
            cutoff,
            barComponent: params?.barComponent,
            quoteComponent: params?.quoteComponent,
            tradeComponent: params?.tradeComponent,
        });
        this.description = `Decycler ${this.mnemonic}`;
        this.barComponent = params?.barComponent;
        this.quoteComponent = params?.quoteComponent;
        this.tradeComponent = params?.tradeComponent;
        this.reset();
    }

    /** Clears streaming state while preserving configuration and coefficients. */
    public reset(): void {
        this.count = 0;
        this.previousClose = 0.0;
        this.previousValue = 0.0;
        this.currentValue = Number.NaN;
        this.primed = false;
    }

    public get cutoff(): number {
        return this.parameters.cutoff;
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

    public get state(): DecyclerState {
        return {
            acceptedSamples: this.count,
            previousClose: this.previousClose,
            value: this.previousValue,
        };
    }

    /** Describes the output data of the indicator. */
    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.Decycler,
            this.mnemonic,
            this.description,
            [{ mnemonic: this.mnemonic, description: this.description }],
        );
    }

    /** Updates the Decycler with one scalar observation. */
    public update(sample: number): number {
        const price = validateSample(sample);
        if (Number.isNaN(price)) {
            return Number.NaN;
        }

        const candidate =
            this.gain * (price + this.previousClose) + this.pole * this.previousValue;
        if (!Number.isFinite(candidate)) {
            throw new Error('indicator arithmetic overflowed');
        }

        this.previousClose = price;
        this.previousValue = candidate;
        this.count += 1;

        if (this.count >= PRIME_COUNT) {
            this.primed = true;
            this.currentValue = candidate;
            return candidate;
        }

        this.primed = false;
        this.currentValue = Number.NaN;
        return Number.NaN;
    }
}
