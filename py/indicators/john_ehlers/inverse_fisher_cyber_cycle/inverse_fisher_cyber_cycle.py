"""Streaming IFCC from John Ehlers' May 2004 article The Inverse Fisher Transform."""

import math

from ...core.build_metadata import OutputText, build_metadata
from ...core.identifier import Identifier
from ...core.indicator import Indicator
from ...core.line_indicator import LineIndicator
from ...core.metadata import Metadata
from ...core.output import Output
from ....entities.bar import Bar
from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT, bar_component_value
from ....entities.quote import Quote
from ....entities.quote_component import QuoteComponent, DEFAULT_QUOTE_COMPONENT, quote_component_value
from ....entities.scalar import Scalar
from ....entities.trade import Trade
from ....entities.trade_component import TradeComponent, DEFAULT_TRADE_COMPONENT, trade_component_value
from .params import InverseFisherCyberCycleParams, default_params, inverse_fisher_cyber_cycle_mnemonic


_STARTUP_BARS = 6


def _real(value: float, name: str) -> float:
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        raise ValueError(f"{name} must be a real number")
    try:
        return float(value)
    except OverflowError as error:
        raise ValueError(f"{name} cannot be represented as a float") from error


class InverseFisherCyberCycle(Indicator):
    """Apply the inverse Fisher transform to Ehlers' Cyber Cycle."""

    def __init__(self, params: InverseFisherCyberCycleParams | None = None) -> None:
        params = default_params() if params is None else params
        alpha = _real(params.alpha, "alpha")
        pole = 1.0 - alpha
        if not (0.0 < alpha <= 1.0) or pole == 1.0:
            raise ValueError("alpha must be finite in (0, 1] and produce a pole below one")

        gain = 1.0 - 0.5 * alpha
        self._feedforward = gain * gain
        self._feedback1 = 2.0 * pole
        self._feedback2 = pole * pole
        bar = DEFAULT_BAR_COMPONENT if params.bar_component is None else BarComponent(params.bar_component)
        quote = DEFAULT_QUOTE_COMPONENT if params.quote_component is None else QuoteComponent(params.quote_component)
        trade = DEFAULT_TRADE_COMPONENT if params.trade_component is None else TradeComponent(params.trade_component)
        mnemonic = inverse_fisher_cyber_cycle_mnemonic(params)
        self._line = LineIndicator(
            mnemonic, f"Inverse Fisher Cyber Cycle (IFCC) {mnemonic}",
            bar_component_value(bar), quote_component_value(quote), trade_component_value(trade), self.update,
        )
        self.reset()

    def reset(self) -> None:
        """Restore zero prehistory and clear the latest value."""
        self._startup_count = 0
        self._price1 = self._price2 = self._price3 = 0.0
        self._smooth1 = self._smooth2 = self._cycle1 = self._cycle2 = 0.0
        self._current_value = math.nan

    def warmup_bars(self) -> int:
        """Return the number of accepted samples before the first output."""
        return 0

    def is_primed(self) -> bool:
        """Report whether a sample has been accepted."""
        return self._startup_count > 0

    def value(self) -> float:
        """Return the latest accepted output, or NaN before priming."""
        return self._current_value

    def metadata(self) -> Metadata:
        """Describe the scalar oscillator output."""
        return build_metadata(
            Identifier.INVERSE_FISHER_CYBER_CYCLE, self._line.mnemonic, self._line.description,
            [OutputText(self._line.mnemonic, self._line.description)],
        )

    def update(self, sample: float) -> float:
        """Consume one sample, skipping NaN and rejecting invalid arithmetic."""
        price = _real(sample, "sample")
        if math.isnan(price):
            return math.nan
        if not math.isfinite(price):
            raise ValueError("sample must be finite or NaN")

        smooth = (price + 2.0 * self._price1 + 2.0 * self._price2 + self._price3) / 6.0
        if not math.isfinite(smooth):
            raise ValueError("Cyber Cycle smoother overflowed")
        startup = self._startup_count < _STARTUP_BARS
        if startup:
            cycle = (price - 2.0 * self._price1 + self._price2) / 4.0
        else:
            cycle = (self._feedforward * (smooth - 2.0 * self._smooth1 + self._smooth2)
                     + self._feedback1 * self._cycle1 - self._feedback2 * self._cycle2)
        if not math.isfinite(cycle):
            raise ValueError("Cyber Cycle arithmetic overflowed")

        if cycle > 350.0:
            value = 1.0
        elif cycle < -350.0:
            value = -1.0
        else:
            exponential = math.exp(2.0 * cycle)
            value = (exponential - 1.0) / (exponential + 1.0)

        # Preserve both Smooth and raw Cycle seeds for the first recursive bar.
        self._price1, self._price2, self._price3 = price, self._price1, self._price2
        self._smooth1, self._smooth2 = smooth, self._smooth1
        self._cycle1, self._cycle2 = cycle, self._cycle1
        if startup:
            self._startup_count += 1
        self._current_value = value
        return value

    def update_scalar(self, sample: Scalar) -> Output:
        return self._line.update_scalar(sample)

    def update_bar(self, sample: Bar) -> Output:
        return self._line.update_bar(sample)

    def update_quote(self, sample: Quote) -> Output:
        return self._line.update_quote(sample)

    def update_trade(self, sample: Trade) -> Output:
        return self._line.update_trade(sample)
