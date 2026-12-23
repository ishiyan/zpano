import { BarComponent } from '../../../entities/bar-component.js';
import { QuoteComponent } from '../../../entities/quote-component.js';
import { TradeComponent } from '../../../entities/trade-component.js';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic.js';

/** The published Swami Stochastic calculation to use. */
export type SwamiStochasticVariant = 'classic_2012' | 'roofed_2013';

/** Configuration for Ehlers' Swami Stochastic. */
export interface SwamiStochasticParams {
    /** First period. Defaults to 5 for the roofed variant or 6 for classic. */
    minPeriod?: number;
    /** Last period, inclusive. */
    maxPeriod?: number;
    variant?: SwamiStochasticVariant;
    /** The classic numerator/range and output EMA weights. */
    rangeAlpha?: number;
    outputAlpha?: number;
    /** The roofed low-pass and high-pass cycle periods. */
    shortestCyclePeriod?: number;
    longestCyclePeriod?: number;
    barComponent?: BarComponent;
    quoteComponent?: QuoteComponent;
    tradeComponent?: TradeComponent;
}

/** Return the defaults, with the minimum resolved at construction. */
export function defaultParams(): Required<Omit<SwamiStochasticParams, 'minPeriod' | 'barComponent' | 'quoteComponent' | 'tradeComponent'>> {
    return { maxPeriod: 48, variant: 'roofed_2013', rangeAlpha: 0.5, outputAlpha: 0.2, shortestCyclePeriod: 10, longestCyclePeriod: 48 };
}

/** Build the SWASTO mnemonic using the active variant's parameters. */
export function swamiStochasticMnemonic(params: SwamiStochasticParams): string {
    const defaults = defaultParams();
    const {
        variant = defaults.variant, maxPeriod = defaults.maxPeriod,
        rangeAlpha = defaults.rangeAlpha, outputAlpha = defaults.outputAlpha,
        shortestCyclePeriod = defaults.shortestCyclePeriod, longestCyclePeriod = defaults.longestCyclePeriod,
    } = params;
    const classic = variant === 'classic_2012';
    const minimum = params.minPeriod ?? (classic ? 6 : 5);
    const suffix = componentTripleMnemonic(params.barComponent, params.quoteComponent, params.tradeComponent);
    return classic
        ? `swasto(2012, ${minimum}, ${maxPeriod}, ${rangeAlpha}, ${outputAlpha}${suffix})`
        : `swasto(2013, ${minimum}, ${maxPeriod}, ${shortestCyclePeriod}, ${longestCyclePeriod}${suffix})`;
}
