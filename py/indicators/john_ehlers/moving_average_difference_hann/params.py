"""Parameters for Ehlers' Moving Average Difference-Hann (MADH) indicator."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Optional

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from ...core.component_triple_mnemonic import component_triple_mnemonic


@dataclass
class MovingAverageDifferenceHannParams:
    """Parameters to create an instance of Ehlers' Moving Average Difference-Hann indicator."""

    short_length: int = 8
    """The short Hann FIR window length in bars.

    The value must be an integer >= 1. The default value is 8.
    """

    dominant_cycle: float = 27.0
    """The fixed design dominant cycle period in bars used to derive the long Hann window length.

    Must be a finite real number >= 1.0. Fractional values are supported; the long length is
    derived via integer truncation `trunc(short_length + dominant_cycle / 2.0)`. The default value is 27.0.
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


Params = MovingAverageDifferenceHannParams


def default_params() -> MovingAverageDifferenceHannParams:
    """Return Ehlers' November 2021 TASC default parameters (`short_length=8, dominant_cycle=27.0`)."""
    return MovingAverageDifferenceHannParams()


def format_number(number: float) -> str:
    """Format a float parameter cleanly for mnemonics without '-0'."""
    normalized = 0.0 if number == 0.0 else float(number)
    return f"{normalized:g}"


def moving_average_difference_hann_mnemonic(
    params: Optional[MovingAverageDifferenceHannParams] = None,
) -> str:
    """Build the mnemonic string for Ehlers' Moving Average Difference-Hann."""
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
    cycle_text = format_number(source.dominant_cycle)
    return f"madh({source.short_length}, {cycle_text}{comp_suffix})"
