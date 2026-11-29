import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

/** Parameters for John F. Ehlers' UltimateBands (TASC May 2024). */
export interface UltimateBandsParams {
    /** Shared Ultimate Smoother critical period and residual RMS window length (integer >= 1). Default: 20. */
    length?: number;

    /** Nonnegative band width scale factor (>= 0). Default: 1. */
    numStandardDeviations?: number;

    /** Bar component used by updateBar(); undefined defaults to Close. */
    barComponent?: BarComponent;

    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    quoteComponent?: QuoteComponent;

    /** Trade component used by updateTrade(); undefined defaults to Price. */
    tradeComponent?: TradeComponent;
}

export type Params = UltimateBandsParams;

/** Returns Ehlers' May 2024 Ultimate Bands default parameters. */
export function defaultParams(): UltimateBandsParams {
    return {
        length: 20,
        numStandardDeviations: 1,
    };
}

/** Formats a numeric parameter cleanly without '-0'. */
export function formatNumber(value: number): string {
    const normalized = Object.is(value, -0) ? 0 : value;
    return String(normalized);
}

function buildMnemonic(prefix: string, params?: UltimateBandsParams): string {
    const length = params?.length ?? 20;
    const numStandardDeviations = params?.numStandardDeviations ?? 1;
    const barComp = params?.barComponent ?? DefaultBarComponent;
    const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
    const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
    const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
    return `${prefix}(${formatNumber(length)}, ${formatNumber(numStandardDeviations)}${compSuffix})`;
}

/** Builds the primary center mnemonic for UltimateBands. */
export function ultimateBandsMnemonic(params?: UltimateBandsParams): string {
    return buildMnemonic('ulb', params);
}

/** Builds the residual RMS (standard deviation) mnemonic for UltimateBands. */
export function ultimateBandsStandardDeviationMnemonic(params?: UltimateBandsParams): string {
    return buildMnemonic('ulb-sd', params);
}

/** Builds the upper-band scalar mnemonic for UltimateBands. */
export function ultimateBandsUpperMnemonic(params?: UltimateBandsParams): string {
    return buildMnemonic('ulb-upper', params);
}

/** Builds the lower-band scalar mnemonic for UltimateBands. */
export function ultimateBandsLowerMnemonic(params?: UltimateBandsParams): string {
    return buildMnemonic('ulb-lower', params);
}

/** Builds the composite band mnemonic for UltimateBands. */
export function ultimateBandsBandMnemonic(params?: UltimateBandsParams): string {
    return buildMnemonic('ulb-band', params);
}
