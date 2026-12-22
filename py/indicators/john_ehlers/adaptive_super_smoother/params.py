"""Parameters for Ehlers' Adaptive SuperSmoother (ADASUS)."""

from dataclasses import dataclass

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import QuoteComponent, DEFAULT_QUOTE_COMPONENT
from ....entities.trade_component import TradeComponent, DEFAULT_TRADE_COMPONENT
from ...core.component_triple_mnemonic import component_triple_mnemonic


@dataclass(frozen=True)
class AdaptiveSuperSmootherParams:
    """Configure the positive base period, RMS window, and input components."""

    period0: float = 20.0
    rms_length: int = 81
    bar_component: BarComponent | None = None
    quote_component: QuoteComponent | None = None
    trade_component: TradeComponent | None = None


def default_params() -> AdaptiveSuperSmootherParams:
    """Return the September 2026 article defaults."""
    return AdaptiveSuperSmootherParams()


def adaptive_super_smoother_mnemonic(
    params: AdaptiveSuperSmootherParams,
) -> str:
    """Format the mnemonic, omitting default components."""
    suffix = component_triple_mnemonic(
        DEFAULT_BAR_COMPONENT if params.bar_component is None else params.bar_component,
        DEFAULT_QUOTE_COMPONENT if params.quote_component is None else params.quote_component,
        DEFAULT_TRADE_COMPONENT if params.trade_component is None else params.trade_component,
    )
    return f"adasus({params.period0:.15g}, {params.rms_length}{suffix})"
