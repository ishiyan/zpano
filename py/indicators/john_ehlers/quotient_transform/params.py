"""Parameters and mnemonic helpers for Ehlers' Quotient Transform (QUOTR)."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Optional

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from ...core.component_triple_mnemonic import component_triple_mnemonic

DEFAULT_LOWPASS_PERIOD: float = 30.0
DEFAULT_K: float = 0.85


@dataclass
class QuotientTransformParams:
    """Parameters to create an instance of Ehlers' Quotient Transform (QUOTR)."""

    lowpass_period: float = DEFAULT_LOWPASS_PERIOD
    """SuperSmoother low-pass critical period in bars.

    Must be a finite real number >= 2.0. Fractional periods are supported.
    The default value is 30.0.
    """

    k: float = DEFAULT_K
    """Quotient transform bias strictly inside (-1.0, 1.0).

    Positive values bias upward, negative values bias downward, and 0.0 is the
    identity transform. The default value is 0.85.
    """

    bar_component: Optional[BarComponent] = None
    """A component of a bar to use when updating the indicator with a bar sample.

    If not set, defaults to Close and is omitted from the indicator mnemonic.
    """

    quote_component: Optional[QuoteComponent] = None
    """A component of a quote to use when updating the indicator with a quote sample.

    If not set, defaults to Mid and is omitted from the indicator mnemonic.
    """

    trade_component: Optional[TradeComponent] = None
    """A component of a trade to use when updating the indicator with a trade sample.

    If not set, defaults to Price and is omitted from the indicator mnemonic.
    """


Params = QuotientTransformParams


def default_params() -> QuotientTransformParams:
    """Return Ehlers' August 2014 TASC article default parameters."""
    return QuotientTransformParams()


def format_number(number: float) -> str:
    """Format a float parameter cleanly for mnemonics without '-0' or '.0'."""
    normalized = 0.0 if number == 0.0 else float(number)
    return f"{normalized:.15g}"


def quotient_transform_mnemonic(
    params: Optional[QuotientTransformParams] = None,
) -> str:
    """Build the mnemonic string for Ehlers' Quotient Transform."""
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
    lowpass_text = format_number(source.lowpass_period)
    k_text = format_number(source.k)
    return f"quotr({lowpass_text}, {k_text}{component_suffix})"
