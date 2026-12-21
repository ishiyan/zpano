import { type BarComponent } from '../../../entities/bar-component.js';
import { type QuoteComponent } from '../../../entities/quote-component.js';
import { type TradeComponent } from '../../../entities/trade-component.js';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic.js';

/** Parameters for Ehlers' Rocket RSI. */
export interface RocketRsiParams {
    /** Real SuperSmoother period (at least 3, default 8). */
    smoothLength?: number;
    /** Number of filtered changes (at least 1, default 10). Momentum uses this length minus one. */
    rsiLength?: number;
    /** Bar component, defaulting to Close. */
    barComponent?: BarComponent;
    /** Quote component, defaulting to Mid. */
    quoteComponent?: QuoteComponent;
    /** Trade component, defaulting to Price. */
    tradeComponent?: TradeComponent;
}

/** Returns Ehlers' May 2018 defaults. */
export function defaultParams(): Required<Pick<RocketRsiParams, 'smoothLength' | 'rsiLength'>> {
    return { smoothLength: 8, rsiLength: 10 };
}

/** Returns the configured Rocket RSI mnemonic. */
export function rocketRsiMnemonic(params: RocketRsiParams): string {
    const defaults = defaultParams();
    const { smoothLength = defaults.smoothLength, rsiLength = defaults.rsiLength } = params;
    const suffix = componentTripleMnemonic(params.barComponent, params.quoteComponent, params.tradeComponent);
    return "rorsi(" + smoothLength + ", " + rsiLength + suffix + ")";
}
