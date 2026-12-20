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
import { RsiNetParams, defaultParams, rsiNetMnemonic } from './params.js';

const allowedParameters = new Set(['rsiLength', 'netLength', 'barComponent', 'quoteComponent', 'tradeComponent']);

function previousIndex(index: number, length: number): number {
    return index === 0 ? length - 1 : index - 1;
}

/** Ehlers' RSI with Noise Elimination Technology (TASC, December 2020). */
export class RsiNet implements Indicator {
    private readonly barFunc: (bar: Bar) => number;
    private readonly quoteFunc: (quote: Quote) => number;
    private readonly tradeFunc: (trade: Trade) => number;
    private readonly mnemonic: string;
    private readonly prices: number[] = [];
    private readonly rsiHistory: number[];
    private readonly rsiLengthValue: number;
    private readonly denominator: number;

    private rsiCount = 0;
    private nextPriceIndex = 0;
    private nextRsiIndex = 0;
    private myrsiValue = NaN;
    private netValue = NaN;

    public constructor(params: RsiNetParams = defaultParams()) {
        if (params === null || typeof params !== 'object' || Array.isArray(params)) {
            throw new Error('RSIN parameters must be an object');
        }
        for (const [key, value] of Object.entries(params)) {
            if (!allowedParameters.has(key) || value === null) {
                throw new Error(`invalid RSIN parameter: ${key}`);
            }
        }
        const defaults = defaultParams();
        const { rsiLength = defaults.rsiLength, netLength = defaults.netLength, barComponent, quoteComponent, tradeComponent } = params;
        if (!Number.isInteger(rsiLength) || rsiLength < 1 || rsiLength > 0xffffffff) {
            throw new Error('RSIN RSI length must be a positive integer that fits in an array');
        }
        if (!Number.isInteger(netLength) || netLength < 2 || netLength > 100) {
            throw new Error('RSIN NET length must be an integer from 2 through 100');
        }
        for (const [component, enumeration] of [
            [barComponent, BarComponent], [quoteComponent, QuoteComponent], [tradeComponent, TradeComponent],
        ] as const) {
            if (component !== undefined && (typeof component !== 'number' || enumeration[component] === undefined)) {
                throw new Error('invalid RSIN input component');
            }
        }

        this.barFunc = barComponentValue(barComponent ?? DefaultBarComponent);
        this.quoteFunc = quoteComponentValue(quoteComponent ?? DefaultQuoteComponent);
        this.tradeFunc = tradeComponentValue(tradeComponent ?? DefaultTradeComponent);
        this.mnemonic = rsiNetMnemonic(params);
        this.rsiLengthValue = rsiLength;
        this.rsiHistory = new Array<number>(netLength);
        this.denominator = netLength * (netLength - 1) / 2;
    }

    /** Returns the configured number of consecutive price changes. */
    public get rsiLength(): number { return this.rsiLengthValue; }

    /** Returns the configured number of MyRSI values to rank. */
    public get netLength(): number { return this.rsiHistory.length; }

    /** Returns the number of samples preceding the first MyRSI value. */
    public rsiWarmupBars(): number { return this.rsiLength; }

    /** Returns the number of samples preceding the first NET value. */
    public netWarmupBars(): number { return this.rsiLength + this.netLength - 1; }

    /** Returns the number of samples preceding full priming. */
    public warmupBars(): number { return this.netWarmupBars(); }

    /** Reports whether a complete NET window has been accepted. */
    public isPrimed(): boolean { return this.rsiCount === this.netLength; }

    /** Returns the latest MyRSI value. */
    public get myrsi(): number { return this.myrsiValue; }

    /** Returns the latest NET value. */
    public get net(): number { return this.netValue; }

    /** Discards accepted observations and restores the MyRSI seed. */
    public reset(): void {
        this.prices.length = 0;
        this.rsiCount = 0;
        this.nextPriceIndex = 0;
        this.nextRsiIndex = 0;
        this.myrsiValue = NaN;
        this.netValue = NaN;
    }

    private calculateMyrsi(sample: number): number {
        let gains = 0.0;
        let losses = 0.0;
        let newer = sample;
        let index = this.nextPriceIndex;
        for (let i = 0; i < this.rsiLength; i++) {
            index = previousIndex(index, this.prices.length);
            const older = this.prices[index];
            const difference = newer - older;
            if (!Number.isFinite(difference)) {
                throw new Error('RSIN price differences must be finite');
            }
            // Preserve the source's left association and newest-to-oldest order.
            if (difference > 0.0) {
                gains = (gains + newer) - older;
            } else if (difference < 0.0) {
                losses = (losses + older) - newer;
            }
            newer = older;
        }

        const movement = gains + losses;
        const imbalance = gains - losses;
        if (!Number.isFinite(movement) || !Number.isFinite(imbalance)) {
            throw new Error('RSIN gain/loss arithmetic must be finite');
        }
        if (movement === 0.0) {
            return this.rsiCount === 0 ? 0.0 : this.myrsiValue;
        }
        const result = imbalance / movement;
        if (!Number.isFinite(result)) {
            throw new Error('RSIN MyRSI must be finite');
        }
        return result;
    }

    private calculateNet(myrsi: number): number {
        let numerator = 0;
        let olderIndex = this.nextRsiIndex;
        // The candidate is at lag zero. Subtracting the sign of older minus
        // newer counts rising pairs positively and exact ties as zero.
        for (let i = 1; i < this.netLength; i++) {
            olderIndex = previousIndex(olderIndex, this.netLength);
            const older = this.rsiHistory[olderIndex];
            let newer = myrsi;
            let newerIndex = this.nextRsiIndex;
            for (let j = 0; j < i; j++) {
                const difference = older - newer;
                if (!Number.isFinite(difference)) {
                    throw new Error('RSIN rank differences must be finite');
                }
                if (difference > 0.0) {
                    numerator--;
                } else if (difference < 0.0) {
                    numerator++;
                }
                newerIndex = previousIndex(newerIndex, this.netLength);
                newer = this.rsiHistory[newerIndex];
            }
        }
        return numerator / this.denominator;
    }

    /** Returns [MyRSI, NET]. Invalid input or overflow throws before state changes. */
    public update(sample: number): [number, number] {
        if (!Number.isFinite(sample)) {
            throw new Error('RSIN input must be finite');
        }
        let myrsi = NaN;
        let net = NaN;
        if (this.prices.length === this.rsiLength) {
            myrsi = this.calculateMyrsi(sample);
            if (this.rsiCount >= this.netLength - 1) {
                net = this.calculateNet(myrsi);
            }
            this.rsiHistory[this.nextRsiIndex] = myrsi;
            this.nextRsiIndex = (this.nextRsiIndex + 1) % this.netLength;
            this.rsiCount = Math.min(this.rsiCount + 1, this.netLength);
            this.prices[this.nextPriceIndex] = sample;
            this.nextPriceIndex = (this.nextPriceIndex + 1) % this.rsiLength;
        } else {
            this.prices.push(sample);
        }

        this.myrsiValue = myrsi;
        this.netValue = net;
        return [myrsi, net];
    }

    /** Describes the MyRSI and NET scalar outputs. */
    public metadata(): IndicatorMetadata {
        const description = `RSI with Noise Elimination Technology (RSIN) ${this.mnemonic}`;
        return buildMetadata(IndicatorIdentifier.RsiNet, this.mnemonic, description, [
            { mnemonic: `${this.mnemonic} myrsi`, description: `${description} MyRSI` },
            { mnemonic: `${this.mnemonic} net`, description: `${description} NET` },
        ]);
    }

    /** Processes the next scalar sample. */
    public updateScalar(sample: Scalar): [Scalar, Scalar] {
        const [myrsi, net] = this.update(sample.value);
        return [new Scalar({ time: sample.time, value: myrsi }), new Scalar({ time: sample.time, value: net })];
    }

    /** Processes the configured component of the next bar. */
    public updateBar(sample: Bar): [Scalar, Scalar] {
        return this.updateScalar(new Scalar({ time: sample.time, value: this.barFunc(sample) }));
    }

    /** Processes the configured component of the next quote. */
    public updateQuote(sample: Quote): [Scalar, Scalar] {
        return this.updateScalar(new Scalar({ time: sample.time, value: this.quoteFunc(sample) }));
    }

    /** Processes the configured component of the next trade. */
    public updateTrade(sample: Trade): [Scalar, Scalar] {
        return this.updateScalar(new Scalar({ time: sample.time, value: this.tradeFunc(sample) }));
    }
}
