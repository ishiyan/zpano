import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

/** Parameters for Ehlers' Trendflex (TRFL) indicator (TASC February 2020). */
export interface TrendflexParams {
    /**
     * Assumed cycle period and difference-window length in bars (>= 1).
     * The internal two-pole SuperSmoother uses exact half-period `0.5 * length`.
     * Default: 20.
     */
    length?: number;

    /** Bar component used by updateBar(); undefined defaults to Close. */
    barComponent?: BarComponent;

    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    quoteComponent?: QuoteComponent;

    /** Trade component used by updateTrade(); undefined defaults to Price. */
    tradeComponent?: TradeComponent;
}

export type Params = TrendflexParams;

/** Returns Ehlers' February 2020 TASC default parameters (length = 20). */
export function defaultParams(): TrendflexParams {
    return {
        length: 20,
    };
}

/** Builds the mnemonic string for Trendflex. */
export function trendflexMnemonic(params?: TrendflexParams): string {
    const length = params?.length ?? 20;
    const barComp = params?.barComponent ?? DefaultBarComponent;
    const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
    const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
    const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
    return `trfl(${length}${compSuffix})`;
}
