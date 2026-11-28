"""Ehlers' Empirical Mode Decomposition package."""

from .empirical_mode_decomposition import (
    DecompositionOutput,
    DecompositionState,
    EmpiricalModeDecomposition,
    PEAK_AVERAGE_LENGTH,
)
from .output import EmpiricalModeDecompositionOutput, Output
from .params import (
    EmpiricalModeDecompositionParams,
    Params,
    default_params,
    empirical_mode_decomposition_average_peak_mnemonic,
    empirical_mode_decomposition_average_valley_mnemonic,
    empirical_mode_decomposition_fraction_average_peak_mnemonic,
    empirical_mode_decomposition_fraction_average_valley_mnemonic,
    empirical_mode_decomposition_mnemonic,
    format_number,
)

__all__ = [
    "DecompositionOutput",
    "DecompositionState",
    "EmpiricalModeDecomposition",
    "EmpiricalModeDecompositionOutput",
    "EmpiricalModeDecompositionParams",
    "Output",
    "PEAK_AVERAGE_LENGTH",
    "Params",
    "default_params",
    "empirical_mode_decomposition_average_peak_mnemonic",
    "empirical_mode_decomposition_average_valley_mnemonic",
    "empirical_mode_decomposition_fraction_average_peak_mnemonic",
    "empirical_mode_decomposition_fraction_average_valley_mnemonic",
    "empirical_mode_decomposition_mnemonic",
    "format_number",
]
