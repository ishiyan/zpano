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
import { coefficientCosine } from './coefficients.js';
import { FourierSeriesAnalysisParams, Params, defaultParams, fourierSeriesAnalysisMnemonic } from './params.js';
export { FourierSeriesAnalysisOutput } from './output.js';
export { FourierSeriesAnalysisParams, Params, defaultParams, fourierSeriesAnalysisMnemonic } from './params.js';

const TWO_PI = 2.0 * Math.PI;
const FOUR_PI = 4.0 * Math.PI;
const BANDWIDTH = 0.1;

/** Wave and ROC in price units; unavailable components are NaN. */
export interface FourierSeriesOutput { readonly wave: number; readonly roc: number; }
interface Observation { bandPass: number[]; quadrature: number[]; }

/** Ehlers' Fourier Series Analysis (FSA), TASC June 2019. */
export class FourierSeriesAnalysis implements Indicator {
    public readonly parameters: Readonly<FourierSeriesAnalysisParams>;
    private readonly coefficients: { l: number; decay: number }[];
    private readonly quadratureScale: number;
    private readonly rocScale: number;
    private readonly barFunc: (bar: Bar) => number;
    private readonly quoteFunc: (quote: Quote) => number;
    private readonly tradeFunc: (trade: Trade) => number;
    private readonly mnemonic: string;
    private readonly description: string;
    private readonly history: Observation[];
    private historyIndex = 0;
    private samplesSeen = 0;
    private price1 = 0;
    private price2 = 0;
    private bp1 = [0, 0, 0];
    private bp2 = [0, 0, 0];
    private wave1 = 0;
    private wave2 = 0;
    private lastOutput: FourierSeriesOutput = Object.freeze({ wave: NaN, roc: NaN });

    constructor(params: Params = {}) {
        if (params === null || typeof params !== 'object' || Array.isArray(params)) throw new Error('params must be an object');
        const allowed = new Set(['fundamental', 'barComponent', 'quoteComponent', 'tradeComponent']);
        for (const key of Object.keys(params)) {
            if (!allowed.has(key)) throw new Error(`unsupported parameter: ${key}`);
            if ((params as Record<string, unknown>)[key] === null) throw new Error(`invalid parameter: ${key}`);
        }
        const fundamental = params.fundamental === undefined ? 20 : params.fundamental;
        if (!Number.isSafeInteger(fundamental) || fundamental < 7) throw new Error('fundamental must be an integer of at least 7');
        this.coefficients = [];
        for (let harmonic = 1; harmonic <= 3; harmonic++) {
            const period = fundamental / harmonic;
            const l = coefficientCosine(TWO_PI / period);
            const g = coefficientCosine(BANDWIDTH * TWO_PI / period);
            const decay = 1.0 / g - Math.sqrt(1.0 / (g * g) - 1.0);
            if (!(l > -1 && l < 1 && g > 0 && g < 1 && decay > 0 && decay < 1)) throw new Error('fundamental must yield stable binary64 coefficients');
            this.coefficients.push({ l, decay });
        }
        const barComponent = params.barComponent ?? DefaultBarComponent;
        const quoteComponent = params.quoteComponent ?? DefaultQuoteComponent;
        const tradeComponent = params.tradeComponent ?? DefaultTradeComponent;
        for (const [component, maximum] of [[barComponent, 8], [quoteComponent, 7], [tradeComponent, 1]]) {
            if (!Number.isInteger(component) || component < 0 || component > maximum) throw new Error('invalid input component');
        }
        this.parameters = Object.freeze({ ...params, fundamental });
        this.quadratureScale = fundamental / TWO_PI;
        this.rocScale = fundamental / FOUR_PI;
        this.barFunc = barComponentValue(barComponent);
        this.quoteFunc = quoteComponentValue(quoteComponent);
        this.tradeFunc = tradeComponentValue(tradeComponent);
        this.mnemonic = fourierSeriesAnalysisMnemonic(this.parameters);
        this.description = 'Fourier series analysis (FSA) ' + this.mnemonic;
        this.history = Array.from({ length: fundamental }, () => ({ bandPass: [0, 0, 0], quadrature: [0, 0, 0] }));
    }

    /** Constructs an FSA from validated parameters. */
    public static fromParams(params: Params): FourierSeriesAnalysis { return new FourierSeriesAnalysis(params); }
    /** Constructs an FSA with Ehlers' defaults. */
    public static default(): FourierSeriesAnalysis { return new FourierSeriesAnalysis(defaultParams()); }
    public get fundamental(): number { return this.parameters.fundamental!; }
    public get bandwidth(): number { return BANDWIDTH; }
    public get wave(): number { return this.lastOutput.wave; }
    public get roc(): number { return this.lastOutput.roc; }
    public get output(): FourierSeriesOutput { return this.lastOutput; }
    public isPrimed(): boolean { return this.samplesSeen >= this.fundamental; }

    /** Restores the original seeds and clears accepted history. */
    public reset(): void {
        this.samplesSeen = this.historyIndex = 0;
        this.price1 = this.price2 = this.wave1 = this.wave2 = 0;
        this.bp1 = [0, 0, 0]; this.bp2 = [0, 0, 0];
        this.lastOutput = Object.freeze({ wave: NaN, roc: NaN });
    }

    public metadata(): IndicatorMetadata {
        const rocMnemonic = this.mnemonic.replace('fsa(', 'fsa-roc(');
        return buildMetadata(IndicatorIdentifier.FourierSeriesAnalysis, this.mnemonic, this.description, [
            { mnemonic: this.mnemonic, description: this.description + ' Wave' },
            { mnemonic: rocMnemonic, description: 'Fourier series analysis (FSA) ROC ' + rocMnemonic },
        ]);
    }

    /** Accepts a sample; NaN skips it, and failures leave all state unchanged. */
    public update(sample: number): FourierSeriesOutput {
        if (typeof sample !== 'number') throw new Error('sample must be finite or NaN');
        if (Number.isNaN(sample)) return { wave: NaN, roc: NaN };
        if (!Number.isFinite(sample)) throw new Error('sample must be finite or NaN');
        const sourceBar = this.samplesSeen + 1;
        const difference = sourceBar > 3 ? sample - this.price2 : 0;
        const candidate: Observation = { bandPass: [], quadrature: [] };
        for (let h = 0; h < 3; h++) {
            const { l, decay } = this.coefficients[h];
            const bp = sourceBar > 3 ? 0.5 * (1.0 - decay) * difference + l * (1.0 + decay) * this.bp1[h] - decay * this.bp2[h] : 0;
            const q = sourceBar > 4 ? this.quadratureScale * (bp - this.bp1[h]) : 0;
            candidate.bandPass.push(bp); candidate.quadrature.push(q);
        }
        const powers = [0, 0, 0];
        const count = Math.min(this.samplesSeen, this.fundamental - 1);
        for (let i = 0; i <= count; i++) {
            const old = i === 0 ? candidate : this.history[(this.historyIndex - i + this.fundamental) % this.fundamental];
            for (let h = 0; h < 3; h++) {
                // Preserve (P + BP*BP) + Q*Q, newest to oldest.
                powers[h] = powers[h] + old.bandPass[h] * old.bandPass[h] + old.quadrature[h] * old.quadrature[h];
            }
        }
        let wave = this.wave1;
        if (powers[0] !== 0) wave = candidate.bandPass[0] + Math.sqrt(powers[1] / powers[0]) * candidate.bandPass[1] + Math.sqrt(powers[2] / powers[0]) * candidate.bandPass[2];
        const roc = this.rocScale * (wave - this.wave2);
        if (![difference, ...candidate.bandPass, ...candidate.quadrature, ...powers, wave, roc].every(Number.isFinite)) throw new Error('indicator arithmetic overflowed');
        const output = Object.freeze({ wave: sourceBar >= this.fundamental ? wave : NaN, roc: sourceBar >= this.fundamental + 2 ? roc : NaN });
        this.history[this.historyIndex] = candidate;
        this.historyIndex = (this.historyIndex + 1) % this.fundamental;
        this.price2 = this.price1; this.price1 = sample;
        this.bp2 = this.bp1; this.bp1 = candidate.bandPass;
        this.wave2 = this.wave1; this.wave1 = wave;
        this.samplesSeen = sourceBar; this.lastOutput = output;
        return output;
    }

    public updateScalar(sample: Scalar): IndicatorOutput {
        const computed = this.update(sample.value);
        return [new Scalar({ time: sample.time, value: computed.wave }), new Scalar({ time: sample.time, value: computed.roc })];
    }
    public updateBar(sample: Bar): IndicatorOutput { return this.updateScalar(new Scalar({ time: sample.time, value: this.barFunc(sample) })); }
    public updateQuote(sample: Quote): IndicatorOutput { return this.updateScalar(new Scalar({ time: sample.time, value: this.quoteFunc(sample) })); }
    public updateTrade(sample: Trade): IndicatorOutput { return this.updateScalar(new Scalar({ time: sample.time, value: this.tradeFunc(sample) })); }
}
