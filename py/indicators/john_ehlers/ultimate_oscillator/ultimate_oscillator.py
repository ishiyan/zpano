"""Ehlers' Ultimate Oscillator indicator (TASC April 2025)."""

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
    UltimateOscillatorParams,
    default_params,
    ultimate_oscillator_mnemonic,
)

PI: float = math.pi
SQRT_TWO: float = math.sqrt(2.0)
MIN_BAND_EDGE: float = 1.0
MIN_BANDWIDTH: float = 1.4
STARTUP_ZERO_COUNT: int = 3
RMS_LENGTH: int = 100
WARMUP_BARS: int = RMS_LENGTH - 1


class UltimateOscillatorState(NamedTuple):
    """Immutable diagnostic snapshot of committed internal Ultimate Oscillator state."""

    accepted_samples: int
    price1: float
    price2: float
    long_output1: float
    long_output2: float
    short_output1: float
    short_output2: float
    rms_count: int
    rms_next: int
    last_rms: float
    last_output: float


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


def _highpass_coefficients(period: float) -> tuple[float, float, float]:
    angle = SQRT_TWO * PI / period
    a1 = math.exp(-angle)
    b1 = 2.0 * a1 * math.cos(angle)
    c2 = b1
    c3 = -a1 * a1
    c1 = (1.0 + c2 - c3) / 4.0
    return (c1, c2, c3)


class UltimateOscillator(Indicator):
    """Ehlers' RMS-normalized parallel high-pass Ultimate Oscillator (ULOSC)."""

    def __init__(self, params: Optional[UltimateOscillatorParams] = None) -> None:
        source = default_params() if params is None else params
        if not isinstance(source, UltimateOscillatorParams):
            raise ValueError("params must be an UltimateOscillatorParams or None")

        band_edge = _validate_real(source.band_edge, "band_edge", MIN_BAND_EDGE)
        bandwidth = _validate_real(source.bandwidth, "bandwidth", MIN_BANDWIDTH)
        long_period = bandwidth * band_edge
        if not math.isfinite(long_period):
            raise ValueError("bandwidth * band_edge must be finite")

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

        long_c1, long_c2, long_c3 = _highpass_coefficients(long_period)
        short_c1, short_c2, short_c3 = _highpass_coefficients(band_edge)

        self._parameters = UltimateOscillatorParams(
            band_edge=band_edge,
            bandwidth=bandwidth,
            bar_component=source.bar_component,
            quote_component=source.quote_component,
            trade_component=source.trade_component,
        )
        self._band_edge: float = band_edge
        self._bandwidth: float = bandwidth
        self._long_period: float = long_period
        self._long_c1: float = long_c1
        self._long_c2: float = long_c2
        self._long_c3: float = long_c3
        self._short_c1: float = short_c1
        self._short_c2: float = short_c2
        self._short_c3: float = short_c3

        mnemonic = ultimate_oscillator_mnemonic(self._parameters)
        description = f"Ultimate Oscillator {mnemonic}"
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
        self._long_output1: float = 0.0
        self._long_output2: float = 0.0
        self._short_output1: float = 0.0
        self._short_output2: float = 0.0
        self._rms_squares: list[float] = [0.0] * RMS_LENGTH
        self._rms_next: int = 0
        self._rms_count: int = 0
        self._last_rms: float = 0.0
        self._last_output: float = 0.0
        self._current_value: float = math.nan
        self.reset()

    @staticmethod
    def create(params: Optional[UltimateOscillatorParams] = None) -> UltimateOscillator:
        """Construct an instance from validated parameters."""
        return UltimateOscillator(params)

    @staticmethod
    def create_default() -> UltimateOscillator:
        """Construct an instance using Ehlers' April 2025 defaults."""
        return UltimateOscillator(default_params())

    def reset(self) -> None:
        """Reset streaming filter and RMS state while preserving configuration."""
        self._samples_seen = 0
        self._price1 = 0.0
        self._price2 = 0.0
        self._long_output1 = 0.0
        self._long_output2 = 0.0
        self._short_output1 = 0.0
        self._short_output2 = 0.0
        for index in range(RMS_LENGTH):
            self._rms_squares[index] = 0.0
        self._rms_next = 0
        self._rms_count = 0
        self._last_rms = 0.0
        self._last_output = 0.0
        self._current_value = math.nan

    @property
    def parameters(self) -> UltimateOscillatorParams:
        return self._parameters

    @property
    def band_edge(self) -> float:
        return self._band_edge

    @property
    def bandwidth(self) -> float:
        return self._bandwidth

    @property
    def long_period(self) -> float:
        return self._long_period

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
    def state(self) -> UltimateOscillatorState:
        return UltimateOscillatorState(
            self._samples_seen,
            self._price1,
            self._price2,
            self._long_output1,
            self._long_output2,
            self._short_output1,
            self._short_output2,
            self._rms_count,
            self._rms_next,
            self._last_rms,
            self._last_output,
        )

    def is_primed(self) -> bool:
        return self._rms_count == RMS_LENGTH

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.ULTIMATE_OSCILLATOR_EHLERS,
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
        """Consume one scalar sample and return the Ultimate Oscillator value."""
        price = _validate_sample(sample)
        if math.isnan(price):
            return math.nan

        if self._samples_seen < STARTUP_ZERO_COUNT:
            hp1 = 0.0
            hp2 = 0.0
        else:
            second_difference = price - 2.0 * self._price1 + self._price2
            hp1 = (
                self._long_c1 * second_difference
                + self._long_c2 * self._long_output1
                + self._long_c3 * self._long_output2
            )
            hp2 = (
                self._short_c1 * second_difference
                + self._short_c2 * self._short_output1
                + self._short_c3 * self._short_output2
            )

        if not math.isfinite(hp1) or not math.isfinite(hp2):
            raise ValueError("indicator high-pass arithmetic overflowed")

        signal = hp1 - hp2
        if not math.isfinite(signal):
            raise ValueError("indicator signal arithmetic overflowed")

        square = signal * signal
        if not math.isfinite(square):
            raise ValueError("indicator RMS square overflowed")

        write_index = self._rms_next
        next_rms_next = (write_index + 1) % RMS_LENGTH
        next_rms_count = (
            self._rms_count + 1 if self._rms_count < RMS_LENGTH else RMS_LENGTH
        )

        next_rms = self._last_rms
        next_output = self._last_output
        if next_rms_count < RMS_LENGTH:
            published = math.nan
        else:
            total = 0.0 + square
            for lag in range(1, RMS_LENGTH):
                ring_index = (write_index + RMS_LENGTH - lag) % RMS_LENGTH
                total = total + self._rms_squares[ring_index]
            if not math.isfinite(total):
                raise ValueError("indicator RMS window sum overflowed")
            if total != 0.0:
                next_rms = math.sqrt(total / RMS_LENGTH)
            if next_rms != 0.0:
                next_output = signal / next_rms
            if not math.isfinite(next_output):
                raise ValueError("indicator normalized output overflowed")
            published = next_output

        self._rms_squares[write_index] = square
        self._rms_next = next_rms_next
        self._rms_count = next_rms_count
        self._last_rms = next_rms
        self._last_output = next_output
        self._price2 = self._price1
        self._price1 = price
        self._long_output2 = self._long_output1
        self._long_output1 = hp1
        self._short_output2 = self._short_output1
        self._short_output1 = hp2
        self._samples_seen += 1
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
