"""Parameters for Ehlers' My RSI (MYRSI)."""

from dataclasses import dataclass

from ...core.component_triple_mnemonic import component_triple_mnemonic
from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import QuoteComponent, DEFAULT_QUOTE_COMPONENT
from ....entities.trade_component import TradeComponent, DEFAULT_TRADE_COMPONENT


@dataclass
class MyRsiParams:
    """Parameters for a My RSI instance."""

    smooth_length: float = 8.0
    """The real SuperSmoother period, at least three."""

    rsi_length: int = 10
    """The number of filtered changes, at least one."""

    bar_component: BarComponent | None = None
    """The bar component to use, defaulting to Close."""

    quote_component: QuoteComponent | None = None
    """The quote component to use, defaulting to Mid."""

    trade_component: TradeComponent | None = None
    """The trade component to use, defaulting to Price."""


def default_params() -> MyRsiParams:
    """Return Ehlers' May 2018 defaults."""
    return MyRsiParams()


def my_rsi_mnemonic(params: MyRsiParams) -> str:
    """Return the configured My RSI mnemonic."""
    suffix = component_triple_mnemonic(
        DEFAULT_BAR_COMPONENT if params.bar_component is None else params.bar_component,
        DEFAULT_QUOTE_COMPONENT if params.quote_component is None else params.quote_component,
        DEFAULT_TRADE_COMPONENT if params.trade_component is None else params.trade_component,
    )
    smooth_length = repr(float(params.smooth_length)).removesuffix('.0')
    return f"myrsi({smooth_length}, {params.rsi_length}{suffix})"
