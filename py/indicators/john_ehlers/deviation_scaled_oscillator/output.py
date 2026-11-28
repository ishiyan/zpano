"""Output enumeration for Ehlers' Deviation-Scaled Oscillator (DSOSC) indicator."""

from enum import IntEnum


class DeviationScaledOscillatorOutput(IntEnum):
    """Describes the outputs of the Deviation-Scaled Oscillator indicator."""

    VALUE = 0
    """The RMS-normalized SuperSmoother oscillator value."""


Output = DeviationScaledOscillatorOutput
