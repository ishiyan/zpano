import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

export const DEFAULT_PERIOD_MIN = 10.0;
export const DEFAULT_BETA = 0.2;

/** Parameters for Ehlers' One Euro Filter (OEF) indicator (TASC December 2025). */
export interface OneEuroFilterParams {
    /** Baseline adaptive smoothing period in bars (> 0). Fractional periods are valid. Default: 10.0. */
    periodMin?: number;

    /** Smoothed derivative magnitude multiplier controlling period adaptation. Default: 0.2. */
    beta?: number;

    /** Bar component used by updateBar(); undefined defaults to Close. */
    barComponent?: BarComponent;

    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    quoteComponent?: QuoteComponent;

    /** Trade component used by updateTrade(); undefined defaults to Price. */
    tradeComponent?: TradeComponent;
}

export type Params = OneEuroFilterParams;

/** Returns Ehlers' December 2025 default parameters. */
export function defaultParams(): OneEuroFilterParams {
    return {
        periodMin: DEFAULT_PERIOD_MIN,
        beta: DEFAULT_BETA,
    };
}

/** Formats a numeric parameter cleanly without '-0'. */
export function formatNumber(number: number): string {
    const normalized = Object.is(number, -0) ? 0 : number;
    return String(normalized);
}

/** Builds the mnemonic string for Ehlers' One Euro Filter. */
export function oneEuroFilterMnemonic(params?: OneEuroFilterParams): string {
    const periodMin = params?.periodMin ?? DEFAULT_PERIOD_MIN;
    const beta = params?.beta ?? DEFAULT_BETA;
    const barComponent = params?.barComponent ?? DefaultBarComponent;
    const quoteComponent = params?.quoteComponent ?? DefaultQuoteComponent;
    const tradeComponent = params?.tradeComponent ?? DefaultTradeComponent;
    const componentSuffix = componentTripleMnemonic(barComponent, quoteComponent, tradeComponent);
    return `oef(${formatNumber(periodMin)}, ${formatNumber(beta)}${componentSuffix})`;
}
