import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

/** Parameters for Ehlers' Synthetic Oscillator indicator (TASC April 2026). */
export interface SyntheticOscillatorParams {
    /** SuperSmoother critical period and minimum measured dominant cycle in bars (>= 1, <= upperBound). Default: 15. */
    lowerBound?: number;

    /** Measurement high-pass critical period and maximum measured dominant cycle in bars (>= 1, >= lowerBound). Default: 25. */
    upperBound?: number;

    /** Declared TradeStation compatibility length parameter (integer >= 1). Default: 4. */
    length?: number;

    /** Bar component used by updateBar(); undefined defaults to Close. */
    barComponent?: BarComponent;

    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    quoteComponent?: QuoteComponent;

    /** Trade component used by updateTrade(); undefined defaults to Price. */
    tradeComponent?: TradeComponent;
}

export type Params = SyntheticOscillatorParams;

/** Returns Ehlers' April 2026 default parameters. */
export function defaultParams(): SyntheticOscillatorParams {
    return {
        lowerBound: 15,
        upperBound: 25,
        length: 4,
    };
}

/** Formats a numeric parameter cleanly without '-0'. */
export function formatNumber(number: number): string {
    const normalized = Object.is(number, -0) ? 0 : number;
    return String(normalized);
}

/** Builds the mnemonic string for Synthetic Oscillator. */
export function syntheticOscillatorMnemonic(params?: SyntheticOscillatorParams): string {
    const lowerBound = params?.lowerBound ?? 15;
    const upperBound = params?.upperBound ?? 25;
    const length = params?.length ?? 4;
    const barComp = params?.barComponent ?? DefaultBarComponent;
    const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
    const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
    const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
    return `syosc(${formatNumber(lowerBound)}, ${formatNumber(upperBound)}, ${length}${compSuffix})`;
}
