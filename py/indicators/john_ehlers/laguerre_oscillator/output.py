"""Output enumeration for Ehlers' Laguerre Oscillator indicator."""

from enum import IntEnum


class LaguerreOscillatorOutput(IntEnum):
    """Describes the outputs of the Laguerre Oscillator indicator."""

    VALUE = 0
    """The 100-bar RMS-normalized Ultimate Smoother / Laguerre allpass oscillator value."""


Output = LaguerreOscillatorOutput
