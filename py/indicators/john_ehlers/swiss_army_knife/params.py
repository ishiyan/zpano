"""Parameters for Ehlers' Swiss Army Knife (SAKN)."""

from dataclasses import dataclass

from ...core.component_triple_mnemonic import component_triple_mnemonic
from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import QuoteComponent, DEFAULT_QUOTE_COMPONENT
from ....entities.trade_component import TradeComponent, DEFAULT_TRADE_COMPONENT


@dataclass
class SwissArmyKnifeParams:
    """Select a fixed filter and its startup length and frequency coefficients."""

    filter_type: str = "BP"
    n: int = 0
    """Number of hidden startup observations and the SMA's averaging length."""
    period: float = 20.0
    """Frequency coefficient period in bars, unused by SMA and Smooth."""
    delta: float = 0.1
    """Relative bandwidth for BP and BS."""
    bar_component: BarComponent | None = None
    """Bar input component, defaulting to Close."""
    quote_component: QuoteComponent | None = None
    """Quote input component, defaulting to Mid."""
    trade_component: TradeComponent | None = None
    """Trade input component, defaulting to Price."""


def swiss_army_knife_mnemonic(params: SwissArmyKnifeParams) -> str:
    """Return the mnemonic for this configuration."""
    suffix = component_triple_mnemonic(
        DEFAULT_BAR_COMPONENT if params.bar_component is None else params.bar_component,
        DEFAULT_QUOTE_COMPONENT if params.quote_component is None else params.quote_component,
        DEFAULT_TRADE_COMPONENT if params.trade_component is None else params.trade_component,
    )
    period = str(float(params.period)).removesuffix(".0")
    delta = str(float(params.delta)).removesuffix(".0")
    return f"sakn({params.filter_type}, {params.n}, {period}, {delta}{suffix})"


def default_params() -> SwissArmyKnifeParams:
    """Return the defaults from the MESA implementation."""
    return SwissArmyKnifeParams()
