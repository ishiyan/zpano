import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

export const DEFAULT_PERIOD0 = 20.0;
export const DEFAULT_RMS_LENGTH = 81;

/** Parameters for John F. Ehlers' JackAndJill (TASC December 2026). */
export interface JackAndJillParams {
    /** Base critical period in bars when normalized ROC is zero (>= 2.0). Default: 20. */
    period0?: number;

    /** Rolling window length used to normalize 1-bar smoother differences by RMS (integer >= 1). Default: 81. */
    rmsLength?: number;

    /** Bar component used by updateBar(); undefined defaults to Close. */
    barComponent?: BarComponent;

    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    quoteComponent?: QuoteComponent;

    /** Trade component used by updateTrade(); undefined defaults to Price. */
    tradeComponent?: TradeComponent;
}

export type Params = JackAndJillParams;

/** Returns Ehlers' December 2026 Jack and Jill default parameters. */
export function defaultParams(): JackAndJillParams {
    return {
        period0: DEFAULT_PERIOD0,
        rmsLength: DEFAULT_RMS_LENGTH,
    };
}

/** Formats a numeric parameter cleanly without '-0'. */
export function formatNumber(number: number): string {
    const normalized = Object.is(number, -0) ? 0 : number;
    return String(normalized);
}

function buildMnemonic(prefix: string, params?: JackAndJillParams): string {
    const period0 = params?.period0 ?? DEFAULT_PERIOD0;
    const rmsLength = params?.rmsLength ?? DEFAULT_RMS_LENGTH;
    const barComp = params?.barComponent ?? DefaultBarComponent;
    const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
    const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
    const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
    return `${prefix}(${formatNumber(period0)}, ${formatNumber(rmsLength)}${compSuffix})`;
}

/** Builds the primary Jack smoother mnemonic for JackAndJill. */
export function jackAndJillMnemonic(params?: JackAndJillParams): string {
    return buildMnemonic('jnj', params);
}

/** Builds the contra-adaptive Jill smoother mnemonic for JackAndJill. */
export function jackAndJillJillMnemonic(params?: JackAndJillParams): string {
    return buildMnemonic('jnj-jill', params);
}

/** Builds the Jack minus Jill oscillator mnemonic for JackAndJill. */
export function jackAndJillOscMnemonic(params?: JackAndJillParams): string {
    return buildMnemonic('jnj-osc', params);
}

/** Builds the composite (Jack, Jill) band mnemonic for JackAndJill. */
export function jackAndJillBandMnemonic(params?: JackAndJillParams): string {
    return buildMnemonic('jnj-band', params);
}
