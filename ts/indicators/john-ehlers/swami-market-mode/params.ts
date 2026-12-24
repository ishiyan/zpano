import { BarComponent } from '../../../entities/bar-component.js';
import { QuoteComponent } from '../../../entities/quote-component.js';
import { TradeComponent } from '../../../entities/trade-component.js';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic.js';

/** Configure the inclusive period bank, bandwidth, thresholds, and inputs. */
export interface SwamiMarketModeParams {
    minPeriod?: number;
    maxPeriod?: number;
    delta?: number;
    fraction?: number;
    peakAverageLength?: number;
    barComponent?: BarComponent;
    quoteComponent?: QuoteComponent;
    tradeComponent?: TradeComponent;
}

/** Return the OmniTrader defaults. */
export function defaultParams(): Required<Omit<SwamiMarketModeParams, 'barComponent' | 'quoteComponent' | 'tradeComponent'>> {
    return { minPeriod: 4, maxPeriod: 48, delta: 0.25, fraction: 0.25, peakAverageLength: 50 };
}

/** Format the SWAMAM mnemonic and its input component suffix. */
export function swamiMarketModeMnemonic(params: SwamiMarketModeParams): string {
    const defaults = defaultParams();
    const {
        minPeriod = defaults.minPeriod, maxPeriod = defaults.maxPeriod,
        delta = defaults.delta, fraction = defaults.fraction, peakAverageLength = defaults.peakAverageLength,
    } = params;
    const suffix = componentTripleMnemonic(params.barComponent ?? BarComponent.Median,
        params.quoteComponent, params.tradeComponent);
    return `swamam(${minPeriod}, ${maxPeriod}, ${delta}, ${fraction}, ${peakAverageLength}${suffix})`;
}
