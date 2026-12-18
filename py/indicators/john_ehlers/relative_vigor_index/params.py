"""Parameters for John Ehlers' Relative Vigor Index (RVI)."""

from dataclasses import dataclass


@dataclass
class RelativeVigorIndexParams:
    """Summation length and published signal variant."""

    length: int = 10
    """Number of filtered body and range observations to sum, at least 1."""

    trigger_mode: str = 'fir'
    """Use the article's four-bar FIR or the book's one-bar lag."""


def default_params() -> RelativeVigorIndexParams:
    """Return Ehlers' defaults from the January 2002 article."""
    return RelativeVigorIndexParams()


def relative_vigor_index_mnemonic(params: RelativeVigorIndexParams) -> str:
    """Build the mnemonic from the length and trigger mode."""
    return f'rvi({params.length}, {params.trigger_mode})'
