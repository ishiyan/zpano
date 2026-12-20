import { BarComponent } from '../../../entities/bar-component.js';
import { QuoteComponent } from '../../../entities/quote-component.js';
import { TradeComponent } from '../../../entities/trade-component.js';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic.js';

/** Parameters for Ehlers' RSI with Noise Elimination Technology. */
export interface RsiNetParams {
    /** Number of consecutive price changes (at least one, default 14). */
    rsiLength?: number;
    /** Number of valid MyRSIs ranked against time (2 through 100, default 14). */
    netLength?: number;
    /** Bar component, defaulting to Close. */
    barComponent?: BarComponent;
    /** Quote component, defaulting to Mid. */
    quoteComponent?: QuoteComponent;
    /** Trade component, defaulting to Price. */
    tradeComponent?: TradeComponent;
}

/** Returns Ehlers' December 2020 defaults. */
export function defaultParams(): Required<Pick<RsiNetParams, 'rsiLength' | 'netLength'>> {
    return { rsiLength: 14, netLength: 14 };
}

/** Returns the configured RSI NET mnemonic. */
export function rsiNetMnemonic(params: RsiNetParams): string {
    const defaults = defaultParams();
    const { rsiLength = defaults.rsiLength, netLength = defaults.netLength } = params;
    const suffix = componentTripleMnemonic(params.barComponent, params.quoteComponent, params.tradeComponent);
    return `rsin(${rsiLength}, ${netLength}${suffix})`;
}
