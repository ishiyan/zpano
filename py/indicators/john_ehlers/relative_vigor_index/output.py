"""Output kinds of the Relative Vigor Index."""

from enum import IntEnum


class RelativeVigorIndexOutput(IntEnum):
    """Identifies the two scalar plots of the Relative Vigor Index."""

    VALUE = 0
    """Ratio of summed filtered candle bodies to summed filtered ranges."""

    SIGNAL = 1
    """The selected FIR or one-bar lag signal of the ratio."""
