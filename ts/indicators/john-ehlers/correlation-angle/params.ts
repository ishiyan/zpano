import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';

/** Parameters for Ehlers' CorrelationAngle indicator. */
export interface CorrelationAngleParams {
    /** Window length and assumed cycle period in bars (>= 1). Default: 20. */
    period?: number;

    /** Synthetic sinusoid period (>= 0.0; 0.0 uses actual input prices). Default: 20.0. */
    inputPeriod?: number;

    /** Bar component used by updateBar(); undefined defaults to Close. */
    barComponent?: BarComponent;

    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    quoteComponent?: QuoteComponent;

    /** Trade component used by updateTrade(); undefined defaults to Price. */
    tradeComponent?: TradeComponent;
}

export type Params = CorrelationAngleParams;

/** Returns Ehlers' June 2020 TASC default parameters (`period: 20, inputPeriod: 20.0`). */
export function defaultParams(): CorrelationAngleParams {
    return {
        period: 20,
        inputPeriod: 20.0,
    };
}

/** Formats a numeric parameter cleanly without negative zero. */
export function formatNumber(number: number): string {
    const normalized = Object.is(number, -0) || number === 0 ? 0 : number;
    return `${normalized}`;
}

function buildMnemonic(
    prefix: string,
    params?: CorrelationAngleParams,
): string {
    const period = params?.period ?? 20;
    const inputPeriod = params?.inputPeriod ?? 20.0;
    const barComp = params?.barComponent ?? DefaultBarComponent;
    const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
    const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
    const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
    return `${prefix}(${period}, ${formatNumber(inputPeriod)}${compSuffix})`;
}

/** Builds the primary phase-angle mnemonic for CorrelationAngle. */
export function correlationAngleMnemonic(params?: CorrelationAngleParams): string {
    return buildMnemonic('cora', params);
}

/** Builds the market-state mnemonic for CorrelationAngle. */
export function correlationAngleStateMnemonic(params?: CorrelationAngleParams): string {
    return buildMnemonic('cora-state', params);
}

/** Builds the cosine-correlation (real) mnemonic for CorrelationAngle. */
export function correlationAngleRealMnemonic(params?: CorrelationAngleParams): string {
    return buildMnemonic('cora-real', params);
}

/** Builds the negative-sine-correlation (imaginary) mnemonic for CorrelationAngle. */
export function correlationAngleImagMnemonic(params?: CorrelationAngleParams): string {
    return buildMnemonic('cora-imag', params);
}
