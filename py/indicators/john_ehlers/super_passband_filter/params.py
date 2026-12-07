"""Parameters and mnemonic helpers for Ehlers' Super Passband Filter (SPBF)."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Optional

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from ...core.component_triple_mnemonic import component_triple_mnemonic

DEFAULT_PERIOD1: float = 40.0
DEFAULT_PERIOD2: float = 60.0
DEFAULT_RMS_WINDOW: int = 50


@dataclass
class SuperPassbandFilterParams:
    """Parameters to create an instance of Ehlers' Super Passband Filter (SPBF)."""

    period1: float = DEFAULT_PERIOD1
    """First EMA heuristic critical period in bars.

    Must be a finite real number strictly greater than 2.5. The default value is 40.0.
    """

    period2: float = DEFAULT_PERIOD2
    """Second EMA heuristic critical period in bars.

    Must be a finite real number strictly greater than 2.5. The default value is 60.0.
    """

    rms_window: int = DEFAULT_RMS_WINDOW
    """Rolling window length and divisor for the passband RMS calculation.

    Must be an integer >= 1. The default value is 50.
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


Params = SuperPassbandFilterParams


def default_params() -> SuperPassbandFilterParams:
    """Return Ehlers' July 2016 Super Passband Filter default parameters."""
    return SuperPassbandFilterParams()


def format_number(number: float) -> str:
    """Format a numeric parameter cleanly for mnemonics without '-0'."""
    normalized = 0.0 if number == 0.0 else float(number)
    return f"{normalized:g}"


def _format_mnemonic(
    prefix: str,
    params: Optional[SuperPassbandFilterParams] = None,
) -> str:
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
    period1_text = format_number(source.period1)
    period2_text = format_number(source.period2)
    window_text = format_number(source.rms_window)
    return f"{prefix}({period1_text}, {period2_text}, {window_text}{comp_suffix})"


def super_passband_filter_mnemonic(
    params: Optional[SuperPassbandFilterParams] = None,
) -> str:
    """Build the primary passband mnemonic for SuperPassbandFilter."""
    return _format_mnemonic("spbf", params)


def super_passband_filter_rms_mnemonic(
    params: Optional[SuperPassbandFilterParams] = None,
) -> str:
    """Build the positive RMS (+RMS) mnemonic for SuperPassbandFilter."""
    return _format_mnemonic("spbf-rms", params)


def super_passband_filter_negative_rms_mnemonic(
    params: Optional[SuperPassbandFilterParams] = None,
) -> str:
    """Build the negative RMS (-RMS) mnemonic for SuperPassbandFilter."""
    return _format_mnemonic("spbf-neg-rms", params)


def super_passband_filter_band_mnemonic(
    params: Optional[SuperPassbandFilterParams] = None,
) -> str:
    """Build the composite (-RMS, +RMS) band mnemonic for SuperPassbandFilter."""
    return _format_mnemonic("spbf-band", params)
