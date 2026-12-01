import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

/** Parameters for Ehlers' ProjectedMovingAverage (TASC March 2025). */
export interface ProjectedMovingAverageParams {
    /** Regression and moving-average window length in bars (integer >= 2). Default: 20. */
    length?: number;

    /** Bar component used by updateBar(); undefined defaults to Close. */
    barComponent?: BarComponent;

    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    quoteComponent?: QuoteComponent;

    /** Trade component used by updateTrade(); undefined defaults to Price. */
    tradeComponent?: TradeComponent;
}

export type Params = ProjectedMovingAverageParams;

/** Returns Ehlers' March 2025 TASC default parameters (`length = 20`). */
export function defaultParams(): ProjectedMovingAverageParams {
    return {
        length: 20,
    };
}

function buildMnemonic(prefix: string, params?: ProjectedMovingAverageParams): string {
    const length = params?.length ?? 20;
    const barComp = params?.barComponent ?? DefaultBarComponent;
    const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
    const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
    const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
    return `${prefix}(${length}${compSuffix})`;
}

/** Builds the primary PMA mnemonic for ProjectedMovingAverage. */
export function projectedMovingAverageMnemonic(params?: ProjectedMovingAverageParams): string {
    return buildMnemonic('pma', params);
}

/** Builds the regression slope mnemonic for ProjectedMovingAverage. */
export function projectedMovingAverageSlopeMnemonic(params?: ProjectedMovingAverageParams): string {
    return buildMnemonic('pma-slope', params);
}

/** Builds the PMA prediction mnemonic for ProjectedMovingAverage. */
export function projectedMovingAveragePredictionMnemonic(
    params?: ProjectedMovingAverageParams,
): string {
    return buildMnemonic('pma-pred', params);
}

/** Builds the slope prediction mnemonic for ProjectedMovingAverage. */
export function projectedMovingAverageSlopePredictionMnemonic(
    params?: ProjectedMovingAverageParams,
): string {
    return buildMnemonic('pma-slope-pred', params);
}

/** Builds the companion SMA mnemonic for ProjectedMovingAverage. */
export function projectedMovingAverageSmaMnemonic(params?: ProjectedMovingAverageParams): string {
    return buildMnemonic('pma-sma', params);
}
