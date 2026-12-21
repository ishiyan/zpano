/** The three output kinds in their stream order. */
export enum AdaptiveRelativeStrengthIndexOutput {
    /** The smoothed adaptive RSI. */
    VALUE = 0,
    /** The dominant cycle estimate in bars. */
    DOMINANT_CYCLE = 1,
    /** The number of changes used for the adaptive RSI. */
    LOOKBACK_LENGTH = 2,
}

/** The three values published on a single update. */
export interface AdaptiveOutput {
    readonly value: number;
    readonly dominantCycle: number;
    readonly lookbackLength: number;
}
