"""Output kind for Ehlers' Inverse Fisher Cyber Cycle."""

from enum import IntEnum


class InverseFisherCyberCycleOutput(IntEnum):
    """The output series of IFCC."""

    VALUE = 0
    """The inverse Fisher-transformed Cyber Cycle."""
