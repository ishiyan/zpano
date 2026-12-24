import { type BarComponent } from '../../../entities/bar-component.js';
import { type QuoteComponent } from '../../../entities/quote-component.js';
import { type TradeComponent } from '../../../entities/trade-component.js';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic.js';

/** Configures the Reverse EMA and its input components. */
export interface ReverseEmaParams {
    /** New-sample weight and final subtraction gain. Must be finite and in (0, 1]. Default is 0.1. */
    alpha?: number;
    /** Bar input component, defaulting to close and omitted from the mnemonic when default. */
    barComponent?: BarComponent;
    /** Quote input component, defaulting to mid and omitted from the mnemonic when default. */
    quoteComponent?: QuoteComponent;
    /** Trade input component, defaulting to price and omitted from the mnemonic when default. */
    tradeComponent?: TradeComponent;
}

/** Returns the mnemonic for the specified parameters. */
export function reverseEmaMnemonic(params: ReverseEmaParams = {}): string {
    const { alpha = defaultParams().alpha, barComponent, quoteComponent, tradeComponent } = params;
    return `reema(${alpha}${componentTripleMnemonic(barComponent, quoteComponent, tradeComponent)})`;
}

/** Returns Ehlers' default Reverse EMA parameters. */
export function defaultParams(): { alpha: number } {
    return { alpha: 0.1 };
}
