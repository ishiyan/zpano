"""Output enumeration for Ehlers' Autocorrelation Reversals."""

from enum import IntEnum


class AutoCorrelationReversalsOutput(IntEnum):
    """Describes the outputs of the Autocorrelation Reversals indicator."""

    REVERSAL = 0
    """Binary reversal pulse (1.0 when sign changes exceed threshold, else 0.0)."""

    SIGN_CHANGES = 1
    """Count of active lags whose mapped correlation strictly crossed 0.5."""


Output = AutoCorrelationReversalsOutput
