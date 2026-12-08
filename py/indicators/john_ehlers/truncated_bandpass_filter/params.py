"""Parameters and mnemonic helpers for Ehlers' Truncated Bandpass Filter (TBPF)."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Optional

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from ...core.component_triple_mnemonic import component_triple_mnemonic

DEFAULT_PERIOD: int = 20
DEFAULT_BANDWIDTH: float = 0.1
DEFAULT_LENGTH: int = 10


@dataclass
class TruncatedBandpassFilterParams:
    """Parameters to create an instance of Ehlers' Truncated Bandpass Filter (TBPF)."""

    period: int = DEFAULT_PERIOD
    """Center cycle period in bars.

    The value must be an integer >= 3. The default value is 20.
    """

    bandwidth: float = DEFAULT_BANDWIDTH
    """Fractional passband width.

    The value must be finite with 0 < bandwidth < period / 4. The default value is 0.1.
    """

    length: int = DEFAULT_LENGTH
    """Number of historical recurrence steps in the truncated bandpass replay.

    The value must be an integer in [1, 97]. The default value is 10.
    """

    bar_component: Optional[BarComponent] = None
    """A component of a bar to use when updating the indicator with a bar sample.

    If not set, the bar component defaults to ClosePrice and is not shown in the indicator mnemonic.
    """

    quote_component: Optional[QuoteComponent] = None
    """A component of a quote to use when updating the indicator with a quote sample.

    If not set, the quote component defaults to MidPrice and is not shown in the indicator mnemonic.
    """

    trade_component: Optional[TradeComponent] = None
    """A component of a trade to use when updating the indicator with a trade sample.

    If not set, the trade component defaults to Price and is not shown in the indicator mnemonic.
    """


Params = TruncatedBandpassFilterParams


def default_params() -> TruncatedBandpassFilterParams:
    """Return Ehlers' July 2020 Truncated Bandpass Filter default parameters."""
    return TruncatedBandpassFilterParams()


def format_number(number: float) -> str:
    """Format a numeric parameter cleanly for mnemonics without '-0'."""
    normalized = 0.0 if number == 0.0 else float(number)
    return f"{normalized:g}"


def _format_mnemonic(
    prefix: str,
    params: Optional[TruncatedBandpassFilterParams] = None,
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
    bandwidth_text = format_number(source.bandwidth)
    return f"{prefix}({source.period}, {bandwidth_text}, {source.length}{comp_suffix})"


def truncated_bandpass_filter_mnemonic(
    params: Optional[TruncatedBandpassFilterParams] = None,
) -> str:
    """Build the primary truncated bandpass mnemonic for TruncatedBandpassFilter."""
    return _format_mnemonic("tbpf", params)


def truncated_bandpass_filter_bandpass_mnemonic(
    params: Optional[TruncatedBandpassFilterParams] = None,
) -> str:
    """Build the companion standard bandpass mnemonic for TruncatedBandpassFilter."""
    return _format_mnemonic("tbpf-bp", params)
