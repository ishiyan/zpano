"""Parameters for Ehlers' Griffiths Predictor."""

from __future__ import annotations

from dataclasses import dataclass
from enum import Enum
from typing import Optional

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from ...core.component_triple_mnemonic import component_triple_mnemonic


class GriffithsPredictorMode(str, Enum):
    """Selects the multi-step forecast shift recurrence for GriffithsPredictor."""

    ARTICLE = "article"
    """TASC January 2025 article single-shift recurrence (default)."""

    TRADESTATION = "tradestation"
    """Local MESA / TradeStation listing recurrence with extra partial shift."""


PredictorMode = GriffithsPredictorMode
Mode = GriffithsPredictorMode


@dataclass
class GriffithsPredictorParams:
    """Parameters to create an instance of GriffithsPredictor."""

    lower_bound: int = 18
    """The SuperSmoother low-pass cutoff period in bars.

    The value must be an integer in [3, 200] and strictly less than upper_bound.
    The default value is 18.
    """

    upper_bound: int = 40
    """The second-order high-pass cutoff period in bars.

    The value must be an integer in [4, 200] and strictly greater than lower_bound.
    The default value is 40.
    """

    length: int = 18
    """The Griffiths LMS adaptive filter tap count and reciprocal step size.

    The value must be an integer in [2, 200]. The default value is 18.
    """

    bars_forward: int = 2
    """The multi-step recursive forecast horizon in bars.

    The value must be an integer in [1, 200]. The default value is 2.
    """

    predictor_mode: GriffithsPredictorMode | str = GriffithsPredictorMode.ARTICLE
    """Forecast shift recurrence: 'article' (default) or 'tradestation'."""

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


Params = GriffithsPredictorParams


def default_params() -> GriffithsPredictorParams:
    """Return Ehlers' January 2025 article default parameters."""
    return GriffithsPredictorParams()


def _format_mnemonic(
    prefix: str,
    params: Optional[GriffithsPredictorParams] = None,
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
    mode_tag = (
        ", tradestation"
        if source.predictor_mode == GriffithsPredictorMode.TRADESTATION.value
        else ""
    )
    return (
        f"{prefix}({source.lower_bound}, {source.upper_bound}, "
        f"{source.length}, {source.bars_forward}{mode_tag}{comp_suffix})"
    )


def griffiths_predictor_mnemonic(
    params: Optional[GriffithsPredictorParams] = None,
) -> str:
    """Build the primary signal mnemonic for GriffithsPredictor."""
    return _format_mnemonic("gp", params)


def griffiths_predictor_prediction_mnemonic(
    params: Optional[GriffithsPredictorParams] = None,
) -> str:
    """Build the prediction mnemonic for GriffithsPredictor."""
    return _format_mnemonic("gp-pred", params)
