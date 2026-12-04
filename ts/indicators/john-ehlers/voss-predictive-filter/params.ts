import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

/** Parameters for Ehlers' VossPredictiveFilter indicator. */
export interface VossPredictiveFilterParams {
    /** Bandpass center cycle period in bars (>= 3). Default: 20. */
    period?: number;

    /** Nominal forward prediction horizon in bars (>= 0; order = 3 * predict). Default: 3. */
    predict?: number;

    /** Fractional bandpass width satisfying 0 < bandwidth < period / 4. Default: 0.25. */
    bandwidth?: number;

    /** Bar component used by updateBar(); undefined defaults to Close. */
    barComponent?: BarComponent;

    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    quoteComponent?: QuoteComponent;

    /** Trade component used by updateTrade(); undefined defaults to Price. */
    tradeComponent?: TradeComponent;
}

export type Params = VossPredictiveFilterParams;

/** Returns Ehlers' August 2019 TASC default parameters (`period: 20, predict: 3, bandwidth: 0.25`). */
export function defaultParams(): VossPredictiveFilterParams {
    return {
        period: 20,
        predict: 3,
        bandwidth: 0.25,
    };
}

/** Formats a numeric parameter cleanly without negative zero. */
export function formatNumber(number: number): string {
    const normalized = Object.is(number, -0) || number === 0 ? 0 : number;
    return `${normalized}`;
}

function buildMnemonic(
    prefix: string,
    params?: VossPredictiveFilterParams,
): string {
    const period = params?.period ?? 20;
    const predict = params?.predict ?? 3;
    const bandwidth = params?.bandwidth ?? 0.25;
    const barComp = params?.barComponent ?? DefaultBarComponent;
    const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
    const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
    const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
    return `${prefix}(${period}, ${predict}, ${formatNumber(bandwidth)}${compSuffix})`;
}

/** Builds the primary Voss predictor mnemonic for VossPredictiveFilter. */
export function vossPredictiveFilterMnemonic(params?: VossPredictiveFilterParams): string {
    return buildMnemonic('voss', params);
}

/** Builds the companion bandpass filter mnemonic for VossPredictiveFilter. */
export function vossPredictiveFilterBandpassMnemonic(params?: VossPredictiveFilterParams): string {
    return buildMnemonic('voss-bpf', params);
}
