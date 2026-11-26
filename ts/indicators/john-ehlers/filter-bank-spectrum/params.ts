import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

/** Parameters for Ehlers' FilterBankSpectrum (March 2008 article). */
export interface FilterBankSpectrumParams {
    /** Shortest evaluated integer cycle period in bars (>= 8). Default: 8. */
    minPeriod?: number;

    /** Longest evaluated integer cycle period in bars (>= minPeriod). Default: 50. */
    maxPeriod?: number;

    /** Shortest integer cycle period included in the 3 dB centroid calculation ([minPeriod, maxPeriod]). Default: 10. */
    centroidMinPeriod?: number;

    /** Single-pole high-pass filter cutoff period in bars (> 4.0). Default: 40. */
    highpassPeriod?: number;

    /** Rolling median window length applied to raw centroid periods (>= 1). Default: 10. */
    medianLength?: number;

    /** Steady-state fractional bandpass filter bandwidth parameter in (0.0, 0.5]. Default: 0.15. */
    bandwidth?: number;

    /** Bar component used by updateBar(); undefined defaults to Close. */
    barComponent?: BarComponent;

    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    quoteComponent?: QuoteComponent;

    /** Trade component used by updateTrade(); undefined defaults to Price. */
    tradeComponent?: TradeComponent;
}

/** Returns Ehlers' March 2008 article default parameters. */
export function defaultParams(): FilterBankSpectrumParams {
    return {
        minPeriod: 8,
        maxPeriod: 50,
        centroidMinPeriod: 10,
        highpassPeriod: 40,
        medianLength: 10,
        bandwidth: 0.15,
    };
}

/** Formats a numeric parameter cleanly without negative zero. */
export function formatNumber(value: number): string {
    const normalized = value === 0 ? 0 : value;
    return String(normalized);
}

function buildMnemonic(prefix: string, params?: FilterBankSpectrumParams): string {
    const minPeriod = params?.minPeriod ?? 8;
    const maxPeriod = params?.maxPeriod ?? 50;
    const centroidMinPeriod = params?.centroidMinPeriod ?? 10;
    const highpassPeriod = params?.highpassPeriod ?? 40;
    const medianLength = params?.medianLength ?? 10;
    const bandwidth = params?.bandwidth ?? 0.15;
    const barComp = params?.barComponent ?? DefaultBarComponent;
    const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
    const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
    const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
    return `${prefix}(${minPeriod}, ${maxPeriod}, ${centroidMinPeriod}, ${formatNumber(highpassPeriod)}, ${medianLength}, ${formatNumber(bandwidth)}${compSuffix})`;
}

/** Builds the primary heatmap mnemonic for FilterBankSpectrum. */
export function filterBankSpectrumMnemonic(params?: FilterBankSpectrumParams): string {
    return buildMnemonic('fbs', params);
}

/** Builds the dominant-cycle mnemonic for FilterBankSpectrum. */
export function filterBankSpectrumDominantCycleMnemonic(params?: FilterBankSpectrumParams): string {
    return buildMnemonic('fbs-dc', params);
}

/** Builds the tuned sine mnemonic for FilterBankSpectrum. */
export function filterBankSpectrumSineMnemonic(params?: FilterBankSpectrumParams): string {
    return buildMnemonic('fbs-sine', params);
}

/** Builds the tuned cosine mnemonic for FilterBankSpectrum. */
export function filterBankSpectrumCosineMnemonic(params?: FilterBankSpectrumParams): string {
    return buildMnemonic('fbs-cosine', params);
}
