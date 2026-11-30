"""Parameters for Ehlers' Trendflex (TRFL) indicator."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Optional

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from ...core.component_triple_mnemonic import component_triple_mnemonic


@dataclass
class TrendflexParams:
    """Parameters to create an instance of Trendflex."""

    length: int = 20
    """Assumed cycle period and difference-window length in bars (>= 1).

    The internal two-pole SuperSmoother uses exact half-period ``0.5 * length``.
    The default value from Ehlers' February 2020 TASC article is 20.
    """

    bar_component: Optional[BarComponent] = None
    """A component of a bar to use when updating the indicator with a bar sample.

    If not set, the bar component defaults to Close and is omitted from the mnemonic.
    """

    quote_component: Optional[QuoteComponent] = None
    """A component of a quote to use when updating the indicator with a quote sample.

    If not set, the quote component defaults to Mid and is omitted from the mnemonic.
    """

    trade_component: Optional[TradeComponent] = None
    """A component of a trade to use when updating the indicator with a trade sample.

    If not set, the trade component defaults to Price and is omitted from the mnemonic.
    """


Params = TrendflexParams


def default_params() -> TrendflexParams:
    """Return Ehlers' February 2020 TASC default parameters (length=20)."""
    return TrendflexParams()


def trendflex_mnemonic(params: Optional[TrendflexParams] = None) -> str:
    """Build the mnemonic string for Trendflex."""
    source = default_params() if params is None else params
    bar_comp = (
        source.bar_component
        if source.bar_component is not None
        else DEFAULT_BAR_COMPONENT
    )
    quote_comp = (
        source.quote_component
        if source.quote_component is not None
        else DEFAULT_QUOTE_COMPONENT
    )
    trade_comp = (
        source.trade_component
        if source.trade_component is not None
        else DEFAULT_TRADE_COMPONENT
    )
    comp_suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp)
    return f"trfl({source.length}{comp_suffix})"
