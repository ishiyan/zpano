"""Output enumeration for Ehlers' Universal Oscillator indicator."""

from enum import IntEnum


class UniversalOscillatorOutput(IntEnum):
    """Describes the outputs of the Universal Oscillator indicator."""

    VALUE = 0
    """The AGC-normalized oscillator value in [-1, 1]."""


Output = UniversalOscillatorOutput
