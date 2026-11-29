import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

/** Parameters for Ehlers' Ultimate Oscillator indicator (TASC April 2025). */
export interface UltimateOscillatorParams {
    /** Short high-pass critical period in bars (>= 1). Fractional values are supported. Default: 20. */
    bandEdge?: number;

    /** Period multiplier for the long high-pass filter (>= 1.4). Fractional values are supported. Default: 2. */
    bandwidth?: number;

    /** Bar component used by updateBar(); undefined defaults to Close. */
    barComponent?: BarComponent;

    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    quoteComponent?: QuoteComponent;

    /** Trade component used by updateTrade(); undefined defaults to Price. */
    tradeComponent?: TradeComponent;
}

export type Params = UltimateOscillatorParams;

/** Returns Ehlers' April 2025 default parameters. */
export function defaultParams(): UltimateOscillatorParams {
    return {
        bandEdge: 20,
        bandwidth: 2,
    };
}

/** Formats a numeric parameter cleanly without '-0'. */
export function formatNumber(value: number): string {
    const normalized = Object.is(value, -0) ? 0 : value;
    return String(normalized);
}

/** Builds the mnemonic string for Ehlers' Ultimate Oscillator. */
export function ultimateOscillatorMnemonic(params?: UltimateOscillatorParams): string {
    const bandEdge = params?.bandEdge ?? 20;
    const bandwidth = params?.bandwidth ?? 2;
    const barComp = params?.barComponent ?? DefaultBarComponent;
    const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
    const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
    const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
    return `ulosc(${formatNumber(bandEdge)}, ${formatNumber(bandwidth)}${compSuffix})`;
}
