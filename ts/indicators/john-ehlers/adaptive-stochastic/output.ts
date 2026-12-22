/** The three output kinds in their stream order. */
export enum AdaptiveStochasticOutput {
    /** The smoothed adaptive Stochastic. */
    VALUE = 0,
    /** The dominant cycle estimate in bars. */
    DOMINANT_CYCLE = 1,
    /** The number of roofed samples used for the adaptive Stochastic. */
    LOOKBACK_LENGTH = 2,
}

/** The three values published on a single update. */
export interface AdaptiveOutput {
    readonly value: number;
    readonly dominantCycle: number;
    readonly lookbackLength: number;
}
