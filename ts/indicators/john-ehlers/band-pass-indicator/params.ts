import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

/** Parameters for Ehlers' BandPassIndicator (Cycle Analytics for Traders, Listing 5-1). */
export interface BandPassIndicatorParams {
    /** Center cycle period in bars (>= 6). Default: 20. */
    period?: number;

    /** Fractional passband width satisfying 0 < bandwidth < period / 6. Default: 0.3. */
    bandwidth?: number;

    /** Bar component used by updateBar(); undefined defaults to Close. */
    barComponent?: BarComponent;

    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    quoteComponent?: QuoteComponent;

    /** Trade component used by updateTrade(); undefined defaults to Price. */
    tradeComponent?: TradeComponent;
}

export type Params = BandPassIndicatorParams;

/** Returns Ehlers' Listing 5-1 default parameters. */
export function defaultParams(): BandPassIndicatorParams {
    return {
        period: 20,
        bandwidth: 0.3,
    };
}

/** Formats a numeric parameter cleanly without '-0'. */
export function formatNumber(value: number): string {
    const normalized = Object.is(value, -0) ? 0 : value;
    return String(normalized);
}

function buildMnemonic(prefix: string, params?: BandPassIndicatorParams): string {
    const period = params?.period ?? 20;
    const bandwidth = params?.bandwidth ?? 0.3;
    const barComp = params?.barComponent ?? DefaultBarComponent;
    const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
    const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
    const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
    return `${prefix}(${formatNumber(period)}, ${formatNumber(bandwidth)}${compSuffix})`;
}

/** Builds the primary signal mnemonic for BandPassIndicator. */
export function bandPassIndicatorMnemonic(params?: BandPassIndicatorParams): string {
    return buildMnemonic('bpi', params);
}

/** Builds the trigger mnemonic for BandPassIndicator. */
export function bandPassIndicatorTriggerMnemonic(
    params?: BandPassIndicatorParams,
): string {
    return buildMnemonic('bpi-trig', params);
}
