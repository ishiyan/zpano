import { Bar } from '../../../entities/bar';
import { BarComponent, DefaultBarComponent, barComponentMnemonic, barComponentValue } from '../../../entities/bar-component';
import { Quote } from '../../../entities/quote';
import { DefaultQuoteComponent, QuoteComponent, quoteComponentMnemonic, quoteComponentValue } from '../../../entities/quote-component';
import { Scalar } from '../../../entities/scalar';
import { Trade } from '../../../entities/trade';
import { DefaultTradeComponent, TradeComponent, tradeComponentMnemonic, tradeComponentValue } from '../../../entities/trade-component';
import { buildMetadata } from '../../core/build-metadata';
import { Indicator } from '../../core/indicator';
import { IndicatorIdentifier } from '../../core/indicator-identifier';
import { IndicatorMetadata } from '../../core/indicator-metadata';
import { IndicatorOutput } from '../../core/indicator-output';
import { Heatmap } from '../../core/outputs/heatmap';
import { FilterBankSpectrumOutput } from './output';
import {
    FilterBankSpectrumParams,
    defaultParams,
    filterBankSpectrumCosineMnemonic,
    filterBankSpectrumDominantCycleMnemonic,
    filterBankSpectrumMnemonic,
    filterBankSpectrumSineMnemonic,
} from './params';

export {
    FilterBankSpectrumOutput,
    FilterBankSpectrumParams,
    defaultParams,
    filterBankSpectrumCosineMnemonic,
    filterBankSpectrumDominantCycleMnemonic,
    filterBankSpectrumMnemonic,
    filterBankSpectrumSineMnemonic,
};

const TWO_PI = 2.0 * Math.PI;
const FOUR_PI = 4.0 * Math.PI;
const LOG_TEN = Math.LN10;
const DB_CAP = 20.0;
const CENTROID_DB_LIMIT = 3.0;
const DOMINANT_CYCLE_FLOOR = 8.0;
const DOMINANT_CYCLE_FALLBACK = 20.0;
const INITIAL_DELTA = 0.1;

const ALLOWED_KEYS = new Set<string>([
    'minPeriod',
    'maxPeriod',
    'centroidMinPeriod',
    'highpassPeriod',
    'medianLength',
    'bandwidth',
    'barComponent',
    'quoteComponent',
    'tradeComponent',
]);

export interface SpectrumOutput {
    readonly heatmap: Heatmap;
    readonly dominantCycle: number;
    readonly sine: number;
    readonly cosine: number;
}

export interface SpectrumState {
    readonly highPass: number;
    readonly smoothedHighPass: number;
    readonly delta: number;
    readonly centroid: number;
    readonly tunedPeriod: number;
    readonly sine: number;
    readonly cosine: number;
    readonly amplitudes: readonly number[];
    readonly decibels: readonly number[];
}

export interface ResolvedFilterBankSpectrumParams {
    readonly minPeriod: number;
    readonly maxPeriod: number;
    readonly centroidMinPeriod: number;
    readonly highpassPeriod: number;
    readonly medianLength: number;
    readonly bandwidth: number;
}

function validateIntegerAtLeast(value: unknown, name: string, minimum: number): number {
    if (typeof value !== 'number' || !Number.isInteger(value) || value < minimum) {
        throw new Error(`${name} must be an integer >= ${minimum}`);
    }
    return value;
}

function validateIntegerInRange(
    value: unknown,
    name: string,
    minimum: number,
    maximum: number,
): number {
    if (typeof value !== 'number' || !Number.isInteger(value) || value < minimum || value > maximum) {
        throw new Error(`${name} must be an integer in [${minimum}, ${maximum}]`);
    }
    return value;
}

function validateRealAbove(value: unknown, name: string, lowerExclusive: number): number {
    if (typeof value !== 'number' || !Number.isFinite(value) || value <= lowerExclusive) {
        throw new Error(`${name} must be a finite real > ${lowerExclusive}`);
    }
    return value;
}

function validateBandwidth(value: unknown): number {
    if (typeof value !== 'number' || !Number.isFinite(value) || value <= 0.0 || value > 0.5) {
        throw new Error('bandwidth must be a finite real in (0, 0.5]');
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

function channelAlpha(period: number, delta: number): number {
    const cosineTerm = Math.cos((FOUR_PI * delta) / period);
    if (cosineTerm === 0.0) {
        return Number.NaN;
    }
    const gamma = 1.0 / cosineTerm;
    const radicand = gamma * gamma - 1.0;
    if (radicand < 0.0) {
        return Number.NaN;
    }
    return gamma - Math.sqrt(radicand);
}

/** Ehlers' Filter Bank Spectrum indicator (March 2008 article). */
export class FilterBankSpectrum implements Indicator {
    public readonly parameters: ResolvedFilterBankSpectrumParams;
    private readonly highpassAlpha: number;
    private readonly warmupCount: number;
    private readonly periods: number[];
    private readonly betas: number[];
    private readonly mnemonicValue: string;
    private readonly descriptionValue: string;
    private readonly mnemonicDC: string;
    private readonly descriptionDC: string;
    private readonly mnemonicSine: string;
    private readonly descriptionSine: string;
    private readonly mnemonicCosine: string;
    private readonly descriptionCosine: string;
    private readonly barComponentFunc: (bar: Bar) => number;
    private readonly quoteComponentFunc: (quote: Quote) => number;
    private readonly tradeComponentFunc: (trade: Trade) => number;

    private count = 0;
    private previousPrice = 0.0;
    private highpassHistory: number[] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0];
    private smoothedHighPass = 0.0;
    private oldInphase: number[] = [];
    private olderInphase: number[] = [];
    private oldQuadrature: number[] = [];
    private olderQuadrature: number[] = [];
    private oldReal: number[] = [];
    private olderReal: number[] = [];
    private oldImag: number[] = [];
    private olderImag: number[] = [];
    private amplitudes: number[] = [];
    private decibels: number[] = [];
    private centroid = 0.0;
    private centroidHistory: number[] = [];
    private tunedPeriod = 0.0;
    private delta = INITIAL_DELTA;
    private sine = 0.0;
    private olderSine = 0.0;
    private cosine = 0.0;
    private lastOutput!: SpectrumOutput;

    public static default(): FilterBankSpectrum {
        return new FilterBankSpectrum(defaultParams());
    }

    public static fromParams(params?: FilterBankSpectrumParams): FilterBankSpectrum {
        return new FilterBankSpectrum(params);
    }

    public constructor(params?: FilterBankSpectrumParams) {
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

        const minPeriod = validateIntegerAtLeast(params?.minPeriod ?? 8, 'minPeriod', 8);
        const maxPeriod = validateIntegerAtLeast(params?.maxPeriod ?? 50, 'maxPeriod', minPeriod);
        const centroidMinPeriod = validateIntegerInRange(
            params?.centroidMinPeriod ?? 10,
            'centroidMinPeriod',
            minPeriod,
            maxPeriod,
        );
        const highpassPeriod = validateRealAbove(params?.highpassPeriod ?? 40, 'highpassPeriod', 4.0);
        const medianLength = validateIntegerAtLeast(params?.medianLength ?? 10, 'medianLength', 1);
        const bandwidth = validateBandwidth(params?.bandwidth ?? 0.15);

        const omega = TWO_PI / highpassPeriod;
        const cosineOmega = Math.cos(omega);
        if (cosineOmega === 0.0) {
            throw new Error('highpassPeriod produces singular high-pass coefficient');
        }
        const highpassAlpha = (1.0 - Math.sin(omega)) / cosineOmega;
        if (!Number.isFinite(highpassAlpha)) {
            throw new Error('highpassPeriod produces non-finite high-pass coefficient');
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

        this.parameters = {
            minPeriod,
            maxPeriod,
            centroidMinPeriod,
            highpassPeriod,
            medianLength,
            bandwidth,
        };
        this.highpassAlpha = highpassAlpha;
        this.warmupCount = Math.max(6, medianLength - 1);

        const channelCount = maxPeriod - minPeriod + 1;
        this.periods = [];
        this.betas = [];
        for (let channelIndex = 0; channelIndex < channelCount; channelIndex++) {
            const period = minPeriod + channelIndex;
            this.periods.push(period);
            this.betas.push(Math.cos(TWO_PI / period));
        }

        this.barComponentFunc = barComponentValue(barComp);
        this.quoteComponentFunc = quoteComponentValue(quoteComp);
        this.tradeComponentFunc = tradeComponentValue(tradeComp);

        const resolvedParams: FilterBankSpectrumParams = {
            minPeriod,
            maxPeriod,
            centroidMinPeriod,
            highpassPeriod,
            medianLength,
            bandwidth,
            barComponent: barComp,
            quoteComponent: quoteComp,
            tradeComponent: tradeComp,
        };
        this.mnemonicValue = filterBankSpectrumMnemonic(resolvedParams);
        this.descriptionValue = `Filter bank spectrum ${this.mnemonicValue}`;
        this.mnemonicDC = filterBankSpectrumDominantCycleMnemonic(resolvedParams);
        this.descriptionDC = `Filter bank spectrum dominant cycle ${this.mnemonicDC}`;
        this.mnemonicSine = filterBankSpectrumSineMnemonic(resolvedParams);
        this.descriptionSine = `Filter bank spectrum sine ${this.mnemonicSine}`;
        this.mnemonicCosine = filterBankSpectrumCosineMnemonic(resolvedParams);
        this.descriptionCosine = `Filter bank spectrum cosine ${this.mnemonicCosine}`;

        this.reset();
    }

    public get minPeriod(): number {
        return this.parameters.minPeriod;
    }

    public get maxPeriod(): number {
        return this.parameters.maxPeriod;
    }

    public get warmupBars(): number {
        return this.warmupCount;
    }

    public get samplesSeen(): number {
        return this.count;
    }

    public get state(): SpectrumState {
        return {
            highPass: this.highpassHistory[0],
            smoothedHighPass: this.smoothedHighPass,
            delta: this.delta,
            centroid: this.centroid,
            tunedPeriod: this.tunedPeriod,
            sine: this.sine,
            cosine: this.cosine,
            amplitudes: this.amplitudes.slice(),
            decibels: this.decibels.slice(),
        };
    }

    public get output(): SpectrumOutput {
        return this.lastOutput;
    }

    private unavailableOutput(time: Date): SpectrumOutput {
        return {
            heatmap: Heatmap.newEmptyHeatmap(
                time,
                this.parameters.minPeriod,
                this.parameters.maxPeriod,
                1.0,
            ),
            dominantCycle: Number.NaN,
            sine: Number.NaN,
            cosine: Number.NaN,
        };
    }

    public reset(): void {
        const channelCount = this.periods.length;
        this.count = 0;
        this.previousPrice = 0.0;
        this.highpassHistory = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0];
        this.smoothedHighPass = 0.0;
        this.oldInphase = new Array<number>(channelCount).fill(0.0);
        this.olderInphase = new Array<number>(channelCount).fill(0.0);
        this.oldQuadrature = new Array<number>(channelCount).fill(0.0);
        this.olderQuadrature = new Array<number>(channelCount).fill(0.0);
        this.oldReal = new Array<number>(channelCount).fill(0.0);
        this.olderReal = new Array<number>(channelCount).fill(0.0);
        this.oldImag = new Array<number>(channelCount).fill(0.0);
        this.olderImag = new Array<number>(channelCount).fill(0.0);
        this.amplitudes = new Array<number>(channelCount).fill(0.0);
        this.decibels = new Array<number>(channelCount).fill(0.0);
        this.centroid = 0.0;
        this.centroidHistory = new Array<number>(this.parameters.medianLength).fill(0.0);
        this.tunedPeriod = 0.0;
        this.delta = INITIAL_DELTA;
        this.sine = 0.0;
        this.olderSine = 0.0;
        this.cosine = 0.0;
        this.lastOutput = this.unavailableOutput(new Date(0));
    }

    public isPrimed(): boolean {
        return this.count > this.warmupCount;
    }

    public metadata(): IndicatorMetadata {
        return buildMetadata(
            IndicatorIdentifier.FilterBankSpectrum,
            this.mnemonicValue,
            this.descriptionValue,
            [
                { mnemonic: this.mnemonicValue, description: this.descriptionValue },
                { mnemonic: this.mnemonicDC, description: this.descriptionDC },
                { mnemonic: this.mnemonicSine, description: this.descriptionSine },
                { mnemonic: this.mnemonicCosine, description: this.descriptionCosine },
            ],
        );
    }

    public update(value: number, time: Date = new Date(0)): SpectrumOutput {
        const sample = validateSample(value);
        if (Number.isNaN(sample)) {
            return this.unavailableOutput(time);
        }

        const barNumber = this.count + 1;
        const highPass =
            0.5 * (1.0 + this.highpassAlpha) * (sample - this.previousPrice) +
            this.highpassAlpha * this.highpassHistory[0];
        let smooth =
            (highPass +
                2.0 * this.highpassHistory[0] +
                3.0 * this.highpassHistory[1] +
                3.0 * this.highpassHistory[2] +
                2.0 * this.highpassHistory[3] +
                this.highpassHistory[4]) /
            12.0;
        if (barNumber < 7) {
            smooth = sample - this.previousPrice;
        }
        if (barNumber === 1) {
            smooth = 0.0;
        }
        if (!Number.isFinite(highPass) || !Number.isFinite(smooth)) {
            throw new Error('input causes non-finite filter arithmetic; state was not changed');
        }

        const delta = Math.max(this.parameters.bandwidth, -0.015 * barNumber + 0.5);
        const channelCount = this.periods.length;
        const currentInphase = new Array<number>(channelCount).fill(0.0);
        const currentQuadrature = new Array<number>(channelCount).fill(0.0);
        const realParts = new Array<number>(channelCount).fill(0.0);
        const imagParts = new Array<number>(channelCount).fill(0.0);
        const powers = new Array<number>(channelCount).fill(0.0);
        let maximum = 0.0;

        if (barNumber > 6) {
            for (let channelIndex = 0; channelIndex < channelCount; channelIndex++) {
                const period = this.periods[channelIndex];
                const alpha = channelAlpha(period, delta);
                const beta = this.betas[channelIndex];
                const inphaseValue = smooth;
                const quadratureValue = (period / TWO_PI) * (smooth - this.smoothedHighPass);
                const realValue =
                    0.5 * (1.0 - alpha) * (inphaseValue - this.olderInphase[channelIndex]) +
                    beta * (1.0 + alpha) * this.oldReal[channelIndex] -
                    alpha * this.olderReal[channelIndex];
                const imagValue =
                    0.5 * (1.0 - alpha) * (quadratureValue - this.olderQuadrature[channelIndex]) +
                    beta * (1.0 + alpha) * this.oldImag[channelIndex] -
                    alpha * this.olderImag[channelIndex];
                const powerValue = realValue * realValue + imagValue * imagValue;
                if (
                    !Number.isFinite(quadratureValue) ||
                    !Number.isFinite(realValue) ||
                    !Number.isFinite(imagValue) ||
                    !Number.isFinite(powerValue)
                ) {
                    throw new Error('input causes non-finite filter arithmetic; state was not changed');
                }
                currentInphase[channelIndex] = inphaseValue;
                currentQuadrature[channelIndex] = quadratureValue;
                realParts[channelIndex] = realValue;
                imagParts[channelIndex] = imagValue;
                powers[channelIndex] = powerValue;
                if (channelIndex === 0 || powerValue > maximum) {
                    maximum = powerValue;
                }
            }
        }

        const nextDecibels = this.decibels.slice();
        for (let channelIndex = 0; channelIndex < channelCount; channelIndex++) {
            const powerValue = powers[channelIndex];
            if (maximum !== 0.0 && powerValue / maximum > 0.0) {
                nextDecibels[channelIndex] =
                    (-10.0 * Math.log(0.01 / (1.0 - (0.99 * powerValue) / maximum))) / LOG_TEN;
            }
            if (nextDecibels[channelIndex] > DB_CAP) {
                nextDecibels[channelIndex] = DB_CAP;
            }
            if (!Number.isFinite(nextDecibels[channelIndex])) {
                throw new Error('input causes non-finite filter arithmetic; state was not changed');
            }
        }

        let numerator = 0.0;
        let denominator = 0.0;
        let nextCentroid = this.centroid;
        for (let channelIndex = 0; channelIndex < channelCount; channelIndex++) {
            const period = this.periods[channelIndex];
            if (period >= this.parameters.centroidMinPeriod) {
                if (nextDecibels[channelIndex] <= CENTROID_DB_LIMIT) {
                    const weight = DB_CAP - nextDecibels[channelIndex];
                    numerator += period * weight;
                    denominator += weight;
                }
                if (denominator !== 0.0) {
                    nextCentroid = numerator / denominator;
                }
            }
        }

        const medianLength = this.parameters.medianLength;
        const nextCentroidHistory = new Array<number>(medianLength);
        nextCentroidHistory[0] = nextCentroid;
        for (let historyIndex = 1; historyIndex < medianLength; historyIndex++) {
            nextCentroidHistory[historyIndex] = this.centroidHistory[historyIndex - 1];
        }

        const ordered = nextCentroidHistory.slice().sort((left, right) => left - right);
        const middle = Math.floor(medianLength / 2);
        let dominant =
            medianLength % 2 !== 0
                ? ordered[middle]
                : (ordered[middle - 1] + ordered[middle]) / 2.0;
        if (dominant < DOMINANT_CYCLE_FLOOR) {
            dominant = DOMINANT_CYCLE_FALLBACK;
        }

        const tunedAlpha = channelAlpha(dominant, delta);
        const tunedBeta = Math.cos(TWO_PI / dominant);
        const nextSine =
            0.5 * (1.0 - tunedAlpha) * (smooth - this.smoothedHighPass) +
            tunedBeta * (1.0 + tunedAlpha) * this.sine -
            tunedAlpha * this.olderSine;
        const nextCosine = (dominant / TWO_PI) * (nextSine - this.sine);

        if (
            !Number.isFinite(nextCentroid) ||
            !Number.isFinite(dominant) ||
            !Number.isFinite(nextSine) ||
            !Number.isFinite(nextCosine)
        ) {
            throw new Error('input causes non-finite filter arithmetic; state was not changed');
        }

        this.olderInphase = this.oldInphase;
        this.oldInphase = currentInphase;
        this.olderQuadrature = this.oldQuadrature;
        this.oldQuadrature = currentQuadrature;
        this.olderReal = this.oldReal;
        this.oldReal = realParts;
        this.olderImag = this.oldImag;
        this.oldImag = imagParts;
        this.amplitudes = powers;
        this.decibels = nextDecibels;
        this.highpassHistory = [
            highPass,
            this.highpassHistory[0],
            this.highpassHistory[1],
            this.highpassHistory[2],
            this.highpassHistory[3],
            this.highpassHistory[4],
        ];
        this.smoothedHighPass = smooth;
        this.previousPrice = sample;
        this.centroid = nextCentroid;
        this.centroidHistory = nextCentroidHistory;
        this.tunedPeriod = dominant;
        this.delta = delta;
        this.olderSine = this.sine;
        this.sine = nextSine;
        this.cosine = nextCosine;
        this.count = barNumber;

        if (this.isPrimed()) {
            const clonedValues = nextDecibels.slice();
            let valueMin = clonedValues[0];
            let valueMax = clonedValues[0];
            for (let channelIndex = 1; channelIndex < clonedValues.length; channelIndex++) {
                const channelValue = clonedValues[channelIndex];
                if (channelValue < valueMin) valueMin = channelValue;
                if (channelValue > valueMax) valueMax = channelValue;
            }
            this.lastOutput = {
                heatmap: Heatmap.newHeatmap(
                    time,
                    this.parameters.minPeriod,
                    this.parameters.maxPeriod,
                    1.0,
                    valueMin,
                    valueMax,
                    clonedValues,
                ),
                dominantCycle: dominant,
                sine: nextSine,
                cosine: nextCosine,
            };
        } else {
            this.lastOutput = this.unavailableOutput(time);
        }

        return this.lastOutput;
    }

    private wrapEntity(time: Date, result: SpectrumOutput): IndicatorOutput {
        const dcScalar = new Scalar();
        dcScalar.time = time;
        dcScalar.value = result.dominantCycle;
        const sineScalar = new Scalar();
        sineScalar.time = time;
        sineScalar.value = result.sine;
        const cosineScalar = new Scalar();
        cosineScalar.time = time;
        cosineScalar.value = result.cosine;
        return [result.heatmap, dcScalar, sineScalar, cosineScalar];
    }

    public updateScalar(sample: Scalar): IndicatorOutput {
        return this.wrapEntity(sample.time, this.update(sample.value, sample.time));
    }

    public updateBar(sample: Bar): IndicatorOutput {
        return this.wrapEntity(sample.time, this.update(this.barComponentFunc(sample), sample.time));
    }

    public updateQuote(sample: Quote): IndicatorOutput {
        return this.wrapEntity(sample.time, this.update(this.quoteComponentFunc(sample), sample.time));
    }

    public updateTrade(sample: Trade): IndicatorOutput {
        return this.wrapEntity(sample.time, this.update(this.tradeComponentFunc(sample), sample.time));
    }
}
