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
import { UltimateStrengthIndexOutput } from './output';
import {
    UltimateStrengthIndexParams,
    defaultParams,
    formatNumber,
    ultimateStrengthIndexMnemonic,
} from './params';

export {
    UltimateStrengthIndexOutput,
    UltimateStrengthIndexParams,
    defaultParams,
    formatNumber,
    ultimateStrengthIndexMnemonic,
};

const SQRT_TWO = Math.sqrt(2.0);
const MIN_LENGTH = 1.0;
const PREAVERAGE_LENGTH = 4;
const PASSTHROUGH_COUNT = 3;
const MINIMUM_STRENGTH = 0.01;

const ALLOWED_KEYS = new Set<string>([
    'length',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

export interface UltimateStrengthIndexState {
    readonly acceptedSamples: number;
    readonly previousClose: number;
    readonly nextIndex: number;
    readonly upHistory: readonly [number, number, number, number];
    readonly downHistory: readonly [number, number, number, number];
    readonly upInput1: number;
    readonly upInput2: number;
    readonly upOutput1: number;
    readonly upOutput2: number;
    readonly downInput1: number;
    readonly downInput2: number;
    readonly downOutput1: number;
    readonly downOutput2: number;
    readonly lastOutput: number;
}

export interface ResolvedUltimateStrengthIndexParams {
    readonly length: number;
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

/** Ehlers' Ultimate Strength Index bounded oscillator (ULSI). */
export class UltimateStrengthIndex extends LineIndicator {
    public readonly parameters: ResolvedUltimateStrengthIndexParams;
    private readonly c1: number;
    private readonly c2: number;
    private readonly c3: number;

    private count = 0;
    private previousClose = 0.0;
    private nextIndex = 0;
    private readonly upHistory: [number, number, number, number] = [0.0, 0.0, 0.0, 0.0];
    private readonly downHistory: [number, number, number, number] = [0.0, 0.0, 0.0, 0.0];
    private upInput1 = 0.0;
    private upInput2 = 0.0;
    private upOutput1 = 0.0;
    private upOutput2 = 0.0;
    private downInput1 = 0.0;
    private downInput2 = 0.0;
    private downOutput1 = 0.0;
    private downOutput2 = 0.0;
    private lastOutput = 0.0;
    private currentValue = Number.NaN;

    public static default(): UltimateStrengthIndex {
        return new UltimateStrengthIndex(defaultParams());
    }

    public static fromParams(params?: UltimateStrengthIndexParams): UltimateStrengthIndex {
        return new UltimateStrengthIndex(params);
    }

    public constructor(params?: UltimateStrengthIndexParams) {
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

        const length = validateReal(params?.length ?? 14.0, 'length', MIN_LENGTH);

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

        const angle = (SQRT_TWO * Math.PI) / length;
        const a1 = Math.exp(-angle);
        const b1 = 2.0 * a1 * Math.cos(angle);
        const c2 = b1;
        const c3 = -a1 * a1;
        const c1 = (1.0 + c2 - c3) / 4.0;
        if (!Number.isFinite(c1) || !Number.isFinite(c2) || !Number.isFinite(c3)) {
            throw new Error('length must yield finite smoother coefficients');
        }

        this.parameters = { length };
        this.c1 = c1;
        this.c2 = c2;
        this.c3 = c3;

        this.mnemonic = ultimateStrengthIndexMnemonic({
            length,
            barComponent: params?.barComponent,
            quoteComponent: params?.quoteComponent,
            tradeComponent: params?.tradeComponent,
        });
        this.description = `Ultimate Strength Index ${this.mnemonic}`;
        this.barComponent = params?.barComponent;
        this.quoteComponent = params?.quoteComponent;
        this.tradeComponent = params?.tradeComponent;
        this.reset();
    }

    /** Clears streaming state while preserving configuration and coefficients. */
    public reset(): void {
        this.count = 0;
        this.previousClose = 0.0;
        this.nextIndex = 0;
        for (let slot = 0; slot < PREAVERAGE_LENGTH; slot++) {
            this.upHistory[slot] = 0.0;
            this.downHistory[slot] = 0.0;
        }
        this.upInput1 = 0.0;
        this.upInput2 = 0.0;
        this.upOutput1 = 0.0;
        this.upOutput2 = 0.0;
        this.downInput1 = 0.0;
        this.downInput2 = 0.0;
        this.downOutput1 = 0.0;
        this.downOutput2 = 0.0;
        this.lastOutput = 0.0;
        this.currentValue = Number.NaN;
        this.primed = false;
    }

    public get length(): number {
        return this.parameters.length;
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

    public get state(): UltimateStrengthIndexState {
        return {
            acceptedSamples: this.count,
            previousClose: this.previousClose,
            nextIndex: this.nextIndex,
            upHistory: [
                this.upHistory[0],
                this.upHistory[1],
                this.upHistory[2],
                this.upHistory[3],
            ],
            downHistory: [
                this.downHistory[0],
                this.downHistory[1],
                this.downHistory[2],
                this.downHistory[3],
            ],
            upInput1: this.upInput1,
            upInput2: this.upInput2,
            upOutput1: this.upOutput1,
            upOutput2: this.upOutput2,
            downInput1: this.downInput1,
            downInput2: this.downInput2,
            downOutput1: this.downOutput1,
            downOutput2: this.downOutput2,
            lastOutput: this.lastOutput,
        };
    }

    /** Describes the output data of the indicator. */
    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.UltimateStrengthIndex,
            this.mnemonic,
            this.description,
            [{ mnemonic: this.mnemonic, description: this.description }],
        );
    }

    /** Updates the Ultimate Strength Index with one scalar observation. */
    public update(sample: number): number {
        const price = validateSample(sample);
        if (Number.isNaN(price)) {
            return Number.NaN;
        }

        let up = 0.0;
        let down = 0.0;
        if (this.count > 0) {
            if (price > this.previousClose) {
                up = price - this.previousClose;
            } else if (price < this.previousClose) {
                down = this.previousClose - price;
            }
        }

        if (!Number.isFinite(up) || !Number.isFinite(down)) {
            throw new Error('one-bar price difference must be finite');
        }

        const writeIndex = this.nextIndex;
        let upTotal = 0.0 + up;
        let downTotal = 0.0 + down;
        for (let lag = 1; lag < PREAVERAGE_LENGTH; lag++) {
            const ringIndex = (writeIndex + PREAVERAGE_LENGTH - lag) % PREAVERAGE_LENGTH;
            upTotal = upTotal + this.upHistory[ringIndex];
            downTotal = downTotal + this.downHistory[ringIndex];
        }

        if (!Number.isFinite(upTotal) || !Number.isFinite(downTotal)) {
            throw new Error('four-bar strength sum must be finite');
        }

        const averagedUp = upTotal / PREAVERAGE_LENGTH;
        const averagedDown = downTotal / PREAVERAGE_LENGTH;

        let smoothedUp: number;
        let smoothedDown: number;
        if (this.count < PASSTHROUGH_COUNT) {
            smoothedUp = averagedUp;
            smoothedDown = averagedDown;
        } else {
            smoothedUp =
                (1.0 - this.c1) * averagedUp +
                (2.0 * this.c1 - this.c2) * this.upInput1 -
                (this.c1 + this.c3) * this.upInput2 +
                this.c2 * this.upOutput1 +
                this.c3 * this.upOutput2;
            smoothedDown =
                (1.0 - this.c1) * averagedDown +
                (2.0 * this.c1 - this.c2) * this.downInput1 -
                (this.c1 + this.c3) * this.downInput2 +
                this.c2 * this.downOutput1 +
                this.c3 * this.downOutput2;
        }

        if (!Number.isFinite(smoothedUp) || !Number.isFinite(smoothedDown)) {
            throw new Error('indicator arithmetic overflowed');
        }

        const denominator = smoothedUp + smoothedDown;
        if (!Number.isFinite(denominator)) {
            throw new Error('indicator arithmetic overflowed');
        }

        let nextOutput = this.lastOutput;
        if (
            denominator !== 0.0 &&
            smoothedUp > MINIMUM_STRENGTH &&
            smoothedDown > MINIMUM_STRENGTH
        ) {
            nextOutput = (smoothedUp - smoothedDown) / denominator;
            if (!Number.isFinite(nextOutput)) {
                throw new Error('indicator arithmetic overflowed');
            }
        }

        this.upHistory[writeIndex] = up;
        this.downHistory[writeIndex] = down;
        this.nextIndex = (writeIndex + 1) % PREAVERAGE_LENGTH;
        this.upInput2 = this.upInput1;
        this.upInput1 = averagedUp;
        this.upOutput2 = this.upOutput1;
        this.upOutput1 = smoothedUp;
        this.downInput2 = this.downInput1;
        this.downInput1 = averagedDown;
        this.downOutput2 = this.downOutput1;
        this.downOutput1 = smoothedDown;
        this.previousClose = price;
        this.lastOutput = nextOutput;
        this.count += 1;
        this.primed = true;
        this.currentValue = nextOutput;
        return nextOutput;
    }
}
