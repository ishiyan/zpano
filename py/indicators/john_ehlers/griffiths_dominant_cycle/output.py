"""Output enumeration for Ehlers' Griffiths Dominant Cycle."""

from enum import IntEnum


class GriffithsDominantCycleOutput(IntEnum):
    """Describes the outputs of the Griffiths Dominant Cycle indicator."""

    VALUE = 0
    """The dominant cycle period in bars."""


Output = GriffithsDominantCycleOutput
