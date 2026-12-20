"""Parameters for Ehlers' RSI with Hann windowing (RSIH)."""

from dataclasses import dataclass

from ...core.component_triple_mnemonic import component_triple_mnemonic
from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import QuoteComponent, DEFAULT_QUOTE_COMPONENT
from ....entities.trade_component import TradeComponent, DEFAULT_TRADE_COMPONENT


@dataclass
class RsiHannParams:
    """Parameters for an RSI Hann instance."""

    length: int = 14
    """The number of consecutive price differences to weigh, at least one."""

    bar_component: BarComponent | None = None
    """The bar component to use, defaulting to Close."""

    quote_component: QuoteComponent | None = None
    """The quote component to use, defaulting to Mid."""

    trade_component: TradeComponent | None = None
    """The trade component to use, defaulting to Price."""


def default_params() -> RsiHannParams:
    """Return Ehlers' January 2022 defaults."""
    return RsiHannParams()


def rsi_hann_mnemonic(params: RsiHannParams) -> str:
    """Return the configured RSI Hann mnemonic."""
    suffix = component_triple_mnemonic(
        DEFAULT_BAR_COMPONENT if params.bar_component is None else params.bar_component,
        DEFAULT_QUOTE_COMPONENT if params.quote_component is None else params.quote_component,
        DEFAULT_TRADE_COMPONENT if params.trade_component is None else params.trade_component,
    )
    return f"rsih({params.length}{suffix})"
