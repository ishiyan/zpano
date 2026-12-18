import { BarComponent } from '../../../entities/bar-component.js';
import { QuoteComponent } from '../../../entities/quote-component.js';
import { TradeComponent } from '../../../entities/trade-component.js';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic.js';

/** Parameters for Ehlers' Even Better Sinewave (EBS). */
export interface EvenBetterSinewaveParams {
    /** High-pass cutoff period in bars. Must be finite and at least 5. Default: 40. */
    duration?: number;

    /** SuperSmoother period in bars. Must be finite and at least 2. Default: 10. */
    smoothingPeriod?: number;

    /** Bar input. If unset, Close is used and omitted from the mnemonic. */
    barComponent?: BarComponent;

    /** Quote input. If unset, Mid is used and omitted from the mnemonic. */
    quoteComponent?: QuoteComponent;

    /** Trade input. If unset, Price is used and omitted from the mnemonic. */
    tradeComponent?: TradeComponent;
}

/** Builds the Even Better Sinewave mnemonic. */
export function evenBetterSinewaveMnemonic(params: EvenBetterSinewaveParams = {}): string {
    const defaults = defaultParams();
    const { duration = defaults.duration, smoothingPeriod = defaults.smoothingPeriod } = params;
    const suffix = componentTripleMnemonic(params.barComponent, params.quoteComponent, params.tradeComponent);
    return `ebs(${duration}, ${smoothingPeriod}${suffix})`;
}

/** Returns the defaults from Ehlers' Chapter 12, Listing 12-1. */
export function defaultParams() {
    return { duration: 40, smoothingPeriod: 10 };
}
