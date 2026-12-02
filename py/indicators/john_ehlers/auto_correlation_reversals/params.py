"""Parameters for Ehlers' Autocorrelation Reversals."""

from __future__ import annotations

from dataclasses import dataclass
from enum import Enum
from typing import Optional

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from ...core.component_triple_mnemonic import component_triple_mnemonic


class AutoCorrelationReversalsSource(str, Enum):
    """Selects the high-pass cutoff source mode for AutoCorrelationReversals."""

    BOOK = "book"
    """Cycle Analytics for Traders (2013), Listing 8-4 literal 48-bar high-pass cutoff (default)."""

    CONFIGURED_HIGHPASS = "configured-highpass"
    """Research correction honoring the configured highpass_period parameter."""


Source = AutoCorrelationReversalsSource


@dataclass
class AutoCorrelationReversalsParams:
    """Parameters to create an instance of AutoCorrelationReversals."""

    min_lag: int = 3
    """First active correlation lag (>= 3). Default is 3."""

    max_lag: int = 48
    """Last active correlation lag (>= min_lag). Default is 48."""

    averaging_length: int = 3
    """Pearson window length (>= 0; 0 selects lag-dependent M = lag). Default is 3."""

    highpass_period: float = 48.0
    """Two-pole high-pass cutoff period in bars (>= 5.0). Default is 48.0."""

    smoothing_period: float = 10.0
    """Two-pole SuperSmoother cutoff period in bars (>= 2.0). Default is 10.0."""

    sign_change_threshold: int = 24
    """Strict crossing count threshold (>= 0; reversal triggers when count > threshold). Default is 24."""

    source: AutoCorrelationReversalsSource | str = AutoCorrelationReversalsSource.BOOK
    """Source mode: ``'book'`` (default) or ``'configured-highpass'``."""

    bar_component: Optional[BarComponent] = None
    """Bar component used by update_bar(); None defaults to Close and is omitted from the mnemonic."""

    quote_component: Optional[QuoteComponent] = None
    """Quote component used by update_quote(); None defaults to Mid and is omitted from the mnemonic."""

    trade_component: Optional[TradeComponent] = None
    """Trade component used by update_trade(); None defaults to Price and is omitted from the mnemonic."""


Params = AutoCorrelationReversalsParams


def default_params() -> AutoCorrelationReversalsParams:
    """Return Ehlers' Listing 8-4 default parameters."""
    return AutoCorrelationReversalsParams()


def format_number(value: float) -> str:
    """Format a float parameter cleanly for mnemonics without '-0'."""
    normalized = 0.0 if value == 0.0 else float(value)
    return f"{normalized:g}"


def _format_mnemonic(
    prefix: str,
    params: Optional[AutoCorrelationReversalsParams] = None,
) -> str:
    configuration = default_params() if params is None else params
    bar_comp = (
        configuration.bar_component
        if configuration.bar_component is not None
        else DEFAULT_BAR_COMPONENT
    )
    quote_comp = (
        configuration.quote_component
        if configuration.quote_component is not None
        else DEFAULT_QUOTE_COMPONENT
    )
    trade_comp = (
        configuration.trade_component
        if configuration.trade_component is not None
        else DEFAULT_TRADE_COMPONENT
    )
    comp_suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp)
    source_text = (
        configuration.source.value
        if isinstance(configuration.source, AutoCorrelationReversalsSource)
        else configuration.source
    )
    source_tag = (
        ", configured-highpass"
        if source_text == AutoCorrelationReversalsSource.CONFIGURED_HIGHPASS.value
        else ""
    )
    highpass_text = format_number(configuration.highpass_period)
    smoothing_text = format_number(configuration.smoothing_period)
    return (
        f"{prefix}({configuration.min_lag}, {configuration.max_lag}, "
        f"{configuration.averaging_length}, {highpass_text}, "
        f"{smoothing_text}, {configuration.sign_change_threshold}"
        f"{source_tag}{comp_suffix})"
    )


def auto_correlation_reversals_mnemonic(
    params: Optional[AutoCorrelationReversalsParams] = None,
) -> str:
    """Build the primary reversal mnemonic for AutoCorrelationReversals."""
    return _format_mnemonic("acr", params)


def auto_correlation_reversals_sign_changes_mnemonic(
    params: Optional[AutoCorrelationReversalsParams] = None,
) -> str:
    """Build the sign-changes mnemonic for AutoCorrelationReversals."""
    return _format_mnemonic("acr-sc", params)
