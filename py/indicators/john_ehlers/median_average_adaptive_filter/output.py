"""Output enumeration for Ehlers' Median-Average Adaptive Filter (MAAF) indicator."""

from enum import IntEnum


class MedianAverageAdaptiveFilterOutput(IntEnum):
    """Describes the outputs of the Median-Average Adaptive Filter indicator."""

    VALUE = 0
    """The price-scale adaptive median-average filtered value."""


Output = MedianAverageAdaptiveFilterOutput
