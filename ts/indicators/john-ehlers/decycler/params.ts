import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

/** Parameters for Ehlers' Decycler indicator (Cycle Analytics for Traders, Listing 4-1). */
export interface DecyclerParams {
    /** Cutoff period in bars (>= 5). Default: 60. */
    cutoff?: number;

    /** Bar component used by updateBar(); undefined defaults to Close. */
    barComponent?: BarComponent;

    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    quoteComponent?: QuoteComponent;

    /** Trade component used by updateTrade(); undefined defaults to Price. */
    tradeComponent?: TradeComponent;
}

export type Params = DecyclerParams;

/** Returns Ehlers' Listing 4-1 default parameters. */
export function defaultParams(): DecyclerParams {
    return {
        cutoff: 60,
    };
}

/** Formats a numeric parameter cleanly without '-0'. */
export function formatNumber(value: number): string {
    const normalized = Object.is(value, -0) ? 0 : value;
    return String(normalized);
}

/** Builds the mnemonic string for Decycler. */
export function decyclerMnemonic(params?: DecyclerParams): string {
    const cutoff = params?.cutoff ?? 60;
    const barComp = params?.barComponent ?? DefaultBarComponent;
    const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
    const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
    const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
    return `dccl(${formatNumber(cutoff)}${compSuffix})`;
}
