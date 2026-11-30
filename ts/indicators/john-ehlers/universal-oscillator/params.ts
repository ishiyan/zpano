import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

/** Parameters for Ehlers' Universal Oscillator indicator (TASC January 2015). */
export interface UniversalOscillatorParams {
    /** SuperSmoother critical period in bars (>= 2). Fractional values are supported. Default: 20. */
    bandEdge?: number;

    /** Bar component used by updateBar(); undefined defaults to Close. */
    barComponent?: BarComponent;

    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    quoteComponent?: QuoteComponent;

    /** Trade component used by updateTrade(); undefined defaults to Price. */
    tradeComponent?: TradeComponent;
}

export type Params = UniversalOscillatorParams;

/** Returns Ehlers' January 2015 default parameters. */
export function defaultParams(): UniversalOscillatorParams {
    return {
        bandEdge: 20,
    };
}

/** Formats a numeric parameter cleanly without '-0'. */
export function formatNumber(number: number): string {
    const normalized = Object.is(number, -0) ? 0 : number;
    return String(normalized);
}

/** Builds the mnemonic string for Universal Oscillator. */
export function universalOscillatorMnemonic(params?: UniversalOscillatorParams): string {
    const bandEdge = params?.bandEdge ?? 20;
    const barComp = params?.barComponent ?? DefaultBarComponent;
    const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
    const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
    const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
    return `unosc(${formatNumber(bandEdge)}${compSuffix})`;
}
