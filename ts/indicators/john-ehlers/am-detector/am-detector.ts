import { Bar } from '../../../entities/bar.js';
import { Quote } from '../../../entities/quote.js';
import { Trade } from '../../../entities/trade.js';
import { Scalar } from '../../../entities/scalar.js';
import { Indicator } from '../../core/indicator.js';
import { IndicatorOutput } from '../../core/indicator-output.js';
import { IndicatorMetadata } from '../../core/indicator-metadata.js';
import { IndicatorIdentifier } from '../../core/indicator-identifier.js';
import { buildMetadata } from '../../core/build-metadata.js';
import { AmDetectorParams, amDetectorMnemonic, defaultParams } from './params.js';

export { AmDetectorParams, amDetectorMnemonic, defaultParams } from './params.js';
export { AmDetectorOutput } from './output.js';

/**
 * AM Detector (AMD), John F. Ehlers, TASC May 2021.
 * Rectifies Close-Open, takes a complete-window maximum, then averages complete
 * envelopes newest to oldest. Work and storage are O(envelopeLength+averageLength).
 * No partial windows, fabricated history, or rolling sums are used.
 */
export class AmDetector implements Indicator {
    public readonly envelopeLength: number;
    public readonly averageLength: number;
    public readonly inputMode: 'close_open' | 'close_difference';
    private readonly mnemonic: string;
    private readonly description: string;
    private bars = 0;
    private previousClose: number | undefined;
    private rectified: number[] = [];
    private envelopes: number[] = [];
    private currentValue = Number.NaN;

    public constructor(params: AmDetectorParams = defaultParams()) {
        for (const key of Object.keys(params)) {
            if (!['envelopeLength', 'averageLength', 'inputMode'].includes(key)) {
                throw new Error(`unsupported AMD parameter: ${key}`);
            }
        }
        this.envelopeLength = params.envelopeLength === undefined ? 4 : params.envelopeLength;
        this.averageLength = params.averageLength === undefined ? 8 : params.averageLength;
        this.inputMode = params.inputMode === undefined ? 'close_open' : params.inputMode;
        for (const length of [this.envelopeLength, this.averageLength]) {
            if (!Number.isSafeInteger(length) || length < 1) {
                throw new Error('AMD window lengths must be positive safe integers');
            }
        }
        if (this.inputMode !== 'close_open' && this.inputMode !== 'close_difference') {
            throw new Error('inputMode must be close_open or close_difference');
        }
        if (!Number.isSafeInteger(this.warmupBars)) throw new Error('AMD warmup exceeds the safe integer range');
        this.mnemonic = amDetectorMnemonic(this);
        this.description = `AM Detector (AMD) ${this.mnemonic}`;
    }

    /** Clears observations, retaining configuration. */
    public reset(): void {
        this.bars = 0;
        this.previousClose = undefined;
        this.rectified = [];
        this.envelopes = [];
        this.currentValue = Number.NaN;
    }

    /** NaN prefix length and zero-based first numeric index. */
    public get warmupBars(): number {
        return (this.envelopeLength - 1) + (this.averageLength - 1)
            + (this.inputMode === 'close_difference' ? 1 : 0);
    }

    public get samplesSeen(): number { return this.bars; }
    public get value(): number { return this.currentValue; }
    public get output(): number { return this.currentValue; }
    public isPrimed(): boolean { return this.bars > this.warmupBars; }

    public metadata(): IndicatorMetadata {
        return buildMetadata(IndicatorIdentifier.AmDetector, this.mnemonic, this.description,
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
        const rectified = [Math.abs(derivative), ...this.rectified.slice(0, this.envelopeLength - 1)];
        let envelopes = this.envelopes;
        let result = Number.NaN;
        if (rectified.length === this.envelopeLength) {
            let envelope = rectified[0];
            for (const value of rectified) if (value > envelope) envelope = value;
            envelopes = [envelope, ...this.envelopes.slice(0, this.averageLength - 1)];
            if (envelopes.length === this.averageLength) {
                let sum = 0.0;
                for (const value of envelopes) {
                    sum = sum + value;
                    if (!Number.isFinite(sum)) throw new Error('envelope sum overflowed');
                }
                result = sum / this.averageLength;
            }
        }
        this.rectified = rectified;
        this.envelopes = envelopes;
        this.previousClose = close;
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
