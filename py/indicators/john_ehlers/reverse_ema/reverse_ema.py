"""Streaming Reverse EMA from John Ehlers' September 2017 TASC article."""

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
from .params import ReverseEmaParams, default_params, reverse_ema_mnemonic


_EXPONENTS = (1, 2, 4, 8, 16, 32, 64, 128)
_WARMUP_BARS = len(_EXPONENTS)


class ReverseEma(Indicator):
    """Ehlers' price-unit oscillator with a forward EMA and eight one-bar reverse stages."""

    def __init__(self, params: ReverseEmaParams | None = None) -> None:
        params = default_params() if params is None else params
        alpha = params.alpha
        if isinstance(alpha, bool) or not isinstance(alpha, (int, float)) or not 0.0 < alpha <= 1.0:
            raise ValueError("alpha must be finite and in (0, 1]")

        self._alpha = float(alpha)
        self._complement = 1.0 - self._alpha
        self._gains = tuple(math.pow(self._complement, exponent) for exponent in _EXPONENTS)

        bar = DEFAULT_BAR_COMPONENT if params.bar_component is None else BarComponent(params.bar_component)
        quote = DEFAULT_QUOTE_COMPONENT if params.quote_component is None else QuoteComponent(params.quote_component)
        trade = DEFAULT_TRADE_COMPONENT if params.trade_component is None else TradeComponent(params.trade_component)
        mnemonic = reverse_ema_mnemonic(params)
        self._line = LineIndicator(
            mnemonic, f"Reverse EMA (REEMA) {mnemonic}",
            bar_component_value(bar), quote_component_value(quote), trade_component_value(trade), self.update,
        )
        self.reset()

    @staticmethod
    def create(params: ReverseEmaParams | None = None) -> "ReverseEma":
        """Create a Reverse EMA with the supplied parameters."""
        return ReverseEma(params)

    @staticmethod
    def create_default() -> "ReverseEma":
        """Create a Reverse EMA with Ehlers' defaults."""
        return ReverseEma()

    @property
    def alpha(self) -> float:
        """Return the configured new-sample weight."""
        return self._alpha

    def warmup_bars(self) -> int:
        """Return the number of accepted samples before the first output."""
        return _WARMUP_BARS

    def is_primed(self) -> bool:
        """Return whether the reverse stages have a full history."""
        return self._count > _WARMUP_BARS

    def value(self) -> float:
        """Return the latest published value, or NaN before priming."""
        return self._current_value

    def reset(self) -> None:
        """Restore zero prehistory and clear the latest value."""
        self._ema = 0.0
        self._stages = [0.0] * _WARMUP_BARS
        self._count = 0
        self._current_value = math.nan

    def metadata(self) -> Metadata:
        """Describe the scalar oscillator output."""
        return build_metadata(
            Identifier.REVERSE_EMA, self._line.mnemonic, self._line.description,
            [OutputText(self._line.mnemonic, self._line.description)],
        )

    def update(self, sample: float) -> float:
        """Consume one sample, skipping NaN and rejecting infinities."""
        sample = float(sample)
        if math.isnan(sample):
            return math.nan
        if not math.isfinite(sample):
            raise ValueError("sample must be finite or NaN")

        ema = self._alpha * sample + self._complement * self._ema
        current_input, previous_input = ema, self._ema
        # The powers define gains. Every stage reads the preceding stage's one-bar history.
        for i, gain in enumerate(self._gains):
            old_stage = self._stages[i]
            new_stage = gain * current_input + previous_input
            self._stages[i] = new_stage
            current_input, previous_input = new_stage, old_stage

        self._ema = ema
        if self._count <= _WARMUP_BARS:
            self._count += 1
        if not self.is_primed():
            return math.nan

        self._current_value = ema - self._alpha * current_input
        return self._current_value

    def update_scalar(self, sample: Scalar) -> Output:
        return self._line.update_scalar(sample)

    def update_bar(self, sample: Bar) -> Output:
        return self._line.update_bar(sample)

    def update_quote(self, sample: Quote) -> Output:
        return self._line.update_quote(sample)

    def update_trade(self, sample: Trade) -> Output:
        return self._line.update_trade(sample)
