import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

/** Parameters for Ehlers' LaguerreFilter (Technical Analysis of Stocks & Commodities, July 2025). */
export interface LaguerreFilterParams {
    /** Critical period in bars for the L0 Ultimate Smoother stage (>= 1). Default: 40. */
    length?: number;

    /** Common recursive stage damping coefficient in [0, 1). Default: 0.8. */
    gamma?: number;

    /** Bar component used by updateBar(); undefined defaults to Close. */
    barComponent?: BarComponent;

    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    quoteComponent?: QuoteComponent;

    /** Trade component used by updateTrade(); undefined defaults to Price. */
    tradeComponent?: TradeComponent;
}

export type Params = LaguerreFilterParams;

/** Returns Ehlers' July 2025 TASC default parameters. */
export function defaultParams(): LaguerreFilterParams {
    return {
        length: 40,
        gamma: 0.8,
    };
}

/** Formats a numeric parameter cleanly without '-0'. */
export function formatNumber(value: number): string {
    const normalized = Object.is(value, -0) ? 0 : value;
    return String(normalized);
}

function buildMnemonic(prefix: string, params?: LaguerreFilterParams): string {
    const length = params?.length ?? 40;
    const gamma = params?.gamma ?? 0.8;
    const barComp = params?.barComponent ?? DefaultBarComponent;
    const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
    const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
    const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
    return `${prefix}(${formatNumber(length)}, ${formatNumber(gamma)}${compSuffix})`;
}

/** Builds the primary Laguerre filter mnemonic. */
export function laguerreFilterMnemonic(params?: LaguerreFilterParams): string {
    return buildMnemonic('lgfil', params);
}

/** Builds the companion L0 Ultimate Smoother mnemonic. */
export function laguerreFilterUltimateSmootherMnemonic(
    params?: LaguerreFilterParams,
): string {
    return buildMnemonic('lgfil-ulsm', params);
}
