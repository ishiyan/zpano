import { type BarComponent } from '../../../entities/bar-component.js';
import { type QuoteComponent } from '../../../entities/quote-component.js';
import { type TradeComponent } from '../../../entities/trade-component.js';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic.js';

/** Parameters for Ehlers' My RSI. */
export interface MyRsiParams {
    /** Real SuperSmoother period (at least 3, default 8). */
    smoothLength?: number;
    /** Number of filtered changes (at least 1, default 10). */
    rsiLength?: number;
    /** Bar component, defaulting to Close. */
    barComponent?: BarComponent;
    /** Quote component, defaulting to Mid. */
    quoteComponent?: QuoteComponent;
    /** Trade component, defaulting to Price. */
    tradeComponent?: TradeComponent;
}

/** Returns Ehlers' May 2018 defaults. */
export function defaultParams(): Required<Pick<MyRsiParams, 'smoothLength' | 'rsiLength'>> {
    return { smoothLength: 8, rsiLength: 10 };
}

/** Returns the configured My RSI mnemonic. */
export function myRsiMnemonic(params: MyRsiParams): string {
    const defaults = defaultParams();
    const { smoothLength = defaults.smoothLength, rsiLength = defaults.rsiLength } = params;
    const suffix = componentTripleMnemonic(params.barComponent, params.quoteComponent, params.tradeComponent);
    return "myrsi(" + smoothLength + ", " + rsiLength + suffix + ")";
}
