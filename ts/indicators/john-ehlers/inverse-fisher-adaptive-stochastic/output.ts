/** The four output kinds in their stream order. */
export enum InverseFisherAdaptiveStochasticOutput {
    /** The inverse Fisher-transformed adaptive Stochastic. */
    VALUE = 0,
    /** The previous transform attenuated to 90 percent. */
    TRIGGER = 1,
    /** The dominant cycle estimate in bars. */
    DOMINANT_CYCLE = 2,
    /** The number of roofed observations used for the adaptive Stochastic. */
    LOOKBACK_LENGTH = 3,
}

/** The four values published on a single update. */
export interface InverseFisherOutput {
    readonly value: number;
    readonly trigger: number;
    readonly dominantCycle: number;
    readonly lookbackLength: number;
}
