"""Parameters for Ehlers' Swami Swing Wave."""

from dataclasses import dataclass
from decimal import Decimal

from ....entities.bar_component import DEFAULT_BAR_COMPONENT, BarComponent
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from ...core.component_triple_mnemonic import component_triple_mnemonic


@dataclass(frozen=True)
class SwamiSwingWaveParams:
    """Configure the inclusive period bank, bandwidth, and input components."""

    min_period: int = 8
    max_period: int = 40
    delta: float = 0.1
    bar_component: BarComponent | None = None
    quote_component: QuoteComponent | None = None
    trade_component: TradeComponent | None = None


def default_params() -> SwamiSwingWaveParams:
    """Return the NinjaTrader defaults."""
    return SwamiSwingWaveParams()


def swami_swing_wave_mnemonic(params: SwamiSwingWaveParams) -> str:
    """Format the SWASW mnemonic and its input component suffix."""
    suffix = component_triple_mnemonic(
        DEFAULT_BAR_COMPONENT if params.bar_component is None else params.bar_component,
        DEFAULT_QUOTE_COMPONENT if params.quote_component is None else params.quote_component,
        DEFAULT_TRADE_COMPONENT if params.trade_component is None else params.trade_component,
    )
    delta = format(Decimal(str(float(params.delta))), "f").removesuffix(".0")
    return f"swasw({params.min_period}, {params.max_period}, {delta}{suffix})"
