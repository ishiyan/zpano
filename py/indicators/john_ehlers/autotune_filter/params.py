"""Parameters and mnemonic helpers for Ehlers' AutoTune Filter (AUTF)."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Optional

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from ...core.component_triple_mnemonic import component_triple_mnemonic

DEFAULT_WINDOW: int = 20
DEFAULT_BANDWIDTH: float = 0.25


@dataclass
class AutoTuneFilterParams:
    """Parameters to create an instance of AutoTuneFilter."""

    window: int = DEFAULT_WINDOW
    """Highpass critical period and rolling autocorrelation window in bars (>= 2). Default is 20."""

    bandwidth: float = DEFAULT_BANDWIDTH
    """Fractional bandpass width satisfying 0 < bandwidth < 0.5. Default is 0.25."""

    bar_component: Optional[BarComponent] = None
    """Bar component used by update_bar(); None defaults to Close and is omitted from the mnemonic."""

    quote_component: Optional[QuoteComponent] = None
    """Quote component used by update_quote(); None defaults to Mid and is omitted from the mnemonic."""

    trade_component: Optional[TradeComponent] = None
    """Trade component used by update_trade(); None defaults to Price and is omitted from the mnemonic."""


Params = AutoTuneFilterParams


def default_params() -> AutoTuneFilterParams:
    """Return Ehlers' May 2026 TASC default parameters (`window=20, bandwidth=0.25`)."""
    return AutoTuneFilterParams()


def format_number(number: float) -> str:
    """Format a float parameter cleanly for mnemonics without '-0'."""
    normalized = 0.0 if number == 0.0 else float(number)
    return f"{normalized:g}"


def _format_mnemonic(
    prefix: str,
    parameters: Optional[AutoTuneFilterParams] = None,
) -> str:
    configuration = default_params() if parameters is None else parameters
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
    bandwidth_text = format_number(configuration.bandwidth)
    return f"{prefix}({configuration.window}, {bandwidth_text}{comp_suffix})"


def autotune_filter_mnemonic(
    parameters: Optional[AutoTuneFilterParams] = None,
) -> str:
    """Build the primary bandpass mnemonic for AutoTuneFilter."""
    return _format_mnemonic("autf", parameters)


def autotune_filter_roc_mnemonic(
    parameters: Optional[AutoTuneFilterParams] = None,
) -> str:
    """Build the two-bar bandpass ROC mnemonic for AutoTuneFilter."""
    return _format_mnemonic("autf-roc", parameters)


def autotune_filter_dominant_cycle_mnemonic(
    parameters: Optional[AutoTuneFilterParams] = None,
) -> str:
    """Build the dominant cycle mnemonic for AutoTuneFilter."""
    return _format_mnemonic("autf-dc", parameters)


def autotune_filter_min_corr_mnemonic(
    parameters: Optional[AutoTuneFilterParams] = None,
) -> str:
    """Build the minimum correlation mnemonic for AutoTuneFilter."""
    return _format_mnemonic("autf-mincorr", parameters)


def autotune_filter_filt_mnemonic(
    parameters: Optional[AutoTuneFilterParams] = None,
) -> str:
    """Build the two-pole highpass filter mnemonic for AutoTuneFilter."""
    return _format_mnemonic("autf-filt", parameters)
