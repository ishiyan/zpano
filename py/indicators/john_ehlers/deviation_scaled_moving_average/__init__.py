"""Ehlers' Deviation-Scaled Moving Average (DSMA) indicator package."""

from .deviation_scaled_moving_average import (
    DeviationScaledMovingAverage,
    DeviationScaledMovingAverageState,
)
from .output import DeviationScaledMovingAverageOutput, Output
from .params import (
    DeviationScaledMovingAverageParams,
    Params,
    default_params,
    deviation_scaled_moving_average_mnemonic,
)

__all__ = [
    "DeviationScaledMovingAverage",
    "DeviationScaledMovingAverageOutput",
    "DeviationScaledMovingAverageParams",
    "DeviationScaledMovingAverageState",
    "Output",
    "Params",
    "default_params",
    "deviation_scaled_moving_average_mnemonic",
]
