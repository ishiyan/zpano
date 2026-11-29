import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

/** Parameters for Ehlers' Ultimate Smoother indicator (TASC April 2024). */
export interface UltimateSmootherParams {
    /** Critical period in bars (>= 1). Fractional values are supported. Default: 20. */
    period?: number;

    /** Bar component used by updateBar(); undefined defaults to Close. */
    barComponent?: BarComponent;

    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    quoteComponent?: QuoteComponent;

    /** Trade component used by updateTrade(); undefined defaults to Price. */
    tradeComponent?: TradeComponent;
}

export type Params = UltimateSmootherParams;

/** Returns Ehlers' April 2024 default parameters. */
export function defaultParams(): UltimateSmootherParams {
    return {
        period: 20,
    };
}

/** Formats a numeric parameter cleanly without '-0'. */
export function formatNumber(value: number): string {
    const normalized = Object.is(value, -0) ? 0 : value;
    return String(normalized);
}

/** Builds the mnemonic string for Ultimate Smoother. */
export function ultimateSmootherMnemonic(params?: UltimateSmootherParams): string {
    const period = params?.period ?? 20;
    const barComp = params?.barComponent ?? DefaultBarComponent;
    const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
    const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
    const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
    return `ulsm(${formatNumber(period)}${compSuffix})`;
}
