import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

/** Selects the high-pass cutoff source mode for AutoCorrelationReversals. */
export enum AutoCorrelationReversalsSource {
    /** Cycle Analytics for Traders (2013), Listing 8-4 literal 48-bar high-pass cutoff (default). */
    Book = 'book',
    /** Research correction honoring the configured highpassPeriod parameter. */
    ConfiguredHighpass = 'configured-highpass',
}

/** Parameters for Ehlers' AutoCorrelationReversals indicator. */
export interface AutoCorrelationReversalsParams {
    /** First active correlation lag (>= 3). Default: 3. */
    minLag?: number;

    /** Last active correlation lag (>= minLag). Default: 48. */
    maxLag?: number;

    /** Pearson window length (>= 0; 0 selects lag-dependent M = lag). Default: 3. */
    averagingLength?: number;

    /** Two-pole roofing high-pass cutoff period in bars (>= 5.0). Default: 48.0. */
    highpassPeriod?: number;

    /** Two-pole SuperSmoother cutoff period in bars (>= 2.0). Default: 10.0. */
    smoothingPeriod?: number;

    /** Strict crossing count threshold (>= 0; reversal triggers when count > threshold). Default: 24. */
    signChangeThreshold?: number;

    /** Source mode: 'book' (default) or 'configured-highpass'. */
    source?: AutoCorrelationReversalsSource | 'book' | 'configured-highpass';

    /** Bar component used by updateBar(); undefined defaults to Close. */
    barComponent?: BarComponent;

    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    quoteComponent?: QuoteComponent;

    /** Trade component used by updateTrade(); undefined defaults to Price. */
    tradeComponent?: TradeComponent;
}

export type Params = AutoCorrelationReversalsParams;
export type Source = AutoCorrelationReversalsSource;

/** Returns Ehlers' 2013 Book Listing 8-4 default parameters. */
export function defaultParams(): AutoCorrelationReversalsParams {
    return {
        minLag: 3,
        maxLag: 48,
        averagingLength: 3,
        highpassPeriod: 48.0,
        smoothingPeriod: 10.0,
        signChangeThreshold: 24,
        source: AutoCorrelationReversalsSource.Book,
    };
}

/** Formats a numeric parameter cleanly without negative zero. */
export function formatNumber(number: number): string {
    const normalized = Object.is(number, -0) || number === 0 ? 0 : number;
    return `${normalized}`;
}

function buildMnemonic(
    prefix: string,
    params?: AutoCorrelationReversalsParams,
): string {
    const minLag = params?.minLag ?? 3;
    const maxLag = params?.maxLag ?? 48;
    const averagingLength = params?.averagingLength ?? 3;
    const highpassPeriod = params?.highpassPeriod ?? 48.0;
    const smoothingPeriod = params?.smoothingPeriod ?? 10.0;
    const signChangeThreshold = params?.signChangeThreshold ?? 24;
    const source = params?.source ?? AutoCorrelationReversalsSource.Book;
    const barComp = params?.barComponent ?? DefaultBarComponent;
    const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
    const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
    const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
    const sourceTag =
        source === AutoCorrelationReversalsSource.ConfiguredHighpass
            ? ', configured-highpass'
            : '';
    return `${prefix}(${minLag}, ${maxLag}, ${averagingLength}, ${formatNumber(highpassPeriod)}, ${formatNumber(smoothingPeriod)}, ${signChangeThreshold}${sourceTag}${compSuffix})`;
}

/** Builds the primary reversal mnemonic for AutoCorrelationReversals. */
export function autoCorrelationReversalsMnemonic(
    params?: AutoCorrelationReversalsParams,
): string {
    return buildMnemonic('acr', params);
}

/** Builds the sign-changes mnemonic for AutoCorrelationReversals. */
export function autoCorrelationReversalsSignChangesMnemonic(
    params?: AutoCorrelationReversalsParams,
): string {
    return buildMnemonic('acr-sc', params);
}
