import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

export const DEFAULT_PERIOD = 20;
export const DEFAULT_BANDWIDTH = 0.1;
export const DEFAULT_LENGTH = 10;

/** Parameters for Ehlers' TruncatedBandpassFilter indicator (TASC July 2020). */
export interface TruncatedBandpassFilterParams {
    /** Center cycle period in bars (>= 3). Default: 20. */
    period?: number;

    /** Fractional passband width satisfying 0 < bandwidth < period / 4. Default: 0.1. */
    bandwidth?: number;

    /** Number of historical recurrence steps in the truncated replay (1..97). Default: 10. */
    length?: number;

    /** Bar component used by updateBar(); undefined defaults to Close. */
    barComponent?: BarComponent;

    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    quoteComponent?: QuoteComponent;

    /** Trade component used by updateTrade(); undefined defaults to Price. */
    tradeComponent?: TradeComponent;
}

export type Params = TruncatedBandpassFilterParams;

/** Returns Ehlers' July 2020 TASC default parameters (`period: 20, bandwidth: 0.1, length: 10`). */
export function defaultParams(): TruncatedBandpassFilterParams {
    return {
        period: DEFAULT_PERIOD,
        bandwidth: DEFAULT_BANDWIDTH,
        length: DEFAULT_LENGTH,
    };
}

/** Formats a numeric parameter cleanly without negative zero. */
export function formatNumber(number: number): string {
    const normalized = Object.is(number, -0) || number === 0 ? 0 : number;
    return `${normalized}`;
}

function buildMnemonic(
    prefix: string,
    params?: TruncatedBandpassFilterParams,
): string {
    const period = params?.period ?? DEFAULT_PERIOD;
    const bandwidth = params?.bandwidth ?? DEFAULT_BANDWIDTH;
    const length = params?.length ?? DEFAULT_LENGTH;
    const barComp = params?.barComponent ?? DefaultBarComponent;
    const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
    const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
    const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
    return `${prefix}(${period}, ${formatNumber(bandwidth)}, ${length}${compSuffix})`;
}

/** Builds the primary truncated bandpass mnemonic for TruncatedBandpassFilter. */
export function truncatedBandpassFilterMnemonic(params?: TruncatedBandpassFilterParams): string {
    return buildMnemonic('tbpf', params);
}

/** Builds the companion standard bandpass mnemonic for TruncatedBandpassFilter. */
export function truncatedBandpassFilterBandpassMnemonic(params?: TruncatedBandpassFilterParams): string {
    return buildMnemonic('tbpf-bp', params);
}
