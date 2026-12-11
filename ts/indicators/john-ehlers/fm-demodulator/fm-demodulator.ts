import { Bar } from '../../../entities/bar.js';
import { Quote } from '../../../entities/quote.js';
import { Trade } from '../../../entities/trade.js';
import { Scalar } from '../../../entities/scalar.js';
import { Indicator } from '../../core/indicator.js';
import { IndicatorOutput } from '../../core/indicator-output.js';
import { IndicatorMetadata } from '../../core/indicator-metadata.js';
import { IndicatorIdentifier } from '../../core/indicator-identifier.js';
import { buildMetadata } from '../../core/build-metadata.js';
import { FmDemodulatorParams, fmDemodulatorMnemonic, defaultParams } from './params.js';

export { FmDemodulatorParams, fmDemodulatorMnemonic, defaultParams } from './params.js';
export { FmDemodulatorOutput } from './output.js';

/**
 * FM Demodulator (FMD), John F. Ehlers, TASC May 2021.
 * Hard-limits Close-Open with gain 10, then applies a two-pole recurrence.
 * The first two raw derivatives seed output history; limited derivatives seed
 * separate input history. Work and storage are O(1), with no rounded state.
 */
export class FmDemodulator implements Indicator {
    public readonly period: number;
    public readonly inputMode: 'close_open' | 'close_difference';
    private readonly mnemonic: string;
    private readonly description: string;
    private readonly c1: number;
    private readonly c2: number;
    private readonly c3: number;
    private bars = 0;
    private count = 0;
    private previousClose: number | undefined;
    private limited1 = 0.0;
    private output1 = 0.0;
    private output2 = 0.0;
    private currentValue = Number.NaN;

    public constructor(params: FmDemodulatorParams = defaultParams()) {
        for (const key of Object.keys(params)) {
            if (!['period', 'inputMode'].includes(key)) throw new Error(`unsupported FMD parameter: ${key}`);
        }
        this.period = params.period === undefined ? 30 : params.period;
        this.inputMode = params.inputMode === undefined ? 'close_open' : params.inputMode;
        if (!Number.isSafeInteger(this.period) || this.period < 1) {
            throw new Error('period must be a positive safe integer');
        }
        if (this.inputMode !== 'close_open' && this.inputMode !== 'close_difference') {
            throw new Error('inputMode must be close_open or close_difference');
        }
        const angle = Math.sqrt(2.0) * Math.PI / this.period;
        const a1 = Math.exp(-angle);
        this.c2 = 2.0 * a1 * Math.cos(angle);
        this.c3 = -a1 * a1;
        this.c1 = 1.0 - this.c2 - this.c3;
        if (!(a1 > 0.0 && a1 < 1.0) || !Number.isFinite(this.c1) || this.c1 <= 0.0) {
            throw new Error('period must yield numerically resolvable stable coefficients');
        }
        this.mnemonic = fmDemodulatorMnemonic(this);
        this.description = `FM Demodulator (FMD) ${this.mnemonic}`;
    }

    /** Clears observations while retaining configuration and coefficients. */
    public reset(): void {
        this.bars = 0;
        this.count = 0;
        this.previousClose = undefined;
        this.limited1 = this.output1 = this.output2 = 0.0;
        this.currentValue = Number.NaN;
    }

    /** NaN-prefix length, independent of IIR settling. */
    public get warmupBars(): number { return this.inputMode === 'close_difference' ? 1 : 0; }
    public get samplesSeen(): number { return this.bars; }
    public get value(): number { return this.currentValue; }
    public get output(): number { return this.currentValue; }
    public isPrimed(): boolean { return this.count > 0; }

    public metadata(): IndicatorMetadata {
        return buildMetadata(IndicatorIdentifier.FmDemodulator, this.mnemonic, this.description,
            [{ mnemonic: this.mnemonic, description: this.description }]);
    }

    /** Accepts close/open, or one close in close_difference mode; rejects before committing. */
    public update(close: number, openValue?: number): number {
        if (typeof close !== 'number' || !Number.isFinite(close)) throw new Error('close must be finite');
        let reference = this.previousClose;
        if (this.inputMode === 'close_open') {
            if (typeof openValue !== 'number' || !Number.isFinite(openValue)) {
                throw new Error('one finite open value is required');
            }
            reference = openValue;
        } else if (openValue !== undefined) {
            throw new Error('omit open in close_difference mode');
        }
        if (reference === undefined) {
            this.previousClose = close;
            this.bars += 1;
            this.currentValue = Number.NaN;
            return this.currentValue;
        }
        const derivative = close - reference;
        if (!Number.isFinite(derivative)) throw new Error('bar difference overflowed');
        let limited = 10.0 * derivative;
        if (!Number.isFinite(limited)) throw new Error('limiter multiplication overflowed');
        if (limited > 1.0) limited = 1.0;
        if (limited < -1.0) limited = -1.0;
        const currentBar = this.count + 1;
        let result = derivative;
        if (currentBar >= 3) {
            result = this.c1 * (limited + this.limited1) / 2.0 + this.c2 * this.output1 + this.c3 * this.output2;
            if (!Number.isFinite(result)) throw new Error('SuperSmoother arithmetic overflowed');
        }
        this.limited1 = limited;
        this.output2 = this.output1;
        this.output1 = result;
        this.previousClose = close;
        this.count = currentBar;
        this.bars += 1;
        this.currentValue = result;
        return result;
    }

    private updateEntity(time: Date, close: number, openValue: number): IndicatorOutput {
        const value = this.update(close, this.inputMode === 'close_open' ? openValue : undefined);
        return [new Scalar({ time, value })];
    }

    public updateBar(sample: Bar): IndicatorOutput {
        return this.updateEntity(sample.time, sample.close, sample.open);
    }

    public updateQuote(sample: Quote): IndicatorOutput {
        const close = this.inputMode === 'close_open' ? sample.askPrice : sample.mid();
        return this.updateEntity(sample.time, close, sample.bidPrice);
    }

    public updateScalar(sample: Scalar): IndicatorOutput {
        return this.updateEntity(sample.time, sample.value, sample.value);
    }

    public updateTrade(sample: Trade): IndicatorOutput {
        return this.updateEntity(sample.time, sample.price, sample.price);
    }
}
