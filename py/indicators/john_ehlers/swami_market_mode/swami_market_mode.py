"""Ehlers' OmniTrader Swami Market Mode heatmap."""

from datetime import datetime
import math
import sys
from typing import NamedTuple

from ....entities.bar import Bar
from ....entities.bar_component import BarComponent, bar_component_value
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
from .params import SwamiMarketModeParams, default_params, swami_market_mode_mnemonic


class SwamiMarketModeResult(NamedTuple):
    """One owned column and its diagnostics in ascending period order."""

    heatmap: Heatmap
    mean: list[float]
    upper: list[float]
    lower: list[float]


def _window_average(history: list[float], newest: int) -> float:
    """Sum newest to oldest, preserving the reference's rounding order."""
    length = len(history)
    window_sum = 0.0
    for index in range(newest, -1, -1):
        window_sum += history[index]
    for index in range(length - 1, newest, -1):
        window_sum += history[index]
    return window_sum / length


class _PeriodState:
    def __init__(self, period: int, delta: float, peak_average_length: int) -> None:
        beta = math.cos(2.0 * math.pi / period)
        gamma = 1.0 / math.cos(4.0 * math.pi * delta / period)
        alpha = gamma - math.sqrt(gamma * gamma - 1.0)
        if not 0.0 < alpha < 1.0:
            raise ValueError("delta must yield representably stable band-pass poles")
        self.alpha = alpha
        self.gain = 0.5 * (1.0 - alpha)
        self.feedback = beta * (1.0 + alpha)
        self.band_pass_history = [0.0] * (2 * period)
        self.peak_history = [0.0] * peak_average_length
        self.valley_history = [0.0] * peak_average_length
        self.reset()

    def reset(self) -> None:
        # A full window of fresh observations overwrites the histories before publication.
        self.band_pass_previous = self.band_pass_older = 0.0
        self.peak = self.valley = 0.0

    def update(self, difference: float, filtered_index: int, extremum_index: int) -> None:
        previous, older = self.band_pass_previous, self.band_pass_older
        band_pass = self.gain * difference + self.feedback * previous - self.alpha * older
        # Today's value confirms yesterday's strict extremum.
        if previous > band_pass and previous > older:
            self.peak = previous
        if previous < band_pass and previous < older:
            self.valley = previous
        self.band_pass_older, self.band_pass_previous = previous, band_pass
        self.band_pass_history[filtered_index % len(self.band_pass_history)] = band_pass
        self.peak_history[extremum_index] = self.peak
        self.valley_history[extremum_index] = self.valley


class SwamiMarketMode(Indicator):
    """Stream the market regime for each period in an inclusive bank."""

    def __init__(self, params: SwamiMarketModeParams | None = None) -> None:
        params = default_params() if params is None else params
        minimum, maximum = params.min_period, params.max_period
        if type(minimum) is not int or type(maximum) is not int or not 3 <= minimum <= maximum:
            raise ValueError("require integer periods max_period >= min_period >= 3")
        length = params.peak_average_length
        if type(length) is not int or length < 1:
            raise ValueError("peak_average_length must be a positive integer")
        if max(2 * maximum, length) > sys.maxsize - 2:
            raise ValueError("SWAMAM history is too large")
        delta, fraction = params.delta, params.fraction
        if isinstance(delta, bool) or not isinstance(delta, (int, float)) or not 0.0 < delta < minimum / 8.0:
            raise ValueError("delta must satisfy 0 < delta < min_period/8")
        if (isinstance(fraction, bool) or not isinstance(fraction, (int, float))
                or not 0.0 < fraction <= sys.float_info.max):
            raise ValueError("fraction must be finite and positive")

        self._bar_func = bar_component_value(
            BarComponent.MEDIAN if params.bar_component is None else BarComponent(params.bar_component),
        )
        self._quote_func = quote_component_value(
            DEFAULT_QUOTE_COMPONENT if params.quote_component is None else QuoteComponent(params.quote_component),
        )
        self._trade_func = trade_component_value(
            DEFAULT_TRADE_COMPONENT if params.trade_component is None else TradeComponent(params.trade_component),
        )
        self._params = params
        self._mnemonic = swami_market_mode_mnemonic(params)
        self._periods = [_PeriodState(period, delta, length)
                         for period in range(minimum, maximum + 1)]
        self.reset()

    @property
    def parameters(self) -> SwamiMarketModeParams:
        """Return the configuration."""
        return self._params

    @property
    def warmup_bars(self) -> int:
        """Return the number of accepted samples preceding the first full column."""
        return max(2 * self._params.max_period, self._params.peak_average_length) + 1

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
        description = f"Swami Market Mode (SWAMAM) {self._mnemonic}"
        return build_metadata(Identifier.SWAMI_MARKET_MODE, self._mnemonic, description,
                              [OutputText(self._mnemonic, description)])

    def _empty_result(self, time: datetime | None) -> SwamiMarketModeResult:
        column = Heatmap.empty(time, float(self._params.min_period), float(self._params.max_period), 1.0)
        return SwamiMarketModeResult(column, [], [], [])

    def update(self, sample: float, time: datetime | None = None) -> SwamiMarketModeResult:
        """Consume one sample and return the heatmap and its diagnostics."""
        price = float(sample)
        if math.isnan(price):
            return self._empty_result(time)
        if not math.isfinite(price):
            raise ValueError("price must be finite or NaN")

        filtered_index = self._count - 2
        extremum_index = filtered_index % self._params.peak_average_length
        if filtered_index >= 0:
            difference = price - self._price_older
            for period in self._periods:
                period.update(difference, filtered_index, extremum_index)
        self._price_older, self._price_previous = self._price_previous, price
        self._count += 1
        if not self.is_primed():
            return self._empty_result(time)

        values, means, uppers, lowers = [], [], [], []
        fraction = self._params.fraction
        for period in self._periods:
            mean = _window_average(period.band_pass_history, filtered_index % len(period.band_pass_history))
            upper = fraction * _window_average(period.peak_history, extremum_index)
            lower = fraction * _window_average(period.valley_history, extremum_index)
            values.append(1.0 if mean > upper else 0.0 if mean < lower else 0.5)
            means.append(mean)
            uppers.append(upper)
            lowers.append(lower)
        column = Heatmap(time, float(self._params.min_period), float(self._params.max_period),
                         1.0, min(values), max(values), values)
        return SwamiMarketModeResult(column, means, uppers, lowers)

    def update_scalar(self, sample: Scalar) -> Output:
        return [self.update(sample.value, sample.time).heatmap]

    def update_bar(self, sample: Bar) -> Output:
        return [self.update(self._bar_func(sample), sample.time).heatmap]

    def update_quote(self, sample: Quote) -> Output:
        return [self.update(self._quote_func(sample), sample.time).heatmap]

    def update_trade(self, sample: Trade) -> Output:
        return [self.update(self._trade_func(sample), sample.time).heatmap]
