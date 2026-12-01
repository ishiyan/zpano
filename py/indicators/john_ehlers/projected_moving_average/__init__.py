"""Ehlers' Projected Moving Average (PMA) package."""

from .output import Output, ProjectedMovingAverageOutput
from .params import (
    Params,
    ProjectedMovingAverageParams,
    default_params,
    projected_moving_average_mnemonic,
    projected_moving_average_prediction_mnemonic,
    projected_moving_average_slope_mnemonic,
    projected_moving_average_slope_prediction_mnemonic,
    projected_moving_average_sma_mnemonic,
)
from .projected_moving_average import (
    PMAResult,
    ProjectedMovingAverage,
    ProjectedMovingAverageResult,
    ProjectedMovingAverageState,
)

__all__ = [
    "Output",
    "PMAResult",
    "Params",
    "ProjectedMovingAverage",
    "ProjectedMovingAverageOutput",
    "ProjectedMovingAverageParams",
    "ProjectedMovingAverageResult",
    "ProjectedMovingAverageState",
    "default_params",
    "projected_moving_average_mnemonic",
    "projected_moving_average_prediction_mnemonic",
    "projected_moving_average_slope_mnemonic",
    "projected_moving_average_slope_prediction_mnemonic",
    "projected_moving_average_sma_mnemonic",
]
