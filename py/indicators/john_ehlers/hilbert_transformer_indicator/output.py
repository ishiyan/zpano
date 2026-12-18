"""Outputs for Ehlers' Hilbert Transformer Indicator."""

from enum import IntEnum


class HilbertTransformerIndicatorOutput(IntEnum):
    """Identifies the scalar outputs in their streaming order."""

    REAL = 0
    """The peak-normalized roofing filter output."""

    IMAGINARY = 1
    """The normalized quadrature, optionally smoothed."""
