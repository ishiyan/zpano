import { BarComponent } from '../../../entities/bar-component.js';
import { QuoteComponent } from '../../../entities/quote-component.js';
import { TradeComponent } from '../../../entities/trade-component.js';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic.js';

/** Parameters for Ehlers' Hilbert Transformer Indicator (HTI). */
export interface HilbertTransformerIndicatorParams {
    /** High-pass cutoff in bars, at least 5. Default: 48. */
    highpassPeriod?: number;
    /** Roofing SuperSmoother period in bars, at least 2. Default: 20. */
    smoothingPeriod?: number;
    /** Final SuperSmoother period in bars, at least 2. Default: 10. */
    quadraturePeriod?: number;
    /** Apply the final SuperSmoother to normalized quadrature. Default: true. */
    smoothImaginary?: boolean;
    /** Bar input, defaulting to Close. */
    barComponent?: BarComponent;
    /** Quote input, defaulting to Mid. */
    quoteComponent?: QuoteComponent;
    /** Trade input, defaulting to Price. */
    tradeComponent?: TradeComponent;
}

/** Returns the defaults from Chapter 14, Listing 14-3. */
export function defaultParams() {
    return { highpassPeriod: 48, smoothingPeriod: 20, quadraturePeriod: 10, smoothImaginary: true };
}

/** Builds the indicator mnemonic for the given parameters. */
export function hilbertTransformerIndicatorMnemonic(params: HilbertTransformerIndicatorParams): string {
    const defaults = defaultParams();
    const {
        highpassPeriod = defaults.highpassPeriod, smoothingPeriod = defaults.smoothingPeriod,
        quadraturePeriod = defaults.quadraturePeriod, smoothImaginary = defaults.smoothImaginary,
    } = params;
    const suffix = componentTripleMnemonic(params.barComponent, params.quoteComponent, params.tradeComponent);
    return `hti(${highpassPeriod}, ${smoothingPeriod}, ${quadraturePeriod}, ${smoothImaginary}${suffix})`;
}
