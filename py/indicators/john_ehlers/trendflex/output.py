"""Output enumeration for Ehlers' Trendflex (TRFL) indicator."""

from enum import IntEnum


class TrendflexOutput(IntEnum):
    """Describes the outputs of the Trendflex indicator."""

    VALUE = 0
    """The trend-retaining, RMS-normalized Trendflex oscillator value."""


Output = TrendflexOutput
