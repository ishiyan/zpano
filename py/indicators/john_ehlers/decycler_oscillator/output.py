"""Output enumeration for Ehlers' Decycler Oscillator indicator."""

from enum import IntEnum


class DecyclerOscillatorOutput(IntEnum):
    """Describes the outputs of the Decycler Oscillator indicator."""

    VALUE = 0
    """The price-scale oscillator value (HP2 minus HP1)."""


Output = DecyclerOscillatorOutput
