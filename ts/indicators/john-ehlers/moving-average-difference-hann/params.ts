import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

/** Parameters for Ehlers' Moving Average Difference-Hann (MADH) indicator (TASC November 2021). */
export interface MovingAverageDifferenceHannParams {
    /** Short Hann FIR window length in bars (>= 1). Default: 8. */
    shortLength?: number;

    /** Fixed design dominant cycle period in bars (>= 1.0). Default: 27. */
    dominantCycle?: number;

    /** Bar component used by updateBar(); undefined defaults to Close. */
    barComponent?: BarComponent;

    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    quoteComponent?: QuoteComponent;

    /** Trade component used by updateTrade(); undefined defaults to Price. */
    tradeComponent?: TradeComponent;
}

export type Params = MovingAverageDifferenceHannParams;

/** Returns Ehlers' November 2021 TASC default parameters (`shortLength = 8, dominantCycle = 27`). */
export function defaultParams(): MovingAverageDifferenceHannParams {
    return {
        shortLength: 8,
        dominantCycle: 27,
    };
}

/** Formats a numeric parameter cleanly without '-0'. */
export function formatNumber(number: number): string {
    const normalized = Object.is(number, -0) ? 0 : number;
    return String(normalized);
}

/** Builds the mnemonic string for Moving Average Difference-Hann. */
export function movingAverageDifferenceHannMnemonic(
    params?: MovingAverageDifferenceHannParams,
): string {
    const shortLength = params?.shortLength ?? 8;
    const dominantCycle = params?.dominantCycle ?? 27;
    const barComp = params?.barComponent ?? DefaultBarComponent;
    const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
    const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
    const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
    return `madh(${formatNumber(shortLength)}, ${formatNumber(dominantCycle)}${compSuffix})`;
}
