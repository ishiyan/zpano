import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

export const DEFAULT_LOWPASS_PERIOD = 30.0;
export const DEFAULT_K = 0.85;

/** Parameters for Ehlers' Quotient Transform (QUOTR) indicator (TASC August 2014). */
export interface QuotientTransformParams {
    /** SuperSmoother low-pass critical period in bars (>= 2.0). Fractional periods are valid. Default: 30.0. */
    lowpassPeriod?: number;

    /** Quotient transform bias strictly inside (-1.0, 1.0). Default: 0.85. */
    k?: number;

    /** Bar component used by updateBar(); undefined defaults to Close. */
    barComponent?: BarComponent;

    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    quoteComponent?: QuoteComponent;

    /** Trade component used by updateTrade(); undefined defaults to Price. */
    tradeComponent?: TradeComponent;
}

export type Params = QuotientTransformParams;

/** Returns Ehlers' August 2014 default parameters. */
export function defaultParams(): QuotientTransformParams {
    return {
        lowpassPeriod: DEFAULT_LOWPASS_PERIOD,
        k: DEFAULT_K,
    };
}

/** Formats a numeric parameter cleanly without '-0'. */
export function formatNumber(number: number): string {
    const normalized = Object.is(number, -0) ? 0 : number;
    return String(normalized);
}

/** Builds the mnemonic string for Ehlers' Quotient Transform. */
export function quotientTransformMnemonic(params?: QuotientTransformParams): string {
    const lowpassPeriod = params?.lowpassPeriod ?? DEFAULT_LOWPASS_PERIOD;
    const k = params?.k ?? DEFAULT_K;
    const barComponent = params?.barComponent ?? DefaultBarComponent;
    const quoteComponent = params?.quoteComponent ?? DefaultQuoteComponent;
    const tradeComponent = params?.tradeComponent ?? DefaultTradeComponent;
    const componentSuffix = componentTripleMnemonic(barComponent, quoteComponent, tradeComponent);
    return `quotr(${formatNumber(lowpassPeriod)}, ${formatNumber(k)}${componentSuffix})`;
}
