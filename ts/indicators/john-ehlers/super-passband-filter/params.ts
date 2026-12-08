import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

export const DEFAULT_PERIOD1 = 40.0;
export const DEFAULT_PERIOD2 = 60.0;
export const DEFAULT_RMS_WINDOW = 50;

/** Parameters for John F. Ehlers' SuperPassbandFilter (TASC July 2016). */
export interface SuperPassbandFilterParams {
    /** First EMA heuristic critical period in bars (> 2.5). Default: 40. */
    period1?: number;

    /** Second EMA heuristic critical period in bars (> 2.5). Default: 60. */
    period2?: number;

    /** Rolling window length and divisor for the passband RMS calculation (integer >= 1). Default: 50. */
    rmsWindow?: number;

    /** Bar component used by updateBar(); undefined defaults to Close. */
    barComponent?: BarComponent;

    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    quoteComponent?: QuoteComponent;

    /** Trade component used by updateTrade(); undefined defaults to Price. */
    tradeComponent?: TradeComponent;
}

export type Params = SuperPassbandFilterParams;

/** Returns Ehlers' July 2016 Super Passband Filter default parameters. */
export function defaultParams(): SuperPassbandFilterParams {
    return {
        period1: DEFAULT_PERIOD1,
        period2: DEFAULT_PERIOD2,
        rmsWindow: DEFAULT_RMS_WINDOW,
    };
}

/** Formats a numeric parameter cleanly without '-0'. */
export function formatNumber(number: number): string {
    const normalized = Object.is(number, -0) ? 0 : number;
    return String(normalized);
}

function buildMnemonic(prefix: string, params?: SuperPassbandFilterParams): string {
    const period1 = params?.period1 ?? DEFAULT_PERIOD1;
    const period2 = params?.period2 ?? DEFAULT_PERIOD2;
    const rmsWindow = params?.rmsWindow ?? DEFAULT_RMS_WINDOW;
    const barComp = params?.barComponent ?? DefaultBarComponent;
    const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
    const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
    const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
    return `${prefix}(${formatNumber(period1)}, ${formatNumber(period2)}, ${formatNumber(rmsWindow)}${compSuffix})`;
}

/** Builds the primary passband mnemonic for SuperPassbandFilter. */
export function superPassbandFilterMnemonic(params?: SuperPassbandFilterParams): string {
    return buildMnemonic('spbf', params);
}

/** Builds the positive RMS (+RMS) mnemonic for SuperPassbandFilter. */
export function superPassbandFilterRmsMnemonic(params?: SuperPassbandFilterParams): string {
    return buildMnemonic('spbf-rms', params);
}

/** Builds the negative RMS (-RMS) mnemonic for SuperPassbandFilter. */
export function superPassbandFilterNegativeRmsMnemonic(params?: SuperPassbandFilterParams): string {
    return buildMnemonic('spbf-neg-rms', params);
}

/** Builds the composite (-RMS, +RMS) band mnemonic for SuperPassbandFilter. */
export function superPassbandFilterBandMnemonic(params?: SuperPassbandFilterParams): string {
    return buildMnemonic('spbf-band', params);
}
