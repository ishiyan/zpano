/** Enumerates the four scalar outputs of Ehlers' CorrelationAngle indicator. */
export enum CorrelationAngleOutput {
    /** Cycle phase angle in degrees [-180, 180] with 270-degree wrap guard. */
    Angle = 0,
    /** Market state flag (-1.0 downtrend, 0.0 cycle, +1.0 uptrend). */
    State = 1,
    /** Pearson correlation of the price window with a cosine reference. */
    Real = 2,
    /** Pearson correlation of the price window with a negative-sine reference. */
    Imag = 3,
}
