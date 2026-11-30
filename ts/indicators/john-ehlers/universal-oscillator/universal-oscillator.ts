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
import { UniversalOscillatorOutput } from './output';
import {
    UniversalOscillatorParams,
    defaultParams,
    formatNumber,
    universalOscillatorMnemonic,
} from './params';

export {
    UniversalOscillatorOutput,
    UniversalOscillatorParams,
    defaultParams,
    formatNumber,
    universalOscillatorMnemonic,
};

const SQRT_TWO = Math.sqrt(2.0);
const MIN_BAND_EDGE = 2.0;
const WARMUP_BARS = 3;
const PEAK_DECAY = 0.991;
const INITIAL_PEAK = 0.0000001;

const ALLOWED_KEYS = new Set<string>([
    'bandEdge',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

/** Immutable diagnostic snapshot of committed internal UNOSC state. */
export interface UniversalOscillatorState {
    readonly acceptedSamples: number;
    readonly price1: number;
    readonly price2: number;
    readonly white1: number;
    readonly filt1: number;
    readonly filt2: number;
    readonly peak: number;
    readonly universal: number;
}

/** Resolved numeric parameters for UniversalOscillator. */
export interface ResolvedUniversalOscillatorParams {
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

/** Ehlers' Universal Oscillator bounded oscillator (UNOSC). */
export class UniversalOscillator extends LineIndicator {
    public readonly parameters: ResolvedUniversalOscillatorParams;
    private readonly c1: number;
    private readonly c2: number;
    private readonly c3: number;

    private count = 0;
    private price1 = 0.0;
    private price2 = 0.0;
    private white1 = 0.0;
    private filt1 = 0.0;
    private filt2 = 0.0;
    private peak = 0.0;
    private universal = 0.0;
    private currentValue = Number.NaN;

    public static default(): UniversalOscillator {
        return new UniversalOscillator(defaultParams());
    }

    public static fromParams(params?: UniversalOscillatorParams): UniversalOscillator {
        return new UniversalOscillator(params);
    }

    public constructor(params?: UniversalOscillatorParams) {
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

        this.mnemonic = universalOscillatorMnemonic({
            bandEdge,
            barComponent: params?.barComponent,
            quoteComponent: params?.quoteComponent,
            tradeComponent: params?.tradeComponent,
        });
        this.description = `Universal Oscillator ${this.mnemonic}`;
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
        this.white1 = 0.0;
        this.filt1 = 0.0;
        this.filt2 = 0.0;
        this.peak = 0.0;
        this.universal = 0.0;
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

    public get state(): UniversalOscillatorState {
        return {
            acceptedSamples: this.count,
            price1: this.price1,
            price2: this.price2,
            white1: this.white1,
            filt1: this.filt1,
            filt2: this.filt2,
            peak: this.peak,
            universal: this.universal,
        };
    }

    /** Describes the output data of the indicator. */
    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.UniversalOscillator,
            this.mnemonic,
            this.description,
            [{ mnemonic: this.mnemonic, description: this.description }],
        );
    }

    /** Updates the Universal Oscillator with one scalar observation. */
    public update(sample: number): number {
        const price = validateSample(sample);
        if (Number.isNaN(price)) {
            return Number.NaN;
        }

        let white = 0.0;
        if (this.count >= 2) {
            const difference = price - this.price2;
            if (!Number.isFinite(difference)) {
                throw new Error('two-bar price difference must be finite');
            }
            white = difference / 2.0;
        }

        let filtered = 0.0;
        if (this.count >= WARMUP_BARS) {
            const whiteSum = white + this.white1;
            if (!Number.isFinite(whiteSum)) {
                throw new Error('whitened input sum must be finite');
            }
            filtered = this.c1 * whiteSum / 2.0 + this.c2 * this.filt1 + this.c3 * this.filt2;
            if (!Number.isFinite(filtered)) {
                throw new Error('indicator arithmetic overflowed');
            }
        }

        let peak = this.count === 0 ? INITIAL_PEAK : PEAK_DECAY * this.peak;
        if (Math.abs(filtered) > peak) {
            peak = Math.abs(filtered);
        }
        if (!Number.isFinite(peak)) {
            throw new Error('indicator arithmetic overflowed');
        }

        let universal = this.universal;
        if (peak !== 0.0) {
            universal = filtered / peak;
            if (!Number.isFinite(universal)) {
                throw new Error('indicator arithmetic overflowed');
            }
        }

        this.price2 = this.price1;
        this.price1 = price;
        this.white1 = white;
        this.filt2 = this.filt1;
        this.filt1 = filtered;
        this.peak = peak;
        this.universal = universal;
        this.count += 1;

        const isPrimedNow = this.count > WARMUP_BARS;
        this.primed = isPrimedNow;
        const published = isPrimedNow ? universal : Number.NaN;
        this.currentValue = published;
        return published;
    }
}
