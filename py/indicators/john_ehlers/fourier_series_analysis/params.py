"""Parameters and mnemonics for Fourier Series Analysis (FSA)."""

from dataclasses import dataclass
from typing import Optional

from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from ....entities.quote_component import QuoteComponent, DEFAULT_QUOTE_COMPONENT
from ....entities.trade_component import TradeComponent, DEFAULT_TRADE_COMPONENT
from ...core.component_triple_mnemonic import component_triple_mnemonic


@dataclass
class FourierSeriesAnalysisParams:
    """Configuration for Ehlers' three-harmonic Fourier series model."""

    fundamental: int = 20
    """The fundamental period and power window in bars.

    Must be an integer >= 7 yielding stable coefficients. The default is 20.
    """

    bar_component: Optional[BarComponent] = None
    """The bar component. If not set, Close is used and omitted from the mnemonic."""

    quote_component: Optional[QuoteComponent] = None
    """The quote component. If not set, Mid is used and omitted from the mnemonic."""

    trade_component: Optional[TradeComponent] = None
    """The trade component. If not set, Price is used and omitted from the mnemonic."""


Params = FourierSeriesAnalysisParams


def fourier_series_analysis_mnemonic(params: Optional[Params] = None) -> str:
    """Build the Wave mnemonic, omitting default components."""
    source = default_params() if params is None else params
    suffix = component_triple_mnemonic(
        source.bar_component if source.bar_component is not None else DEFAULT_BAR_COMPONENT,
        source.quote_component if source.quote_component is not None else DEFAULT_QUOTE_COMPONENT,
        source.trade_component if source.trade_component is not None else DEFAULT_TRADE_COMPONENT,
    )
    return f"fsa({source.fundamental}{suffix})"


def default_params() -> Params:
    """Return Ehlers' June 2019 default parameters."""
    return Params()
