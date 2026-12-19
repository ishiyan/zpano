"""Parameters for Ehlers' Fisher Deviation-Scaled Oscillator (FDSO) indicator."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Optional

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from ...core.component_triple_mnemonic import component_triple_mnemonic


@dataclass
class FisherDeviationScaledOscillatorParams:
    """Parameters to create an instance of FisherDeviationScaledOscillator."""

    period: int = 40
    """Integer RMS lookback and critical-period parameter (>= 1).

    The internal two-pole SuperSmoother uses exact half-period ``0.5 * period``.
    The default value from Ehlers' October 2018 TASC article is 40.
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


Params = FisherDeviationScaledOscillatorParams


def default_params() -> FisherDeviationScaledOscillatorParams:
    """Return Ehlers' October 2018 TASC default parameters (period=40)."""
    return FisherDeviationScaledOscillatorParams()


def fisher_deviation_scaled_oscillator_mnemonic(
    params: Optional[FisherDeviationScaledOscillatorParams] = None,
) -> str:
    """Build the mnemonic string for FisherDeviationScaledOscillator."""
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
    return f"fdso({source.period}{comp_suffix})"
