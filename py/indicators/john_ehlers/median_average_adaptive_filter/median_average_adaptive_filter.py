"""Ehlers' Median-Average Adaptive Filter (MAAF) streaming indicator (TASC March 2005)."""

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
    MedianAverageAdaptiveFilterParams,
    default_params,
    median_average_adaptive_filter_mnemonic,
)

SEARCH_LENGTH: int = 39
WARMUP_BARS: int = SEARCH_LENGTH - 1
MINIMUM_OUTPUT_LENGTH: int = 3
INITIAL_DISCREPANCY: float = 0.2
PRICE_HISTORY_LIMIT: int = 4


class MedianAverageAdaptiveFilterState(NamedTuple):
    """Immutable diagnostic snapshot of committed MAAF internal state."""

    samples_seen: int
    previous_prices: tuple[float, ...]
    smoothed_history: tuple[float, ...]
    candidate_ema: float
    filtered: float
    selected_length: Optional[int]
    evaluated_length: Optional[int]
    trial_count: int
    discrepancy: Optional[float]
    alpha: Optional[float]


def _validate_threshold(candidate: object) -> float:
    if isinstance(candidate, bool) or not isinstance(candidate, (int, float)):
        raise ValueError("threshold must be a finite nonnegative real number")
    try:
        threshold_value = float(candidate)
    except (ValueError, OverflowError) as error:
        raise ValueError(
            "threshold must be a finite nonnegative real number"
        ) from error
    if not math.isfinite(threshold_value) or threshold_value < 0.0:
        raise ValueError("threshold must be a finite nonnegative real number")
    return threshold_value


def _validate_sample(candidate: object) -> float:
    if isinstance(candidate, bool) or not isinstance(candidate, (int, float)):
        raise ValueError("sample must be a finite real number or NaN")
    try:
        price = float(candidate)
    except (ValueError, OverflowError) as error:
        raise ValueError("sample cannot be represented as a float") from error
    if math.isinf(price):
        raise ValueError("sample must be finite or NaN (missing sample)")
    return price


class MedianAverageAdaptiveFilter(Indicator):
    """Ehlers' March 2005 Median-Average Adaptive Filter (MAAF) indicator."""

    def __init__(
        self, params: Optional[MedianAverageAdaptiveFilterParams] = None
    ) -> None:
        source = default_params() if params is None else params
        if not isinstance(source, MedianAverageAdaptiveFilterParams):
            raise ValueError(
                "params must be a MedianAverageAdaptiveFilterParams instance or None"
            )

        threshold_value = _validate_threshold(source.threshold)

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

        bar_component = (
            source.bar_component
            if source.bar_component is not None
            else DEFAULT_BAR_COMPONENT
        )
        quote_component = (
            source.quote_component
            if source.quote_component is not None
            else DEFAULT_QUOTE_COMPONENT
        )
        trade_component = (
            source.trade_component
            if source.trade_component is not None
            else DEFAULT_TRADE_COMPONENT
        )

        self._parameters = MedianAverageAdaptiveFilterParams(
            threshold=threshold_value,
            bar_component=source.bar_component,
            quote_component=source.quote_component,
            trade_component=source.trade_component,
        )
        self._threshold: float = threshold_value

        mnemonic = median_average_adaptive_filter_mnemonic(self._parameters)
        description = f"Median-average adaptive filter {mnemonic}"
        bar_func = bar_component_value(bar_component)
        quote_func = quote_component_value(quote_component)
        trade_func = trade_component_value(trade_component)
        self._line = LineIndicator(
            mnemonic,
            description,
            bar_func,
            quote_func,
            trade_func,
            self.update,
        )

        self._samples_seen: int = 0
        self._prices: list[float] = []
        self._smoothed: list[float] = []
        self._candidate: float = 0.0
        self._filtered: float = 0.0
        self._primed: bool = False
        self._current_value: float = math.nan
        self._selected_length: Optional[int] = None
        self._evaluated_length: Optional[int] = None
        self._trial_count: int = 0
        self._discrepancy: Optional[float] = None
        self._alpha: Optional[float] = None
        self.reset()

    @staticmethod
    def create(
        params: Optional[MedianAverageAdaptiveFilterParams] = None,
    ) -> MedianAverageAdaptiveFilter:
        """Construct an instance from validated parameters."""
        return MedianAverageAdaptiveFilter(params)

    @staticmethod
    def create_default() -> MedianAverageAdaptiveFilter:
        """Construct an instance using Ehlers' March 2005 defaults."""
        return MedianAverageAdaptiveFilter(default_params())

    def reset(self) -> None:
        """Reset all streaming price, smoother, and recursive state."""
        self._samples_seen = 0
        self._prices = []
        self._smoothed = []
        self._candidate = 0.0
        self._filtered = 0.0
        self._primed = False
        self._current_value = math.nan
        self._selected_length = None
        self._evaluated_length = None
        self._trial_count = 0
        self._discrepancy = None
        self._alpha = None

    @property
    def parameters(self) -> MedianAverageAdaptiveFilterParams:
        return self._parameters

    @property
    def threshold(self) -> float:
        return self._threshold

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
    def selected_length(self) -> Optional[int]:
        return self._selected_length

    @property
    def evaluated_length(self) -> Optional[int]:
        return self._evaluated_length

    @property
    def trial_count(self) -> int:
        return self._trial_count

    @property
    def discrepancy(self) -> Optional[float]:
        return self._discrepancy

    @property
    def alpha(self) -> Optional[float]:
        return self._alpha

    @property
    def state(self) -> MedianAverageAdaptiveFilterState:
        return MedianAverageAdaptiveFilterState(
            samples_seen=self._samples_seen,
            previous_prices=tuple(self._prices),
            smoothed_history=tuple(self._smoothed),
            candidate_ema=self._candidate,
            filtered=self._filtered,
            selected_length=self._selected_length,
            evaluated_length=self._evaluated_length,
            trial_count=self._trial_count,
            discrepancy=self._discrepancy,
            alpha=self._alpha,
        )

    def is_primed(self) -> bool:
        return self._primed

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.MEDIAN_AVERAGE_ADAPTIVE_FILTER,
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
        """Consume one scalar sample and return the filtered MAAF value (or NaN during warmup)."""
        price = _validate_sample(sample)
        if math.isnan(price):
            return math.nan

        bar_number = self._samples_seen + 1
        prices = [price] + self._prices[: PRICE_HISTORY_LIMIT - 1]
        smooth = 0.0
        if bar_number >= PRICE_HISTORY_LIMIT:
            smooth = (
                prices[0] + 2.0 * prices[1] + 2.0 * prices[2] + prices[3]
            ) / 6.0
        if not math.isfinite(smooth):
            raise ValueError("non-finite smoother arithmetic; state was not changed")

        smoothed_window = [smooth] + self._smoothed[: SEARCH_LENGTH - 1]

        if bar_number < SEARCH_LENGTH:
            self._prices = prices
            self._smoothed = smoothed_window
            self._samples_seen = bar_number
            self._primed = False
            self._current_value = math.nan
            return math.nan

        length = SEARCH_LENGTH
        discrepancy = INITIAL_DISCREPANCY
        previous_candidate = self._candidate
        candidate = previous_candidate
        evaluated_length: Optional[int] = None
        trials = 0

        while discrepancy > self._threshold:
            trial_alpha = 2.0 / (length + 1.0)
            median_value = sorted(smoothed_window[:length])[length // 2]
            candidate = (
                trial_alpha * smooth + (1.0 - trial_alpha) * previous_candidate
            )
            if not math.isfinite(candidate):
                raise ValueError(
                    "non-finite trial EMA; state was not changed"
                )

            if median_value != 0.0:
                discrepancy = abs(median_value - candidate) / median_value
                if not math.isfinite(discrepancy):
                    raise ValueError(
                        "non-finite discrepancy; state was not changed"
                    )
            evaluated_length = length
            trials += 1
            length -= 2
            if length <= 0:
                break

        selected_length = max(length, MINIMUM_OUTPUT_LENGTH)
        output_alpha = 2.0 / (selected_length + 1.0)
        filtered = output_alpha * smooth + (1.0 - output_alpha) * self._filtered
        if not math.isfinite(filtered):
            raise ValueError("non-finite output EMA; state was not changed")

        self._prices = prices
        self._smoothed = smoothed_window
        self._candidate = candidate
        self._filtered = filtered
        self._samples_seen = bar_number
        self._primed = True
        self._current_value = filtered
        self._selected_length = selected_length
        self._evaluated_length = evaluated_length
        self._trial_count = trials
        self._discrepancy = discrepancy
        self._alpha = output_alpha
        return filtered

    def update_scalar(self, sample: Scalar) -> Output:
        return self._line.update_scalar(sample)

    def update_bar(self, sample: Bar) -> Output:
        return self._line.update_bar(sample)

    def update_quote(self, sample: Quote) -> Output:
        return self._line.update_quote(sample)

    def update_trade(self, sample: Trade) -> Output:
        return self._line.update_trade(sample)
