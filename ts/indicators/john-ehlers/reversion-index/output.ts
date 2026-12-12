/** Enumerates outputs of Ehlers' ReversionIndex (REVI) indicator. */
export enum ReversionIndexOutput {
    /** Normalized window displacement ratio in [-1, +1]. */
    Ratio = 0,
    /** Primary 2-pole SuperSmoother of Ratio. */
    Smooth = 1,
    /** Faster trigger 2-pole SuperSmoother of Ratio. */
    Trigger = 2,
    /** Envelope band spanned by Smooth and Trigger. */
    Band = 3,
}
