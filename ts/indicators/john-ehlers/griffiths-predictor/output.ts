/** Enumerates outputs of the GriffithsPredictor indicator. */
export enum GriffithsPredictorOutput {
    /** Current AGC-normalized, band-limited input signal. */
    Signal = 0,
    /** Multi-step adaptive LMS linear forecast barsForward bars ahead. */
    Prediction = 1,
}
