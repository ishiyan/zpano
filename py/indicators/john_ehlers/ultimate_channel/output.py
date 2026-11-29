"""Output enumeration for Ehlers' Ultimate Channel."""

from enum import IntEnum


class UltimateChannelOutput(IntEnum):
    """Describes the outputs of Ultimate Channel."""

    CENTER = 0
    """The Ultimate Smoother center line."""

    SMOOTHED_TRUE_RANGE = 1
    """The Ultimate Smoother smoothed true range (STR)."""

    UPPER = 2
    """The upper channel line (center + num_strs * smoothed_true_range)."""

    LOWER = 3
    """The lower channel line (center - num_strs * smoothed_true_range)."""

    BAND = 4
    """The composite (lower, upper) price envelope band."""


Output = UltimateChannelOutput
