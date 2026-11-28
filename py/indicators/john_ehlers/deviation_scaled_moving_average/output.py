"""Output enumeration for Ehlers' Deviation-Scaled Moving Average indicator."""

from enum import IntEnum


class DeviationScaledMovingAverageOutput(IntEnum):
    """Describes the outputs of the Deviation-Scaled Moving Average indicator."""

    VALUE = 0
    """The adaptive price-scale moving average value."""


Output = DeviationScaledMovingAverageOutput
