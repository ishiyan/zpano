/** Identifies the HTI scalar outputs in their streaming order. */
export enum HilbertTransformerIndicatorOutput {
    /** The peak-normalized roofing filter output. */
    REAL = 0,
    /** The normalized quadrature, optionally smoothed. */
    IMAGINARY = 1,
}
