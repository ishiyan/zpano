"""Parameters and mnemonic helpers for Ehlers' Correlation Angle (CORA)."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Optional

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from ...core.component_triple_mnemonic import component_triple_mnemonic


@dataclass
class CorrelationAngleParams:
    """Parameters to create an instance of CorrelationAngle."""

    period: int = 20
    """Window length and assumed cycle period in bars (>= 1). Default is 20."""

    input_period: float = 20.0
    """Synthetic sinusoid period (>= 0.0; 0.0 uses actual input prices). Default is 20.0."""

    bar_component: Optional[BarComponent] = None
    """Bar component used by update_bar(); None defaults to Close and is omitted from the mnemonic."""

    quote_component: Optional[QuoteComponent] = None
    """Quote component used by update_quote(); None defaults to Mid and is omitted from the mnemonic."""

    trade_component: Optional[TradeComponent] = None
    """Trade component used by update_trade(); None defaults to Price and is omitted from the mnemonic."""


Params = CorrelationAngleParams


def default_params() -> CorrelationAngleParams:
    """Return Ehlers' June 2020 TASC default parameters (`period=20, input_period=20.0`)."""
    return CorrelationAngleParams()


def format_number(number: float) -> str:
    """Format a float parameter cleanly for mnemonics without '-0'."""
    normalized = 0.0 if number == 0.0 else float(number)
    return f"{normalized:g}"


def _format_mnemonic(
    prefix: str,
    parameters: Optional[CorrelationAngleParams] = None,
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
    input_period_text = format_number(configuration.input_period)
    return f"{prefix}({configuration.period}, {input_period_text}{comp_suffix})"


def correlation_angle_mnemonic(
    parameters: Optional[CorrelationAngleParams] = None,
) -> str:
    """Build the primary angle mnemonic for CorrelationAngle."""
    return _format_mnemonic("cora", parameters)


def correlation_angle_state_mnemonic(
    parameters: Optional[CorrelationAngleParams] = None,
) -> str:
    """Build the market-state mnemonic for CorrelationAngle."""
    return _format_mnemonic("cora-state", parameters)


def correlation_angle_real_mnemonic(
    parameters: Optional[CorrelationAngleParams] = None,
) -> str:
    """Build the cosine-correlation (real) mnemonic for CorrelationAngle."""
    return _format_mnemonic("cora-real", parameters)


def correlation_angle_imag_mnemonic(
    parameters: Optional[CorrelationAngleParams] = None,
) -> str:
    """Build the negative-sine-correlation (imaginary) mnemonic for CorrelationAngle."""
    return _format_mnemonic("cora-imag", parameters)
