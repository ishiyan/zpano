import { BarComponent } from '../../../entities/bar-component.js';
import { QuoteComponent } from '../../../entities/quote-component.js';
import { TradeComponent } from '../../../entities/trade-component.js';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic.js';

/** Configure the inclusive period bank, roofing cutoffs, and input components. */
export interface SwamiConvolutionParams {
    minPeriod?: number;
    maxPeriod?: number;
    shortestCyclePeriod?: number;
    longestCyclePeriod?: number;
    barComponent?: BarComponent;
    quoteComponent?: QuoteComponent;
    tradeComponent?: TradeComponent;
}

/** Return the Listing 13-1 defaults. */
export function defaultParams(): Required<Omit<SwamiConvolutionParams, 'barComponent' | 'quoteComponent' | 'tradeComponent'>> {
    return { minPeriod: 3, maxPeriod: 48, shortestCyclePeriod: 40, longestCyclePeriod: 80 };
}

/** Format the SWACON mnemonic and its input component suffix. */
export function swamiConvolutionMnemonic(params: SwamiConvolutionParams): string {
    const defaults = defaultParams();
    const {
        minPeriod = defaults.minPeriod, maxPeriod = defaults.maxPeriod,
        shortestCyclePeriod = defaults.shortestCyclePeriod, longestCyclePeriod = defaults.longestCyclePeriod,
    } = params;
    const suffix = componentTripleMnemonic(params.barComponent, params.quoteComponent, params.tradeComponent);
    return `swacon(${minPeriod}, ${maxPeriod}, ${shortestCyclePeriod}, ${longestCyclePeriod}${suffix})`;
}
