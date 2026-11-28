import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

/** Parameters for Ehlers' Deviation-Scaled Moving Average (DSMA) indicator (TASC July 2018 / Mesa 2018). */
export interface DeviationScaledMovingAverageParams {
    /**
     * Integer RMS lookback and critical-period parameter (>= 1).
     * The internal two-pole SuperSmoother uses exact half-period `0.5 * period`.
     * Default: 40.
     */
    period?: number;

    /** Bar component used by updateBar(); undefined defaults to Close. */
    barComponent?: BarComponent;

    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    quoteComponent?: QuoteComponent;

    /** Trade component used by updateTrade(); undefined defaults to Price. */
    tradeComponent?: TradeComponent;
}

export type Params = DeviationScaledMovingAverageParams;

/** Returns Ehlers' July 2018 TASC / Mesa default parameters (period = 40). */
export function defaultParams(): DeviationScaledMovingAverageParams {
    return {
        period: 40,
    };
}

/** Builds the mnemonic string for DeviationScaledMovingAverage. */
export function deviationScaledMovingAverageMnemonic(
    params?: DeviationScaledMovingAverageParams,
): string {
    const period = params?.period ?? 40;
    const barComp = params?.barComponent ?? DefaultBarComponent;
    const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
    const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
    const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
    return `dsma(${period}${compSuffix})`;
}
