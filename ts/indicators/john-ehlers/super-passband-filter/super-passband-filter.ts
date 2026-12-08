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
    DEFAULT_PERIOD1,
    DEFAULT_PERIOD2,
    DEFAULT_RMS_WINDOW,
    SuperPassbandFilterParams,
    defaultParams,
    superPassbandFilterBandMnemonic,
    superPassbandFilterMnemonic,
    superPassbandFilterNegativeRmsMnemonic,
    superPassbandFilterRmsMnemonic,
} from './params';

export { SuperPassbandFilterOutput } from './output';
export {
    DEFAULT_PERIOD1,
    DEFAULT_PERIOD2,
    DEFAULT_RMS_WINDOW,
    Params,
    SuperPassbandFilterParams,
    defaultParams,
    formatNumber,
    superPassbandFilterBandMnemonic,
    superPassbandFilterMnemonic,
    superPassbandFilterNegativeRmsMnemonic,
    superPassbandFilterRmsMnemonic,
} from './params';

const MIN_PERIOD_EXCLUSIVE = 2.5;
const MIN_RMS_WINDOW = 1;
const HEURISTIC_ALPHA_FACTOR = 5.0;

const ALLOWED_KEYS = new Set([
    'period1',
    'period2',
    'rmsWindow',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

export interface PassbandOutput {
    readonly passband: number;
    readonly rms: number;
    readonly negativeRms: number;
}

export interface SuperPassbandFilterState {
    readonly acceptedSamples: number;
    readonly price1: number;
    readonly pb1: number;
    readonly pb2: number;
}

export interface ResolvedSuperPassbandFilterParams {
    readonly period1: number;
    readonly period2: number;
    readonly rmsWindow: number;
}

function unavailableOutput(): PassbandOutput {
    return {
        passband: Number.NaN,
        rms: Number.NaN,
        negativeRms: Number.NaN,
    };
}

function validatePeriod(candidate: unknown, fieldName: string): number {
    if (typeof candidate !== 'number' || !Number.isFinite(candidate) || candidate <= MIN_PERIOD_EXCLUSIVE) {
        throw new Error(`${fieldName} must be finite and greater than 2.5`);
    }
    return candidate;
}

function validateRmsWindow(candidate: unknown): number {
    if (typeof candidate !== 'number' || !Number.isSafeInteger(candidate) || candidate < MIN_RMS_WINDOW) {
        throw new Error('rmsWindow must be a positive safe integer');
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

/** John F. Ehlers' Super Passband Filter (SPBF) indicator (TASC July 2016). */
export class SuperPassbandFilter implements Indicator {
    public readonly parameters: ResolvedSuperPassbandFilterParams;
    private readonly primeCount: number;
    private readonly q1: number;
    private readonly q2: number;
    private readonly input0: number;
    private readonly input1: number;
    private readonly feedback1: number;
    private readonly feedback2: number;

    private readonly mnemonicValue: string;
    private readonly descriptionValue: string;
    private readonly mnemonicRms: string;
    private readonly descriptionRms: string;
    private readonly mnemonicNegativeRms: string;
    private readonly descriptionNegativeRms: string;
    private readonly mnemonicBand: string;
    private readonly descriptionBand: string;

    private readonly barComponentFunc: (bar: Bar) => number;
    private readonly quoteComponentFunc: (quote: Quote) => number;
    private readonly tradeComponentFunc: (trade: Trade) => number;

    private count = 0;
    private price1 = 0.0;
    private pb1 = 0.0;
    private pb2 = 0.0;
    private readonly rmsRing: Float64Array;
    private ringHead = 0;
    private lastOutput: PassbandOutput = unavailableOutput();

    public static default(): SuperPassbandFilter {
        return new SuperPassbandFilter(defaultParams());
    }

    public static fromParams(params?: SuperPassbandFilterParams): SuperPassbandFilter {
        return new SuperPassbandFilter(params);
    }

    public constructor(params?: SuperPassbandFilterParams) {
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

        const period1 = validatePeriod(params?.period1 ?? DEFAULT_PERIOD1, 'period1');
        const period2 = validatePeriod(params?.period2 ?? DEFAULT_PERIOD2, 'period2');
        const rmsWindow = validateRmsWindow(params?.rmsWindow ?? DEFAULT_RMS_WINDOW);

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

        const a1 = HEURISTIC_ALPHA_FACTOR / period1;
        const a2 = HEURISTIC_ALPHA_FACTOR / period2;
        const q1 = 1.0 - a1;
        const q2 = 1.0 - a2;

        this.parameters = { period1, period2, rmsWindow };
        this.primeCount = Math.max(2, rmsWindow);
        this.q1 = q1;
        this.q2 = q2;
        this.input0 = a1 - a2;
        this.input1 = a2 * q1 - a1 * q2;
        this.feedback1 = q1 + q2;
        this.feedback2 = q1 * q2;
        this.rmsRing = new Float64Array(rmsWindow);

        this.barComponentFunc = barComponentValue(barComp);
        this.quoteComponentFunc = quoteComponentValue(quoteComp);
        this.tradeComponentFunc = tradeComponentValue(tradeComp);

        const resolvedParams: SuperPassbandFilterParams = {
            period1,
            period2,
            rmsWindow,
            barComponent: barComp,
            quoteComponent: quoteComp,
            tradeComponent: tradeComp,
        };
        this.mnemonicValue = superPassbandFilterMnemonic(resolvedParams);
        this.descriptionValue = `Super Passband Filter ${this.mnemonicValue}`;
        this.mnemonicRms = superPassbandFilterRmsMnemonic(resolvedParams);
        this.descriptionRms = `Super Passband Filter RMS ${this.mnemonicRms}`;
        this.mnemonicNegativeRms = superPassbandFilterNegativeRmsMnemonic(resolvedParams);
        this.descriptionNegativeRms = `Super Passband Filter negative RMS ${this.mnemonicNegativeRms}`;
        this.mnemonicBand = superPassbandFilterBandMnemonic(resolvedParams);
        this.descriptionBand = `Super Passband Filter band ${this.mnemonicBand}`;

        this.reset();
    }

    public get period1(): number {
        return this.parameters.period1;
    }

    public get period2(): number {
        return this.parameters.period2;
    }

    public get rmsWindow(): number {
        return this.parameters.rmsWindow;
    }

    public get passbandWarmupBars(): number {
        return 1;
    }

    public get rmsWarmupBars(): number {
        return Math.max(1, this.parameters.rmsWindow - 1);
    }

    public get warmupBars(): number {
        return this.rmsWarmupBars;
    }

    public get samplesSeen(): number {
        return this.count;
    }

    public get passband(): number {
        return this.lastOutput.passband;
    }

    public get rms(): number {
        return this.lastOutput.rms;
    }

    public get negativeRms(): number {
        return this.lastOutput.negativeRms;
    }

    public get output(): PassbandOutput {
        return this.lastOutput;
    }

    public get state(): SuperPassbandFilterState {
        return {
            acceptedSamples: this.count,
            price1: this.price1,
            pb1: this.pb1,
            pb2: this.pb2,
        };
    }

    public reset(): void {
        this.count = 0;
        this.price1 = 0.0;
        this.pb1 = 0.0;
        this.pb2 = 0.0;
        this.rmsRing.fill(0.0);
        this.ringHead = 0;
        this.lastOutput = unavailableOutput();
    }

    public isPassbandPrimed(): boolean {
        return this.count >= 2;
    }

    public isPrimed(): boolean {
        return this.count >= this.primeCount;
    }

    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.SuperPassbandFilter,
            this.mnemonicValue,
            this.descriptionValue,
            [
                { mnemonic: this.mnemonicValue, description: this.descriptionValue },
                { mnemonic: this.mnemonicRms, description: this.descriptionRms },
                { mnemonic: this.mnemonicNegativeRms, description: this.descriptionNegativeRms },
                { mnemonic: this.mnemonicBand, description: this.descriptionBand },
            ],
        );
    }

    public update(candidate: number): PassbandOutput {
        const sample = validateSample(candidate);
        if (Number.isNaN(sample)) {
            return unavailableOutput();
        }

        let pb: number;
        if (this.count === 0) {
            pb = 0.0;
        } else {
            pb =
                this.input0 * sample +
                this.input1 * this.price1 +
                this.feedback1 * this.pb1 -
                this.feedback2 * this.pb2;
            if (!Number.isFinite(pb)) {
                throw new Error('passband arithmetic overflowed');
            }
        }

        const prospectiveCount = this.count + 1;
        let rms = Number.NaN;
        if (prospectiveCount >= this.primeCount) {
            let sumSquares = 0.0 + pb * pb;
            let cursor = this.ringHead;
            for (let step = 1; step < this.parameters.rmsWindow; step += 1) {
                cursor = cursor === 0 ? this.parameters.rmsWindow - 1 : cursor - 1;
                const entry = this.rmsRing[cursor];
                sumSquares = sumSquares + entry * entry;
            }
            if (!Number.isFinite(sumSquares)) {
                throw new Error('rms sum of squares overflowed');
            }
            rms = Math.sqrt(sumSquares / this.parameters.rmsWindow);
        }

        this.rmsRing[this.ringHead] = pb;
        this.ringHead = this.ringHead + 1 === this.parameters.rmsWindow ? 0 : this.ringHead + 1;
        this.price1 = sample;
        this.pb2 = this.pb1;
        this.pb1 = pb;
        this.count = prospectiveCount;

        const computed: PassbandOutput = {
            passband: prospectiveCount >= 2 ? pb : Number.NaN,
            rms,
            negativeRms: -rms,
        };
        this.lastOutput = computed;

        return computed;
    }

    private wrapEntity(timestamp: Date, computed: PassbandOutput): IndicatorOutput {
        const s0 = new Scalar();
        s0.time = timestamp;
        s0.value = computed.passband;

        const s1 = new Scalar();
        s1.time = timestamp;
        s1.value = computed.rms;

        const s2 = new Scalar();
        s2.time = timestamp;
        s2.value = computed.negativeRms;

        const band = new Band();
        band.time = timestamp;
        if (Number.isNaN(computed.negativeRms) || Number.isNaN(computed.rms)) {
            band.lower = Number.NaN;
            band.upper = Number.NaN;
        } else {
            band.lower = computed.negativeRms;
            band.upper = computed.rms;
        }

        return [s0, s1, s2, band];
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
