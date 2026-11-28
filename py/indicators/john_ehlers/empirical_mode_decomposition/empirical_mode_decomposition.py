"""Ehlers and Way's Empirical Mode Decomposition (TASC March 2010)."""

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
    EmpiricalModeDecompositionParams,
    default_params,
    empirical_mode_decomposition_average_peak_mnemonic,
    empirical_mode_decomposition_average_valley_mnemonic,
    empirical_mode_decomposition_fraction_average_peak_mnemonic,
    empirical_mode_decomposition_fraction_average_valley_mnemonic,
    empirical_mode_decomposition_mnemonic,
)

PEAK_AVERAGE_LENGTH: int = 50


class DecompositionOutput(NamedTuple):
    """Five scalar outputs emitted per sample by EmpiricalModeDecomposition."""

    trend: float
    average_peak: float
    fraction_average_peak: float
    average_valley: float
    fraction_average_valley: float


class DecompositionState(NamedTuple):
    """Immutable diagnostic snapshot of committed internal EMD state."""

    accepted_samples: int
    band_pass: float
    peak: float
    valley: float


def _unavailable_output() -> DecompositionOutput:
    return DecompositionOutput(math.nan, math.nan, math.nan, math.nan, math.nan)


def _validate_period(value: object) -> int:
    if isinstance(value, bool) or not isinstance(value, int) or value < 3:
        raise ValueError("period must be an integer >= 3")
    return value


def _validate_real(value: object, name: str) -> float:
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        raise ValueError(f"{name} must be a finite real number")
    try:
        numeric = float(value)
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError(f"{name} must be a finite real number") from error
    if not math.isfinite(numeric):
        raise ValueError(f"{name} must be a finite real number")
    return numeric


def _validate_sample(value: object) -> float:
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        raise ValueError("input must be a real number; NaN may mark missing data")
    try:
        price = float(value)
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError("input must be finite or NaN") from error
    if math.isinf(price):
        raise ValueError("input must be finite or NaN")
    return price


def _window_average(
    newest_value: float,
    ring: list[float],
    head: int,
    length: int,
    prospective_count: int,
) -> float:
    if prospective_count < length:
        return math.nan
    total = 0.0
    total += newest_value
    cursor = head
    for _ in range(1, length):
        cursor = length - 1 if cursor == 0 else cursor - 1
        total += ring[cursor]
    if not math.isfinite(total):
        raise ValueError("moving-average arithmetic overflowed")
    return total / length


class EmpiricalModeDecomposition(Indicator):
    """Ehlers and Way's causal Empirical Mode Decomposition indicator."""

    def __init__(
        self,
        params: Optional[EmpiricalModeDecompositionParams] = None,
    ) -> None:
        source = default_params() if params is None else params
        period = _validate_period(source.period)
        delta = _validate_real(source.delta, "delta")
        fraction = _validate_real(source.fraction, "fraction")
        if not 0.0 < delta < period / 8.0:
            raise ValueError("delta must satisfy 0 < delta < period/8")
        if not 0.0 <= fraction <= 1.0:
            raise ValueError("fraction must satisfy 0 <= fraction <= 1")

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

        beta = math.cos(2.0 * math.pi / period)
        gamma = 1.0 / math.cos(4.0 * math.pi * delta / period)
        alpha = gamma - math.sqrt(gamma * gamma - 1.0)
        if not 0.0 < alpha < 1.0:
            raise ValueError("delta must yield a representably stable coefficient")

        self._parameters = EmpiricalModeDecompositionParams(
            period=period,
            delta=delta,
            fraction=fraction,
            bar_component=source.bar_component,
            quote_component=source.quote_component,
            trade_component=source.trade_component,
        )
        self._period: int = period
        self._delta: float = delta
        self._fraction: float = fraction
        self._trend_length: int = 2 * period
        self._prime_count: int = max(self._trend_length, PEAK_AVERAGE_LENGTH)
        self._beta: float = beta
        self._gamma: float = gamma
        self._alpha: float = alpha
        self._gain: float = 0.5 * (1.0 - alpha)
        self._feedback: float = beta * (1.0 + alpha)

        self.mnemonic: str = empirical_mode_decomposition_mnemonic(self._parameters)
        self.description: str = f"Empirical Mode Decomposition {self.mnemonic}"
        self._mnemonic_average_peak: str = (
            empirical_mode_decomposition_average_peak_mnemonic(self._parameters)
        )
        self._description_average_peak: str = (
            f"Empirical Mode Decomposition average peak {self._mnemonic_average_peak}"
        )
        self._mnemonic_fraction_average_peak: str = (
            empirical_mode_decomposition_fraction_average_peak_mnemonic(
                self._parameters
            )
        )
        self._description_fraction_average_peak: str = (
            "Empirical Mode Decomposition fraction average peak "
            f"{self._mnemonic_fraction_average_peak}"
        )
        self._mnemonic_average_valley: str = (
            empirical_mode_decomposition_average_valley_mnemonic(self._parameters)
        )
        self._description_average_valley: str = (
            "Empirical Mode Decomposition average valley "
            f"{self._mnemonic_average_valley}"
        )
        self._mnemonic_fraction_average_valley: str = (
            empirical_mode_decomposition_fraction_average_valley_mnemonic(
                self._parameters
            )
        )
        self._description_fraction_average_valley: str = (
            "Empirical Mode Decomposition fraction average valley "
            f"{self._mnemonic_fraction_average_valley}"
        )

        self._bar_func: Callable[[Bar], float] = bar_component_value(bar_comp)
        self._quote_func: Callable[[Quote], float] = quote_component_value(quote_comp)
        self._trade_func: Callable[[Trade], float] = trade_component_value(trade_comp)

        self._samples_seen: int = 0
        self._price_previous: float = 0.0
        self._price_older: float = 0.0
        self._bp_previous: float = 0.0
        self._bp_older: float = 0.0
        self._peak: float = 0.0
        self._valley: float = 0.0
        self._bp_ring: list[float] = [0.0] * self._trend_length
        self._bp_head: int = 0
        self._peak_ring: list[float] = [0.0] * PEAK_AVERAGE_LENGTH
        self._peak_head: int = 0
        self._valley_ring: list[float] = [0.0] * PEAK_AVERAGE_LENGTH
        self._valley_head: int = 0
        self._output: DecompositionOutput = _unavailable_output()
        self.reset()

    @staticmethod
    def create(
        params: Optional[EmpiricalModeDecompositionParams] = None,
    ) -> EmpiricalModeDecomposition:
        """Construct an instance from validated parameters."""
        return EmpiricalModeDecomposition(params)

    @staticmethod
    def create_default() -> EmpiricalModeDecomposition:
        """Construct an instance using Ehlers and Way's complete EMD defaults."""
        return EmpiricalModeDecomposition(default_params())

    def reset(self) -> None:
        """Reset all streaming bandpass, extremum, and moving-average window state."""
        self._samples_seen = 0
        self._price_previous = 0.0
        self._price_older = 0.0
        self._bp_previous = 0.0
        self._bp_older = 0.0
        self._peak = 0.0
        self._valley = 0.0
        for index in range(self._trend_length):
            self._bp_ring[index] = 0.0
        self._bp_head = 0
        for index in range(PEAK_AVERAGE_LENGTH):
            self._peak_ring[index] = 0.0
            self._valley_ring[index] = 0.0
        self._peak_head = 0
        self._valley_head = 0
        self._output = _unavailable_output()

    @property
    def parameters(self) -> EmpiricalModeDecompositionParams:
        return self._parameters

    @property
    def period(self) -> int:
        return self._period

    @property
    def delta(self) -> float:
        return self._delta

    @property
    def fraction(self) -> float:
        return self._fraction

    @property
    def warmup_bars(self) -> int:
        return self._prime_count - 1

    @property
    def samples_seen(self) -> int:
        return self._samples_seen

    @property
    def trend(self) -> float:
        return self._output.trend

    @property
    def average_peak(self) -> float:
        return self._output.average_peak

    @property
    def fraction_average_peak(self) -> float:
        return self._output.fraction_average_peak

    @property
    def average_valley(self) -> float:
        return self._output.average_valley

    @property
    def fraction_average_valley(self) -> float:
        return self._output.fraction_average_valley

    @property
    def output(self) -> DecompositionOutput:
        return self._output

    @property
    def state(self) -> DecompositionState:
        return DecompositionState(
            self._samples_seen,
            self._bp_previous,
            self._peak,
            self._valley,
        )

    def is_primed(self) -> bool:
        return self._samples_seen >= self._prime_count

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.EMPIRICAL_MODE_DECOMPOSITION,
            self.mnemonic,
            self.description,
            [
                OutputText(mnemonic=self.mnemonic, description=self.description),
                OutputText(
                    mnemonic=self._mnemonic_average_peak,
                    description=self._description_average_peak,
                ),
                OutputText(
                    mnemonic=self._mnemonic_fraction_average_peak,
                    description=self._description_fraction_average_peak,
                ),
                OutputText(
                    mnemonic=self._mnemonic_average_valley,
                    description=self._description_average_valley,
                ),
                OutputText(
                    mnemonic=self._mnemonic_fraction_average_valley,
                    description=self._description_fraction_average_valley,
                ),
            ],
        )

    def update(self, sample: float) -> DecompositionOutput:
        """Consume one scalar sample and return the five decomposition outputs."""
        price = _validate_sample(sample)
        if math.isnan(price):
            return _unavailable_output()

        next_peak = self._peak
        next_valley = self._valley
        if self._samples_seen < 2:
            band_pass = 0.0
        else:
            band_pass = (
                self._gain * (price - self._price_older)
                + self._feedback * self._bp_previous
                - self._alpha * self._bp_older
            )
            if not math.isfinite(band_pass):
                raise ValueError("bandpass arithmetic overflowed")
            if self._bp_previous > band_pass and self._bp_previous > self._bp_older:
                next_peak = self._bp_previous
            if self._bp_previous < band_pass and self._bp_previous < self._bp_older:
                next_valley = self._bp_previous

        prospective_count = self._samples_seen + 1
        trend = _window_average(
            band_pass,
            self._bp_ring,
            self._bp_head,
            self._trend_length,
            prospective_count,
        )
        average_peak = _window_average(
            next_peak,
            self._peak_ring,
            self._peak_head,
            PEAK_AVERAGE_LENGTH,
            prospective_count,
        )
        average_valley = _window_average(
            next_valley,
            self._valley_ring,
            self._valley_head,
            PEAK_AVERAGE_LENGTH,
            prospective_count,
        )
        computed = DecompositionOutput(
            trend,
            average_peak,
            self._fraction * average_peak,
            average_valley,
            self._fraction * average_valley,
        )

        self._price_older = self._price_previous
        self._price_previous = price
        self._bp_older = self._bp_previous
        self._bp_previous = band_pass
        self._peak = next_peak
        self._valley = next_valley
        self._bp_ring[self._bp_head] = band_pass
        self._bp_head = 0 if self._bp_head + 1 == self._trend_length else self._bp_head + 1
        self._peak_ring[self._peak_head] = next_peak
        self._peak_head = 0 if self._peak_head + 1 == PEAK_AVERAGE_LENGTH else self._peak_head + 1
        self._valley_ring[self._valley_head] = next_valley
        self._valley_head = (
            0 if self._valley_head + 1 == PEAK_AVERAGE_LENGTH else self._valley_head + 1
        )
        self._samples_seen = prospective_count
        self._output = computed
        return computed

    def _wrap(self, time: datetime.datetime, computed: DecompositionOutput) -> Output:
        return [
            Scalar(time, computed.trend),
            Scalar(time, computed.average_peak),
            Scalar(time, computed.fraction_average_peak),
            Scalar(time, computed.average_valley),
            Scalar(time, computed.fraction_average_valley),
        ]

    def update_scalar(self, sample: Scalar) -> Output:
        return self._wrap(sample.time, self.update(sample.value))

    def update_bar(self, sample: Bar) -> Output:
        return self._wrap(sample.time, self.update(self._bar_func(sample)))

    def update_quote(self, sample: Quote) -> Output:
        return self._wrap(sample.time, self.update(self._quote_func(sample)))

    def update_trade(self, sample: Trade) -> Output:
        return self._wrap(sample.time, self.update(self._trade_func(sample)))
