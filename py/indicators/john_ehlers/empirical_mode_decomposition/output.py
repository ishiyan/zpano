"""Output enumeration for Ehlers' Empirical Mode Decomposition."""

from enum import IntEnum


class EmpiricalModeDecompositionOutput(IntEnum):
    """Describes the outputs of Empirical Mode Decomposition."""

    TREND = 0
    """The 2*period simple moving average of the band-pass component."""

    AVERAGE_PEAK = 1
    """The 50-bar simple moving average of confirmed held band-pass peaks."""

    FRACTION_AVERAGE_PEAK = 2
    """The upper mode threshold (fraction * average_peak)."""

    AVERAGE_VALLEY = 3
    """The 50-bar simple moving average of confirmed held band-pass valleys."""

    FRACTION_AVERAGE_VALLEY = 4
    """The lower mode threshold (fraction * average_valley)."""


Output = EmpiricalModeDecompositionOutput
