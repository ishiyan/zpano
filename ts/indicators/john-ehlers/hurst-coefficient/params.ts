import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

/** Parameters for Ehlers' Hurst Coefficient indicator (Cycle Analytics for Traders, Listing 6-1). */
export interface HurstCoefficientParams {
    /** Full range measurement window in bars (even integer >= 2). Default: 30. */
    length?: number;

    /** Cutoff period in bars for the final two-pole SuperSmoother stage (>= 2). Default: 20. */
    smoothingPeriod?: number;

    /** Bar component used by updateBar(); undefined defaults to Close. */
    barComponent?: BarComponent;

    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    quoteComponent?: QuoteComponent;

    /** Trade component used by updateTrade(); undefined defaults to Price. */
    tradeComponent?: TradeComponent;
}

export type Params = HurstCoefficientParams;

/** Returns Ehlers' Listing 6-1 default parameters. */
export function defaultParams(): HurstCoefficientParams {
    return {
        length: 30,
        smoothingPeriod: 20,
    };
}

/** Formats a numeric parameter cleanly without '-0'. */
export function formatNumber(value: number): string {
    const normalized = Object.is(value, -0) ? 0 : value;
    return String(normalized);
}

/** Builds the mnemonic string for HurstCoefficient. */
export function hurstCoefficientMnemonic(params?: HurstCoefficientParams): string {
    const length = params?.length ?? 30;
    const smoothingPeriod = params?.smoothingPeriod ?? 20;
    const barComp = params?.barComponent ?? DefaultBarComponent;
    const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
    const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
    const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
    return `hurst(${formatNumber(length)}, ${formatNumber(smoothingPeriod)}${compSuffix})`;
}
