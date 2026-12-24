import { BarComponent } from '../../../entities/bar-component.js';
import { QuoteComponent } from '../../../entities/quote-component.js';
import { TradeComponent } from '../../../entities/trade-component.js';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic.js';

/** Configure the inclusive period bank, bandwidth, and input components. */
export interface SwamiSwingWaveParams {
    minPeriod?: number;
    maxPeriod?: number;
    delta?: number;
    barComponent?: BarComponent;
    quoteComponent?: QuoteComponent;
    tradeComponent?: TradeComponent;
}

/** Return the NinjaTrader defaults. */
export function defaultParams(): Required<Pick<SwamiSwingWaveParams, 'minPeriod' | 'maxPeriod' | 'delta'>> {
    return { minPeriod: 8, maxPeriod: 40, delta: 0.1 };
}

/** Format the SWASW mnemonic and its input component suffix. */
export function swamiSwingWaveMnemonic(params: SwamiSwingWaveParams): string {
    const defaults = defaultParams();
    const { minPeriod = defaults.minPeriod, maxPeriod = defaults.maxPeriod, delta = defaults.delta } = params;
    const suffix = componentTripleMnemonic(params.barComponent, params.quoteComponent, params.tradeComponent);
    return `swasw(${minPeriod}, ${maxPeriod}, ${delta}${suffix})`;
}
