/** Enumerates outputs of the FilterBankSpectrum indicator. */
export enum FilterBankSpectrumOutput {
    /** The filter bank spectrum heatmap column in dB. */
    Value = 0,
    /** The median-smoothed centroid dominant cycle period estimate in bars. */
    DominantCycle = 1,
    /** The tuned bandpass sine oscillator output in price units. */
    Sine = 2,
    /** The tuned bandpass cosine signal output in price units. */
    Cosine = 3,
}
