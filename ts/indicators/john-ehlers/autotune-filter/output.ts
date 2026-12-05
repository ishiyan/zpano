/** Enumerates the five scalar outputs of Ehlers' AutoTuneFilter indicator. */
export enum AutoTuneFilterOutput {
    /** Bandpass filter tuned bar-by-bar to the measured dominant cycle. */
    Bandpass = 0,
    /** Two-bar rate of change of the bandpass output (BP - BP[2]). */
    Roc = 1,
    /** Rate-limited dominant cycle period in bars (2 * argmin_lag(corr), +/- 2 per bar). */
    DominantCycle = 2,
    /** Minimum Pearson autocorrelation over lags 1..window. */
    MinCorr = 3,
    /** Two-pole highpass filtered input series. */
    Filt = 4,
}
