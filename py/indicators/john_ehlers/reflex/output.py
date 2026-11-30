"""Output enumeration for Ehlers' Reflex (REFL) indicator."""

from enum import IntEnum


class ReflexOutput(IntEnum):
    """Describes the outputs of the Reflex indicator."""

    VALUE = 0
    """The chord-detrended, RMS-normalized Reflex oscillator value."""


Output = ReflexOutput
