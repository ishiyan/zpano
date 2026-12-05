import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

export const DEFAULT_WINDOW = 20;
export const DEFAULT_BANDWIDTH = 0.25;

/** Parameters for Ehlers' AutoTuneFilter indicator (TASC May 2026). */
export interface AutoTuneFilterParams {
    /** Highpass critical period and rolling autocorrelation window in bars (>= 2). Default: 20. */
    window?: number;

    /** Fractional bandpass width satisfying 0 < bandwidth < 0.5. Default: 0.25. */
    bandwidth?: number;

    /** Bar component used by updateBar(); undefined defaults to Close. */
    barComponent?: BarComponent;

    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    quoteComponent?: QuoteComponent;

    /** Trade component used by updateTrade(); undefined defaults to Price. */
    tradeComponent?: TradeComponent;
}

export type Params = AutoTuneFilterParams;

/** Returns Ehlers' May 2026 TASC default parameters (`window: 20, bandwidth: 0.25`). */
export function defaultParams(): AutoTuneFilterParams {
    return {
        window: DEFAULT_WINDOW,
        bandwidth: DEFAULT_BANDWIDTH,
    };
}

/** Formats a numeric parameter cleanly without negative zero. */
export function formatNumber(number: number): string {
    const normalized = Object.is(number, -0) || number === 0 ? 0 : number;
    return `${normalized}`;
}

function buildMnemonic(
    prefix: string,
    params?: AutoTuneFilterParams,
): string {
    const window = params?.window ?? DEFAULT_WINDOW;
    const bandwidth = params?.bandwidth ?? DEFAULT_BANDWIDTH;
    const barComp = params?.barComponent ?? DefaultBarComponent;
    const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
    const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
    const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
    return `${prefix}(${window}, ${formatNumber(bandwidth)}${compSuffix})`;
}

/** Builds the primary bandpass mnemonic for AutoTuneFilter. */
export function autoTuneFilterMnemonic(params?: AutoTuneFilterParams): string {
    return buildMnemonic('autf', params);
}

/** Builds the two-bar bandpass ROC mnemonic for AutoTuneFilter. */
export function autoTuneFilterRocMnemonic(params?: AutoTuneFilterParams): string {
    return buildMnemonic('autf-roc', params);
}

/** Builds the dominant cycle mnemonic for AutoTuneFilter. */
export function autoTuneFilterDominantCycleMnemonic(params?: AutoTuneFilterParams): string {
    return buildMnemonic('autf-dc', params);
}

/** Builds the minimum correlation mnemonic for AutoTuneFilter. */
export function autoTuneFilterMinCorrMnemonic(params?: AutoTuneFilterParams): string {
    return buildMnemonic('autf-mincorr', params);
}

/** Builds the two-pole highpass filter mnemonic for AutoTuneFilter. */
export function autoTuneFilterFiltMnemonic(params?: AutoTuneFilterParams): string {
    return buildMnemonic('autf-filt', params);
}
