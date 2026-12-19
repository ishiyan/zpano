import { BarComponent } from '../../../entities/bar-component.js';
import { QuoteComponent } from '../../../entities/quote-component.js';
import { TradeComponent } from '../../../entities/trade-component.js';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic.js';

export type SwissArmyKnifeFilterType = 'EMA' | 'SMA' | 'Gauss' | 'Butter' | 'Smooth' | 'HP' | '2PHP' | 'BP' | 'BS';

/** Configuration for Ehlers' Swiss Army Knife (SAKN). */
export interface SwissArmyKnifeParams {
    filterType?: SwissArmyKnifeFilterType;
    /** Number of startup observations and, for SMA, the averaging length. */
    n?: number;
    /** Frequency coefficient period in bars. SMA and Smooth ignore it. */
    period?: number;
    /** Relative bandwidth for BP and BS. */
    delta?: number;
    /** Bar input component, defaulting to Close. */
    barComponent?: BarComponent;
    /** Quote input component, defaulting to Mid. */
    quoteComponent?: QuoteComponent;
    /** Trade input component, defaulting to Price. */
    tradeComponent?: TradeComponent;
}

/** Returns the mnemonic for this configuration. */
export function swissArmyKnifeMnemonic(params: SwissArmyKnifeParams): string {
    const defaults = defaultParams();
    const { filterType = defaults.filterType, n = defaults.n, period = defaults.period, delta = defaults.delta } = params;
    const suffix = componentTripleMnemonic(params.barComponent, params.quoteComponent, params.tradeComponent);
    return `sakn(${filterType}, ${n}, ${period}, ${delta}${suffix})`;
}

/** Returns the defaults from the MESA implementation. */
export function defaultParams(): Required<Pick<SwissArmyKnifeParams, 'filterType' | 'n' | 'period' | 'delta'>> {
    return { filterType: 'BP', n: 0, period: 20, delta: 0.1 };
}
