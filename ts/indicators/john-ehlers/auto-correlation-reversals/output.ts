/** Enumerates outputs of Ehlers' AutoCorrelationReversals indicator. */
export enum AutoCorrelationReversalsOutput {
    /** Binary reversal pulse (1.0 when sign changes exceed threshold, else 0.0). */
    Reversal = 0,
    /** Count of active lags whose mapped correlation strictly crossed 0.5. */
    SignChanges = 1,
}
