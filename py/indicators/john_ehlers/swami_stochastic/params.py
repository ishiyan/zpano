"""Parameters for Ehlers' Swami Stochastic."""

from dataclasses import dataclass
from typing import Literal

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import QuoteComponent, DEFAULT_QUOTE_COMPONENT
from ....entities.trade_component import TradeComponent, DEFAULT_TRADE_COMPONENT
from ...core.component_triple_mnemonic import component_triple_mnemonic

SwamiStochasticVariant = Literal["classic_2012", "roofed_2013"]


@dataclass(frozen=True)
class SwamiStochasticParams:
    """Configure the classic or roofed stochastic heatmap."""

    min_period: int | None = None
    max_period: int = 48
    variant: SwamiStochasticVariant = "roofed_2013"
    range_alpha: float = 0.5
    output_alpha: float = 0.2
    shortest_cycle_period: float = 10.0
    longest_cycle_period: float = 48.0
    bar_component: BarComponent | None = None
    quote_component: QuoteComponent | None = None
    trade_component: TradeComponent | None = None


def default_params() -> SwamiStochasticParams:
    """Return the 2013 roofed defaults."""
    return SwamiStochasticParams()


def swami_stochastic_mnemonic(params: SwamiStochasticParams) -> str:
    """Format the mnemonic with the active variant's parameters."""
    classic = params.variant == "classic_2012"
    minimum = params.min_period if params.min_period is not None else (6 if classic else 5)
    suffix = component_triple_mnemonic(
        DEFAULT_BAR_COMPONENT if params.bar_component is None else params.bar_component,
        DEFAULT_QUOTE_COMPONENT if params.quote_component is None else params.quote_component,
        DEFAULT_TRADE_COMPONENT if params.trade_component is None else params.trade_component,
    )
    if classic:
        first, second, year = params.range_alpha, params.output_alpha, 2012
    else:
        first, second, year = params.shortest_cycle_period, params.longest_cycle_period, 2013
    first_text = str(float(first)).removesuffix(".0")
    second_text = str(float(second) + 0.0).removesuffix(".0")
    return f"swasto({year}, {minimum}, {params.max_period}, {first_text}, {second_text}{suffix})"
