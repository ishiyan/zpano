"""Display parameters for Ehlers' Swami Aroon."""

from dataclasses import dataclass


@dataclass(frozen=True)
class SwamiAroonParams:
    """The inclusive display range for SWAARO."""

    min_period: int = 8
    """First displayed period, at least four."""
    max_period: int = 48
    """Last displayed period, between min_period and 60."""


def default_params() -> SwamiAroonParams:
    """Return the TradeStation display defaults."""
    return SwamiAroonParams()


def swami_aroon_mnemonic(params: SwamiAroonParams) -> str:
    """Return the configured SWAARO mnemonic."""
    return f"swaaro({params.min_period}, {params.max_period})"
