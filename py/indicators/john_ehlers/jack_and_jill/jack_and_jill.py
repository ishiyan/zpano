"""John F. Ehlers' Jack and Jill (JNJ) streaming indicator (TASC December 2026)."""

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
from ...core.indicator import Indicator, Output
from ...core.metadata import Metadata
from ...core.outputs.band import Band
from .params import (
    JackAndJillParams,
    default_params,
    jack_and_jill_band_mnemonic,
    jack_and_jill_jill_mnemonic,
    jack_and_jill_mnemonic,
    jack_and_jill_osc_mnemonic,
)

SQRT_TWO: float = math.sqrt(2.0)
PI: float = math.pi
MIN_PERIOD0: float = 2.0
MIN_RMS_LENGTH: int = 1
ROC_CEILING: float = 2.0
PERIOD_FEEDBACK_WEIGHT: float = 0.5


class JackAndJillResult(NamedTuple):
    """Scalar outputs produced by a single sample of JackAndJill."""

    jack: float
    jill: float
    osc: float


class JackAndJillState(NamedTuple):
    """Immutable diagnostic snapshot of committed internal JackAndJill state."""

    accepted_samples: int
    diff_count: int
    jack_period: float
    jill_period: float
    jack_rms: float
    jill_rms: float
    jack_roc: float
    jill_roc: float


def _unavailable_output() -> JackAndJillResult:
    return JackAndJillResult(math.nan, math.nan, math.nan)


def _validate_period0(candidate: object) -> float:
    if isinstance(candidate, bool) or not isinstance(candidate, (int, float)):
        raise ValueError("period0 must be finite and >= 2.0")
    try:
        numeric = float(candidate)
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError("period0 must be finite and >= 2.0") from error
    if not math.isfinite(numeric) or numeric < MIN_PERIOD0:
        raise ValueError("period0 must be finite and >= 2.0")
    return numeric


def _validate_rms_length(candidate: object) -> int:
    if (
        isinstance(candidate, bool)
        or not isinstance(candidate, int)
        or candidate < MIN_RMS_LENGTH
    ):
        raise ValueError("rms_length must be an integer >= 1")
    return candidate


def _validate_sample(candidate: object) -> float:
    if isinstance(candidate, bool) or not isinstance(candidate, (int, float)):
        raise ValueError("sample must be a real number; NaN may mark missing data")
    try:
        numeric = float(candidate)
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError("sample must be finite or NaN") from error
    if math.isinf(numeric):
        raise ValueError("sample must be finite or NaN")
    return numeric


def _supersmoother_coefficients(period: float) -> tuple[float, float, float]:
    omega = (SQRT_TWO * PI) / period
    pole_radius = math.exp(-omega)
    if pole_radius == 0.0:
        coeff_c1 = 0.0
    else:
        coeff_c1 = 2.0 * pole_radius * math.cos(omega)
    coeff_c2 = pole_radius * pole_radius
    coeff_a0 = ((1.0 - coeff_c1) + coeff_c2) / 2.0
    return coeff_a0, coeff_c1, coeff_c2


class _SuperSmoother:
    """Two-pole Butterworth SuperSmoother with 3-bar pass-through startup."""

    __slots__ = (
        "_initial_period",
        "_cached_period",
        "_coeff_a0",
        "_coeff_c1",
        "_coeff_c2",
        "_valid_bars",
        "_previous_input",
        "_previous_output_1",
        "_previous_output_2",
    )

    def __init__(self, initial_period: float) -> None:
        self._initial_period: float = initial_period
        self._cached_period: float = initial_period
        self._coeff_a0: float = 0.0
        self._coeff_c1: float = 0.0
        self._coeff_c2: float = 0.0
        self._valid_bars: int = 0
        self._previous_input: float = 0.0
        self._previous_output_1: float = 0.0
        self._previous_output_2: float = 0.0
        self.reset()

    def reset(self) -> None:
        self._cached_period = self._initial_period
        self._coeff_a0, self._coeff_c1, self._coeff_c2 = _supersmoother_coefficients(
            self._initial_period
        )
        self._valid_bars = 0
        self._previous_input = 0.0
        self._previous_output_1 = 0.0
        self._previous_output_2 = 0.0

    def preview(
        self,
        price: float,
        period: float,
    ) -> tuple[float, float, float, float, float]:
        next_bars = self._valid_bars + 1
        next_period = self._cached_period
        next_a0 = self._coeff_a0
        next_c1 = self._coeff_c1
        next_c2 = self._coeff_c2

        if next_bars < 4:
            output = price
        else:
            if period != next_period:
                next_period = period
                next_a0, next_c1, next_c2 = _supersmoother_coefficients(period)
            output = (
                next_a0 * (price + self._previous_input)
                + next_c1 * self._previous_output_1
            ) - next_c2 * self._previous_output_2

        return output, next_period, next_a0, next_c1, next_c2

    def commit(
        self,
        price: float,
        output: float,
        cached_period: float,
        coeff_a0: float,
        coeff_c1: float,
        coeff_c2: float,
    ) -> None:
        self._valid_bars += 1
        self._cached_period = cached_period
        self._coeff_a0 = coeff_a0
        self._coeff_c1 = coeff_c1
        self._coeff_c2 = coeff_c2
        self._previous_input = price
        self._previous_output_2 = self._previous_output_1
        self._previous_output_1 = output


class JackAndJill(Indicator):
    """John F. Ehlers' Jack and Jill (JNJ) adaptive smoother & trend oscillator."""

    def __init__(self, params: Optional[JackAndJillParams] = None) -> None:
        source = default_params() if params is None else params
        if not isinstance(source, JackAndJillParams):
            raise ValueError("params must be a JackAndJillParams or None")

        period0 = _validate_period0(source.period0)
        rms_length = _validate_rms_length(source.rms_length)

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

        self._parameters = JackAndJillParams(
            period0=period0,
            rms_length=rms_length,
            bar_component=source.bar_component,
            quote_component=source.quote_component,
            trade_component=source.trade_component,
        )
        self._period0: float = period0
        self._rms_length: int = rms_length

        self.mnemonic: str = jack_and_jill_mnemonic(self._parameters)
        self.description: str = f"Jack and Jill {self.mnemonic}"
        self._mnemonic_jill: str = jack_and_jill_jill_mnemonic(self._parameters)
        self._description_jill: str = (
            f"Jack and Jill contra-adaptive smoother {self._mnemonic_jill}"
        )
        self._mnemonic_osc: str = jack_and_jill_osc_mnemonic(self._parameters)
        self._description_osc: str = (
            f"Jack and Jill oscillator {self._mnemonic_osc}"
        )
        self._mnemonic_band: str = jack_and_jill_band_mnemonic(self._parameters)
        self._description_band: str = f"Jack and Jill band {self._mnemonic_band}"

        self._bar_func: Callable[[Bar], float] = bar_component_value(bar_comp)
        self._quote_func: Callable[[Quote], float] = quote_component_value(quote_comp)
        self._trade_func: Callable[[Trade], float] = trade_component_value(trade_comp)

        self._jack_smoother = _SuperSmoother(period0)
        self._jill_smoother = _SuperSmoother(period0)

        self._samples_seen: int = 0
        self._jack_period: float = period0
        self._jill_period: float = period0
        self._jack_rms: float = 0.0
        self._jill_rms: float = 0.0
        self._jack_roc: float = 0.0
        self._jill_roc: float = 0.0
        self._previous_jack: float = 0.0
        self._previous_jill: float = 0.0
        self._has_previous: bool = False
        self._jack_diff_ring: list[float] = [0.0] * rms_length
        self._jill_diff_ring: list[float] = [0.0] * rms_length
        self._ring_next: int = 0
        self._diff_count: int = 0
        self._last_output: JackAndJillResult = _unavailable_output()
        self.reset()

    @staticmethod
    def create(params: Optional[JackAndJillParams] = None) -> JackAndJill:
        """Construct an instance from validated parameters."""
        return JackAndJill(params)

    @staticmethod
    def create_default() -> JackAndJill:
        """Construct an instance using Ehlers' December 2026 defaults."""
        return JackAndJill(default_params())

    def reset(self) -> None:
        """Reset streaming state while preserving configuration."""
        self._jack_smoother.reset()
        self._jill_smoother.reset()
        self._samples_seen = 0
        self._jack_period = self._period0
        self._jill_period = self._period0
        self._jack_rms = 0.0
        self._jill_rms = 0.0
        self._jack_roc = 0.0
        self._jill_roc = 0.0
        self._previous_jack = 0.0
        self._previous_jill = 0.0
        self._has_previous = False
        self._jack_diff_ring = [0.0] * self._rms_length
        self._jill_diff_ring = [0.0] * self._rms_length
        self._ring_next = 0
        self._diff_count = 0
        self._last_output = _unavailable_output()

    @property
    def parameters(self) -> JackAndJillParams:
        return self._parameters

    @property
    def period0(self) -> float:
        return self._period0

    @property
    def rms_length(self) -> int:
        return self._rms_length

    @property
    def warmup_bars(self) -> int:
        return self._rms_length

    @property
    def samples_seen(self) -> int:
        return self._samples_seen

    @property
    def jack_period(self) -> float:
        return self._jack_period

    @property
    def jill_period(self) -> float:
        return self._jill_period

    @property
    def jack(self) -> float:
        return self._last_output.jack

    @property
    def jill(self) -> float:
        return self._last_output.jill

    @property
    def osc(self) -> float:
        return self._last_output.osc

    @property
    def output(self) -> JackAndJillResult:
        return self._last_output

    def is_primed(self) -> bool:
        """Return whether at least rms_length 1-bar smoother differences exist."""
        return self._diff_count >= self._rms_length

    def state(self) -> JackAndJillState:
        """Return an immutable snapshot of committed internal state."""
        return JackAndJillState(
            accepted_samples=self._samples_seen,
            diff_count=self._diff_count,
            jack_period=self._jack_period,
            jill_period=self._jill_period,
            jack_rms=self._jack_rms,
            jill_rms=self._jill_rms,
            jack_roc=self._jack_roc,
            jill_roc=self._jill_roc,
        )

    def metadata(self) -> Metadata:
        """Describe the indicator and its four outputs."""
        return build_metadata(
            Identifier.JACK_AND_JILL,
            self.mnemonic,
            self.description,
            [
                OutputText(self.mnemonic, self.description),
                OutputText(self._mnemonic_jill, self._description_jill),
                OutputText(self._mnemonic_osc, self._description_osc),
                OutputText(self._mnemonic_band, self._description_band),
            ],
        )

    def update(self, sample: float) -> JackAndJillResult:
        """Consume a scalar price sample and return JackAndJillResult."""
        price = _validate_sample(sample)
        if math.isnan(price):
            return _unavailable_output()

        jack, jack_cached, jack_a0, jack_c1, jack_c2 = self._jack_smoother.preview(
            price, self._jack_period
        )
        jill, jill_cached, jill_a0, jill_c1, jill_c2 = self._jill_smoother.preview(
            price, self._jill_period
        )
        if not math.isfinite(jack) or not math.isfinite(jill):
            raise ValueError("smoother arithmetic overflowed")

        if not self._has_previous:
            self._jack_smoother.commit(
                price, jack, jack_cached, jack_a0, jack_c1, jack_c2
            )
            self._jill_smoother.commit(
                price, jill, jill_cached, jill_a0, jill_c1, jill_c2
            )
            self._previous_jack = jack
            self._previous_jill = jill
            self._has_previous = True
            self._samples_seen += 1
            computed = _unavailable_output()
            self._last_output = computed
            return computed

        jack_diff = jack - self._previous_jack
        jill_diff = jill - self._previous_jill
        if not math.isfinite(jack_diff) or not math.isfinite(jill_diff):
            raise ValueError("difference arithmetic overflowed")

        capacity = self._rms_length
        slot = self._ring_next
        prospective_diff_count = (
            self._diff_count + 1 if self._diff_count < capacity else capacity
        )

        if prospective_diff_count < capacity:
            self._jack_smoother.commit(
                price, jack, jack_cached, jack_a0, jack_c1, jack_c2
            )
            self._jill_smoother.commit(
                price, jill, jill_cached, jill_a0, jill_c1, jill_c2
            )
            self._previous_jack = jack
            self._previous_jill = jill
            self._jack_diff_ring[slot] = jack_diff
            self._jill_diff_ring[slot] = jill_diff
            self._ring_next = (slot + 1) % capacity
            self._diff_count = prospective_diff_count
            self._samples_seen += 1
            computed = _unavailable_output()
            self._last_output = computed
            return computed

        jack_sum_sq = 0.0 + jack_diff * jack_diff
        jill_sum_sq = 0.0 + jill_diff * jill_diff
        for offset in range(1, capacity):
            ring_index = (slot + capacity - offset) % capacity
            jack_entry = self._jack_diff_ring[ring_index]
            jill_entry = self._jill_diff_ring[ring_index]
            jack_sum_sq = jack_sum_sq + jack_entry * jack_entry
            jill_sum_sq = jill_sum_sq + jill_entry * jill_entry
        if not math.isfinite(jack_sum_sq) or not math.isfinite(jill_sum_sq):
            raise ValueError("rms sum of squares overflowed")

        next_jack_rms = self._jack_rms
        if jack_sum_sq != 0.0:
            next_jack_rms = math.sqrt(jack_sum_sq / capacity)
        next_jill_rms = self._jill_rms
        if jill_sum_sq != 0.0:
            next_jill_rms = math.sqrt(jill_sum_sq / capacity)

        next_jack_roc = self._jack_roc
        if next_jack_rms != 0.0:
            next_jack_roc = abs(jack_diff / next_jack_rms)
        if next_jack_roc > ROC_CEILING:
            next_jack_roc = ROC_CEILING

        next_jill_roc = self._jill_roc
        if next_jill_rms != 0.0:
            next_jill_roc = abs(jill_diff / next_jill_rms)
        if next_jill_roc > ROC_CEILING:
            next_jill_roc = ROC_CEILING

        jack_factor = 1.0 - PERIOD_FEEDBACK_WEIGHT * next_jack_roc
        next_jack_period = (self._period0 * jack_factor) * jack_factor
        if next_jack_period < MIN_PERIOD0:
            next_jack_period = MIN_PERIOD0

        jill_factor = 1.0 + PERIOD_FEEDBACK_WEIGHT * next_jill_roc
        next_jill_period = (self._period0 * jill_factor) * jill_factor

        osc = jack - jill
        if (
            not math.isfinite(next_jack_period)
            or not math.isfinite(next_jill_period)
            or not math.isfinite(osc)
        ):
            raise ValueError("indicator arithmetic overflowed")

        self._jack_smoother.commit(
            price, jack, jack_cached, jack_a0, jack_c1, jack_c2
        )
        self._jill_smoother.commit(
            price, jill, jill_cached, jill_a0, jill_c1, jill_c2
        )
        self._previous_jack = jack
        self._previous_jill = jill
        self._jack_diff_ring[slot] = jack_diff
        self._jill_diff_ring[slot] = jill_diff
        self._ring_next = (slot + 1) % capacity
        self._diff_count = prospective_diff_count
        self._samples_seen += 1
        self._jack_rms = next_jack_rms
        self._jill_rms = next_jill_rms
        self._jack_roc = next_jack_roc
        self._jill_roc = next_jill_roc
        self._jack_period = next_jack_period
        self._jill_period = next_jill_period

        computed = JackAndJillResult(jack=jack, jill=jill, osc=osc)
        self._last_output = computed
        return computed

    def _wrap(
        self, timestamp: datetime.datetime, computed: JackAndJillResult
    ) -> Output:
        if math.isnan(computed.jack) or math.isnan(computed.jill):
            band_item = Band.empty(timestamp)
        else:
            band_item = Band(timestamp, computed.jack, computed.jill)
        return [
            Scalar(timestamp, computed.jack),
            Scalar(timestamp, computed.jill),
            Scalar(timestamp, computed.osc),
            band_item,
        ]

    def update_scalar(self, sample: Scalar) -> Output:
        return self._wrap(sample.time, self.update(sample.value))

    def update_bar(self, sample: Bar) -> Output:
        return self._wrap(sample.time, self.update(self._bar_func(sample)))

    def update_quote(self, sample: Quote) -> Output:
        return self._wrap(sample.time, self.update(self._quote_func(sample)))

    def update_trade(self, sample: Trade) -> Output:
        return self._wrap(sample.time, self.update(self._trade_func(sample)))
