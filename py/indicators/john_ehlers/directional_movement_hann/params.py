"""Parameters for Ehlers' Directional Movement Hann (DMH)."""

from dataclasses import dataclass


@dataclass
class DirectionalMovementHannParams:
    """Configure the inverse EMA gain and Hann window length."""

    length: int = 14


def default_params() -> DirectionalMovementHannParams:
    """Return Ehlers' default length of 14."""
    return DirectionalMovementHannParams()


def directional_movement_hann_mnemonic(params: DirectionalMovementHannParams) -> str:
    """Build the DMH mnemonic from the length."""
    return f'dmh({params.length})'
