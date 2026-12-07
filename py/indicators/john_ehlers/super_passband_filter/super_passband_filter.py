"""John F. Ehlers' Super Passband Filter (SPBF) streaming indicator (TASC July 2016)."""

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
from ...core.outputs.band import Band
from .params import (
    SuperPassbandFilterParams,
    default_params,
    super_passband_filter_band_mnemonic,
    super_passband_filter_mnemonic,
    super_passband_filter_negative_rms_mnemonic,
    super_passband_filter_rms_mnemonic,
)

MIN_PERIOD_EXCLUSIVE: float = 2.5
MIN_RMS_WINDOW: int = 1
HEURISTIC_ALPHA_FACTOR: float = 5.0


class PassbandOutput(NamedTuple):
    """Three scalar outputs emitted per sample by SuperPassbandFilter."""

    passband: float
    rms: float
    negative_rms: float


class SuperPassbandFilterState(NamedTuple):
    """Immutable diagnostic snapshot of committed internal SuperPassbandFilter state."""

    accepted_samples: int
    price1: float
    pb1: float
    pb2: float


def _unavailable_output() -> PassbandOutput:
    return PassbandOutput(math.nan, math.nan, math.nan)


def _validate_period(candidate: object, field_name: str) -> float:
    if isinstance(candidate, bool) or not isinstance(candidate, (int, float)):
        raise ValueError(f"{field_name} must be finite and greater than 2.5")
    try:
        numeric = float(candidate)
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError(f"{field_name} must be finite and greater than 2.5") from error
    if not math.isfinite(numeric) or numeric <= MIN_PERIOD_EXCLUSIVE:
        raise ValueError(f"{field_name} must be finite and greater than 2.5")
    return numeric


def _validate_rms_window(candidate: object) -> int:
    if isinstance(candidate, bool) or not isinstance(candidate, int) or candidate < MIN_RMS_WINDOW:
        raise ValueError("rms_window must be a positive integer")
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


class SuperPassbandFilter(Indicator):
    """John F. Ehlers' Super Passband Filter (SPBF) indicator."""

    def __init__(self, params: Optional[SuperPassbandFilterParams] = None) -> None:
        source = default_params() if params is None else params
        if not isinstance(source, SuperPassbandFilterParams):
            raise ValueError("params must be a SuperPassbandFilterParams or None")

        period1 = _validate_period(source.period1, "period1")
        period2 = _validate_period(source.period2, "period2")
        rms_window = _validate_rms_window(source.rms_window)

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

        a1 = HEURISTIC_ALPHA_FACTOR / period1
        a2 = HEURISTIC_ALPHA_FACTOR / period2
        q1 = 1.0 - a1
        q2 = 1.0 - a2

        self._parameters = SuperPassbandFilterParams(
            period1=period1,
            period2=period2,
            rms_window=rms_window,
            bar_component=source.bar_component,
            quote_component=source.quote_component,
            trade_component=source.trade_component,
        )
        self._period1: float = period1
        self._period2: float = period2
        self._rms_window: int = rms_window
        self._prime_count: int = max(2, rms_window)

        self._q1: float = q1
        self._q2: float = q2
        self._input0: float = a1 - a2
        self._input1: float = a2 * q1 - a1 * q2
        self._feedback1: float = q1 + q2
        self._feedback2: float = q1 * q2

        self.mnemonic: str = super_passband_filter_mnemonic(self._parameters)
        self.description: str = f"Super Passband Filter {self.mnemonic}"
        self._mnemonic_rms: str = super_passband_filter_rms_mnemonic(self._parameters)
        self._description_rms: str = f"Super Passband Filter RMS {self._mnemonic_rms}"
        self._mnemonic_negative_rms: str = super_passband_filter_negative_rms_mnemonic(
            self._parameters
        )
        self._description_negative_rms: str = (
            f"Super Passband Filter negative RMS {self._mnemonic_negative_rms}"
        )
        self._mnemonic_band: str = super_passband_filter_band_mnemonic(self._parameters)
        self._description_band: str = f"Super Passband Filter band {self._mnemonic_band}"

        self._bar_func: Callable[[Bar], float] = bar_component_value(bar_comp)
        self._quote_func: Callable[[Quote], float] = quote_component_value(quote_comp)
        self._trade_func: Callable[[Trade], float] = trade_component_value(trade_comp)

        self._samples_seen: int = 0
        self._price1: float = 0.0
        self._pb1: float = 0.0
        self._pb2: float = 0.0
        self._rms_ring: list[float] = [0.0] * self._rms_window
        self._ring_head: int = 0
        self._last_output: PassbandOutput = _unavailable_output()
        self.reset()

    @staticmethod
    def create(
        params: Optional[SuperPassbandFilterParams] = None,
    ) -> SuperPassbandFilter:
        """Construct an instance from validated parameters."""
        return SuperPassbandFilter(params)

    @staticmethod
    def create_default() -> SuperPassbandFilter:
        """Construct an instance using Ehlers' July 2016 defaults."""
        return SuperPassbandFilter(default_params())

    def reset(self) -> None:
        """Reset streaming state while preserving configuration and coefficients."""
        self._samples_seen = 0
        self._price1 = 0.0
        self._pb1 = 0.0
        self._pb2 = 0.0
        self._rms_ring = [0.0] * self._rms_window
        self._ring_head = 0
        self._last_output = _unavailable_output()

    @property
    def parameters(self) -> SuperPassbandFilterParams:
        return self._parameters

    @property
    def period1(self) -> float:
        return self._period1

    @property
    def period2(self) -> float:
        return self._period2

    @property
    def rms_window(self) -> int:
        return self._rms_window

    @property
    def passband_warmup_bars(self) -> int:
        return 1

    @property
    def rms_warmup_bars(self) -> int:
        return max(1, self._rms_window - 1)

    @property
    def warmup_bars(self) -> int:
        return self.rms_warmup_bars

    @property
    def samples_seen(self) -> int:
        return self._samples_seen

    @property
    def passband(self) -> float:
        return self._last_output.passband

    @property
    def rms(self) -> float:
        return self._last_output.rms

    @property
    def negative_rms(self) -> float:
        return self._last_output.negative_rms

    @property
    def output(self) -> PassbandOutput:
        return self._last_output

    def is_passband_primed(self) -> bool:
        """Return whether the passband output is primed (>= 2 accepted samples)."""
        return self._samples_seen >= 2

    def is_primed(self) -> bool:
        """Return whether all outputs including RMS thresholds are primed."""
        return self._samples_seen >= self._prime_count

    def state(self) -> SuperPassbandFilterState:
        """Return an immutable snapshot of committed internal state."""
        return SuperPassbandFilterState(
            accepted_samples=self._samples_seen,
            price1=self._price1,
            pb1=self._pb1,
            pb2=self._pb2,
        )

    def metadata(self) -> Metadata:
        """Describe the indicator and its four outputs."""
        return build_metadata(
            Identifier.SUPER_PASSBAND_FILTER,
            self.mnemonic,
            self.description,
            [
                OutputText(self.mnemonic, self.description),
                OutputText(self._mnemonic_rms, self._description_rms),
                OutputText(self._mnemonic_negative_rms, self._description_negative_rms),
                OutputText(self._mnemonic_band, self._description_band),
            ],
        )

    def update(self, sample: float) -> PassbandOutput:
        """Consume a scalar price sample and return PassbandOutput."""
        price = _validate_sample(sample)
        if math.isnan(price):
            return _unavailable_output()

        if self._samples_seen == 0:
            pb = 0.0
        else:
            pb = (
                self._input0 * price
                + self._input1 * self._price1
                + self._feedback1 * self._pb1
                - self._feedback2 * self._pb2
            )
            if not math.isfinite(pb):
                raise ValueError("passband arithmetic overflowed")

        prospective_count = self._samples_seen + 1
        rms = math.nan
        if prospective_count >= self._prime_count:
            sum_squares = 0.0 + pb * pb
            cursor = self._ring_head
            for _ in range(1, self._rms_window):
                cursor = self._rms_window - 1 if cursor == 0 else cursor - 1
                entry = self._rms_ring[cursor]
                sum_squares = sum_squares + entry * entry
            if not math.isfinite(sum_squares):
                raise ValueError("rms sum of squares overflowed")
            rms = math.sqrt(sum_squares / self._rms_window)

        self._rms_ring[self._ring_head] = pb
        self._ring_head = (
            0 if self._ring_head + 1 == self._rms_window else self._ring_head + 1
        )
        self._price1 = price
        self._pb2 = self._pb1
        self._pb1 = pb
        self._samples_seen = prospective_count

        computed = PassbandOutput(
            passband=pb if prospective_count >= 2 else math.nan,
            rms=rms,
            negative_rms=-rms,
        )
        self._last_output = computed
        return computed

    def _wrap(self, timestamp: datetime.datetime, computed: PassbandOutput) -> Output:
        if math.isnan(computed.negative_rms) or math.isnan(computed.rms):
            band_item = Band.empty(timestamp)
        else:
            band_item = Band(timestamp, computed.negative_rms, computed.rms)
        return [
            Scalar(timestamp, computed.passband),
            Scalar(timestamp, computed.rms),
            Scalar(timestamp, computed.negative_rms),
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
