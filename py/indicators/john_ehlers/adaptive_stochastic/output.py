"""Output kinds for Ehlers' Adaptive Stochastic."""

from enum import IntEnum


class AdaptiveStochasticOutput(IntEnum):
    """The three outputs in their stream order."""

    VALUE = 0
    """smoothed adaptive Stochastic."""
    DOMINANT_CYCLE = 1
    """Dominant cycle estimate in bars."""
    LOOKBACK_LENGTH = 2
    """Number of roofed samples used for the adaptive Stochastic."""
