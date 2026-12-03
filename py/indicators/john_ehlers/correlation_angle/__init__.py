"""Ehlers' Correlation Angle (CORA) package."""

from .correlation_angle import (
    CorrelationAngle,
    CorrelationAngleResult,
    CorrelationAngleState,
)
from .output import CorrelationAngleOutput, Output
from .params import (
    CorrelationAngleParams,
    Params,
    correlation_angle_imag_mnemonic,
    correlation_angle_mnemonic,
    correlation_angle_real_mnemonic,
    correlation_angle_state_mnemonic,
    default_params,
)

__all__ = [
    "CorrelationAngle",
    "CorrelationAngleOutput",
    "CorrelationAngleParams",
    "CorrelationAngleResult",
    "CorrelationAngleState",
    "Output",
    "Params",
    "correlation_angle_imag_mnemonic",
    "correlation_angle_mnemonic",
    "correlation_angle_real_mnemonic",
    "correlation_angle_state_mnemonic",
    "default_params",
]
