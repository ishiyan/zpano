"""Parameters for Ehlers' Swami Convolution."""

from dataclasses import dataclass
from decimal import Decimal

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import QuoteComponent, DEFAULT_QUOTE_COMPONENT
from ....entities.trade_component import TradeComponent, DEFAULT_TRADE_COMPONENT
from ...core.component_triple_mnemonic import component_triple_mnemonic


@dataclass(frozen=True)
class SwamiConvolutionParams:
    """Configure the inclusive period bank, roofing cutoffs, and input components."""

    min_period: int = 3
    max_period: int = 48
    shortest_cycle_period: float = 40.0
    longest_cycle_period: float = 80.0
    bar_component: BarComponent | None = None
    quote_component: QuoteComponent | None = None
    trade_component: TradeComponent | None = None


def default_params() -> SwamiConvolutionParams:
    """Return the Listing 13-1 defaults."""
    return SwamiConvolutionParams()


def swami_convolution_mnemonic(params: SwamiConvolutionParams) -> str:
    """Format the SWACON mnemonic and its input component suffix."""
    suffix = component_triple_mnemonic(
        DEFAULT_BAR_COMPONENT if params.bar_component is None else params.bar_component,
        DEFAULT_QUOTE_COMPONENT if params.quote_component is None else params.quote_component,
        DEFAULT_TRADE_COMPONENT if params.trade_component is None else params.trade_component,
    )
    shortest = format(Decimal(str(float(params.shortest_cycle_period))), "f").removesuffix(".0")
    longest = format(Decimal(str(float(params.longest_cycle_period))), "f").removesuffix(".0")
    return f"swacon({params.min_period}, {params.max_period}, {shortest}, {longest}{suffix})"
