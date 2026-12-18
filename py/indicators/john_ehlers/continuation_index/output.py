"""Outputs of Ehlers' Continuation Index."""

from enum import IntEnum


class ContinuationIndexOutput(IntEnum):
    """Identifies the scalar Continuation Index output."""

    VALUE = 0
    """The continuation value in [-1, 1] after priming."""
