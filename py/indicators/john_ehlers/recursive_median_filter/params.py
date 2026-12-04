"""Parameters and mnemonic helpers for Ehlers' Recursive Median Filter (RMF)."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Optional

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from ...core.component_triple_mnemonic import component_triple_mnemonic


@dataclass
class RecursiveMedianFilterParams:
    """Parameters to create an instance of Ehlers' Recursive Median Filter (RMF)."""

    lowpass_period: float = 12.0
    """The lowpass critical period in bars controlling the recursive EMA smoothing stage.

    Must be a finite real number strictly greater than 4.0 producing a representable
    smoothing coefficient in (0, 1). Fractional values are supported. The default value is 12.0.
    """

    bar_component: Optional[BarComponent] = None
    """A component of a bar to use when updating the indicator with a bar sample.

    If not set, the bar component defaults to ClosePrice and is not shown in the indicator mnemonic.
    """

    quote_component: Optional[QuoteComponent] = None
    """A component of a quote to use when updating the indicator with a quote sample.

    If not set, the quote component defaults to MidPrice and is not shown in the indicator mnemonic.
    """

    trade_component: Optional[TradeComponent] = None
    """A component of a trade to use when updating the indicator with a trade sample.

    If not set, the trade component defaults to Price and is not shown in the indicator mnemonic.
    """


Params = RecursiveMedianFilterParams


def default_params() -> RecursiveMedianFilterParams:
    """Return Ehlers' March 2018 TASC article default parameters."""
    return RecursiveMedianFilterParams()


def format_number(number: float) -> str:
    """Format a float parameter cleanly for mnemonics without '-0'."""
    normalized = 0.0 if number == 0.0 else float(number)
    return f"{normalized:g}"


def recursive_median_filter_mnemonic(
    params: Optional[RecursiveMedianFilterParams] = None,
) -> str:
    """Build the mnemonic string for Ehlers' Recursive Median Filter."""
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
    period_text = format_number(source.lowpass_period)
    return f"rmf({period_text}{comp_suffix})"
