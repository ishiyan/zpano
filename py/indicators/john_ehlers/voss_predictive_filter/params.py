"""Parameters and mnemonic helpers for Ehlers' Voss Predictive Filter (VOSS)."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Optional

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from ...core.component_triple_mnemonic import component_triple_mnemonic


@dataclass
class VossPredictiveFilterParams:
    """Parameters to create an instance of VossPredictiveFilter."""

    period: int = 20
    """Bandpass center cycle period in bars (>= 3). Default is 20."""

    predict: int = 3
    """Nominal forward prediction horizon in bars (>= 0; order = 3 * predict). Default is 3."""

    bandwidth: float = 0.25
    """Fractional bandpass width (0 < bandwidth < period / 4). Default is 0.25."""

    bar_component: Optional[BarComponent] = None
    """Bar component used by update_bar(); None defaults to Close and is omitted from the mnemonic."""

    quote_component: Optional[QuoteComponent] = None
    """Quote component used by update_quote(); None defaults to Mid and is omitted from the mnemonic."""

    trade_component: Optional[TradeComponent] = None
    """Trade component used by update_trade(); None defaults to Price and is omitted from the mnemonic."""


Params = VossPredictiveFilterParams


def default_params() -> VossPredictiveFilterParams:
    """Return Ehlers' August 2019 TASC default parameters (`period=20, predict=3, bandwidth=0.25`)."""
    return VossPredictiveFilterParams()


def format_number(number: float) -> str:
    """Format a float parameter cleanly for mnemonics without '-0'."""
    normalized = 0.0 if number == 0.0 else float(number)
    return f"{normalized:g}"


def _format_mnemonic(
    prefix: str,
    parameters: Optional[VossPredictiveFilterParams] = None,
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
    return (
        f"{prefix}({configuration.period}, {configuration.predict}, "
        f"{bandwidth_text}{comp_suffix})"
    )


def voss_predictive_filter_mnemonic(
    parameters: Optional[VossPredictiveFilterParams] = None,
) -> str:
    """Build the primary Voss predictor mnemonic for VossPredictiveFilter."""
    return _format_mnemonic("voss", parameters)


def voss_predictive_filter_bandpass_mnemonic(
    parameters: Optional[VossPredictiveFilterParams] = None,
) -> str:
    """Build the companion bandpass filter mnemonic for VossPredictiveFilter."""
    return _format_mnemonic("voss-bpf", parameters)
