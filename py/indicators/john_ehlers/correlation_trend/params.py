"""Parameters and mnemonic helpers for Ehlers' Correlation Trend (CORT)."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Optional

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from ...core.component_triple_mnemonic import component_triple_mnemonic


@dataclass
class CorrelationTrendParams:
    """Parameters to create an instance of CorrelationTrend."""

    length: int = 20
    """Trailing price window length in bars (>= 1).

    The default value from Ehlers' May 2020 TASC article is 20.
    """

    bar_component: Optional[BarComponent] = None
    """Bar component used by update_bar(); None defaults to Close and is omitted from the mnemonic."""

    quote_component: Optional[QuoteComponent] = None
    """Quote component used by update_quote(); None defaults to Mid and is omitted from the mnemonic."""

    trade_component: Optional[TradeComponent] = None
    """Trade component used by update_trade(); None defaults to Price and is omitted from the mnemonic."""


Params = CorrelationTrendParams


def default_params() -> CorrelationTrendParams:
    """Return Ehlers' May 2020 TASC default parameters (`length=20`)."""
    return CorrelationTrendParams()


def correlation_trend_mnemonic(
    parameters: Optional[CorrelationTrendParams] = None,
) -> str:
    """Build the mnemonic string for CorrelationTrend."""
    source = default_params() if parameters is None else parameters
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
    return f"cort({source.length}{comp_suffix})"
