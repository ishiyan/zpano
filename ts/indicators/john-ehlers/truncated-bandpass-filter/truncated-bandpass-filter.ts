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
import {
    DEFAULT_BANDWIDTH,
    DEFAULT_LENGTH,
    DEFAULT_PERIOD,
    TruncatedBandpassFilterParams,
    defaultParams,
    truncatedBandpassFilterBandpassMnemonic,
    truncatedBandpassFilterMnemonic,
} from './params';

export { Output, TruncatedBandpassFilterOutput } from './output';
export {
    DEFAULT_BANDWIDTH,
    DEFAULT_LENGTH,
    DEFAULT_PERIOD,
    Params,
    TruncatedBandpassFilterParams,
    defaultParams,
    formatNumber,
    truncatedBandpassFilterBandpassMnemonic,
    truncatedBandpassFilterMnemonic,
} from './params';

const MIN_PERIOD = 3;
const MIN_LENGTH = 1;
const MAX_LENGTH = 97;
const BANDPASS_WARMUP_BARS = 3;
const DEG_TO_RAD = Math.PI / 180.0;

const ALLOWED_KEYS = new Set([
    'period',
    'bandwidth',
    'length',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

export interface TruncatedBandpassFilterResult {
    readonly truncatedBandpass: number;
    readonly bandpass: number;
}

export interface TruncatedBandpassFilterState {
    readonly acceptedSamples: number;
    readonly priceCount: number;
    readonly bpLagOne: number;
    readonly bpLagTwo: number;
}

export interface ResolvedTruncatedBandpassFilterParams {
    readonly period: number;
    readonly bandwidth: number;
    readonly length: number;
}

function unavailableOutput(): TruncatedBandpassFilterResult {
    return {
        truncatedBandpass: Number.NaN,
        bandpass: Number.NaN,
    };
}

function validatePeriod(candidate: unknown): number {
    if (typeof candidate !== 'number' || !Number.isSafeInteger(candidate) || candidate < MIN_PERIOD) {
        throw new Error('period must be an integer >= 3');
    }
    return candidate;
}

function validateLength(candidate: unknown): number {
    if (
        typeof candidate !== 'number' ||
        !Number.isSafeInteger(candidate) ||
        candidate < MIN_LENGTH ||
        candidate > MAX_LENGTH
    ) {
        throw new Error('length must be an integer in [1, 97]');
    }
    return candidate;
}

function validateBandwidth(candidate: unknown, period: number): number {
    if (typeof candidate !== 'number' || !Number.isFinite(candidate) || !(candidate > 0.0 && candidate < period / 4.0)) {
        throw new Error('bandwidth must be finite with 0 < bandwidth < period / 4');
    }
    return candidate;
}

function validateSample(candidate: unknown): number {
    if (typeof candidate !== 'number') {
        throw new Error('sample must be a real number; NaN may mark missing data');
    }
    if (!Number.isFinite(candidate) && !Number.isNaN(candidate)) {
        throw new Error('sample must not be infinite');
    }
    return candidate;
}

/** John F. Ehlers' Truncated Bandpass Filter (TBPF) indicator (TASC July 2020). */
export class TruncatedBandpassFilter implements Indicator {
    public readonly parameters: ResolvedTruncatedBandpassFilterParams;
    private readonly l1: number;
    private readonly s1: number;
    private readonly prices: Float64Array;

    private readonly mnemonicValue: string;
    private readonly descriptionValue: string;
    private readonly mnemonicBandpass: string;
    private readonly descriptionBandpass: string;

    private readonly barComponentFunc: (bar: Bar) => number;
    private readonly quoteComponentFunc: (quote: Quote) => number;
    private readonly tradeComponentFunc: (trade: Trade) => number;

    private priceCount = 0;
    private count = 0;
    private bpLagOne = 0.0;
    private bpLagTwo = 0.0;
    private lastOutput: TruncatedBandpassFilterResult = unavailableOutput();

    public static default(): TruncatedBandpassFilter {
        return new TruncatedBandpassFilter(defaultParams());
    }

    public static fromParams(params?: TruncatedBandpassFilterParams): TruncatedBandpassFilter {
        return new TruncatedBandpassFilter(params);
    }

    public constructor(params?: TruncatedBandpassFilterParams) {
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

        const period = validatePeriod(params?.period ?? DEFAULT_PERIOD);
        const length = validateLength(params?.length ?? DEFAULT_LENGTH);
        const bandwidth = validateBandwidth(params?.bandwidth ?? DEFAULT_BANDWIDTH, period);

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

        const l1 = Math.cos((360.0 / period) * DEG_TO_RAD);
        const g1 = Math.cos(((bandwidth * 360.0) / period) * DEG_TO_RAD);
        if (!(g1 > 0.0 && g1 < 1.0)) {
            throw new Error('parameters must yield numerically resolvable stable coefficients');
        }
        const radicand = 1.0 / (g1 * g1) - 1.0;
        if (!Number.isFinite(radicand) || radicand < 0.0) {
            throw new Error('parameters must yield numerically resolvable stable coefficients');
        }
        const s1 = 1.0 / g1 - Math.sqrt(radicand);
        if (!(l1 > -1.0 && l1 < 1.0) || !(s1 > 0.0 && s1 < 1.0)) {
            throw new Error('parameters must yield numerically resolvable stable coefficients');
        }

        this.parameters = { period, bandwidth, length };
        this.l1 = l1;
        this.s1 = s1;
        this.prices = new Float64Array(length + 2);

        this.barComponentFunc = barComponentValue(barComp);
        this.quoteComponentFunc = quoteComponentValue(quoteComp);
        this.tradeComponentFunc = tradeComponentValue(tradeComp);

        const resolvedParams: TruncatedBandpassFilterParams = {
            period,
            bandwidth,
            length,
            barComponent: barComp,
            quoteComponent: quoteComp,
            tradeComponent: tradeComp,
        };
        this.mnemonicValue = truncatedBandpassFilterMnemonic(resolvedParams);
        this.descriptionValue = `Truncated bandpass filter ${this.mnemonicValue}`;
        this.mnemonicBandpass = truncatedBandpassFilterBandpassMnemonic(resolvedParams);
        this.descriptionBandpass = `Truncated bandpass filter standard bandpass ${this.mnemonicBandpass}`;
    }

    public reset(): void {
        this.prices.fill(0.0);
        this.priceCount = 0;
        this.count = 0;
        this.bpLagOne = 0.0;
        this.bpLagTwo = 0.0;
        this.lastOutput = unavailableOutput();
    }

    public get period(): number {
        return this.parameters.period;
    }

    public get bandwidth(): number {
        return this.parameters.bandwidth;
    }

    public get length(): number {
        return this.parameters.length;
    }

    public get bandpassWarmupBars(): number {
        return BANDPASS_WARMUP_BARS;
    }

    public get truncatedWarmupBars(): number {
        return this.parameters.length + 1;
    }

    public get warmupBars(): number {
        return Math.max(BANDPASS_WARMUP_BARS, this.parameters.length + 1);
    }

    public get samplesSeen(): number {
        return this.count;
    }

    public get mnemonic(): string {
        return this.mnemonicValue;
    }

    public get description(): string {
        return this.descriptionValue;
    }

    public get truncatedBandpass(): number {
        return this.lastOutput.truncatedBandpass;
    }

    public get bandpass(): number {
        return this.lastOutput.bandpass;
    }

    public get output(): TruncatedBandpassFilterResult {
        return { ...this.lastOutput };
    }

    public isBandpassPrimed(): boolean {
        return this.count > BANDPASS_WARMUP_BARS;
    }

    public isTruncatedPrimed(): boolean {
        return this.count > this.parameters.length + 1;
    }

    public isPrimed(): boolean {
        return this.count > this.warmupBars;
    }

    public state(): TruncatedBandpassFilterState {
        return {
            acceptedSamples: this.count,
            priceCount: this.priceCount,
            bpLagOne: this.bpLagOne,
            bpLagTwo: this.bpLagTwo,
        };
    }

    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.TruncatedBandpassFilter,
            this.mnemonicValue,
            this.descriptionValue,
            [
                { mnemonic: this.mnemonicValue, description: this.descriptionValue },
                { mnemonic: this.mnemonicBandpass, description: this.descriptionBandpass },
            ],
        );
    }

    public update(sample: number): TruncatedBandpassFilterResult {
        const price = validateSample(sample);
        if (Number.isNaN(price)) {
            return unavailableOutput();
        }

        const currentBar = this.count + 1;
        let bpInternal = 0.0;
        if (currentBar > BANDPASS_WARMUP_BARS) {
            const difference = price - this.prices[1];
            bpInternal =
                0.5 * (1.0 - this.s1) * difference +
                this.l1 * (1.0 + this.s1) * this.bpLagOne -
                this.s1 * this.bpLagTwo;
            if (!Number.isFinite(difference) || !Number.isFinite(bpInternal)) {
                throw new Error('bandpass arithmetic must remain finite');
            }
        }

        const length = this.parameters.length;
        const keepCount = Math.min(this.priceCount, length + 1);
        const candidatePrices = new Float64Array(keepCount + 1);
        candidatePrices[0] = price;
        for (let index = 0; index < keepCount; index += 1) {
            candidatePrices[index + 1] = this.prices[index];
        }

        let bptValue = Number.NaN;
        if (candidatePrices.length === length + 2) {
            const trunc = new Float64Array(length + 3);
            for (let count = length; count >= 1; count -= 1) {
                const difference = candidatePrices[count - 1] - candidatePrices[count + 1];
                const computedTrunc =
                    0.5 * (1.0 - this.s1) * difference +
                    this.l1 * (1.0 + this.s1) * trunc[count + 1] -
                    this.s1 * trunc[count + 2];
                if (!Number.isFinite(difference) || !Number.isFinite(computedTrunc)) {
                    throw new Error('truncated bandpass arithmetic must remain finite');
                }
                trunc[count] = computedTrunc;
            }
            bptValue = trunc[1];
        }

        this.prices.set(candidatePrices);
        this.priceCount = candidatePrices.length;
        this.bpLagTwo = this.bpLagOne;
        this.bpLagOne = bpInternal;
        this.count = currentBar;

        const computed: TruncatedBandpassFilterResult = {
            truncatedBandpass: bptValue,
            bandpass: currentBar > BANDPASS_WARMUP_BARS ? bpInternal : Number.NaN,
        };
        this.lastOutput = computed;
        return { ...computed };
    }

    private wrapEntity(time: Date, computed: TruncatedBandpassFilterResult): IndicatorOutput {
        const bptScalar = new Scalar();
        bptScalar.time = time;
        bptScalar.value = computed.truncatedBandpass;

        const bpScalar = new Scalar();
        bpScalar.time = time;
        bpScalar.value = computed.bandpass;

        return [bptScalar, bpScalar];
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
