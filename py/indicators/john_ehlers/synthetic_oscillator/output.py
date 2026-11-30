"""Output enumeration for Ehlers' Synthetic Oscillator indicator."""

from enum import IntEnum


class SyntheticOscillatorOutput(IntEnum):
    """Describes the outputs of the Synthetic Oscillator indicator."""

    VALUE = 0
    """The synthesized oscillator value in [-1, 1]."""


Output = SyntheticOscillatorOutput
