"""Parameters for Ehlers' Empirical Mode Decomposition."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Optional

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from ...core.component_triple_mnemonic import component_triple_mnemonic


@dataclass
class EmpiricalModeDecompositionParams:
    """Parameters to create an instance of EmpiricalModeDecomposition."""

    period: int = 20
    """The nominal center cycle period in bars.

    Must be an integer >= 3. The default value is 20.
    """

    delta: float = 0.5
    """The fractional half-bandwidth relative to the center period.

    Must satisfy 0.0 < delta < period / 8.0. The default value is 0.5.
    """

    fraction: float = 0.1
    """The scaling factor applied to average peaks and valleys for mode thresholds.

    Must satisfy 0.0 <= fraction <= 1.0. The default value is 0.1.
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


Params = EmpiricalModeDecompositionParams


def default_params() -> EmpiricalModeDecompositionParams:
    """Return Ehlers and Way's March 2010 complete EMD default parameters."""
    return EmpiricalModeDecompositionParams()


def format_number(value: float) -> str:
    """Format a float parameter cleanly for mnemonics without '-0'."""
    normalized = 0.0 if value == 0.0 else float(value)
    return f"{normalized:g}"


def _format_mnemonic(
    prefix: str,
    params: Optional[EmpiricalModeDecompositionParams] = None,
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
    period_text = format_number(source.period)
    delta_text = format_number(source.delta)
    fraction_text = format_number(source.fraction)
    return f"{prefix}({period_text}, {delta_text}, {fraction_text}{comp_suffix})"


def empirical_mode_decomposition_mnemonic(
    params: Optional[EmpiricalModeDecompositionParams] = None,
) -> str:
    """Build the primary trend mnemonic for EmpiricalModeDecomposition."""
    return _format_mnemonic("emd", params)


def empirical_mode_decomposition_average_peak_mnemonic(
    params: Optional[EmpiricalModeDecompositionParams] = None,
) -> str:
    """Build the average-peak mnemonic for EmpiricalModeDecomposition."""
    return _format_mnemonic("emd-avgpeak", params)


def empirical_mode_decomposition_fraction_average_peak_mnemonic(
    params: Optional[EmpiricalModeDecompositionParams] = None,
) -> str:
    """Build the fraction-average-peak mnemonic for EmpiricalModeDecomposition."""
    return _format_mnemonic("emd-fpeak", params)


def empirical_mode_decomposition_average_valley_mnemonic(
    params: Optional[EmpiricalModeDecompositionParams] = None,
) -> str:
    """Build the average-valley mnemonic for EmpiricalModeDecomposition."""
    return _format_mnemonic("emd-avgvalley", params)


def empirical_mode_decomposition_fraction_average_valley_mnemonic(
    params: Optional[EmpiricalModeDecompositionParams] = None,
) -> str:
    """Build the fraction-average-valley mnemonic for EmpiricalModeDecomposition."""
    return _format_mnemonic("emd-fvalley", params)
