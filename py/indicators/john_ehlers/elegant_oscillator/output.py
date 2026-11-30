"""Output enumeration for Ehlers' Elegant Oscillator indicator."""

from enum import IntEnum


class ElegantOscillatorOutput(IntEnum):
    """Describes the outputs of the Elegant Oscillator indicator."""

    VALUE = 0
    """The SuperSmoother-filtered inverse Fisher oscillator value."""


Output = ElegantOscillatorOutput
