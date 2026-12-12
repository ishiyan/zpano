import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

export const DEFAULT_LENGTH = 20;
export const DEFAULT_SMOOTH_PERIOD = 8.0;
export const DEFAULT_TRIGGER_PERIOD = 4.0;

/** Parameters for John F. Ehlers' ReversionIndex (TASC January 2026). */
export interface ReversionIndexParams {
    /** Number of 1-bar differences in the displacement window (integer >= 1). Default: 20. */
    length?: number;

    /** Critical period of the primary 2-pole SuperSmoother (> 0). Default: 8. */
    smoothPeriod?: number;

    /** Critical period of the faster trigger 2-pole SuperSmoother (> 0). Default: 4. */
    triggerPeriod?: number;

    /** Bar component used by updateBar(); undefined defaults to Close. */
    barComponent?: BarComponent;

    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    quoteComponent?: QuoteComponent;

    /** Trade component used by updateTrade(); undefined defaults to Price. */
    tradeComponent?: TradeComponent;
}

export type Params = ReversionIndexParams;

/** Returns Ehlers' January 2026 TASC Reversion Index default parameters. */
export function defaultParams(): ReversionIndexParams {
    return {
        length: DEFAULT_LENGTH,
        smoothPeriod: DEFAULT_SMOOTH_PERIOD,
        triggerPeriod: DEFAULT_TRIGGER_PERIOD,
    };
}

/** Formats a numeric parameter cleanly without '-0'. */
export function formatNumber(number: number): string {
    const normalized = Object.is(number, -0) ? 0 : number;
    return String(normalized);
}

function buildMnemonic(prefix: string, params?: ReversionIndexParams): string {
    const length = params?.length ?? DEFAULT_LENGTH;
    const smoothPeriod = params?.smoothPeriod ?? DEFAULT_SMOOTH_PERIOD;
    const triggerPeriod = params?.triggerPeriod ?? DEFAULT_TRIGGER_PERIOD;
    const barComp = params?.barComponent ?? DefaultBarComponent;
    const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
    const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
    const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
    return `${prefix}(${formatNumber(length)}, ${formatNumber(smoothPeriod)}, ${formatNumber(triggerPeriod)}${compSuffix})`;
}

/** Builds the primary ratio mnemonic for ReversionIndex. */
export function reversionIndexMnemonic(params?: ReversionIndexParams): string {
    return buildMnemonic('revi', params);
}

/** Builds the primary SuperSmoother mnemonic for ReversionIndex. */
export function reversionIndexSmoothMnemonic(params?: ReversionIndexParams): string {
    return buildMnemonic('revi-smooth', params);
}

/** Builds the faster trigger SuperSmoother mnemonic for ReversionIndex. */
export function reversionIndexTriggerMnemonic(params?: ReversionIndexParams): string {
    return buildMnemonic('revi-trigger', params);
}

/** Builds the composite (Smooth, Trigger) band mnemonic for ReversionIndex. */
export function reversionIndexBandMnemonic(params?: ReversionIndexParams): string {
    return buildMnemonic('revi-band', params);
}
