"""Streaming Relative Vigor Index with article FIR and book lag signals."""

import math
from typing import NamedTuple

from ....entities.bar import Bar
from ....entities.quote import Quote
from ....entities.scalar import Scalar
from ....entities.trade import Trade
from ...core.build_metadata import OutputText, build_metadata
from ...core.identifier import Identifier
from ...core.indicator import Indicator
from ...core.metadata import Metadata
from ...core.output import Output
from .params import RelativeVigorIndexParams, default_params, relative_vigor_index_mnemonic


class RelativeVigorIndexResult(NamedTuple):
    """The current RVI and signal, with NaN for unavailable values."""

    value: float
    signal: float


_UNAVAILABLE = RelativeVigorIndexResult(math.nan, math.nan)


def _fir4(window: list[float], next_index: int) -> float:
    newest = window[(next_index - 1) % 4]
    previous = window[(next_index - 2) % 4]
    older = window[(next_index - 3) % 4]
    oldest = window[next_index]
    return (newest + 2.0 * previous + 2.0 * older + oldest) / 6.0


class RelativeVigorIndex(Indicator):
    """John Ehlers' Relative Vigor Index (RVI), with fixed OHLC inputs."""

    def __init__(self, params: RelativeVigorIndexParams | None = None) -> None:
        if params is None:
            params = default_params()
        length = params.length
        if isinstance(length, bool) or not isinstance(length, int) or length < 1:
            raise ValueError('length must be an integer of at least 1')
        if params.trigger_mode not in ('fir', 'lag'):
            raise ValueError('trigger_mode must be "fir" or "lag"')

        self._length = length
        self._trigger_mode = params.trigger_mode
        self._mnemonic = relative_vigor_index_mnemonic(params)
        self.reset()

    @property
    def length(self) -> int:
        """The summation length."""
        return self._length

    @property
    def trigger_mode(self) -> str:
        """The selected signal variant."""
        return self._trigger_mode

    def is_primed(self) -> bool:
        """Whether the main value has a full window of filtered samples."""
        return self._filtered_count == self._length

    def is_signal_primed(self) -> bool:
        """Whether the selected signal has enough calculated RVI values."""
        return self._rvi_count >= (4 if self._trigger_mode == 'fir' else 2)

    @property
    def value(self) -> float:
        """The last calculated RVI, or NaN during warmup."""
        return self._last_value if self.is_primed() else math.nan

    @property
    def signal(self) -> float:
        """The last calculated signal, or NaN during warmup."""
        return self._last_signal

    def reset(self) -> None:
        """Restore startup state and preserve the configuration."""
        self._changes = [0.0] * 4
        self._ranges = [0.0] * 4
        self._raw_next = 0
        self._raw_count = 0
        self._filtered_changes = [0.0] * self._length
        self._filtered_ranges = [0.0] * self._length
        self._filtered_next = 0
        self._filtered_count = 0
        self._rvi_history = [0.0] * 4
        self._rvi_next = 0
        self._rvi_count = 0
        self._last_value = 0.0
        self._last_signal = math.nan

    def metadata(self) -> Metadata:
        """Describe the RVI and signal plots."""
        description = 'Relative Vigor Index (RVI)'
        return build_metadata(
            Identifier.RELATIVE_VIGOR_INDEX, self._mnemonic, description,
            [OutputText(self._mnemonic, description),
             OutputText(f'rvi-signal{self._mnemonic[3:]}', f'{description} signal')],
        )

    def update_ohlc(self, open_price: float, high: float, low: float,
                    close: float) -> RelativeVigorIndexResult:
        """Feed one completed OHLC bar in chronological order."""
        prices = (float(open_price), float(high), float(low), float(close))
        if any(math.isnan(price) for price in prices):
            return _UNAVAILABLE
        if not all(math.isfinite(price) for price in prices):
            raise ValueError('OHLC fields must be finite or NaN')
        open_price, high, low, close = prices

        self._changes[self._raw_next] = close - open_price
        self._ranges[self._raw_next] = high - low
        self._raw_next = (self._raw_next + 1) % 4
        self._raw_count = min(self._raw_count + 1, 4)
        if self._raw_count < 4:
            return _UNAVAILABLE

        self._filtered_changes[self._filtered_next] = _fir4(self._changes, self._raw_next)
        self._filtered_ranges[self._filtered_next] = _fir4(self._ranges, self._raw_next)
        self._filtered_next = (self._filtered_next + 1) % self._length
        self._filtered_count = min(self._filtered_count + 1, self._length)
        if not self.is_primed():
            return _UNAVAILABLE

        # Recompute the two sums newest first to match the published calculation.
        numerator = 0.0
        denominator = 0.0
        for lag in range(self._length):
            index = (self._filtered_next - 1 - lag) % self._length
            numerator += self._filtered_changes[index]
            denominator += self._filtered_ranges[index]

        previous = self._last_value if self._rvi_count else math.nan
        if denominator != 0.0:
            self._last_value = numerator / denominator

        self._rvi_history[self._rvi_next] = self._last_value
        self._rvi_next = (self._rvi_next + 1) % 4
        self._rvi_count = min(self._rvi_count + 1, 4)
        if self._trigger_mode == 'lag':
            self._last_signal = previous
        elif self.is_signal_primed():
            self._last_signal = _fir4(self._rvi_history, self._rvi_next)

        return RelativeVigorIndexResult(self._last_value, self._last_signal)

    def update_bar(self, sample: Bar) -> Output:
        """Feed a bar and return the value and signal with its timestamp."""
        result = self.update_ohlc(sample.open, sample.high, sample.low, sample.close)
        return [Scalar(sample.time, result.value), Scalar(sample.time, result.signal)]

    def update_scalar(self, sample: Scalar) -> Output:
        raise ValueError('Relative Vigor Index requires a completed OHLC bar')

    def update_quote(self, sample: Quote) -> Output:
        raise ValueError('Relative Vigor Index requires a completed OHLC bar')

    def update_trade(self, sample: Trade) -> Output:
        raise ValueError('Relative Vigor Index requires a completed OHLC bar')
