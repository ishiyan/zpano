"""FM Demodulator output enumeration."""

from enum import IntEnum


class FmDemodulatorOutput(IntEnum):
    """Describes the single scalar timing output."""

    VALUE = 0
    """The smoothed limited derivative with raw startup seeds."""


Output = FmDemodulatorOutput
