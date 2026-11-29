import { Bar } from '../../../entities/bar';
import {
    BarComponent,
    DefaultBarComponent,
    barComponentMnemonic,
    barComponentValue,
} from '../../../entities/bar-component';
import { Quote } from '../../../entities/quote';
import {
    DefaultQuoteComponent,
    QuoteComponent,
    quoteComponentMnemonic,
    quoteComponentValue,
} from '../../../entities/quote-component';
import { Scalar } from '../../../entities/scalar';
import { Trade } from '../../../entities/trade';
import {
    DefaultTradeComponent,
    TradeComponent,
    tradeComponentMnemonic,
    tradeComponentValue,
} from '../../../entities/trade-component';
import { buildMetadata } from '../../core/build-metadata';
import { Indicator } from '../../core/indicator';
import { IndicatorIdentifier } from '../../core/indicator-identifier';
import { IndicatorMetadata } from '../../core/indicator-metadata';
import { IndicatorOutput } from '../../core/indicator-output';
import { Band } from '../../core/outputs/band';
import {
    UltimateBandsParams,
    defaultParams,
    ultimateBandsBandMnemonic,
    ultimateBandsLowerMnemonic,
    ultimateBandsMnemonic,
    ultimateBandsStandardDeviationMnemonic,
    ultimateBandsUpperMnemonic,
} from './params';

export { UltimateBandsOutput } from './output';
export {
    Params,
    UltimateBandsParams,
    defaultParams,
    formatNumber,
    ultimateBandsBandMnemonic,
    ultimateBandsLowerMnemonic,
    ultimateBandsMnemonic,
    ultimateBandsStandardDeviationMnemonic,
    ultimateBandsUpperMnemonic,
} from './params';

export const PASSTHROUGH_COUNT = 3;

const SQRT_TWO = Math.sqrt(2.0);

const ALLOWED_KEYS = new Set([
    'length',
    'numStandardDeviations',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

export interface BandsOutput {
    readonly center: number;
    readonly standardDeviation: number;
    readonly upper: number;
    readonly lower: number;
}

export interface UltimateBandsState {
    readonly acceptedSamples: number;
    readonly price1: number;
    readonly price2: number;
    readonly output1: number;
    readonly output2: number;
    readonly persistentStandardDeviation: number;
}

export interface ResolvedUltimateBandsParams {
    readonly length: number;
    readonly numStandardDeviations: number;
}

function unavailableOutput(): BandsOutput {
    return {
        center: Number.NaN,
        standardDeviation: Number.NaN,
        upper: Number.NaN,
        lower: Number.NaN,
    };
}

function validateLength(value: unknown): number {
    if (typeof value !== 'number' || !Number.isInteger(value) || value < 1) {
        throw new Error('length must be an integer >= 1');
    }
    return value;
}

function validateNumStandardDeviations(value: unknown): number {
    if (typeof value !== 'number' || !Number.isFinite(value) || value < 0.0) {
        throw new Error('numStandardDeviations must be a finite real >= 0');
    }
    return value;
}

function validateSample(value: unknown): number {
    if (typeof value !== 'number') {
        throw new Error('sample must be a real number; NaN may mark missing data');
    }
    if (!Number.isFinite(value) && !Number.isNaN(value)) {
        throw new Error('sample must not be infinite');
    }
    return value;
}

/** John F. Ehlers' Ultimate Bands indicator (TASC May 2024). */
export class UltimateBands implements Indicator {
    public readonly parameters: ResolvedUltimateBandsParams;
    private readonly c1: number;
    private readonly c2: number;
    private readonly c3: number;
    private readonly mnemonicValue: string;
    private readonly descriptionValue: string;
    private readonly mnemonicSd: string;
    private readonly descriptionSd: string;
    private readonly mnemonicUpper: string;
    private readonly descriptionUpper: string;
    private readonly mnemonicLower: string;
    private readonly descriptionLower: string;
    private readonly mnemonicBand: string;
    private readonly descriptionBand: string;

    private readonly barComponentFunc: (bar: Bar) => number;
    private readonly quoteComponentFunc: (quote: Quote) => number;
    private readonly tradeComponentFunc: (trade: Trade) => number;

    private count = 0;
    private price1 = 0.0;
    private price2 = 0.0;
    private output1 = 0.0;
    private output2 = 0.0;
    private readonly squaresRing: Float64Array;
    private ringHead = 0;
    private persistentSd = 0.0;
    private lastOutput: BandsOutput = unavailableOutput();

    public static default(): UltimateBands {
        return new UltimateBands(defaultParams());
    }

    public static fromParams(params?: UltimateBandsParams): UltimateBands {
        return new UltimateBands(params);
    }

    public constructor(params?: UltimateBandsParams) {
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
        }

        const length = validateLength(params?.length ?? 20);
        const numStandardDeviations = validateNumStandardDeviations(
            params?.numStandardDeviations ?? 1.0,
        );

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

        this.parameters = { length, numStandardDeviations };
        this.c1 = c1;
        this.c2 = c2;
        this.c3 = c3;
        this.squaresRing = new Float64Array(length);

        this.barComponentFunc = barComponentValue(barComp);
        this.quoteComponentFunc = quoteComponentValue(quoteComp);
        this.tradeComponentFunc = tradeComponentValue(tradeComp);

        const resolvedParams: UltimateBandsParams = {
            length,
            numStandardDeviations,
            barComponent: barComp,
            quoteComponent: quoteComp,
            tradeComponent: tradeComp,
        };
        this.mnemonicValue = ultimateBandsMnemonic(resolvedParams);
        this.descriptionValue = `Ultimate Bands ${this.mnemonicValue}`;
        this.mnemonicSd = ultimateBandsStandardDeviationMnemonic(resolvedParams);
        this.descriptionSd = `Ultimate Bands standard deviation ${this.mnemonicSd}`;
        this.mnemonicUpper = ultimateBandsUpperMnemonic(resolvedParams);
        this.descriptionUpper = `Ultimate Bands upper ${this.mnemonicUpper}`;
        this.mnemonicLower = ultimateBandsLowerMnemonic(resolvedParams);
        this.descriptionLower = `Ultimate Bands lower ${this.mnemonicLower}`;
        this.mnemonicBand = ultimateBandsBandMnemonic(resolvedParams);
        this.descriptionBand = `Ultimate Bands band ${this.mnemonicBand}`;

        this.reset();
    }

    public get length(): number {
        return this.parameters.length;
    }

    public get numStandardDeviations(): number {
        return this.parameters.numStandardDeviations;
    }

    public get warmupBars(): number {
        return this.parameters.length - 1;
    }

    public get samplesSeen(): number {
        return this.count;
    }

    public get center(): number {
        return this.lastOutput.center;
    }

    public get standardDeviation(): number {
        return this.lastOutput.standardDeviation;
    }

    public get upper(): number {
        return this.lastOutput.upper;
    }

    public get lower(): number {
        return this.lastOutput.lower;
    }

    public get output(): BandsOutput {
        return {
            center: this.lastOutput.center,
            standardDeviation: this.lastOutput.standardDeviation,
            upper: this.lastOutput.upper,
            lower: this.lastOutput.lower,
        };
    }

    public get state(): UltimateBandsState {
        return {
            acceptedSamples: this.count,
            price1: this.price1,
            price2: this.price2,
            output1: this.output1,
            output2: this.output2,
            persistentStandardDeviation: this.persistentSd,
        };
    }

    public reset(): void {
        this.count = 0;
        this.price1 = 0.0;
        this.price2 = 0.0;
        this.output1 = 0.0;
        this.output2 = 0.0;
        this.squaresRing.fill(0.0);
        this.ringHead = 0;
        this.persistentSd = 0.0;
        this.lastOutput = unavailableOutput();
    }

    public isPrimed(): boolean {
        return this.count >= this.parameters.length;
    }

    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.UltimateBands,
            this.mnemonicValue,
            this.descriptionValue,
            [
                { mnemonic: this.mnemonicValue, description: this.descriptionValue },
                { mnemonic: this.mnemonicSd, description: this.descriptionSd },
                { mnemonic: this.mnemonicUpper, description: this.descriptionUpper },
                { mnemonic: this.mnemonicLower, description: this.descriptionLower },
                { mnemonic: this.mnemonicBand, description: this.descriptionBand },
            ],
        );
    }

    public update(value: number): BandsOutput {
        const sample = validateSample(value);
        if (Number.isNaN(sample)) {
            return unavailableOutput();
        }

        let center: number;
        if (this.count < PASSTHROUGH_COUNT) {
            center = sample;
        } else {
            center =
                (1.0 - this.c1) * sample +
                (2.0 * this.c1 - this.c2) * this.price1 -
                (this.c1 + this.c3) * this.price2 +
                this.c2 * this.output1 +
                this.c3 * this.output2;
        }

        if (!Number.isFinite(center)) {
            throw new Error('indicator arithmetic overflowed');
        }

        const residual = sample - center;
        const square = residual * residual;
        if (!Number.isFinite(square)) {
            throw new Error('residual square overflowed');
        }

        const prospectiveCount = this.count + 1;
        let nextSd = this.persistentSd;
        let computed: BandsOutput;

        if (prospectiveCount < this.parameters.length) {
            computed = {
                center,
                standardDeviation: Number.NaN,
                upper: Number.NaN,
                lower: Number.NaN,
            };
        } else {
            let sumSquares = 0.0;
            sumSquares += square;
            let cursor = this.ringHead;
            for (let step = 1; step < this.parameters.length; step += 1) {
                cursor = cursor === 0 ? this.parameters.length - 1 : cursor - 1;
                sumSquares += this.squaresRing[cursor];
            }
            if (!Number.isFinite(sumSquares)) {
                throw new Error('residual sum of squares overflowed');
            }

            if (sumSquares !== 0.0) {
                nextSd = Math.sqrt(sumSquares / this.parameters.length);
            }

            const displacement = this.parameters.numStandardDeviations * nextSd;
            const upper = center + displacement;
            const lower = center - displacement;
            if (!Number.isFinite(upper) || !Number.isFinite(lower)) {
                throw new Error('band displacement overflowed');
            }
            computed = {
                center,
                standardDeviation: nextSd,
                upper,
                lower,
            };
        }

        this.price2 = this.price1;
        this.price1 = sample;
        this.output2 = this.output1;
        this.output1 = center;
        this.squaresRing[this.ringHead] = square;
        this.ringHead = this.ringHead + 1 === this.parameters.length ? 0 : this.ringHead + 1;
        this.persistentSd = nextSd;
        this.count = prospectiveCount;
        this.lastOutput = computed;

        return computed;
    }

    private wrapEntity(timestamp: Date, computed: BandsOutput): IndicatorOutput {
        const s0 = new Scalar();
        s0.time = timestamp;
        s0.value = computed.center;

        const s1 = new Scalar();
        s1.time = timestamp;
        s1.value = computed.standardDeviation;

        const s2 = new Scalar();
        s2.time = timestamp;
        s2.value = computed.upper;

        const s3 = new Scalar();
        s3.time = timestamp;
        s3.value = computed.lower;

        const band = new Band();
        band.time = timestamp;
        if (Number.isNaN(computed.lower) || Number.isNaN(computed.upper)) {
            band.lower = Number.NaN;
            band.upper = Number.NaN;
        } else {
            band.lower = computed.lower;
            band.upper = computed.upper;
        }

        return [s0, s1, s2, s3, band];
    }

    public updateScalar(sample: Scalar): IndicatorOutput {
        return this.wrapEntity(sample.time, this.update(sample.value));
    }

    public updateBar(sample: Bar): IndicatorOutput {
        return this.wrapEntity(sample.time, this.update(this.barComponentFunc(sample)));
    }

    public updateQuote(sample: Quote): IndicatorOutput {
        return this.wrapEntity(sample.time, this.update(this.quoteComponentFunc(sample)));
    }

    public updateTrade(sample: Trade): IndicatorOutput {
        return this.wrapEntity(sample.time, this.update(this.tradeComponentFunc(sample)));
    }
}
