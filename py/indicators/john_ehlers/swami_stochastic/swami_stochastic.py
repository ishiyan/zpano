"""Ehlers' 2012 TradeStation and 2013 book Swami Stochastic variants."""

from collections import deque
from dataclasses import dataclass, replace
from datetime import datetime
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
from ...core.metadata import Metadata
from ...core.output import Output
from ...core.outputs.heatmap import Heatmap
from .._roof_filter import RoofFilter, validate_real
from .params import SwamiStochasticParams, default_params, swami_stochastic_mnemonic


@dataclass(slots=True)
class _Bin:
    numerator: float = 0.0
    denominator: float = 0.0
    ratio: float = 0.0
    value: float = 0.0
    previous_value: float = 0.0


def _require_finite(*values: float) -> None:
    if not all(map(math.isfinite, values)):
        raise ValueError("SWASTO arithmetic overflowed")


class SwamiStochastic(Indicator):
    """Stream a classic or roofed stochastic bank over an inclusive period range."""

    def __init__(self, params: SwamiStochasticParams | None = None) -> None:
        params = default_params() if params is None else params
        if params.variant not in ("classic_2012", "roofed_2013"):
            raise ValueError("unknown SWASTO variant")
        classic = params.variant == "classic_2012"
        minimum = params.min_period
        if minimum is None:
            minimum = 6 if classic else 5
        maximum = params.max_period
        if type(minimum) is not int or type(maximum) is not int or not 2 <= minimum <= maximum:
            raise ValueError("require integer periods max_period >= min_period >= 2")

        range_alpha = validate_real(params.range_alpha, "range_alpha", 0.0)
        output_alpha = validate_real(params.output_alpha, "output_alpha", 0.0)
        if not (0.0 < range_alpha <= 1.0 and 0.0 < output_alpha <= 1.0):
            raise ValueError("range_alpha and output_alpha must be in (0, 1]")
        shortest = validate_real(params.shortest_cycle_period, "shortest_cycle_period", 2.0)
        longest = validate_real(params.longest_cycle_period, "longest_cycle_period", 2.0)
        if classic and (shortest, longest) != (10.0, 48.0):
            raise ValueError("cycle periods do not configure classic_2012")
        if not classic and (range_alpha, output_alpha) != (0.5, 0.2):
            raise ValueError("EMA weights do not configure roofed_2013")

        self._roof = None if classic else RoofFilter(longest, shortest, swami=True)
        self._params = replace(params, min_period=minimum)
        self._minimum, self._maximum = minimum, maximum
        self._bar_func = bar_component_value(
            DEFAULT_BAR_COMPONENT if params.bar_component is None else BarComponent(params.bar_component),
        )
        self._quote_func = quote_component_value(
            DEFAULT_QUOTE_COMPONENT if params.quote_component is None else QuoteComponent(params.quote_component),
        )
        self._trade_func = trade_component_value(
            DEFAULT_TRADE_COMPONENT if params.trade_component is None else TradeComponent(params.trade_component),
        )
        self._mnemonic = swami_stochastic_mnemonic(self._params)
        self._history: deque[float] = deque(maxlen=maximum - 1)
        self.reset()

    @property
    def parameters(self) -> SwamiStochasticParams:
        """Return the resolved configuration."""
        return self._params

    @property
    def warmup_bars(self) -> int:
        """Return the number of accepted samples preceding the first full column."""
        return self._maximum - 1 if self._roof is None else self._maximum + 3

    @property
    def samples_seen(self) -> int:
        """Return the number of accepted samples since reset."""
        return self._count

    def is_primed(self) -> bool:
        """Report whether the whole period bank is available."""
        return self._count > self.warmup_bars

    def reset(self) -> None:
        """Clear sample history and restore the zero-seeded recurrences."""
        self._count = 0
        self._history.clear()
        width = self._maximum - self._minimum + 1
        self._bins = [_Bin() for _ in range(width)]
        self._next_bins = [_Bin() for _ in range(width)]
        if self._roof is not None:
            self._roof.reset()

    def metadata(self) -> Metadata:
        """Describe the SWASTO heatmap output."""
        description = f"Swami Stochastic (SWASTO) {self._mnemonic}"
        return build_metadata(Identifier.SWAMI_STOCHASTIC, self._mnemonic, description,
                              [OutputText(self._mnemonic, description)])

    def _update_classic(self, state: _Bin, next_state: _Bin, distance: float, span: float) -> None:
        range_alpha, output_alpha = self._params.range_alpha, self._params.output_alpha
        numerator = range_alpha * distance + (1.0 - range_alpha) * state.numerator
        denominator = range_alpha * span + (1.0 - range_alpha) * state.denominator
        value = state.value
        if denominator != 0.0:
            value = output_alpha * (numerator / denominator) + (1.0 - output_alpha) * value
        _require_finite(numerator, denominator, value)
        next_state.numerator = numerator
        next_state.denominator = denominator
        next_state.value = value

    def _update_bank(self, current: float, roof: RoofFilter | None) -> None:
        # Extending the window by one observation gives the extrema for the next period.
        high = low = current
        for period, older in enumerate(self._history, 2):
            high = max(high, older)
            low = min(low, older)
            if period < self._minimum:
                continue
            index = period - self._minimum
            state, next_state = self._bins[index], self._next_bins[index]
            distance, span = current - low, high - low
            _require_finite(distance, span)
            if roof is None:
                self._update_classic(state, next_state, distance, span)
            else:
                ratio = distance / span if span != 0.0 else 0.5
                value = roof.smooth(ratio, state.ratio, state.value, state.previous_value)
                _require_finite(value)
                next_state.ratio = ratio
                next_state.previous_value = state.value
                next_state.value = min(1.0, max(0.0, value))
        self._history.appendleft(current)
        self._bins, self._next_bins = self._next_bins, self._bins

    def update(self, sample: float, time: datetime | None = None) -> Heatmap:
        """Consume a scalar sample and return its heatmap column."""
        price = float(sample)
        first, last = float(self._minimum), float(self._maximum)
        if math.isnan(price):
            return Heatmap.empty(time, first, last, 1.0)
        if not math.isfinite(price):
            raise ValueError("price must be finite or NaN")

        roof = self._roof
        if roof is None:
            self._update_bank(price, None)
        elif self._count < 2:
            roof.commit(price, 0.0, 0.0)
        else:
            highpass, filtered = roof.candidate(price)
            self._update_bank(filtered, roof)
            roof.commit(price, highpass, filtered)
        self._count += 1
        if not self.is_primed():
            return Heatmap.empty(time, first, last, 1.0)
        values = [state.value for state in self._bins]
        return Heatmap(time, first, last, 1.0, min(values), max(values), values)

    def update_scalar(self, sample: Scalar) -> Output:
        return [self.update(sample.value, sample.time)]

    def update_bar(self, sample: Bar) -> Output:
        return [self.update(self._bar_func(sample), sample.time)]

    def update_quote(self, sample: Quote) -> Output:
        return [self.update(self._quote_func(sample), sample.time)]

    def update_trade(self, sample: Trade) -> Output:
        return [self.update(self._trade_func(sample), sample.time)]
