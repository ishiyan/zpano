"""Output enumeration for Ehlers' Laguerre Filter."""

from enum import IntEnum


class LaguerreFilterOutput(IntEnum):
    """Describes the outputs of the Laguerre Filter."""

    VALUE = 0
    """The five-tap weighted Laguerre filter output (L0 + 4*L1 + 6*L2 + 4*L3 + L4) / 16."""

    ULTIMATE_SMOOTHER = 1
    """The companion L0 Ultimate Smoother stage."""


Output = LaguerreFilterOutput
