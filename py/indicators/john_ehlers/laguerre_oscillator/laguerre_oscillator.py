"""Ehlers' Laguerre Oscillator (LGOSC) streaming indicator."""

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
    LaguerreOscillatorParams,
    default_params,
    laguerre_oscillator_mnemonic,
)

PI: float = math.pi
SQRT_TWO: float = math.sqrt(2.0)
MIN_LENGTH: float = 1.0
PASSTHROUGH_COUNT: int = 3
RMS_LENGTH: int = 100
WARMUP_BARS: int = RMS_LENGTH - 1


class LaguerreOscillatorState(NamedTuple):
    """Immutable diagnostic snapshot of committed internal Laguerre Oscillator state."""

    accepted_samples: int
    price1: float
    price2: float
    output1: float
    output2: float
    l0: float
    l1: float
    signal: float
    rms_count: int
    rms_next: int
    squares: tuple[float, ...]
    rms_state: float
    output_state: float
    rms: float


def _validate_length(candidate: object) -> float:
    if isinstance(candidate, bool) or not isinstance(candidate, (int, float)):
        raise ValueError("length must be a finite real >= 1.0")
    try:
        numeric = float(candidate)
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError("length must be a finite real >= 1.0") from error
    if not math.isfinite(numeric) or numeric < MIN_LENGTH:
        raise ValueError("length must be a finite real >= 1.0")
    return numeric


def _validate_gamma(candidate: object) -> float:
    if isinstance(candidate, bool) or not isinstance(candidate, (int, float)):
        raise ValueError("gamma must be a finite real in [0.0, 1.0)")
    try:
        numeric = float(candidate)
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError("gamma must be a finite real in [0.0, 1.0)") from error
    if not math.isfinite(numeric) or not 0.0 <= numeric < 1.0:
        raise ValueError("gamma must be a finite real in [0.0, 1.0)")
    return numeric


def _validate_sample(candidate: object) -> float:
    if isinstance(candidate, bool) or not isinstance(candidate, (int, float)):
        raise ValueError("sample must be finite or NaN")
    try:
        numeric = float(candidate)
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError("sample must be finite or NaN") from error
    if math.isinf(numeric):
        raise ValueError("sample must be finite or NaN")
    return numeric


def _ultimate_smoother_coefficients(period: float) -> tuple[float, float, float]:
    angle = SQRT_TWO * PI / period
    attenuation = math.exp(-angle)
    coeff2 = 2.0 * attenuation * math.cos(angle)
    coeff3 = -attenuation * attenuation
    coeff1 = (1.0 + coeff2 - coeff3) / 4.0
    if not (
        math.isfinite(coeff1) and math.isfinite(coeff2) and math.isfinite(coeff3)
    ):
        raise ValueError("length must yield finite Ultimate Smoother coefficients")
    return coeff1, coeff2, coeff3


class LaguerreOscillator(Indicator):
    """Ehlers' July 2025 Laguerre Oscillator (LGOSC)."""

    def __init__(
        self, params: Optional[LaguerreOscillatorParams] = None
    ) -> None:
        source = default_params() if params is None else params
        if not isinstance(source, LaguerreOscillatorParams):
            raise ValueError("params must be a LaguerreOscillatorParams or None")

        length = _validate_length(source.length)
        gamma = _validate_gamma(source.gamma)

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

        coeff1, coeff2, coeff3 = _ultimate_smoother_coefficients(length)

        self._parameters = LaguerreOscillatorParams(
            length=length,
            gamma=gamma,
            bar_component=source.bar_component,
            quote_component=source.quote_component,
            trade_component=source.trade_component,
        )
        self._length: float = length
        self._gamma: float = gamma
        self._c1: float = coeff1
        self._c2: float = coeff2
        self._c3: float = coeff3

        mnemonic = laguerre_oscillator_mnemonic(self._parameters)
        description = f"Laguerre Oscillator {mnemonic}"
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
        self._output1: float = 0.0
        self._output2: float = 0.0
        self._l0: float = 0.0
        self._l1: float = 0.0
        self._signal: float = 0.0
        self._squares: list[float] = [0.0] * RMS_LENGTH
        self._rms_count: int = 0
        self._rms_next: int = 0
        self._rms_state: float = 0.0
        self._output_state: float = 0.0
        self._rms: float = math.nan
        self._current_value: float = math.nan
        self.reset()

    @staticmethod
    def create(
        params: Optional[LaguerreOscillatorParams] = None,
    ) -> LaguerreOscillator:
        """Construct an instance from validated parameters."""
        return LaguerreOscillator(params)

    @staticmethod
    def create_default() -> LaguerreOscillator:
        """Construct an instance with Ehlers' July 2025 defaults."""
        return LaguerreOscillator(default_params())

    def reset(self) -> None:
        """Clear all streaming state while preserving configuration and coefficients."""
        self._samples_seen = 0
        self._price1 = 0.0
        self._price2 = 0.0
        self._output1 = 0.0
        self._output2 = 0.0
        self._l0 = 0.0
        self._l1 = 0.0
        self._signal = 0.0
        self._squares = [0.0] * RMS_LENGTH
        self._rms_count = 0
        self._rms_next = 0
        self._rms_state = 0.0
        self._output_state = 0.0
        self._rms = math.nan
        self._current_value = math.nan

    @property
    def parameters(self) -> LaguerreOscillatorParams:
        return LaguerreOscillatorParams(
            length=self._length,
            gamma=self._gamma,
            bar_component=self._parameters.bar_component,
            quote_component=self._parameters.quote_component,
            trade_component=self._parameters.trade_component,
        )

    @property
    def length(self) -> float:
        return self._length

    @property
    def gamma(self) -> float:
        return self._gamma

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
    def l0(self) -> float:
        return self._l0

    @property
    def l1(self) -> float:
        return self._l1

    @property
    def signal(self) -> float:
        return self._signal

    @property
    def rms(self) -> float:
        return self._rms

    @property
    def state(self) -> LaguerreOscillatorState:
        return LaguerreOscillatorState(
            accepted_samples=self._samples_seen,
            price1=self._price1,
            price2=self._price2,
            output1=self._output1,
            output2=self._output2,
            l0=self._l0,
            l1=self._l1,
            signal=self._signal,
            rms_count=self._rms_count,
            rms_next=self._rms_next,
            squares=tuple(self._squares),
            rms_state=self._rms_state,
            output_state=self._output_state,
            rms=self._rms,
        )

    def is_primed(self) -> bool:
        return self._samples_seen > WARMUP_BARS

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.LAGUERRE_OSCILLATOR,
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
        """Consume one scalar sample and return the Laguerre Oscillator value."""
        price = _validate_sample(sample)
        if math.isnan(price):
            return math.nan

        if self._samples_seen < PASSTHROUGH_COUNT:
            next_l0 = price
        else:
            next_l0 = (
                (1.0 - self._c1) * price
                + (2.0 * self._c1 - self._c2) * self._price1
                - (self._c1 + self._c3) * self._price2
                + self._c2 * self._output1
                + self._c3 * self._output2
            )
            if not math.isfinite(next_l0):
                raise ValueError("Ultimate Smoother output must be finite")

        gamma = self._gamma
        next_l1 = -gamma * next_l0 + self._l0 + gamma * self._l1
        if not math.isfinite(next_l1):
            raise ValueError("Laguerre allpass stage output must be finite")

        next_signal = next_l0 - next_l1
        if not math.isfinite(next_signal):
            raise ValueError("Laguerre oscillator difference must be finite")

        square = next_signal * next_signal
        if not math.isfinite(square):
            raise ValueError("squared Laguerre oscillator difference must be finite")

        write_index = self._rms_next
        updated_rms_count = (
            RMS_LENGTH
            if self._rms_count >= RMS_LENGTH
            else self._rms_count + 1
        )
        updated_rms_next = (write_index + 1) % RMS_LENGTH

        next_rms_state = self._rms_state
        next_output_state = self._output_state
        rms_output = math.nan
        published = math.nan

        if updated_rms_count == RMS_LENGTH:
            sum_squares = 0.0 + square
            for lag in range(1, RMS_LENGTH):
                ring_index = (write_index + RMS_LENGTH - lag) % RMS_LENGTH
                sum_squares = sum_squares + self._squares[ring_index]
            if not math.isfinite(sum_squares):
                raise ValueError("RMS squared sum must be finite")

            if sum_squares != 0.0:
                next_rms_state = math.sqrt(sum_squares / float(RMS_LENGTH))
            rms_output = next_rms_state

            if next_rms_state != 0.0:
                candidate_output = next_signal / next_rms_state
                if not math.isfinite(candidate_output):
                    raise ValueError(
                        "normalized Laguerre Oscillator output must be finite"
                    )
                next_output_state = candidate_output
            published = next_output_state

        self._squares[write_index] = square
        self._rms_count = updated_rms_count
        self._rms_next = updated_rms_next
        self._rms_state = next_rms_state
        self._output_state = next_output_state
        self._price2 = self._price1
        self._price1 = price
        self._output2 = self._output1
        self._output1 = next_l0
        self._l0 = next_l0
        self._l1 = next_l1
        self._signal = next_signal
        self._rms = rms_output
        self._current_value = published
        self._samples_seen += 1
        return published

    def update_scalar(self, sample: Scalar) -> Output:
        return self._line.update_scalar(sample)

    def update_bar(self, sample: Bar) -> Output:
        return self._line.update_bar(sample)

    def update_quote(self, sample: Quote) -> Output:
        return self._line.update_quote(sample)

    def update_trade(self, sample: Trade) -> Output:
        return self._line.update_trade(sample)
