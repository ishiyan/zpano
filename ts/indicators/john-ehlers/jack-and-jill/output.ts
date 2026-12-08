/** Enumerates outputs of Ehlers' JackAndJill (JNJ) indicator. */
export enum JackAndJillOutput {
    /** Closed-loop adaptive SuperSmoother line. */
    Jack = 0,
    /** Closed-loop contra-adaptive SuperSmoother line. */
    Jill = 1,
    /** Jack minus Jill trend oscillator. */
    Osc = 2,
    /** Envelope band spanned by Jack and Jill. */
    Band = 3,
}
