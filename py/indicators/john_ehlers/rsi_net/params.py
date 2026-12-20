"""Parameters for Ehlers' RSI with Noise Elimination Technology (RSIN)."""

from dataclasses import dataclass

from ...core.component_triple_mnemonic import component_triple_mnemonic
from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import QuoteComponent, DEFAULT_QUOTE_COMPONENT
from ....entities.trade_component import TradeComponent, DEFAULT_TRADE_COMPONENT


@dataclass
class RsiNetParams:
    """Parameters for an RSI NET instance."""

    rsi_length: int = 14
    """Number of consecutive price changes, at least one."""

    net_length: int = 14
    """Number of valid MyRSIs ranked against time, from 2 through 100."""

    bar_component: BarComponent | None = None
    """Bar component, defaulting to Close."""

    quote_component: QuoteComponent | None = None
    """Quote component, defaulting to Mid."""

    trade_component: TradeComponent | None = None
    """Trade component, defaulting to Price."""


def default_params() -> RsiNetParams:
    """Return Ehlers' December 2020 defaults."""
    return RsiNetParams()


def rsi_net_mnemonic(params: RsiNetParams) -> str:
    """Return the configured RSI NET mnemonic."""
    suffix = component_triple_mnemonic(
        DEFAULT_BAR_COMPONENT if params.bar_component is None else params.bar_component,
        DEFAULT_QUOTE_COMPONENT if params.quote_component is None else params.quote_component,
        DEFAULT_TRADE_COMPONENT if params.trade_component is None else params.trade_component,
    )
    return f"rsin({params.rsi_length}, {params.net_length}{suffix})"
