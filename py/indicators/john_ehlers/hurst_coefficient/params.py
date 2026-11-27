"""Parameters for Ehlers' Hurst Coefficient indicator."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Optional

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from ...core.component_triple_mnemonic import component_triple_mnemonic


@dataclass
class HurstCoefficientParams:
    """Parameters to create an instance of the Hurst Coefficient indicator."""

    length: int = 30
    """The full range measurement window in bars (each half window is length // 2).

    Must be an even integer >= 2. The default value is 30.
    """

    smoothing_period: float = 20.0
    """The cutoff period in bars for the final two-pole SuperSmoother stage.

    Must be a finite real number >= 2.0 yielding resolvable stable SuperSmoother coefficients. The default value is 20.0.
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


Params = HurstCoefficientParams


def default_params() -> HurstCoefficientParams:
    """Return Ehlers' Cycle Analytics for Traders Listing 6-1 default parameters."""
    return HurstCoefficientParams()


def format_number(value: float) -> str:
    """Format a float parameter cleanly for mnemonics without '-0'."""
    normalized = 0.0 if value == 0.0 else float(value)
    return f"{normalized:g}"


def hurst_coefficient_mnemonic(
    params: Optional[HurstCoefficientParams] = None,
) -> str:
    """Build the mnemonic string for HurstCoefficient."""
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
    smoothing_text = format_number(source.smoothing_period)
    return f"hurst({source.length}, {smoothing_text}{comp_suffix})"
