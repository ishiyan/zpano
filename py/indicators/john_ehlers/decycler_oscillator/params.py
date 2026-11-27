"""Parameters for Ehlers' Decycler Oscillator indicator."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Optional

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from ...core.component_triple_mnemonic import component_triple_mnemonic


@dataclass
class DecyclerOscillatorParams:
    """Parameters to create an instance of the Decycler Oscillator indicator."""

    highpass_period1: float = 30.0
    """The cutoff period in bars for the first two-pole high-pass stage.

    Must be a finite real number >= 5.0 yielding a resolvable stable two-pole high-pass filter. The default value is 30.0.
    """

    highpass_period2: float = 60.0
    """The cutoff period in bars for the second two-pole high-pass stage.

    Must be a finite real number >= 5.0 yielding a resolvable stable two-pole high-pass filter. Equality and reversed order are supported. The default value is 60.0.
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


Params = DecyclerOscillatorParams


def default_params() -> DecyclerOscillatorParams:
    """Return Ehlers' Cycle Analytics for Traders Listing 4-2 default parameters."""
    return DecyclerOscillatorParams()


def format_number(value: float) -> str:
    """Format a float parameter cleanly for mnemonics without '-0'."""
    normalized = 0.0 if value == 0.0 else float(value)
    return f"{normalized:g}"


def decycler_oscillator_mnemonic(
    params: Optional[DecyclerOscillatorParams] = None,
) -> str:
    """Build the mnemonic string for DecyclerOscillator."""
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
    period1_text = format_number(source.highpass_period1)
    period2_text = format_number(source.highpass_period2)
    return f"dcclosc({period1_text}, {period2_text}{comp_suffix})"
