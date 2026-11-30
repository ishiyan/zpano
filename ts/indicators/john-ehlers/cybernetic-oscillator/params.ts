import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

/** Parameters for Ehlers' Cybernetic Oscillator indicator (TASC June 2025). */
export interface CyberneticOscillatorParams {
    /** Second-order HighPass critical period in bars (>= 1). Fractional values are supported. Default: 30. */
    highpassLength?: number;

    /** Two-pole SuperSmoother lowpass critical period in bars (>= 1). Fractional values are supported. Default: 20. */
    lowpassLength?: number;

    /** Bar component used by updateBar(); undefined defaults to Close. */
    barComponent?: BarComponent;

    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    quoteComponent?: QuoteComponent;

    /** Trade component used by updateTrade(); undefined defaults to Price. */
    tradeComponent?: TradeComponent;
}

export type Params = CyberneticOscillatorParams;

/** Returns Ehlers' June 2025 default parameters. */
export function defaultParams(): CyberneticOscillatorParams {
    return {
        highpassLength: 30,
        lowpassLength: 20,
    };
}

/** Formats a numeric parameter cleanly without '-0'. */
export function formatNumber(number: number): string {
    const normalized = Object.is(number, -0) ? 0 : number;
    return String(normalized);
}

/** Builds the mnemonic string for Cybernetic Oscillator. */
export function cyberneticOscillatorMnemonic(params?: CyberneticOscillatorParams): string {
    const highpassLength = params?.highpassLength ?? 30;
    const lowpassLength = params?.lowpassLength ?? 20;
    const barComp = params?.barComponent ?? DefaultBarComponent;
    const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
    const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
    const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
    return `cyosc(${formatNumber(highpassLength)}, ${formatNumber(lowpassLength)}${compSuffix})`;
}
