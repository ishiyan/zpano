"""Output enumeration for Ehlers' Cybernetic Oscillator indicator."""

from enum import IntEnum


class CyberneticOscillatorOutput(IntEnum):
    """Describes the outputs of the Cybernetic Oscillator indicator."""

    VALUE = 0
    """The 100-bar RMS-normalized HighPass/SuperSmoother oscillator value."""


Output = CyberneticOscillatorOutput
