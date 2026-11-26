"""Output enumeration for Ehlers' Griffiths Spectrum."""

from enum import IntEnum


class GriffithsSpectrumOutput(IntEnum):
    """Describes the outputs of the Griffiths Spectrum indicator."""

    VALUE = 0
    """The normalized Griffiths all-pole spectrum heatmap column in [0, 1]."""

    INSTANTANEOUS_PERIOD = 1
    """The instantaneous cycle period at the peak of the smoothed spectrum in bars."""


Output = GriffithsSpectrumOutput
