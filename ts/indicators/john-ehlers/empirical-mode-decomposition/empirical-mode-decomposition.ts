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
import { EmpiricalModeDecompositionOutput } from './output';
import {
    EmpiricalModeDecompositionParams,
    Params,
    defaultParams,
    empiricalModeDecompositionAveragePeakMnemonic,
    empiricalModeDecompositionAverageValleyMnemonic,
    empiricalModeDecompositionFractionAveragePeakMnemonic,
    empiricalModeDecompositionFractionAverageValleyMnemonic,
    empiricalModeDecompositionMnemonic,
    formatNumber,
} from './params';

export {
    EmpiricalModeDecompositionOutput,
    EmpiricalModeDecompositionParams,
    Params,
    defaultParams,
    empiricalModeDecompositionAveragePeakMnemonic,
    empiricalModeDecompositionAverageValleyMnemonic,
    empiricalModeDecompositionFractionAveragePeakMnemonic,
    empiricalModeDecompositionFractionAverageValleyMnemonic,
    empiricalModeDecompositionMnemonic,
    formatNumber,
};

const PEAK_AVERAGE_LENGTH = 50;

const ALLOWED_KEYS = new Set<string>([
    'period',
    'delta',
    'fraction',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

export interface DecompositionOutput {
    readonly trend: number;
    readonly averagePeak: number;
    readonly fractionAveragePeak: number;
    readonly averageValley: number;
    readonly fractionAverageValley: number;
}

export interface DecompositionState {
    readonly acceptedSamples: number;
    readonly bandPass: number;
    readonly peak: number;
    readonly valley: number;
}

export interface ResolvedEmpiricalModeDecompositionParams {
    readonly period: number;
    readonly delta: number;
    readonly fraction: number;
}

function unavailableOutput(): DecompositionOutput {
    return {
        trend: Number.NaN,
        averagePeak: Number.NaN,
        fractionAveragePeak: Number.NaN,
        averageValley: Number.NaN,
        fractionAverageValley: Number.NaN,
    };
}

function validatePeriod(value: unknown): number {
    if (typeof value !== 'number' || !Number.isInteger(value) || value < 3) {
        throw new Error('period must be an integer >= 3');
    }
    return value;
}

function validateReal(value: unknown, name: string): number {
    if (typeof value !== 'number' || !Number.isFinite(value)) {
        throw new Error(`${name} must be a finite real number`);
    }
    return value;
}

function validateSample(value: unknown): number {
    if (typeof value !== 'number') {
        throw new Error('input must be a real number; NaN may mark missing data');
    }
    if (!Number.isFinite(value) && !Number.isNaN(value)) {
        throw new Error('input must not be infinite');
    }
    return value;
}

function windowAverage(
    newestValue: number,
    ring: Float64Array,
    head: number,
    length: number,
    prospectiveCount: number,
): number {
    if (prospectiveCount < length) {
        return Number.NaN;
    }
    let total = 0.0;
    total += newestValue;
    let cursor = head;
    for (let step = 1; step < length; step += 1) {
        cursor = cursor === 0 ? length - 1 : cursor - 1;
        total += ring[cursor];
    }
    if (!Number.isFinite(total)) {
        throw new Error('moving-average arithmetic overflowed');
    }
    return total / length;
}

/** Ehlers and Way's Empirical Mode Decomposition (TASC March 2010). */
export class EmpiricalModeDecomposition implements Indicator {
    public readonly parameters: ResolvedEmpiricalModeDecompositionParams;
    private readonly trendLength: number;
    private readonly primeCount: number;
    private readonly alpha: number;
    private readonly gain: number;
    private readonly feedback: number;
    private readonly mnemonicValue: string;
    private readonly descriptionValue: string;
    private readonly mnemonicAveragePeak: string;
    private readonly descriptionAveragePeak: string;
    private readonly mnemonicFractionAveragePeak: string;
    private readonly descriptionFractionAveragePeak: string;
    private readonly mnemonicAverageValley: string;
    private readonly descriptionAverageValley: string;
    private readonly mnemonicFractionAverageValley: string;
    private readonly descriptionFractionAverageValley: string;
    private readonly barComponentFunc: (bar: Bar) => number;
    private readonly quoteComponentFunc: (quote: Quote) => number;
    private readonly tradeComponentFunc: (trade: Trade) => number;

    private count = 0;
    private pricePrevious = 0.0;
    private priceOlder = 0.0;
    private bpPrevious = 0.0;
    private bpOlder = 0.0;
    private peak = 0.0;
    private valley = 0.0;
    private readonly bpRing: Float64Array;
    private bpHead = 0;
    private readonly peakRing: Float64Array;
    private peakHead = 0;
    private readonly valleyRing: Float64Array;
    private valleyHead = 0;
    private lastOutput: DecompositionOutput = unavailableOutput();

    public static default(): EmpiricalModeDecomposition {
        return new EmpiricalModeDecomposition(defaultParams());
    }

    public static fromParams(params?: EmpiricalModeDecompositionParams): EmpiricalModeDecomposition {
        return new EmpiricalModeDecomposition(params);
    }

    public constructor(params?: EmpiricalModeDecompositionParams) {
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

        const period = validatePeriod(params?.period ?? 20);
        const delta = validateReal(params?.delta ?? 0.5, 'delta');
        const fraction = validateReal(params?.fraction ?? 0.1, 'fraction');
        if (!(delta > 0.0 && delta < period / 8.0)) {
            throw new Error('delta must satisfy 0 < delta < period/8');
        }
        if (!(fraction >= 0.0 && fraction <= 1.0)) {
            throw new Error('fraction must satisfy 0 <= fraction <= 1');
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

        const beta = Math.cos((2.0 * Math.PI) / period);
        const gamma = 1.0 / Math.cos((4.0 * Math.PI * delta) / period);
        const alpha = gamma - Math.sqrt(gamma * gamma - 1.0);
        if (!(alpha > 0.0 && alpha < 1.0)) {
            throw new Error('delta must yield a representably stable coefficient');
        }

        this.parameters = { period, delta, fraction };
        this.trendLength = 2 * period;
        this.primeCount = Math.max(this.trendLength, PEAK_AVERAGE_LENGTH);
        this.alpha = alpha;
        this.gain = 0.5 * (1.0 - alpha);
        this.feedback = beta * (1.0 + alpha);
        this.bpRing = new Float64Array(this.trendLength);
        this.peakRing = new Float64Array(PEAK_AVERAGE_LENGTH);
        this.valleyRing = new Float64Array(PEAK_AVERAGE_LENGTH);

        this.barComponentFunc = barComponentValue(barComp);
        this.quoteComponentFunc = quoteComponentValue(quoteComp);
        this.tradeComponentFunc = tradeComponentValue(tradeComp);

        const resolvedParams: EmpiricalModeDecompositionParams = {
            period,
            delta,
            fraction,
            barComponent: barComp,
            quoteComponent: quoteComp,
            tradeComponent: tradeComp,
        };
        this.mnemonicValue = empiricalModeDecompositionMnemonic(resolvedParams);
        this.descriptionValue = `Empirical Mode Decomposition ${this.mnemonicValue}`;
        this.mnemonicAveragePeak = empiricalModeDecompositionAveragePeakMnemonic(resolvedParams);
        this.descriptionAveragePeak = `Empirical Mode Decomposition average peak ${this.mnemonicAveragePeak}`;
        this.mnemonicFractionAveragePeak = empiricalModeDecompositionFractionAveragePeakMnemonic(resolvedParams);
        this.descriptionFractionAveragePeak = `Empirical Mode Decomposition fraction average peak ${this.mnemonicFractionAveragePeak}`;
        this.mnemonicAverageValley = empiricalModeDecompositionAverageValleyMnemonic(resolvedParams);
        this.descriptionAverageValley = `Empirical Mode Decomposition average valley ${this.mnemonicAverageValley}`;
        this.mnemonicFractionAverageValley = empiricalModeDecompositionFractionAverageValleyMnemonic(resolvedParams);
        this.descriptionFractionAverageValley = `Empirical Mode Decomposition fraction average valley ${this.mnemonicFractionAverageValley}`;

        this.reset();
    }

    public get period(): number {
        return this.parameters.period;
    }

    public get delta(): number {
        return this.parameters.delta;
    }

    public get fraction(): number {
        return this.parameters.fraction;
    }

    public get warmupBars(): number {
        return this.primeCount - 1;
    }

    public get samplesSeen(): number {
        return this.count;
    }

    public get trend(): number {
        return this.lastOutput.trend;
    }

    public get averagePeak(): number {
        return this.lastOutput.averagePeak;
    }

    public get fractionAveragePeak(): number {
        return this.lastOutput.fractionAveragePeak;
    }

    public get averageValley(): number {
        return this.lastOutput.averageValley;
    }

    public get fractionAverageValley(): number {
        return this.lastOutput.fractionAverageValley;
    }

    public get output(): DecompositionOutput {
        return {
            trend: this.lastOutput.trend,
            averagePeak: this.lastOutput.averagePeak,
            fractionAveragePeak: this.lastOutput.fractionAveragePeak,
            averageValley: this.lastOutput.averageValley,
            fractionAverageValley: this.lastOutput.fractionAverageValley,
        };
    }

    public get state(): DecompositionState {
        return {
            acceptedSamples: this.count,
            bandPass: this.bpPrevious,
            peak: this.peak,
            valley: this.valley,
        };
    }

    public reset(): void {
        this.count = 0;
        this.pricePrevious = 0.0;
        this.priceOlder = 0.0;
        this.bpPrevious = 0.0;
        this.bpOlder = 0.0;
        this.peak = 0.0;
        this.valley = 0.0;
        this.bpRing.fill(0.0);
        this.bpHead = 0;
        this.peakRing.fill(0.0);
        this.peakHead = 0;
        this.valleyRing.fill(0.0);
        this.valleyHead = 0;
        this.lastOutput = unavailableOutput();
    }

    public isPrimed(): boolean {
        return this.count >= this.primeCount;
    }

    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.EmpiricalModeDecomposition,
            this.mnemonicValue,
            this.descriptionValue,
            [
                { mnemonic: this.mnemonicValue, description: this.descriptionValue },
                { mnemonic: this.mnemonicAveragePeak, description: this.descriptionAveragePeak },
                { mnemonic: this.mnemonicFractionAveragePeak, description: this.descriptionFractionAveragePeak },
                { mnemonic: this.mnemonicAverageValley, description: this.descriptionAverageValley },
                { mnemonic: this.mnemonicFractionAverageValley, description: this.descriptionFractionAverageValley },
            ],
        );
    }

    public update(value: number): DecompositionOutput {
        const sample = validateSample(value);
        if (Number.isNaN(sample)) {
            return unavailableOutput();
        }

        let nextPeak = this.peak;
        let nextValley = this.valley;
        let bandPass: number;
        if (this.count < 2) {
            bandPass = 0.0;
        } else {
            bandPass =
                this.gain * (sample - this.priceOlder) +
                this.feedback * this.bpPrevious -
                this.alpha * this.bpOlder;
            if (!Number.isFinite(bandPass)) {
                throw new Error('bandpass arithmetic overflowed');
            }
            if (this.bpPrevious > bandPass && this.bpPrevious > this.bpOlder) {
                nextPeak = this.bpPrevious;
            }
            if (this.bpPrevious < bandPass && this.bpPrevious < this.bpOlder) {
                nextValley = this.bpPrevious;
            }
        }

        const prospectiveCount = this.count + 1;
        const trend = windowAverage(
            bandPass,
            this.bpRing,
            this.bpHead,
            this.trendLength,
            prospectiveCount,
        );
        const averagePeak = windowAverage(
            nextPeak,
            this.peakRing,
            this.peakHead,
            PEAK_AVERAGE_LENGTH,
            prospectiveCount,
        );
        const averageValley = windowAverage(
            nextValley,
            this.valleyRing,
            this.valleyHead,
            PEAK_AVERAGE_LENGTH,
            prospectiveCount,
        );

        const computed: DecompositionOutput = {
            trend,
            averagePeak,
            fractionAveragePeak: this.parameters.fraction * averagePeak,
            averageValley,
            fractionAverageValley: this.parameters.fraction * averageValley,
        };

        this.priceOlder = this.pricePrevious;
        this.pricePrevious = sample;
        this.bpOlder = this.bpPrevious;
        this.bpPrevious = bandPass;
        this.peak = nextPeak;
        this.valley = nextValley;
        this.bpRing[this.bpHead] = bandPass;
        this.bpHead = this.bpHead + 1 === this.trendLength ? 0 : this.bpHead + 1;
        this.peakRing[this.peakHead] = nextPeak;
        this.peakHead = this.peakHead + 1 === PEAK_AVERAGE_LENGTH ? 0 : this.peakHead + 1;
        this.valleyRing[this.valleyHead] = nextValley;
        this.valleyHead = this.valleyHead + 1 === PEAK_AVERAGE_LENGTH ? 0 : this.valleyHead + 1;
        this.count = prospectiveCount;
        this.lastOutput = computed;
        return {
            trend: computed.trend,
            averagePeak: computed.averagePeak,
            fractionAveragePeak: computed.fractionAveragePeak,
            averageValley: computed.averageValley,
            fractionAverageValley: computed.fractionAverageValley,
        };
    }

    private wrapEntity(time: Date, computed: DecompositionOutput): IndicatorOutput {
        const makeScalar = (scalarValue: number): Scalar => {
            const scalar = new Scalar();
            scalar.time = time;
            scalar.value = scalarValue;
            return scalar;
        };
        return [
            makeScalar(computed.trend),
            makeScalar(computed.averagePeak),
            makeScalar(computed.fractionAveragePeak),
            makeScalar(computed.averageValley),
            makeScalar(computed.fractionAverageValley),
        ];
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
