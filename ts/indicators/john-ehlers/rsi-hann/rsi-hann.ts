import { BarComponent } from '../../../entities/bar-component.js';
import { QuoteComponent } from '../../../entities/quote-component.js';
import { TradeComponent } from '../../../entities/trade-component.js';
import { buildMetadata } from '../../core/build-metadata.js';
import { IndicatorIdentifier } from '../../core/indicator-identifier.js';
import { IndicatorMetadata } from '../../core/indicator-metadata.js';
import { LineIndicator } from '../../core/line-indicator.js';
import { RsiHannParams, defaultParams, rsiHannMnemonic } from './params.js';

const allowedParameters = new Set(['length', 'barComponent', 'quoteComponent', 'tradeComponent']);

/** Ehlers' RSI with Hann windowing (TASC, January 2022). */
export class RsiHann extends LineIndicator {
    private readonly weights: number[];
    private readonly prices: number[];
    private priceCount = 0;
    private nextIndex = 0;
    private lastOutput = 0.0;

    public constructor(params: RsiHannParams = defaultParams()) {
        super();
        if (params === null || typeof params !== 'object' || Array.isArray(params)) {
            throw new Error('RSIH parameters must be an object');
        }
        for (const [key, value] of Object.entries(params)) {
            if (!allowedParameters.has(key) || value === null) {
                throw new Error(`invalid RSIH parameter: ${key}`);
            }
        }
        const { length = defaultParams().length, barComponent, quoteComponent, tradeComponent } = params;
        if (!Number.isInteger(length) || length < 1 || length >= 0xffffffff) {
            throw new Error('RSIH length must be a positive integer that fits in an array');
        }
        for (const [component, enumeration] of [
            [barComponent, BarComponent], [quoteComponent, QuoteComponent], [tradeComponent, TradeComponent],
        ] as const) {
            if (component !== undefined && (typeof component !== 'number' || enumeration[component] === undefined)) {
                throw new Error('invalid RSIH input component');
            }
        }
        this.mnemonic = rsiHannMnemonic(params);
        this.description = `RSI with Hann windowing (RSIH) ${this.mnemonic}`;
        this.barComponent = barComponent;
        this.quoteComponent = quoteComponent;
        this.tradeComponent = tradeComponent;
        this.primed = false;

        this.prices = new Array<number>(length + 1);
        this.weights = new Array<number>(length);
        for (let i = 0; i < length; i++) {
            const angleDegrees = 360.0 * (i + 1) / (length + 1);
            this.weights[i] = 1.0 - Math.cos(angleDegrees * (Math.PI / 180.0));
        }
    }

    /** Returns the configured number of consecutive differences. */
    public get length(): number { return this.weights.length; }

    /** Returns the number of samples preceding the first available value. */
    public warmupBars(): number { return this.length; }

    /** Returns the latest accepted output, or NaN during warmup. */
    public get value(): number { return this.primed ? this.lastOutput : NaN; }

    /** Discards accepted history and restores the initial ratio of zero. */
    public reset(): void {
        this.priceCount = 0;
        this.nextIndex = 0;
        this.lastOutput = 0.0;
        this.primed = false;
    }

    /** Processes one finite sample, throwing on invalid input or overflow. */
    public update(sample: number): number {
        if (!Number.isFinite(sample)) {
            throw new Error('RSIH input must be finite');
        }
        let index = this.nextIndex === 0 ? this.length : this.nextIndex - 1;
        if (this.priceCount > 0 && !Number.isFinite(sample - this.prices[index])) {
            throw new Error('RSIH price differences must be finite');
        }

        let result = this.lastOutput;
        if (this.priceCount >= this.length) {
            // All earlier differences were checked when their newer price arrived.
            let newer = sample;
            let gains = 0.0;
            let losses = 0.0;
            for (const weight of this.weights) {
                const older = this.prices[index];
                const upChange = newer - older;
                const downChange = older - newer;
                if (upChange > 0.0) {
                    gains += weight * upChange;
                }
                if (downChange > 0.0) {
                    losses += weight * downChange;
                }
                newer = older;
                index = index === 0 ? this.length : index - 1;
            }
            const movement = gains + losses;
            if (!Number.isFinite(movement)) {
                throw new Error('RSIH weighted price-change sums must be finite');
            }
            if (movement !== 0.0) {
                result = (gains - losses) / movement;
            }
        }

        this.prices[this.nextIndex] = sample;
        this.nextIndex = (this.nextIndex + 1) % this.prices.length;
        if (this.priceCount < this.prices.length) {
            this.priceCount++;
        }
        this.lastOutput = result;
        this.primed = this.priceCount === this.prices.length;
        return this.value;
    }

    /** Describes the RSI Hann scalar output. */
    public metadata(): IndicatorMetadata {
        return buildMetadata(IndicatorIdentifier.RsiHann, this.mnemonic, this.description,
            [{ mnemonic: this.mnemonic, description: this.description }]);
    }
}
