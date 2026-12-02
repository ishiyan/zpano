import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

/** Parameters for Ehlers' Moving Average Difference (MAD) indicator (TASC October 2021). */
export interface MovingAverageDifferenceParams {
    /** Short simple moving average window length in bars (>= 1). Default: 8. */
    shortLength?: number;

    /** Long simple moving average window length in bars (>= 1). Default: 23. */
    longLength?: number;

    /** Bar component used by updateBar(); undefined defaults to Close. */
    barComponent?: BarComponent;

    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    quoteComponent?: QuoteComponent;

    /** Trade component used by updateTrade(); undefined defaults to Price. */
    tradeComponent?: TradeComponent;
}

export type Params = MovingAverageDifferenceParams;

/** Returns Ehlers' October 2021 TASC default parameters (`shortLength = 8, longLength = 23`). */
export function defaultParams(): MovingAverageDifferenceParams {
    return {
        shortLength: 8,
        longLength: 23,
    };
}

/** Builds the mnemonic string for Moving Average Difference. */
export function movingAverageDifferenceMnemonic(params?: MovingAverageDifferenceParams): string {
    const shortLength = params?.shortLength ?? 8;
    const longLength = params?.longLength ?? 23;
    const barComp = params?.barComponent ?? DefaultBarComponent;
    const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
    const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
    const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
    return `mad(${shortLength}, ${longLength}${compSuffix})`;
}
