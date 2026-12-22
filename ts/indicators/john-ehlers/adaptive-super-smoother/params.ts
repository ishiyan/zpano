import { type BarComponent } from '../../../entities/bar-component.js';
import { type QuoteComponent } from '../../../entities/quote-component.js';
import { type TradeComponent } from '../../../entities/trade-component.js';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic.js';

/** Parameters for Ehlers' Adaptive SuperSmoother (ADASUS). */
export interface AdaptiveSuperSmootherParams {
    /** Finite positive base critical period. Default is 20. */
    period0?: number;
    /** Positive integer RMS window length. Default is 81. */
    rmsLength?: number;
    /** Input components default to Close, Mid, and Price respectively. */
    barComponent?: BarComponent;
    quoteComponent?: QuoteComponent;
    tradeComponent?: TradeComponent;
}

/** Return the September 2026 article defaults. */
export function defaultParams(): Required<Pick<AdaptiveSuperSmootherParams, 'period0' | 'rmsLength'>> {
    return { period0: 20, rmsLength: 81 };
}

/** Format the mnemonic, omitting default components. */
export function adaptiveSuperSmootherMnemonic(params: AdaptiveSuperSmootherParams = {}): string {
    const defaults = defaultParams();
    const period0 = params.period0 ?? defaults.period0;
    const rmsLength = params.rmsLength ?? defaults.rmsLength;
    const suffix = componentTripleMnemonic(params.barComponent, params.quoteComponent, params.tradeComponent);
    return `adasus(${period0}, ${rmsLength}${suffix})`;
}
