"""Outputs for Ehlers' Even Better Sinewave."""

from enum import IntEnum


class EvenBetterSinewaveOutput(IntEnum):
    """Identifies the Even Better Sinewave output."""

    VALUE = 0
    """The scalar RMS-normalized waveform."""
