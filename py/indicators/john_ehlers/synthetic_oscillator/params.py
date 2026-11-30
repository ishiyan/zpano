"""Parameters for Ehlers' Synthetic Oscillator indicator."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Optional

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from ...core.component_triple_mnemonic import component_triple_mnemonic


@dataclass
class SyntheticOscillatorParams:
    """Parameters to create an instance of Ehlers' Synthetic Oscillator indicator."""

    lower_bound: float = 15.0
    """The SuperSmoother critical period and minimum measured dominant cycle in bars.

    Must be a finite real number >= 1.0 and <= upper_bound. The default value is 15.0.
    """

    upper_bound: float = 25.0
    """The measurement high-pass critical period and maximum measured dominant cycle in bars.

    Must be a finite real number >= 1.0 and >= lower_bound. The default value is 25.0.
    """

    length: int = 4
    """The declared TradeStation compatibility length parameter.

    Must be a positive integer >= 1. Retained for source compatibility; the default value is 4.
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


Params = SyntheticOscillatorParams


def default_params() -> SyntheticOscillatorParams:
    """Return Ehlers' April 2026 TASC default parameters."""
    return SyntheticOscillatorParams()


def format_number(number: float) -> str:
    """Format a float parameter cleanly for mnemonics without '-0'."""
    normalized = 0.0 if number == 0.0 else float(number)
    return f"{normalized:g}"


def synthetic_oscillator_mnemonic(
    params: Optional[SyntheticOscillatorParams] = None,
) -> str:
    """Build the mnemonic string for Ehlers' Synthetic Oscillator."""
    source = default_params() if params is None else params
    resolved_bar = (
        source.bar_component
        if source.bar_component is not None
        else DEFAULT_BAR_COMPONENT
    )
    resolved_quote = (
        source.quote_component
        if source.quote_component is not None
        else DEFAULT_QUOTE_COMPONENT
    )
    resolved_trade = (
        source.trade_component
        if source.trade_component is not None
        else DEFAULT_TRADE_COMPONENT
    )
    component_suffix = component_triple_mnemonic(
        resolved_bar, resolved_quote, resolved_trade
    )
    lower_text = format_number(source.lower_bound)
    upper_text = format_number(source.upper_bound)
    return f"syosc({lower_text}, {upper_text}, {source.length}{component_suffix})"
