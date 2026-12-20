"""Output kinds for Ehlers' Inverse Fisher Adaptive Stochastic."""

from enum import IntEnum


class InverseFisherAdaptiveStochasticOutput(IntEnum):
    """The four outputs in their stream order."""

    VALUE = 0
    """Inverse Fisher-transformed adaptive Stochastic."""
    TRIGGER = 1
    """Previous transform attenuated to 90 percent."""
    DOMINANT_CYCLE = 2
    """Dominant cycle estimate in bars."""
    LOOKBACK_LENGTH = 3
    """Number of roofed observations used for the adaptive Stochastic."""
