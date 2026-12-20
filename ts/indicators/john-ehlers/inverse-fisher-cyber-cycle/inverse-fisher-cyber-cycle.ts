import { BarComponent } from '../../../entities/bar-component.js';
import { QuoteComponent } from '../../../entities/quote-component.js';
import { TradeComponent } from '../../../entities/trade-component.js';
import { buildMetadata } from '../../core/build-metadata.js';
import { IndicatorIdentifier } from '../../core/indicator-identifier.js';
import { type IndicatorMetadata } from '../../core/indicator-metadata.js';
import { LineIndicator } from '../../core/line-indicator.js';
import { type InverseFisherCyberCycleParams, defaultParams, inverseFisherCyberCycleMnemonic } from './params.js';

export { type InverseFisherCyberCycleParams, defaultParams, inverseFisherCyberCycleMnemonic };
export { InverseFisherCyberCycleOutput } from './output.js';

const startupBars = 6;
const allowedParameters = new Set(['alpha', 'barComponent', 'quoteComponent', 'tradeComponent']);

/** Implements the Cyber Cycle oscillator from John Ehlers' May 2004 article The Inverse Fisher Transform. */
export class InverseFisherCyberCycle extends LineIndicator {
    private readonly feedforward: number;
    private readonly feedback1: number;
    private readonly feedback2: number;
    private price1 = 0;
    private price2 = 0;
    private price3 = 0;
    private smooth1 = 0;
    private smooth2 = 0;
    private cycle1 = 0;
    private cycle2 = 0;
    private startupCount = 0;
    private currentValue = NaN;

    /** Creates IFCC with the supplied parameters and fills omitted fields with defaults. */
    public constructor(params: InverseFisherCyberCycleParams = {}) {
        super();
        if (params === null || typeof params !== 'object' || Array.isArray(params)) {
            throw new Error('params must be an object');
        }
        for (const [key, value] of Object.entries(params)) {
            if (!allowedParameters.has(key) || value === null) {
                throw new Error(`invalid IFCC parameter '${key}'`);
            }
        }
        const { alpha = defaultParams().alpha, barComponent, quoteComponent, tradeComponent } = params;
        if (typeof alpha !== 'number' || !(alpha > 0 && alpha <= 1) || 1 - alpha === 1) {
            throw new Error('alpha must be finite in (0, 1] and produce a pole below one');
        }
        for (const [component, enumeration] of [
            [barComponent, BarComponent], [quoteComponent, QuoteComponent], [tradeComponent, TradeComponent],
        ] as const) {
            if (component !== undefined && (typeof component !== 'number' || enumeration[component] === undefined)) {
                throw new Error('invalid IFCC input component');
            }
        }

        const pole = 1 - alpha;
        const gain = 1 - 0.5 * alpha;
        this.feedforward = gain * gain;
        this.feedback1 = 2 * pole;
        this.feedback2 = pole * pole;
        this.barComponent = barComponent;
        this.quoteComponent = quoteComponent;
        this.tradeComponent = tradeComponent;
        this.mnemonic = inverseFisherCyberCycleMnemonic(params);
        this.description = `Inverse Fisher Cyber Cycle (IFCC) ${this.mnemonic}`;
        this.reset();
    }

    /** Restores zero prehistory and clears the latest value. */
    public reset(): void {
        this.startupCount = 0;
        this.price1 = this.price2 = this.price3 = 0;
        this.smooth1 = this.smooth2 = this.cycle1 = this.cycle2 = 0;
        this.currentValue = NaN;
        this.primed = false;
    }

    /** Returns the number of accepted samples before the first output. */
    public warmupBars(): number {
        return 0;
    }

    /** Returns the latest accepted output, or NaN before priming. */
    public value(): number {
        return this.currentValue;
    }

    /** Describes the scalar oscillator output. */
    public metadata(): IndicatorMetadata {
        return buildMetadata(IndicatorIdentifier.InverseFisherCyberCycle, this.mnemonic, this.description, [
            { mnemonic: this.mnemonic, description: this.description },
        ]);
    }

    /** Consumes one sample, skipping NaN and rejecting invalid arithmetic. */
    public update(price: number): number {
        if (Number.isNaN(price)) {
            return NaN;
        }
        if (!Number.isFinite(price)) {
            throw new Error('sample must be finite or NaN');
        }

        const smooth = (price + 2 * this.price1 + 2 * this.price2 + this.price3) / 6;
        if (!Number.isFinite(smooth)) {
            throw new Error('Cyber Cycle smoother overflowed');
        }
        const startup = this.startupCount < startupBars;
        const cycle = startup
            ? (price - 2 * this.price1 + this.price2) / 4
            : this.feedforward * (smooth - 2 * this.smooth1 + this.smooth2)
                + this.feedback1 * this.cycle1 - this.feedback2 * this.cycle2;
        if (!Number.isFinite(cycle)) {
            throw new Error('Cyber Cycle arithmetic overflowed');
        }

        let value: number;
        if (cycle > 350) {
            value = 1;
        } else if (cycle < -350) {
            value = -1;
        } else {
            const exponential = Math.exp(2 * cycle);
            value = (exponential - 1) / (exponential + 1);
        }

        // Preserve both Smooth and raw Cycle seeds for the first recursive bar.
        this.price3 = this.price2;
        this.price2 = this.price1;
        this.price1 = price;
        this.smooth2 = this.smooth1;
        this.smooth1 = smooth;
        this.cycle2 = this.cycle1;
        this.cycle1 = cycle;
        if (startup) {
            this.startupCount++;
        }
        this.currentValue = value;
        this.primed = true;
        return value;
    }
}
