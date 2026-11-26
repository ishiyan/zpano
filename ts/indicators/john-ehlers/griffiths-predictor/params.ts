import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

/** Selects the multi-step forecast shift recurrence for GriffithsPredictor. */
export enum GriffithsPredictorMode {
    /** TASC January 2025 article single-shift recurrence (default). */
    Article = 'article',
    /** Local MESA / TradeStation listing recurrence with extra partial shift. */
    TradeStation = 'tradestation',
}

/** Parameters for Ehlers' GriffithsPredictor (January 2025 article). */
export interface GriffithsPredictorParams {
    /** SuperSmoother low-pass cutoff period in [3, 199], < upperBound. Default: 18. */
    lowerBound?: number;

    /** Second-order high-pass cutoff period in [4, 200], > lowerBound. Default: 40. */
    upperBound?: number;

    /** Griffiths LMS adaptive filter tap count and reciprocal step size in [2, 200]. Default: 18. */
    length?: number;

    /** Multi-step recursive forecast horizon in [1, 200]. Default: 2. */
    barsForward?: number;

    /** Forecast shift recurrence: 'article' (default) or 'tradestation'. */
    predictorMode?: GriffithsPredictorMode | 'article' | 'tradestation';

    /** Bar component used by updateBar(); undefined defaults to Close. */
    barComponent?: BarComponent;

    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    quoteComponent?: QuoteComponent;

    /** Trade component used by updateTrade(); undefined defaults to Price. */
    tradeComponent?: TradeComponent;
}

/** Returns Ehlers' January 2025 article default parameters. */
export function defaultParams(): GriffithsPredictorParams {
    return {
        lowerBound: 18,
        upperBound: 40,
        length: 18,
        barsForward: 2,
        predictorMode: GriffithsPredictorMode.Article,
    };
}

function buildMnemonic(prefix: string, params?: GriffithsPredictorParams): string {
    const lowerBound = params?.lowerBound ?? 18;
    const upperBound = params?.upperBound ?? 40;
    const length = params?.length ?? 18;
    const barsForward = params?.barsForward ?? 2;
    const mode = params?.predictorMode ?? GriffithsPredictorMode.Article;
    const barComp = params?.barComponent ?? DefaultBarComponent;
    const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
    const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
    const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
    const modeTag = mode === GriffithsPredictorMode.TradeStation ? ', tradestation' : '';
    return `${prefix}(${lowerBound}, ${upperBound}, ${length}, ${barsForward}${modeTag}${compSuffix})`;
}

/** Builds the primary signal mnemonic for GriffithsPredictor. */
export function griffithsPredictorMnemonic(params?: GriffithsPredictorParams): string {
    return buildMnemonic('gp', params);
}

/** Builds the prediction mnemonic for GriffithsPredictor. */
export function griffithsPredictorPredictionMnemonic(
    params?: GriffithsPredictorParams,
): string {
    return buildMnemonic('gp-pred', params);
}
