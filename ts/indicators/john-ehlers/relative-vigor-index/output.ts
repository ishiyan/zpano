/** Identifies the two scalar plots of the Relative Vigor Index. */
export enum RelativeVigorIndexOutput {
    /** Ratio of summed filtered candle bodies to summed filtered ranges. */
    Value = 0,
    /** The selected FIR or one-bar lag signal of the ratio. */
    Signal = 1,
}
