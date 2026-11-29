/** Enumerates outputs of Ehlers' UltimateBands. */
export enum UltimateBandsOutput {
    /** The Ultimate Smoother center line. */
    Center = 0,
    /** The root-mean-square of same-bar smoother residuals. */
    StandardDeviation = 1,
    /** The upper band (center + numStandardDeviations * standardDeviation). */
    Upper = 2,
    /** The lower band (center - numStandardDeviations * standardDeviation). */
    Lower = 3,
    /** The composite (lower, upper) price envelope band. */
    Band = 4,
}
