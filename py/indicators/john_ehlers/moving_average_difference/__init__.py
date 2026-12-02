"""Ehlers' Moving Average Difference (MAD) indicator package."""

from .moving_average_difference import (
    MovingAverageDifference,
    MovingAverageDifferenceState,
)
from .output import MovingAverageDifferenceOutput, Output
from .params import (
    MovingAverageDifferenceParams,
    Params,
    default_params,
    moving_average_difference_mnemonic,
)

__all__ = [
    "MovingAverageDifference",
    "MovingAverageDifferenceOutput",
    "MovingAverageDifferenceParams",
    "MovingAverageDifferenceState",
    "Output",
    "Params",
    "default_params",
    "moving_average_difference_mnemonic",
]
