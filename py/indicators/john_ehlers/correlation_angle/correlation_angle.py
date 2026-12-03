"""Ehlers' Correlation Angle (CORA) streaming indicator (TASC June 2020)."""

from __future__ import annotations

import datetime
import math
from typing import Any, Callable, NamedTuple, Optional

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
from ...core.output import Output as IndicatorOutput
from .params import (
    CorrelationAngleParams,
    correlation_angle_imag_mnemonic,
    correlation_angle_mnemonic,
    correlation_angle_real_mnemonic,
    correlation_angle_state_mnemonic,
    default_params,
)

PI: float = math.pi


class CorrelationAngleResult(NamedTuple):
    """Four scalar outputs emitted per sample by CorrelationAngle."""

    angle: float
    state: float
    real: float
    imag: float


class CorrelationAngleState(NamedTuple):
    """Immutable snapshot of committed internal CorrelationAngle state."""

    accepted_samples: int
    angle: float
    state: float
    real: float
    imag: float


def _unavailable_output() -> CorrelationAngleResult:
    return CorrelationAngleResult(
        angle=math.nan,
        state=math.nan,
        real=math.nan,
        imag=math.nan,
    )


def _validate_period(period_value: object) -> int:
    if isinstance(period_value, bool) or not isinstance(period_value, int) or period_value < 1:
        raise ValueError("period must be a positive integer")
    return period_value


def _validate_input_period(input_period_value: object) -> float:
    if isinstance(input_period_value, bool) or not isinstance(input_period_value, (int, float)):
        raise ValueError("input_period must be finite and nonnegative")
    converted = float(input_period_value)
    if not math.isfinite(converted) or converted < 0.0:
        raise ValueError("input_period must be finite and nonnegative")
    return converted


def _validate_sample(sample_value: Any) -> float:
    if isinstance(sample_value, bool):
        raise ValueError("sample must be a real number")
    try:
        converted = float(sample_value)
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError("sample must be finite or NaN") from error
    if math.isinf(converted):
        raise ValueError("sample must be finite or NaN")
    return converted


def _phase_step(
    real_value: float,
    imag_value: float,
    previous_angle: float,
) -> tuple[float, float]:
    angle_value = previous_angle
    if imag_value != 0.0:
        angle_value = 90.0 + (180.0 / PI) * math.atan(real_value / imag_value)
    if imag_value > 0.0:
        angle_value = angle_value - 180.0
    if previous_angle - angle_value < 270.0 and angle_value < previous_angle:
        angle_value = previous_angle

    state_value = 0.0
    if abs(angle_value - previous_angle) < 9.0 and angle_value < 0.0:
        state_value = -1.0
    if abs(angle_value - previous_angle) < 9.0 and angle_value >= 0.0:
        state_value = 1.0
    return angle_value, state_value


class CorrelationAngle(Indicator):
    """Ehlers' June 2020 Correlation Angle and Market State indicator."""

    def __init__(
        self,
        params: Optional[CorrelationAngleParams] = None,
    ) -> None:
        source = default_params() if params is None else params
        if not isinstance(source, CorrelationAngleParams):
            raise ValueError("params must be CorrelationAngleParams or None")

        period = _validate_period(source.period)
        input_period = _validate_input_period(source.input_period)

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

        self._parameters = CorrelationAngleParams(
            period=period,
            input_period=input_period,
            bar_component=source.bar_component,
            quote_component=source.quote_component,
            trade_component=source.trade_component,
        )
        self._period: int = period
        self._input_period: float = input_period

        self._cosine: list[float] = []
        self._negative_sine: list[float] = []
        for lag in range(period):
            argument = 2.0 * PI * lag / period
            self._cosine.append(math.cos(argument))
            self._negative_sine.append(-math.sin(argument))

        self.mnemonic: str = correlation_angle_mnemonic(self._parameters)
        self.description: str = f"Correlation angle {self.mnemonic}"
        self._mnemonic_state: str = correlation_angle_state_mnemonic(self._parameters)
        self._description_state: str = (
            f"Correlation angle state {self._mnemonic_state}"
        )
        self._mnemonic_real: str = correlation_angle_real_mnemonic(self._parameters)
        self._description_real: str = (
            f"Correlation angle real {self._mnemonic_real}"
        )
        self._mnemonic_imag: str = correlation_angle_imag_mnemonic(self._parameters)
        self._description_imag: str = (
            f"Correlation angle imaginary {self._mnemonic_imag}"
        )

        self._bar_func: Callable[[Bar], float] = bar_component_value(bar_comp)
        self._quote_func: Callable[[Quote], float] = quote_component_value(quote_comp)
        self._trade_func: Callable[[Trade], float] = trade_component_value(trade_comp)

        self._price_ring: list[float] = [0.0] * period
        self._next_slot: int = 0
        self._samples_seen: int = 0
        self._real_state: float = 0.0
        self._imag_state: float = 0.0
        self._angle_state: float = 0.0
        self._output: CorrelationAngleResult = _unavailable_output()

    @classmethod
    def create_default(cls) -> CorrelationAngle:
        """Create an instance with Ehlers' June 2020 defaults (`period=20, input_period=20.0`)."""
        return cls(default_params())

    @classmethod
    def create(
        cls,
        params: Optional[CorrelationAngleParams] = None,
    ) -> CorrelationAngle:
        """Create an instance from optional CorrelationAngleParams."""
        return cls(params)

    def reset(self) -> None:
        """Clear the price ring, recursive correlation/angle state, and priming state."""
        for slot in range(self._period):
            self._price_ring[slot] = 0.0
        self._next_slot = 0
        self._samples_seen = 0
        self._real_state = 0.0
        self._imag_state = 0.0
        self._angle_state = 0.0
        self._output = _unavailable_output()

    @property
    def parameters(self) -> CorrelationAngleParams:
        return CorrelationAngleParams(
            period=self._parameters.period,
            input_period=self._parameters.input_period,
            bar_component=self._parameters.bar_component,
            quote_component=self._parameters.quote_component,
            trade_component=self._parameters.trade_component,
        )

    @property
    def period(self) -> int:
        return self._period

    @property
    def input_period(self) -> float:
        return self._input_period

    @property
    def warmup_bars(self) -> int:
        return self._period - 1

    @property
    def samples_seen(self) -> int:
        return self._samples_seen

    @property
    def value(self) -> float:
        return self._output.angle

    @property
    def angle(self) -> float:
        return self._output.angle

    @property
    def market_state(self) -> float:
        return self._output.state

    @property
    def real(self) -> float:
        return self._output.real

    @property
    def imag(self) -> float:
        return self._output.imag

    @property
    def output(self) -> CorrelationAngleResult:
        return self._output

    @property
    def state(self) -> CorrelationAngleState:
        return CorrelationAngleState(
            accepted_samples=self._samples_seen,
            angle=self._output.angle,
            state=self._output.state,
            real=self._output.real,
            imag=self._output.imag,
        )

    def is_primed(self) -> bool:
        return self._samples_seen >= self._period

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.CORRELATION_ANGLE,
            self.mnemonic,
            self.description,
            [
                OutputText(mnemonic=self.mnemonic, description=self.description),
                OutputText(
                    mnemonic=self._mnemonic_state,
                    description=self._description_state,
                ),
                OutputText(
                    mnemonic=self._mnemonic_real,
                    description=self._description_real,
                ),
                OutputText(
                    mnemonic=self._mnemonic_imag,
                    description=self._description_imag,
                ),
            ],
        )

    def _correlate(
        self,
        latest_price: float,
        template: list[float],
        previous_component: float,
    ) -> float:
        period = self._period
        next_slot = self._next_slot
        sum_x = 0.0
        sum_y = 0.0
        sum_xx = 0.0
        sum_xy = 0.0
        sum_yy = 0.0
        for lag in range(period):
            sample_x = (
                latest_price
                if lag == 0
                else self._price_ring[(next_slot + period - lag) % period]
            )
            sample_y = template[lag]
            sum_x = sum_x + sample_x
            sum_y = sum_y + sample_y
            sum_xx = sum_xx + sample_x * sample_x
            sum_xy = sum_xy + sample_x * sample_y
            sum_yy = sum_yy + sample_y * sample_y

        price_variance = period * sum_xx - sum_x * sum_x
        template_variance = period * sum_yy - sum_y * sum_y
        numerator = period * sum_xy - sum_x * sum_y
        if not all(
            math.isfinite(term)
            for term in (
                sum_x,
                sum_y,
                sum_xx,
                sum_xy,
                sum_yy,
                numerator,
                price_variance,
                template_variance,
            )
        ):
            raise ValueError("correlation sums must remain finite")

        correlation = previous_component
        if price_variance > 0.0 and template_variance > 0.0:
            product = price_variance * template_variance
            if not math.isfinite(product) or product <= 0.0:
                raise ValueError(
                    "positive correlation variance product must be finite and resolvable"
                )
            correlation = numerator / math.sqrt(product)
            if not math.isfinite(correlation):
                raise ValueError("correlation must remain finite")
        return correlation

    def update(self, sample: float) -> CorrelationAngleResult:
        """Consume one scalar sample and return `(angle, state, real, imag)`."""
        validated = _validate_sample(sample)
        if math.isnan(validated):
            return _unavailable_output()

        period = self._period
        prospective_next = (self._next_slot + 1) % period
        prospective_count = self._samples_seen + 1

        effective_price = validated
        if self._input_period != 0.0:
            argument = 2.0 * PI * prospective_count / self._input_period
            if not math.isfinite(argument):
                raise ValueError("synthetic sinusoid argument must remain finite")
            effective_price = math.sin(argument)

        if prospective_count < period:
            self._price_ring[self._next_slot] = effective_price
            self._next_slot = prospective_next
            self._samples_seen = prospective_count
            self._output = _unavailable_output()
            return self._output

        real_value = self._correlate(
            effective_price, self._cosine, self._real_state
        )
        imag_value = self._correlate(
            effective_price, self._negative_sine, self._imag_state
        )
        angle_value, state_value = _phase_step(
            real_value, imag_value, self._angle_state
        )
        if not math.isfinite(angle_value):
            raise ValueError("phase angle must remain finite")

        computed = CorrelationAngleResult(
            angle=angle_value,
            state=state_value,
            real=real_value,
            imag=imag_value,
        )

        self._price_ring[self._next_slot] = effective_price
        self._next_slot = prospective_next
        self._samples_seen = prospective_count
        self._real_state = real_value
        self._imag_state = imag_value
        self._angle_state = angle_value
        self._output = computed
        return computed

    def _wrap(
        self,
        timestamp: datetime.datetime,
        computed: CorrelationAngleResult,
    ) -> IndicatorOutput:
        return [
            Scalar(timestamp, computed.angle),
            Scalar(timestamp, computed.state),
            Scalar(timestamp, computed.real),
            Scalar(timestamp, computed.imag),
        ]

    def update_scalar(self, sample: Scalar) -> IndicatorOutput:
        return self._wrap(sample.time, self.update(sample.value))

    def update_bar(self, sample: Bar) -> IndicatorOutput:
        return self._wrap(sample.time, self.update(self._bar_func(sample)))

    def update_quote(self, sample: Quote) -> IndicatorOutput:
        return self._wrap(sample.time, self.update(self._quote_func(sample)))

    def update_trade(self, sample: Trade) -> IndicatorOutput:
        return self._wrap(sample.time, self.update(self._trade_func(sample)))
