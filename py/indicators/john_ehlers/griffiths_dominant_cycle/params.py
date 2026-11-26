"""Parameters for Ehlers' Griffiths Dominant Cycle."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Optional

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from ...core.component_triple_mnemonic import component_triple_mnemonic


@dataclass
class GriffithsDominantCycleParams:
    """Parameters to create an instance of GriffithsDominantCycle."""

    lower_bound: int = 18
    """The shortest evaluated integer cycle period and SuperSmoother cutoff in bars.

    The value must be an integer in [3, 199] and strictly less than upper_bound.
    The default value is 18.
    """

    upper_bound: int = 40
    """The longest evaluated integer cycle period and high-pass cutoff in bars.

    The value must be an integer in [4, 200] and strictly greater than lower_bound.
    The default value is 40.
    """

    length: int = 40
    """The Griffiths LMS adaptive filter tap count and reciprocal step size.

    The value must be an integer in [2, 200]. The default value is 40.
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


Params = GriffithsDominantCycleParams


def default_params() -> GriffithsDominantCycleParams:
    """Return Ehlers' January 2025 article default parameters."""
    return GriffithsDominantCycleParams()


def griffiths_dominant_cycle_mnemonic(
    params: Optional[GriffithsDominantCycleParams] = None,
) -> str:
    """Build the mnemonic for GriffithsDominantCycle."""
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
    return (
        f"gdc({source.lower_bound}, {source.upper_bound}, "
        f"{source.length}{comp_suffix})"
    )
