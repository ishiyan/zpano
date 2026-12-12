"""Output enumeration for Ehlers' Reversion Index (REVI) indicator."""

from enum import IntEnum


class ReversionIndexOutput(IntEnum):
    """Describes the outputs of the Reversion Index indicator."""

    RATIO = 0
    """Normalized window displacement ratio in [-1, +1]."""

    SMOOTH = 1
    """Primary 2-pole SuperSmoother of the reversion ratio."""

    TRIGGER = 2
    """Faster trigger 2-pole SuperSmoother of the reversion ratio."""

    BAND = 3
    """Envelope band spanned by Smooth and Trigger."""


Output = ReversionIndexOutput
