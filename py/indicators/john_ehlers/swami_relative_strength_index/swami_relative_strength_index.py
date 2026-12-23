"""Ehlers' 2012 TradeStation and 2013 book Swami RSI variants."""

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
from .params import SwamiRelativeStrengthIndexParams, default_params, swami_relative_strength_index_mnemonic


@dataclass(slots=True)
class _Bin:
    net_change: float = 0.0
    absolute_change: float = 0.0
    ratio: float = 0.0
    value: float = 0.0
    previous_value: float = 0.0


def _require_finite(*values: float) -> None:
    if not all(map(math.isfinite, values)):
        raise ValueError("SWARSI arithmetic overflowed")


class SwamiRelativeStrengthIndex(Indicator):
    """Stream a classic or roofed RSI bank over an inclusive range of periods."""

    def __init__(self, params: SwamiRelativeStrengthIndexParams | None = None) -> None:
        params = default_params() if params is None else params
        if params.variant not in ("classic_2012", "roofed_2013"):
            raise ValueError("unknown SWARSI variant")
        self._classic = params.variant == "classic_2012"
        minimum = params.min_period
        if minimum is None:
            minimum = 12 if self._classic else 5
        maximum = params.max_period
        if type(minimum) is not int or type(maximum) is not int or not 1 <= minimum <= maximum:
            raise ValueError("require integer periods max_period >= min_period >= 1")

        alpha, contrast = params.alpha, params.contrast
        shortest, longest = params.shortest_cycle_period, params.longest_cycle_period
        for number in (alpha, contrast, shortest, longest):
            if isinstance(number, bool) or not isinstance(number, (int, float)) or not math.isfinite(number):
                raise ValueError("SWARSI coefficients must be finite real numbers")
        if not 0.0 < alpha <= 1.0 or contrast < 0.0:
            raise ValueError("require alpha in (0, 1] and contrast >= 0")
        if shortest < 2.0 or longest <= shortest:
            raise ValueError("require longest_cycle_period > shortest_cycle_period >= 2")
        if self._classic:
            if (shortest, longest) != (10.0, 48.0):
                raise ValueError("cycle periods do not configure classic_2012")
        elif (alpha, contrast) != (0.33, 4.0):
            raise ValueError("alpha and contrast do not configure roofed_2013")

        if not self._classic:
            angle = math.sqrt(2.0) * math.pi / longest
            if not 0.0 < angle < math.pi:
                raise ValueError("high-pass angle must be strictly between 0 and pi")
            tangent = math.tan(angle / 2.0)
            highpass_alpha = 2.0 * tangent / (1.0 + tangent)
            self._gain = 1.0 - highpass_alpha / 2.0
            self._pole = 1.0 - highpass_alpha
            angle = math.sqrt(2.0) * math.pi / shortest
            decay = math.exp(-angle)
            self._c2 = 2.0 * decay * math.cos(angle)
            self._c3 = -decay * decay
            self._c1 = 1.0 - self._c2 - self._c3
            if not (abs(self._pole) < 1.0 and 0.0 < decay < 1.0 and self._c1 > 0.0):
                raise ValueError("cycle periods must yield stable roofing coefficients")

        self._params = replace(params, min_period=minimum)
        self._minimum, self._maximum = minimum, maximum
        self._complement = 0.67 if alpha == 0.33 else 1.0 - alpha
        self._bar_func = bar_component_value(
            DEFAULT_BAR_COMPONENT if params.bar_component is None else BarComponent(params.bar_component),
        )
        self._quote_func = quote_component_value(
            DEFAULT_QUOTE_COMPONENT if params.quote_component is None else QuoteComponent(params.quote_component),
        )
        self._trade_func = trade_component_value(
            DEFAULT_TRADE_COMPONENT if params.trade_component is None else TradeComponent(params.trade_component),
        )
        self._mnemonic = swami_relative_strength_index_mnemonic(self._params)
        self._history: deque[float] = deque(maxlen=0 if self._classic else maximum)
        self.reset()

    @property
    def parameters(self) -> SwamiRelativeStrengthIndexParams:
        """Return the resolved configuration."""
        return self._params

    @property
    def warmup_bars(self) -> int:
        """Return the number of accepted samples preceding the first full column."""
        return self._maximum if self._classic else self._maximum + 4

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
        self._price1 = self._price2 = 0.0
        self._highpass1 = self._highpass2 = 0.0
        self._filtered1 = self._filtered2 = 0.0
        self._history.clear()
        width = self._maximum - self._minimum + 1
        self._bins = [_Bin() for _ in range(width)]
        self._next_bins = [_Bin() for _ in range(width)]

    def metadata(self) -> Metadata:
        """Describe the SWARSI heatmap output."""
        description = f"Swami Relative Strength Index (SWARSI) {self._mnemonic}"
        return build_metadata(Identifier.SWAMI_RELATIVE_STRENGTH_INDEX, self._mnemonic, description,
                              [OutputText(self._mnemonic, description)])

    def _update_classic(self, price: float) -> None:
        if self._count == 0:
            return
        difference = price - self._price1
        for index, state in enumerate(self._bins):
            weight = 1.0 / (self._minimum + index)
            net_change = state.net_change + weight * (difference - state.net_change)
            absolute_change = state.absolute_change + weight * (abs(difference) - state.absolute_change)
            ratio = net_change / absolute_change if absolute_change != 0.0 else 0.0
            value = (self._params.alpha * (self._params.contrast * ratio + 1.0) / 2.0
                     + self._complement * state.value)
            _require_finite(net_change, absolute_change, value)
            next_state = self._next_bins[index]
            next_state.net_change = net_change
            next_state.absolute_change = absolute_change
            next_state.value = min(1.0, max(0.0, value))

    def _update_roofed(self, price: float) -> None:
        if self._count < 2:
            return
        highpass = (self._gain * self._gain * (price - 2.0 * self._price1 + self._price2)
                    + 2.0 * self._pole * self._highpass1 - self._pole * self._pole * self._highpass2)
        filtered = (self._c1 * (highpass + self._highpass1) / 2.0
                    + self._c2 * self._filtered1 + self._c3 * self._filtered2)
        _require_finite(highpass, filtered)

        # Each longer window extends the same newest-first sums by one change.
        gains = losses = 0.0
        newer = filtered
        for period, older in enumerate(self._history, 1):
            if newer > older:
                gains += newer - older
            elif newer < older:
                losses += older - newer
            newer = older
            if period >= self._minimum:
                index = period - self._minimum
                state = self._bins[index]
                change_sum = gains + losses
                ratio = gains / change_sum if change_sum != 0.0 else state.ratio
                value = (self._c1 * (ratio + state.ratio) / 2.0
                         + self._c2 * state.value + self._c3 * state.previous_value)
                _require_finite(change_sum, value)
                next_state = self._next_bins[index]
                next_state.ratio = ratio
                next_state.previous_value = state.value
                next_state.value = min(1.0, max(0.0, value))

        self._history.appendleft(filtered)
        self._highpass2, self._highpass1 = self._highpass1, highpass
        self._filtered2, self._filtered1 = self._filtered1, filtered

    def update(self, sample: float, time: datetime | None = None) -> Heatmap:
        """Consume one sample and return its heatmap column."""
        price = float(sample)
        first, last = float(self._minimum), float(self._maximum)
        if math.isnan(price):
            return Heatmap.empty(time, first, last, 1.0)
        if not math.isfinite(price):
            raise ValueError("price must be finite or NaN")
        if self._classic:
            self._update_classic(price)
        else:
            self._update_roofed(price)
        self._bins, self._next_bins = self._next_bins, self._bins
        self._price2, self._price1 = self._price1, price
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
