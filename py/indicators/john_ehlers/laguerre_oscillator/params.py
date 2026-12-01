"""Parameters for Ehlers' Laguerre Oscillator indicator."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Optional

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from ...core.component_triple_mnemonic import component_triple_mnemonic


@dataclass
class LaguerreOscillatorParams:
    """Parameters to create an instance of Ehlers' Laguerre Oscillator indicator."""

    length: float = 30.0
    """The critical period in bars for the L0 Ultimate Smoother stage.

    Must be a finite real number >= 1.0. Fractional values are supported. The default value is 30.0.
    """

    gamma: float = 0.5
    """The first-order Laguerre allpass stage coefficient.

    Must satisfy 0.0 <= gamma < 1.0. The default value is 0.5.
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


Params = LaguerreOscillatorParams


def default_params() -> LaguerreOscillatorParams:
    """Return Ehlers' July 2025 TASC default parameters for the Laguerre Oscillator."""
    return LaguerreOscillatorParams()


def format_number(number: float) -> str:
    """Format a float parameter cleanly for mnemonics without '-0'."""
    normalized = 0.0 if number == 0.0 else float(number)
    return f"{normalized:g}"


def laguerre_oscillator_mnemonic(
    params: Optional[LaguerreOscillatorParams] = None,
) -> str:
    """Build the mnemonic string for Ehlers' Laguerre Oscillator."""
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
    length_text = format_number(source.length)
    gamma_text = format_number(source.gamma)
    return f"lgosc({length_text}, {gamma_text}{comp_suffix})"
