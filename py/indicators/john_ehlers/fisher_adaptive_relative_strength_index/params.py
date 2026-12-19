"""Parameters for Ehlers' Fisher Adaptive Relative Strength Index (FARSI)."""

from dataclasses import dataclass

from ...core.component_triple_mnemonic import component_triple_mnemonic
from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import QuoteComponent, DEFAULT_QUOTE_COMPONENT
from ....entities.trade_component import TradeComponent, DEFAULT_TRADE_COMPONENT


@dataclass
class FisherAdaptiveRelativeStrengthIndexParams:
    """Configure the cycle search, Pearson window, and roofing filter."""

    min_period: int = 10
    """Shortest trial period in bars, at least six."""
    max_period: int = 48
    """Longest trial period in bars, at least as large as the shortest."""
    averaging_length: int = 3
    """Pearson window length, at least two or zero to use the lag."""
    highpass_period: float = 48.0
    """High-pass cutoff period in bars, at least five."""
    smoothing_period: float = 10.0
    """Roofing and RSI SuperSmoother cutoff period in bars, at least two."""
    bar_component: BarComponent | None = None
    """Component of a bar used as input, defaulting to Close."""
    quote_component: QuoteComponent | None = None
    """Component of a quote used as input, defaulting to Mid."""
    trade_component: TradeComponent | None = None
    """Component of a trade used as input, defaulting to Price."""


def fisher_adaptive_relative_strength_index_mnemonic(
    params: FisherAdaptiveRelativeStrengthIndexParams,
) -> str:
    """Return the configured FARSI mnemonic."""
    suffix = component_triple_mnemonic(
        DEFAULT_BAR_COMPONENT if params.bar_component is None else params.bar_component,
        DEFAULT_QUOTE_COMPONENT if params.quote_component is None else params.quote_component,
        DEFAULT_TRADE_COMPONENT if params.trade_component is None else params.trade_component,
    )
    highpass = str(float(params.highpass_period)).removesuffix(".0")
    smoothing = str(float(params.smoothing_period)).removesuffix(".0")
    return (f"farsi({params.min_period}, {params.max_period}, {params.averaging_length}, "
            f"{highpass}, {smoothing}{suffix})")


def default_params() -> FisherAdaptiveRelativeStrengthIndexParams:
    """Return the reference defaults."""
    return FisherAdaptiveRelativeStrengthIndexParams()
