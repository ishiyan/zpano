"""Parameters for Ehlers' Continuation Index (CONI)."""

from dataclasses import dataclass

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import QuoteComponent, DEFAULT_QUOTE_COMPONENT
from ....entities.trade_component import TradeComponent, DEFAULT_TRADE_COMPONENT
from ...core.component_triple_mnemonic import component_triple_mnemonic


@dataclass
class ContinuationIndexParams:
    """Parameters to create a Continuation Index."""

    gamma: float = 0.8
    """The stage retention coefficient. Must be finite in [0, 1). Default: 0.8."""

    order: int = 8
    """The number of stages. Must be an integer from 1 to 10. Default: 8."""

    length: int = 40
    """The normalization window and slow filter period. Must be positive. Default: 40."""

    bar_component: BarComponent | None = None
    """The bar component. If unset, Close is used and omitted from the mnemonic."""

    quote_component: QuoteComponent | None = None
    """The quote component. If unset, Mid is used and omitted from the mnemonic."""

    trade_component: TradeComponent | None = None
    """The trade component. If unset, Price is used and omitted from the mnemonic."""


def continuation_index_mnemonic(params: ContinuationIndexParams | None = None) -> str:
    """Build the Continuation Index mnemonic."""
    source = default_params() if params is None else params
    bar_comp = DEFAULT_BAR_COMPONENT if source.bar_component is None else source.bar_component
    quote_comp = DEFAULT_QUOTE_COMPONENT if source.quote_component is None else source.quote_component
    trade_comp = DEFAULT_TRADE_COMPONENT if source.trade_component is None else source.trade_component
    gamma_text = "0" if source.gamma == 0.0 else repr(float(source.gamma)).replace("e-0", "e-")
    suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp)
    return f"coni({gamma_text}, {source.order}, {source.length}{suffix})"


def default_params() -> ContinuationIndexParams:
    """Return Ehlers' September 2025 article defaults."""
    return ContinuationIndexParams()
