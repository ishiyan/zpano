"""Output kind for Ehlers' Rocket RSI (RORSI)."""

from enum import IntEnum


class RocketRsiOutput(IntEnum):
    """Describes the Rocket RSI output."""

    VALUE = 0
    """The Fisher-transformed gain/loss ratio of smoothed momentum."""
