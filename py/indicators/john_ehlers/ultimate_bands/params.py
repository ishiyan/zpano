"""Parameters for Ehlers' Ultimate Bands."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Optional

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from ...core.component_triple_mnemonic import component_triple_mnemonic


@dataclass
class UltimateBandsParams:
    """Parameters to create an instance of UltimateBands."""

    length: int = 20
    """Shared Ultimate Smoother critical period and residual RMS window length.

    Must be an integer >= 1. The default value is 20.
    """

    num_standard_deviations: float = 1.0
    """Nonnegative band width scale factor applied to the residual RMS.

    Must satisfy num_standard_deviations >= 0.0. The default value is 1.0.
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


Params = UltimateBandsParams


def default_params() -> UltimateBandsParams:
    """Return Ehlers' May 2024 Ultimate Bands default parameters."""
    return UltimateBandsParams()


def format_number(value: float) -> str:
    """Format a numeric parameter cleanly for mnemonics without '-0'."""
    normalized = 0.0 if value == 0.0 else float(value)
    return f"{normalized:g}"


def _format_mnemonic(
    prefix: str,
    params: Optional[UltimateBandsParams] = None,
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
    deviation_text = format_number(source.num_standard_deviations)
    return f"{prefix}({length_text}, {deviation_text}{comp_suffix})"


def ultimate_bands_mnemonic(
    params: Optional[UltimateBandsParams] = None,
) -> str:
    """Build the primary center mnemonic for UltimateBands."""
    return _format_mnemonic("ulb", params)


def ultimate_bands_standard_deviation_mnemonic(
    params: Optional[UltimateBandsParams] = None,
) -> str:
    """Build the residual RMS (standard deviation) mnemonic for UltimateBands."""
    return _format_mnemonic("ulb-sd", params)


def ultimate_bands_upper_mnemonic(
    params: Optional[UltimateBandsParams] = None,
) -> str:
    """Build the upper-band scalar mnemonic for UltimateBands."""
    return _format_mnemonic("ulb-upper", params)


def ultimate_bands_lower_mnemonic(
    params: Optional[UltimateBandsParams] = None,
) -> str:
    """Build the lower-band scalar mnemonic for UltimateBands."""
    return _format_mnemonic("ulb-lower", params)


def ultimate_bands_band_mnemonic(
    params: Optional[UltimateBandsParams] = None,
) -> str:
    """Build the composite band mnemonic for UltimateBands."""
    return _format_mnemonic("ulb-band", params)
