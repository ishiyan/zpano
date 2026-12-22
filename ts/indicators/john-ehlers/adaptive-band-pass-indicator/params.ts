import { BarComponent } from '../../../entities/bar-component.js';
import { QuoteComponent } from '../../../entities/quote-component.js';
import { TradeComponent } from '../../../entities/trade-component.js';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic.js';

/** Configuration for Ehlers' Adaptive Band-Pass Indicator (ADABPI). */
export interface AdaptiveBandPassIndicatorParams {
    /** The shortest trial cycle in bars, at least six. */
    minPeriod?: number;
    /** The longest trial cycle in bars, at least minPeriod. */
    maxPeriod?: number;
    /** The Pearson window length, at least two or zero to use the lag. */
    averagingLength?: number;
    /** The high-pass cutoff period in bars, at least five. */
    highpassPeriod?: number;
    /** The roofing SuperSmoother cutoff period in bars, at least two. */
    smoothingPeriod?: number;
    /** The fractional resonator bandwidth. */
    bandwidth?: number;
    /** The bar input component, defaulting to Close. */
    barComponent?: BarComponent;
    /** The quote input component, defaulting to Mid. */
    quoteComponent?: QuoteComponent;
    /** The trade input component, defaulting to Price. */
    tradeComponent?: TradeComponent;
}

/** Returns the reference defaults. */
export function defaultParams() {
    return { minPeriod: 10, maxPeriod: 48, averagingLength: 3, highpassPeriod: 48, smoothingPeriod: 10, bandwidth: 0.3 };
}

/** Returns the configured ADABPI mnemonic. */
export function adaptiveBandPassIndicatorMnemonic(params: AdaptiveBandPassIndicatorParams): string {
    const defaults = defaultParams();
    const {
        minPeriod = defaults.minPeriod, maxPeriod = defaults.maxPeriod,
        averagingLength = defaults.averagingLength, highpassPeriod = defaults.highpassPeriod,
        smoothingPeriod = defaults.smoothingPeriod, bandwidth = defaults.bandwidth,
    } = params;
    const suffix = componentTripleMnemonic(params.barComponent, params.quoteComponent, params.tradeComponent);
    return `adabpi(${minPeriod}, ${maxPeriod}, ${averagingLength}, ${highpassPeriod}, ${smoothingPeriod}, ${bandwidth}${suffix})`;
}
