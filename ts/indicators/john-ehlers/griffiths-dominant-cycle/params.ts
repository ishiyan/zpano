import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

/** Parameters for Ehlers' GriffithsDominantCycle (January 2025 article). */
export interface GriffithsDominantCycleParams {
    /** Shortest evaluated integer cycle period and SuperSmoother cutoff in [3, 199], < upperBound. Default: 18. */
    lowerBound?: number;

    /** Longest evaluated integer cycle period and high-pass cutoff in [4, 200], > lowerBound. Default: 40. */
    upperBound?: number;

    /** Griffiths LMS adaptive filter tap count and reciprocal step size in [2, 200]. Default: 40. */
    length?: number;

    /** Bar component used by updateBar(); undefined defaults to Close. */
    barComponent?: BarComponent;

    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    quoteComponent?: QuoteComponent;

    /** Trade component used by updateTrade(); undefined defaults to Price. */
    tradeComponent?: TradeComponent;
}

/** Returns Ehlers' January 2025 article default parameters. */
export function defaultParams(): GriffithsDominantCycleParams {
    return {
        lowerBound: 18,
        upperBound: 40,
        length: 40,
    };
}

/** Builds the mnemonic for GriffithsDominantCycle. */
export function griffithsDominantCycleMnemonic(params?: GriffithsDominantCycleParams): string {
    const lowerBound = params?.lowerBound ?? 18;
    const upperBound = params?.upperBound ?? 40;
    const length = params?.length ?? 40;
    const barComp = params?.barComponent ?? DefaultBarComponent;
    const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
    const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
    const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
    return `gdc(${lowerBound}, ${upperBound}, ${length}${compSuffix})`;
}
