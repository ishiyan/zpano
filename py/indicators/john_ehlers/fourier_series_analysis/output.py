"""Output enumeration for Fourier Series Analysis (FSA)."""

from enum import IntEnum


class FourierSeriesAnalysisOutput(IntEnum):
    """Describes the two Fourier Series Analysis outputs."""

    WAVE = 0
    """The relative-power-weighted three-harmonic waveform."""

    ROC = 1
    """The scaled two-bar difference of the waveform."""


Output = FourierSeriesAnalysisOutput
