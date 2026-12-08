/** Enumerates outputs of Ehlers' SuperPassbandFilter (SPBF). */
export enum SuperPassbandFilterOutput {
    /** The two-EMA difference passband waveform. */
    Passband = 0,
    /** The positive root-mean-square trigger level (+RMS). */
    Rms = 1,
    /** The negative root-mean-square trigger level (-RMS). */
    NegativeRms = 2,
    /** The composite (-RMS, +RMS) trigger envelope band. */
    Band = 3,
}
