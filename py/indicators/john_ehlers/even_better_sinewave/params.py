"""Parameters for Ehlers' Even Better Sinewave (EBS)."""

from dataclasses import dataclass
from decimal import Decimal

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import QuoteComponent, DEFAULT_QUOTE_COMPONENT
from ....entities.trade_component import TradeComponent, DEFAULT_TRADE_COMPONENT
from ...core.component_triple_mnemonic import component_triple_mnemonic


@dataclass
class EvenBetterSinewaveParams:
    """Parameters to create an Even Better Sinewave."""

    duration: float = 40.0
    """The high-pass cutoff period in bars. Must be finite and at least 5. Default: 40."""

    smoothing_period: float = 10.0
    """The SuperSmoother period in bars. Must be finite and at least 2. Default: 10."""

    bar_component: BarComponent | None = None
    """The bar input. If unset, Close is used and omitted from the mnemonic."""

    quote_component: QuoteComponent | None = None
    """The quote input. If unset, Mid is used and omitted from the mnemonic."""

    trade_component: TradeComponent | None = None
    """The trade input. If unset, Price is used and omitted from the mnemonic."""


def _format_period(period: float) -> str:
    return format(Decimal(str(float(period))), "f").removesuffix(".0")


def even_better_sinewave_mnemonic(params: EvenBetterSinewaveParams | None = None) -> str:
    """Build the Even Better Sinewave mnemonic."""
    source = default_params() if params is None else params
    suffix = component_triple_mnemonic(
        DEFAULT_BAR_COMPONENT if source.bar_component is None else source.bar_component,
        DEFAULT_QUOTE_COMPONENT if source.quote_component is None else source.quote_component,
        DEFAULT_TRADE_COMPONENT if source.trade_component is None else source.trade_component,
    )
    return f"ebs({_format_period(source.duration)}, {_format_period(source.smoothing_period)}{suffix})"


def default_params() -> EvenBetterSinewaveParams:
    """Return the defaults from Ehlers' Chapter 12, Listing 12-1."""
    return EvenBetterSinewaveParams()
