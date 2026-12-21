import { BarComponent } from '../../../entities/bar-component.js';
import { QuoteComponent } from '../../../entities/quote-component.js';
import { TradeComponent } from '../../../entities/trade-component.js';
import { buildMetadata } from '../../core/build-metadata.js';
import { IndicatorIdentifier } from '../../core/indicator-identifier.js';
import { type IndicatorMetadata } from '../../core/indicator-metadata.js';
import { LineIndicator } from '../../core/line-indicator.js';
import { type RocketRsiParams, defaultParams, rocketRsiMnemonic } from './params.js';

const ratioLimit = 0.999;
const allowedParameters = new Set(['smoothLength', 'rsiLength', 'barComponent', 'quoteComponent', 'tradeComponent']);

/** Fisher-transforms the centered RSI of SuperSmoother-filtered momentum (TASC, May 2018). */
export class RocketRsi extends LineIndicator {
    public readonly smoothLength: number;
    public readonly rsiLength: number;
    private readonly c1: number;
    private readonly c2: number;
    private readonly c3: number;
    private readonly prices: number[];
    private readonly filteredHistory: number[];
    private priceCount = 0;
    private priceIndex = 0;
    private previousMomentum: number | undefined;
    private previousFiltered = 0;
    private olderFiltered = 0;
    private filteredCount = 0;
    private filteredIndex = 0;
    private ratio = 0;
    private lastOutput = NaN;

    public constructor(params: RocketRsiParams = defaultParams()) {
        super();
        if (params === null || typeof params !== 'object' || Array.isArray(params)) {
            throw new Error('RORSI parameters must be an object');
        }
        for (const [key, value] of Object.entries(params)) {
            if (!allowedParameters.has(key) || value === null) {
                throw new Error('Invalid RORSI parameter: ' + key);
            }
        }
        const defaults = defaultParams();
        const {
            smoothLength = defaults.smoothLength, rsiLength = defaults.rsiLength, barComponent, quoteComponent, tradeComponent,
        } = params;
        if (!Number.isFinite(smoothLength) || smoothLength < 3.0) {
            throw new Error('RORSI smoothing length must be finite and at least 3');
        }
        if (!Number.isInteger(rsiLength) || rsiLength < 1 || rsiLength > 0xffffffff) {
            throw new Error('RORSI RSI length must be a positive integer that fits in an array');
        }

        const angle = Math.SQRT2 * Math.PI / smoothLength;
        const pole = Math.exp(-angle);
        this.c2 = 2.0 * pole * Math.cos(angle);
        this.c3 = -pole * pole;
        this.c1 = 1.0 - this.c2 - this.c3;
        if (!(0.0 < pole && pole < 1.0 && this.c1 > 0.0)) {
            throw new Error('RORSI smoothing length must yield representable stable coefficients');
        }
        for (const [component, enumeration] of [
            [barComponent, BarComponent], [quoteComponent, QuoteComponent], [tradeComponent, TradeComponent],
        ] as const) {
            if (component !== undefined && (typeof component !== 'number' || enumeration[component] === undefined)) {
                throw new Error('Invalid RORSI input component');
            }
        }

        this.smoothLength = smoothLength;
        this.rsiLength = rsiLength;
        this.prices = new Array<number>(rsiLength - 1);
        this.filteredHistory = new Array<number>(rsiLength);
        this.mnemonic = rocketRsiMnemonic(params);
        this.description = 'Rocket RSI (RORSI) ' + this.mnemonic;
        this.barComponent = barComponent;
        this.quoteComponent = quoteComponent;
        this.tradeComponent = tradeComponent;
        this.primed = false;
    }

    /** Returns the number of samples preceding the first available value. */
    public warmupBars(): number { return 2 * this.rsiLength; }

    /** Returns the latest accepted output, or NaN during warmup. */
    public get value(): number { return this.lastOutput; }

    /** Discards accepted history and restores the initial filter and ratio seeds. */
    public reset(): void {
        this.priceCount = 0;
        this.priceIndex = 0;
        this.previousMomentum = undefined;
        this.previousFiltered = 0;
        this.olderFiltered = 0;
        this.filteredCount = 0;
        this.filteredIndex = 0;
        this.ratio = 0;
        this.lastOutput = NaN;
        this.primed = false;
    }

    /** Processes one sample, throwing on invalid input or overflow without changing state. */
    public update(sample: number): number {
        if (!Number.isFinite(sample)) {
            throw new Error('RORSI input must be finite');
        }
        if (this.priceCount < this.prices.length) {
            this.prices[this.priceCount++] = sample;
            return NaN;
        }

        const momentum = this.prices.length > 0 ? sample - this.prices[this.priceIndex] : 0.0;
        if (!Number.isFinite(momentum)) {
            throw new Error('RORSI momentum must be finite');
        }
        let filtered: number | undefined;
        let ratio = this.ratio;
        let result = NaN;
        if (this.previousMomentum !== undefined) {
            const pair = momentum + this.previousMomentum;
            filtered = this.c1 * pair / 2.0 + this.c2 * this.previousFiltered + this.c3 * this.olderFiltered;
            if (!Number.isFinite(pair) || !Number.isFinite(filtered)) {
                throw new Error('RORSI SuperSmoother arithmetic must be finite');
            }
            if (this.filteredCount === this.rsiLength) {
                ratio = this.calculateRatio(filtered);
                result = 0.5 * Math.log((1.0 + ratio) / (1.0 - ratio));
            }
        }

        // Commit the candidate only after all its arithmetic has succeeded.
        if (this.prices.length > 0) {
            this.prices[this.priceIndex] = sample;
            this.priceIndex = (this.priceIndex + 1) % this.prices.length;
        }
        this.previousMomentum = momentum;
        if (filtered !== undefined) {
            this.olderFiltered = this.previousFiltered;
            this.previousFiltered = filtered;
            this.filteredHistory[this.filteredIndex] = filtered;
            this.filteredIndex = (this.filteredIndex + 1) % this.rsiLength;
            this.filteredCount = Math.min(this.filteredCount + 1, this.rsiLength);
        }
        this.ratio = ratio;
        this.lastOutput = result;
        this.primed = !Number.isNaN(result);
        return result;
    }

    private calculateRatio(filtered: number): number {
        // Treat the candidate as newest, then read the stored filter values backwards.
        let index = this.filteredIndex;
        let newer = filtered;
        let gains = 0.0;
        let losses = 0.0;
        for (let i = 0; i < this.rsiLength; i++) {
            index = index === 0 ? this.rsiLength - 1 : index - 1;
            const older = this.filteredHistory[index];
            const difference = newer - older;
            if (!Number.isFinite(difference)) {
                throw new Error('RORSI filtered changes must be finite');
            }
            // Preserve the source's left-associated accumulation.
            if (difference > 0.0) {
                gains = (gains + newer) - older;
            } else if (difference < 0.0) {
                losses = (losses + older) - newer;
            }
            if (!Number.isFinite(gains) || !Number.isFinite(losses)) {
                throw new Error('RORSI gain and loss sums must be finite');
            }
            newer = older;
        }
        const total = gains + losses;
        const numerator = gains - losses;
        if (!Number.isFinite(total) || !Number.isFinite(numerator)) {
            throw new Error('RORSI gain and loss totals must be finite');
        }
        if (total === 0.0) {
            return this.ratio;
        }
        const ratio = numerator / total;
        if (!Number.isFinite(ratio)) {
            throw new Error('RORSI ratio must be finite');
        }
        return Math.max(-ratioLimit, Math.min(ratioLimit, ratio));
    }

    /** Describes the Rocket RSI scalar output. */
    public metadata(): IndicatorMetadata {
        return buildMetadata(IndicatorIdentifier.RocketRsi, this.mnemonic, this.description,
            [{ mnemonic: this.mnemonic, description: this.description }]);
    }
}
