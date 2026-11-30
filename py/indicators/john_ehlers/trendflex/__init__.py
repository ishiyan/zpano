"""Ehlers' Trendflex (TRFL) indicator package."""

from .output import Output, TrendflexOutput
from .params import (
    Params,
    TrendflexParams,
    default_params,
    trendflex_mnemonic,
)
from .trendflex import Trendflex, TrendflexState

__all__ = [
    "Output",
    "Params",
    "Trendflex",
    "TrendflexOutput",
    "TrendflexParams",
    "TrendflexState",
    "default_params",
    "trendflex_mnemonic",
]
