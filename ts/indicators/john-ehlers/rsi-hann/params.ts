import { BarComponent } from '../../../entities/bar-component.js';
import { QuoteComponent } from '../../../entities/quote-component.js';
import { TradeComponent } from '../../../entities/trade-component.js';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic.js';

/** Parameters for Ehlers' RSI with Hann windowing. */
export interface RsiHannParams {
    /** Number of consecutive price differences to weigh (at least one, default 14). */
    length?: number;
    /** Bar component, defaulting to Close. */
    barComponent?: BarComponent;
    /** Quote component, defaulting to Mid. */
    quoteComponent?: QuoteComponent;
    /** Trade component, defaulting to Price. */
    tradeComponent?: TradeComponent;
}

/** Returns Ehlers' January 2022 defaults. */
export function defaultParams(): Required<Pick<RsiHannParams, 'length'>> {
    return { length: 14 };
}

/** Returns the configured RSI Hann mnemonic. */
export function rsiHannMnemonic(params: RsiHannParams): string {
    const suffix = componentTripleMnemonic(params.barComponent, params.quoteComponent, params.tradeComponent);
    return `rsih(${params.length ?? defaultParams().length}${suffix})`;
}
