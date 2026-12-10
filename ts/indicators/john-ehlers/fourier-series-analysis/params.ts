import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component.js';
import { QuoteComponent, DefaultQuoteComponent } from '../../../entities/quote-component.js';
import { TradeComponent, DefaultTradeComponent } from '../../../entities/trade-component.js';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic.js';

/** Configuration for Ehlers' Fourier Series Analysis (FSA). */
export interface FourierSeriesAnalysisParams {
    /** Integer fundamental period and power window >= 7. Default: 20. */
    fundamental?: number;
    /** Bar input component; undefined defaults to Close, omitted from the mnemonic. */
    barComponent?: BarComponent;
    /** Quote input component; undefined defaults to Mid, omitted from the mnemonic. */
    quoteComponent?: QuoteComponent;
    /** Trade input component; undefined defaults to Price, omitted from the mnemonic. */
    tradeComponent?: TradeComponent;
}
export type Params = FourierSeriesAnalysisParams;

/** Builds the Wave mnemonic, omitting default components. */
export function fourierSeriesAnalysisMnemonic(params: Params = {}): string {
    const suffix = componentTripleMnemonic(params.barComponent ?? DefaultBarComponent,
        params.quoteComponent ?? DefaultQuoteComponent, params.tradeComponent ?? DefaultTradeComponent);
    return `fsa(${params.fundamental ?? 20}${suffix})`;
}

/** Returns Ehlers' June 2019 default parameters. */
export function defaultParams(): Params { return { fundamental: 20 }; }
