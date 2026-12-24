import { BarComponent } from '../../../entities/bar-component.js';
import { QuoteComponent } from '../../../entities/quote-component.js';
import { TradeComponent } from '../../../entities/trade-component.js';
import { buildMetadata } from '../../core/build-metadata.js';
import { IndicatorIdentifier } from '../../core/indicator-identifier.js';
import { type IndicatorMetadata } from '../../core/indicator-metadata.js';
import { LineIndicator } from '../../core/line-indicator.js';
import { type ReverseEmaParams, defaultParams, reverseEmaMnemonic } from './params.js';

export { type ReverseEmaParams, defaultParams, reverseEmaMnemonic };
export { ReverseEmaOutput } from './output.js';

const exponents = [1, 2, 4, 8, 16, 32, 64, 128];
const warmupBars = exponents.length;
const allowedParameters = new Set(['alpha', 'barComponent', 'quoteComponent', 'tradeComponent']);

/** Implements the Reverse EMA oscillator from John Ehlers' September 2017 TASC article. */
export class ReverseEma extends LineIndicator {
    private readonly alphaValue: number;
    private readonly complement: number;
    private readonly gains: number[];
    private readonly stages = new Array<number>(warmupBars).fill(0);
    private ema = 0;
    private count = 0;
    private currentValue = NaN;

    /** Creates a Reverse EMA and fills omitted fields with defaults. */
    public constructor(params: ReverseEmaParams = {}) {
        super();
        if (params === null || typeof params !== 'object' || Array.isArray(params)) {
            throw new Error('REEMA parameters must be an object');
        }
        for (const [key, value] of Object.entries(params)) {
            if (!allowedParameters.has(key) || value === null) {
                throw new Error(`invalid REEMA parameter '${key}'`);
            }
        }

        const { alpha = defaultParams().alpha, barComponent, quoteComponent, tradeComponent } = params;
        if (typeof alpha !== 'number' || !(alpha > 0 && alpha <= 1)) {
            throw new Error('alpha must be finite and in (0, 1]');
        }
        for (const [component, enumeration] of [
            [barComponent, BarComponent], [quoteComponent, QuoteComponent], [tradeComponent, TradeComponent],
        ] as const) {
            if (component !== undefined && (typeof component !== 'number' || enumeration[component] === undefined)) {
                throw new Error('invalid REEMA input component');
            }
        }

        this.alphaValue = alpha;
        this.complement = 1 - alpha;
        this.gains = exponents.map(exponent => Math.pow(this.complement, exponent));
        this.barComponent = barComponent;
        this.quoteComponent = quoteComponent;
        this.tradeComponent = tradeComponent;
        this.mnemonic = reverseEmaMnemonic(params);
        this.description = `Reverse EMA (REEMA) ${this.mnemonic}`;
        this.primed = false;
    }

    /** Returns the configured new-sample weight. */
    public get alpha(): number {
        return this.alphaValue;
    }

    /** Returns the number of accepted samples before the first output. */
    public warmupBars(): number {
        return warmupBars;
    }

    /** Returns the latest published value, or NaN before priming. */
    public value(): number {
        return this.currentValue;
    }

    /** Restores zero prehistory and clears the latest value. */
    public reset(): void {
        this.ema = 0;
        this.stages.fill(0);
        this.count = 0;
        this.primed = false;
        this.currentValue = NaN;
    }

    /** Describes the scalar oscillator output. */
    public metadata(): IndicatorMetadata {
        return buildMetadata(IndicatorIdentifier.ReverseEma, this.mnemonic, this.description, [
            { mnemonic: this.mnemonic, description: this.description },
        ]);
    }

    /** Consumes one sample, skipping NaN and rejecting infinities. */
    public update(sample: number): number {
        if (Number.isNaN(sample)) {
            return NaN;
        }
        if (!Number.isFinite(sample)) {
            throw new Error('sample must be finite or NaN');
        }

        const ema = this.alphaValue * sample + this.complement * this.ema;
        let currentInput = ema;
        let previousInput = this.ema;
        // The powers define gains. Every stage reads the preceding stage's one-bar history.
        for (let i = 0; i < this.gains.length; i++) {
            const oldStage = this.stages[i];
            const newStage = this.gains[i] * currentInput + previousInput;
            this.stages[i] = newStage;
            currentInput = newStage;
            previousInput = oldStage;
        }

        this.ema = ema;
        if (this.count <= warmupBars) {
            this.count++;
            this.primed = this.count > warmupBars;
        }
        if (!this.primed) {
            return NaN;
        }

        this.currentValue = ema - this.alphaValue * currentInput;
        return this.currentValue;
    }
}
