"""Ehlers' Deviation-Scaled Oscillator (DSOSC) indicator package."""

from .deviation_scaled_oscillator import (
    DeviationScaledOscillator,
    DeviationScaledOscillatorState,
)
from .output import DeviationScaledOscillatorOutput, Output
from .params import (
    DeviationScaledOscillatorParams,
    Params,
    default_params,
    deviation_scaled_oscillator_mnemonic,
)

__all__ = [
    "DeviationScaledOscillator",
    "DeviationScaledOscillatorOutput",
    "DeviationScaledOscillatorParams",
    "DeviationScaledOscillatorState",
    "Output",
    "Params",
    "default_params",
    "deviation_scaled_oscillator_mnemonic",
]
