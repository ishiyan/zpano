"""Output enumeration for Ehlers' Ultimate Bands."""

from enum import IntEnum


class UltimateBandsOutput(IntEnum):
    """Describes the outputs of Ultimate Bands."""

    CENTER = 0
    """The Ultimate Smoother center line."""

    STANDARD_DEVIATION = 1
    """The root-mean-square of same-bar smoother residuals."""

    UPPER = 2
    """The upper band (center + num_standard_deviations * standard_deviation)."""

    LOWER = 3
    """The lower band (center - num_standard_deviations * standard_deviation)."""

    BAND = 4
    """The composite (lower, upper) price envelope band."""


Output = UltimateBandsOutput
