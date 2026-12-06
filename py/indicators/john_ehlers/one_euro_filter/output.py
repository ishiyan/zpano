"""Output enumeration for Ehlers' One Euro Filter (OEF) indicator."""

from enum import IntEnum


class OneEuroFilterOutput(IntEnum):
    """Describes the outputs of the One Euro Filter indicator."""

    VALUE = 0
    """The adaptive period-based One Euro filtered price value."""


Output = OneEuroFilterOutput
