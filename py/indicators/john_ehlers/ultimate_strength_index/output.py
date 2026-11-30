"""Output enumeration for Ehlers' Ultimate Strength Index indicator."""

from enum import IntEnum


class UltimateStrengthIndexOutput(IntEnum):
    """Describes the outputs of the Ultimate Strength Index indicator."""

    VALUE = 0
    """The normalized strength balance value in [-1, 1]."""


Output = UltimateStrengthIndexOutput
