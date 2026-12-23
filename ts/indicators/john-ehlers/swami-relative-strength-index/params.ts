import { BarComponent } from '../../../entities/bar-component.js';
import { QuoteComponent } from '../../../entities/quote-component.js';
import { TradeComponent } from '../../../entities/trade-component.js';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic.js';

/** The published Swami RSI calculation to use. */
export type SwamiRelativeStrengthIndexVariant = 'classic_2012' | 'roofed_2013';

/** Configuration for Ehlers' Swami Relative Strength Index. */
export interface SwamiRelativeStrengthIndexParams {
    /** First period. Defaults to 5 for the roofed variant or 12 for classic. */
    minPeriod?: number;
    /** Last period, inclusive. */
    maxPeriod?: number;
    variant?: SwamiRelativeStrengthIndexVariant;
    /** The classic EMA weight and contrast. */
    alpha?: number;
    contrast?: number;
    /** The roofed low-pass and high-pass cycle periods. */
    shortestCyclePeriod?: number;
    longestCyclePeriod?: number;
    barComponent?: BarComponent;
    quoteComponent?: QuoteComponent;
    tradeComponent?: TradeComponent;
}

/** Return the defaults, with the minimum resolved at construction. */
export function defaultParams(): Required<Omit<SwamiRelativeStrengthIndexParams, 'minPeriod' | 'barComponent' | 'quoteComponent' | 'tradeComponent'>> {
    return { maxPeriod: 48, variant: 'roofed_2013', alpha: 0.33, contrast: 4, shortestCyclePeriod: 10, longestCyclePeriod: 48 };
}

/** Build the SWARSI mnemonic using the active variant's parameters. */
export function swamiRelativeStrengthIndexMnemonic(params: SwamiRelativeStrengthIndexParams): string {
    const defaults = defaultParams();
    const {
        variant = defaults.variant, maxPeriod = defaults.maxPeriod,
        alpha = defaults.alpha, contrast = defaults.contrast,
        shortestCyclePeriod = defaults.shortestCyclePeriod, longestCyclePeriod = defaults.longestCyclePeriod,
    } = params;
    const classic = variant === 'classic_2012';
    const minimum = params.minPeriod ?? (classic ? 12 : 5);
    const suffix = componentTripleMnemonic(params.barComponent, params.quoteComponent, params.tradeComponent);
    return classic
        ? `swarsi(2012, ${minimum}, ${maxPeriod}, ${alpha}, ${contrast}${suffix})`
        : `swarsi(2013, ${minimum}, ${maxPeriod}, ${shortestCyclePeriod}, ${longestCyclePeriod}${suffix})`;
}
