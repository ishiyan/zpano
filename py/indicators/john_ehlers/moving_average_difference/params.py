"""Parameters for Ehlers' Moving Average Difference (MAD) indicator."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Optional

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from ...core.component_triple_mnemonic import component_triple_mnemonic


@dataclass
class MovingAverageDifferenceParams:
    """Parameters to create an instance of Ehlers' Moving Average Difference indicator."""

    short_length: int = 8
    """The short simple moving average window length in bars.

    The value must be an integer >= 1. The default value is 8.
    """

    long_length: int = 23
    """The long simple moving average window length in bars (normalization denominator).

    The value must be an integer >= 1. The default value is 23.
    """

    bar_component: Optional[BarComponent] = None
    """A component of a bar to use when updating the indicator with a bar sample.

    If not set, the bar component defaults to Close and is not shown in the indicator mnemonic.
    """

    quote_component: Optional[QuoteComponent] = None
    """A component of a quote to use when updating the indicator with a quote sample.

    If not set, the quote component defaults to Mid and is not shown in the indicator mnemonic.
    """

    trade_component: Optional[TradeComponent] = None
    """A component of a trade to use when updating the indicator with a trade sample.

    If not set, the trade component defaults to Price and is not shown in the indicator mnemonic.
    """


Params = MovingAverageDifferenceParams


def default_params() -> MovingAverageDifferenceParams:
    """Return Ehlers' October 2021 TASC default parameters (`short_length=8, long_length=23`)."""
    return MovingAverageDifferenceParams()


def moving_average_difference_mnemonic(
    params: Optional[MovingAverageDifferenceParams] = None,
) -> str:
    """Build the mnemonic string for Ehlers' Moving Average Difference."""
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
    return f"mad({source.short_length}, {source.long_length}{comp_suffix})"
