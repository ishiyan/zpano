"""Ehlers' Synthetic Oscillator indicator (TASC April 2026)."""

from __future__ import annotations

import math
from typing import NamedTuple, Optional

from ....entities.bar import Bar
from ....entities.bar_component import (
    BarComponent,
    DEFAULT_BAR_COMPONENT,
    bar_component_mnemonic,
    bar_component_value,
)
from ....entities.quote import Quote
from ....entities.quote_component import (
    DEFAULT_QUOTE_COMPONENT,
    QuoteComponent,
    quote_component_mnemonic,
    quote_component_value,
)
from ....entities.scalar import Scalar
from ....entities.trade import Trade
from ....entities.trade_component import (
    DEFAULT_TRADE_COMPONENT,
    TradeComponent,
    trade_component_mnemonic,
    trade_component_value,
)
from ...core.build_metadata import OutputText, build_metadata
from ...core.identifier import Identifier
from ...core.indicator import Indicator
from ...core.line_indicator import LineIndicator
from ...core.metadata import Metadata
from ...core.output import Output
from .params import (
    SyntheticOscillatorParams,
    default_params,
    synthetic_oscillator_mnemonic,
)

PI: float = math.pi
SQRT_TWO: float = math.sqrt(2.0)
TWO_PI: float = 2.0 * PI
MIN_PERIOD: float = 1.0
HANN_LENGTH: int = 12
RMS_LENGTH: int = 100
WARMUP_BARS: int = (HANN_LENGTH - 1) + (RMS_LENGTH - 1)


class SyntheticOscillatorState(NamedTuple):
    """Immutable diagnostic snapshot of committed internal Synthetic Oscillator state."""

    hann: float
    highpass: float
    lowpass: float
    real: float
    roc: float
    imag: float
    denominator: float
    dominant_cycle: float
    bandpass: float
    phase_degrees: float
    synth: float


class _BiquadCoefficients(NamedTuple):
    b: float
    square: float
    gain: float
    kind: str


class _BiquadState(NamedTuple):
    count: int
    price1: float
    price2: float
    output1: float
    output2: float


def _make_biquad_coefficients(period: float, kind: str) -> _BiquadCoefficients:
    theta = SQRT_TWO * PI / period
    radius = math.exp(-theta)
    b = 2.0 * radius * math.cos(theta)
    square = radius * radius
    gain = (
        (1.0 - b + square) / 2.0
        if kind == "supersmoother"
        else (1.0 + b + square) / 4.0
    )
    if not (
        math.isfinite(b)
        and math.isfinite(square)
        and math.isfinite(gain)
    ):
        raise ValueError("period must yield finite second-order filter coefficients")
    return _BiquadCoefficients(b=b, square=square, gain=gain, kind=kind)


def _step_biquad(
    coefficients: _BiquadCoefficients,
    state: _BiquadState,
    price: float,
) -> tuple[float, _BiquadState]:
    if not math.isfinite(price):
        raise ValueError("biquad input must be finite")
    if state.count < 3:
        output = 0.0 if coefficients.kind == "highpass" else price
    elif coefficients.kind == "highpass":
        output = (
            coefficients.gain * (price - 2.0 * state.price1 + state.price2)
            + coefficients.b * state.output1
            - coefficients.square * state.output2
        )
    elif coefficients.kind == "supersmoother":
        output = (
            coefficients.gain * (price + state.price1)
            + coefficients.b * state.output1
            - coefficients.square * state.output2
        )
    else:
        output = (
            (1.0 - coefficients.gain) * price
            + (2.0 * coefficients.gain - coefficients.b) * state.price1
            - (coefficients.gain - coefficients.square) * state.price2
            + coefficients.b * state.output1
            - coefficients.square * state.output2
        )
    if not math.isfinite(output):
        raise ValueError("biquad output must be finite")
    next_state = _BiquadState(
        count=state.count + 1,
        price1=price,
        price2=state.price1,
        output1=output,
        output2=state.output1,
    )
    return output, next_state


def _validate_period(candidate: object, name: str) -> float:
    if isinstance(candidate, bool) or not isinstance(candidate, (int, float)):
        raise ValueError(f"{name} must be a finite real number >= 1")
    numeric = float(candidate)
    if not math.isfinite(numeric) or numeric < MIN_PERIOD:
        raise ValueError(f"{name} must be finite and at least 1")
    return numeric


def _validate_length(candidate: object) -> int:
    if isinstance(candidate, bool) or not isinstance(candidate, int) or candidate < 1:
        raise ValueError("length must be a positive integer >= 1")
    return candidate


def _validate_sample(candidate: object) -> float:
    if isinstance(candidate, bool) or not isinstance(candidate, (int, float)):
        raise ValueError("sample must be finite or NaN")
    numeric = float(candidate)
    if math.isinf(numeric):
        raise ValueError("sample must be finite or NaN")
    return numeric


def _preview_rms(
    squares: list[float],
    count: int,
    next_index: int,
    last_rms: float,
    sample: float,
) -> tuple[float, bool, float, int, int, float]:
    if not math.isfinite(sample):
        raise ValueError("RMS input must be finite")
    square = sample * sample
    if not math.isfinite(square):
        raise ValueError("squared RMS input must be finite")
    write_index = next_index
    updated_count = count + 1 if count < RMS_LENGTH else RMS_LENGTH
    updated_next = (write_index + 1) % RMS_LENGTH
    if updated_count < RMS_LENGTH:
        return math.nan, False, square, updated_count, updated_next, last_rms

    total = 0.0
    for lag in range(RMS_LENGTH):
        if lag == 0:
            term = square
        else:
            ring_index = (updated_next + RMS_LENGTH - 1 - lag) % RMS_LENGTH
            term = squares[ring_index]
        total = total + term
    if not math.isfinite(total):
        raise ValueError("RMS sum must be finite")

    updated_last_rms = math.sqrt(total / RMS_LENGTH) if total != 0.0 else last_rms
    return updated_last_rms, True, square, updated_count, updated_next, updated_last_rms


class SyntheticOscillator(Indicator):
    """Ehlers' Synthetic Oscillator bounded oscillator (SYOSC)."""

    def __init__(self, params: Optional[SyntheticOscillatorParams] = None) -> None:
        source = default_params() if params is None else params
        if not isinstance(source, SyntheticOscillatorParams):
            raise ValueError("params must be a SyntheticOscillatorParams instance")

        lower_bound = _validate_period(source.lower_bound, "lower_bound")
        upper_bound = _validate_period(source.upper_bound, "upper_bound")
        if lower_bound > upper_bound:
            raise ValueError("lower_bound must not exceed upper_bound")
        length = _validate_length(source.length)

        product = lower_bound * upper_bound
        if not math.isfinite(product):
            raise ValueError("bound product must be finite")
        midpoint = math.sqrt(product)

        resolved_bar = (
            source.bar_component
            if source.bar_component is not None
            else DEFAULT_BAR_COMPONENT
        )
        resolved_quote = (
            source.quote_component
            if source.quote_component is not None
            else DEFAULT_QUOTE_COMPONENT
        )
        resolved_trade = (
            source.trade_component
            if source.trade_component is not None
            else DEFAULT_TRADE_COMPONENT
        )

        if (
            not isinstance(resolved_bar, BarComponent)
            or bar_component_mnemonic(resolved_bar) == "??"
        ):
            raise ValueError("invalid bar_component")
        if (
            not isinstance(resolved_quote, QuoteComponent)
            or quote_component_mnemonic(resolved_quote) == "??"
        ):
            raise ValueError("invalid quote_component")
        if (
            not isinstance(resolved_trade, TradeComponent)
            or trade_component_mnemonic(resolved_trade) == "??"
        ):
            raise ValueError("invalid trade_component")

        self._lower_bound: float = lower_bound
        self._upper_bound: float = upper_bound
        self._length: int = length
        self._midpoint: float = midpoint
        self._parameters = SyntheticOscillatorParams(
            lower_bound=lower_bound,
            upper_bound=upper_bound,
            length=length,
            bar_component=source.bar_component,
            quote_component=source.quote_component,
            trade_component=source.trade_component,
        )

        self._hann_weights: tuple[float, ...] = tuple(
            1.0 - math.cos(math.radians(360.0 * count / (HANN_LENGTH + 1)))
            for count in range(1, HANN_LENGTH + 1)
        )
        hann_coefficient = 0.0
        for weight in self._hann_weights:
            hann_coefficient = hann_coefficient + weight
        self._hann_coefficient: float = hann_coefficient

        self._measurement_hp_coeffs = _make_biquad_coefficients(upper_bound, "highpass")
        self._measurement_lp_coeffs = _make_biquad_coefficients(
            lower_bound, "supersmoother"
        )
        self._timing_hp_coeffs = _make_biquad_coefficients(midpoint, "highpass")
        self._timing_lp_coeffs = _make_biquad_coefficients(midpoint, "ultimatesmoother")

        mnemonic = synthetic_oscillator_mnemonic(self._parameters)
        description = f"Synthetic Oscillator {mnemonic}"
        bar_func = bar_component_value(resolved_bar)
        quote_func = quote_component_value(resolved_quote)
        trade_func = trade_component_value(resolved_trade)
        self._line = LineIndicator(
            mnemonic,
            description,
            bar_func,
            quote_func,
            trade_func,
            self.update,
        )

        self._hann_prices: list[float] = [0.0] * HANN_LENGTH
        self._hann_count: int = 0
        self._hann_next: int = 0

        empty_biquad = _BiquadState(0, 0.0, 0.0, 0.0, 0.0)
        self._measurement_hp_state: _BiquadState = empty_biquad
        self._measurement_lp_state: _BiquadState = empty_biquad
        self._timing_hp_state: _BiquadState = empty_biquad
        self._timing_lp_state: _BiquadState = empty_biquad

        self._rms_real_squares: list[float] = [0.0] * RMS_LENGTH
        self._rms_real_count: int = 0
        self._rms_real_next: int = 0
        self._rms_real_last: float = 0.0

        self._rms_imag_squares: list[float] = [0.0] * RMS_LENGTH
        self._rms_imag_count: int = 0
        self._rms_imag_next: int = 0
        self._rms_imag_last: float = 0.0

        self._samples_seen: int = 0
        self._real: float = 0.0
        self._imag: float = 0.0
        self._dominant_cycle: float = 0.0
        self._bandpass: float = 0.0
        self._phase: float = 0.0
        self._synth: float = 0.0
        self._current_value: float = math.nan
        self._state: SyntheticOscillatorState = SyntheticOscillatorState(
            math.nan, math.nan, math.nan, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0
        )
        self.reset()

    @staticmethod
    def create(
        params: Optional[SyntheticOscillatorParams] = None,
    ) -> SyntheticOscillator:
        """Construct an instance from validated parameters."""
        return SyntheticOscillator(params)

    @staticmethod
    def create_default() -> SyntheticOscillator:
        """Construct an instance using Ehlers' April 2026 defaults."""
        return SyntheticOscillator(default_params())

    def reset(self) -> None:
        """Reset streaming state while preserving configuration."""
        self._hann_prices = [0.0] * HANN_LENGTH
        self._hann_count = 0
        self._hann_next = 0

        empty_biquad = _BiquadState(0, 0.0, 0.0, 0.0, 0.0)
        self._measurement_hp_state = empty_biquad
        self._measurement_lp_state = empty_biquad
        self._timing_hp_state = empty_biquad
        self._timing_lp_state = empty_biquad

        self._rms_real_squares = [0.0] * RMS_LENGTH
        self._rms_real_count = 0
        self._rms_real_next = 0
        self._rms_real_last = 0.0

        self._rms_imag_squares = [0.0] * RMS_LENGTH
        self._rms_imag_count = 0
        self._rms_imag_next = 0
        self._rms_imag_last = 0.0

        self._samples_seen = 0
        self._real = 0.0
        self._imag = 0.0
        self._dominant_cycle = 0.0
        self._bandpass = 0.0
        self._phase = 0.0
        self._synth = 0.0
        self._current_value = math.nan
        self._state = SyntheticOscillatorState(
            math.nan, math.nan, math.nan, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0
        )

    @property
    def parameters(self) -> SyntheticOscillatorParams:
        return self._parameters

    @property
    def lower_bound(self) -> float:
        return self._lower_bound

    @property
    def upper_bound(self) -> float:
        return self._upper_bound

    @property
    def length(self) -> int:
        return self._length

    @property
    def midpoint(self) -> float:
        return self._midpoint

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
    def state(self) -> SyntheticOscillatorState:
        return self._state

    def is_primed(self) -> bool:
        return self._rms_real_count == RMS_LENGTH and self._rms_imag_count == RMS_LENGTH

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.SYNTHETIC_OSCILLATOR,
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
        """Consume one scalar sample and return the Synthetic Oscillator value."""
        price = _validate_sample(sample)
        if math.isnan(price):
            return math.nan

        old_real = self._real
        old_imag = self._imag
        old_bandpass = self._bandpass
        old_synth = self._synth

        hann_write_index = self._hann_next
        next_hann_count = (
            self._hann_count + 1 if self._hann_count < HANN_LENGTH else HANN_LENGTH
        )
        next_hann_next = (hann_write_index + 1) % HANN_LENGTH
        hann_primed = next_hann_count == HANN_LENGTH

        hann_value = math.nan
        if hann_primed:
            hann_total = 0.0
            for lag, weight in enumerate(self._hann_weights):
                if lag == 0:
                    sample_at_lag = price
                else:
                    ring_index = (next_hann_next + HANN_LENGTH - 1 - lag) % HANN_LENGTH
                    sample_at_lag = self._hann_prices[ring_index]
                hann_total = hann_total + weight * sample_at_lag
            hann_value = hann_total / self._hann_coefficient
            if not math.isfinite(hann_value):
                raise ValueError("Hann output must be finite")

        highpass_value = math.nan
        lowpass_value = math.nan
        next_measurement_hp = self._measurement_hp_state
        next_measurement_lp = self._measurement_lp_state
        rms_real_write_square: Optional[float] = None
        next_rms_real_count = self._rms_real_count
        next_rms_real_next = self._rms_real_next
        next_rms_real_last = self._rms_real_last
        next_real = old_real

        if hann_primed:
            highpass_value, next_measurement_hp = _step_biquad(
                self._measurement_hp_coeffs, self._measurement_hp_state, hann_value
            )
            lowpass_value, next_measurement_lp = _step_biquad(
                self._measurement_lp_coeffs, self._measurement_lp_state, highpass_value
            )
            (
                rms_real_value,
                rms_real_primed,
                rms_real_write_square,
                next_rms_real_count,
                next_rms_real_next,
                next_rms_real_last,
            ) = _preview_rms(
                self._rms_real_squares,
                self._rms_real_count,
                self._rms_real_next,
                self._rms_real_last,
                lowpass_value,
            )
            if rms_real_primed and rms_real_value != 0.0:
                next_real = lowpass_value / rms_real_value
                if not math.isfinite(next_real):
                    raise ValueError("normalized real channel must be finite")

        roc = next_real - old_real
        if not math.isfinite(roc):
            raise ValueError("real rate of change must be finite")

        (
            qrms_value,
            rms_imag_primed,
            rms_imag_write_square,
            next_rms_imag_count,
            next_rms_imag_next,
            next_rms_imag_last,
        ) = _preview_rms(
            self._rms_imag_squares,
            self._rms_imag_count,
            self._rms_imag_next,
            self._rms_imag_last,
            roc,
        )
        next_imag = old_imag
        if rms_imag_primed and qrms_value != 0.0:
            next_imag = roc / qrms_value
            if not math.isfinite(next_imag):
                raise ValueError("normalized imaginary channel must be finite")

        denominator = (next_real - old_real) * next_imag - (
            next_imag - old_imag
        ) * next_real
        if not math.isfinite(denominator):
            raise ValueError("cycle denominator must be finite")

        next_dominant_cycle = self._dominant_cycle
        if denominator != 0.0:
            energy = next_real * next_real + next_imag * next_imag
            if not math.isfinite(energy):
                raise ValueError("phasor energy must be finite")
            next_dominant_cycle = TWO_PI * energy / denominator
            if math.isnan(next_dominant_cycle):
                raise ValueError("dominant cycle estimate must not be NaN")
        if next_dominant_cycle < self._lower_bound:
            next_dominant_cycle = self._lower_bound
        if next_dominant_cycle > self._upper_bound:
            next_dominant_cycle = self._upper_bound

        timing_highpass, next_timing_hp = _step_biquad(
            self._timing_hp_coeffs, self._timing_hp_state, price
        )
        bandpass_value, next_timing_lp = _step_biquad(
            self._timing_lp_coeffs, self._timing_lp_state, timing_highpass
        )

        next_phase = self._phase + 360.0 / next_dominant_cycle
        if not math.isfinite(next_phase):
            raise ValueError("phase angle must be finite")
        if bandpass_value > 0.0 and old_bandpass <= 0.0:
            next_phase = 180.0 / next_dominant_cycle
        if bandpass_value < 0.0 and old_bandpass >= 0.0:
            next_phase = 180.0 + 180.0 / next_dominant_cycle

        synth_value = math.sin(math.radians(next_phase))
        if 0.0 < next_phase < 90.0 and synth_value < old_synth:
            synth_value = old_synth
        if 180.0 < next_phase < 270.0 and synth_value > old_synth:
            synth_value = old_synth

        # Commit all stages atomically after every arithmetic check succeeds.
        self._hann_prices[hann_write_index] = price
        self._hann_count = next_hann_count
        self._hann_next = next_hann_next

        self._measurement_hp_state = next_measurement_hp
        self._measurement_lp_state = next_measurement_lp
        if rms_real_write_square is not None:
            self._rms_real_squares[self._rms_real_next] = rms_real_write_square
            self._rms_real_count = next_rms_real_count
            self._rms_real_next = next_rms_real_next
            self._rms_real_last = next_rms_real_last

        self._rms_imag_squares[self._rms_imag_next] = rms_imag_write_square
        self._rms_imag_count = next_rms_imag_count
        self._rms_imag_next = next_rms_imag_next
        self._rms_imag_last = next_rms_imag_last

        self._timing_hp_state = next_timing_hp
        self._timing_lp_state = next_timing_lp

        self._real = next_real
        self._imag = next_imag
        self._dominant_cycle = next_dominant_cycle
        self._bandpass = bandpass_value
        self._phase = next_phase
        self._synth = synth_value
        self._samples_seen += 1

        self._state = SyntheticOscillatorState(
            hann_value,
            highpass_value,
            lowpass_value,
            next_real,
            roc,
            next_imag,
            denominator,
            next_dominant_cycle,
            bandpass_value,
            next_phase,
            synth_value,
        )

        published = synth_value if self.is_primed() else math.nan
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
