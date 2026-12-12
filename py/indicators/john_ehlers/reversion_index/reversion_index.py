"""John F. Ehlers' Reversion Index (REVI) streaming indicator (TASC January 2026)."""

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
    DEFAULT_LENGTH,
    DEFAULT_SMOOTH_PERIOD,
    DEFAULT_TRIGGER_PERIOD,
    ReversionIndexParams,
    default_params,
    reversion_index_band_mnemonic,
    reversion_index_mnemonic,
    reversion_index_smooth_mnemonic,
    reversion_index_trigger_mnemonic,
)

MIN_LENGTH: int = 1


class ReversionIndexResult(NamedTuple):
    """Scalar outputs produced by a single sample of ReversionIndex."""

    ratio: float
    smooth: float
    trigger: float


class ReversionIndexState(NamedTuple):
    """Immutable diagnostic snapshot of committed internal ReversionIndex state."""

    accepted_samples: int
    window_count: int
    retained_ratio: float
    smooth_valid_bars: int
    trigger_valid_bars: int


def _unavailable_output() -> ReversionIndexResult:
    return ReversionIndexResult(math.nan, math.nan, math.nan)


def _validate_length(candidate: object) -> int:
    if isinstance(candidate, bool) or not isinstance(candidate, int):
        raise ValueError("length must be an integer >= 1")
    if candidate < MIN_LENGTH:
        raise ValueError("length must be an integer >= 1")
    return candidate


def _validate_period(candidate: object, field_name: str) -> float:
    if isinstance(candidate, bool) or not isinstance(candidate, (int, float)):
        raise ValueError(f"{field_name} must be finite and > 0")
    try:
        numeric = float(candidate)
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError(f"{field_name} must be finite and > 0") from error
    if not math.isfinite(numeric) or numeric <= 0.0:
        raise ValueError(f"{field_name} must be finite and > 0")
    return numeric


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
    q = math.exp(-1.414 * 3.14159 / period)
    if q == 0.0:
        coeff_c1 = 0.0
    else:
        angle = math.radians(1.414 * 180.0 / period)
        coeff_c1 = 2.0 * q * math.cos(angle)
    coeff_c2 = q * q
    coeff_a0 = (1.0 - coeff_c1 + coeff_c2) / 2.0
    return coeff_a0, coeff_c1, coeff_c2


class _SuperSmoother:
    """Private 2-pole SuperSmoother using exact January 2026 TASC article literals."""

    __slots__ = (
        "_coeff_a0",
        "_coeff_c1",
        "_coeff_c2",
        "_valid_bars",
        "_input_previous",
        "_output_previous",
        "_output_two_ago",
    )

    def __init__(self, period: float) -> None:
        coeff_a0, coeff_c1, coeff_c2 = _supersmoother_coefficients(period)
        self._coeff_a0: float = coeff_a0
        self._coeff_c1: float = coeff_c1
        self._coeff_c2: float = coeff_c2
        self._valid_bars: int = 0
        self._input_previous: float = 0.0
        self._output_previous: float = 0.0
        self._output_two_ago: float = 0.0

    @property
    def valid_bars(self) -> int:
        return self._valid_bars

    def reset(self) -> None:
        self._valid_bars = 0
        self._input_previous = 0.0
        self._output_previous = 0.0
        self._output_two_ago = 0.0

    def preview(self, value: float) -> float:
        next_bars = self._valid_bars + 1
        if next_bars < 4:
            return value
        return (
            self._coeff_a0 * (value + self._input_previous)
            + self._coeff_c1 * self._output_previous
            - self._coeff_c2 * self._output_two_ago
        )

    def commit(self, value: float, output: float) -> None:
        self._valid_bars += 1
        self._input_previous = value
        self._output_two_ago = self._output_previous
        self._output_previous = output


class ReversionIndex(Indicator):
    """Ehlers' Reversion Index (REVI) streaming indicator."""

    __slots__ = (
        "_length",
        "_smooth_period",
        "_trigger_period",
        "_mnemonic",
        "_description",
        "_mnemonic_smooth",
        "_description_smooth",
        "_mnemonic_trigger",
        "_description_trigger",
        "_mnemonic_band",
        "_description_band",
        "_bar_func",
        "_quote_func",
        "_trade_func",
        "_smooth",
        "_trigger",
        "_prices",
        "_next_slot",
        "_count",
        "_samples_seen",
        "_retained_ratio",
        "_last_output",
    )

    def __init__(
        self,
        params: Optional[ReversionIndexParams | int] = None,
        smooth_period: float = DEFAULT_SMOOTH_PERIOD,
        trigger_period: float = DEFAULT_TRIGGER_PERIOD,
    ) -> None:
        if params is None:
            resolved_input = default_params()
        elif isinstance(params, ReversionIndexParams):
            resolved_input = params
        else:
            resolved_input = ReversionIndexParams(
                length=params,  # type: ignore[arg-type]
                smooth_period=smooth_period,
                trigger_period=trigger_period,
            )

        length = _validate_length(resolved_input.length)
        slow = _validate_period(resolved_input.smooth_period, "smooth_period")
        fast = _validate_period(resolved_input.trigger_period, "trigger_period")

        bar_comp = (
            resolved_input.bar_component
            if resolved_input.bar_component is not None
            else DEFAULT_BAR_COMPONENT
        )
        quote_comp = (
            resolved_input.quote_component
            if resolved_input.quote_component is not None
            else DEFAULT_QUOTE_COMPONENT
        )
        trade_comp = (
            resolved_input.trade_component
            if resolved_input.trade_component is not None
            else DEFAULT_TRADE_COMPONENT
        )

        if isinstance(bar_comp, bool) or not isinstance(bar_comp, BarComponent):
            raise ValueError(f"unknown bar component: {bar_comp!r}")
        if isinstance(quote_comp, bool) or not isinstance(quote_comp, QuoteComponent):
            raise ValueError(f"unknown quote component: {quote_comp!r}")
        if isinstance(trade_comp, bool) or not isinstance(trade_comp, TradeComponent):
            raise ValueError(f"unknown trade component: {trade_comp!r}")

        normalized_params = ReversionIndexParams(
            length=length,
            smooth_period=slow,
            trigger_period=fast,
            bar_component=bar_comp,
            quote_component=quote_comp,
            trade_component=trade_comp,
        )

        self._length: int = length
        self._smooth_period: float = slow
        self._trigger_period: float = fast

        self._mnemonic: str = reversion_index_mnemonic(normalized_params)
        self._description: str = f"Reversion Index {self._mnemonic}"
        self._mnemonic_smooth: str = reversion_index_smooth_mnemonic(normalized_params)
        self._description_smooth: str = (
            f"Reversion Index smooth {self._mnemonic_smooth}"
        )
        self._mnemonic_trigger: str = reversion_index_trigger_mnemonic(normalized_params)
        self._description_trigger: str = (
            f"Reversion Index trigger {self._mnemonic_trigger}"
        )
        self._mnemonic_band: str = reversion_index_band_mnemonic(normalized_params)
        self._description_band: str = f"Reversion Index band {self._mnemonic_band}"

        self._bar_func: Callable[[Bar], float] = bar_component_value(bar_comp)
        self._quote_func: Callable[[Quote], float] = quote_component_value(quote_comp)
        self._trade_func: Callable[[Trade], float] = trade_component_value(trade_comp)

        self._smooth: _SuperSmoother = _SuperSmoother(slow)
        self._trigger: _SuperSmoother = _SuperSmoother(fast)
        self._prices: list[float] = [0.0] * (length + 1)
        self._next_slot: int = 0
        self._count: int = 0
        self._samples_seen: int = 0
        self._retained_ratio: float = 0.0
        self._last_output: ReversionIndexResult = _unavailable_output()

    @classmethod
    def create(cls, params: Optional[ReversionIndexParams] = None) -> ReversionIndex:
        """Create a ReversionIndex indicator from explicit parameters."""
        return cls(params if params is not None else default_params())

    @classmethod
    def create_default(cls) -> ReversionIndex:
        """Create a ReversionIndex indicator with default parameters (20, 8, 4)."""
        return cls(default_params())

    def reset(self) -> None:
        """Clear streaming state while preserving configuration."""
        self._smooth.reset()
        self._trigger.reset()
        for index in range(len(self._prices)):
            self._prices[index] = 0.0
        self._next_slot = 0
        self._count = 0
        self._samples_seen = 0
        self._retained_ratio = 0.0
        self._last_output = _unavailable_output()

    @property
    def mnemonic(self) -> str:
        return self._mnemonic

    @property
    def description(self) -> str:
        return self._description

    @property
    def length(self) -> int:
        return self._length

    @property
    def smooth_period(self) -> float:
        return self._smooth_period

    @property
    def trigger_period(self) -> float:
        return self._trigger_period

    @property
    def warmup_bars(self) -> int:
        return self._length

    @property
    def samples_seen(self) -> int:
        return self._samples_seen

    @property
    def ratio(self) -> float:
        return self._last_output.ratio

    @property
    def smooth(self) -> float:
        return self._last_output.smooth

    @property
    def trigger(self) -> float:
        return self._last_output.trigger

    @property
    def last_output(self) -> ReversionIndexResult:
        return self._last_output

    @property
    def state(self) -> ReversionIndexState:
        return ReversionIndexState(
            accepted_samples=self._samples_seen,
            window_count=self._count,
            retained_ratio=self._retained_ratio,
            smooth_valid_bars=self._smooth.valid_bars,
            trigger_valid_bars=self._trigger.valid_bars,
        )

    def is_primed(self) -> bool:
        return self._count >= len(self._prices)

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.REVERSION_INDEX,
            self._mnemonic,
            self._description,
            [
                OutputText(mnemonic=self._mnemonic, description=self._description),
                OutputText(
                    mnemonic=self._mnemonic_smooth,
                    description=self._description_smooth,
                ),
                OutputText(
                    mnemonic=self._mnemonic_trigger,
                    description=self._description_trigger,
                ),
                OutputText(
                    mnemonic=self._mnemonic_band,
                    description=self._description_band,
                ),
            ],
        )

    def update(self, sample: float) -> ReversionIndexResult:
        """Feed the next scalar sample and return ReversionIndexResult(ratio, smooth, trigger)."""
        numeric = _validate_sample(sample)
        if math.isnan(numeric):
            return _unavailable_output()

        capacity = len(self._prices)
        slot = self._next_slot

        if self._count < self._length:
            self._prices[slot] = numeric
            self._next_slot = (slot + 1) % capacity
            self._count += 1
            self._samples_seen += 1
            unprimed = _unavailable_output()
            self._last_output = unprimed
            return unprimed

        delta_sum = 0.0
        abs_delta_sum = 0.0
        for offset in range(self._length):
            if offset == 0:
                current = numeric
            else:
                current = self._prices[(slot + capacity - offset) % capacity]
            previous = self._prices[(slot + capacity - offset - 1) % capacity]

            # Preserve exact published parenthesization: (delta_sum + current) - previous
            delta_sum = (delta_sum + current) - previous
            abs_delta_sum = abs_delta_sum + abs(current - previous)

        if not math.isfinite(delta_sum) or not math.isfinite(abs_delta_sum):
            raise ValueError("displacement window arithmetic overflowed")

        next_ratio = self._retained_ratio
        if abs_delta_sum != 0.0:
            next_ratio = delta_sum / abs_delta_sum
        if not math.isfinite(next_ratio):
            raise ValueError("reversion ratio arithmetic overflowed")

        smooth_value = self._smooth.preview(next_ratio)
        trigger_value = self._trigger.preview(next_ratio)
        if not math.isfinite(smooth_value) or not math.isfinite(trigger_value):
            raise ValueError("smoother arithmetic overflowed")

        self._prices[slot] = numeric
        self._next_slot = (slot + 1) % capacity
        self._count = capacity
        self._samples_seen += 1
        self._retained_ratio = next_ratio
        self._smooth.commit(next_ratio, smooth_value)
        self._trigger.commit(next_ratio, trigger_value)

        computed = ReversionIndexResult(
            ratio=next_ratio,
            smooth=smooth_value,
            trigger=trigger_value,
        )
        self._last_output = computed
        return computed

    def _wrap_entity(
        self, timestamp: datetime.datetime, computed: ReversionIndexResult
    ) -> Output:
        if math.isnan(computed.smooth) or math.isnan(computed.trigger):
            band = Band.empty(timestamp)
        else:
            band = Band(timestamp, computed.smooth, computed.trigger)
        return [
            Scalar(timestamp, computed.ratio),
            Scalar(timestamp, computed.smooth),
            Scalar(timestamp, computed.trigger),
            band,
        ]

    def update_scalar(self, sample: Scalar) -> Output:
        if sample is None or not isinstance(sample, Scalar):
            raise ValueError("sample must be a Scalar instance")
        return self._wrap_entity(sample.time, self.update(sample.value))

    def update_bar(self, sample: Bar) -> Output:
        if sample is None or not isinstance(sample, Bar):
            raise ValueError("sample must be a Bar instance")
        return self._wrap_entity(sample.time, self.update(self._bar_func(sample)))

    def update_quote(self, sample: Quote) -> Output:
        if sample is None or not isinstance(sample, Quote):
            raise ValueError("sample must be a Quote instance")
        return self._wrap_entity(sample.time, self.update(self._quote_func(sample)))

    def update_trade(self, sample: Trade) -> Output:
        if sample is None or not isinstance(sample, Trade):
            raise ValueError("sample must be a Trade instance")
        return self._wrap_entity(sample.time, self.update(self._trade_func(sample)))
