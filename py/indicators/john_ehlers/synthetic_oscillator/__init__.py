"""Ehlers' Synthetic Oscillator indicator package."""

from .output import Output, SyntheticOscillatorOutput
from .params import (
    Params,
    SyntheticOscillatorParams,
    default_params,
    format_number,
    synthetic_oscillator_mnemonic,
)
from .synthetic_oscillator import SyntheticOscillator, SyntheticOscillatorState

__all__ = [
    "Output",
    "Params",
    "SyntheticOscillator",
    "SyntheticOscillatorOutput",
    "SyntheticOscillatorParams",
    "SyntheticOscillatorState",
    "default_params",
    "format_number",
    "synthetic_oscillator_mnemonic",
]
