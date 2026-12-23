"""Output kind for Ehlers' Swami Aroon."""

from enum import IntEnum


class SwamiAroonOutput(IntEnum):
    """Describes the Swami Aroon output."""

    VALUE = 0
    """The binary Aroon heatmap column."""
