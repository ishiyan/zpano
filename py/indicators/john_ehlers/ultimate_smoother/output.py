"""Output enumeration for Ehlers' Ultimate Smoother indicator."""

from enum import IntEnum


class UltimateSmootherOutput(IntEnum):
    """Describes the outputs of the Ultimate Smoother indicator."""

    VALUE = 0
    """The price-scale smoothed value."""


Output = UltimateSmootherOutput
