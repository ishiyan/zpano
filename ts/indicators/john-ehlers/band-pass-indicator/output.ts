/** Enumerates outputs of Ehlers' BandPassIndicator. */
export enum BandPassIndicatorOutput {
    /** AGC-normalized band-pass resonator signal. */
    Signal = 0,
    /** High-passed leading trigger derived from the normalized signal. */
    Trigger = 1,
}
