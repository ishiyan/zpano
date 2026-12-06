"""Parameters and mnemonic helpers for Ehlers' One Euro Filter (OEF)."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Optional

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from ...core.component_triple_mnemonic import component_triple_mnemonic

DEFAULT_PERIOD_MIN: float = 10.0
DEFAULT_BETA: float = 0.2


@dataclass
class OneEuroFilterParams:
    """Parameters to create an instance of Ehlers' One Euro Filter (OEF)."""

    period_min: float = DEFAULT_PERIOD_MIN
    """Baseline adaptive smoothing period in bars.

    The value must be a finite positive real number (> 0). Fractional periods are valid.
    The default value is 10.0.
    """

    beta: float = DEFAULT_BETA
    """Smoothed derivative magnitude multiplier controlling period adaptation.

    Zero disables adaptation, positive values increase smoothing at high change rates,
    and negative values sharpen response provided every adaptive cutoff remains > 0.
    The default value is 0.2.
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


Params = OneEuroFilterParams


def default_params() -> OneEuroFilterParams:
    """Return Ehlers' December 2025 TASC article default parameters."""
    return OneEuroFilterParams()


def format_number(number: float) -> str:
    """Format a float parameter cleanly for mnemonics without '-0'."""
    normalized = 0.0 if number == 0.0 else float(number)
    return f"{normalized:g}"


def one_euro_filter_mnemonic(
    params: Optional[OneEuroFilterParams] = None,
) -> str:
    """Build the mnemonic string for Ehlers' One Euro Filter."""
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
    period_min_text = format_number(source.period_min)
    beta_text = format_number(source.beta)
    return f"oef({period_min_text}, {beta_text}{component_suffix})"
