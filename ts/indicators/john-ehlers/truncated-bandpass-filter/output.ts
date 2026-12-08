/** Enumerates the two scalar outputs of Ehlers' TruncatedBandpassFilter (TBPF). */
export enum TruncatedBandpassFilterOutput {
    /** The bounded-history truncated bandpass filter output (Plot2 / BPT). */
    TruncatedBandpass = 0,
    /** The companion standard two-pole IIR bandpass filter output (Plot1 / BP). */
    Bandpass = 1,
}

export { TruncatedBandpassFilterOutput as Output };
