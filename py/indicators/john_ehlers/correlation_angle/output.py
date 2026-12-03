"""Output enumeration for Ehlers' Correlation Angle (CORA)."""

from enum import IntEnum


class CorrelationAngleOutput(IntEnum):
    """Describes the four scalar outputs of Ehlers' Correlation Angle."""

    ANGLE = 0
    """Cycle phase angle in degrees [-180, 180] with 270-degree wrap guard."""

    STATE = 1
    """Market state flag (-1.0 downtrend, 0.0 cycle, +1.0 uptrend)."""

    REAL = 2
    """Pearson correlation of the price window with a cosine reference."""

    IMAG = 3
    """Pearson correlation of the price window with a negative-sine reference."""


Output = CorrelationAngleOutput
