"""Output enumeration for Ehlers' Griffiths Predictor."""

from enum import IntEnum


class GriffithsPredictorOutput(IntEnum):
    """Describes the outputs of the Griffiths Predictor indicator."""

    SIGNAL = 0
    """The current AGC-normalized, band-limited input signal."""

    PREDICTION = 1
    """The multi-step adaptive LMS linear forecast bars_forward bars ahead."""


Output = GriffithsPredictorOutput
