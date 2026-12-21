import { type BarComponent } from '../../../entities/bar-component.js';
import { type QuoteComponent } from '../../../entities/quote-component.js';
import { type TradeComponent } from '../../../entities/trade-component.js';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic.js';

/** Parameters for Ehlers' Modified Relative Strength Index. */
export interface ModifiedRelativeStrengthIndexParams {
    /** Number of filtered changes (at least 1, default 10). */
    length?: number;
    /** Real two-pole high-pass period (at least 5, default 48). */
    highpassPeriod?: number;
    /** Real SuperSmoother period shared by both stages (at least 2, default 10). */
    smoothingPeriod?: number;
    /** Bar component, defaulting to Close. */
    barComponent?: BarComponent;
    /** Quote component, defaulting to Mid. */
    quoteComponent?: QuoteComponent;
    /** Trade component, defaulting to Price. */
    tradeComponent?: TradeComponent;
}

/** Returns Ehlers' Listing 7-5 defaults. */
export function defaultParams(): Required<Pick<ModifiedRelativeStrengthIndexParams, 'length' | 'highpassPeriod' | 'smoothingPeriod'>> {
    return { length: 10, highpassPeriod: 48, smoothingPeriod: 10 };
}

/** Returns the configured Modified Relative Strength Index mnemonic. */
export function modifiedRelativeStrengthIndexMnemonic(params: ModifiedRelativeStrengthIndexParams): string {
    const defaults = defaultParams();
    const { length = defaults.length, highpassPeriod = defaults.highpassPeriod, smoothingPeriod = defaults.smoothingPeriod } = params;
    const suffix = componentTripleMnemonic(params.barComponent, params.quoteComponent, params.tradeComponent);
    return `modrsi(${length}, ${highpassPeriod}, ${smoothingPeriod}${suffix})`;
}
