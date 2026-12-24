"""Parameters for Ehlers' Swami Market Mode."""

from dataclasses import dataclass
from decimal import Decimal

from ....entities.bar_component import BarComponent
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from ...core.component_triple_mnemonic import component_triple_mnemonic


@dataclass(frozen=True)
class SwamiMarketModeParams:
    """Configure the inclusive period bank, bandwidth, thresholds, and inputs."""

    min_period: int = 4
    max_period: int = 48
    delta: float = 0.25
    fraction: float = 0.25
    peak_average_length: int = 50
    bar_component: BarComponent | None = None
    quote_component: QuoteComponent | None = None
    trade_component: TradeComponent | None = None


def default_params() -> SwamiMarketModeParams:
    """Return the OmniTrader defaults."""
    return SwamiMarketModeParams()


def swami_market_mode_mnemonic(params: SwamiMarketModeParams) -> str:
    """Format the SWAMAM mnemonic and its input component suffix."""
    suffix = component_triple_mnemonic(
        BarComponent.MEDIAN if params.bar_component is None else params.bar_component,
        DEFAULT_QUOTE_COMPONENT if params.quote_component is None else params.quote_component,
        DEFAULT_TRADE_COMPONENT if params.trade_component is None else params.trade_component,
    )
    delta = format(Decimal(str(float(params.delta))), "f").removesuffix(".0")
    fraction = format(Decimal(str(float(params.fraction))), "f").removesuffix(".0")
    return f"swamam({params.min_period}, {params.max_period}, {delta}, {fraction}, {params.peak_average_length}{suffix})"
