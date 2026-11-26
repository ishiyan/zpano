"""Ehlers' March 2008 Filter Bank Spectrum indicator."""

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
from ...core.output import Output
from ...core.outputs.heatmap import Heatmap
from .params import (
    FilterBankSpectrumParams,
    default_params,
    filter_bank_spectrum_cosine_mnemonic,
    filter_bank_spectrum_dominant_cycle_mnemonic,
    filter_bank_spectrum_mnemonic,
    filter_bank_spectrum_sine_mnemonic,
)

TWO_PI: float = 2.0 * math.pi
FOUR_PI: float = 4.0 * math.pi
LOG_TEN: float = math.log(10.0)
DB_CAP: float = 20.0
CENTROID_DB_LIMIT: float = 3.0
DOMINANT_CYCLE_FLOOR: float = 8.0
DOMINANT_CYCLE_FALLBACK: float = 20.0
INITIAL_DELTA: float = 0.1


class SpectrumOutput(NamedTuple):
    """Spectrum heatmap column, dominant cycle, and tuned sine/cosine per observation."""

    heatmap: Heatmap
    dominant_cycle: float
    sine: float
    cosine: float


class SpectrumState(NamedTuple):
    """Immutable diagnostic snapshot of committed internal filter-bank state."""

    high_pass: float
    smoothed_high_pass: float
    delta: float
    centroid: float
    tuned_period: float
    sine: float
    cosine: float
    amplitudes: tuple[float, ...]
    decibels: tuple[float, ...]


def _validate_integer(value: object, name: str, minimum: int) -> int:
    if isinstance(value, bool) or not isinstance(value, int) or value < minimum:
        raise ValueError(f"{name} must be an integer >= {minimum}")
    return value


def _validate_real_above(value: object, name: str, lower_bound: float) -> float:
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        raise ValueError(f"{name} must be a finite real number > {lower_bound}")
    try:
        number = float(value)
    except (ValueError, OverflowError) as error:
        raise ValueError(
            f"{name} must be a finite real number > {lower_bound}"
        ) from error
    if not math.isfinite(number) or number <= lower_bound:
        raise ValueError(f"{name} must be a finite real number > {lower_bound}")
    return number


def _validate_bandwidth(value: object) -> float:
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        raise ValueError("bandwidth must be a finite real number in (0, 0.5]")
    try:
        number = float(value)
    except (ValueError, OverflowError) as error:
        raise ValueError("bandwidth must be a finite real number in (0, 0.5]") from error
    if not math.isfinite(number) or not 0.0 < number <= 0.5:
        raise ValueError("bandwidth must be a finite real number in (0, 0.5]")
    return number


def _validate_sample(value: object) -> float:
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        raise ValueError("input must be a real number; NaN may mark missing data")
    try:
        price = float(value)
    except (ValueError, OverflowError) as error:
        raise ValueError("input cannot be represented as a float") from error
    if math.isinf(price):
        raise ValueError("input must not be infinite")
    return price


def _channel_alpha(period: float, delta: float) -> float:
    cosine_term = math.cos(FOUR_PI * delta / period)
    if cosine_term == 0.0:
        return math.nan
    gamma = 1.0 / cosine_term
    radicand = gamma * gamma - 1.0
    if radicand < 0.0:
        return math.nan
    return gamma - math.sqrt(radicand)


class FilterBankSpectrum(Indicator):
    """Ehlers' March 2008 Filter Bank Spectrum (FBS)."""

    def __init__(
        self,
        params: Optional[FilterBankSpectrumParams] = None,
    ) -> None:
        source = default_params() if params is None else params

        first = _validate_integer(source.min_period, "min_period", 8)
        last = _validate_integer(source.max_period, "max_period", first)
        centroid_first = _validate_integer(
            source.centroid_min_period, "centroid_min_period", first
        )
        if centroid_first > last:
            raise ValueError("centroid_min_period must not exceed max_period")
        median_length = _validate_integer(source.median_length, "median_length", 1)
        highpass_period = _validate_real_above(
            source.highpass_period, "highpass_period", 4.0
        )
        bandwidth = _validate_bandwidth(source.bandwidth)

        omega = TWO_PI / highpass_period
        cosine_omega = math.cos(omega)
        if cosine_omega == 0.0:
            raise ValueError("highpass_period produces a singular high-pass pole")
        highpass_alpha = (1.0 - math.sin(omega)) / cosine_omega
        if not math.isfinite(highpass_alpha):
            raise ValueError("highpass_period must produce a finite high-pass pole")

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

        self._parameters = FilterBankSpectrumParams(
            min_period=first,
            max_period=last,
            centroid_min_period=centroid_first,
            highpass_period=highpass_period,
            median_length=median_length,
            bandwidth=bandwidth,
            bar_component=source.bar_component,
            quote_component=source.quote_component,
            trade_component=source.trade_component,
        )
        self._periods: tuple[int, ...] = tuple(range(first, last + 1))
        self._highpass_alpha: float = highpass_alpha
        self._betas: tuple[float, ...] = tuple(
            math.cos(TWO_PI / period) for period in self._periods
        )
        self._warmup_bars: int = max(6, median_length - 1)

        self.mnemonic: str = filter_bank_spectrum_mnemonic(self._parameters)
        self.description: str = f"Filter bank spectrum {self.mnemonic}"
        self._mnemonic_dc: str = filter_bank_spectrum_dominant_cycle_mnemonic(
            self._parameters
        )
        self._description_dc: str = (
            f"Filter bank spectrum dominant cycle {self._mnemonic_dc}"
        )
        self._mnemonic_sine: str = filter_bank_spectrum_sine_mnemonic(self._parameters)
        self._description_sine: str = (
            f"Filter bank spectrum sine {self._mnemonic_sine}"
        )
        self._mnemonic_cosine: str = filter_bank_spectrum_cosine_mnemonic(
            self._parameters
        )
        self._description_cosine: str = (
            f"Filter bank spectrum cosine {self._mnemonic_cosine}"
        )

        self._bar_func: Callable[[Bar], float] = bar_component_value(bar_comp)
        self._quote_func: Callable[[Quote], float] = quote_component_value(quote_comp)
        self._trade_func: Callable[[Trade], float] = trade_component_value(trade_comp)

        self._samples_seen: int = 0
        self._previous_price: float = 0.0
        self._highpass_history: list[float] = []
        self._smoothed_high_pass: float = 0.0
        self._old_inphase: list[float] = []
        self._older_inphase: list[float] = []
        self._old_quadrature: list[float] = []
        self._older_quadrature: list[float] = []
        self._old_real: list[float] = []
        self._older_real: list[float] = []
        self._old_imag: list[float] = []
        self._older_imag: list[float] = []
        self._amplitudes: list[float] = []
        self._decibels: list[float] = []
        self._centroid: float = 0.0
        self._centroid_history: list[float] = []
        self._tuned_period: float = 0.0
        self._delta: float = INITIAL_DELTA
        self._sine: float = 0.0
        self._older_sine: float = 0.0
        self._cosine: float = 0.0
        self._output: SpectrumOutput = self._unavailable(None)
        self.reset()

    @staticmethod
    def create(
        params: Optional[FilterBankSpectrumParams] = None,
    ) -> FilterBankSpectrum:
        """Construct an instance from validated parameters."""
        return FilterBankSpectrum(params)

    @staticmethod
    def create_default() -> FilterBankSpectrum:
        """Construct an instance using Ehlers' March 2008 article defaults."""
        return FilterBankSpectrum(default_params())

    @property
    def parameters(self) -> FilterBankSpectrumParams:
        return self._parameters

    @property
    def min_period(self) -> int:
        return self._parameters.min_period

    @property
    def max_period(self) -> int:
        return self._parameters.max_period

    @property
    def highpass_alpha(self) -> float:
        return self._highpass_alpha

    @property
    def warmup_bars(self) -> int:
        return self._warmup_bars

    @property
    def samples_seen(self) -> int:
        return self._samples_seen

    @property
    def state(self) -> SpectrumState:
        return SpectrumState(
            self._highpass_history[0],
            self._smoothed_high_pass,
            self._delta,
            self._centroid,
            self._tuned_period,
            self._sine,
            self._cosine,
            tuple(self._amplitudes),
            tuple(self._decibels),
        )

    @property
    def output(self) -> SpectrumOutput:
        return self._output

    def _unavailable(self, time: Any) -> SpectrumOutput:
        return SpectrumOutput(
            Heatmap.empty(
                time,
                float(self._parameters.min_period),
                float(self._parameters.max_period),
                1.0,
            ),
            math.nan,
            math.nan,
            math.nan,
        )

    def reset(self) -> None:
        """Reset all streaming state while preserving configuration."""
        channel_count = len(self._periods)
        self._samples_seen = 0
        self._previous_price = 0.0
        self._highpass_history = [0.0] * 6
        self._smoothed_high_pass = 0.0
        self._old_inphase = [0.0] * channel_count
        self._older_inphase = [0.0] * channel_count
        self._old_quadrature = [0.0] * channel_count
        self._older_quadrature = [0.0] * channel_count
        self._old_real = [0.0] * channel_count
        self._older_real = [0.0] * channel_count
        self._old_imag = [0.0] * channel_count
        self._older_imag = [0.0] * channel_count
        self._amplitudes = [0.0] * channel_count
        self._decibels = [0.0] * channel_count
        self._centroid = 0.0
        self._centroid_history = [0.0] * self._parameters.median_length
        self._tuned_period = 0.0
        self._delta = INITIAL_DELTA
        self._sine = 0.0
        self._older_sine = 0.0
        self._cosine = 0.0
        self._output = self._unavailable(None)

    def is_primed(self) -> bool:
        """Return whether the filter bank and median window have warmed up."""
        return self._samples_seen > self._warmup_bars

    def metadata(self) -> Metadata:
        """Describe the indicator and its heatmap, dominant cycle, sine, and cosine outputs."""
        return build_metadata(
            Identifier.FILTER_BANK_SPECTRUM,
            self.mnemonic,
            self.description,
            [
                OutputText(mnemonic=self.mnemonic, description=self.description),
                OutputText(
                    mnemonic=self._mnemonic_dc, description=self._description_dc
                ),
                OutputText(
                    mnemonic=self._mnemonic_sine, description=self._description_sine
                ),
                OutputText(
                    mnemonic=self._mnemonic_cosine, description=self._description_cosine
                ),
            ],
        )

    def update(self, sample: float, time: Any = None) -> SpectrumOutput:
        """Consume one scalar price and return a SpectrumOutput snapshot."""
        price = _validate_sample(sample)
        if math.isnan(price):
            return self._unavailable(time)

        bar_number = self._samples_seen + 1
        high_pass = (
            0.5 * (1.0 + self._highpass_alpha) * (price - self._previous_price)
            + self._highpass_alpha * self._highpass_history[0]
        )
        smooth = (
            high_pass
            + 2.0 * self._highpass_history[0]
            + 3.0 * self._highpass_history[1]
            + 3.0 * self._highpass_history[2]
            + 2.0 * self._highpass_history[3]
            + self._highpass_history[4]
        ) / 12.0
        if bar_number < 7:
            smooth = price - self._previous_price
        if bar_number == 1:
            smooth = 0.0

        delta = max(self._parameters.bandwidth, -0.015 * bar_number + 0.5)
        channel_count = len(self._periods)
        current_inphase = [0.0] * channel_count
        current_quadrature = [0.0] * channel_count
        real_parts = [0.0] * channel_count
        imag_parts = [0.0] * channel_count
        powers = [0.0] * channel_count
        if bar_number > 6:
            for channel_index, period in enumerate(self._periods):
                alpha = _channel_alpha(float(period), delta)
                beta = self._betas[channel_index]
                current_inphase[channel_index] = smooth
                current_quadrature[channel_index] = (period / TWO_PI) * (
                    smooth - self._smoothed_high_pass
                )
                real_parts[channel_index] = (
                    0.5
                    * (1.0 - alpha)
                    * (
                        current_inphase[channel_index]
                        - self._older_inphase[channel_index]
                    )
                    + beta * (1.0 + alpha) * self._old_real[channel_index]
                    - alpha * self._older_real[channel_index]
                )
                imag_parts[channel_index] = (
                    0.5
                    * (1.0 - alpha)
                    * (
                        current_quadrature[channel_index]
                        - self._older_quadrature[channel_index]
                    )
                    + beta * (1.0 + alpha) * self._old_imag[channel_index]
                    - alpha * self._older_imag[channel_index]
                )
                powers[channel_index] = (
                    real_parts[channel_index] * real_parts[channel_index]
                    + imag_parts[channel_index] * imag_parts[channel_index]
                )

        maximum = max(powers)
        next_decibels = self._decibels.copy()
        for channel_index in range(channel_count):
            if maximum != 0.0 and powers[channel_index] / maximum > 0.0:
                next_decibels[channel_index] = (
                    -10.0
                    * math.log(0.01 / (1.0 - 0.99 * powers[channel_index] / maximum))
                    / LOG_TEN
                )
            if next_decibels[channel_index] > DB_CAP:
                next_decibels[channel_index] = DB_CAP

        numerator = 0.0
        denominator = 0.0
        next_centroid = self._centroid
        for channel_index, period in enumerate(self._periods):
            if period >= self._parameters.centroid_min_period:
                if next_decibels[channel_index] <= CENTROID_DB_LIMIT:
                    weight = DB_CAP - next_decibels[channel_index]
                    numerator += period * weight
                    denominator += weight
                if denominator != 0.0:
                    next_centroid = numerator / denominator

        median_length = self._parameters.median_length
        next_centroid_history = [next_centroid] + self._centroid_history[
            : median_length - 1
        ]
        ordered = sorted(next_centroid_history)
        middle = median_length // 2
        dominant = (
            ordered[middle]
            if median_length % 2 != 0
            else (ordered[middle - 1] + ordered[middle]) / 2.0
        )
        if dominant < DOMINANT_CYCLE_FLOOR:
            dominant = DOMINANT_CYCLE_FALLBACK

        tuned_alpha = _channel_alpha(dominant, delta)
        tuned_beta = math.cos(TWO_PI / dominant)
        next_sine = (
            0.5 * (1.0 - tuned_alpha) * (smooth - self._smoothed_high_pass)
            + tuned_beta * (1.0 + tuned_alpha) * self._sine
            - tuned_alpha * self._older_sine
        )
        next_cosine = (dominant / TWO_PI) * (next_sine - self._sine)

        candidates = (
            [high_pass, smooth, next_centroid, dominant, next_sine, next_cosine]
            + current_quadrature
            + real_parts
            + imag_parts
            + powers
            + next_decibels
        )
        if not all(math.isfinite(item) for item in candidates):
            raise ValueError(
                "input causes non-finite filter arithmetic; state was not changed"
            )

        self._older_inphase = self._old_inphase
        self._old_inphase = current_inphase
        self._older_quadrature = self._old_quadrature
        self._old_quadrature = current_quadrature
        self._older_real = self._old_real
        self._old_real = real_parts
        self._older_imag = self._old_imag
        self._old_imag = imag_parts
        self._amplitudes = powers
        self._decibels = next_decibels
        self._highpass_history = [high_pass] + self._highpass_history[:5]
        self._smoothed_high_pass = smooth
        self._previous_price = price
        self._centroid = next_centroid
        self._centroid_history = next_centroid_history
        self._tuned_period = dominant
        self._delta = delta
        self._older_sine = self._sine
        self._sine = next_sine
        self._cosine = next_cosine
        self._samples_seen = bar_number

        if self.is_primed():
            heatmap = Heatmap(
                time,
                float(self._parameters.min_period),
                float(self._parameters.max_period),
                1.0,
                min(next_decibels),
                max(next_decibels),
                next_decibels.copy(),
            )
            result = SpectrumOutput(heatmap, dominant, next_sine, next_cosine)
        else:
            result = self._unavailable(time)

        self._output = result
        return result

    def _wrap(self, time: datetime.datetime, result: SpectrumOutput) -> Output:
        return [
            result.heatmap,
            Scalar(time, result.dominant_cycle),
            Scalar(time, result.sine),
            Scalar(time, result.cosine),
        ]

    def update_scalar(self, sample: Scalar) -> Output:
        return self._wrap(sample.time, self.update(sample.value, sample.time))

    def update_bar(self, sample: Bar) -> Output:
        return self._wrap(
            sample.time, self.update(self._bar_func(sample), sample.time)
        )

    def update_quote(self, sample: Quote) -> Output:
        return self._wrap(
            sample.time, self.update(self._quote_func(sample), sample.time)
        )

    def update_trade(self, sample: Trade) -> Output:
        return self._wrap(
            sample.time, self.update(self._trade_func(sample), sample.time)
        )
