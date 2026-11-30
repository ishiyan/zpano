"""Ehlers' Cybernetic Oscillator (CYOSC) streaming indicator."""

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
    CyberneticOscillatorParams,
    cybernetic_oscillator_mnemonic,
    default_params,
)

PI: float = math.pi
SQRT_TWO: float = math.sqrt(2.0)
DEFAULT_HIGHPASS_LENGTH: float = 30.0
DEFAULT_LOWPASS_LENGTH: float = 20.0
MIN_PERIOD: float = 1.0
STARTUP_BARS: int = 3
RMS_LENGTH: int = 100
WARMUP_BARS: int = 99


class CyberneticOscillatorState(NamedTuple):
    """Snapshot of internal streaming state for testing and inspection."""

    samples_seen: int
    price1: float
    price2: float
    hp1: float
    hp2: float
    lp1: float
    lp2: float
    rms_count: int
    rms_next: int
    squares: tuple[float, ...]
    rms_state: float
    output_state: float
    highpass: float
    smoothed: float
    rms: float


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


def _filter_coefficients(
    period: float, is_highpass: bool
) -> tuple[float, float, float]:
    angle = SQRT_TWO * PI / period
    attenuation = math.exp(-angle)
    coeff2 = 2.0 * attenuation * math.cos(angle)
    coeff3 = -attenuation * attenuation
    coeff1 = (1.0 + coeff2 - coeff3) / 4.0 if is_highpass else 1.0 - coeff2 - coeff3
    if not (
        math.isfinite(coeff1) and math.isfinite(coeff2) and math.isfinite(coeff3)
    ):
        raise ValueError("period must yield finite filter coefficients")
    return coeff1, coeff2, coeff3


class CyberneticOscillator(Indicator):
    """Ehlers' Cybernetic Oscillator (CYOSC)."""

    def __init__(
        self, params: Optional[CyberneticOscillatorParams] = None
    ) -> None:
        source = default_params() if params is None else params
        if not isinstance(source, CyberneticOscillatorParams):
            raise ValueError("params must be a CyberneticOscillatorParams or None")

        highpass_length = _validate_real(
            source.highpass_length, "highpass_length", MIN_PERIOD
        )
        lowpass_length = _validate_real(
            source.lowpass_length, "lowpass_length", MIN_PERIOD
        )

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

        hp_coeff1, hp_coeff2, hp_coeff3 = _filter_coefficients(
            highpass_length, True
        )
        lp_coeff1, lp_coeff2, lp_coeff3 = _filter_coefficients(
            lowpass_length, False
        )

        self._parameters = CyberneticOscillatorParams(
            highpass_length=highpass_length,
            lowpass_length=lowpass_length,
            bar_component=source.bar_component,
            quote_component=source.quote_component,
            trade_component=source.trade_component,
        )
        self._highpass_length: float = highpass_length
        self._lowpass_length: float = lowpass_length
        self._hp_coeff1: float = hp_coeff1
        self._hp_coeff2: float = hp_coeff2
        self._hp_coeff3: float = hp_coeff3
        self._lp_coeff1: float = lp_coeff1
        self._lp_coeff2: float = lp_coeff2
        self._lp_coeff3: float = lp_coeff3

        mnemonic = cybernetic_oscillator_mnemonic(self._parameters)
        description = f"Cybernetic Oscillator {mnemonic}"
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
        self._hp1: float = 0.0
        self._hp2: float = 0.0
        self._lp1: float = 0.0
        self._lp2: float = 0.0
        self._squares: list[float] = [0.0] * RMS_LENGTH
        self._rms_count: int = 0
        self._rms_next: int = 0
        self._rms_state: float = 0.0
        self._output_state: float = 0.0
        self._highpass: float = 0.0
        self._smoothed: float = 0.0
        self._rms: float = math.nan
        self._current_value: float = math.nan
        self.reset()

    @staticmethod
    def create(
        params: Optional[CyberneticOscillatorParams] = None,
    ) -> CyberneticOscillator:
        """Construct an instance from validated parameters."""
        return CyberneticOscillator(params)

    @staticmethod
    def create_default() -> CyberneticOscillator:
        """Construct an instance using Ehlers' June 2025 defaults."""
        return CyberneticOscillator(default_params())

    def reset(self) -> None:
        """Reset streaming state while preserving configuration."""
        self._samples_seen = 0
        self._price1 = 0.0
        self._price2 = 0.0
        self._hp1 = 0.0
        self._hp2 = 0.0
        self._lp1 = 0.0
        self._lp2 = 0.0
        self._squares = [0.0] * RMS_LENGTH
        self._rms_count = 0
        self._rms_next = 0
        self._rms_state = 0.0
        self._output_state = 0.0
        self._highpass = 0.0
        self._smoothed = 0.0
        self._rms = math.nan
        self._current_value = math.nan

    @property
    def parameters(self) -> CyberneticOscillatorParams:
        return self._parameters

    @property
    def highpass_length(self) -> float:
        return self._highpass_length

    @property
    def lowpass_length(self) -> float:
        return self._lowpass_length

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
    def highpass(self) -> float:
        return self._highpass

    @property
    def smoothed(self) -> float:
        return self._smoothed

    @property
    def rms(self) -> float:
        return self._rms

    @property
    def state(self) -> CyberneticOscillatorState:
        return CyberneticOscillatorState(
            self._samples_seen,
            self._price1,
            self._price2,
            self._hp1,
            self._hp2,
            self._lp1,
            self._lp2,
            self._rms_count,
            self._rms_next,
            tuple(self._squares),
            self._rms_state,
            self._output_state,
            self._highpass,
            self._smoothed,
            self._rms,
        )

    def is_primed(self) -> bool:
        return self._samples_seen > WARMUP_BARS

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.CYBERNETIC_OSCILLATOR,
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
        """Consume one scalar sample and return the Cybernetic Oscillator value."""
        price = _validate_sample(sample)
        if math.isnan(price):
            return math.nan

        if self._samples_seen < STARTUP_BARS:
            highpass_output = 0.0
        else:
            second_difference = price - 2.0 * self._price1 + self._price2
            if not math.isfinite(second_difference):
                raise ValueError("highpass price difference must be finite")
            highpass_output = (
                self._hp_coeff1 * second_difference
                + self._hp_coeff2 * self._hp1
                + self._hp_coeff3 * self._hp2
            )
            if not math.isfinite(highpass_output):
                raise ValueError("highpass output must be finite")

        if self._samples_seen < STARTUP_BARS:
            lowpass_output = highpass_output
        else:
            highpass_sum = highpass_output + self._hp1
            if not math.isfinite(highpass_sum):
                raise ValueError("SuperSmoother input sum must be finite")
            lowpass_output = (
                self._lp_coeff1 * highpass_sum / 2.0
                + self._lp_coeff2 * self._lp1
                + self._lp_coeff3 * self._lp2
            )
            if not math.isfinite(lowpass_output):
                raise ValueError("SuperSmoother output must be finite")

        square = lowpass_output * lowpass_output
        if not math.isfinite(square):
            raise ValueError("squared SuperSmoother output must be finite")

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
                next_output_state = lowpass_output / next_rms_state
                if not math.isfinite(next_output_state):
                    raise ValueError(
                        "normalized Cybernetic Oscillator output must be finite"
                    )
            published = next_output_state

        self._squares[write_index] = square
        self._rms_count = updated_rms_count
        self._rms_next = updated_rms_next
        self._rms_state = next_rms_state
        self._output_state = next_output_state
        self._price2 = self._price1
        self._price1 = price
        self._hp2 = self._hp1
        self._hp1 = highpass_output
        self._lp2 = self._lp1
        self._lp1 = lowpass_output
        self._samples_seen += 1
        self._highpass = highpass_output
        self._smoothed = lowpass_output
        self._rms = rms_output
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
