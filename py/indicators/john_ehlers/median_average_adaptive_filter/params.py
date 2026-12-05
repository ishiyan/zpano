"""Parameters and mnemonic helpers for Ehlers' Median-Average Adaptive Filter (MAAF)."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Optional

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from ...core.component_triple_mnemonic import component_triple_mnemonic

DEFAULT_THRESHOLD: float = 0.002


@dataclass
class MedianAverageAdaptiveFilterParams:
    """Parameters to create an instance of Ehlers' Median-Average Adaptive Filter (MAAF)."""

    threshold: float = DEFAULT_THRESHOLD
    """Relative median-to-trial-EMA discrepancy threshold (nonnegative fraction).

    A value of 0.002 represents 0.2 percent. Zero is permitted (exact agreement search
    with minimum output length clamp of 3); values >= 0.2 skip the search loop per the
    source 0.2 discrepancy sentinel. Default: 0.002.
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


Params = MedianAverageAdaptiveFilterParams


def default_params() -> MedianAverageAdaptiveFilterParams:
    """Return Ehlers' March 2005 TASC article default parameters."""
    return MedianAverageAdaptiveFilterParams()


def format_number(number: float) -> str:
    """Format a float parameter cleanly for mnemonics without '-0'."""
    normalized = 0.0 if number == 0.0 else float(number)
    return f"{normalized:g}"


def median_average_adaptive_filter_mnemonic(
    params: Optional[MedianAverageAdaptiveFilterParams] = None,
) -> str:
    """Build the mnemonic string for Ehlers' Median-Average Adaptive Filter."""
    source = default_params() if params is None else params
    bar_component = (
        source.bar_component
        if source.bar_component is not None
        else DEFAULT_BAR_COMPONENT
    )
    quote_component = (
        source.quote_component
        if source.quote_component is not None
        else DEFAULT_QUOTE_COMPONENT
    )
    trade_component = (
        source.trade_component
        if source.trade_component is not None
        else DEFAULT_TRADE_COMPONENT
    )
    component_suffix = component_triple_mnemonic(
        bar_component, quote_component, trade_component
    )
    threshold_text = format_number(source.threshold)
    return f"maaf({threshold_text}{component_suffix})"
