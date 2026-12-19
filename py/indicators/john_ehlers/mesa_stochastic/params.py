"""Parameters for Ehlers' MESA Stochastic (MESTO)."""

from dataclasses import dataclass

from ...core.component_triple_mnemonic import component_triple_mnemonic
from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import QuoteComponent, DEFAULT_QUOTE_COMPONENT
from ....entities.trade_component import TradeComponent, DEFAULT_TRADE_COMPONENT


@dataclass
class MesaStochasticParams:
    """Parameters for the MESA Stochastic indicator."""

    length: int = 20
    """Number of Roofing observations in the stochastic window (at least 2)."""

    shortest_cycle_period: float = 10.0
    """Period of both SuperSmoother stages in bars (at least 2)."""

    longest_cycle_period: float = 48.0
    """High-pass period in bars (greater than the shortest cycle period)."""

    bar_component: BarComponent | None = None
    """Bar component used by update_bar; defaults to Close."""

    quote_component: QuoteComponent | None = None
    """Quote component used by update_quote; defaults to Mid."""

    trade_component: TradeComponent | None = None
    """Trade component used by update_trade; defaults to Price."""


Params = MesaStochasticParams


def default_params() -> MesaStochasticParams:
    """Return the MESA Stochastic reference defaults."""
    return MesaStochasticParams()


def mesa_stochastic_mnemonic(params: MesaStochasticParams | None = None) -> str:
    """Return the configured indicator mnemonic."""
    params = default_params() if params is None else params
    suffix = component_triple_mnemonic(
        DEFAULT_BAR_COMPONENT if params.bar_component is None else params.bar_component,
        DEFAULT_QUOTE_COMPONENT if params.quote_component is None else params.quote_component,
        DEFAULT_TRADE_COMPONENT if params.trade_component is None else params.trade_component,
    )
    shortest = str(float(params.shortest_cycle_period)).removesuffix('.0')
    longest = str(float(params.longest_cycle_period)).removesuffix('.0')
    return f"mesto({params.length}, {shortest}, {longest}{suffix})"
