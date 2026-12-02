"""Ehlers' Moving Average Difference (MAD) indicator, TASC October 2021."""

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
    MovingAverageDifferenceParams,
    default_params,
    moving_average_difference_mnemonic,
)


class MovingAverageDifferenceState(NamedTuple):
    """Immutable diagnostic snapshot of committed internal MAD state."""

    short_average: float
    long_average: float
    difference: float
    mad: float


def _empty_state() -> MovingAverageDifferenceState:
    return MovingAverageDifferenceState(math.nan, math.nan, math.nan, math.nan)


def _validate_length(length_value: object, field_name: str) -> int:
    if (
        isinstance(length_value, bool)
        or not isinstance(length_value, int)
        or length_value < 1
    ):
        raise ValueError(f"{field_name} must be a positive integer")
    return length_value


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


class MovingAverageDifference(Indicator):
    """Ehlers' Moving Average Difference (MAD) percentage SMA spread oscillator."""

    def __init__(self, params: Optional[MovingAverageDifferenceParams] = None) -> None:
        source = default_params() if params is None else params
        if not isinstance(source, MovingAverageDifferenceParams):
            raise ValueError("params must be MovingAverageDifferenceParams or None")

        short_length = _validate_length(source.short_length, "short_length")
        long_length = _validate_length(source.long_length, "long_length")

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

        self._parameters = MovingAverageDifferenceParams(
            short_length=short_length,
            long_length=long_length,
            bar_component=source.bar_component,
            quote_component=source.quote_component,
            trade_component=source.trade_component,
        )
        self._short_length: int = short_length
        self._long_length: int = long_length
        self._capacity: int = max(short_length, long_length)

        mnemonic = moving_average_difference_mnemonic(self._parameters)
        description = f"Moving Average Difference {mnemonic}"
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

        self._prices: list[float] = [0.0] * self._capacity
        self._price_count: int = 0
        self._next_index: int = 0
        self._samples_seen: int = 0
        self._primed: bool = False
        self._current_value: float = math.nan
        self._state: MovingAverageDifferenceState = _empty_state()

    @staticmethod
    def create(
        params: Optional[MovingAverageDifferenceParams] = None,
    ) -> MovingAverageDifference:
        """Create a validated MovingAverageDifference instance from `params`."""
        return MovingAverageDifference(params)

    @staticmethod
    def create_default() -> MovingAverageDifference:
        """Create a MovingAverageDifference instance with default parameters."""
        return MovingAverageDifference(default_params())

    def reset(self) -> None:
        """Clear streaming state while preserving configuration."""
        for index in range(self._capacity):
            self._prices[index] = 0.0
        self._price_count = 0
        self._next_index = 0
        self._samples_seen = 0
        self._primed = False
        self._current_value = math.nan
        self._state = _empty_state()

    @property
    def parameters(self) -> MovingAverageDifferenceParams:
        return self._parameters

    @property
    def short_length(self) -> int:
        return self._short_length

    @property
    def long_length(self) -> int:
        return self._long_length

    @property
    def warmup_bars(self) -> int:
        return self._capacity - 1

    @property
    def samples_seen(self) -> int:
        return self._samples_seen

    @property
    def value(self) -> float:
        return self._current_value

    @property
    def output(self) -> float:
        return self._current_value

    @property
    def short_average(self) -> float:
        return self._state.short_average

    @property
    def long_average(self) -> float:
        return self._state.long_average

    @property
    def difference(self) -> float:
        return self._state.difference

    @property
    def state(self) -> MovingAverageDifferenceState:
        return self._state

    def is_primed(self) -> bool:
        return self._primed

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.MOVING_AVERAGE_DIFFERENCE,
            self._line.mnemonic,
            self._line.description,
            [
                OutputText(
                    mnemonic=self._line.mnemonic,
                    description=self._line.description,
                )
            ],
        )

    def _compute_average(
        self,
        newest_price: float,
        new_count: int,
        write_index: int,
        window_length: int,
    ) -> float:
        if new_count < window_length:
            return math.nan
        sum = 0.0 + newest_price
        capacity = self._capacity
        for lag in range(1, window_length):
            ring_index = (write_index + capacity - lag) % capacity
            sum = sum + self._prices[ring_index]
        if not math.isfinite(sum):
            raise ValueError("SMA sum must be finite")
        return sum / window_length

    def update(self, sample: float) -> float:
        """Consume one scalar sample and return the percentage MAD value."""
        price = _validate_sample(sample)
        if math.isnan(price):
            return math.nan

        capacity = self._capacity
        write_index = self._next_index
        new_count = (
            self._price_count + 1
            if self._price_count < capacity
            else capacity
        )
        new_next = (write_index + 1) % capacity
        now_primed = new_count == capacity

        short_average = self._compute_average(
            price, new_count, write_index, self._short_length
        )
        long_average = self._compute_average(
            price, new_count, write_index, self._long_length
        )

        difference = math.nan
        mad_value = math.nan
        if now_primed:
            difference = short_average - long_average
            if not math.isfinite(difference):
                raise ValueError("MAD difference must be finite")
            if long_average != 0.0:
                mad_value = 100.0 * difference / long_average
                if not math.isfinite(mad_value):
                    raise ValueError("MAD output must be finite")

        self._prices[write_index] = price
        self._price_count = new_count
        self._next_index = new_next
        self._samples_seen += 1
        self._primed = now_primed
        self._current_value = mad_value
        self._state = MovingAverageDifferenceState(
            short_average,
            long_average,
            difference,
            mad_value,
        )
        return mad_value

    def update_scalar(self, sample: Scalar) -> Output:
        return self._line.update_scalar(sample)

    def update_bar(self, sample: Bar) -> Output:
        return self._line.update_bar(sample)

    def update_quote(self, sample: Quote) -> Output:
        return self._line.update_quote(sample)

    def update_trade(self, sample: Trade) -> Output:
        return self._line.update_trade(sample)
