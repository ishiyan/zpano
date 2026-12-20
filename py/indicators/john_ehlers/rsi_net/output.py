"""Output kinds for Ehlers' RSI with Noise Elimination Technology (RSIN)."""

from enum import IntEnum


class RsiNetOutput(IntEnum):
    """Describes the RSI NET outputs in display order."""

    MYRSI = 0
    """Unsmoothed normalized gain/loss imbalance."""

    NET = 1
    """Kendall tau-a of recent MyRSI values against time."""
