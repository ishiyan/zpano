"""Output kind for Ehlers' RSI with Hann windowing (RSIH)."""

from enum import IntEnum


class RsiHannOutput(IntEnum):
    """Describes the RSI Hann output."""

    VALUE = 0
    """The Hann-weighted directional ratio in [-1, 1]."""
