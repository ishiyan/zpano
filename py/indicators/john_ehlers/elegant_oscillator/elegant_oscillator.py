"""Ehlers' Elegant Oscillator (ELOSC) streaming indicator."""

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
    ElegantOscillatorParams,
    default_params,
    elegant_oscillator_mnemonic,
)

PI: float = math.pi
SQRT_TWO: float = math.sqrt(2.0)
DEFAULT_BAND_EDGE: float = 20.0
MIN_BAND_EDGE: float = 1.0
DERIVATIVE_LAG: int = 2
RMS_LENGTH: int = 50
WARMUP_BARS: int = 51


class ElegantOscillatorState(NamedTuple):
    """Snapshot of internal streaming state for testing and inspection."""

    samples_seen: int
    price1: float
    price2: float
    rms_count: int
    rms_next: int
    squares: tuple[float, ...]
    ifish1: float
    ss1: float
    ss2: float
    derivative: float
    rms: float
    normalized_derivative: float
    inverse_fisher: float
    super_smoother: float


def _validate_real(candidate: object, name: str, minimum: float) -> float:
    if isinstance(candidate, bool) or not isinstance(candidate, (int, float)):
        raise ValueError(f"{name} must be a finite real >= {minimum}")
    try:
        numeric = float(candidate)
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError(f"{name} must be a finite real >= {minimum}") from error
    if not math.isfinite(numeric) or numeric < minimum:
        raise ValueError(f"{name} must be a finite real >= {minimum}")
    return numeric


def _validate_sample(sample: object) -> float:
    if isinstance(sample, bool) or not isinstance(sample, (int, float)):
        raise ValueError("sample must be finite or NaN")
    try:
        numeric = float(sample)
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError("sample must be finite or NaN") from error
    if math.isinf(numeric):
        raise ValueError("sample must be finite or NaN")
    return numeric


class ElegantOscillator(Indicator):
    """Ehlers' Elegant Oscillator (ELOSC)."""

    def __init__(self, params: Optional[ElegantOscillatorParams] = None) -> None:
        source = default_params() if params is None else params
        if not isinstance(source, ElegantOscillatorParams):
            raise ValueError("params must be an ElegantOscillatorParams or None")

        band_edge = _validate_real(source.band_edge, "band_edge", MIN_BAND_EDGE)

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

        angle = SQRT_TWO * PI / band_edge
        a1 = math.exp(-angle)
        c2 = 2.0 * a1 * math.cos(angle)
        c3 = -a1 * a1
        c1 = 1.0 - c2 - c3
        if not (math.isfinite(c1) and math.isfinite(c2) and math.isfinite(c3)):
            raise ValueError("band_edge must yield finite smoother coefficients")

        self._parameters = ElegantOscillatorParams(
            band_edge=band_edge,
            bar_component=source.bar_component,
            quote_component=source.quote_component,
            trade_component=source.trade_component,
        )
        self._band_edge: float = band_edge
        self._c1: float = c1
        self._c2: float = c2
        self._c3: float = c3

        mnemonic = elegant_oscillator_mnemonic(self._parameters)
        description = f"Elegant Oscillator {mnemonic}"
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

        self._samples_seen: int = 0
        self._price1: float = 0.0
        self._price2: float = 0.0
        self._squares: list[float] = [0.0] * RMS_LENGTH
        self._rms_count: int = 0
        self._rms_next: int = 0
        self._ifish1: float = 0.0
        self._ss1: float = 0.0
        self._ss2: float = 0.0
        self._derivative: float = math.nan
        self._rms: float = math.nan
        self._normalized_derivative: float = 0.0
        self._inverse_fisher: float = 0.0
        self._super_smoother: float = 0.0
        self._current_value: float = math.nan
        self.reset()

    @staticmethod
    def create(
        params: Optional[ElegantOscillatorParams] = None,
    ) -> ElegantOscillator:
        """Construct an instance from validated parameters."""
        return ElegantOscillator(params)

    @staticmethod
    def create_default() -> ElegantOscillator:
        """Construct an instance using Ehlers' February 2022 defaults."""
        return ElegantOscillator(default_params())

    def reset(self) -> None:
        """Reset streaming state while preserving configuration."""
        self._samples_seen = 0
        self._price1 = 0.0
        self._price2 = 0.0
        self._squares = [0.0] * RMS_LENGTH
        self._rms_count = 0
        self._rms_next = 0
        self._ifish1 = 0.0
        self._ss1 = 0.0
        self._ss2 = 0.0
        self._derivative = math.nan
        self._rms = math.nan
        self._normalized_derivative = 0.0
        self._inverse_fisher = 0.0
        self._super_smoother = 0.0
        self._current_value = math.nan

    @property
    def parameters(self) -> ElegantOscillatorParams:
        return self._parameters

    @property
    def band_edge(self) -> float:
        return self._band_edge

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
    def state(self) -> ElegantOscillatorState:
        return ElegantOscillatorState(
            self._samples_seen,
            self._price1,
            self._price2,
            self._rms_count,
            self._rms_next,
            tuple(self._squares),
            self._ifish1,
            self._ss1,
            self._ss2,
            self._derivative,
            self._rms,
            self._normalized_derivative,
            self._inverse_fisher,
            self._super_smoother,
        )

    def is_primed(self) -> bool:
        return self._samples_seen > WARMUP_BARS

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.ELEGANT_OSCILLATOR,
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
        """Consume one scalar sample and return the Elegant Oscillator value."""
        price = _validate_sample(sample)
        if math.isnan(price):
            return math.nan

        derivative = math.nan
        rms = math.nan
        normalized_derivative = 0.0
        inverse_fisher = 0.0
        has_derivative = self._samples_seen >= DERIVATIVE_LAG
        square = 0.0
        write_index = self._rms_next
        updated_rms_count = self._rms_count
        updated_rms_next = self._rms_next

        if has_derivative:
            derivative = price - self._price2
            if not math.isfinite(derivative):
                raise ValueError("two-bar price difference must be finite")
            square = derivative * derivative
            if not math.isfinite(square):
                raise ValueError("squared price difference must be finite")

            updated_rms_count = (
                RMS_LENGTH
                if self._rms_count >= RMS_LENGTH
                else self._rms_count + 1
            )
            updated_rms_next = (write_index + 1) % RMS_LENGTH

            if updated_rms_count == RMS_LENGTH:
                sum_squares = 0.0 + square
                for lag in range(1, RMS_LENGTH):
                    ring_index = (write_index + RMS_LENGTH - lag) % RMS_LENGTH
                    sum_squares = sum_squares + self._squares[ring_index]
                if not math.isfinite(sum_squares):
                    raise ValueError("RMS squared sum must be finite")

                rms = (
                    math.sqrt(sum_squares / float(RMS_LENGTH))
                    if sum_squares != 0.0
                    else 0.0
                )
                if rms != 0.0:
                    normalized_derivative = derivative / rms
                    if not math.isfinite(normalized_derivative):
                        raise ValueError("normalized derivative must be finite")

                exponential = math.exp(2.0 * normalized_derivative)
                if not math.isfinite(exponential):
                    raise ValueError("inverse Fisher exponential must be finite")
                inverse_fisher = (exponential - 1.0) / (exponential + 1.0)
                if not math.isfinite(inverse_fisher):
                    raise ValueError("inverse Fisher value must be finite")

        if self._samples_seen < DERIVATIVE_LAG:
            super_smoother = 0.0
        else:
            ifish_sum = inverse_fisher + self._ifish1
            if not math.isfinite(ifish_sum):
                raise ValueError("inverse Fisher sum must be finite")
            super_smoother = (
                self._c1 * ifish_sum / 2.0
                + self._c2 * self._ss1
                + self._c3 * self._ss2
            )
            if not math.isfinite(super_smoother):
                raise ValueError("SuperSmoother output must be finite")

        if has_derivative:
            self._squares[write_index] = square
            self._rms_count = updated_rms_count
            self._rms_next = updated_rms_next
        self._price2 = self._price1
        self._price1 = price
        self._ifish1 = inverse_fisher
        self._ss2 = self._ss1
        self._ss1 = super_smoother
        self._samples_seen += 1
        self._derivative = derivative
        self._rms = rms
        self._normalized_derivative = normalized_derivative
        self._inverse_fisher = inverse_fisher
        self._super_smoother = super_smoother

        published = super_smoother if self._samples_seen > WARMUP_BARS else math.nan
        self._current_value = published
        return published

    def update_scalar(self, sample: Scalar) -> Output:
        return self._line.update_scalar(sample)

    def update_bar(self, sample: Bar) -> Output:
        return self._line.update_bar(sample)

    def update_quote(self, sample: Quote) -> Output:
        return self._line.update_quote(sample)

    def update_trade(self, sample: Trade) -> Output:
        return self._line.update_trade(sample)
