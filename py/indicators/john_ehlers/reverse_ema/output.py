"""The output of the Reverse EMA indicator."""

from enum import IntEnum


class ReverseEmaOutput(IntEnum):
    """Describes the output of the Reverse EMA indicator."""

    VALUE = 0
    """The difference between the forward EMA and the scaled final reverse stage."""
