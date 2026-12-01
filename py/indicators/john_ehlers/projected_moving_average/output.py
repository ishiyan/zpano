"""Output enumeration for Ehlers' Projected Moving Average (PMA)."""

from enum import IntEnum


class ProjectedMovingAverageOutput(IntEnum):
    """Describes the five scalar outputs of Projected Moving Average."""

    VALUE = 0
    """The lag-compensated projected moving average: SMA + slope * length / 2."""

    SLOPE = 1
    """The chronological linear-regression slope across the length-bar window."""

    PREDICTION = 2
    """The projected PMA forecast: PMA + 0.5 * (slope - slope[2]) * length."""

    SLOPE_PREDICTION = 3
    """The projected slope turning-point signal: 1.5 * slope - 0.5 * slope[4]."""

    SMA = 4
    """The arithmetic mean across the length-bar price window."""


Output = ProjectedMovingAverageOutput
