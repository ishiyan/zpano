/** Enumerates outputs of Ehlers' ProjectedMovingAverage. */
export enum ProjectedMovingAverageOutput {
    /** The lag-compensated projected moving average: SMA + slope * length / 2. */
    Value = 0,
    /** The chronological linear-regression slope across the length-bar window. */
    Slope = 1,
    /** The projected PMA forecast: PMA + 0.5 * (slope - slope[2]) * length. */
    Prediction = 2,
    /** The projected slope turning-point signal: 1.5 * slope - 0.5 * slope[4]. */
    SlopePrediction = 3,
    /** The arithmetic mean across the length-bar price window. */
    Sma = 4,
}
