"""Output enumeration for Ehlers' Filter Bank Spectrum."""

from enum import IntEnum


class FilterBankSpectrumOutput(IntEnum):
    """Describes the outputs of the Filter Bank Spectrum indicator."""

    VALUE = 0
    """The filter bank spectrum heatmap column in dB."""

    DOMINANT_CYCLE = 1
    """The median-smoothed centroid dominant cycle period estimate in bars."""

    SINE = 2
    """The tuned bandpass sine oscillator output in price units."""

    COSINE = 3
    """The tuned bandpass cosine signal output in price units."""


Output = FilterBankSpectrumOutput
