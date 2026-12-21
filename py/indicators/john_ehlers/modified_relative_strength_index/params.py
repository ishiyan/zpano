"""Parameters for Ehlers' Modified Relative Strength Index."""

from dataclasses import dataclass

from ...core.component_triple_mnemonic import component_triple_mnemonic
from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import QuoteComponent, DEFAULT_QUOTE_COMPONENT
from ....entities.trade_component import TradeComponent, DEFAULT_TRADE_COMPONENT


@dataclass(frozen=True)
class ModifiedRelativeStrengthIndexParams:
    """Parameters for a Modified Relative Strength Index instance."""

    length: int = 10
    """The number of filtered changes, at least one."""

    highpass_period: float = 48.0
    """The real two-pole high-pass period, at least five."""

    smoothing_period: float = 10.0
    """The real SuperSmoother period shared by both stages, at least two."""

    bar_component: BarComponent | None = None
    """The bar component to use, defaulting to Close."""

    quote_component: QuoteComponent | None = None
    """The quote component to use, defaulting to Mid."""

    trade_component: TradeComponent | None = None
    """The trade component to use, defaulting to Price."""


def default_params() -> ModifiedRelativeStrengthIndexParams:
    """Return Ehlers' Listing 7-5 defaults."""
    return ModifiedRelativeStrengthIndexParams()


def modified_relative_strength_index_mnemonic(params: ModifiedRelativeStrengthIndexParams) -> str:
    """Return the configured Modified Relative Strength Index mnemonic."""
    suffix = component_triple_mnemonic(
        DEFAULT_BAR_COMPONENT if params.bar_component is None else params.bar_component,
        DEFAULT_QUOTE_COMPONENT if params.quote_component is None else params.quote_component,
        DEFAULT_TRADE_COMPONENT if params.trade_component is None else params.trade_component,
    )
    highpass_period = repr(float(params.highpass_period)).removesuffix(".0")
    smoothing_period = repr(float(params.smoothing_period)).removesuffix(".0")
    return f"modrsi({params.length}, {highpass_period}, {smoothing_period}{suffix})"
