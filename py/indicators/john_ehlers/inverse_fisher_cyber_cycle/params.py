"""Parameters for Ehlers' Inverse Fisher Cyber Cycle (IFCC)."""

from dataclasses import dataclass
from decimal import Decimal

from ...core.component_triple_mnemonic import component_triple_mnemonic
from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import QuoteComponent, DEFAULT_QUOTE_COMPONENT
from ....entities.trade_component import TradeComponent, DEFAULT_TRADE_COMPONENT


@dataclass
class InverseFisherCyberCycleParams:
    """Configure the Cyber Cycle coefficient and the input components."""

    alpha: float = 0.07
    """Finite coefficient in (0, 1] whose pole (1 - alpha) is below one."""
    bar_component: BarComponent | None = None
    """Bar input component, defaulting to Close."""
    quote_component: QuoteComponent | None = None
    """Quote input component, defaulting to Mid."""
    trade_component: TradeComponent | None = None
    """Trade input component, defaulting to Price."""


def inverse_fisher_cyber_cycle_mnemonic(params: InverseFisherCyberCycleParams) -> str:
    """Return the mnemonic for the specified parameters."""
    alpha = float(params.alpha)
    number = repr(alpha)
    if 0.0 < alpha < 1e-6:
        significand, exponent = number.split("e")
        number = f"{significand}e{int(exponent)}"
    else:
        number = format(Decimal(number), "f").removesuffix(".0")
    suffix = component_triple_mnemonic(
        DEFAULT_BAR_COMPONENT if params.bar_component is None else params.bar_component,
        DEFAULT_QUOTE_COMPONENT if params.quote_component is None else params.quote_component,
        DEFAULT_TRADE_COMPONENT if params.trade_component is None else params.trade_component,
    )
    return f"ifcc({number}{suffix})"


def default_params() -> InverseFisherCyberCycleParams:
    """Return the default IFCC parameters."""
    return InverseFisherCyberCycleParams()
