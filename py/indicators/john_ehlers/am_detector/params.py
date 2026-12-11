"""Parameters for John Ehlers' AM Detector (AMD)."""

from dataclasses import dataclass


@dataclass
class AmDetectorParams:
    """Configuration of the two complete windows and fixed input mode."""

    envelope_length: int = 4
    """The number of rectified differences per maximum; integer >= 1, default 4."""

    average_length: int = 8
    """The number of complete envelopes per average; integer >= 1, default 8."""

    input_mode: str = 'close_open'
    """The fixed input contract: close_open (default) or close_difference."""


Params = AmDetectorParams


def default_params() -> AmDetectorParams:
    """Return the article's four-bar envelope and eight-bar average defaults."""
    return AmDetectorParams()


def am_detector_mnemonic(params: AmDetectorParams) -> str:
    """Build the AMD mnemonic, including a non-default input mode."""
    mode = '' if params.input_mode == 'close_open' else ',close_difference'
    return f'amd({params.envelope_length},{params.average_length}{mode})'
