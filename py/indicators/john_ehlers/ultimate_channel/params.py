"""Parameters for Ehlers' Ultimate Channel."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Optional

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from ...core.component_triple_mnemonic import component_triple_mnemonic


@dataclass
class UltimateChannelParams:
    """Parameters to create an instance of UltimateChannel."""

    length: float = 20.0
    """Critical period of the center Ultimate Smoother in bars.

    Must be a finite real >= 1.0 (fractional periods supported). Default is 20.0.
    """

    str_length: float = 20.0
    """Critical period of the true-range Ultimate Smoother in bars.

    Must be a finite real >= 1.0 (fractional periods supported). Default is 20.0.
    """

    num_strs: float = 1.0
    """Nonnegative channel width multiplier applied to smoothed true range.

    Must be a finite real >= 0.0. Default is 1.0.
    """

    bar_component: Optional[BarComponent] = None
    """A component of a bar to use for the center smoother when updating with a bar.

    If not set, defaults to Close and is omitted from the mnemonic.
    """

    quote_component: Optional[QuoteComponent] = None
    """A component of a quote to use when updating the indicator with a quote sample.

    If not set, defaults to Mid and is omitted from the mnemonic.
    """

    trade_component: Optional[TradeComponent] = None
    """A component of a trade to use when updating the indicator with a trade sample.

    If not set, defaults to Price and is omitted from the mnemonic.
    """


Params = UltimateChannelParams


def default_params() -> UltimateChannelParams:
    """Return Ehlers' May 2024 Ultimate Channel default parameters."""
    return UltimateChannelParams()


def format_number(value: float) -> str:
    """Format a numeric parameter cleanly for mnemonics without '-0'."""
    normalized = 0.0 if value == 0.0 else float(value)
    return f"{normalized:g}"


def _format_mnemonic(
    prefix: str,
    params: Optional[UltimateChannelParams] = None,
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
    str_length_text = format_number(source.str_length)
    multiplier_text = format_number(source.num_strs)
    return f"{prefix}({length_text}, {str_length_text}, {multiplier_text}{comp_suffix})"


def ultimate_channel_mnemonic(
    params: Optional[UltimateChannelParams] = None,
) -> str:
    """Build the primary center mnemonic for UltimateChannel."""
    return _format_mnemonic("ulch", params)


def ultimate_channel_smoothed_true_range_mnemonic(
    params: Optional[UltimateChannelParams] = None,
) -> str:
    """Build the smoothed true range mnemonic for UltimateChannel."""
    return _format_mnemonic("ulch-str", params)


def ultimate_channel_upper_mnemonic(
    params: Optional[UltimateChannelParams] = None,
) -> str:
    """Build the upper-channel scalar mnemonic for UltimateChannel."""
    return _format_mnemonic("ulch-upper", params)


def ultimate_channel_lower_mnemonic(
    params: Optional[UltimateChannelParams] = None,
) -> str:
    """Build the lower-channel scalar mnemonic for UltimateChannel."""
    return _format_mnemonic("ulch-lower", params)


def ultimate_channel_band_mnemonic(
    params: Optional[UltimateChannelParams] = None,
) -> str:
    """Build the composite band mnemonic for UltimateChannel."""
    return _format_mnemonic("ulch-band", params)
