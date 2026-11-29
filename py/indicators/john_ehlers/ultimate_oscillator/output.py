"""Output enumeration for Ehlers' Ultimate Oscillator indicator."""

from enum import IntEnum


class UltimateOscillatorOutput(IntEnum):
    """Describes the outputs of Ehlers' Ultimate Oscillator indicator."""

    VALUE = 0
    """The RMS-normalized parallel high-pass difference oscillator value."""


Output = UltimateOscillatorOutput
