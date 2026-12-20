import { type BarComponent } from '../../../entities/bar-component.js';
import { type QuoteComponent } from '../../../entities/quote-component.js';
import { type TradeComponent } from '../../../entities/trade-component.js';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic.js';

/** Configures the Cyber Cycle coefficient and the input components. */
export interface InverseFisherCyberCycleParams {
    /** Coefficient in (0, 1] whose pole (1 - alpha) is below one. Default: 0.07. */
    alpha?: number;
    /** Bar input component, defaulting to Close. */
    barComponent?: BarComponent;
    /** Quote input component, defaulting to Mid. */
    quoteComponent?: QuoteComponent;
    /** Trade input component, defaulting to Price. */
    tradeComponent?: TradeComponent;
}

/** Returns the default IFCC parameters. */
export function defaultParams(): { alpha: number } {
    return { alpha: 0.07 };
}

/** Returns the mnemonic for the specified parameters. */
export function inverseFisherCyberCycleMnemonic(params: InverseFisherCyberCycleParams = {}): string {
    const { alpha = defaultParams().alpha, barComponent, quoteComponent, tradeComponent } = params;
    return `ifcc(${alpha}${componentTripleMnemonic(barComponent, quoteComponent, tradeComponent)})`;
}
