import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

/** Parameters for Ehlers' Decycler Oscillator indicator (Cycle Analytics for Traders, Listing 4-2). */
export interface DecyclerOscillatorParams {
    /** Cutoff period in bars for the first two-pole high-pass stage (>= 5). Default: 30. */
    highpassPeriod1?: number;

    /** Cutoff period in bars for the second two-pole high-pass stage (>= 5). Default: 60. */
    highpassPeriod2?: number;

    /** Bar component used by updateBar(); undefined defaults to Close. */
    barComponent?: BarComponent;

    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    quoteComponent?: QuoteComponent;

    /** Trade component used by updateTrade(); undefined defaults to Price. */
    tradeComponent?: TradeComponent;
}

export type Params = DecyclerOscillatorParams;

/** Returns Ehlers' Listing 4-2 default parameters. */
export function defaultParams(): DecyclerOscillatorParams {
    return {
        highpassPeriod1: 30,
        highpassPeriod2: 60,
    };
}

/** Formats a numeric parameter cleanly without '-0'. */
export function formatNumber(value: number): string {
    const normalized = Object.is(value, -0) ? 0 : value;
    return String(normalized);
}

/** Builds the mnemonic string for DecyclerOscillator. */
export function decyclerOscillatorMnemonic(params?: DecyclerOscillatorParams): string {
    const period1 = params?.highpassPeriod1 ?? 30;
    const period2 = params?.highpassPeriod2 ?? 60;
    const barComp = params?.barComponent ?? DefaultBarComponent;
    const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
    const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
    const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
    return `dcclosc(${formatNumber(period1)}, ${formatNumber(period2)}${compSuffix})`;
}
