"""Output kind for Ehlers' My RSI (MYRSI)."""

from enum import IntEnum


class MyRsiOutput(IntEnum):
    """Describes the My RSI output."""

    VALUE = 0
    """The centered gain/loss ratio of SuperSmoother-filtered prices."""
