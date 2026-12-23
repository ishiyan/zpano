/** Configuration for Ehlers' Swami Commodity Channel Index (SWACCI). */
export interface SwamiCommodityChannelIndexParams {
    /** Shortest CCI period, at least two. */
    minPeriod?: number;
    /** Longest CCI period, at least minPeriod. */
    maxPeriod?: number;
    /** EMA weight, greater than zero and at most one. */
    alpha?: number;
}

/** Returns the TradeStation defaults. */
export function defaultParams(): Required<SwamiCommodityChannelIndexParams> {
    return { minPeriod: 12, maxPeriod: 48, alpha: 0.33 };
}

/** Returns the configured SWACCI mnemonic. */
export function swamiCommodityChannelIndexMnemonic(params: SwamiCommodityChannelIndexParams): string {
    const defaults = defaultParams();
    const { minPeriod = defaults.minPeriod, maxPeriod = defaults.maxPeriod, alpha = defaults.alpha } = params;
    return `swacci(${minPeriod}, ${maxPeriod}, ${alpha})`;
}
