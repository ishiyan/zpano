"""Output enumeration for Ehlers' Moving Average Difference-Hann (MADH) indicator."""

from enum import IntEnum


class MovingAverageDifferenceHannOutput(IntEnum):
    """Describes the outputs of the Moving Average Difference-Hann indicator."""

    VALUE = 0
    """The difference of short and long Hann FIR filters expressed as a percentage of the long filter."""


Output = MovingAverageDifferenceHannOutput
