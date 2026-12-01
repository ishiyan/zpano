"""Parameters and mnemonic helpers for Ehlers' Projected Moving Average (PMA)."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Optional

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from ...core.component_triple_mnemonic import component_triple_mnemonic


@dataclass
class ProjectedMovingAverageParams:
    """Parameters to create an instance of ProjectedMovingAverage."""

    length: int = 20
    """The regression and moving-average window length in bars.

    Must be an integer >= 2. The default value is 20.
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


Params = ProjectedMovingAverageParams


def default_params() -> ProjectedMovingAverageParams:
    """Return Ehlers' March 2025 TASC default parameters (`length = 20`)."""
    return ProjectedMovingAverageParams()


def _format_mnemonic(
    prefix: str,
    params: Optional[ProjectedMovingAverageParams] = None,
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
    return f"{prefix}({source.length}{comp_suffix})"


def projected_moving_average_mnemonic(
    params: Optional[ProjectedMovingAverageParams] = None,
) -> str:
    """Build the primary PMA mnemonic string."""
    return _format_mnemonic("pma", params)


def projected_moving_average_slope_mnemonic(
    params: Optional[ProjectedMovingAverageParams] = None,
) -> str:
    """Build the regression slope mnemonic string."""
    return _format_mnemonic("pma-slope", params)


def projected_moving_average_prediction_mnemonic(
    params: Optional[ProjectedMovingAverageParams] = None,
) -> str:
    """Build the PMA prediction mnemonic string."""
    return _format_mnemonic("pma-pred", params)


def projected_moving_average_slope_prediction_mnemonic(
    params: Optional[ProjectedMovingAverageParams] = None,
) -> str:
    """Build the slope prediction mnemonic string."""
    return _format_mnemonic("pma-slope-pred", params)


def projected_moving_average_sma_mnemonic(
    params: Optional[ProjectedMovingAverageParams] = None,
) -> str:
    """Build the companion SMA mnemonic string."""
    return _format_mnemonic("pma-sma", params)
