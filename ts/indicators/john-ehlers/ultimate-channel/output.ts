/** Enumerates outputs of Ehlers' UltimateChannel. */
export enum UltimateChannelOutput {
    /** The Ultimate Smoother center line. */
    Center = 0,
    /** The Ultimate Smoother smoothed true range (STR). */
    SmoothedTrueRange = 1,
    /** The upper channel line (center + numStrs * smoothedTrueRange). */
    Upper = 2,
    /** The lower channel line (center - numStrs * smoothedTrueRange). */
    Lower = 3,
    /** The composite (lower, upper) price envelope band. */
    Band = 4,
}
