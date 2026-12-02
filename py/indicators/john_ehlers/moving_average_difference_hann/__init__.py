"""Ehlers' Moving Average Difference-Hann (MADH) indicator package."""

from .moving_average_difference_hann import (
    MovingAverageDifferenceHann,
    MovingAverageDifferenceHannState,
)
from .output import MovingAverageDifferenceHannOutput, Output
from .params import (
    MovingAverageDifferenceHannParams,
    Params,
    default_params,
    format_number,
    moving_average_difference_hann_mnemonic,
)

__all__ = [
    "MovingAverageDifferenceHann",
    "MovingAverageDifferenceHannOutput",
    "MovingAverageDifferenceHannParams",
    "MovingAverageDifferenceHannState",
    "Output",
    "Params",
    "default_params",
    "format_number",
    "moving_average_difference_hann_mnemonic",
]
