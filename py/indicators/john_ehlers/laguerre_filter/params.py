"""Parameters for Ehlers' Laguerre Filter."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Optional

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from ...core.component_triple_mnemonic import component_triple_mnemonic


@dataclass
class LaguerreFilterParams:
    """Parameters to create an instance of LaguerreFilter."""

    length: float = 40.0
    """The critical period in bars for the L0 Ultimate Smoother stage.

    Must be a finite real number >= 1.0. The default value is 40.0.
    """

    gamma: float = 0.8
    """The common recursive stage damping coefficient.

    Must satisfy 0.0 <= gamma < 1.0. The default value is 0.8.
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


Params = LaguerreFilterParams


def default_params() -> LaguerreFilterParams:
    """Return Ehlers' July 2025 TASC default parameters."""
    return LaguerreFilterParams()


def format_number(value: float) -> str:
    """Format a float parameter cleanly for mnemonics without '-0'."""
    normalized = 0.0 if value == 0.0 else float(value)
    return f"{normalized:g}"


def _format_mnemonic(
    prefix: str,
    params: Optional[LaguerreFilterParams] = None,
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
    length_text = format_number(source.length)
    gamma_text = format_number(source.gamma)
    return f"{prefix}({length_text}, {gamma_text}{comp_suffix})"


def laguerre_filter_mnemonic(
    params: Optional[LaguerreFilterParams] = None,
) -> str:
    """Build the primary Laguerre filter mnemonic."""
    return _format_mnemonic("lgfil", params)


def laguerre_filter_ultimate_smoother_mnemonic(
    params: Optional[LaguerreFilterParams] = None,
) -> str:
    """Build the companion Ultimate Smoother (L0) mnemonic."""
    return _format_mnemonic("lgfil-ulsm", params)
