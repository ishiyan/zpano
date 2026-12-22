"""Output indices for Ehlers' Adaptive SuperSmoother (ADASUS)."""

from enum import IntEnum


class AdaptiveSuperSmootherOutput(IntEnum):
    """Enumerate the four scalar outputs in streaming order."""

    SS = 0
    FIXED_SS = 1
    OSC = 2
    PERIOD = 3
