"""Parameters for Ehlers' Ultimate Oscillator indicator."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Optional

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from ...core.component_triple_mnemonic import component_triple_mnemonic


@dataclass
class UltimateOscillatorParams:
    """Parameters to create an instance of Ehlers' Ultimate Oscillator indicator."""

    band_edge: float = 20.0
    """The critical period of the short high-pass filter in bars.

    Must be a finite real number >= 1.0. Fractional values are supported. The default value is 20.0.
    """

    bandwidth: float = 2.0
    """The period ratio setting the long high-pass period to bandwidth * band_edge.

    Must be a finite real number >= 1.4 with a finite product. The default value is 2.0.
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


Params = UltimateOscillatorParams


def default_params() -> UltimateOscillatorParams:
    """Return Ehlers' April 2025 TASC article default parameters."""
    return UltimateOscillatorParams()


def format_number(value: float) -> str:
    """Format a float parameter cleanly for mnemonics without '-0'."""
    normalized = 0.0 if value == 0.0 else float(value)
    return f"{normalized:g}"


def ultimate_oscillator_mnemonic(
    params: Optional[UltimateOscillatorParams] = None,
) -> str:
    """Build the mnemonic string for Ehlers' Ultimate Oscillator."""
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
    band_edge_text = format_number(source.band_edge)
    bandwidth_text = format_number(source.bandwidth)
    return f"ulosc({band_edge_text}, {bandwidth_text}{comp_suffix})"
