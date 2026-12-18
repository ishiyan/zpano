"""John Ehlers' Continuation Index (CONI, TASC September 2025)."""

from __future__ import annotations

import math

from ....entities.bar import Bar
from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT, bar_component_value
from ....entities.quote import Quote
from ....entities.quote_component import QuoteComponent, DEFAULT_QUOTE_COMPONENT, quote_component_value
from ....entities.scalar import Scalar
from ....entities.trade import Trade
from ....entities.trade_component import TradeComponent, DEFAULT_TRADE_COMPONENT, trade_component_value
from ...core.build_metadata import OutputText, build_metadata
from ...core.identifier import Identifier
from ...core.indicator import Indicator
from ...core.line_indicator import LineIndicator
from ...core.metadata import Metadata
from ...core.output import Output
from .params import ContinuationIndexParams, continuation_index_mnemonic, default_params

_PASSTHROUGH_COUNT = 3


class _UltimateSmoother:
    """Two-pole state with coefficients valid for fractional periods down to 0.5."""

    def __init__(self, period: float) -> None:
        angle = math.sqrt(2.0) * math.pi / period
        damping = math.exp(-angle)
        self._c1 = 2.0 * damping * math.cos(angle)
        self._c2 = damping * damping
        self._a0 = (1.0 + self._c1 + self._c2) / 4.0
        self.reset()

    def reset(self) -> None:
        self._price1 = self._price2 = 0.0
        self._output1 = self._output2 = 0.0

    def preview(self, sample: float, passthrough: bool) -> float:
        if passthrough:
            return sample
        return (
            (1.0 - self._a0) * sample
            + (2.0 * self._a0 - self._c1) * self._price1
            + (self._c2 - self._a0) * self._price2
            + self._c1 * self._output1
            - self._c2 * self._output2
        )

    def commit(self, sample: float, output: float) -> None:
        self._price2, self._price1 = self._price1, sample
        self._output2, self._output1 = self._output1, output


def _inverse_fisher(reference: float) -> float:
    exponent = 2.0 * reference
    try:
        exponential = math.exp(exponent)
    except OverflowError:
        exponential = math.exp(-exponent)
        return (1.0 - exponential) / (1.0 + exponential)
    return (exponential - 1.0) / (exponential + 1.0)


class ContinuationIndex(Indicator):
    """A continuation oscillator based on fast and delayed trend measurements."""

    def __init__(self, params: ContinuationIndexParams | None = None) -> None:
        source = default_params() if params is None else params
        if not isinstance(source, ContinuationIndexParams):
            raise ValueError("params must be a ContinuationIndexParams or None")
        if (isinstance(source.gamma, bool) or not isinstance(source.gamma, (int, float))
                or not 0 <= source.gamma < 1):
            raise ValueError("gamma must be finite and in [0, 1)")
        if (isinstance(source.order, bool) or not isinstance(source.order, int)
                or not 1 <= source.order <= 10):
            raise ValueError("order must be an integer from 1 to 10")
        if (isinstance(source.length, bool) or not isinstance(source.length, int)
                or source.length < 1):
            raise ValueError("length must be a positive integer")

        bar_comp = DEFAULT_BAR_COMPONENT if source.bar_component is None else source.bar_component
        quote_comp = DEFAULT_QUOTE_COMPONENT if source.quote_component is None else source.quote_component
        trade_comp = DEFAULT_TRADE_COMPONENT if source.trade_component is None else source.trade_component
        if not isinstance(bar_comp, BarComponent):
            raise ValueError("bar_component must be a BarComponent or None")
        if not isinstance(quote_comp, QuoteComponent):
            raise ValueError("quote_component must be a QuoteComponent or None")
        if not isinstance(trade_comp, TradeComponent):
            raise ValueError("trade_component must be a TradeComponent or None")

        mnemonic = continuation_index_mnemonic(source)
        self._line = LineIndicator(
            mnemonic, f"Continuation Index (CONI) {mnemonic}",
            bar_component_value(bar_comp), quote_component_value(quote_comp),
            trade_component_value(trade_comp), self.update,
        )
        self._gamma = float(source.gamma)
        self._order = source.order
        self._length = source.length
        self._fast = _UltimateSmoother(self._length / 2.0)
        self._slow = _UltimateSmoother(float(self._length))
        self.reset()

    def reset(self) -> None:
        """Clear the streaming state while preserving configuration."""
        self._fast.reset()
        self._slow.reset()
        self._components = [0.0] * self._order
        self._differences = [0.0] * self._length
        self._next_slot = 0
        self._sample_count = 0
        self._reference = 0.0
        self._current_value = math.nan

    @property
    def warmup_bars(self) -> int:
        """Number of initial accepted samples that produce NaN."""
        return self._length - 1

    @property
    def value(self) -> float:
        """Latest value from an accepted sample, initially NaN."""
        return self._current_value

    def is_primed(self) -> bool:
        return self._sample_count >= self._length

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.CONTINUATION_INDEX, self._line.mnemonic, self._line.description,
            [OutputText(mnemonic=self._line.mnemonic, description=self._line.description)],
        )

    def update(self, sample: float) -> float:
        """Consume one finite observation or return NaN for a missing sample."""
        if isinstance(sample, bool) or not isinstance(sample, (int, float)):
            raise ValueError("sample must be finite or NaN")
        try:
            sample = float(sample)
        except OverflowError as error:
            raise ValueError("sample must be finite or NaN") from error
        if math.isnan(sample):
            return math.nan
        if math.isinf(sample):
            raise ValueError("sample must be finite or NaN")

        passthrough = self._sample_count < _PASSTHROUGH_COUNT
        fast = self._fast.preview(sample, passthrough)
        slow = self._slow.preview(sample, passthrough)
        components = [slow]
        sum = slow
        for i in range(1, self._order):
            previous = self._components[i - 1]
            component = -self._gamma * previous + previous + self._gamma * self._components[i]
            components.append(component)
            sum += component
        difference = fast - sum / self._order
        if not math.isfinite(difference):
            raise ValueError("indicator arithmetic overflowed")

        magnitude = abs(difference)
        reference = self._reference
        value = math.nan
        if self._sample_count >= self.warmup_bars:
            # Preview the ring with today's magnitude in place of the oldest entry.
            sum = magnitude
            index = self._next_slot
            for _ in range(self.warmup_bars):
                index = (index - 1) % self._length
                sum += self._differences[index]
            normalizer = sum / self._length
            if not math.isfinite(normalizer):
                raise ValueError("indicator arithmetic overflowed")
            if normalizer != 0.0:
                reference = 2.0 * difference / normalizer
                if not math.isfinite(reference):
                    raise ValueError("indicator arithmetic overflowed")
            value = _inverse_fisher(reference)

        self._fast.commit(sample, fast)
        self._slow.commit(sample, slow)
        self._components = components
        self._differences[self._next_slot] = magnitude
        self._next_slot = (self._next_slot + 1) % self._length
        # The count is only needed until both the window and the smoothers are ready.
        if self._sample_count < max(self._length, _PASSTHROUGH_COUNT):
            self._sample_count += 1
        self._reference = reference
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
