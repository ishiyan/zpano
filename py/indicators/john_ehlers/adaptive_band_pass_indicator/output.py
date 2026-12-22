"""Output kinds for Ehlers' Adaptive Band-Pass Indicator."""

from enum import IntEnum


class AdaptiveBandPassIndicatorOutput(IntEnum):
    """The four outputs in their stream order."""

    SIGNAL = 0
    TRIGGER = 1
    DOMINANT_CYCLE = 2
    TUNED_PERIOD = 3
