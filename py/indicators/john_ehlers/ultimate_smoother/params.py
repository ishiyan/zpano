"""Parameters for Ehlers' Ultimate Smoother indicator."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Optional

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from ...core.component_triple_mnemonic import component_triple_mnemonic


@dataclass
class UltimateSmootherParams:
    """Parameters to create an instance of the Ultimate Smoother indicator."""

    period: float = 20.0
    """The critical period in bars.

    Must be a finite real number >= 1.0. Fractional values are supported. The default value is 20.0.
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


Params = UltimateSmootherParams


def default_params() -> UltimateSmootherParams:
    """Return Ehlers' April 2024 TASC article default parameters."""
    return UltimateSmootherParams()


def format_number(value: float) -> str:
    """Format a float parameter cleanly for mnemonics without '-0'."""
    normalized = 0.0 if value == 0.0 else float(value)
    return f"{normalized:g}"


def ultimate_smoother_mnemonic(
    params: Optional[UltimateSmootherParams] = None,
) -> str:
    """Build the mnemonic string for Ultimate Smoother."""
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
    period_text = format_number(source.period)
    return f"ulsm({period_text}{comp_suffix})"
