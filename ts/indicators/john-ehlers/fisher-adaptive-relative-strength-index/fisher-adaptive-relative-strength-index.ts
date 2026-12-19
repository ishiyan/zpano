import { Bar } from '../../../entities/bar.js';
import { BarComponent, DefaultBarComponent, barComponentValue } from '../../../entities/bar-component.js';
import { Quote } from '../../../entities/quote.js';
import { QuoteComponent, DefaultQuoteComponent, quoteComponentValue } from '../../../entities/quote-component.js';
import { Scalar } from '../../../entities/scalar.js';
import { Trade } from '../../../entities/trade.js';
import { TradeComponent, DefaultTradeComponent, tradeComponentValue } from '../../../entities/trade-component.js';
import { buildMetadata } from '../../core/build-metadata.js';
import { Indicator } from '../../core/indicator.js';
import { IndicatorIdentifier } from '../../core/indicator-identifier.js';
import { IndicatorMetadata } from '../../core/indicator-metadata.js';
import { IndicatorOutput } from '../../core/indicator-output.js';
import { FisherOutput } from './output.js';
import {
    defaultParams, FisherAdaptiveRelativeStrengthIndexParams, fisherAdaptiveRelativeStrengthIndexMnemonic,
} from './params.js';

const dftLagStart = 3;
const unavailable: FisherOutput = Object.freeze({ value: NaN, dominantCycle: NaN, lookbackLength: NaN });
const allowedParameters = new Set([
    'minPeriod', 'maxPeriod', 'averagingLength', 'highpassPeriod', 'smoothingPeriod',
    'barComponent', 'quoteComponent', 'tradeComponent',
]);

/** Applies a Fisher transform to Ehlers' roofed, half-cycle adaptive RSI (listings 11-1 and 15-1). */
export class FisherAdaptiveRelativeStrengthIndex implements Indicator {
    private readonly params: ReturnType<typeof defaultParams> & FisherAdaptiveRelativeStrengthIndexParams;
    private readonly required: number;
    private readonly mnemonic: string;
    private readonly barFunc: (sample: Bar) => number;
    private readonly quoteFunc: (sample: Quote) => number;
    private readonly tradeFunc: (sample: Trade) => number;
    private readonly highpass0: number;
    private readonly highpass1: number;
    private readonly highpass2: number;
    private readonly smoother1: number;
    private readonly smoother2: number;
    private readonly smoother3: number;
    private readonly lagSpan: number;
    private readonly cosines: Float64Array;
    private readonly sines: Float64Array;
    private history: Float64Array;
    private nextHistory: Float64Array;
    private correlations: Float64Array;
    private nextCorrelations: Float64Array;
    private power: Float64Array;
    private nextPower: Float64Array;
    private price1 = 0;
    private price2 = 0;
    private high1 = 0;
    private high2 = 0;
    private maximum = 0;
    private dominantCycle: number;
    private ratio = 0;
    private denominator = 0;
    private base1 = 0;
    private base2 = 0;
    private count = 0;
    private lastOutput = unavailable;

    /** Creates FARSI with the supplied parameters and fills omitted fields with defaults. */
    public constructor(params: FisherAdaptiveRelativeStrengthIndexParams = {}) {
        if (params === null || typeof params !== 'object' || Array.isArray(params)) {
            throw new Error('params must be an object');
        }
        for (const [key, value] of Object.entries(params)) {
            if (!allowedParameters.has(key) || value === null) {
                throw new Error(`invalid FARSI parameter '${key}'`);
            }
        }
        const defaults = defaultParams();
        const {
            minPeriod = defaults.minPeriod, maxPeriod = defaults.maxPeriod,
            averagingLength = defaults.averagingLength, highpassPeriod = defaults.highpassPeriod,
            smoothingPeriod = defaults.smoothingPeriod, barComponent, quoteComponent, tradeComponent,
        } = params;
        if (!Number.isSafeInteger(minPeriod) || !Number.isSafeInteger(maxPeriod) || minPeriod < 6 || maxPeriod < minPeriod) {
            throw new Error('require integer bounds maxPeriod >= minPeriod >= 6');
        }
        if (!Number.isSafeInteger(averagingLength) || averagingLength < 0 || averagingLength === 1) {
            throw new Error('averagingLength must be zero or an integer >= 2');
        }
        if (!Number.isFinite(highpassPeriod) || highpassPeriod < 5) {
            throw new Error('highpassPeriod must be finite and >= 5');
        }
        if (!Number.isFinite(smoothingPeriod) || smoothingPeriod < 2) {
            throw new Error('smoothingPeriod must be finite and >= 2');
        }
        for (const [component, enumeration] of [
            [barComponent, BarComponent], [quoteComponent, QuoteComponent], [tradeComponent, TradeComponent],
        ] as const) {
            if (component !== undefined && (typeof component !== 'number' || enumeration[component] === undefined)) {
                throw new Error('invalid FARSI input component');
            }
        }

        const highpassAngle = (2 * Math.PI) / (Math.SQRT2 * highpassPeriod);
        const cosine = Math.cos(highpassAngle);
        const alpha = (cosine + Math.sin(highpassAngle) - 1) / cosine;
        const pole = 1 - alpha;
        const smoothingAngle = (Math.SQRT2 * Math.PI) / smoothingPeriod;
        const decay = Math.exp(-smoothingAngle);
        this.highpass0 = (1 - alpha / 2) * (1 - alpha / 2);
        this.highpass1 = 2 * pole;
        this.highpass2 = pole * pole;
        this.smoother2 = 2 * decay * Math.cos(smoothingAngle);
        this.smoother3 = -decay * decay;
        this.smoother1 = 1 - this.smoother2 - this.smoother3;
        if (!(pole > 0 && pole < 1 && decay > 0 && decay < 1 && this.smoother1 > 0)) {
            throw new Error('filter periods must yield stable coefficients');
        }

        this.required = Math.max(maxPeriod + (averagingLength || maxPeriod), Math.floor(maxPeriod / 2) + 2);
        const capacity = Math.max(this.required, maxPeriod + 2);
        const binCount = maxPeriod - minPeriod + 1;
        this.lagSpan = maxPeriod - dftLagStart + 1;
        const coefficientCount = binCount * this.lagSpan;
        if (!Number.isSafeInteger(capacity * 8) || !Number.isSafeInteger(coefficientCount * 8)) {
            throw new Error('FARSI history or periodogram size is too large');
        }
        this.cosines = new Float64Array(coefficientCount);
        this.sines = new Float64Array(coefficientCount);
        for (let i = 0; i < binCount; i++) {
            const period = minPeriod + i;
            for (let j = 0; j < this.lagSpan; j++) {
                const lag = dftLagStart + j;
                const angle = (2 * Math.PI) * lag / period;
                this.cosines[i * this.lagSpan + j] = Math.cos(angle);
                this.sines[i * this.lagSpan + j] = Math.sin(angle);
            }
        }
        this.history = new Float64Array(capacity);
        this.nextHistory = new Float64Array(capacity);
        this.correlations = new Float64Array(maxPeriod + 1);
        this.nextCorrelations = new Float64Array(maxPeriod + 1);
        this.power = new Float64Array(binCount);
        this.nextPower = new Float64Array(binCount);
        this.params = {
            minPeriod, maxPeriod, averagingLength, highpassPeriod, smoothingPeriod,
            barComponent, quoteComponent, tradeComponent,
        };
        this.barFunc = barComponentValue(barComponent ?? DefaultBarComponent);
        this.quoteFunc = quoteComponentValue(quoteComponent ?? DefaultQuoteComponent);
        this.tradeFunc = tradeComponentValue(tradeComponent ?? DefaultTradeComponent);
        this.mnemonic = fisherAdaptiveRelativeStrengthIndexMnemonic(this.params);
        this.dominantCycle = minPeriod;
    }

    /** Returns a copy of the configuration. */
    public parameters(): FisherAdaptiveRelativeStrengthIndexParams { return { ...this.params }; }

    /** Returns the number of accepted observations preceding the first output. */
    public warmupBars(): number { return this.required - 1; }

    /** Returns the number of accepted observations since reset. */
    public samplesSeen(): number { return this.count; }

    /** Reports whether the indicator has received its required history. */
    public isPrimed(): boolean { return this.count >= this.required; }

    /** Returns the most recent accepted output. */
    public output(): FisherOutput { return this.lastOutput; }

    /** Restores the zero prehistory while retaining the configuration. */
    public reset(): void {
        this.history.fill(0);
        this.correlations.fill(0);
        this.power.fill(0);
        this.price1 = this.price2 = this.high1 = this.high2 = 0;
        this.maximum = this.ratio = this.denominator = this.base1 = this.base2 = 0;
        this.dominantCycle = this.params.minPeriod;
        this.count = 0;
        this.lastOutput = unavailable;
    }

    /** Processes one sample and publishes the three outputs together. */
    public update(sample: number): FisherOutput {
        if (Number.isNaN(sample)) {
            return unavailable;
        }
        if (!Number.isFinite(sample)) {
            throw new Error('sample must be finite or NaN');
        }
        const high = this.highpass0 * (sample - 2 * this.price1 + this.price2)
            + this.highpass1 * this.high1 - this.highpass2 * this.high2;
        const filtered = this.smoother1 * (high + this.high1) / 2
            + this.smoother2 * this.history[0] + this.smoother3 * this.history[1];
        if (!Number.isFinite(high) || !Number.isFinite(filtered)) {
            throw new Error('roofing arithmetic overflowed');
        }
        const history = this.nextHistory;
        history[0] = filtered;
        history.set(this.history.subarray(0, -1), 1);

        const [maximum, dominantCycle] = this.estimateCycle(history);
        const lookbackLength = Math.trunc(dominantCycle / 2 - 1) + 1;
        let up = 0, down = 0;
        for (let j = 0; j < lookbackLength; j++) {
            const newer = history[j], older = history[j + 1];
            if (newer > older) {
                up += newer - older;
            } else if (newer < older) {
                down += older - newer;
            }
        }
        const denominator = up + down;
        const ratio = denominator !== 0 ? up / denominator : this.ratio;
        let base = this.base1;
        if (denominator !== 0 && this.denominator !== 0) {
            base = this.smoother1 * (ratio + this.ratio) / 2
                + this.smoother2 * this.base1 + this.smoother3 * this.base2;
        }
        let amplified = 1.5 * (2 * (base - 0.5));
        if (![ratio, denominator, base, amplified].every(Number.isFinite)) {
            throw new Error('adaptive RSI arithmetic overflowed');
        }
        amplified = Math.min(0.999, Math.max(-0.999, amplified));
        const value = 0.5 * Math.log((1 + amplified) / (1 - amplified));
        if (!Number.isFinite(value)) {
            throw new Error('Fisher transform arithmetic overflowed');
        }

        // Scratch buffers become visible only after every stage succeeds.
        this.nextHistory = this.history;
        this.history = history;
        [this.correlations, this.nextCorrelations] = [this.nextCorrelations, this.correlations];
        [this.power, this.nextPower] = [this.nextPower, this.power];
        this.price2 = this.price1;
        this.price1 = sample;
        this.high2 = this.high1;
        this.high1 = high;
        this.maximum = maximum;
        this.dominantCycle = dominantCycle;
        this.ratio = ratio;
        this.denominator = denominator;
        this.base2 = this.base1;
        this.base1 = base;
        this.count++;
        if (this.isPrimed()) {
            this.lastOutput = Object.freeze({ value, dominantCycle, lookbackLength });
        }
        return this.lastOutput;
    }

    private estimateCycle(history: Float64Array): [number, number] {
        const correlations = this.nextCorrelations;
        for (let lag = 0; lag < correlations.length; lag++) {
            const length = this.params.averagingLength || lag;
            let sx = 0, sy = 0, sxx = 0, sxy = 0, syy = 0;
            for (let j = 0; j < length; j++) {
                const x = history[j], y = history[lag + j];
                sx += x;
                sy += y;
                sxx += x * x;
                sxy += x * y;
                syy += y * y;
            }
            const denominator = (length * sxx - sx * sx) * (length * syy - sy * sy);
            if (!Number.isFinite(sx) || !Number.isFinite(sy) || !Number.isFinite(sxx)
                || !Number.isFinite(sxy) || !Number.isFinite(syy) || !Number.isFinite(denominator)) {
                throw new Error('Pearson arithmetic overflowed');
            }
            const correlation = denominator > 0
                ? (length * sxy - sx * sy) / Math.sqrt(denominator) : this.correlations[lag];
            if (!Number.isFinite(correlation)) {
                throw new Error('Pearson correlation overflowed');
            }
            correlations[lag] = correlation;
        }

        let maximum = 0.991 * this.maximum;
        for (let i = 0; i < this.power.length; i++) {
            let cosinePart = 0, sinePart = 0;
            for (let j = 0; j < this.lagSpan; j++) {
                const correlation = correlations[dftLagStart + j];
                cosinePart += correlation * this.cosines[i * this.lagSpan + j];
                sinePart += correlation * this.sines[i * this.lagSpan + j];
            }
            const squaredSum = cosinePart * cosinePart + sinePart * sinePart;
            const power = 0.2 * squaredSum * squaredSum + 0.8 * this.power[i];
            if (!Number.isFinite(power)) {
                throw new Error('periodogram arithmetic overflowed');
            }
            this.nextPower[i] = power;
            maximum = Math.max(maximum, power);
        }

        let weight = 0, weightedPeriod = 0;
        if (maximum !== 0) {
            for (let i = 0; i < this.nextPower.length; i++) {
                const normalized = this.nextPower[i] / maximum;
                if (normalized >= 0.5) {
                    weightedPeriod += (this.params.minPeriod + i) * normalized;
                    weight += normalized;
                }
            }
        }
        const dominantCycle = weight !== 0 ? weightedPeriod / weight : this.dominantCycle;
        if (!Number.isFinite(dominantCycle)) {
            throw new Error('dominant period arithmetic overflowed');
        }
        return [maximum, Math.min(this.params.maxPeriod, Math.max(this.params.minPeriod, dominantCycle))];
    }

    /** Describes the oscillator and its two adaptive lengths. */
    public metadata(): IndicatorMetadata {
        const description = `Fisher Adaptive Relative Strength Index (FARSI) ${this.mnemonic}`;
        const suffix = this.mnemonic.slice('farsi'.length);
        return buildMetadata(IndicatorIdentifier.FisherAdaptiveRelativeStrengthIndex, this.mnemonic, description, [
            { mnemonic: this.mnemonic, description },
            { mnemonic: `farsi-dc${suffix}`, description: 'Dominant cycle in bars' },
            { mnemonic: `farsi-lb${suffix}`, description: 'RSI lookback length in bars' },
        ]);
    }

    private updateEntity(time: Date, sample: number): IndicatorOutput {
        const { value, dominantCycle, lookbackLength } = this.update(sample);
        return [value, dominantCycle, lookbackLength].map(value => new Scalar({ time, value }));
    }

    public updateScalar(sample: Scalar): IndicatorOutput { return this.updateEntity(sample.time, sample.value); }
    public updateBar(sample: Bar): IndicatorOutput { return this.updateEntity(sample.time, this.barFunc(sample)); }
    public updateQuote(sample: Quote): IndicatorOutput { return this.updateEntity(sample.time, this.quoteFunc(sample)); }
    public updateTrade(sample: Trade): IndicatorOutput { return this.updateEntity(sample.time, this.tradeFunc(sample)); }
}
