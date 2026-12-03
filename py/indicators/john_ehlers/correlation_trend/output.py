"""Output enumeration for Ehlers' Correlation Trend (CORT) indicator."""

from enum import IntEnum


class CorrelationTrendOutput(IntEnum):
    """Describes the outputs of the Correlation Trend indicator."""

    VALUE = 0
    """Pearson correlation of the trailing price window with increasing chronological time."""


Output = CorrelationTrendOutput
