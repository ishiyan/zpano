"""Output kind for Ehlers' Modified Relative Strength Index."""

from enum import IntEnum


class ModifiedRelativeStrengthIndexOutput(IntEnum):
    """Describes the Modified Relative Strength Index output."""

    VALUE = 0
    """The unclipped SuperSmoother output of the fraction-scale RSI."""
