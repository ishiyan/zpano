import { type Bar } from '../../../entities/bar.js';
import { BarComponent, DefaultBarComponent, barComponentValue } from '../../../entities/bar-component.js';
import { type Quote } from '../../../entities/quote.js';
import { QuoteComponent, DefaultQuoteComponent, quoteComponentValue } from '../../../entities/quote-component.js';
import { Scalar } from '../../../entities/scalar.js';
import { type Trade } from '../../../entities/trade.js';
import { TradeComponent, DefaultTradeComponent, tradeComponentValue } from '../../../entities/trade-component.js';
import { buildMetadata } from '../../core/build-metadata.js';
import { type Indicator } from '../../core/indicator.js';
import { IndicatorIdentifier } from '../../core/indicator-identifier.js';
import { type IndicatorMetadata } from '../../core/indicator-metadata.js';
import { type IndicatorOutput } from '../../core/indicator-output.js';
import { type AdaptiveSuperSmootherParams, adaptiveSuperSmootherMnemonic, defaultParams } from './params.js';

export { AdaptiveSuperSmootherOutput } from './output.js';
export { type AdaptiveSuperSmootherParams, adaptiveSuperSmootherMnemonic, defaultParams } from './params.js';

/** Adaptive line, fixed-period line, oscillator, and next-sample period. */
export interface AdaptiveSuperSmootherResult {
    readonly ss: number;
    readonly fixedSs: number;
    readonly osc: number;
    readonly period: number;
}

const unavailable: AdaptiveSuperSmootherResult = Object.freeze({
    ss: NaN, fixedSs: NaN, osc: NaN, period: NaN,
});

interface Coefficients {
    a0: number;
    c1: number;
    c2: number;
}

function computeCoefficients(period: number): Coefficients {
    const radius = Math.exp(-1.414 * 3.14159 / period);
    const c1 = radius === 0.0 ? 0.0 :
        2.0 * radius * Math.cos((1.414 * 180.0 / period) * (Math.PI / 180.0));
    const c2 = radius * radius;
    return { a0: ((1.0 - c1) + c2) / 2.0, c1, c2 };
}

class SuperSmoother {
    public constructor(
        private readonly period: number,
        private readonly coefficients = computeCoefficients(period),
        public readonly startupCount = 0,
        private readonly previousInput = 0.0,
        public readonly previousOutput = 0.0,
        private readonly olderOutput = 0.0,
    ) {}

    public advance(sample: number, period: number): SuperSmoother {
        if (this.startupCount < 3) {
            return new SuperSmoother(
                this.period, this.coefficients, this.startupCount + 1, sample, sample, this.previousOutput,
            );
        }

        const coefficients = period === this.period ? this.coefficients : computeCoefficients(period);
        const { a0, c1, c2 } = coefficients;
        const output = (a0 * (sample + this.previousInput) + c1 * this.previousOutput) - c2 * this.olderOutput;
        return new SuperSmoother(period, coefficients, 3, sample, output, this.previousOutput);
    }
}

/** John F. Ehlers' Adaptive SuperSmoother (ADASUS), TASC September 2026. */
export class AdaptiveSuperSmoother implements Indicator {
    public readonly period0: number;
    public readonly rmsLength: number;
    private readonly mnemonic: string;
    private readonly barFunc: (sample: Bar) => number;
    private readonly quoteFunc: (sample: Quote) => number;
    private readonly tradeFunc: (sample: Trade) => number;
    private readonly differences: Float64Array;
    private adaptive: SuperSmoother;
    private fixed: SuperSmoother;
    private nextPeriod: number;
    private normalizedRoc = 0.0;
    private nextSlot = 0;
    private differenceCount = 0;
    private latest: AdaptiveSuperSmootherResult = unavailable;

    public constructor(params: AdaptiveSuperSmootherParams = {}) {
        const defaults = defaultParams();
        const period0 = params.period0 === undefined ? defaults.period0 : params.period0;
        const rmsLength = params.rmsLength === undefined ? defaults.rmsLength : params.rmsLength;
        if (!Number.isFinite(period0) || period0 <= 0.0) {
            throw new Error('period0 must be finite and > 0');
        }
        if (!Number.isSafeInteger(rmsLength) || rmsLength < 1) {
            throw new Error('rmsLength must be an integer >= 1');
        }
        const { barComponent, quoteComponent, tradeComponent } = params;
        if (barComponent !== undefined && (typeof barComponent !== 'number' || BarComponent[barComponent] === undefined)) {
            throw new Error('invalid barComponent');
        }
        if (quoteComponent !== undefined && (typeof quoteComponent !== 'number' || QuoteComponent[quoteComponent] === undefined)) {
            throw new Error('invalid quoteComponent');
        }
        if (tradeComponent !== undefined && (typeof tradeComponent !== 'number' || TradeComponent[tradeComponent] === undefined)) {
            throw new Error('invalid tradeComponent');
        }

        this.period0 = period0;
        this.rmsLength = rmsLength;
        this.mnemonic = adaptiveSuperSmootherMnemonic({ ...params, period0, rmsLength });
        this.barFunc = barComponentValue(barComponent ?? DefaultBarComponent);
        this.quoteFunc = quoteComponentValue(quoteComponent ?? DefaultQuoteComponent);
        this.tradeFunc = tradeComponentValue(tradeComponent ?? DefaultTradeComponent);
        this.differences = new Float64Array(rmsLength);
        this.adaptive = this.fixed = new SuperSmoother(period0);
        this.nextPeriod = period0;
    }

    public get warmupBars(): number { return this.rmsLength; }
    public get lastOutput(): AdaptiveSuperSmootherResult { return { ...this.latest }; }
    public get ssValue(): number { return this.latest.ss; }
    public get fixedSsValue(): number { return this.latest.fixedSs; }
    public get oscValue(): number { return this.latest.osc; }
    public get periodValue(): number { return this.latest.period; }

    public reset(): void {
        this.adaptive = this.fixed = new SuperSmoother(this.period0);
        this.nextPeriod = this.period0;
        this.normalizedRoc = 0.0;
        this.nextSlot = 0;
        this.differenceCount = 0;
        this.latest = unavailable;
    }

    public isPrimed(): boolean {
        return this.differenceCount === this.rmsLength;
    }

    public metadata(): IndicatorMetadata {
        const description = `Adaptive SuperSmoother (ADASUS) ${this.mnemonic}`;
        const suffix = this.mnemonic.slice('adasus'.length);
        return buildMetadata(IndicatorIdentifier.AdaptiveSuperSmoother, this.mnemonic, description, [
            { mnemonic: this.mnemonic, description },
            { mnemonic: `adasus-fixed${suffix}`, description: `Fixed SuperSmoother adasus-fixed${suffix}` },
            { mnemonic: `adasus-osc${suffix}`, description: `Adaptive SuperSmoother oscillator adasus-osc${suffix}` },
            { mnemonic: `adasus-period${suffix}`, description: `Tuned critical period adasus-period${suffix}` },
        ]);
    }

    /** Advance by one sample. A NaN is skipped and returns four NaNs. */
    public update(sample: number): AdaptiveSuperSmootherResult {
        if (Number.isNaN(sample)) return unavailable;
        if (!Number.isFinite(sample)) throw new Error('sample must be finite or NaN');

        const adaptive = this.adaptive.advance(sample, this.nextPeriod);
        const fixed = this.fixed.advance(sample, this.period0);
        const ss = adaptive.previousOutput;
        const fixedSs = fixed.previousOutput;
        if (!Number.isFinite(ss) || !Number.isFinite(fixedSs)) throw new Error('smoother arithmetic overflowed');
        if (this.adaptive.startupCount === 0) {
            this.adaptive = adaptive;
            this.fixed = fixed;
            return unavailable;
        }

        const difference = ss - this.adaptive.previousOutput;
        if (!Number.isFinite(difference)) throw new Error('difference arithmetic overflowed');
        const length = this.rmsLength;
        const differenceCount = Math.min(this.differenceCount + 1, length);

        // Check the candidate first and include the partial window during warmup.
        let sumSquared = 0.0 + difference * difference;
        let index = this.nextSlot;
        for (let i = 1; i < differenceCount; i++) {
            index = (index + length - 1) % length;
            const value = this.differences[index];
            sumSquared += value * value;
        }
        if (!Number.isFinite(sumSquared)) throw new Error('RMS arithmetic overflowed');

        let output = unavailable;
        if (differenceCount === length) {
            const rms = Math.sqrt(sumSquared / length);
            const normalizedRoc = rms === 0.0 ? this.normalizedRoc : Math.min(Math.abs(difference / rms), 2.0);
            const factor = 1.0 - 0.5 * normalizedRoc;
            const period = Math.max((this.period0 * factor) * factor, 2.0);
            const osc = ss - fixedSs;
            if (!Number.isFinite(osc)) throw new Error('oscillator arithmetic overflowed');
            output = { ss, fixedSs, osc, period };
            this.nextPeriod = period;
            this.normalizedRoc = normalizedRoc;
        }

        this.adaptive = adaptive;
        this.fixed = fixed;
        this.differences[this.nextSlot] = difference;
        this.nextSlot = (this.nextSlot + 1) % length;
        this.differenceCount = differenceCount;
        this.latest = output;
        return { ...output };
    }

    private updateEntity(time: Date, sample: number): IndicatorOutput {
        const { ss, fixedSs, osc, period } = this.update(sample);
        return [ss, fixedSs, osc, period].map(value => new Scalar({ time, value }));
    }

    public updateScalar(sample: Scalar): IndicatorOutput {
        return this.updateEntity(sample.time, sample.value);
    }

    public updateBar(sample: Bar): IndicatorOutput {
        return this.updateEntity(sample.time, this.barFunc(sample));
    }

    public updateQuote(sample: Quote): IndicatorOutput {
        return this.updateEntity(sample.time, this.quoteFunc(sample));
    }

    public updateTrade(sample: Trade): IndicatorOutput {
        return this.updateEntity(sample.time, this.tradeFunc(sample));
    }
}
