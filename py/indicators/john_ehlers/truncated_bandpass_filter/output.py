"""Output enumeration for Ehlers' Truncated Bandpass Filter (TBPF)."""

from enum import IntEnum


class TruncatedBandpassFilterOutput(IntEnum):
    """Describes the two scalar outputs of Ehlers' Truncated Bandpass Filter."""

    TRUNCATED_BANDPASS = 0
    """The bounded-history truncated bandpass filter output (Plot2 / BPT)."""

    BANDPASS = 1
    """The companion standard two-pole IIR bandpass filter output (Plot1 / BP)."""


Output = TruncatedBandpassFilterOutput
