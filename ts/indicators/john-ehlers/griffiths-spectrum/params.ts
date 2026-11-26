import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

/** Parameters for Ehlers' GriffithsSpectrum (January 2025 article). */
export interface GriffithsSpectrumParams {
    /** Shortest evaluated integer cycle period and SuperSmoother cutoff in [3, 99]. Default: 10. */
    lowerBound?: number;

    /** Longest evaluated integer cycle period and high-pass cutoff in [4, 99], > lowerBound. Default: 40. */
    upperBound?: number;

    /** Griffiths LMS adaptive filter tap count and reciprocal step size in [2, 99]. Default: 40. */
    length?: number;

    /** Bar component used by updateBar(); undefined defaults to Close. */
    barComponent?: BarComponent;

    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    quoteComponent?: QuoteComponent;

    /** Trade component used by updateTrade(); undefined defaults to Price. */
    tradeComponent?: TradeComponent;
}

/** Returns Ehlers' January 2025 article default parameters. */
export function defaultParams(): GriffithsSpectrumParams {
    return {
        lowerBound: 10,
        upperBound: 40,
        length: 40,
    };
}

function buildMnemonic(prefix: string, params?: GriffithsSpectrumParams): string {
    const lowerBound = params?.lowerBound ?? 10;
    const upperBound = params?.upperBound ?? 40;
    const length = params?.length ?? 40;
    const barComp = params?.barComponent ?? DefaultBarComponent;
    const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
    const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
    const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
    return `${prefix}(${lowerBound}, ${upperBound}, ${length}${compSuffix})`;
}

/** Builds the primary heatmap mnemonic for GriffithsSpectrum. */
export function griffithsSpectrumMnemonic(params?: GriffithsSpectrumParams): string {
    return buildMnemonic('gs', params);
}

/** Builds the instantaneous-period mnemonic for GriffithsSpectrum. */
export function griffithsSpectrumInstantaneousPeriodMnemonic(
    params?: GriffithsSpectrumParams,
): string {
    return buildMnemonic('gs-ip', params);
}
