import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component.js';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component.js';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component.js';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic.js';

/** Parameters for Ehlers' Continuation Index (CONI). */
export interface ContinuationIndexParams {
    /** Stage retention coefficient in [0, 1). Default: 0.8. */
    gamma?: number;

    /** Number of stages, an integer from 1 to 10. Default: 8. */
    order?: number;

    /** Positive normalization window and slow filter period. Default: 40. */
    length?: number;

    /** Bar input. If unset, Close is used and omitted from the mnemonic. */
    barComponent?: BarComponent;

    /** Quote input. If unset, Mid is used and omitted from the mnemonic. */
    quoteComponent?: QuoteComponent;

    /** Trade input. If unset, Price is used and omitted from the mnemonic. */
    tradeComponent?: TradeComponent;
}

/** Builds the Continuation Index mnemonic. */
export function continuationIndexMnemonic(params: ContinuationIndexParams = {}): string {
    const defaults = defaultParams();
    const { gamma = defaults.gamma, order = defaults.order, length = defaults.length } = params;
    const gammaText = gamma > 0 && gamma < 1e-4 ? gamma.toExponential() : String(gamma);
    const suffix = componentTripleMnemonic(
        params.barComponent ?? DefaultBarComponent,
        params.quoteComponent ?? DefaultQuoteComponent,
        params.tradeComponent ?? DefaultTradeComponent,
    );
    return `coni(${gammaText}, ${order}, ${length}${suffix})`;
}

/** Returns Ehlers' September 2025 article defaults. */
export function defaultParams() {
    return { gamma: 0.8, order: 8, length: 40 };
}
