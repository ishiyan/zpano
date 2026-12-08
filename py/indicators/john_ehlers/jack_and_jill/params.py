"""Parameters and mnemonic helpers for Ehlers' Jack and Jill (JNJ) indicator."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Optional

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from ...core.component_triple_mnemonic import component_triple_mnemonic

DEFAULT_PERIOD0: float = 20.0
DEFAULT_RMS_LENGTH: int = 81


@dataclass
class JackAndJillParams:
    """Parameters to create an instance of Ehlers' Jack and Jill (JNJ) indicator."""

    period0: float = DEFAULT_PERIOD0
    """Base critical period in bars when normalized rate of change is zero.

    Must be a finite real number >= 2.0. The default value is 20.0.
    """

    rms_length: int = DEFAULT_RMS_LENGTH
    """Rolling window length used to normalize 1-bar smoother differences by RMS.

    Must be an integer >= 1. The default value is 81.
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


Params = JackAndJillParams


def default_params() -> JackAndJillParams:
    """Return Ehlers' December 2026 Jack and Jill default parameters."""
    return JackAndJillParams()


def format_number(number: float) -> str:
    """Format a numeric parameter cleanly for mnemonics without '-0' or '.0'."""
    normalized = 0.0 if number == 0.0 else float(number)
    return f"{normalized:.15g}"


def _format_mnemonic(
    prefix: str,
    params: Optional[JackAndJillParams] = None,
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
    period0_text = format_number(source.period0)
    rms_length_text = format_number(source.rms_length)
    return f"{prefix}({period0_text}, {rms_length_text}{comp_suffix})"


def jack_and_jill_mnemonic(
    params: Optional[JackAndJillParams] = None,
) -> str:
    """Build the primary Jack smoother mnemonic for JackAndJill."""
    return _format_mnemonic("jnj", params)


def jack_and_jill_jill_mnemonic(
    params: Optional[JackAndJillParams] = None,
) -> str:
    """Build the contra-adaptive Jill smoother mnemonic for JackAndJill."""
    return _format_mnemonic("jnj-jill", params)


def jack_and_jill_osc_mnemonic(
    params: Optional[JackAndJillParams] = None,
) -> str:
    """Build the oscillator (Jack - Jill) mnemonic for JackAndJill."""
    return _format_mnemonic("jnj-osc", params)


def jack_and_jill_band_mnemonic(
    params: Optional[JackAndJillParams] = None,
) -> str:
    """Build the composite (Jack, Jill) band mnemonic for JackAndJill."""
    return _format_mnemonic("jnj-band", params)
