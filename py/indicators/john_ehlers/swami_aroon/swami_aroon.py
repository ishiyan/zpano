"""Ehlers' TradeStation Swami Aroon binary heatmap."""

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
from .params import SwamiAroonParams, default_params, swami_aroon_mnemonic

_MIN_PERIOD = 4
_MAX_PERIOD = 60


class SwamiAroon(Indicator):
    """Stream the TradeStation Aroon trend direction over a range of periods."""

    def __init__(self, params: SwamiAroonParams | None = None) -> None:
        params = default_params() if params is None else params
        minimum, maximum = params.min_period, params.max_period
        if (type(minimum) is not int or type(maximum) is not int
                or not _MIN_PERIOD <= minimum <= maximum <= _MAX_PERIOD):
            raise ValueError("require integer periods 4 <= min_period <= max_period <= 60")

        self._params = params
        self._mnemonic = swami_aroon_mnemonic(params)
        self.reset()

    @property
    def parameters(self) -> SwamiAroonParams:
        """Return the display configuration."""
        return self._params

    @property
    def warmup_bars(self) -> int:
        """Return the number of accepted samples preceding the first column."""
        return _MAX_PERIOD

    @property
    def samples_seen(self) -> int:
        """Return the number of accepted samples since reset."""
        return self._count

    def is_primed(self) -> bool:
        """Report whether the full calculation bank has enough history."""
        return self._count > _MAX_PERIOD

    def reset(self) -> None:
        """Clear the history and both retained extrema ages."""
        self._high_history = [0.0] * (_MAX_PERIOD + 1)
        self._low_history = [0.0] * (_MAX_PERIOD + 1)
        self._count = 0
        self._high_age = 0
        self._low_age = 0

    def metadata(self) -> Metadata:
        """Describe the Aroon heatmap output."""
        description = f"Swami Aroon (SWAARO) {self._mnemonic}"
        return build_metadata(
            Identifier.SWAMI_AROON, self._mnemonic, description,
            [OutputText(self._mnemonic, description)],
        )

    def update(self, sample: float, time: datetime | None = None) -> Heatmap:
        """Consume a scalar price as the close, high, and low."""
        return self.update_hlc(sample, sample, sample, time)

    def update_hlc(self, close: float, high: float, low: float,
                   time: datetime | None = None) -> Heatmap:
        """Consume one observation and return its Aroon heatmap column."""
        close, high, low = float(close), float(high), float(low)
        if any(math.isinf(value) for value in (close, high, low)):
            raise ValueError("prices must be finite or NaN")

        minimum, maximum = self._params.min_period, self._params.max_period
        if any(math.isnan(value) for value in (close, high, low)):
            return Heatmap.empty(time, float(minimum), float(maximum), 1.0)
        if not low <= close <= high:
            raise ValueError("require low <= close <= high")

        self._high_history[1:] = self._high_history[:-1]
        self._low_history[1:] = self._low_history[:-1]
        self._high_history[0] = high
        self._low_history[0] = low
        self._count += 1
        if not self.is_primed():
            return Heatmap.empty(time, float(minimum), float(maximum), 1.0)

        values = []
        for period in range(_MIN_PERIOD, _MAX_PERIOD + 1):
            # The thresholds restart at the close. The TradeStation ages persist
            # between periods and bars, including periods outside the display range.
            highest = lowest = close
            for lag in range(period + 1):
                high_value = self._high_history[lag]
                low_value = self._low_history[lag]
                if high_value > highest:
                    highest = high_value
                    self._high_age = lag
                if low_value < lowest:
                    lowest = low_value
                    self._low_age = lag
            if minimum <= period <= maximum:
                values.append(0.0 if self._high_age > self._low_age else 1.0)

        return Heatmap(time, float(minimum), float(maximum), 1.0,
                       min(values), max(values), values)

    def update_scalar(self, sample: Scalar) -> Output:
        return [self.update(sample.value, sample.time)]

    def update_bar(self, sample: Bar) -> Output:
        return [self.update_hlc(sample.close, sample.high, sample.low, sample.time)]

    def update_quote(self, sample: Quote) -> Output:
        return [self.update(sample.mid(), sample.time)]

    def update_trade(self, sample: Trade) -> Output:
        return [self.update(sample.price, sample.time)]
