"""Output enumeration for Ehlers' Moving Average Difference (MAD) indicator."""

from enum import IntEnum


class MovingAverageDifferenceOutput(IntEnum):
    """Describes the outputs of the Moving Average Difference indicator."""

    VALUE = 0
    """The difference of short and long SMAs expressed as a percentage of the long SMA."""


Output = MovingAverageDifferenceOutput
