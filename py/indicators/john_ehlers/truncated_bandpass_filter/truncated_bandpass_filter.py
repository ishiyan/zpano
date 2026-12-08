"""John F. Ehlers' Truncated Bandpass Filter (TBPF) streaming indicator (TASC July 2020)."""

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
    TruncatedBandpassFilterParams,
    default_params,
    truncated_bandpass_filter_bandpass_mnemonic,
    truncated_bandpass_filter_mnemonic,
)

MIN_PERIOD: int = 3
MIN_LENGTH: int = 1
MAX_LENGTH: int = 97
BANDPASS_WARMUP_BARS: int = 3


class TruncatedBandpassFilterResult(NamedTuple):
    """Two scalar outputs emitted per sample by TruncatedBandpassFilter."""

    truncated_bandpass: float
    bandpass: float


BandpassOutput = TruncatedBandpassFilterResult


class TruncatedBandpassFilterState(NamedTuple):
    """Immutable diagnostic snapshot of committed internal TruncatedBandpassFilter state."""

    accepted_samples: int
    price_count: int
    bp_lag_one: float
    bp_lag_two: float


def _unavailable_output() -> TruncatedBandpassFilterResult:
    return TruncatedBandpassFilterResult(
        truncated_bandpass=math.nan,
        bandpass=math.nan,
    )


def _validate_period(candidate: object) -> int:
    if isinstance(candidate, bool) or not isinstance(candidate, int) or candidate < MIN_PERIOD:
        raise ValueError("period must be an integer of at least 3")
    return candidate


def _validate_length(candidate: object) -> int:
    if (
        isinstance(candidate, bool)
        or not isinstance(candidate, int)
        or not MIN_LENGTH <= candidate <= MAX_LENGTH
    ):
        raise ValueError("length must be an integer from 1 through 97")
    return candidate


def _validate_bandwidth(candidate: object, period: int) -> float:
    if isinstance(candidate, bool) or not isinstance(candidate, (int, float)):
        raise ValueError("bandwidth must be a finite positive fraction")
    try:
        converted = float(candidate)
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError("bandwidth must be a finite positive fraction") from error
    if not math.isfinite(converted) or not 0.0 < converted < period / 4.0:
        raise ValueError("bandwidth must be finite with 0 < bandwidth < period/4")
    return converted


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


class TruncatedBandpassFilter(Indicator):
    """John F. Ehlers' Truncated Bandpass Filter (TBPF) indicator."""

    def __init__(self, params: Optional[TruncatedBandpassFilterParams] = None) -> None:
        source = default_params() if params is None else params
        if not isinstance(source, TruncatedBandpassFilterParams):
            raise ValueError("params must be a TruncatedBandpassFilterParams or None")

        period = _validate_period(source.period)
        length = _validate_length(source.length)
        bandwidth = _validate_bandwidth(source.bandwidth, period)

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

        l1 = math.cos(math.radians(360.0 / period))
        g1 = math.cos(math.radians(bandwidth * 360.0 / period))
        if not 0.0 < g1 < 1.0:
            raise ValueError("parameters must yield numerically resolvable stable coefficients")
        radicand = 1.0 / (g1 * g1) - 1.0
        if not math.isfinite(radicand) or radicand < 0.0:
            raise ValueError("parameters must yield numerically resolvable stable coefficients")
        s1 = 1.0 / g1 - math.sqrt(radicand)
        if not -1.0 < l1 < 1.0 or not 0.0 < s1 < 1.0:
            raise ValueError("parameters must yield numerically resolvable stable coefficients")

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

        resolved_params = TruncatedBandpassFilterParams(
            period=period,
            bandwidth=bandwidth,
            length=length,
            bar_component=bar_comp,
            quote_component=quote_comp,
            trade_component=trade_comp,
        )
        self._parameters = resolved_params
        self._period = period
        self._bandwidth = bandwidth
        self._length = length
        self._l1 = l1
        self._s1 = s1

        self.mnemonic = truncated_bandpass_filter_mnemonic(resolved_params)
        self.description = f"Truncated bandpass filter {self.mnemonic}"
        self._mnemonic_bandpass = truncated_bandpass_filter_bandpass_mnemonic(resolved_params)
        self._description_bandpass = (
            f"Truncated bandpass filter standard bandpass {self._mnemonic_bandpass}"
        )

        self._bar_func: Callable[[Bar], float] = bar_component_value(bar_comp)
        self._quote_func: Callable[[Quote], float] = quote_component_value(quote_comp)
        self._trade_func: Callable[[Trade], float] = trade_component_value(trade_comp)

        self._samples_seen = 0
        self._prices: list[float] = []
        self._bp_lag_one = 0.0
        self._bp_lag_two = 0.0
        self._last_output = _unavailable_output()

    @staticmethod
    def create(
        params: Optional[TruncatedBandpassFilterParams] = None,
    ) -> TruncatedBandpassFilter:
        """Create a TruncatedBandpassFilter instance from explicit or default parameters."""
        return TruncatedBandpassFilter(params)

    @staticmethod
    def create_default() -> TruncatedBandpassFilter:
        """Create a TruncatedBandpassFilter instance with July 2020 TASC defaults."""
        return TruncatedBandpassFilter(default_params())

    def reset(self) -> None:
        """Restore zero recursive seeds and discard accumulated price history."""
        self._samples_seen = 0
        self._prices = []
        self._bp_lag_one = 0.0
        self._bp_lag_two = 0.0
        self._last_output = _unavailable_output()

    @property
    def parameters(self) -> TruncatedBandpassFilterParams:
        return self._parameters

    @property
    def period(self) -> int:
        return self._period

    @property
    def bandwidth(self) -> float:
        return self._bandwidth

    @property
    def length(self) -> int:
        return self._length

    @property
    def bandpass_warmup_bars(self) -> int:
        return BANDPASS_WARMUP_BARS

    @property
    def truncated_warmup_bars(self) -> int:
        return self._length + 1

    @property
    def warmup_bars(self) -> int:
        return max(self.bandpass_warmup_bars, self.truncated_warmup_bars)

    @property
    def samples_seen(self) -> int:
        return self._samples_seen

    @property
    def truncated_bandpass(self) -> float:
        return self._last_output.truncated_bandpass

    @property
    def bandpass(self) -> float:
        return self._last_output.bandpass

    @property
    def output(self) -> TruncatedBandpassFilterResult:
        return self._last_output

    def is_bandpass_primed(self) -> bool:
        """Return whether the standard bandpass output is primed (>= 4 accepted samples)."""
        return self._samples_seen > BANDPASS_WARMUP_BARS

    def is_truncated_primed(self) -> bool:
        """Return whether the truncated bandpass output is primed (>= length + 2 accepted samples)."""
        return self._samples_seen > self._length + 1

    def is_primed(self) -> bool:
        """Return whether both outputs are primed."""
        return self._samples_seen > self.warmup_bars

    def state(self) -> TruncatedBandpassFilterState:
        """Return an immutable snapshot of committed internal state."""
        return TruncatedBandpassFilterState(
            accepted_samples=self._samples_seen,
            price_count=len(self._prices),
            bp_lag_one=self._bp_lag_one,
            bp_lag_two=self._bp_lag_two,
        )

    def metadata(self) -> Metadata:
        """Describe the indicator and its two scalar outputs."""
        return build_metadata(
            Identifier.TRUNCATED_BANDPASS_FILTER,
            self.mnemonic,
            self.description,
            [
                OutputText(self.mnemonic, self.description),
                OutputText(self._mnemonic_bandpass, self._description_bandpass),
            ],
        )

    def update(self, sample: float) -> TruncatedBandpassFilterResult:
        """Consume one scalar price sample and return TruncatedBandpassFilterResult."""
        price = _validate_sample(sample)
        if math.isnan(price):
            return _unavailable_output()

        current_bar = self._samples_seen + 1
        if current_bar <= BANDPASS_WARMUP_BARS:
            bp_internal = 0.0
        else:
            difference = price - self._prices[1]
            bp_internal = (
                0.5 * (1.0 - self._s1) * difference
                + self._l1 * (1.0 + self._s1) * self._bp_lag_one
                - self._s1 * self._bp_lag_two
            )
            if not math.isfinite(difference) or not math.isfinite(bp_internal):
                raise ValueError("bandpass arithmetic must remain finite")

        candidate_prices = [price] + self._prices[: self._length + 1]
        bpt_value = math.nan
        if len(candidate_prices) == self._length + 2:
            trunc = [0.0] * (self._length + 3)
            for count in range(self._length, 0, -1):
                difference = candidate_prices[count - 1] - candidate_prices[count + 1]
                trunc[count] = (
                    0.5 * (1.0 - self._s1) * difference
                    + self._l1 * (1.0 + self._s1) * trunc[count + 1]
                    - self._s1 * trunc[count + 2]
                )
                if not math.isfinite(difference) or not math.isfinite(trunc[count]):
                    raise ValueError("truncated bandpass arithmetic must remain finite")
            bpt_value = trunc[1]

        self._prices = candidate_prices
        self._bp_lag_two = self._bp_lag_one
        self._bp_lag_one = bp_internal
        self._samples_seen = current_bar

        computed = TruncatedBandpassFilterResult(
            truncated_bandpass=bpt_value,
            bandpass=bp_internal if current_bar > BANDPASS_WARMUP_BARS else math.nan,
        )
        self._last_output = computed
        return computed

    def _wrap(
        self,
        timestamp: datetime.datetime,
        computed: TruncatedBandpassFilterResult,
    ) -> Output:
        return [
            Scalar(timestamp, computed.truncated_bandpass),
            Scalar(timestamp, computed.bandpass),
        ]

    def update_scalar(self, sample: Scalar) -> Output:
        return self._wrap(sample.time, self.update(sample.value))

    def update_bar(self, sample: Bar) -> Output:
        return self._wrap(sample.time, self.update(self._bar_func(sample)))

    def update_quote(self, sample: Quote) -> Output:
        return self._wrap(sample.time, self.update(self._quote_func(sample)))

    def update_trade(self, sample: Trade) -> Output:
        return self._wrap(sample.time, self.update(self._trade_func(sample)))
