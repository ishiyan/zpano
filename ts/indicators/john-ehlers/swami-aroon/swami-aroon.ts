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
import { defaultParams, SwamiAroonParams, swamiAroonMnemonic } from './params.js';

const minPeriod = 4;
const maxPeriod = 60;
const allowedParameters = new Set(['minPeriod', 'maxPeriod']);

/** Streams the TradeStation Aroon trend direction over a range of periods. */
export class SwamiAroon implements Indicator {
    private readonly params: Required<SwamiAroonParams>;
    private readonly mnemonic: string;
    private readonly highHistory = new Float64Array(maxPeriod + 1);
    private readonly lowHistory = new Float64Array(maxPeriod + 1);
    private count = 0;
    private highAge = 0;
    private lowAge = 0;

    public constructor(params: SwamiAroonParams = {}) {
        if (params === null || typeof params !== 'object' || Array.isArray(params)) {
            throw new Error('params must be an object');
        }
        for (const key of Object.keys(params)) {
            if (!allowedParameters.has(key)) {
                throw new Error(`unknown SWAARO parameter '${key}'`);
            }
        }
        const defaults = defaultParams();
        const { minPeriod: minimum = defaults.minPeriod, maxPeriod: maximum = defaults.maxPeriod } = params;
        if (!Number.isSafeInteger(minimum) || !Number.isSafeInteger(maximum) ||
            minimum < minPeriod || maximum < minimum || maximum > maxPeriod) {
            throw new Error('require integer periods 4 <= minPeriod <= maxPeriod <= 60');
        }

        this.params = { minPeriod: minimum, maxPeriod: maximum };
        this.mnemonic = swamiAroonMnemonic(this.params);
    }

    /** Returns a copy of the display configuration. */
    public get parameters(): Required<SwamiAroonParams> { return { ...this.params }; }

    /** Returns the number of accepted samples preceding the first column. */
    public get warmupBars(): number { return maxPeriod; }

    /** Returns the number of accepted samples since reset. */
    public get samplesSeen(): number { return this.count; }

    /** Reports whether the full calculation bank has enough history. */
    public isPrimed(): boolean { return this.count > maxPeriod; }

    /** Clears the history and both retained extrema ages. */
    public reset(): void {
        this.highHistory.fill(0);
        this.lowHistory.fill(0);
        this.count = 0;
        this.highAge = 0;
        this.lowAge = 0;
    }

    /** Describes the Aroon heatmap output. */
    public metadata(): IndicatorMetadata {
        const description = `Swami Aroon (SWAARO) ${this.mnemonic}`;
        return buildMetadata(IndicatorIdentifier.SwamiAroon, this.mnemonic, description, [
            { mnemonic: this.mnemonic, description },
        ]);
    }

    /** Consumes a scalar price as the close, high, and low. */
    public update(sample: number, time: Date = new Date(0)): Heatmap {
        return this.updateHlc(sample, sample, sample, time);
    }

    /** Consumes one observation and returns its Aroon heatmap column. */
    public updateHlc(close: number, high: number, low: number, time: Date = new Date(0)): Heatmap {
        const prices = [close, high, low];
        if (prices.some(price => !Number.isFinite(price) && !Number.isNaN(price))) {
            throw new Error('prices must be finite or NaN');
        }

        const { minPeriod: minimum, maxPeriod: maximum } = this.params;
        if (prices.some(Number.isNaN)) {
            return Heatmap.newEmptyHeatmap(time, minimum, maximum, 1);
        }
        if (close < low || close > high) {
            throw new Error('require low <= close <= high');
        }

        this.highHistory.copyWithin(1, 0, maxPeriod);
        this.lowHistory.copyWithin(1, 0, maxPeriod);
        this.highHistory[0] = high;
        this.lowHistory[0] = low;
        this.count++;
        if (!this.isPrimed()) {
            return Heatmap.newEmptyHeatmap(time, minimum, maximum, 1);
        }

        const values: number[] = [];
        for (let period = minPeriod; period <= maxPeriod; period++) {
            // The thresholds restart at the close. The TradeStation ages persist
            // between periods and bars, including periods outside the display range.
            let highest = close;
            let lowest = close;
            for (let lag = 0; lag <= period; lag++) {
                const highValue = this.highHistory[lag];
                const lowValue = this.lowHistory[lag];
                if (highValue > highest) {
                    highest = highValue;
                    this.highAge = lag;
                }
                if (lowValue < lowest) {
                    lowest = lowValue;
                    this.lowAge = lag;
                }
            }
            if (minimum <= period && period <= maximum) {
                values.push(this.highAge > this.lowAge ? 0 : 1);
            }
        }

        return Heatmap.newHeatmap(time, minimum, maximum, 1, Math.min(...values), Math.max(...values), values);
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
