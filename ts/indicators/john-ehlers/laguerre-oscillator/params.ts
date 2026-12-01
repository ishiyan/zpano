import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

/** Parameters for Ehlers' Laguerre Oscillator (Technical Analysis of Stocks & Commodities, July 2025). */
export interface LaguerreOscillatorParams {
    /** Critical period in bars for the L0 Ultimate Smoother stage (>= 1). Default: 30. */
    length?: number;

    /** First-order Laguerre allpass stage coefficient in [0, 1). Default: 0.5. */
    gamma?: number;

    /** Bar component used by updateBar(); undefined defaults to Close. */
    barComponent?: BarComponent;

    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    quoteComponent?: QuoteComponent;

    /** Trade component used by updateTrade(); undefined defaults to Price. */
    tradeComponent?: TradeComponent;
}

export type Params = LaguerreOscillatorParams;

/** Returns Ehlers' July 2025 TASC default parameters. */
export function defaultParams(): LaguerreOscillatorParams {
    return {
        length: 30,
        gamma: 0.5,
    };
}

/** Formats a numeric parameter cleanly without '-0'. */
export function formatNumber(number: number): string {
    const normalized = Object.is(number, -0) ? 0 : number;
    return String(normalized);
}

/** Builds the Laguerre Oscillator mnemonic. */
export function laguerreOscillatorMnemonic(params?: LaguerreOscillatorParams): string {
    const length = params?.length ?? 30;
    const gamma = params?.gamma ?? 0.5;
    const barComp = params?.barComponent ?? DefaultBarComponent;
    const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
    const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
    const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
    return `lgosc(${formatNumber(length)}, ${formatNumber(gamma)}${compSuffix})`;
}
