import { BarComponent } from '../../../entities/bar-component';
import { QuoteComponent } from '../../../entities/quote-component';
import { TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

/** Parameters for Ehlers' MESA Stochastic (MESTO). */
export interface MesaStochasticParams {
    /** Number of Roofing observations in the window (at least 2). Default: 20. */
    length?: number;
    /** Period of both SuperSmoother stages (at least 2). Default: 10. */
    shortestCyclePeriod?: number;
    /** High-pass period (greater than shortestCyclePeriod). Default: 48. */
    longestCyclePeriod?: number;
    /** Component used for bar updates. Defaults to Close. */
    barComponent?: BarComponent;
    /** Component used for quote updates. Defaults to Mid. */
    quoteComponent?: QuoteComponent;
    /** Component used for trade updates. Defaults to Price. */
    tradeComponent?: TradeComponent;
}

export type Params = MesaStochasticParams;

/** Returns the MESA Stochastic reference defaults. */
export function defaultParams(): Required<Pick<MesaStochasticParams, 'length' | 'shortestCyclePeriod' | 'longestCyclePeriod'>> {
    return { length: 20, shortestCyclePeriod: 10, longestCyclePeriod: 48 };
}

/** Returns the configured indicator mnemonic. */
export function mesaStochasticMnemonic(params: MesaStochasticParams = {}): string {
    const defaults = defaultParams();
    const {
        length = defaults.length, shortestCyclePeriod = defaults.shortestCyclePeriod,
        longestCyclePeriod = defaults.longestCyclePeriod,
    } = params;
    const suffix = componentTripleMnemonic(params.barComponent, params.quoteComponent, params.tradeComponent);
    return `mesto(${length}, ${shortestCyclePeriod}, ${longestCyclePeriod}${suffix})`;
}
