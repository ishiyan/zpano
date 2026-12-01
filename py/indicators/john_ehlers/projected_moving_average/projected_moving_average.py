"""Ehlers' Projected Moving Average (PMA) indicator (TASC March 2025)."""

from __future__ import annotations

import datetime
import math
from typing import Callable, NamedTuple, Optional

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
from ...core.metadata import Metadata
from ...core.output import Output
from .params import (
    ProjectedMovingAverageParams,
    default_params,
    projected_moving_average_mnemonic,
    projected_moving_average_prediction_mnemonic,
    projected_moving_average_slope_mnemonic,
    projected_moving_average_slope_prediction_mnemonic,
    projected_moving_average_sma_mnemonic,
)

SLOPE_HISTORY_CAPACITY: int = 4


class ProjectedMovingAverageResult(NamedTuple):
    """Five scalar outputs emitted per sample by ProjectedMovingAverage."""

    pma: float
    slope: float
    prediction: float
    slope_prediction: float
    sma: float


PMAResult = ProjectedMovingAverageResult


class ProjectedMovingAverageState(NamedTuple):
    """Immutable diagnostic snapshot of committed internal PMA state."""

    accepted_samples: int
    valid_slopes: int
    pma: float
    slope: float
    prediction: float
    slope_prediction: float
    sma: float


def _unavailable_output() -> ProjectedMovingAverageResult:
    return ProjectedMovingAverageResult(
        math.nan, math.nan, math.nan, math.nan, math.nan
    )


def _validate_length(length_value: object) -> int:
    if isinstance(length_value, bool) or not isinstance(length_value, int) or length_value < 2:
        raise ValueError("length must be an integer of at least 2")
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


class ProjectedMovingAverage(Indicator):
    """Ehlers' March 2025 Projected Moving Average (PMA) indicator."""

    def __init__(
        self,
        params: Optional[ProjectedMovingAverageParams] = None,
    ) -> None:
        source = default_params() if params is None else params
        if not isinstance(source, ProjectedMovingAverageParams):
            raise ValueError("params must be ProjectedMovingAverageParams or None")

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

        self._parameters = ProjectedMovingAverageParams(
            length=length,
            bar_component=source.bar_component,
            quote_component=source.quote_component,
            trade_component=source.trade_component,
        )
        self._length: int = length

        self.mnemonic: str = projected_moving_average_mnemonic(self._parameters)
        self.description: str = f"Projected moving average {self.mnemonic}"
        self._mnemonic_slope: str = projected_moving_average_slope_mnemonic(
            self._parameters
        )
        self._description_slope: str = (
            f"Projected moving average slope {self._mnemonic_slope}"
        )
        self._mnemonic_prediction: str = projected_moving_average_prediction_mnemonic(
            self._parameters
        )
        self._description_prediction: str = (
            f"Projected moving average prediction {self._mnemonic_prediction}"
        )
        self._mnemonic_slope_prediction: str = (
            projected_moving_average_slope_prediction_mnemonic(self._parameters)
        )
        self._description_slope_prediction: str = (
            "Projected moving average slope prediction "
            f"{self._mnemonic_slope_prediction}"
        )
        self._mnemonic_sma: str = projected_moving_average_sma_mnemonic(
            self._parameters
        )
        self._description_sma: str = f"Projected moving average SMA {self._mnemonic_sma}"

        self._bar_func: Callable[[Bar], float] = bar_component_value(bar_comp)
        self._quote_func: Callable[[Quote], float] = quote_component_value(quote_comp)
        self._trade_func: Callable[[Trade], float] = trade_component_value(trade_comp)

        self._price_ring: list[float] = [0.0] * length
        self._next_slot: int = 0
        self._samples_seen: int = 0
        self._slope_ring: list[float] = [0.0] * SLOPE_HISTORY_CAPACITY
        self._slope_head: int = 0
        self._valid_slopes: int = 0
        self._output: ProjectedMovingAverageResult = _unavailable_output()

    @classmethod
    def create_default(cls) -> ProjectedMovingAverage:
        """Create an instance with Ehlers' March 2025 defaults (`length = 20`)."""
        return cls(default_params())

    @classmethod
    def create(
        cls,
        params: Optional[ProjectedMovingAverageParams] = None,
    ) -> ProjectedMovingAverage:
        """Create an instance from optional ProjectedMovingAverageParams."""
        return cls(params)

    def reset(self) -> None:
        """Clear the price ring, valid-slope history, and priming state."""
        for slot in range(self._length):
            self._price_ring[slot] = 0.0
        self._next_slot = 0
        self._samples_seen = 0
        for slot in range(SLOPE_HISTORY_CAPACITY):
            self._slope_ring[slot] = 0.0
        self._slope_head = 0
        self._valid_slopes = 0
        self._output = _unavailable_output()

    @property
    def parameters(self) -> ProjectedMovingAverageParams:
        return ProjectedMovingAverageParams(
            length=self._parameters.length,
            bar_component=self._parameters.bar_component,
            quote_component=self._parameters.quote_component,
            trade_component=self._parameters.trade_component,
        )

    @property
    def length(self) -> int:
        return self._length

    @property
    def warmup_bars(self) -> int:
        return self._length - 1

    @property
    def prediction_warmup_bars(self) -> int:
        return self._length + 1

    @property
    def slope_prediction_warmup_bars(self) -> int:
        return self._length + 3

    @property
    def samples_seen(self) -> int:
        return self._samples_seen

    @property
    def value(self) -> float:
        return self._output.pma

    @property
    def pma(self) -> float:
        return self._output.pma

    @property
    def slope(self) -> float:
        return self._output.slope

    @property
    def prediction(self) -> float:
        return self._output.prediction

    @property
    def slope_prediction(self) -> float:
        return self._output.slope_prediction

    @property
    def sma(self) -> float:
        return self._output.sma

    @property
    def output(self) -> ProjectedMovingAverageResult:
        return self._output

    @property
    def state(self) -> ProjectedMovingAverageState:
        return ProjectedMovingAverageState(
            accepted_samples=self._samples_seen,
            valid_slopes=self._valid_slopes,
            pma=self._output.pma,
            slope=self._output.slope,
            prediction=self._output.prediction,
            slope_prediction=self._output.slope_prediction,
            sma=self._output.sma,
        )

    def is_primed(self) -> bool:
        return self._samples_seen >= self._length

    def is_prediction_primed(self) -> bool:
        return self._valid_slopes >= 3

    def is_slope_prediction_primed(self) -> bool:
        return self._valid_slopes >= 5

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.PROJECTED_MOVING_AVERAGE,
            self.mnemonic,
            self.description,
            [
                OutputText(mnemonic=self.mnemonic, description=self.description),
                OutputText(
                    mnemonic=self._mnemonic_slope,
                    description=self._description_slope,
                ),
                OutputText(
                    mnemonic=self._mnemonic_prediction,
                    description=self._description_prediction,
                ),
                OutputText(
                    mnemonic=self._mnemonic_slope_prediction,
                    description=self._description_slope_prediction,
                ),
                OutputText(
                    mnemonic=self._mnemonic_sma,
                    description=self._description_sma,
                ),
            ],
        )

    def update(self, sample: float) -> ProjectedMovingAverageResult:
        """Consume one scalar sample and return the five PMA outputs."""
        price = _validate_sample(sample)
        if math.isnan(price):
            return _unavailable_output()

        length = self._length
        prospective_next = (self._next_slot + 1) % length
        prospective_count = self._samples_seen + 1
        if prospective_count < length:
            self._price_ring[self._next_slot] = price
            self._next_slot = prospective_next
            self._samples_seen = prospective_count
            self._output = _unavailable_output()
            return self._output

        sx = 0.0
        sy = 0.0
        sxx = 0.0
        sxy = 0.0
        for count in range(1, length + 1):
            if count == 1:
                observed = price
            else:
                ring_index = (prospective_next + length - count) % length
                observed = self._price_ring[ring_index]
            sx = sx + count
            sy = sy + observed
            sxx = sxx + count * count
            sxy = sxy + count * observed

        numerator = length * sxy - sx * sy
        denominator = length * sxx - sx * sx
        slope = -numerator / denominator
        sma = sy / length
        pma = sma + slope * length / 2.0

        if not (math.isfinite(slope) and math.isfinite(sma) and math.isfinite(pma)):
            raise ValueError("projected moving average arithmetic overflowed")

        if self._valid_slopes >= 2:
            slope_lag_two = self._slope_ring[
                (self._slope_head + 2) % SLOPE_HISTORY_CAPACITY
            ]
            prediction = pma + 0.5 * (slope - slope_lag_two) * length
            if not math.isfinite(prediction):
                raise ValueError("projected moving average prediction overflowed")
        else:
            prediction = math.nan

        if self._valid_slopes >= 4:
            slope_lag_four = self._slope_ring[self._slope_head]
            slope_prediction = 1.5 * slope - 0.5 * slope_lag_four
            if not math.isfinite(slope_prediction):
                raise ValueError("projected moving average slope prediction overflowed")
        else:
            slope_prediction = math.nan

        computed = ProjectedMovingAverageResult(
            pma=pma,
            slope=slope,
            prediction=prediction,
            slope_prediction=slope_prediction,
            sma=sma,
        )

        self._price_ring[self._next_slot] = price
        self._next_slot = prospective_next
        self._samples_seen = prospective_count
        self._slope_ring[self._slope_head] = slope
        self._slope_head = (self._slope_head + 1) % SLOPE_HISTORY_CAPACITY
        self._valid_slopes += 1
        self._output = computed
        return computed

    def _wrap(
        self,
        time: datetime.datetime,
        computed: ProjectedMovingAverageResult,
    ) -> Output:
        return [
            Scalar(time, computed.pma),
            Scalar(time, computed.slope),
            Scalar(time, computed.prediction),
            Scalar(time, computed.slope_prediction),
            Scalar(time, computed.sma),
        ]

    def update_scalar(self, sample: Scalar) -> Output:
        return self._wrap(sample.time, self.update(sample.value))

    def update_bar(self, sample: Bar) -> Output:
        return self._wrap(sample.time, self.update(self._bar_func(sample)))

    def update_quote(self, sample: Quote) -> Output:
        return self._wrap(sample.time, self.update(self._quote_func(sample)))

    def update_trade(self, sample: Trade) -> Output:
        return self._wrap(sample.time, self.update(self._trade_func(sample)))
