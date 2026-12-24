"""Ehlers' NinjaTrader Swami Swing Wave heatmap."""

from datetime import datetime
import math
import sys

from ....entities.bar import Bar
from ....entities.bar_component import DEFAULT_BAR_COMPONENT, BarComponent, bar_component_value
from ....entities.quote import Quote
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent, quote_component_value
from ....entities.scalar import Scalar
from ....entities.trade import Trade
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent, trade_component_value
from ...core.build_metadata import OutputText, build_metadata
from ...core.identifier import Identifier
from ...core.indicator import Indicator
from ...core.metadata import Metadata
from ...core.output import Output
from ...core.outputs.heatmap import Heatmap
from .params import SwamiSwingWaveParams, default_params, swami_swing_wave_mnemonic


class _PeriodState:
    def __init__(self, period: int, delta: float) -> None:
        beta = math.cos(2.0 * math.pi / period)
        gamma = 1.0 / math.cos(4.0 * math.pi * delta / period)
        alpha = gamma - math.sqrt(gamma * gamma - 1.0)
        if not 0.0 < alpha < 1.0:
            raise ValueError("delta must yield representably stable band-pass poles")
        self.alpha = alpha
        self.gain = 0.5 * (1.0 - alpha)
        self.feedback = beta * (1.0 + alpha)
        self.band_pass_history = [0.0] * period
        self.reset()

    def reset(self) -> None:
        # Each window is overwritten by actual observations before it is read.
        self.band_pass_previous = self.band_pass_older = 0.0

    def update(self, difference: float, filtered_index: int) -> None:
        previous, older = self.band_pass_previous, self.band_pass_older
        band_pass = self.gain * difference + self.feedback * previous - self.alpha * older
        self.band_pass_previous, self.band_pass_older = band_pass, previous
        self.band_pass_history[filtered_index % len(self.band_pass_history)] = band_pass

    def value(self) -> float:
        lower = min(self.band_pass_history)
        upper = max(self.band_pass_history)
        spread = upper - lower
        if spread <= 1e-12:
            # The NinjaTrader BPF uses the previous raw filter value here.
            return self.band_pass_older
        return min(1.0, max(0.0, (self.band_pass_previous - lower) / spread))


class SwamiSwingWave(Indicator):
    """Stream swing positions across an inclusive bank of cycle periods."""

    def __init__(self, params: SwamiSwingWaveParams | None = None) -> None:
        params = default_params() if params is None else params
        minimum, maximum, delta = params.min_period, params.max_period, params.delta
        if type(minimum) is not int or type(maximum) is not int or not 3 <= minimum <= maximum:
            raise ValueError("require integer periods max_period >= min_period >= 3")
        if maximum > sys.maxsize - 2:
            raise ValueError("SWASW history is too large")
        if isinstance(delta, bool) or not isinstance(delta, (int, float)) or not 0.0 < delta < minimum / 8.0:
            raise ValueError("delta must satisfy 0 < delta < min_period/8")

        self._bar_func = bar_component_value(
            DEFAULT_BAR_COMPONENT if params.bar_component is None else BarComponent(params.bar_component),
        )
        self._quote_func = quote_component_value(
            DEFAULT_QUOTE_COMPONENT if params.quote_component is None else QuoteComponent(params.quote_component),
        )
        self._trade_func = trade_component_value(
            DEFAULT_TRADE_COMPONENT if params.trade_component is None else TradeComponent(params.trade_component),
        )
        self._params = params
        self._mnemonic = swami_swing_wave_mnemonic(params)
        self._periods = [_PeriodState(period, delta) for period in range(minimum, maximum + 1)]
        self.reset()

    @property
    def parameters(self) -> SwamiSwingWaveParams:
        """Return the configuration."""
        return self._params

    @property
    def warmup_bars(self) -> int:
        """Return the number of accepted samples before the first full column."""
        return self._params.max_period + 1

    @property
    def samples_seen(self) -> int:
        """Return the number of accepted samples since reset."""
        return self._count

    def is_primed(self) -> bool:
        return self._count > self.warmup_bars

    def reset(self) -> None:
        """Restore the input history and recursive seeds."""
        self._count = 0
        self._price_previous = self._price_older = 0.0
        for period in self._periods:
            period.reset()

    def metadata(self) -> Metadata:
        description = f"Swami Swing Wave (SWASW) {self._mnemonic}"
        return build_metadata(Identifier.SWAMI_SWING_WAVE, self._mnemonic, description,
                              [OutputText(self._mnemonic, description)])

    def update(self, sample: float, time: datetime | None = None) -> Heatmap:
        """Consume one sample and return an independently owned heatmap column."""
        price = float(sample)
        if math.isinf(price):
            raise ValueError("price must be finite or NaN")
        minimum, maximum = float(self._params.min_period), float(self._params.max_period)
        if math.isnan(price):
            return Heatmap.empty(time, minimum, maximum, 1.0)

        filtered_index = self._count - 2
        if filtered_index >= 0:
            difference = price - self._price_older
            for period in self._periods:
                period.update(difference, filtered_index)
        self._price_older, self._price_previous = self._price_previous, price
        self._count += 1
        if not self.is_primed():
            return Heatmap.empty(time, minimum, maximum, 1.0)
        values = [period.value() for period in self._periods]
        return Heatmap(time, minimum, maximum, 1.0, min(values), max(values), values)

    def update_scalar(self, sample: Scalar) -> Output:
        return [self.update(sample.value, sample.time)]

    def update_bar(self, sample: Bar) -> Output:
        return [self.update(self._bar_func(sample), sample.time)]

    def update_quote(self, sample: Quote) -> Output:
        return [self.update(self._quote_func(sample), sample.time)]

    def update_trade(self, sample: Trade) -> Output:
        return [self.update(self._trade_func(sample), sample.time)]
