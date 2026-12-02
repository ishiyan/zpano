"""Ehlers' Moving Average Difference-Hann (MADH) indicator, TASC November 2021."""

from __future__ import annotations

import math
from typing import NamedTuple, Optional

from ....entities.bar import Bar
from ....entities.bar_component import (
    BarComponent,
    DEFAULT_BAR_COMPONENT,
    bar_component_value,
)
from ....entities.quote import Quote
from ....entities.quote_component import (
    DEFAULT_QUOTE_COMPONENT,
    QuoteComponent,
    quote_component_value,
)
from ....entities.scalar import Scalar
from ....entities.trade import Trade
from ....entities.trade_component import (
    DEFAULT_TRADE_COMPONENT,
    TradeComponent,
    trade_component_value,
)
from ...core.build_metadata import OutputText, build_metadata
from ...core.identifier import Identifier
from ...core.indicator import Indicator
from ...core.line_indicator import LineIndicator
from ...core.metadata import Metadata
from ...core.output import Output
from .params import (
    MovingAverageDifferenceHannParams,
    default_params,
    moving_average_difference_hann_mnemonic,
)

_MAX_WINDOW_LENGTH = 1_000_000
_DEGREES_TO_RADIANS = math.pi / 180.0


class MovingAverageDifferenceHannState(NamedTuple):
    """Immutable diagnostic snapshot of committed internal MADH state."""

    short_filter: float
    long_filter: float
    difference: float
    madh: float


def _empty_state() -> MovingAverageDifferenceHannState:
    return MovingAverageDifferenceHannState(math.nan, math.nan, math.nan, 0.0)


def _validate_short_length(length_value: object) -> int:
    if (
        isinstance(length_value, bool)
        or not isinstance(length_value, int)
        or length_value < 1
        or length_value > _MAX_WINDOW_LENGTH
    ):
        raise ValueError("short_length must be a positive integer")
    return length_value


def _validate_dominant_cycle(cycle_value: object) -> float:
    if isinstance(cycle_value, bool) or not isinstance(cycle_value, (int, float)):
        raise ValueError("dominant_cycle must be a finite real number >= 1.0")
    cycle_float = float(cycle_value)
    if not math.isfinite(cycle_float) or cycle_float < 1.0:
        raise ValueError("dominant_cycle must be finite and at least 1.0")
    return cycle_float


def _validate_sample(sample_value: object) -> float:
    if isinstance(sample_value, bool) or not isinstance(sample_value, (int, float)):
        raise ValueError("sample must be a real number; NaN may mark missing data")
    try:
        price = float(sample_value)
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError("sample must be finite or NaN") from error
    if math.isinf(price):
        raise ValueError("sample must be finite or NaN")
    return price


def _build_hann_kernel(window_length: int) -> tuple[list[float], float]:
    """Precompute 1-based interior Hann weights and their sequential sum."""
    weights: list[float] = []
    coefficient = 0.0
    denominator = float(window_length + 1)
    for count in range(1, window_length + 1):
        angle_radians = (360.0 * float(count) / denominator) * _DEGREES_TO_RADIANS
        weight = 1.0 - math.cos(angle_radians)
        weights.append(weight)
        coefficient = coefficient + weight
    return weights, coefficient


class MovingAverageDifferenceHann(Indicator):
    """Ehlers' Moving Average Difference-Hann (MADH) percentage Hann FIR spread oscillator."""

    def __init__(
        self, params: Optional[MovingAverageDifferenceHannParams] = None
    ) -> None:
        source = default_params() if params is None else params
        if not isinstance(source, MovingAverageDifferenceHannParams):
            raise ValueError("params must be MovingAverageDifferenceHannParams or None")

        short_length = _validate_short_length(source.short_length)
        dominant_cycle = _validate_dominant_cycle(source.dominant_cycle)

        combined_length = float(short_length) + dominant_cycle / 2.0
        if not math.isfinite(combined_length) or combined_length > float(_MAX_WINDOW_LENGTH):
            raise ValueError("derived long length must be finite and within bounds")
        long_length = math.trunc(combined_length)

        if source.bar_component is not None and (
            isinstance(source.bar_component, bool)
            or not isinstance(source.bar_component, BarComponent)
        ):
            raise ValueError("bar_component must be a BarComponent or None")
        if source.quote_component is not None and (
            isinstance(source.quote_component, bool)
            or not isinstance(source.quote_component, QuoteComponent)
        ):
            raise ValueError("quote_component must be a QuoteComponent or None")
        if source.trade_component is not None and (
            isinstance(source.trade_component, bool)
            or not isinstance(source.trade_component, TradeComponent)
        ):
            raise ValueError("trade_component must be a TradeComponent or None")

        bar_comp = (
            source.bar_component
            if source.bar_component is not None
            else DEFAULT_BAR_COMPONENT
        )
        quote_comp = (
            source.quote_component
            if source.quote_component is not None
            else DEFAULT_QUOTE_COMPONENT
        )
        trade_comp = (
            source.trade_component
            if source.trade_component is not None
            else DEFAULT_TRADE_COMPONENT
        )

        self._parameters = MovingAverageDifferenceHannParams(
            short_length=short_length,
            dominant_cycle=dominant_cycle,
            bar_component=source.bar_component,
            quote_component=source.quote_component,
            trade_component=source.trade_component,
        )
        self._short_length: int = short_length
        self._dominant_cycle: float = dominant_cycle
        self._long_length: int = long_length
        self._short_weights, self._short_coefficient = _build_hann_kernel(short_length)
        self._long_weights, self._long_coefficient = _build_hann_kernel(long_length)

        mnemonic = moving_average_difference_hann_mnemonic(self._parameters)
        description = f"Moving Average Difference Hann {mnemonic}"
        bar_func = bar_component_value(bar_comp)
        quote_func = quote_component_value(quote_comp)
        trade_func = trade_component_value(trade_comp)
        self._line = LineIndicator(
            mnemonic,
            description,
            bar_func,
            quote_func,
            trade_func,
            self.update,
        )

        self._prices: list[float] = [0.0] * self._long_length
        self._price_count: int = 0
        self._next_index: int = 0
        self._samples_seen: int = 0
        self._primed: bool = False
        self._persisted_madh: float = 0.0
        self._current_value: float = math.nan
        self._state: MovingAverageDifferenceHannState = _empty_state()

    @staticmethod
    def create(
        params: Optional[MovingAverageDifferenceHannParams] = None,
    ) -> MovingAverageDifferenceHann:
        """Create a validated MovingAverageDifferenceHann instance from `params`."""
        return MovingAverageDifferenceHann(params)

    @staticmethod
    def create_default() -> MovingAverageDifferenceHann:
        """Create a MovingAverageDifferenceHann instance with default parameters."""
        return MovingAverageDifferenceHann(default_params())

    @staticmethod
    def _kernel(window_length: int) -> tuple[list[float], float]:
        """Expose interior Hann kernel computation for analytical verification."""
        return _build_hann_kernel(window_length)

    def reset(self) -> None:
        """Clear streaming state while preserving configuration and initial MADH(0)."""
        for index in range(self._long_length):
            self._prices[index] = 0.0
        self._price_count = 0
        self._next_index = 0
        self._samples_seen = 0
        self._primed = False
        self._persisted_madh = 0.0
        self._current_value = math.nan
        self._state = _empty_state()

    @property
    def parameters(self) -> MovingAverageDifferenceHannParams:
        """Configured parameter snapshot."""
        return MovingAverageDifferenceHannParams(
            short_length=self._parameters.short_length,
            dominant_cycle=self._parameters.dominant_cycle,
            bar_component=self._parameters.bar_component,
            quote_component=self._parameters.quote_component,
            trade_component=self._parameters.trade_component,
        )

    @property
    def short_length(self) -> int:
        """Configured short Hann window length in bars."""
        return self._short_length

    @property
    def dominant_cycle(self) -> float:
        """Configured design dominant cycle period in bars."""
        return self._dominant_cycle

    @property
    def long_length(self) -> int:
        """Derived long Hann window length `trunc(short_length + dominant_cycle / 2.0)`."""
        return self._long_length

    @property
    def warmup_bars(self) -> int:
        """Number of leading unprimed observations (`long_length - 1`)."""
        return self._long_length - 1

    @property
    def samples_seen(self) -> int:
        """Count of accepted finite observations processed so far."""
        return self._samples_seen

    @property
    def value(self) -> float:
        """Latest published MADH value (or NaN before priming)."""
        return self._current_value

    @property
    def short_filter(self) -> float:
        """Latest complete normalized short Hann filter value (or NaN before `short_length` samples)."""
        return self._state.short_filter

    @property
    def long_filter(self) -> float:
        """Latest complete normalized long Hann filter value (or NaN before `long_length` samples)."""
        return self._state.long_filter

    @property
    def difference(self) -> float:
        """Latest unscaled difference `short_filter - long_filter` (or NaN before priming)."""
        return self._state.difference

    @property
    def state(self) -> MovingAverageDifferenceHannState:
        """Immutable diagnostic snapshot of committed internal MADH state."""
        return self._state

    def is_primed(self) -> bool:
        """Whether the full derived long Hann window has been accumulated."""
        return self._primed

    def metadata(self) -> Metadata:
        """Describe the indicator and its single scalar output."""
        return build_metadata(
            Identifier.MOVING_AVERAGE_DIFFERENCE_HANN,
            self._line.mnemonic,
            self._line.description,
            [
                OutputText(
                    mnemonic=self._line.mnemonic,
                    description=self._line.description,
                )
            ],
        )

    def _compute_filter(
        self,
        newest_price: float,
        new_count: int,
        write_index: int,
        weights: list[float],
        coefficient: float,
    ) -> float:
        window_length = len(weights)
        if new_count < window_length:
            return math.nan
        total = 0.0 + weights[0] * newest_price
        capacity = self._long_length
        for lag in range(1, window_length):
            ring_index = (write_index + capacity - lag) % capacity
            total = total + weights[lag] * self._prices[ring_index]
        if not math.isfinite(total):
            raise ValueError("weighted filter sum must be finite")
        normalized = total / coefficient if coefficient != 0.0 else total
        if not math.isfinite(normalized):
            raise ValueError("normalized filter value must be finite")
        return normalized

    def update(self, sample: float) -> float:
        """Consume one scalar sample and return the percentage MADH value."""
        price = _validate_sample(sample)
        if math.isnan(price):
            return math.nan

        capacity = self._long_length
        write_index = self._next_index
        new_count = self._price_count + 1 if self._price_count < capacity else capacity
        new_next = (write_index + 1) % capacity
        now_primed = new_count == capacity

        short_filter = self._compute_filter(
            price, new_count, write_index, self._short_weights, self._short_coefficient
        )
        long_filter = self._compute_filter(
            price, new_count, write_index, self._long_weights, self._long_coefficient
        )

        difference = math.nan
        next_madh = self._persisted_madh
        published = math.nan
        if now_primed:
            difference = short_filter - long_filter
            if not math.isfinite(difference):
                raise ValueError("MADH difference must be finite")
            if long_filter != 0.0:
                candidate = 100.0 * difference / long_filter
                if not math.isfinite(candidate):
                    raise ValueError("MADH output must be finite")
                next_madh = candidate
            published = next_madh

        self._prices[write_index] = price
        self._price_count = new_count
        self._next_index = new_next
        self._samples_seen += 1
        self._primed = now_primed
        self._persisted_madh = next_madh
        self._current_value = published
        self._state = MovingAverageDifferenceHannState(
            short_filter=short_filter,
            long_filter=long_filter,
            difference=difference,
            madh=next_madh,
        )
        return published

    def update_scalar(self, sample: Scalar) -> Output:
        return self._line.update_scalar(sample)

    def update_bar(self, sample: Bar) -> Output:
        return self._line.update_bar(sample)

    def update_quote(self, sample: Quote) -> Output:
        return self._line.update_quote(sample)

    def update_trade(self, sample: Trade) -> Output:
        return self._line.update_trade(sample)
