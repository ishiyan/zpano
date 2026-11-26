"""Parameters for Ehlers' Griffiths Spectrum."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Optional

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from ...core.component_triple_mnemonic import component_triple_mnemonic


@dataclass
class GriffithsSpectrumParams:
    """Parameters to create an instance of GriffithsSpectrum."""

    lower_bound: int = 10
    """The shortest evaluated integer cycle period and SuperSmoother cutoff in bars.

    The value must be an integer in [3, 99] and strictly less than upper_bound.
    The default value is 10.
    """

    upper_bound: int = 40
    """The longest evaluated integer cycle period and high-pass cutoff in bars.

    The value must be an integer in [4, 99] and strictly greater than lower_bound.
    The default value is 40.
    """

    length: int = 40
    """The Griffiths LMS adaptive filter tap count and reciprocal step size.

    The value must be an integer in [2, 99]. The default value is 40.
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


Params = GriffithsSpectrumParams


def default_params() -> GriffithsSpectrumParams:
    """Return Ehlers' January 2025 article default parameters."""
    return GriffithsSpectrumParams()


def _format_mnemonic(
    prefix: str,
    params: Optional[GriffithsSpectrumParams] = None,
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
    return (
        f"{prefix}({source.lower_bound}, {source.upper_bound}, "
        f"{source.length}{comp_suffix})"
    )


def griffiths_spectrum_mnemonic(
    params: Optional[GriffithsSpectrumParams] = None,
) -> str:
    """Build the primary heatmap mnemonic for GriffithsSpectrum."""
    return _format_mnemonic("gs", params)


def griffiths_spectrum_instantaneous_period_mnemonic(
    params: Optional[GriffithsSpectrumParams] = None,
) -> str:
    """Build the instantaneous-period mnemonic for GriffithsSpectrum."""
    return _format_mnemonic("gs-ip", params)
