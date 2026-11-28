import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

/** Parameters for Ehlers and Way's EmpiricalModeDecomposition (TASC March 2010). */
export interface EmpiricalModeDecompositionParams {
    /** Nominal center cycle period in bars (integer >= 3). Default: 20. */
    period?: number;

    /** Fractional half-bandwidth satisfying 0 < delta < period / 8. Default: 0.5. */
    delta?: number;

    /** Mode-threshold scaling factor satisfying 0 <= fraction <= 1. Default: 0.1. */
    fraction?: number;

    /** Bar component used by updateBar(); undefined defaults to Close. */
    barComponent?: BarComponent;

    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    quoteComponent?: QuoteComponent;

    /** Trade component used by updateTrade(); undefined defaults to Price. */
    tradeComponent?: TradeComponent;
}

export type Params = EmpiricalModeDecompositionParams;

/** Returns Ehlers and Way's March 2010 complete EMD default parameters. */
export function defaultParams(): EmpiricalModeDecompositionParams {
    return {
        period: 20,
        delta: 0.5,
        fraction: 0.1,
    };
}

/** Formats a numeric parameter cleanly without '-0'. */
export function formatNumber(value: number): string {
    const normalized = Object.is(value, -0) ? 0 : value;
    return String(normalized);
}

function buildMnemonic(prefix: string, params?: EmpiricalModeDecompositionParams): string {
    const period = params?.period ?? 20;
    const delta = params?.delta ?? 0.5;
    const fraction = params?.fraction ?? 0.1;
    const barComp = params?.barComponent ?? DefaultBarComponent;
    const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
    const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
    const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
    return `${prefix}(${formatNumber(period)}, ${formatNumber(delta)}, ${formatNumber(fraction)}${compSuffix})`;
}

/** Builds the primary trend mnemonic for EmpiricalModeDecomposition. */
export function empiricalModeDecompositionMnemonic(
    params?: EmpiricalModeDecompositionParams,
): string {
    return buildMnemonic('emd', params);
}

/** Builds the average-peak mnemonic for EmpiricalModeDecomposition. */
export function empiricalModeDecompositionAveragePeakMnemonic(
    params?: EmpiricalModeDecompositionParams,
): string {
    return buildMnemonic('emd-avgpeak', params);
}

/** Builds the fraction-average-peak mnemonic for EmpiricalModeDecomposition. */
export function empiricalModeDecompositionFractionAveragePeakMnemonic(
    params?: EmpiricalModeDecompositionParams,
): string {
    return buildMnemonic('emd-fpeak', params);
}

/** Builds the average-valley mnemonic for EmpiricalModeDecomposition. */
export function empiricalModeDecompositionAverageValleyMnemonic(
    params?: EmpiricalModeDecompositionParams,
): string {
    return buildMnemonic('emd-avgvalley', params);
}

/** Builds the fraction-average-valley mnemonic for EmpiricalModeDecomposition. */
export function empiricalModeDecompositionFractionAverageValleyMnemonic(
    params?: EmpiricalModeDecompositionParams,
): string {
    return buildMnemonic('emd-fvalley', params);
}
