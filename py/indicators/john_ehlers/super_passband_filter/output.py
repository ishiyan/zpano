"""Output enumeration for Ehlers' Super Passband Filter (SPBF)."""

from enum import IntEnum


class SuperPassbandFilterOutput(IntEnum):
    """Describes the outputs of the Super Passband Filter indicator."""

    PASSBAND = 0
    """The two-EMA difference passband waveform."""

    RMS = 1
    """The positive root-mean-square trigger level (+RMS)."""

    NEGATIVE_RMS = 2
    """The negative root-mean-square trigger level (-RMS)."""

    BAND = 3
    """The composite (-RMS, +RMS) trigger envelope band."""


Output = SuperPassbandFilterOutput
