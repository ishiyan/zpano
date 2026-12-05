import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

export const DEFAULT_THRESHOLD = 0.002;

/** Parameters for Ehlers' Median-Average Adaptive Filter (MAAF) indicator (TASC March 2005). */
export interface MedianAverageAdaptiveFilterParams {
    /** Relative median-to-trial-EMA discrepancy threshold (>= 0). Default: 0.002. */
    threshold?: number;

    /** Bar component used by updateBar(); undefined defaults to Close. */
    barComponent?: BarComponent;

    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    quoteComponent?: QuoteComponent;

    /** Trade component used by updateTrade(); undefined defaults to Price. */
    tradeComponent?: TradeComponent;
}

export type Params = MedianAverageAdaptiveFilterParams;

/** Returns Ehlers' March 2005 default parameters. */
export function defaultParams(): MedianAverageAdaptiveFilterParams {
    return {
        threshold: DEFAULT_THRESHOLD,
    };
}

/** Formats a numeric parameter cleanly without '-0'. */
export function formatNumber(number: number): string {
    const normalized = Object.is(number, -0) ? 0 : number;
    return String(normalized);
}

/** Builds the mnemonic string for Ehlers' Median-Average Adaptive Filter. */
export function medianAverageAdaptiveFilterMnemonic(params?: MedianAverageAdaptiveFilterParams): string {
    const threshold = params?.threshold ?? DEFAULT_THRESHOLD;
    const barComponent = params?.barComponent ?? DefaultBarComponent;
    const quoteComponent = params?.quoteComponent ?? DefaultQuoteComponent;
    const tradeComponent = params?.tradeComponent ?? DefaultTradeComponent;
    const componentSuffix = componentTripleMnemonic(barComponent, quoteComponent, tradeComponent);
    return `maaf(${formatNumber(threshold)}${componentSuffix})`;
}
