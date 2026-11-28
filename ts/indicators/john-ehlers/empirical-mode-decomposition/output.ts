/** Enumerates outputs of Ehlers' EmpiricalModeDecomposition. */
export enum EmpiricalModeDecompositionOutput {
    /** The 2*period simple moving average of the band-pass component. */
    Trend = 0,
    /** The 50-bar simple moving average of confirmed held band-pass peaks. */
    AveragePeak = 1,
    /** The upper mode threshold (fraction * averagePeak). */
    FractionAveragePeak = 2,
    /** The 50-bar simple moving average of confirmed held band-pass valleys. */
    AverageValley = 3,
    /** The lower mode threshold (fraction * averageValley). */
    FractionAverageValley = 4,
}
