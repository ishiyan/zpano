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
import { VossPredictiveFilterOutput } from './output';
import {
    Params,
    VossPredictiveFilterParams,
    defaultParams,
    formatNumber,
    vossPredictiveFilterBandpassMnemonic,
    vossPredictiveFilterMnemonic,
} from './params';

export {
    Params,
    VossPredictiveFilterOutput,
    VossPredictiveFilterParams,
    defaultParams,
    formatNumber,
    vossPredictiveFilterBandpassMnemonic,
    vossPredictiveFilterMnemonic,
};

const PI = Math.PI;
const DEG_TO_RAD = PI / 180.0;
const WARMUP_BARS = 5;
const MAX_PREDICT_BARS = 1_000_000;

const ALLOWED_KEYS = new Set<string>([
    'period',
    'predict',
    'bandwidth',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

/** Two scalar outputs returned by VossPredictiveFilter.update(). */
export interface VossPredictiveFilterResult {
    readonly voss: number;
    readonly bandpass: number;
}

/** Immutable snapshot of committed internal VossPredictiveFilter state. */
export interface VossPredictiveFilterState {
    readonly acceptedSamples: number;
    readonly voss: number;
    readonly bandpass: number;
}

/** Resolved numeric parameters for VossPredictiveFilter. */
export interface ResolvedVossPredictiveFilterParams {
    readonly period: number;
    readonly predict: number;
    readonly bandwidth: number;
}

function validatePeriod(candidate: unknown): number {
    if (typeof candidate !== 'number' || !Number.isSafeInteger(candidate) || candidate < 3) {
        throw new Error('period must be an integer >= 3');
    }
    return candidate;
}

function validatePredict(candidate: unknown): number {
    if (
        typeof candidate !== 'number' ||
        !Number.isSafeInteger(candidate) ||
        candidate < 0 ||
        candidate > MAX_PREDICT_BARS
    ) {
        throw new Error(`predict must be an integer in [0, ${MAX_PREDICT_BARS}]`);
    }
    return candidate;
}

function validateBandwidth(candidate: unknown, period: number): number {
    if (
        typeof candidate !== 'number' ||
        !Number.isFinite(candidate) ||
        !(candidate > 0.0 && candidate < period / 4.0)
    ) {
        throw new Error('bandwidth must be finite with 0 < bandwidth < period/4');
    }
    return candidate;
}

function validateSample(candidate: unknown): number {
    if (typeof candidate !== 'number') {
        throw new Error('sample must be a real number');
    }
    if (!Number.isFinite(candidate) && !Number.isNaN(candidate)) {
        throw new Error('sample must be finite or NaN');
    }
    return candidate;
}

function unavailableResult(): VossPredictiveFilterResult {
    return {
        voss: Number.NaN,
        bandpass: Number.NaN,
    };
}

/** Ehlers' August 2019 Voss Predictive Filter (VOSS) indicator. */
export class VossPredictiveFilter implements Indicator {
    private readonly parameters: ResolvedVossPredictiveFilterParams;
    private readonly mnemonicValue: string;
    private readonly descriptionValue: string;
    private readonly mnemonicBandpass: string;
    private readonly descriptionBandpass: string;
    private readonly orderCount: number;
    private readonly f1: number;
    private readonly g1: number;
    private readonly s1: number;
    private readonly gain: number;
    private readonly feedbackWeights: Float64Array;
    private readonly barComponentFunc: (bar: Bar) => number;
    private readonly quoteComponentFunc: (quote: Quote) => number;
    private readonly tradeComponentFunc: (trade: Trade) => number;

    private vossRing: Float64Array = new Float64Array(0);
    private vossHead = 0;
    private count = 0;
    private priceLagOne = 0.0;
    private priceLagTwo = 0.0;
    private filterLagOne = 0.0;
    private filterLagTwo = 0.0;
    private lastOutput: VossPredictiveFilterResult = unavailableResult();

    public static default(): VossPredictiveFilter {
        return new VossPredictiveFilter(defaultParams());
    }

    public static fromParams(params?: VossPredictiveFilterParams): VossPredictiveFilter {
        return new VossPredictiveFilter(params);
    }

    public constructor(params?: VossPredictiveFilterParams) {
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

        const period = validatePeriod(params?.period ?? 20);
        const predict = validatePredict(params?.predict ?? 3);
        const bandwidth = validateBandwidth(params?.bandwidth ?? 0.25, period);

        const barComp = params?.barComponent ?? DefaultBarComponent;
        const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
        const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
        if (
            typeof barComp !== 'number' ||
            !Number.isInteger(barComp) ||
            barComponentMnemonic(barComp) === '??'
        ) {
            throw new Error('invalid barComponent');
        }
        if (
            typeof quoteComp !== 'number' ||
            !Number.isInteger(quoteComp) ||
            quoteComponentMnemonic(quoteComp) === '??'
        ) {
            throw new Error('invalid quoteComponent');
        }
        if (
            typeof tradeComp !== 'number' ||
            !Number.isInteger(tradeComp) ||
            tradeComponentMnemonic(tradeComp) === '??'
        ) {
            throw new Error('invalid tradeComponent');
        }

        const f1 = Math.cos((360.0 / period) * DEG_TO_RAD);
        const g1 = Math.cos(((bandwidth * 360.0) / period) * DEG_TO_RAD);
        if (!(g1 > 0.0 && g1 < 1.0)) {
            throw new Error('parameters must produce numerically resolvable stable coefficients');
        }
        const radicand = 1.0 / (g1 * g1) - 1.0;
        if (!Number.isFinite(radicand) || radicand < 0.0) {
            throw new Error('parameters must produce numerically resolvable stable coefficients');
        }
        const s1 = 1.0 / g1 - Math.sqrt(radicand);
        if (!(s1 > 0.0 && s1 < 1.0) || !(f1 > -1.0 && f1 < 1.0)) {
            throw new Error('parameters must produce numerically resolvable stable coefficients');
        }

        const orderCount = 3 * predict;
        const feedbackWeights = new Float64Array(orderCount);
        for (let count = 0; count < orderCount; count += 1) {
            feedbackWeights[count] = (count + 1.0) / orderCount;
        }
        const gain = (3.0 + orderCount) / 2.0;

        this.parameters = { period, predict, bandwidth };
        this.orderCount = orderCount;
        this.f1 = f1;
        this.g1 = g1;
        this.s1 = s1;
        this.gain = gain;
        this.feedbackWeights = feedbackWeights;

        this.barComponentFunc = barComponentValue(barComp);
        this.quoteComponentFunc = quoteComponentValue(quoteComp);
        this.tradeComponentFunc = tradeComponentValue(tradeComp);

        const resolvedParams: VossPredictiveFilterParams = {
            period,
            predict,
            bandwidth,
            barComponent: params?.barComponent,
            quoteComponent: params?.quoteComponent,
            tradeComponent: params?.tradeComponent,
        };
        this.mnemonicValue = vossPredictiveFilterMnemonic(resolvedParams);
        this.descriptionValue = `Voss predictive filter ${this.mnemonicValue}`;
        this.mnemonicBandpass = vossPredictiveFilterBandpassMnemonic(resolvedParams);
        this.descriptionBandpass = `Voss predictive filter bandpass ${this.mnemonicBandpass}`;

        this.reset();
    }

    public get period(): number {
        return this.parameters.period;
    }

    public get predict(): number {
        return this.parameters.predict;
    }

    public get bandwidth(): number {
        return this.parameters.bandwidth;
    }

    public get order(): number {
        return this.orderCount;
    }

    public get warmupBars(): number {
        return WARMUP_BARS;
    }

    public get samplesSeen(): number {
        return this.count;
    }

    public get voss(): number {
        return this.lastOutput.voss;
    }

    public get bandpass(): number {
        return this.lastOutput.bandpass;
    }

    public get output(): VossPredictiveFilterResult {
        return {
            voss: this.lastOutput.voss,
            bandpass: this.lastOutput.bandpass,
        };
    }

    public get state(): VossPredictiveFilterState {
        return {
            acceptedSamples: this.count,
            voss: this.lastOutput.voss,
            bandpass: this.lastOutput.bandpass,
        };
    }

    public reset(): void {
        this.vossRing = new Float64Array(this.orderCount);
        this.vossHead = 0;
        this.count = 0;
        this.priceLagOne = 0.0;
        this.priceLagTwo = 0.0;
        this.filterLagOne = 0.0;
        this.filterLagTwo = 0.0;
        this.lastOutput = unavailableResult();
    }

    public isPrimed(): boolean {
        return this.count > WARMUP_BARS;
    }

    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.VossPredictiveFilter,
            this.mnemonicValue,
            this.descriptionValue,
            [
                { mnemonic: this.mnemonicValue, description: this.descriptionValue },
                { mnemonic: this.mnemonicBandpass, description: this.descriptionBandpass },
            ],
        );
    }

    public update(sample: number): VossPredictiveFilterResult {
        const validatedSample = validateSample(sample);
        if (Number.isNaN(validatedSample)) {
            return unavailableResult();
        }

        const currentBar = this.count + 1;
        let bandpassValue = 0.0;
        if (currentBar > WARMUP_BARS) {
            const difference = validatedSample - this.priceLagTwo;
            bandpassValue =
                0.5 * (1.0 - this.s1) * difference +
                this.f1 * (1.0 + this.s1) * this.filterLagOne -
                this.s1 * this.filterLagTwo;
            if (!Number.isFinite(difference) || !Number.isFinite(bandpassValue)) {
                throw new Error('bandpass arithmetic must remain finite');
            }
        }

        let sumC = 0.0;
        const orderCount = this.orderCount;
        if (orderCount > 0) {
            const head = this.vossHead;
            for (let count = 0; count < orderCount; count += 1) {
                sumC += this.feedbackWeights[count] * this.vossRing[(head + count) % orderCount];
            }
        }

        const vossValue = this.gain * bandpassValue - sumC;
        if (!Number.isFinite(sumC) || !Number.isFinite(vossValue)) {
            throw new Error('predictor arithmetic must remain finite');
        }

        this.priceLagTwo = this.priceLagOne;
        this.priceLagOne = validatedSample;
        this.filterLagTwo = this.filterLagOne;
        this.filterLagOne = bandpassValue;
        if (orderCount > 0) {
            this.vossRing[this.vossHead] = vossValue;
            this.vossHead = (this.vossHead + 1) % orderCount;
        }
        this.count = currentBar;

        const computed: VossPredictiveFilterResult =
            currentBar > WARMUP_BARS
                ? { voss: vossValue, bandpass: bandpassValue }
                : unavailableResult();
        this.lastOutput = computed;
        return {
            voss: computed.voss,
            bandpass: computed.bandpass,
        };
    }

    private wrapEntity(time: Date, computed: VossPredictiveFilterResult): IndicatorOutput {
        const vossScalar = new Scalar();
        vossScalar.time = time;
        vossScalar.value = computed.voss;

        const bandpassScalar = new Scalar();
        bandpassScalar.time = time;
        bandpassScalar.value = computed.bandpass;

        return [vossScalar, bandpassScalar];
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
