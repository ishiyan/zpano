"""Ehlers' Median-Average Adaptive Filter (MAAF) indicator package."""

from .median_average_adaptive_filter import (
    MedianAverageAdaptiveFilter,
    MedianAverageAdaptiveFilterState,
)
from .output import MedianAverageAdaptiveFilterOutput, Output
from .params import (
    MedianAverageAdaptiveFilterParams,
    Params,
    default_params,
    format_number,
    median_average_adaptive_filter_mnemonic,
)

__all__ = [
    "MedianAverageAdaptiveFilter",
    "MedianAverageAdaptiveFilterOutput",
    "MedianAverageAdaptiveFilterParams",
    "MedianAverageAdaptiveFilterState",
    "Output",
    "Params",
    "default_params",
    "format_number",
    "median_average_adaptive_filter_mnemonic",
]
