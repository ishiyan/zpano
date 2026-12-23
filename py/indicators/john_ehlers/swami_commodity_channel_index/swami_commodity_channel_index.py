"""Ehlers' TradeStation Swami CCI, with one smoothed CCI per period."""

from datetime import datetime
import math

from ....entities.bar import Bar
from ....entities.quote import Quote
from ....entities.scalar import Scalar
from ....entities.trade import Trade
from ...core.build_metadata import OutputText, build_metadata
from ...core.identifier import Identifier
from ...core.indicator import Indicator
from ...core.metadata import Metadata
from ...core.output import Output
from ...core.outputs.heatmap import Heatmap
from .params import (
    SwamiCommodityChannelIndexParams, default_params,
    swami_commodity_channel_index_mnemonic,
)


class SwamiCommodityChannelIndex(Indicator):
    """Plot normalized, smoothed CCI values over an inclusive range of periods."""

    def __init__(self, params: SwamiCommodityChannelIndexParams | None = None) -> None:
        params = default_params() if params is None else params
        minimum, maximum, alpha = params.min_period, params.max_period, params.alpha
        if type(minimum) is not int or type(maximum) is not int or not 2 <= minimum <= maximum:
            raise ValueError("require integer periods max_period >= min_period >= 2")
        if isinstance(alpha, bool) or not isinstance(alpha, (int, float)) or not 0 < alpha <= 1:
            raise ValueError("alpha must be finite and in (0, 1]")

        self._params = params
        self._complement = 0.67 if alpha == 0.33 else 1.0 - alpha
        self._mnemonic = swami_commodity_channel_index_mnemonic(params)
        self._history = [0.0] * maximum
        self._colors = [0.0] * (maximum - minimum + 1)
        self._next_colors = self._colors.copy()
        self._count = 0

    @property
    def parameters(self) -> SwamiCommodityChannelIndexParams:
        """Return the configuration."""
        return self._params

    @property
    def warmup_bars(self) -> int:
        """Return the number of accepted samples preceding the first column."""
        return self._params.max_period - 1

    @property
    def samples_seen(self) -> int:
        """Return the number of accepted samples since reset."""
        return self._count

    def is_primed(self) -> bool:
        """Report whether the entire period bank is available."""
        return self._count >= self._params.max_period

    def reset(self) -> None:
        """Restore the initial history and zero-seeded EMA states."""
        self._count = 0
        for values in (self._history, self._colors, self._next_colors):
            for index in range(len(values)):
                values[index] = 0.0

    def metadata(self) -> Metadata:
        """Describe the CCI heatmap output."""
        description = f"Swami Commodity Channel Index (SWACCI) {self._mnemonic}"
        return build_metadata(
            Identifier.SWAMI_COMMODITY_CHANNEL_INDEX, self._mnemonic, description,
            [OutputText(self._mnemonic, description)],
        )

    def update(self, sample: float, time: datetime | None = None) -> Heatmap:
        """Consume a scalar price and return the heatmap column for this sample."""
        price = float(sample)
        minimum, maximum = self._params.min_period, self._params.max_period
        if math.isnan(price):
            return Heatmap.empty(time, float(minimum), float(maximum), 1.0)
        if not math.isfinite(price):
            raise ValueError("price must be finite or NaN")

        available = min(self._count + 1, maximum)
        # Stage the EMA states with the new price as the first sample of every window.
        for period in range(minimum, available + 1):
            total = price
            for index in range(period - 1):
                total += self._history[index]
            average = total / period
            distance = price - average
            deviation = abs(distance)
            for index in range(period - 1):
                deviation += abs(self._history[index] - average)
            deviation /= period
            if not math.isfinite(deviation):
                raise ValueError("SWACCI deviation overflowed")
            denominator = 0.015 * deviation
            if denominator == 0.0 and deviation != 0.0:
                raise ValueError("SWACCI denominator underflowed")
            cci = distance / denominator if deviation != 0.0 else 0.0
            target = (cci / 100.0 + 1.0) / 2.0
            bin_index = period - minimum
            color = self._params.alpha * target + self._complement * self._colors[bin_index]
            if not math.isfinite(color):
                raise ValueError("SWACCI arithmetic overflowed")
            self._next_colors[bin_index] = min(1.0, max(0.0, color))

        for index in range(available - 1, 0, -1):
            self._history[index] = self._history[index - 1]
        self._history[0] = price
        self._colors, self._next_colors = self._next_colors, self._colors
        self._count += 1

        if not self.is_primed():
            return Heatmap.empty(time, float(minimum), float(maximum), 1.0)
        return Heatmap(time, float(minimum), float(maximum), 1.0,
                       min(self._colors), max(self._colors), self._colors.copy())

    def update_hlc(self, close: float, high: float, low: float,
                   time: datetime | None = None) -> Heatmap:
        """Consume a high, low, and close using their typical price."""
        close, high, low = float(close), float(high), float(low)
        if any(math.isinf(value) for value in (close, high, low)):
            raise ValueError("prices must be finite or NaN")
        if any(math.isnan(value) for value in (close, high, low)):
            return self.update(math.nan, time)
        if not low <= close <= high:
            raise ValueError("require low <= close <= high")
        return self.update((high + low + close) / 3.0, time)

    def update_scalar(self, sample: Scalar) -> Output:
        return [self.update(sample.value, sample.time)]

    def update_bar(self, sample: Bar) -> Output:
        return [self.update_hlc(sample.close, sample.high, sample.low, sample.time)]

    def update_quote(self, sample: Quote) -> Output:
        return [self.update(sample.mid(), sample.time)]

    def update_trade(self, sample: Trade) -> Output:
        return [self.update(sample.price, sample.time)]
