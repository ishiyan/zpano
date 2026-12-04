"""Output enumeration for Ehlers' Recursive Median Filter (RMF) indicator."""

from enum import IntEnum


class RecursiveMedianFilterOutput(IntEnum):
    """Describes the outputs of the Recursive Median Filter indicator."""

    VALUE = 0
    """The price-scale recursive median filtered value."""


Output = RecursiveMedianFilterOutput
