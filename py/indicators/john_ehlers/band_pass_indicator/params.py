"""Parameters for Ehlers' Band-Pass Indicator."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Optional

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from ...core.component_triple_mnemonic import component_triple_mnemonic


@dataclass
class BandPassIndicatorParams:
    """Parameters to create an instance of BandPassIndicator."""

    period: float = 20.0
    """The center cycle period in bars.

    Must be a finite real number >= 6.0. The default value is 20.0.
    """

    bandwidth: float = 0.3
    """The fractional passband width relative to the center frequency.

    Must satisfy 0.0 < bandwidth < period / 6.0. The default value is 0.3.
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


Params = BandPassIndicatorParams


def default_params() -> BandPassIndicatorParams:
    """Return Ehlers' Cycle Analytics for Traders default parameters."""
    return BandPassIndicatorParams()


def format_number(value: float) -> str:
    """Format a float parameter cleanly for mnemonics without '-0'."""
    normalized = 0.0 if value == 0.0 else float(value)
    return f"{normalized:g}"


def _format_mnemonic(
    prefix: str,
    params: Optional[BandPassIndicatorParams] = None,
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
    bandwidth_text = format_number(source.bandwidth)
    return f"{prefix}({period_text}, {bandwidth_text}{comp_suffix})"


def band_pass_indicator_mnemonic(
    params: Optional[BandPassIndicatorParams] = None,
) -> str:
    """Build the primary signal mnemonic for BandPassIndicator."""
    return _format_mnemonic("bpi", params)


def band_pass_indicator_trigger_mnemonic(
    params: Optional[BandPassIndicatorParams] = None,
) -> str:
    """Build the trigger mnemonic for BandPassIndicator."""
    return _format_mnemonic("bpi-trig", params)
