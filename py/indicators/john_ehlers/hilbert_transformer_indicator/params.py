"""Parameters for Ehlers' Hilbert Transformer Indicator (HTI)."""

from dataclasses import dataclass
from decimal import Decimal

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import QuoteComponent, DEFAULT_QUOTE_COMPONENT
from ....entities.trade_component import TradeComponent, DEFAULT_TRADE_COMPONENT
from ...core.component_triple_mnemonic import component_triple_mnemonic


@dataclass(frozen=True)
class HilbertTransformerIndicatorParams:
    """Cutoffs, quadrature smoothing mode, and optional input selectors."""

    highpass_period: float = 48.0
    """High-pass cutoff in bars, at least 5."""

    smoothing_period: float = 20.0
    """Roofing SuperSmoother period in bars, at least 2."""

    quadrature_period: float = 10.0
    """Final SuperSmoother period in bars, at least 2."""

    smooth_imaginary: bool = True
    """Apply the final SuperSmoother to normalized quadrature."""

    bar_component: BarComponent | None = None
    """Bar input, defaulting to Close."""

    quote_component: QuoteComponent | None = None
    """Quote input, defaulting to Mid."""

    trade_component: TradeComponent | None = None
    """Trade input, defaulting to Price."""


def default_params() -> HilbertTransformerIndicatorParams:
    """Return the defaults from Chapter 14, Listing 14-3."""
    return HilbertTransformerIndicatorParams()


def _format_period(period: float) -> str:
    return format(Decimal(str(float(period))), "f").removesuffix(".0")


def hilbert_transformer_indicator_mnemonic(params: HilbertTransformerIndicatorParams) -> str:
    """Build the indicator mnemonic for the given parameters."""
    suffix = component_triple_mnemonic(
        DEFAULT_BAR_COMPONENT if params.bar_component is None else params.bar_component,
        DEFAULT_QUOTE_COMPONENT if params.quote_component is None else params.quote_component,
        DEFAULT_TRADE_COMPONENT if params.trade_component is None else params.trade_component,
    )
    highpass = _format_period(params.highpass_period)
    smoothing = _format_period(params.smoothing_period)
    quadrature = _format_period(params.quadrature_period)
    return f"hti({highpass}, {smoothing}, {quadrature}, {str(params.smooth_imaginary).lower()}{suffix})"
