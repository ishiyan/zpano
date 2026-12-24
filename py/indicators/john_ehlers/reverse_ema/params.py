"""Parameters for the Reverse EMA (REEMA)."""

from dataclasses import dataclass
from decimal import Decimal

from ...core.component_triple_mnemonic import component_triple_mnemonic
from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import QuoteComponent, DEFAULT_QUOTE_COMPONENT
from ....entities.trade_component import TradeComponent, DEFAULT_TRADE_COMPONENT


@dataclass
class ReverseEmaParams:
    """Parameters to create an instance of the Reverse EMA indicator."""

    alpha: float = 0.1
    """The forward EMA's new-sample weight and the gain in the final subtraction.

    The value must be finite and in (0, 1]. The default is 0.1.
    """

    bar_component: BarComponent | None = None
    """The bar input component, defaulting to close and omitted from the mnemonic when default."""

    quote_component: QuoteComponent | None = None
    """The quote input component, defaulting to mid and omitted from the mnemonic when default."""

    trade_component: TradeComponent | None = None
    """The trade input component, defaulting to price and omitted from the mnemonic when default."""


def reverse_ema_mnemonic(params: ReverseEmaParams) -> str:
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
    return f"reema({number}{suffix})"


def default_params() -> ReverseEmaParams:
    """Return Ehlers' default Reverse EMA parameters."""
    return ReverseEmaParams()
