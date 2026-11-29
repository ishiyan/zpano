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
    UltimateChannelParams,
    defaultParams,
    ultimateChannelBandMnemonic,
    ultimateChannelLowerMnemonic,
    ultimateChannelMnemonic,
    ultimateChannelSmoothedTrueRangeMnemonic,
    ultimateChannelUpperMnemonic,
} from './params';

export { UltimateChannelOutput } from './output';
export {
    Params,
    UltimateChannelParams,
    defaultParams,
    formatNumber,
    ultimateChannelBandMnemonic,
    ultimateChannelLowerMnemonic,
    ultimateChannelMnemonic,
    ultimateChannelSmoothedTrueRangeMnemonic,
    ultimateChannelUpperMnemonic,
} from './params';

const SQRT_TWO = Math.sqrt(2.0);
const PASSTHROUGH_COUNT = 3;
const MIN_PERIOD = 1.0;

const ALLOWED_KEYS = new Set<string>([
    'length',
    'strLength',
    'numStrs',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

/** Four scalar values emitted per sample by UltimateChannel. */
export interface ChannelOutput {
    readonly center: number;
    readonly smoothedTrueRange: number;
    readonly upper: number;
    readonly lower: number;
}

/** Diagnostic snapshot of one inner UltimateSmoother filter. */
export interface SmootherState {
    readonly acceptedSamples: number;
    readonly price1: number;
    readonly price2: number;
    readonly output1: number;
    readonly output2: number;
}

/** Diagnostic snapshot of committed internal UltimateChannel state. */
export interface UltimateChannelState {
    readonly acceptedSamples: number;
    readonly previousClose: number | null;
    readonly center: SmootherState;
    readonly smoothedTrueRange: SmootherState;
}

export interface ResolvedUltimateChannelParams {
    readonly length: number;
    readonly strLength: number;
    readonly numStrs: number;
}

function unavailableOutput(): ChannelOutput {
    return {
        center: Number.NaN,
        smoothedTrueRange: Number.NaN,
        upper: Number.NaN,
        lower: Number.NaN,
    };
}

function validatePeriod(value: unknown, label: string): number {
    if (typeof value !== 'number' || !Number.isFinite(value) || value < MIN_PERIOD) {
        throw new Error(`${label} must be a finite number >= 1`);
    }
    return value;
}

function validateNumStrs(value: unknown): number {
    if (typeof value !== 'number' || !Number.isFinite(value) || value < 0.0) {
        throw new Error('numStrs must be a finite number >= 0');
    }
    return value;
}

function validateSample(value: unknown): number {
    if (typeof value !== 'number' || value === Number.POSITIVE_INFINITY || value === Number.NEGATIVE_INFINITY) {
        throw new Error('sample must be a finite number or NaN');
    }
    return value;
}

class SmootherCore {
    private readonly c1: number;
    private readonly c2: number;
    private readonly c3: number;
    private count = 0;
    private price1 = 0.0;
    private price2 = 0.0;
    private output1 = 0.0;
    private output2 = 0.0;

    public constructor(period: number) {
        const angle = (SQRT_TWO * Math.PI) / period;
        const a1 = Math.exp(-angle);
        const b1 = 2.0 * a1 * Math.cos(angle);
        const c2 = b1;
        const c3 = -a1 * a1;
        const c1 = (1.0 + c2 - c3) / 4.0;
        this.c1 = c1;
        this.c2 = c2;
        this.c3 = c3;
    }

    public reset(): void {
        this.count = 0;
        this.price1 = 0.0;
        this.price2 = 0.0;
        this.output1 = 0.0;
        this.output2 = 0.0;
    }

    public preview(sample: number): number {
        let candidate: number;
        if (this.count < PASSTHROUGH_COUNT) {
            candidate = sample;
        } else {
            candidate =
                (1.0 - this.c1) * sample +
                (2.0 * this.c1 - this.c2) * this.price1 -
                (this.c1 + this.c3) * this.price2 +
                this.c2 * this.output1 +
                this.c3 * this.output2;
        }
        if (!Number.isFinite(candidate)) {
            throw new Error('indicator arithmetic overflowed');
        }
        return candidate;
    }

    public commit(sample: number, candidate: number): void {
        this.price2 = this.price1;
        this.price1 = sample;
        this.output2 = this.output1;
        this.output1 = candidate;
        this.count += 1;
    }

    public snapshot(): SmootherState {
        return {
            acceptedSamples: this.count,
            price1: this.price1,
            price2: this.price2,
            output1: this.output1,
            output2: this.output2,
        };
    }
}

/** John F. Ehlers' Ultimate Channel indicator (ULCH). */
export class UltimateChannel implements Indicator {
    public readonly parameters: ResolvedUltimateChannelParams;
    private readonly centerFilter: SmootherCore;
    private readonly rangeFilter: SmootherCore;

    private readonly mnemonicValue: string;
    private readonly descriptionValue: string;
    private readonly mnemonicStr: string;
    private readonly descriptionStr: string;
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
    private previousClose: number | null = null;
    private lastOutput: ChannelOutput = unavailableOutput();

    public static default(): UltimateChannel {
        return new UltimateChannel(defaultParams());
    }

    public static fromParams(params?: UltimateChannelParams): UltimateChannel {
        return new UltimateChannel(params);
    }

    public constructor(params?: UltimateChannelParams) {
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

        const length = validatePeriod(params?.length ?? 20.0, 'length');
        const strLength = validatePeriod(params?.strLength ?? 20.0, 'strLength');
        const numStrs = validateNumStrs(params?.numStrs ?? 1.0);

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

        this.parameters = { length, strLength, numStrs };
        this.centerFilter = new SmootherCore(length);
        this.rangeFilter = new SmootherCore(strLength);

        this.barComponentFunc = barComponentValue(barComp);
        this.quoteComponentFunc = quoteComponentValue(quoteComp);
        this.tradeComponentFunc = tradeComponentValue(tradeComp);

        const resolvedParams: UltimateChannelParams = {
            length,
            strLength,
            numStrs,
            barComponent: barComp,
            quoteComponent: quoteComp,
            tradeComponent: tradeComp,
        };
        this.mnemonicValue = ultimateChannelMnemonic(resolvedParams);
        this.descriptionValue = `Ultimate Channel ${this.mnemonicValue}`;
        this.mnemonicStr = ultimateChannelSmoothedTrueRangeMnemonic(resolvedParams);
        this.descriptionStr = `Ultimate Channel smoothed true range ${this.mnemonicStr}`;
        this.mnemonicUpper = ultimateChannelUpperMnemonic(resolvedParams);
        this.descriptionUpper = `Ultimate Channel upper ${this.mnemonicUpper}`;
        this.mnemonicLower = ultimateChannelLowerMnemonic(resolvedParams);
        this.descriptionLower = `Ultimate Channel lower ${this.mnemonicLower}`;
        this.mnemonicBand = ultimateChannelBandMnemonic(resolvedParams);
        this.descriptionBand = `Ultimate Channel band ${this.mnemonicBand}`;

        this.reset();
    }

    public get length(): number {
        return this.parameters.length;
    }

    public get strLength(): number {
        return this.parameters.strLength;
    }

    public get numStrs(): number {
        return this.parameters.numStrs;
    }

    public get warmupBars(): number {
        return 0;
    }

    public get samplesSeen(): number {
        return this.count;
    }

    public get center(): number {
        return this.lastOutput.center;
    }

    public get smoothedTrueRange(): number {
        return this.lastOutput.smoothedTrueRange;
    }

    public get upper(): number {
        return this.lastOutput.upper;
    }

    public get lower(): number {
        return this.lastOutput.lower;
    }

    public get output(): ChannelOutput {
        return {
            center: this.lastOutput.center,
            smoothedTrueRange: this.lastOutput.smoothedTrueRange,
            upper: this.lastOutput.upper,
            lower: this.lastOutput.lower,
        };
    }

    public get state(): UltimateChannelState {
        return {
            acceptedSamples: this.count,
            previousClose: this.previousClose,
            center: this.centerFilter.snapshot(),
            smoothedTrueRange: this.rangeFilter.snapshot(),
        };
    }

    public reset(): void {
        this.centerFilter.reset();
        this.rangeFilter.reset();
        this.count = 0;
        this.previousClose = null;
        this.lastOutput = unavailableOutput();
    }

    public isPrimed(): boolean {
        return this.count >= 1;
    }

    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.UltimateChannel,
            this.mnemonicValue,
            this.descriptionValue,
            [
                { mnemonic: this.mnemonicValue, description: this.descriptionValue },
                { mnemonic: this.mnemonicStr, description: this.descriptionStr },
                { mnemonic: this.mnemonicUpper, description: this.descriptionUpper },
                { mnemonic: this.mnemonicLower, description: this.descriptionLower },
                { mnemonic: this.mnemonicBand, description: this.descriptionBand },
            ],
        );
    }

    private updateComponents(
        centerInput: unknown,
        closeInput: unknown,
        highInput: unknown,
        lowInput: unknown,
    ): ChannelOutput {
        const centerSample = validateSample(centerInput);
        const closePrice = validateSample(closeInput);
        const highPrice = validateSample(highInput);
        const lowPrice = validateSample(lowInput);

        if (
            Number.isNaN(centerSample) ||
            Number.isNaN(closePrice) ||
            Number.isNaN(highPrice) ||
            Number.isNaN(lowPrice)
        ) {
            return unavailableOutput();
        }

        if (lowPrice > closePrice || closePrice > highPrice) {
            throw new Error('bar must satisfy low <= close <= high');
        }

        let trueRange: number;
        if (this.previousClose === null) {
            trueRange = highPrice - lowPrice;
        } else {
            const trueHigh = Math.max(highPrice, this.previousClose);
            const trueLow = Math.min(lowPrice, this.previousClose);
            trueRange = trueHigh - trueLow;
        }

        if (!Number.isFinite(trueRange)) {
            throw new Error('true range arithmetic overflowed');
        }

        const centerValue = this.centerFilter.preview(centerSample);
        const strValue = this.rangeFilter.preview(trueRange);
        const displacement = this.parameters.numStrs * strValue;
        const upperValue = centerValue + displacement;
        const lowerValue = centerValue - displacement;
        if (!Number.isFinite(upperValue) || !Number.isFinite(lowerValue)) {
            throw new Error('channel displacement overflowed');
        }

        const computed: ChannelOutput = {
            center: centerValue,
            smoothedTrueRange: strValue,
            upper: upperValue,
            lower: lowerValue,
        };

        this.centerFilter.commit(centerSample, centerValue);
        this.rangeFilter.commit(trueRange, strValue);
        this.previousClose = closePrice;
        this.count += 1;
        this.lastOutput = computed;

        return computed;
    }

    public update(close: number, high: number, low: number): ChannelOutput {
        return this.updateComponents(close, close, high, low);
    }

    private wrapEntity(timestamp: Date, computed: ChannelOutput): IndicatorOutput {
        const s0 = new Scalar();
        s0.time = timestamp;
        s0.value = computed.center;

        const s1 = new Scalar();
        s1.time = timestamp;
        s1.value = computed.smoothedTrueRange;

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
            band.lower = Math.min(computed.lower, computed.upper);
            band.upper = Math.max(computed.lower, computed.upper);
        }

        return [s0, s1, s2, s3, band];
    }

    public updateScalar(sample: Scalar): IndicatorOutput {
        const price = validateSample(sample.value);
        return this.wrapEntity(sample.time, this.updateComponents(price, price, price, price));
    }

    public updateBar(sample: Bar): IndicatorOutput {
        const centerSample = this.barComponentFunc(sample);
        return this.wrapEntity(
            sample.time,
            this.updateComponents(centerSample, sample.close, sample.high, sample.low),
        );
    }

    public updateQuote(sample: Quote): IndicatorOutput {
        const price = validateSample(this.quoteComponentFunc(sample));
        return this.wrapEntity(sample.time, this.updateComponents(price, price, price, price));
    }

    public updateTrade(sample: Trade): IndicatorOutput {
        const price = validateSample(this.tradeComponentFunc(sample));
        return this.wrapEntity(sample.time, this.updateComponents(price, price, price, price));
    }
}
