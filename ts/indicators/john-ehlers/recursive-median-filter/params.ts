import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

/** Parameters for Ehlers' Recursive Median Filter (RMF) indicator (TASC March 2018). */
export interface RecursiveMedianFilterParams {
    /** Lowpass critical period in bars (> 4). Fractional values are supported. Default: 12. */
    lowpassPeriod?: number;

    /** Bar component used by updateBar(); undefined defaults to Close. */
    barComponent?: BarComponent;

    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    quoteComponent?: QuoteComponent;

    /** Trade component used by updateTrade(); undefined defaults to Price. */
    tradeComponent?: TradeComponent;
}

export type Params = RecursiveMedianFilterParams;

/** Returns Ehlers' March 2018 default parameters. */
export function defaultParams(): RecursiveMedianFilterParams {
    return {
        lowpassPeriod: 12,
    };
}

/** Formats a numeric parameter cleanly without '-0'. */
export function formatNumber(number: number): string {
    const normalized = Object.is(number, -0) ? 0 : number;
    return String(normalized);
}

/** Builds the mnemonic string for Ehlers' Recursive Median Filter. */
export function recursiveMedianFilterMnemonic(params?: RecursiveMedianFilterParams): string {
    const lowpassPeriod = params?.lowpassPeriod ?? 12;
    const barComp = params?.barComponent ?? DefaultBarComponent;
    const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
    const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
    const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
    return `rmf(${formatNumber(lowpassPeriod)}${compSuffix})`;
}
