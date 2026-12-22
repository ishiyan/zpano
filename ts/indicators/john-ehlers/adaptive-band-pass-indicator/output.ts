/** The four output kinds in their stream order. */
export enum AdaptiveBandPassIndicatorOutput {
    SIGNAL = 0,
    TRIGGER = 1,
    DOMINANT_CYCLE = 2,
    TUNED_PERIOD = 3,
}

/** The four values published on a single update. */
export interface BandPassOutput {
    readonly signal: number;
    readonly trigger: number;
    readonly dominantCycle: number;
    readonly tunedPeriod: number;
}
