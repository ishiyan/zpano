import { Bar } from '../../../entities/bar';
import { Quote } from '../../../entities/quote';
import { Scalar } from '../../../entities/scalar';
import { Trade } from '../../../entities/trade';
import { buildMetadata } from '../../core/build-metadata';
import { Indicator } from '../../core/indicator';
import { IndicatorIdentifier } from '../../core/indicator-identifier';
import { IndicatorMetadata } from '../../core/indicator-metadata';
import { IndicatorOutput } from '../../core/indicator-output';
import { buildHannKernel } from '../moving-average-difference-hann/moving-average-difference-hann';
import { DirectionalMovementHannParams, defaultParams, directionalMovementHannMnemonic } from './params';

export { DirectionalMovementHannOutput } from './output';
export { DirectionalMovementHannParams, defaultParams, directionalMovementHannMnemonic } from './params';

/** Latest accepted movements, EMA, and DMH. Unavailable values are NaN. */
export interface DirectionalMovementHannState {
    readonly upperMove: number;
    readonly lowerMove: number;
    readonly plusDM: number;
    readonly minusDM: number;
    readonly ema: number;
    readonly dmh: number;
}

const initialState: DirectionalMovementHannState = {
    upperMove: NaN, lowerMove: NaN, plusDM: NaN, minusDM: NaN, ema: 0, dmh: NaN,
};

/** Ehlers' Directional Movement using Hann Windowing (TASC, December 2021). */
export class DirectionalMovementHann implements Indicator {
    public readonly length: number;
    private readonly mnemonic: string;
    private readonly description: string;
    private readonly smoothingFactor: number;
    private readonly retention: number;
    private readonly weights: Float64Array;
    private readonly coefficient: number;
    private readonly emaHistory: Float64Array;
    private hasPrevious = false;
    private previousHigh = 0;
    private previousLow = 0;
    private historyCount = 0;
    private nextIndex = 0;
    private stateSnapshot = initialState;

    public constructor(params: DirectionalMovementHannParams = {}) {
        if (typeof params !== 'object' || params === null || Array.isArray(params) ||
            Object.keys(params).some(key => key !== 'length')) {
            throw new Error('DMH parameters must be an object with an optional length');
        }
        const { length = defaultParams().length } = params;
        if (!Number.isSafeInteger(length) || length < 1) {
            throw new Error('length must be a positive integer');
        }
        this.length = length;
        this.mnemonic = directionalMovementHannMnemonic({ length });
        this.description = `Directional Movement using Hann Windowing (DMH) ${this.mnemonic}`;
        this.smoothingFactor = 1.0 / length;
        this.retention = 1.0 - this.smoothingFactor;
        const kernel = buildHannKernel(length);
        this.weights = kernel.weights;
        this.coefficient = kernel.coefficient;
        this.emaHistory = new Float64Array(length);
    }

    /** Number of leading unavailable outputs on accepted bars. */
    public get warmupBars(): number { return this.length; }

    /** Latest accepted DMH value, or NaN during warmup. */
    public get value(): number { return this.stateSnapshot.dmh; }

    /** Most recent accepted diagnostic snapshot. */
    public get state(): DirectionalMovementHannState { return { ...this.stateSnapshot }; }

    /** Whether a full window of EMA observations exists. */
    public isPrimed(): boolean { return this.historyCount === this.length; }

    /** Restores the zero EMA seed and discards accepted history. */
    public reset(): void {
        this.hasPrevious = false;
        this.previousHigh = 0;
        this.previousLow = 0;
        this.historyCount = 0;
        this.nextIndex = 0;
        this.stateSnapshot = initialState;
    }

    /** Describes the single scalar DMH output. */
    public metadata(): IndicatorMetadata {
        return buildMetadata(IndicatorIdentifier.DirectionalMovementHann, this.mnemonic, this.description,
            [{ mnemonic: this.mnemonic, description: this.description }]);
    }

    /** Consumes a high/low pair, skipping NaN and rejecting invalid arithmetic. */
    public update(high: number, low: number): number {
        if (Number.isNaN(high) || Number.isNaN(low)) {
            return NaN;
        }
        if (!Number.isFinite(high) || !Number.isFinite(low) || high < low) {
            throw new Error('high and low must be finite with high >= low');
        }
        if (!this.hasPrevious) {
            this.previousHigh = high;
            this.previousLow = low;
            this.hasPrevious = true;
            return NaN;
        }

        const upperMove = high - this.previousHigh;
        const lowerMove = this.previousLow - low;
        if (!Number.isFinite(upperMove) || !Number.isFinite(lowerMove)) {
            throw new Error('directional price differences overflowed');
        }
        let plusDM = 0.0;
        let minusDM = 0.0;
        if (upperMove > lowerMove && upperMove > 0.0) {
            plusDM = upperMove;
        } else if (lowerMove > upperMove && lowerMove > 0.0) {
            minusDM = lowerMove;
        }

        const ema = this.smoothingFactor * (plusDM - minusDM) + this.retention * this.stateSnapshot.ema;
        if (!Number.isFinite(ema)) {
            throw new Error('DMH EMA overflowed');
        }

        let dmh = NaN;
        if (this.historyCount >= this.length - 1) {
            // Evaluate the prospective window before replacing its oldest observation.
            let sum = 0.0;
            sum += this.weights[0] * ema;
            let index = this.nextIndex;
            for (let i = 1; i < this.length; i++) {
                if (index === 0) {
                    index = this.length;
                }
                index--;
                sum += this.weights[i] * this.emaHistory[index];
            }
            if (!Number.isFinite(sum)) {
                throw new Error('DMH Hann weighted sum overflowed');
            }
            dmh = this.coefficient !== 0.0 ? sum / this.coefficient : 0.0;
            if (!Number.isFinite(dmh)) {
                throw new Error('DMH output overflowed');
            }
        }

        this.emaHistory[this.nextIndex] = ema;
        this.nextIndex = (this.nextIndex + 1) % this.length;
        this.historyCount = Math.min(this.historyCount + 1, this.length);
        this.previousHigh = high;
        this.previousLow = low;
        this.stateSnapshot = { upperMove, lowerMove, plusDM, minusDM, ema, dmh };
        return dmh;
    }

    public updateBar(sample: Bar): IndicatorOutput {
        return this.updateEntity(sample.time, sample.high, sample.low);
    }

    public updateQuote(sample: Quote): IndicatorOutput {
        return this.updateEntity(sample.time, sample.askPrice, sample.bidPrice);
    }

    public updateScalar(sample: Scalar): IndicatorOutput {
        return this.updateEntity(sample.time, sample.value, sample.value);
    }

    public updateTrade(sample: Trade): IndicatorOutput {
        return this.updateEntity(sample.time, sample.price, sample.price);
    }

    private updateEntity(time: Date, high: number, low: number): IndicatorOutput {
        return [new Scalar({ time, value: this.update(high, low) })];
    }
}
