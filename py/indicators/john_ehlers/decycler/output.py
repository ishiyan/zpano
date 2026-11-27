"""Output enumeration for Ehlers' Decycler indicator."""

from enum import IntEnum


class DecyclerOutput(IntEnum):
    """Describes the outputs of the Decycler indicator."""

    VALUE = 0
    """The price-scale low-pass trend value."""


Output = DecyclerOutput
