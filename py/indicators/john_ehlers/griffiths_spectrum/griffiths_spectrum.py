"""Ehlers' January 2025 Griffiths Spectrum indicator."""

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
from ...core.outputs.heatmap import Heatmap
from .params import (
    GriffithsSpectrumParams,
    default_params,
    griffiths_spectrum_instantaneous_period_mnemonic,
    griffiths_spectrum_mnemonic,
)

SQRT_TWO: float = math.sqrt(2.0)
TWO_PI: float = 2.0 * math.pi
AGC_DECAY: float = 0.991
INITIAL_PEAK: float = 0.1
POWER_SCALE: float = 0.1
POWER_MEMORY: float = 0.9
ARRAY_LIMIT: int = 99


class SpectrumOutput(NamedTuple):
    """Normalized spectrum heatmap column and instantaneous peak period."""

    heatmap: Heatmap
    instantaneous_period: float


class SpectrumState(NamedTuple):
    """Immutable diagnostic snapshot of committed internal Griffiths LMS state."""

    accepted_samples: int
    high_pass: float
    filtered: float
    peak: float
    signal: float
    fitted_value: float
    coefficients: tuple[float, ...]
    power: tuple[float, ...]


def _validate_integer(value: object, name: str, minimum: int, maximum: int) -> int:
    if isinstance(value, bool) or not isinstance(value, int):
        raise ValueError(f"{name} must be an integer")
    if not minimum <= value <= maximum:
        raise ValueError(f"{name} must be in [{minimum}, {maximum}]")
    return value


def _validate_sample(value: object) -> float:
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        raise ValueError("input must be a real number; NaN may mark missing data")
    try:
        price = float(value)
    except (ValueError, OverflowError) as error:
        raise ValueError("input cannot be represented as a float") from error
    if math.isinf(price):
        raise ValueError("input must be finite or NaN (missing sample)")
    return price


class GriffithsSpectrum(Indicator):
    """Ehlers' January 2025 Griffiths Spectrum indicator."""

    def __init__(
        self,
        params: Optional[GriffithsSpectrumParams] = None,
    ) -> None:
        source = default_params() if params is None else params
        lower_bound = _validate_integer(
            source.lower_bound, "lower_bound", 3, ARRAY_LIMIT
        )
        upper_bound = _validate_integer(
            source.upper_bound, "upper_bound", 4, ARRAY_LIMIT
        )
        length = _validate_integer(source.length, "length", 2, ARRAY_LIMIT)
        if lower_bound >= upper_bound:
            raise ValueError("lower_bound must be less than upper_bound")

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

        self._parameters = GriffithsSpectrumParams(
            lower_bound=lower_bound,
            upper_bound=upper_bound,
            length=length,
            bar_component=source.bar_component,
            quote_component=source.quote_component,
            trade_component=source.trade_component,
        )
        self._lower_bound: int = lower_bound
        self._upper_bound: int = upper_bound
        self._length: int = length
        self._bins_count: int = upper_bound - lower_bound + 1
        self._mu: float = 1.0 / float(length)
        self._prime_count: int = max(4, length)

        hp_angle = SQRT_TWO * math.pi / upper_bound
        hp_alpha = math.exp(-hp_angle)
        self._hp2: float = 2.0 * hp_alpha * math.cos(hp_angle)
        self._hp3: float = -hp_alpha * hp_alpha
        self._hp1: float = (1.0 + self._hp2 - self._hp3) / 4.0

        ss_angle = SQRT_TWO * math.pi / lower_bound
        ss_alpha = math.exp(-ss_angle)
        self._ss2: float = 2.0 * ss_alpha * math.cos(ss_angle)
        self._ss3: float = -ss_alpha * ss_alpha
        self._ss1: float = 1.0 - self._ss2 - self._ss3

        cosines: list[tuple[float, ...]] = []
        sines: list[tuple[float, ...]] = []
        for period in range(lower_bound, upper_bound + 1):
            cosine_row: list[float] = [0.0]
            sine_row: list[float] = [0.0]
            for tap in range(1, length + 1):
                angle = (TWO_PI * tap) / period
                cosine_row.append(math.cos(angle))
                sine_row.append(math.sin(angle))
            cosines.append(tuple(cosine_row))
            sines.append(tuple(sine_row))
        self._cosines: tuple[tuple[float, ...], ...] = tuple(cosines)
        self._sines: tuple[tuple[float, ...], ...] = tuple(sines)

        self.mnemonic: str = griffiths_spectrum_mnemonic(self._parameters)
        self.description: str = f"Griffiths spectrum {self.mnemonic}"
        self._mnemonic_ip: str = griffiths_spectrum_instantaneous_period_mnemonic(
            self._parameters
        )
        self._description_ip: str = (
            f"Griffiths spectrum instantaneous period {self._mnemonic_ip}"
        )

        self._bar_func: Callable[[Bar], float] = bar_component_value(bar_comp)
        self._quote_func: Callable[[Quote], float] = quote_component_value(quote_comp)
        self._trade_func: Callable[[Trade], float] = trade_component_value(trade_comp)

        self._samples_seen: int = 0
        self._price_previous: float = 0.0
        self._price_older: float = 0.0
        self._hp_previous: float = 0.0
        self._hp_older: float = 0.0
        self._lp_previous: float = 0.0
        self._lp_older: float = 0.0
        self._peak: float = INITIAL_PEAK
        self._signal: float = 0.0
        self._xbar: float = 0.0
        self._history: list[float] = []
        self._coefficients: list[float] = []
        self._power: list[float] = []
        self._output: SpectrumOutput = self._unavailable(None)
        self.reset()

    @staticmethod
    def create(
        params: Optional[GriffithsSpectrumParams] = None,
    ) -> GriffithsSpectrum:
        """Construct an instance from validated parameters."""
        return GriffithsSpectrum(params)

    @staticmethod
    def create_default() -> GriffithsSpectrum:
        """Construct an instance using Ehlers' January 2025 article defaults."""
        return GriffithsSpectrum(default_params())

    def _unavailable(
        self, time: Optional[datetime.datetime]
    ) -> SpectrumOutput:
        return SpectrumOutput(
            Heatmap.empty(
                time,
                float(self._lower_bound),
                float(self._upper_bound),
                1.0,
            ),
            math.nan,
        )

    def reset(self) -> None:
        """Reset all streaming filter, LMS, and spectrum smoothing state."""
        self._samples_seen = 0
        self._price_previous = 0.0
        self._price_older = 0.0
        self._hp_previous = 0.0
        self._hp_older = 0.0
        self._lp_previous = 0.0
        self._lp_older = 0.0
        self._peak = INITIAL_PEAK
        self._signal = 0.0
        self._xbar = 0.0
        self._history = [0.0] * self._length
        self._coefficients = [0.0] * (self._length + 1)
        self._power = [0.0] * self._bins_count
        self._output = self._unavailable(None)

    @property
    def parameters(self) -> GriffithsSpectrumParams:
        return self._parameters

    @property
    def lower_bound(self) -> int:
        return self._lower_bound

    @property
    def upper_bound(self) -> int:
        return self._upper_bound

    @property
    def length(self) -> int:
        return self._length

    @property
    def warmup_bars(self) -> int:
        return self._prime_count - 1

    @property
    def samples_seen(self) -> int:
        return self._samples_seen

    @property
    def state(self) -> SpectrumState:
        return SpectrumState(
            self._samples_seen,
            self._hp_previous,
            self._lp_previous,
            self._peak,
            self._signal,
            self._xbar,
            tuple(self._coefficients),
            tuple(self._power),
        )

    @property
    def output(self) -> SpectrumOutput:
        current = self._output.heatmap
        cloned_heatmap = Heatmap(
            current.time,
            current.parameter_first,
            current.parameter_last,
            current.parameter_resolution,
            current.value_min,
            current.value_max,
            current.values.copy(),
        )
        return SpectrumOutput(cloned_heatmap, self._output.instantaneous_period)

    def is_primed(self) -> bool:
        return self._samples_seen >= self._prime_count

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.GRIFFITHS_SPECTRUM,
            self.mnemonic,
            self.description,
            [
                OutputText(mnemonic=self.mnemonic, description=self.description),
                OutputText(
                    mnemonic=self._mnemonic_ip, description=self._description_ip
                ),
            ],
        )

    def update(
        self,
        sample: float,
        time: Optional[datetime.datetime] = None,
    ) -> SpectrumOutput:
        price = _validate_sample(sample)
        if math.isnan(price):
            return self._unavailable(time)

        next_count = self._samples_seen + 1
        if next_count < 4:
            high_pass = 0.0
            filtered = 0.0
        else:
            high_pass = (
                self._hp1
                * (price - 2.0 * self._price_previous + self._price_older)
                + self._hp2 * self._hp_previous
                + self._hp3 * self._hp_older
            )
            filtered = (
                self._ss1 * (high_pass + self._hp_previous) / 2.0
                + self._ss2 * self._lp_previous
                + self._ss3 * self._lp_older
            )
        if not math.isfinite(high_pass) or not math.isfinite(filtered):
            raise ValueError(
                "filter calculation overflowed; input magnitude is too large"
            )

        next_peak = AGC_DECAY * self._peak
        if abs(filtered) > next_peak:
            next_peak = abs(filtered)
        next_signal = filtered / next_peak if next_peak != 0.0 else self._signal

        next_history = [next_signal] + self._history[:-1]
        window = [0.0] * (self._length + 1)
        for tap in range(1, self._length + 1):
            window[tap] = next_history[self._length - tap]

        fitted = 0.0
        for tap in range(1, self._length + 1):
            fitted += window[self._length - tap] * self._coefficients[tap]
        error_term = window[self._length] - fitted
        next_coefficients = self._coefficients.copy()
        for tap in range(1, self._length + 1):
            next_coefficients[tap] += (
                self._mu * error_term * window[self._length - tap]
            )
        if not all(math.isfinite(coefficient) for coefficient in next_coefficients):
            raise ValueError("adaptive coefficient calculation overflowed")

        raw_power: list[float] = []
        for bin_index in range(self._bins_count):
            cosine_row = self._cosines[bin_index]
            sine_row = self._sines[bin_index]
            real_part = 0.0
            imaginary_part = 0.0
            for tap in range(1, self._length + 1):
                coefficient = next_coefficients[tap]
                real_part += coefficient * cosine_row[tap]
                imaginary_part += coefficient * sine_row[tap]
            denominator = (1.0 - real_part) * (1.0 - real_part) + (
                imaginary_part * imaginary_part
            )
            if denominator <= 0.0 or not math.isfinite(denominator):
                raise ValueError(
                    "all-pole spectrum denominator is not finite and positive"
                )
            power_bin = POWER_SCALE / denominator
            if not math.isfinite(power_bin):
                raise ValueError("all-pole spectrum power overflowed")
            raw_power.append(power_bin)

        smoothed_power = [
            power_bin + POWER_MEMORY * old_bin
            for power_bin, old_bin in zip(raw_power, self._power)
        ]
        maximum_power = max(smoothed_power)
        if maximum_power != 0.0:
            smoothed_power = [
                power_bin / maximum_power for power_bin in smoothed_power
            ]
        if not all(math.isfinite(power_bin) for power_bin in smoothed_power):
            raise ValueError("normalized spectrum power overflowed")

        peak_maximum = 0.0
        peak_period = float(self._lower_bound)
        for bin_index, power_bin in enumerate(smoothed_power):
            if power_bin > peak_maximum:
                peak_maximum = power_bin
                peak_period = float(self._lower_bound + bin_index)

        self._samples_seen = next_count
        self._price_older = self._price_previous
        self._price_previous = price
        self._hp_older = self._hp_previous
        self._hp_previous = high_pass
        self._lp_older = self._lp_previous
        self._lp_previous = filtered
        self._peak = next_peak
        self._signal = next_signal
        self._xbar = fitted
        self._history = next_history
        self._coefficients = next_coefficients
        self._power = smoothed_power

        if self.is_primed():
            minimum_power = min(smoothed_power)
            maximum_cell = max(smoothed_power)
            self._output = SpectrumOutput(
                Heatmap(
                    time,
                    float(self._lower_bound),
                    float(self._upper_bound),
                    1.0,
                    minimum_power,
                    maximum_cell,
                    smoothed_power.copy(),
                ),
                peak_period,
            )
            heatmap = Heatmap(
                time,
                float(self._lower_bound),
                float(self._upper_bound),
                1.0,
                minimum_power,
                maximum_cell,
                smoothed_power.copy(),
            )
            result = SpectrumOutput(heatmap, peak_period)
        else:
            self._output = self._unavailable(time)
            result = self._unavailable(time)

        return result

    def _wrap(self, time: datetime.datetime, result: SpectrumOutput) -> Output:
        return [
            result.heatmap,
            Scalar(time, result.instantaneous_period),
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
