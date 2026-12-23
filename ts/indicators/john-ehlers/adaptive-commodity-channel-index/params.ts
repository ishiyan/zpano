import { BarComponent } from '../../../entities/bar-component.js';
import { QuoteComponent } from '../../../entities/quote-component.js';
import { TradeComponent } from '../../../entities/trade-component.js';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic.js';

/** Configuration for Ehlers' Adaptive Commodity Channel Index (ADACCI). */
export interface AdaptiveCommodityChannelIndexParams {
    /** The shortest trial cycle in bars, at least six. */
    minPeriod?: number;
    /** The longest trial cycle in bars, at least minPeriod. */
    maxPeriod?: number;
    /** The Pearson window length, at least two or zero to use the lag. */
    averagingLength?: number;
    /** The high-pass cutoff period in bars, at least five. */
    highpassPeriod?: number;
    /** The roofing and output SuperSmoother cutoff period in bars, at least two. */
    smoothingPeriod?: number;
    /** The bar input component, defaulting to Close. */
    barComponent?: BarComponent;
    /** The quote input component, defaulting to Mid. */
    quoteComponent?: QuoteComponent;
    /** The trade input component, defaulting to Price. */
    tradeComponent?: TradeComponent;
}

/** Returns the reference defaults. */
export function defaultParams() {
    return { minPeriod: 10, maxPeriod: 48, averagingLength: 3, highpassPeriod: 48, smoothingPeriod: 10 };
}

/** Returns the configured ADACCI mnemonic. */
export function adaptiveCommodityChannelIndexMnemonic(params: AdaptiveCommodityChannelIndexParams): string {
    const defaults = defaultParams();
    const {
        minPeriod = defaults.minPeriod, maxPeriod = defaults.maxPeriod,
        averagingLength = defaults.averagingLength, highpassPeriod = defaults.highpassPeriod,
        smoothingPeriod = defaults.smoothingPeriod,
    } = params;
    const suffix = componentTripleMnemonic(params.barComponent, params.quoteComponent, params.tradeComponent);
    return `adacci(${minPeriod}, ${maxPeriod}, ${averagingLength}, ${highpassPeriod}, ${smoothingPeriod}${suffix})`;
}
