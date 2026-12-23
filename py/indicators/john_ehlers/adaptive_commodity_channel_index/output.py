"""Output kinds for Ehlers' Adaptive Commodity Channel Index."""

from enum import IntEnum


class AdaptiveCommodityChannelIndexOutput(IntEnum):
    """The three outputs in their stream order."""

    VALUE = 0
    """Smoothed adaptive CCI."""
    DOMINANT_CYCLE = 1
    """Dominant cycle estimate in bars."""
    LOOKBACK_LENGTH = 2
    """Number of roofed samples used for the adaptive CCI."""
