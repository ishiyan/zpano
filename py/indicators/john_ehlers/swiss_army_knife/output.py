"""Output of the Swiss Army Knife indicator."""

from enum import IntEnum


class SwissArmyKnifeOutput(IntEnum):
    """Output kinds for the Swiss Army Knife."""

    VALUE = 0
    """The filtered sample."""
