"""Output enumeration for Ehlers' Hurst Coefficient indicator."""

from enum import IntEnum


class HurstCoefficientOutput(IntEnum):
    """Describes the outputs of the Hurst Coefficient indicator."""

    VALUE = 0
    """The SuperSmoother-filtered Hurst coefficient estimate (2 minus fractal dimension)."""


Output = HurstCoefficientOutput
