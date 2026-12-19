"""Output enumeration for Ehlers' Fisher Deviation-Scaled Oscillator (FDSO) indicator."""

from enum import IntEnum


class FisherDeviationScaledOscillatorOutput(IntEnum):
    """Describes the outputs of the Fisher Deviation-Scaled Oscillator (FDSO) indicator."""

    VALUE = 0
    """The Fisher transform of RMS-normalized momentum."""


Output = FisherDeviationScaledOscillatorOutput
