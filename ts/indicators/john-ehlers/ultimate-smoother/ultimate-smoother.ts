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
import { UltimateSmootherOutput } from './output';
import {
    UltimateSmootherParams,
    defaultParams,
    formatNumber,
    ultimateSmootherMnemonic,
} from './params';

export {
    UltimateSmootherOutput,
    UltimateSmootherParams,
    defaultParams,
    formatNumber,
    ultimateSmootherMnemonic,
};

const SQRT_TWO = Math.sqrt(2.0);
const MIN_PERIOD = 1.0;
const PASSTHROUGH_COUNT = 3;

const ALLOWED_KEYS = new Set<string>([
    'period',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

export interface UltimateSmootherState {
    readonly acceptedSamples: number;
    readonly price1: number;
    readonly price2: number;
    readonly output1: number;
    readonly output2: number;
}

export interface ResolvedUltimateSmootherParams {
    readonly period: number;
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

/** Ehlers' second-order Ultimate Smoother low-pass filter (ULSM). */
export class UltimateSmoother extends LineIndicator {
    public readonly parameters: ResolvedUltimateSmootherParams;
    private readonly c1: number;
    private readonly c2: number;
    private readonly c3: number;

    private count = 0;
    private price1 = 0.0;
    private price2 = 0.0;
    private output1 = 0.0;
    private output2 = 0.0;
    private currentValue = Number.NaN;

    public static default(): UltimateSmoother {
        return new UltimateSmoother(defaultParams());
    }

    public static fromParams(params?: UltimateSmootherParams): UltimateSmoother {
        return new UltimateSmoother(params);
    }

    public constructor(params?: UltimateSmootherParams) {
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

        const period = validateReal(params?.period ?? 20.0, 'period', MIN_PERIOD);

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

        const angle = (SQRT_TWO * Math.PI) / period;
        const a1 = Math.exp(-angle);
        const b1 = 2.0 * a1 * Math.cos(angle);
        const c2 = b1;
        const c3 = -a1 * a1;
        const c1 = (1.0 + c2 - c3) / 4.0;

        this.parameters = { period };
        this.c1 = c1;
        this.c2 = c2;
        this.c3 = c3;

        this.mnemonic = ultimateSmootherMnemonic({
            period,
            barComponent: params?.barComponent,
            quoteComponent: params?.quoteComponent,
            tradeComponent: params?.tradeComponent,
        });
        this.description = `Ultimate Smoother ${this.mnemonic}`;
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
        this.output1 = 0.0;
        this.output2 = 0.0;
        this.currentValue = Number.NaN;
        this.primed = false;
    }

    public get period(): number {
        return this.parameters.period;
    }

    public get warmupBars(): number {
        return 0;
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

    public get state(): UltimateSmootherState {
        return {
            acceptedSamples: this.count,
            price1: this.price1,
            price2: this.price2,
            output1: this.output1,
            output2: this.output2,
        };
    }

    /** Describes the output data of the indicator. */
    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.UltimateSmoother,
            this.mnemonic,
            this.description,
            [{ mnemonic: this.mnemonic, description: this.description }],
        );
    }

    /** Updates the Ultimate Smoother with one scalar observation. */
    public update(sample: number): number {
        const price = validateSample(sample);
        if (Number.isNaN(price)) {
            return Number.NaN;
        }

        const candidate =
            this.count < PASSTHROUGH_COUNT
                ? price
                : (1.0 - this.c1) * price +
                  (2.0 * this.c1 - this.c2) * this.price1 -
                  (this.c1 + this.c3) * this.price2 +
                  this.c2 * this.output1 +
                  this.c3 * this.output2;

        if (!Number.isFinite(candidate)) {
            throw new Error('indicator arithmetic overflowed');
        }

        this.price2 = this.price1;
        this.price1 = price;
        this.output2 = this.output1;
        this.output1 = candidate;
        this.count += 1;
        this.primed = true;
        this.currentValue = candidate;
        return candidate;
    }
}
