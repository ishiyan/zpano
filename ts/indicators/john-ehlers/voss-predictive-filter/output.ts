/** Enumerates the two scalar outputs of Ehlers' VossPredictiveFilter indicator. */
export enum VossPredictiveFilterOutput {
    /** Extrapolated forward-predicting Voss filter output. */
    Voss = 0,
    /** Companion two-pole zero-mean bandpass filter output. */
    Bandpass = 1,
}
