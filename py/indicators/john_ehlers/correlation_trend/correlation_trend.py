"""Ehlers' Correlation Trend (CORT) streaming indicator (TASC May 2020)."""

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
    CorrelationTrendParams,
    correlation_trend_mnemonic,
    default_params,
)


class CorrelationTrendState(NamedTuple):
    """Immutable diagnostic snapshot of committed internal CorrelationTrend state."""

    sum_x: float
    sum_y: float
    sum_xx: float
    sum_xy: float
    sum_yy: float
    numerator: float
    price_variance_term: float
    time_variance_term: float
    correlation: float
    variance_valid: bool


def _empty_state() -> CorrelationTrendState:
    return CorrelationTrendState(
        math.nan,
        math.nan,
        math.nan,
        math.nan,
        math.nan,
        math.nan,
        math.nan,
        math.nan,
        math.nan,
        False,
    )


def _validate_length(length_value: object) -> int:
    if (
        isinstance(length_value, bool)
        or not isinstance(length_value, int)
        or length_value < 1
    ):
        raise ValueError("length must be a positive integer")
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


class CorrelationTrend(Indicator):
    """Ehlers' May 2020 Correlation Trend Indicator (Pearson price-vs-time correlation)."""

    def __init__(
        self,
        params: Optional[CorrelationTrendParams] = None,
    ) -> None:
        source = default_params() if params is None else params
        if not isinstance(source, CorrelationTrendParams):
            raise ValueError("params must be CorrelationTrendParams or None")

        length = _validate_length(source.length)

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

        self._parameters = CorrelationTrendParams(
            length=length,
            bar_component=source.bar_component,
            quote_component=source.quote_component,
            trade_component=source.trade_component,
        )
        self._length: int = length

        mnemonic = correlation_trend_mnemonic(self._parameters)
        description = f"Correlation trend {mnemonic}"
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

        self._prices: list[float] = [0.0] * length
        self._price_count: int = 0
        self._next_slot: int = 0
        self._samples_seen: int = 0
        self._primed: bool = False
        self._stored_correlation: float = 0.0
        self._current_value: float = math.nan
        self._state: CorrelationTrendState = _empty_state()

    @staticmethod
    def create(
        params: Optional[CorrelationTrendParams] = None,
    ) -> CorrelationTrend:
        """Create a validated CorrelationTrend instance from `params`."""
        return CorrelationTrend(params)

    @staticmethod
    def create_default() -> CorrelationTrend:
        """Create a CorrelationTrend instance with Ehlers' May 2020 defaults (`length=20`)."""
        return CorrelationTrend(default_params())

    def reset(self) -> None:
        """Clear observed price history and restore initial zero stored correlation."""
        for slot in range(self._length):
            self._prices[slot] = 0.0
        self._price_count = 0
        self._next_slot = 0
        self._samples_seen = 0
        self._primed = False
        self._stored_correlation = 0.0
        self._current_value = math.nan
        self._state = _empty_state()

    @property
    def parameters(self) -> CorrelationTrendParams:
        return CorrelationTrendParams(
            length=self._parameters.length,
            bar_component=self._parameters.bar_component,
            quote_component=self._parameters.quote_component,
            trade_component=self._parameters.trade_component,
        )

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
    def warmup_bars(self) -> int:
        return self._length - 1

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
    def state(self) -> CorrelationTrendState:
        return self._state

    def is_primed(self) -> bool:
        return self._primed

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.CORRELATION_TREND,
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
        """Consume one scalar sample and return the Correlation Trend value."""
        price = _validate_sample(sample)
        if math.isnan(price):
            return math.nan

        length = self._length
        write_slot = self._next_slot
        new_count = self._price_count + 1 if self._price_count < length else length
        new_next = (write_slot + 1) % length

        if new_count < length:
            self._prices[write_slot] = price
            self._price_count = new_count
            self._next_slot = new_next
            self._samples_seen += 1
            self._primed = False
            self._current_value = math.nan
            return math.nan

        sum_x = 0.0
        sum_y = 0.0
        sum_xx = 0.0
        sum_xy = 0.0
        sum_yy = 0.0
        for lag in range(length):
            sample_x = (
                price
                if lag == 0
                else self._prices[(write_slot + length - lag) % length]
            )
            sample_y = -float(lag)
            sum_x = sum_x + sample_x
            sum_y = sum_y + sample_y
            sum_xx = sum_xx + sample_x * sample_x
            sum_xy = sum_xy + sample_x * sample_y
            sum_yy = sum_yy + sample_y * sample_y

        price_variance = length * sum_xx - sum_x * sum_x
        time_variance = length * sum_yy - sum_y * sum_y
        numerator = length * sum_xy - sum_x * sum_y
        if not all(
            math.isfinite(term)
            for term in (
                sum_x,
                sum_y,
                sum_xx,
                sum_xy,
                sum_yy,
                price_variance,
                time_variance,
                numerator,
            )
        ):
            raise ValueError("correlation sums and variance terms must remain finite")

        correlation = self._stored_correlation
        variance_valid = price_variance > 0.0 and time_variance > 0.0
        if variance_valid:
            product = price_variance * time_variance
            if not math.isfinite(product) or product <= 0.0:
                raise ValueError(
                    "positive variance product must be finite and resolvable"
                )
            correlation = numerator / math.sqrt(product)
            if not math.isfinite(correlation):
                raise ValueError("normalized correlation must remain finite")

        self._prices[write_slot] = price
        self._price_count = new_count
        self._next_slot = new_next
        self._samples_seen += 1
        self._primed = True
        self._stored_correlation = correlation
        self._current_value = correlation
        self._state = CorrelationTrendState(
            sum_x=sum_x,
            sum_y=sum_y,
            sum_xx=sum_xx,
            sum_xy=sum_xy,
            sum_yy=sum_yy,
            numerator=numerator,
            price_variance_term=price_variance,
            time_variance_term=time_variance,
            correlation=correlation,
            variance_valid=variance_valid,
        )
        return correlation

    def update_scalar(self, sample: Scalar) -> Output:
        return self._line.update_scalar(sample)

    def update_bar(self, sample: Bar) -> Output:
        return self._line.update_bar(sample)

    def update_quote(self, sample: Quote) -> Output:
        return self._line.update_quote(sample)

    def update_trade(self, sample: Trade) -> Output:
        return self._line.update_trade(sample)
