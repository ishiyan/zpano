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
import { AutoTuneFilterOutput } from './output';
import {
    AutoTuneFilterParams,
    DEFAULT_BANDWIDTH,
    DEFAULT_WINDOW,
    Params,
    autoTuneFilterDominantCycleMnemonic,
    autoTuneFilterFiltMnemonic,
    autoTuneFilterMinCorrMnemonic,
    autoTuneFilterMnemonic,
    autoTuneFilterRocMnemonic,
    defaultParams,
    formatNumber,
} from './params';

export {
    AutoTuneFilterOutput,
    AutoTuneFilterParams,
    DEFAULT_BANDWIDTH,
    DEFAULT_WINDOW,
    Params,
    autoTuneFilterDominantCycleMnemonic,
    autoTuneFilterFiltMnemonic,
    autoTuneFilterMinCorrMnemonic,
    autoTuneFilterMnemonic,
    autoTuneFilterRocMnemonic,
    defaultParams,
    formatNumber,
};

const PI = Math.PI;
const BANDPASS_WARMUP_BARS = 3;
const HIGHPASS_WARMUP_BARS = 4;
const MAX_DC_STEP = 2.0;
const MIN_WINDOW = 2;
const MAX_WINDOW = 100_000;

const ALLOWED_KEYS = new Set<string>([
    'window',
    'bandwidth',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

/** Five scalar outputs returned by AutoTuneFilter.update(). */
export interface AutoTuneFilterResult {
    readonly bandpass: number;
    readonly roc: number;
    readonly dominantCycle: number;
    readonly minCorr: number;
    readonly filt: number;
}

/** Immutable snapshot of committed internal AutoTuneFilter state. */
export interface AutoTuneFilterState {
    readonly acceptedSamples: number;
    readonly bandpass: number;
    readonly roc: number;
    readonly dominantCycle: number;
    readonly minCorr: number;
    readonly filt: number;
}

/** Resolved numeric parameters for AutoTuneFilter. */
export interface ResolvedAutoTuneFilterParams {
    readonly window: number;
    readonly bandwidth: number;
}

function validateWindow(candidate: unknown): number {
    if (
        typeof candidate !== 'number' ||
        !Number.isSafeInteger(candidate) ||
        candidate < MIN_WINDOW ||
        candidate > MAX_WINDOW
    ) {
        throw new Error(`window must be an integer in [${MIN_WINDOW}, ${MAX_WINDOW}]`);
    }
    return candidate;
}

function validateBandwidth(candidate: unknown): number {
    if (
        typeof candidate !== 'number' ||
        !Number.isFinite(candidate) ||
        !(candidate > 0.0 && candidate < 0.5) ||
        !(Math.cos(candidate * PI) > 0.0)
    ) {
        throw new Error('bandwidth must be finite with 0 < bandwidth < 0.5');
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

function unavailableResult(): AutoTuneFilterResult {
    return {
        bandpass: Number.NaN,
        roc: Number.NaN,
        dominantCycle: Number.NaN,
        minCorr: Number.NaN,
        filt: Number.NaN,
    };
}

/** Ehlers' May 2026 AutoTune Filter (AUTF) streaming indicator. */
export class AutoTuneFilter implements Indicator {
    private readonly parameters: ResolvedAutoTuneFilterParams;
    private readonly primaryMnemonic: string;
    private readonly primaryDescription: string;
    private readonly mnemonicRoc: string;
    private readonly descriptionRoc: string;
    private readonly mnemonicDC: string;
    private readonly descriptionDC: string;
    private readonly mnemonicMinCorr: string;
    private readonly descriptionMinCorr: string;
    private readonly mnemonicFilt: string;
    private readonly descriptionFilt: string;
    private readonly hpA0: number;
    private readonly hpC1: number;
    private readonly hpC2: number;
    private readonly ringSize: number;
    private readonly primeCount: number;
    private readonly barComponentFunc: (bar: Bar) => number;
    private readonly quoteComponentFunc: (quote: Quote) => number;
    private readonly tradeComponentFunc: (trade: Trade) => number;

    private filtRing: Float64Array = new Float64Array(0);
    private correlations: Float64Array = new Float64Array(0);
    private filtHead = 0;
    private count = 0;
    private priceLagOne = 0.0;
    private priceLagTwo = 0.0;
    private filtLagOne = 0.0;
    private filtLagTwo = 0.0;
    private bpLagOne = 0.0;
    private bpLagTwo = 0.0;
    private dcPrevious = 0.0;
    private lastOutput: AutoTuneFilterResult = unavailableResult();

    public static default(): AutoTuneFilter {
        return new AutoTuneFilter(defaultParams());
    }

    public static fromParams(params?: AutoTuneFilterParams): AutoTuneFilter {
        return new AutoTuneFilter(params);
    }

    public constructor(params?: AutoTuneFilterParams) {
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

        const window = validateWindow(params?.window ?? DEFAULT_WINDOW);
        const bandwidth = validateBandwidth(params?.bandwidth ?? DEFAULT_BANDWIDTH);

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

        const poleQ = Math.exp((-1.414 * PI) / window);
        const hpC1 = 2.0 * poleQ * Math.cos((1.414 * PI) / window);
        const hpC2 = poleQ * poleQ;
        const hpA0 = (1.0 + hpC1 + hpC2) / 4.0;

        this.parameters = { window, bandwidth };
        this.hpA0 = hpA0;
        this.hpC1 = hpC1;
        this.hpC2 = hpC2;
        this.ringSize = 2 * window;
        this.primeCount = Math.max(2 * window, 5);

        const resolvedParams: AutoTuneFilterParams = {
            window,
            bandwidth,
            barComponent: barComp,
            quoteComponent: quoteComp,
            tradeComponent: tradeComp,
        };
        this.primaryMnemonic = autoTuneFilterMnemonic(resolvedParams);
        this.primaryDescription = `AutoTune filter ${this.primaryMnemonic}`;
        this.mnemonicRoc = autoTuneFilterRocMnemonic(resolvedParams);
        this.descriptionRoc = `AutoTune filter ROC ${this.mnemonicRoc}`;
        this.mnemonicDC = autoTuneFilterDominantCycleMnemonic(resolvedParams);
        this.descriptionDC = `AutoTune filter dominant cycle ${this.mnemonicDC}`;
        this.mnemonicMinCorr = autoTuneFilterMinCorrMnemonic(resolvedParams);
        this.descriptionMinCorr = `AutoTune filter minimum correlation ${this.mnemonicMinCorr}`;
        this.mnemonicFilt = autoTuneFilterFiltMnemonic(resolvedParams);
        this.descriptionFilt = `AutoTune filter highpass ${this.mnemonicFilt}`;

        this.barComponentFunc = barComponentValue(barComp);
        this.quoteComponentFunc = quoteComponentValue(quoteComp);
        this.tradeComponentFunc = tradeComponentValue(tradeComp);

        this.reset();
    }

    public get params(): ResolvedAutoTuneFilterParams {
        return { ...this.parameters };
    }

    public get window(): number {
        return this.parameters.window;
    }

    public get bandwidth(): number {
        return this.parameters.bandwidth;
    }

    public get warmupBars(): number {
        return this.primeCount - 1;
    }

    public get samplesSeen(): number {
        return this.count;
    }

    public get bandpass(): number {
        return this.lastOutput.bandpass;
    }

    public get roc(): number {
        return this.lastOutput.roc;
    }

    public get dominantCycle(): number {
        return this.lastOutput.dominantCycle;
    }

    public get minCorr(): number {
        return this.lastOutput.minCorr;
    }

    public get filt(): number {
        return this.lastOutput.filt;
    }

    public get output(): AutoTuneFilterResult {
        return { ...this.lastOutput };
    }

    public get state(): AutoTuneFilterState {
        return {
            acceptedSamples: this.count,
            bandpass: this.lastOutput.bandpass,
            roc: this.lastOutput.roc,
            dominantCycle: this.lastOutput.dominantCycle,
            minCorr: this.lastOutput.minCorr,
            filt: this.lastOutput.filt,
        };
    }

    public reset(): void {
        this.filtRing = new Float64Array(this.ringSize);
        this.correlations = new Float64Array(this.parameters.window + 1);
        this.filtHead = 0;
        this.count = 0;
        this.priceLagOne = 0.0;
        this.priceLagTwo = 0.0;
        this.filtLagOne = 0.0;
        this.filtLagTwo = 0.0;
        this.bpLagOne = 0.0;
        this.bpLagTwo = 0.0;
        this.dcPrevious = 0.0;
        this.lastOutput = unavailableResult();
    }

    public isPrimed(): boolean {
        return this.count >= this.primeCount;
    }

    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.AutoTuneFilter,
            this.primaryMnemonic,
            this.primaryDescription,
            [
                { mnemonic: this.primaryMnemonic, description: this.primaryDescription },
                { mnemonic: this.mnemonicRoc, description: this.descriptionRoc },
                { mnemonic: this.mnemonicDC, description: this.descriptionDC },
                { mnemonic: this.mnemonicMinCorr, description: this.descriptionMinCorr },
                { mnemonic: this.mnemonicFilt, description: this.descriptionFilt },
            ],
        );
    }

    public update(sample: number): AutoTuneFilterResult {
        const validatedSample = validateSample(sample);
        if (Number.isNaN(validatedSample)) {
            return unavailableResult();
        }

        const barIndex = this.count;
        let filtInternal = 0.0;
        let filtOut = Number.NaN;
        if (barIndex >= HIGHPASS_WARMUP_BARS) {
            filtInternal =
                this.hpA0 * (validatedSample - 2.0 * this.priceLagOne + this.priceLagTwo) +
                this.hpC1 * this.filtLagOne -
                this.hpC2 * this.filtLagTwo;
            if (!Number.isFinite(filtInternal)) {
                throw new Error('highpass arithmetic must remain finite');
            }
            filtOut = filtInternal;
        }

        let minCorrOut = Number.NaN;
        let dcOut = Number.NaN;
        let dcNext = this.dcPrevious;

        const windowSize = this.parameters.window;
        const ringSize = this.ringSize;
        const filtHead = this.filtHead;
        const filtRing = this.filtRing;
        const correlations = this.correlations;

        if (barIndex >= 2 * windowSize - 1) {
            for (let lag = 1; lag <= windowSize; lag += 1) {
                let sumX = 0.0;
                let sumY = 0.0;
                let sumXX = 0.0;
                let sumXY = 0.0;
                let sumYY = 0.0;
                for (let sampleOffset = 0; sampleOffset < windowSize; sampleOffset += 1) {
                    const currentFilt =
                        sampleOffset === 0
                            ? filtInternal
                            : filtRing[(filtHead + ringSize - sampleOffset) % ringSize];
                    const laggedOffset = lag + sampleOffset;
                    const laggedFilt =
                        filtRing[(filtHead + ringSize - laggedOffset) % ringSize];
                    sumX += currentFilt;
                    sumY += laggedFilt;
                    sumXX += currentFilt * currentFilt;
                    sumXY += currentFilt * laggedFilt;
                    sumYY += laggedFilt * laggedFilt;
                }
                const denomX = windowSize * sumXX - sumX * sumX;
                const denomY = windowSize * sumYY - sumY * sumY;
                if (denomX > 0.0 && denomY > 0.0) {
                    correlations[lag] =
                        (windowSize * sumXY - sumX * sumY) / Math.sqrt(denomX * denomY);
                } else {
                    correlations[lag] = 0.0;
                }
            }

            let minCorrValue = 1.0;
            let dcRaw = this.dcPrevious;
            for (let lag = 1; lag <= windowSize; lag += 1) {
                if (correlations[lag] < minCorrValue) {
                    minCorrValue = correlations[lag];
                    dcRaw = 2.0 * lag;
                }
            }

            const previousDC = this.dcPrevious;
            if (dcRaw > previousDC + MAX_DC_STEP) {
                dcRaw = previousDC + MAX_DC_STEP;
            }
            if (dcRaw < previousDC - MAX_DC_STEP) {
                dcRaw = previousDC - MAX_DC_STEP;
            }
            dcNext = dcRaw;
            dcOut = dcRaw;
            minCorrOut = minCorrValue;
        }

        let bpOut = Number.NaN;
        if (barIndex >= BANDPASS_WARMUP_BARS && !Number.isNaN(dcOut)) {
            if (dcOut <= 0.0) {
                bpOut = 0.0;
            } else {
                const bpL1 = Math.cos((2.0 * PI) / dcOut);
                const bpG1 = Math.cos((this.parameters.bandwidth * 2.0 * PI) / dcOut);
                if (bpG1 > 0.0) {
                    const radicand = 1.0 / (bpG1 * bpG1) - 1.0;
                    const bpS1 = 1.0 / bpG1 - Math.sqrt(radicand < 0.0 ? 0.0 : radicand);
                    const bpA0 = 0.5 * (1.0 - bpS1);
                    const bpA1 = bpL1 * (1.0 + bpS1);
                    const bpA2 = -bpS1;
                    bpOut =
                        bpA0 * (validatedSample - this.priceLagTwo) +
                        bpA1 * this.bpLagOne +
                        bpA2 * this.bpLagTwo;
                    if (!Number.isFinite(bpOut)) {
                        throw new Error('bandpass arithmetic must remain finite');
                    }
                }
            }
        }

        const bpInternal = Number.isNaN(bpOut) ? 0.0 : bpOut;
        let rocOut = Number.NaN;
        if (barIndex >= 2 && !Number.isNaN(bpOut)) {
            rocOut = bpInternal - this.bpLagTwo;
        }

        filtRing[filtHead] = filtInternal;
        this.filtHead = (filtHead + 1) % ringSize;
        this.priceLagTwo = this.priceLagOne;
        this.priceLagOne = validatedSample;
        this.filtLagTwo = this.filtLagOne;
        this.filtLagOne = filtInternal;
        this.bpLagTwo = this.bpLagOne;
        this.bpLagOne = bpInternal;
        this.dcPrevious = dcNext;
        this.count = barIndex + 1;

        const computed: AutoTuneFilterResult = {
            bandpass: bpOut,
            roc: rocOut,
            dominantCycle: dcOut,
            minCorr: minCorrOut,
            filt: filtOut,
        };
        this.lastOutput = computed;
        return { ...computed };
    }

    private wrapEntity(time: Date, computed: AutoTuneFilterResult): IndicatorOutput {
        const bandpassScalar = new Scalar();
        bandpassScalar.time = time;
        bandpassScalar.value = computed.bandpass;

        const rocScalar = new Scalar();
        rocScalar.time = time;
        rocScalar.value = computed.roc;

        const dcScalar = new Scalar();
        dcScalar.time = time;
        dcScalar.value = computed.dominantCycle;

        const minCorrScalar = new Scalar();
        minCorrScalar.time = time;
        minCorrScalar.value = computed.minCorr;

        const filtScalar = new Scalar();
        filtScalar.time = time;
        filtScalar.value = computed.filt;

        return [bandpassScalar, rocScalar, dcScalar, minCorrScalar, filtScalar];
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
