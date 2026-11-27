"""Ehlers' Hurst Coefficient indicator (Cycle Analytics for Traders, Chapter 6, Listing 6-1)."""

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
    HurstCoefficientParams,
    default_params,
    hurst_coefficient_mnemonic,
)

SQRT_TWO_PI: float = math.sqrt(2.0) * math.pi
LN_TWO: float = math.log(2.0)
MIN_SMOOTHING_PERIOD: float = 2.0


class HurstCoefficientState(NamedTuple):
    """Immutable diagnostic snapshot of committed internal HurstCoefficient state."""

    accepted_samples: int
    n1: float
    n2: float
    n3: float
    dimension: float
    hurst: float
    value: float
    dimension_updated: bool


def _validate_even_length(value: object) -> int:
    if isinstance(value, bool) or not isinstance(value, int) or value < 2 or value % 2 != 0:
        raise ValueError("length must be an even integer >= 2")
    return value


def _validate_real(value: object, name: str, minimum: float) -> float:
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        raise ValueError(f"{name} must be a finite real >= {minimum}")
    try:
        numeric = float(value)
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError(f"{name} must be a finite real >= {minimum}") from error
    if not math.isfinite(numeric) or numeric < minimum:
        raise ValueError(f"{name} must be a finite real >= {minimum}")
    return numeric


def _super_smoother_coefficients(smoothing_period: float) -> tuple[float, float, float]:
    angle = SQRT_TWO_PI / smoothing_period
    a_factor = math.exp(-angle)
    c2 = 2.0 * a_factor * math.cos(angle)
    c3 = -a_factor * a_factor
    c1 = 1.0 - c2 - c3
    if not (
        0.0 < a_factor < 1.0
        and c1 > 0.0
        and math.isfinite(c1)
        and math.isfinite(c2)
        and math.isfinite(c3)
    ):
        raise ValueError("smoothing period must yield resolvable stable coefficients")
    return (c1, c2, c3)


def _validate_sample(sample: object) -> float:
    if isinstance(sample, bool) or not isinstance(sample, (int, float)):
        raise ValueError("sample must be a real number")
    try:
        numeric = float(sample)
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError("sample must be finite or NaN") from error
    if math.isinf(numeric):
        raise ValueError("sample must be finite or NaN")
    return numeric


class HurstCoefficient(Indicator):
    """Ehlers' Hurst Coefficient (`HURST`) from half-window box-counting dimension and SuperSmoother."""

    def __init__(self, params: Optional[HurstCoefficientParams] = None) -> None:
        source = default_params() if params is None else params

        length = _validate_even_length(source.length)
        smoothing_period = _validate_real(
            source.smoothing_period, "smoothing_period", MIN_SMOOTHING_PERIOD
        )
        c1, c2, c3 = _super_smoother_coefficients(smoothing_period)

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

        self._parameters = HurstCoefficientParams(
            length=length,
            smoothing_period=smoothing_period,
            bar_component=source.bar_component,
            quote_component=source.quote_component,
            trade_component=source.trade_component,
        )
        self._length: int = length
        self._half_length: int = length // 2
        self._smoothing_period: float = smoothing_period
        self._c1: float = c1
        self._c2: float = c2
        self._c3: float = c3

        mnemonic = hurst_coefficient_mnemonic(self._parameters)
        description = f"Hurst Coefficient {mnemonic}"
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

        self._history: list[float] = [0.0] * length
        self._samples_seen: int = 0
        self._n1: float = 0.0
        self._n2: float = 0.0
        self._n3: float = 0.0
        self._dimension: float = 0.0
        self._hurst: float = 0.0
        self._y1: float = 0.0
        self._y2: float = 0.0
        self._dimension_updated: bool = False
        self._current_value: float = math.nan
        self.reset()

    @staticmethod
    def create(
        params: Optional[HurstCoefficientParams] = None,
    ) -> HurstCoefficient:
        """Construct an instance from validated parameters."""
        return HurstCoefficient(params)

    @staticmethod
    def create_default() -> HurstCoefficient:
        """Construct an instance using Ehlers' Listing 6-1 defaults."""
        return HurstCoefficient(default_params())

    def reset(self) -> None:
        """Reset streaming state and history while preserving configuration."""
        self._history = [0.0] * self._length
        self._samples_seen = 0
        self._n1 = 0.0
        self._n2 = 0.0
        self._n3 = 0.0
        self._dimension = 0.0
        self._hurst = 0.0
        self._y1 = 0.0
        self._y2 = 0.0
        self._dimension_updated = False
        self._current_value = math.nan

    @property
    def parameters(self) -> HurstCoefficientParams:
        return self._parameters

    @property
    def length(self) -> int:
        return self._length

    @property
    def smoothing_period(self) -> float:
        return self._smoothing_period

    @property
    def warmup_bars(self) -> int:
        return self._length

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
    def state(self) -> HurstCoefficientState:
        return HurstCoefficientState(
            self._samples_seen,
            self._n1,
            self._n2,
            self._n3,
            self._dimension,
            self._hurst,
            self._y1,
            self._dimension_updated,
        )

    def is_primed(self) -> bool:
        return self._samples_seen > self._length

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.HURST_COEFFICIENT,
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
        """Consume one scalar sample and return the smoothed Hurst coefficient."""
        price = _validate_sample(sample)
        if math.isnan(price):
            return math.nan

        half_length = self._half_length
        length = self._length

        recent_high = price
        recent_low = price
        for index in range(1, half_length):
            entry = self._history[index - 1]
            if entry > recent_high:
                recent_high = entry
            if entry < recent_low:
                recent_low = entry
        candidate_n1 = (recent_high - recent_low) / half_length

        older_start = self._history[half_length - 1]
        older_high = older_start
        older_low = older_start
        for index in range(half_length, length - 1):
            entry = self._history[index]
            if entry > older_high:
                older_high = entry
            if entry < older_low:
                older_low = entry
        candidate_n2 = (older_high - older_low) / half_length

        full_high = recent_high if recent_high >= older_high else older_high
        full_low = recent_low if recent_low <= older_low else older_low
        candidate_n3 = (full_high - full_low) / length

        candidate_dimension = self._dimension
        updated = candidate_n1 > 0.0 and candidate_n2 > 0.0 and candidate_n3 > 0.0
        if updated:
            candidate_dimension = 0.5 * (
                (math.log(candidate_n1 + candidate_n2) - math.log(candidate_n3)) / LN_TWO
                + self._dimension
            )

        candidate_hurst = 2.0 - candidate_dimension
        candidate_value = (
            self._c1 * (candidate_hurst + self._hurst) / 2.0
            + self._c2 * self._y1
            + self._c3 * self._y2
        )

        if not (
            math.isfinite(candidate_n1)
            and math.isfinite(candidate_n2)
            and math.isfinite(candidate_n3)
            and math.isfinite(candidate_dimension)
            and math.isfinite(candidate_hurst)
            and math.isfinite(candidate_value)
        ):
            raise ValueError("indicator arithmetic overflowed")

        for index in range(length - 1, 0, -1):
            self._history[index] = self._history[index - 1]
        self._history[0] = price

        self._n1 = candidate_n1
        self._n2 = candidate_n2
        self._n3 = candidate_n3
        self._dimension = candidate_dimension
        self._hurst = candidate_hurst
        self._dimension_updated = updated
        self._y2 = self._y1
        self._y1 = candidate_value
        self._samples_seen += 1

        if self.is_primed():
            self._current_value = candidate_value
            return candidate_value

        self._current_value = math.nan
        return math.nan

    def update_scalar(self, sample: Scalar) -> Output:
        return self._line.update_scalar(sample)

    def update_bar(self, sample: Bar) -> Output:
        return self._line.update_bar(sample)

    def update_quote(self, sample: Quote) -> Output:
        return self._line.update_quote(sample)

    def update_trade(self, sample: Trade) -> Output:
        return self._line.update_trade(sample)
