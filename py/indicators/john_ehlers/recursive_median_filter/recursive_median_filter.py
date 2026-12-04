"""Ehlers' Recursive Median Filter (RMF) streaming indicator (TASC March 2018)."""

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
    RecursiveMedianFilterParams,
    default_params,
    recursive_median_filter_mnemonic,
)

PI: float = math.pi
MEDIAN_LENGTH: int = 5
WARMUP_BARS: int = MEDIAN_LENGTH - 1
MIN_LOWPASS_PERIOD: float = 4.0


class RecursiveMedianFilterState(NamedTuple):
    """Immutable diagnostic snapshot of committed Recursive Median Filter state."""

    accepted_samples: int
    window_count: int
    recursive_median: float


def _validate_lowpass_period(candidate: object) -> float:
    if isinstance(candidate, bool) or not isinstance(candidate, (int, float)):
        raise ValueError(
            "lowpass_period must be a finite real number strictly greater than 4"
        )
    period = float(candidate)
    if not math.isfinite(period) or period <= MIN_LOWPASS_PERIOD:
        raise ValueError(
            "lowpass_period must be a finite real number strictly greater than 4"
        )
    return period


def _validate_sample(candidate: object) -> float:
    if isinstance(candidate, bool) or not isinstance(candidate, (int, float)):
        raise ValueError("sample must be a finite real number or NaN")
    price = float(candidate)
    if math.isinf(price):
        raise ValueError("sample must be finite or NaN (missing sample)")
    return price


class RecursiveMedianFilter(Indicator):
    """Ehlers' March 2018 Recursive Median Filter (RMF) indicator."""

    def __init__(
        self, params: Optional[RecursiveMedianFilterParams] = None
    ) -> None:
        source = default_params() if params is None else params
        if not isinstance(source, RecursiveMedianFilterParams):
            raise ValueError(
                "params must be a RecursiveMedianFilterParams instance or None"
            )

        lowpass_period = _validate_lowpass_period(source.lowpass_period)

        if source.bar_component is not None and not isinstance(
            source.bar_component, BarComponent
        ):
            raise ValueError("bar_component must be a BarComponent or None")
        if source.quote_component is not None and not isinstance(
            source.quote_component, QuoteComponent
        ):
            raise ValueError("quote_component must be a QuoteComponent or None")
        if source.trade_component is not None and not isinstance(
            source.trade_component, TradeComponent
        ):
            raise ValueError("trade_component must be a TradeComponent or None")

        angle = 2.0 * PI / lowpass_period
        cosine = math.cos(angle)
        alpha = (cosine + math.sin(angle) - 1.0) / cosine
        if not math.isfinite(alpha) or not (0.0 < alpha < 1.0):
            raise ValueError(
                "lowpass_period must produce a representable coefficient in (0, 1)"
            )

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

        self._parameters = RecursiveMedianFilterParams(
            lowpass_period=lowpass_period,
            bar_component=source.bar_component,
            quote_component=source.quote_component,
            trade_component=source.trade_component,
        )
        self._lowpass_period: float = lowpass_period
        self._alpha: float = alpha

        mnemonic = recursive_median_filter_mnemonic(self._parameters)
        description = f"Recursive median filter {mnemonic}"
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

        self._prices: list[float] = [0.0] * MEDIAN_LENGTH
        self._window_count: int = 0
        self._write_index: int = 0
        self._samples_seen: int = 0
        self._recursive_median: float = 0.0
        self._primed: bool = False
        self._current_value: float = math.nan
        self.reset()

    @staticmethod
    def create(
        params: Optional[RecursiveMedianFilterParams] = None,
    ) -> RecursiveMedianFilter:
        """Construct an instance from validated parameters."""
        return RecursiveMedianFilter(params)

    @staticmethod
    def create_default() -> RecursiveMedianFilter:
        """Construct an instance using Ehlers' March 2018 defaults."""
        return RecursiveMedianFilter(default_params())

    def reset(self) -> None:
        """Reset streaming filter state while preserving configuration."""
        self._prices = [0.0] * MEDIAN_LENGTH
        self._window_count = 0
        self._write_index = 0
        self._samples_seen = 0
        self._recursive_median = 0.0
        self._primed = False
        self._current_value = math.nan

    @property
    def parameters(self) -> RecursiveMedianFilterParams:
        return self._parameters

    @property
    def lowpass_period(self) -> float:
        return self._lowpass_period

    @property
    def alpha(self) -> float:
        return self._alpha

    @property
    def warmup_bars(self) -> int:
        return WARMUP_BARS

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
    def state(self) -> RecursiveMedianFilterState:
        return RecursiveMedianFilterState(
            accepted_samples=self._samples_seen,
            window_count=self._window_count,
            recursive_median=self._recursive_median,
        )

    def is_primed(self) -> bool:
        return self._primed

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.RECURSIVE_MEDIAN_FILTER,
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
        """Consume one scalar sample and return the Recursive Median Filter value."""
        price = _validate_sample(sample)
        if math.isnan(price):
            return math.nan

        write_slot = self._write_index
        next_write = (write_slot + 1) % MEDIAN_LENGTH
        next_count = (
            self._window_count + 1
            if self._window_count < MEDIAN_LENGTH
            else MEDIAN_LENGTH
        )

        if next_count < MEDIAN_LENGTH:
            self._prices[write_slot] = price
            self._write_index = next_write
            self._window_count = next_count
            self._samples_seen += 1
            self._primed = False
            self._current_value = math.nan
            return math.nan

        ordered = self._prices.copy()
        ordered[write_slot] = price
        ordered.sort()
        median_price = ordered[2]

        next_rm = (
            self._alpha * median_price
            + (1.0 - self._alpha) * self._recursive_median
        )
        if not math.isfinite(next_rm):
            raise ValueError("indicator arithmetic overflowed")

        self._prices[write_slot] = price
        self._write_index = next_write
        self._window_count = next_count
        self._samples_seen += 1
        self._recursive_median = next_rm
        self._primed = True
        self._current_value = next_rm
        return next_rm

    def update_scalar(self, sample: Scalar) -> Output:
        return self._line.update_scalar(sample)

    def update_bar(self, sample: Bar) -> Output:
        return self._line.update_bar(sample)

    def update_quote(self, sample: Quote) -> Output:
        return self._line.update_quote(sample)

    def update_trade(self, sample: Trade) -> Output:
        return self._line.update_trade(sample)
