"""Output kinds for Ehlers' Adaptive Relative Strength Index."""

from enum import IntEnum


class AdaptiveRelativeStrengthIndexOutput(IntEnum):
    """The three outputs in their stream order."""

    VALUE = 0
    """smoothed adaptive RSI."""
    DOMINANT_CYCLE = 1
    """Dominant cycle estimate in bars."""
    LOOKBACK_LENGTH = 2
    """Number of price changes used for the adaptive RSI."""
