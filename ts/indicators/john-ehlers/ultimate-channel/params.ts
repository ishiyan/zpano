import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

/** Parameters for John F. Ehlers' UltimateChannel (TASC May 2024). */
export interface UltimateChannelParams {
    /** Critical period of the center Ultimate Smoother in bars (finite real >= 1). Default: 20. */
    length?: number;

    /** Critical period of the true-range Ultimate Smoother in bars (finite real >= 1). Default: 20. */
    strLength?: number;

    /** Nonnegative channel width scale factor applied to smoothed true range (>= 0). Default: 1. */
    numStrs?: number;

    /** Bar component used by the center smoother in updateBar(); undefined defaults to Close. */
    barComponent?: BarComponent;

    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    quoteComponent?: QuoteComponent;

    /** Trade component used by updateTrade(); undefined defaults to Price. */
    tradeComponent?: TradeComponent;
}

export type Params = UltimateChannelParams;

/** Returns Ehlers' May 2024 Ultimate Channel default parameters. */
export function defaultParams(): UltimateChannelParams {
    return {
        length: 20,
        strLength: 20,
        numStrs: 1,
    };
}

/** Formats a numeric parameter cleanly without '-0'. */
export function formatNumber(value: number): string {
    const normalized = Object.is(value, -0) ? 0 : value;
    return String(normalized);
}

function buildMnemonic(prefix: string, params?: UltimateChannelParams): string {
    const length = params?.length ?? 20;
    const strLength = params?.strLength ?? 20;
    const numStrs = params?.numStrs ?? 1;
    const barComp = params?.barComponent ?? DefaultBarComponent;
    const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
    const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
    const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
    return `${prefix}(${formatNumber(length)}, ${formatNumber(strLength)}, ${formatNumber(numStrs)}${compSuffix})`;
}

/** Builds the primary center mnemonic for UltimateChannel. */
export function ultimateChannelMnemonic(params?: UltimateChannelParams): string {
    return buildMnemonic('ulch', params);
}

/** Builds the smoothed true range mnemonic for UltimateChannel. */
export function ultimateChannelSmoothedTrueRangeMnemonic(params?: UltimateChannelParams): string {
    return buildMnemonic('ulch-str', params);
}

/** Builds the upper-channel scalar mnemonic for UltimateChannel. */
export function ultimateChannelUpperMnemonic(params?: UltimateChannelParams): string {
    return buildMnemonic('ulch-upper', params);
}

/** Builds the lower-channel scalar mnemonic for UltimateChannel. */
export function ultimateChannelLowerMnemonic(params?: UltimateChannelParams): string {
    return buildMnemonic('ulch-lower', params);
}

/** Builds the composite band mnemonic for UltimateChannel. */
export function ultimateChannelBandMnemonic(params?: UltimateChannelParams): string {
    return buildMnemonic('ulch-band', params);
}
