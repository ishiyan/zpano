"""Parameters and mnemonic helpers for Ehlers' Reversion Index (REVI) indicator."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Optional

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from ...core.component_triple_mnemonic import component_triple_mnemonic

DEFAULT_LENGTH: int = 20
DEFAULT_SMOOTH_PERIOD: float = 8.0
DEFAULT_TRIGGER_PERIOD: float = 4.0


@dataclass
class ReversionIndexParams:
    """Parameters to create an instance of Ehlers' Reversion Index (REVI) indicator."""

    length: int = DEFAULT_LENGTH
    """Number of 1-bar differences in the displacement window (>= 1, requiring length + 1 samples).

    The default value is 20.
    """

    smooth_period: float = DEFAULT_SMOOTH_PERIOD
    """Critical period of the primary SuperSmoother (> 0.0).

    The default value is 8.0.
    """

    trigger_period: float = DEFAULT_TRIGGER_PERIOD
    """Critical period of the faster trigger SuperSmoother (> 0.0).

    The default value is 4.0.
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


Params = ReversionIndexParams


def default_params() -> ReversionIndexParams:
    """Return Ehlers' January 2026 TASC Reversion Index default parameters."""
    return ReversionIndexParams()


def format_number(number: float) -> str:
    """Format a numeric parameter cleanly for mnemonics without '-0' or '.0'."""
    normalized = 0.0 if number == 0.0 else float(number)
    return f"{normalized:.15g}"


def _format_mnemonic(
    prefix: str,
    params: Optional[ReversionIndexParams] = None,
) -> str:
    resolved = params if params is not None else default_params()
    bar_comp = (
        resolved.bar_component
        if resolved.bar_component is not None
        else DEFAULT_BAR_COMPONENT
    )
    quote_comp = (
        resolved.quote_component
        if resolved.quote_component is not None
        else DEFAULT_QUOTE_COMPONENT
    )
    trade_comp = (
        resolved.trade_component
        if resolved.trade_component is not None
        else DEFAULT_TRADE_COMPONENT
    )
    comp_suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp)
    return (
        f"{prefix}({resolved.length}, "
        f"{format_number(resolved.smooth_period)}, "
        f"{format_number(resolved.trigger_period)}{comp_suffix})"
    )


def reversion_index_mnemonic(
    params: Optional[ReversionIndexParams] = None,
) -> str:
    """Build the primary ratio mnemonic for ReversionIndex."""
    return _format_mnemonic("revi", params)


def reversion_index_smooth_mnemonic(
    params: Optional[ReversionIndexParams] = None,
) -> str:
    """Build the primary smoother mnemonic for ReversionIndex."""
    return _format_mnemonic("revi-smooth", params)


def reversion_index_trigger_mnemonic(
    params: Optional[ReversionIndexParams] = None,
) -> str:
    """Build the trigger smoother mnemonic for ReversionIndex."""
    return _format_mnemonic("revi-trigger", params)


def reversion_index_band_mnemonic(
    params: Optional[ReversionIndexParams] = None,
) -> str:
    """Build the composite (Smooth, Trigger) band mnemonic for ReversionIndex."""
    return _format_mnemonic("revi-band", params)
