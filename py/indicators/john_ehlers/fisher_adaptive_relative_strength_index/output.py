"""Output kinds for Ehlers' Fisher Adaptive Relative Strength Index."""

from enum import IntEnum


class FisherAdaptiveRelativeStrengthIndexOutput(IntEnum):
    """The three outputs in their stream order."""

    VALUE = 0
    """Fisher-transformed adaptive RSI."""
    DOMINANT_CYCLE = 1
    """Dominant cycle estimate in bars."""
    LOOKBACK_LENGTH = 2
    """Number of price changes used for the adaptive RSI."""
