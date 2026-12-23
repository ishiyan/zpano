"""Configuration for Ehlers' Swami Commodity Channel Index."""

from dataclasses import dataclass


@dataclass(frozen=True)
class SwamiCommodityChannelIndexParams:
    """The inclusive period range and EMA weight for SWACCI."""

    min_period: int = 12
    """Shortest CCI period, at least two."""
    max_period: int = 48
    """Longest CCI period, at least min_period."""
    alpha: float = 0.33
    """EMA weight, greater than zero and at most one."""


def default_params() -> SwamiCommodityChannelIndexParams:
    """Return the TradeStation defaults."""
    return SwamiCommodityChannelIndexParams()


def swami_commodity_channel_index_mnemonic(params: SwamiCommodityChannelIndexParams) -> str:
    """Return the configured SWACCI mnemonic."""
    alpha = str(float(params.alpha)).removesuffix(".0")
    return f"swacci({params.min_period}, {params.max_period}, {alpha})"
