"""Ehlers' Listing 13-1 folded-window correlation heatmap."""

from datetime import datetime
import math
from typing import NamedTuple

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
from ...core.metadata import Metadata
from ...core.output import Output
from ...core.outputs.heatmap import Heatmap
from .._roof_filter import RoofFilter
from .params import SwamiConvolutionParams, default_params, swami_convolution_mnemonic


class SwamiConvolutionResult(NamedTuple):
    """One owned column and its per-period diagnostics in ascending period order."""

    heatmap: Heatmap
    correlation: list[float]
    strength: list[float]
    direction: list[float]


class SwamiConvolution(Indicator):
    """Stream a signed correlation heatmap over an inclusive period range."""

    display_offset_bars = -4  # Optional chart displacement from calculation time.

    def __init__(self, params: SwamiConvolutionParams | None = None) -> None:
        params = default_params() if params is None else params
        minimum, maximum = params.min_period, params.max_period
        if type(minimum) is not int or type(maximum) is not int or not 3 <= minimum <= maximum:
            raise ValueError("require integer periods max_period >= min_period >= 3")
        self._roof = RoofFilter(
            params.longest_cycle_period, params.shortest_cycle_period,
            swami=True, highpass_angle_multiplier=2.0,
        )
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
        self._mnemonic = swami_convolution_mnemonic(params)
        self._history: list[float] = []
        self._correlation = [0.0] * (maximum - minimum + 1)
        self._count = 0

    @property
    def parameters(self) -> SwamiConvolutionParams:
        """Return the configuration."""
        return self._params

    @property
    def warmup_bars(self) -> int:
        """Return the number of accepted samples preceding the first full column."""
        return self._params.max_period + 1

    @property
    def samples_seen(self) -> int:
        """Return the number of accepted samples since reset."""
        return self._count

    def is_primed(self) -> bool:
        """Report whether the full period bank is available."""
        return self._count > self.warmup_bars

    def reset(self) -> None:
        """Restore zero-seeded filter and correlation histories."""
        self._roof.reset()
        self._history.clear()
        self._correlation[:] = [0.0] * len(self._correlation)
        self._count = 0

    def metadata(self) -> Metadata:
        """Describe the SWACON heatmap."""
        description = f"Swami Convolution (SWACON) {self._mnemonic}"
        return build_metadata(Identifier.SWAMI_CONVOLUTION, self._mnemonic, description,
                              [OutputText(self._mnemonic, description)])

    def _update_correlation(self, filtered: float) -> None:
        history = self._history
        history.insert(0, filtered)
        if len(history) > self._params.max_period:
            history.pop()

        minimum = self._params.min_period
        for period in range(minimum, len(history) + 1):
            sum_x = sum_y = sum_xx = sum_xy = sum_yy = 0.0
            for j in range(period):
                x = history[j]
                y = history[period - 1 - j]
                sum_x += x
                sum_y += y
                sum_xx += x * x
                sum_xy += x * y
                sum_yy += y * y
            product = (period * sum_xx - sum_x * sum_x) * (period * sum_yy - sum_y * sum_y)
            # The listing retains the previous correlation for a degenerate window.
            if product > 0.0:
                self._correlation[period - minimum] = (period * sum_xy - sum_x * sum_y) / math.sqrt(product)

    def _empty_result(self, time: datetime | None) -> SwamiConvolutionResult:
        column = Heatmap.empty(time, float(self._params.min_period), float(self._params.max_period), 1.0)
        return SwamiConvolutionResult(column, [], [], [])

    def update(self, sample: float, time: datetime | None = None) -> SwamiConvolutionResult:
        """Consume a sample and return the heatmap and its diagnostics."""
        price = float(sample)
        if math.isnan(price):
            return self._empty_result(time)
        if not math.isfinite(price):
            raise ValueError("price must be finite or NaN")

        highpass = filtered = 0.0
        if self._count >= 2:
            highpass, filtered = self._roof.candidate(price)
            self._update_correlation(filtered)
        self._roof.commit(price, highpass, filtered)
        self._count += 1
        if not self.is_primed():
            return self._empty_result(time)

        minimum, maximum = self._params.min_period, self._params.max_period
        strength, direction, values = [], [], []
        for period, correlation in enumerate(self._correlation, minimum):
            exponential = math.exp(3.0 * correlation)
            magnitude = (1.0 + (exponential - 1.0) / (exponential + 1.0)) / 2.0
            sign = 1.0 if self._history[period // 2] < filtered else -1.0
            strength.append(magnitude)
            direction.append(sign)
            values.append(sign * magnitude)
        heatmap = Heatmap(time, float(minimum), float(maximum), 1.0, min(values), max(values), values)
        return SwamiConvolutionResult(heatmap, self._correlation.copy(), strength, direction)

    def update_scalar(self, sample: Scalar) -> Output:
        return [self.update(sample.value, sample.time).heatmap]

    def update_bar(self, sample: Bar) -> Output:
        return [self.update(self._bar_func(sample), sample.time).heatmap]

    def update_quote(self, sample: Quote) -> Output:
        return [self.update(self._quote_func(sample), sample.time).heatmap]

    def update_trade(self, sample: Trade) -> Output:
        return [self.update(self._trade_func(sample), sample.time).heatmap]
