"""Ehlers' Reflex (REFL) indicator, TASC February 2020."""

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
from .params import ReflexParams, default_params, reflex_mnemonic

PI: float = math.pi
SQRT_TWO: float = math.sqrt(2.0)


class ReflexState(NamedTuple):
    """Immutable diagnostic snapshot of committed internal Reflex state."""

    filtered: float
    slope: float
    raw_average: float
    mean_square: float
    reflex: float


def _empty_state() -> ReflexState:
    return ReflexState(math.nan, math.nan, math.nan, 0.0, math.nan)


def _validate_length(length_value: object) -> tuple[int, float, float, float, float]:
    if isinstance(length_value, bool) or not isinstance(length_value, int) or length_value < 1:
        raise ValueError("length must be a positive integer")
    try:
        smoothing_period = 0.5 * float(length_value)
    except OverflowError as error:
        raise ValueError("length must produce numerically resolvable stable smoother coefficients") from error
    angle = SQRT_TWO * PI / smoothing_period
    a1 = math.exp(-angle)
    b1 = 2.0 * a1 * math.cos(angle)
    c2 = b1
    c3 = -a1 * a1
    c1 = 1.0 - c2 - c3
    if not (
        0.0 < a1 < 1.0
        and c1 > 0.0
        and math.isfinite(c1)
        and math.isfinite(c2)
        and math.isfinite(c3)
    ):
        raise ValueError("length must produce numerically resolvable stable smoother coefficients")
    return (length_value, a1, c1, c2, c3)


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


class Reflex(Indicator):
    """Ehlers' Reflex (REFL) chord-detrended, RMS-normalized oscillator."""

    def __init__(self, params: Optional[ReflexParams] = None) -> None:
        source = default_params() if params is None else params
        if not isinstance(source, ReflexParams):
            raise ValueError("params must be ReflexParams or None")

        length, a1, c1, c2, c3 = _validate_length(source.length)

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

        self._parameters = ReflexParams(
            length=length,
            bar_component=source.bar_component,
            quote_component=source.quote_component,
            trade_component=source.trade_component,
        )
        self._length: int = length
        self._a1: float = a1
        self._c1: float = c1
        self._c2: float = c2
        self._c3: float = c3

        mnemonic = reflex_mnemonic(self._parameters)
        description = f"Reflex {mnemonic}"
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

        self._filter_ring: list[float] = [0.0] * length
        self._filter_head: int = 0
        self._filter_count: int = 0
        self._primed: bool = False
        self._samples_seen: int = 0
        self._previous_price: float = 0.0
        self._filt1: float = 0.0
        self._filt2: float = 0.0
        self._mean_square: float = 0.0
        self._last_output: float = 0.0
        self._current_value: float = math.nan
        self._state: ReflexState = _empty_state()
        self.reset()

    @staticmethod
    def create(params: Optional[ReflexParams] = None) -> Reflex:
        """Construct an instance from validated parameters."""
        return Reflex(params)

    @staticmethod
    def create_default() -> Reflex:
        """Construct an instance using Ehlers' February 2020 defaults (length=20)."""
        return Reflex(default_params())

    def reset(self) -> None:
        """Clear observed history and restore zero recursive source states."""
        for index in range(self._length):
            self._filter_ring[index] = 0.0
        self._filter_head = 0
        self._filter_count = 0
        self._primed = False
        self._samples_seen = 0
        self._previous_price = 0.0
        self._filt1 = 0.0
        self._filt2 = 0.0
        self._mean_square = 0.0
        self._last_output = 0.0
        self._current_value = math.nan
        self._state = _empty_state()

    @property
    def parameters(self) -> ReflexParams:
        return self._parameters

    @property
    def mnemonic(self) -> str:
        return self._line.mnemonic

    @property
    def description(self) -> str:
        return self._line.description

    @property
    def length(self) -> int:
        return self._length

    @property
    def smoothing_period(self) -> float:
        return 0.5 * self._length

    @property
    def warmup_bars(self) -> int:
        return self._length + 1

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
    def state(self) -> ReflexState:
        return self._state

    def is_primed(self) -> bool:
        return self._primed

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.REFLEX,
            self._line.mnemonic,
            self._line.description,
            [
                OutputText(
                    mnemonic=self._line.mnemonic,
                    description=self._line.description,
                )
            ],
        )

    def update(self, sample: float) -> float:
        """Consume one scalar sample and return the published Reflex value."""
        price = _validate_sample(sample)
        if math.isnan(price):
            return math.nan

        if self._samples_seen == 0:
            self._previous_price = price
            self._samples_seen = 1
            self._current_value = math.nan
            return math.nan

        price_pair = price + self._previous_price
        filtered = (
            self._c1 * price_pair / 2.0
            + self._c2 * self._filt1
            + self._c3 * self._filt2
        )
        if not math.isfinite(price_pair) or not math.isfinite(filtered):
            raise ValueError("SuperSmoother arithmetic must remain finite")

        length = self._length
        slope = math.nan
        raw_average = math.nan
        mean_square = self._mean_square
        published_value = math.nan
        stored_output = self._last_output
        now_primed = self._primed

        if self._filter_count == length:
            oldest_index = (self._filter_head + 1) % length
            slope = (self._filter_ring[oldest_index] - filtered) / length
            total = 0.0
            cursor = self._filter_head
            for count in range(1, length + 1):
                lag_filtered = self._filter_ring[cursor]
                total = total + (filtered + count * slope) - lag_filtered
                cursor = length - 1 if cursor == 0 else cursor - 1
            raw_average = total / length
            mean_square = 0.04 * raw_average * raw_average + 0.96 * self._mean_square
            if not (
                math.isfinite(slope)
                and math.isfinite(raw_average)
                and math.isfinite(mean_square)
            ):
                raise ValueError("distance sum and mean square must remain finite")
            if mean_square != 0.0:
                stored_output = raw_average / math.sqrt(mean_square)
            published_value = stored_output
            if not math.isfinite(published_value):
                raise ValueError("normalized output must remain finite")
            now_primed = True

        next_head = 0 if self._filter_count == 0 else (self._filter_head + 1) % length
        next_count = (
            self._filter_count + 1 if self._filter_count < length else length
        )
        self._filter_ring[next_head] = filtered
        self._filter_head = next_head
        self._filter_count = next_count
        self._primed = now_primed
        self._previous_price = price
        self._samples_seen += 1
        self._filt2 = self._filt1
        self._filt1 = filtered
        self._mean_square = mean_square
        self._last_output = stored_output
        self._current_value = published_value
        self._state = ReflexState(
            filtered,
            slope,
            raw_average,
            mean_square,
            published_value,
        )
        return published_value

    def update_scalar(self, sample: Scalar) -> Output:
        return self._line.update_scalar(sample)

    def update_bar(self, sample: Bar) -> Output:
        return self._line.update_bar(sample)

    def update_quote(self, sample: Quote) -> Output:
        return self._line.update_quote(sample)

    def update_trade(self, sample: Trade) -> Output:
        return self._line.update_trade(sample)
