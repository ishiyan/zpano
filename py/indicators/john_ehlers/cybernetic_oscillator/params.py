"""Parameters for Ehlers' Cybernetic Oscillator indicator."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Optional

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from ...core.component_triple_mnemonic import component_triple_mnemonic


@dataclass
class CyberneticOscillatorParams:
    """Parameters to create an instance of Ehlers' Cybernetic Oscillator indicator."""

    highpass_length: float = 30.0
    """The second-order HighPass critical period in bars.

    Must be a finite real number >= 1.0. Fractional values are supported. The default value is 30.0.
    """

    lowpass_length: float = 20.0
    """The two-pole SuperSmoother lowpass critical period in bars.

    Must be a finite real number >= 1.0. Fractional values are supported. The default value is 20.0.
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


Params = CyberneticOscillatorParams


def default_params() -> CyberneticOscillatorParams:
    """Return Ehlers' June 2025 TASC article default parameters."""
    return CyberneticOscillatorParams()


def format_number(number: float) -> str:
    """Format a float parameter cleanly for mnemonics without '-0'."""
    normalized = 0.0 if number == 0.0 else float(number)
    return f"{normalized:g}"


def cybernetic_oscillator_mnemonic(
    params: Optional[CyberneticOscillatorParams] = None,
) -> str:
    """Build the mnemonic string for Ehlers' Cybernetic Oscillator."""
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
    highpass_text = format_number(source.highpass_length)
    lowpass_text = format_number(source.lowpass_length)
    return f"cyosc({highpass_text}, {lowpass_text}{comp_suffix})"
