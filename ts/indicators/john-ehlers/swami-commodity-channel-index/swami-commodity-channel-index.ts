import { Bar } from '../../../entities/bar.js';
import { Quote } from '../../../entities/quote.js';
import { Scalar } from '../../../entities/scalar.js';
import { Trade } from '../../../entities/trade.js';
import { buildMetadata } from '../../core/build-metadata.js';
import { Indicator } from '../../core/indicator.js';
import { IndicatorIdentifier } from '../../core/indicator-identifier.js';
import { IndicatorMetadata } from '../../core/indicator-metadata.js';
import { IndicatorOutput } from '../../core/indicator-output.js';
import { Heatmap } from '../../core/outputs/heatmap.js';
import { defaultParams, SwamiCommodityChannelIndexParams, swamiCommodityChannelIndexMnemonic } from './params.js';

const allowedParameters = new Set(['minPeriod', 'maxPeriod', 'alpha']);

/** Ehlers' TradeStation Swami CCI, with one smoothed CCI per period. */
export class SwamiCommodityChannelIndex implements Indicator {
    private readonly params: Required<SwamiCommodityChannelIndexParams>;
    private readonly mnemonic: string;
    private readonly complement: number;
    private readonly history: Float64Array;
    private colors: Float64Array;
    private nextColors: Float64Array;
    private count = 0;

    public constructor(params: SwamiCommodityChannelIndexParams = {}) {
        if (params === null || typeof params !== 'object' || Array.isArray(params)) {
            throw new Error('params must be an object');
        }
        for (const key of Object.keys(params)) {
            if (!allowedParameters.has(key)) {
                throw new Error(`unknown SWACCI parameter '${key}'`);
            }
        }
        const defaults = defaultParams();
        const { minPeriod = defaults.minPeriod, maxPeriod = defaults.maxPeriod, alpha = defaults.alpha } = params;
        if (!Number.isSafeInteger(minPeriod) || !Number.isSafeInteger(maxPeriod) || minPeriod < 2 || maxPeriod < minPeriod) {
            throw new Error('require integer periods maxPeriod >= minPeriod >= 2');
        }
        if (!Number.isFinite(alpha) || !(alpha > 0 && alpha <= 1)) {
            throw new Error('alpha must be finite and in (0, 1]');
        }

        this.params = { minPeriod, maxPeriod, alpha };
        this.mnemonic = swamiCommodityChannelIndexMnemonic(this.params);
        this.complement = alpha === 0.33 ? 0.67 : 1 - alpha;
        this.history = new Float64Array(maxPeriod);
        this.colors = new Float64Array(maxPeriod - minPeriod + 1);
        this.nextColors = new Float64Array(this.colors.length);
    }

    /** Returns a copy of the configuration. */
    public get parameters(): Required<SwamiCommodityChannelIndexParams> { return { ...this.params }; }

    /** Returns the number of accepted samples preceding the first column. */
    public get warmupBars(): number { return this.params.maxPeriod - 1; }

    /** Returns the number of accepted samples since reset. */
    public get samplesSeen(): number { return this.count; }

    /** Reports whether the entire period bank is available. */
    public isPrimed(): boolean { return this.count >= this.params.maxPeriod; }

    /** Restores the initial history and zero-seeded EMA states. */
    public reset(): void {
        this.count = 0;
        this.history.fill(0);
        this.colors.fill(0);
        this.nextColors.fill(0);
    }

    /** Describes the CCI heatmap output. */
    public metadata(): IndicatorMetadata {
        const description = `Swami Commodity Channel Index (SWACCI) ${this.mnemonic}`;
        return buildMetadata(IndicatorIdentifier.SwamiCommodityChannelIndex, this.mnemonic, description, [
            { mnemonic: this.mnemonic, description },
        ]);
    }

    /** Consumes a scalar price and returns the heatmap column for this sample. */
    public update(sample: number, time: Date = new Date(0)): Heatmap {
        const { minPeriod, maxPeriod, alpha } = this.params;
        if (Number.isNaN(sample)) {
            return Heatmap.newEmptyHeatmap(time, minPeriod, maxPeriod, 1);
        }
        if (!Number.isFinite(sample)) {
            throw new Error('price must be finite or NaN');
        }

        const available = Math.min(this.count + 1, maxPeriod);
        // Stage the EMA states with the new price as the first sample of every window.
        for (let period = minPeriod; period <= available; period++) {
            let total = sample;
            for (let index = 0; index < period - 1; index++) {
                total += this.history[index];
            }
            const average = total / period;
            const distance = sample - average;
            let deviation = Math.abs(distance);
            for (let index = 0; index < period - 1; index++) {
                deviation += Math.abs(this.history[index] - average);
            }
            deviation /= period;
            if (!Number.isFinite(deviation)) {
                throw new Error('SWACCI deviation overflowed');
            }
            const denominator = 0.015 * deviation;
            if (denominator === 0 && deviation !== 0) {
                throw new Error('SWACCI denominator underflowed');
            }
            const cci = deviation !== 0 ? distance / denominator : 0;
            const target = (cci / 100 + 1) / 2;
            const binIndex = period - minPeriod;
            const color = alpha * target + this.complement * this.colors[binIndex];
            if (!Number.isFinite(color)) {
                throw new Error('SWACCI arithmetic overflowed');
            }
            this.nextColors[binIndex] = Math.min(1, Math.max(0, color));
        }

        this.history.copyWithin(1, 0, available - 1);
        this.history[0] = sample;
        [this.colors, this.nextColors] = [this.nextColors, this.colors];
        this.count++;

        if (!this.isPrimed()) {
            return Heatmap.newEmptyHeatmap(time, minPeriod, maxPeriod, 1);
        }
        let valueMin = this.colors[0];
        let valueMax = valueMin;
        for (const value of this.colors) {
            valueMin = Math.min(valueMin, value);
            valueMax = Math.max(valueMax, value);
        }
        return Heatmap.newHeatmap(time, minPeriod, maxPeriod, 1, valueMin, valueMax, Array.from(this.colors));
    }

    /** Consumes a high, low, and close using their typical price. */
    public updateHlc(close: number, high: number, low: number, time: Date = new Date(0)): Heatmap {
        const prices = [close, high, low];
        if (prices.some(price => !Number.isFinite(price) && !Number.isNaN(price))) {
            throw new Error('prices must be finite or NaN');
        }
        if (prices.some(Number.isNaN)) {
            return this.update(NaN, time);
        }
        if (close < low || close > high) {
            throw new Error('require low <= close <= high');
        }
        return this.update((high + low + close) / 3, time);
    }

    public updateScalar(sample: Scalar): IndicatorOutput {
        return [this.update(sample.value, sample.time)];
    }

    public updateBar(sample: Bar): IndicatorOutput {
        return [this.updateHlc(sample.close, sample.high, sample.low, sample.time)];
    }

    public updateQuote(sample: Quote): IndicatorOutput {
        return [this.update(sample.mid(), sample.time)];
    }

    public updateTrade(sample: Trade): IndicatorOutput {
        return [this.update(sample.price, sample.time)];
    }
}
