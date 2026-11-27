"""Output enumeration for Ehlers' Band-Pass Indicator."""

from enum import IntEnum


class BandPassIndicatorOutput(IntEnum):
    """Describes the outputs of the Band-Pass Indicator."""

    SIGNAL = 0
    """The AGC-normalized band-pass resonator signal."""

    TRIGGER = 1
    """The high-passed leading trigger derived from the normalized signal."""


Output = BandPassIndicatorOutput
