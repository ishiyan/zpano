"""Output enumeration for Ehlers' Voss Predictive Filter (VOSS)."""

from enum import IntEnum


class VossPredictiveFilterOutput(IntEnum):
    """Describes the two scalar outputs of Ehlers' Voss Predictive Filter."""

    VOSS = 0
    """Multi-delay negative-feedback predictive filter output (Plot2 / Voss)."""

    BANDPASS = 1
    """Two-pole cycle bandpass filter output (Plot1 / Filt)."""


Output = VossPredictiveFilterOutput
