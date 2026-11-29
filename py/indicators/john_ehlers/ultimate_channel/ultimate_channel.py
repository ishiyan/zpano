"""John F. Ehlers' Ultimate Channel indicator (TASC May 2024)."""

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
    UltimateChannelParams,
    default_params,
    ultimate_channel_band_mnemonic,
    ultimate_channel_lower_mnemonic,
    ultimate_channel_mnemonic,
    ultimate_channel_smoothed_true_range_mnemonic,
    ultimate_channel_upper_mnemonic,
)

PI: float = math.pi
SQRT_TWO: float = math.sqrt(2.0)
PASSTHROUGH_COUNT: int = 3
MIN_PERIOD: float = 1.0


class ChannelOutput(NamedTuple):
    """Four scalar outputs emitted per sample by UltimateChannel."""

    center: float
    smoothed_true_range: float
    upper: float
    lower: float


class SmootherState(NamedTuple):
    """Immutable diagnostic snapshot of one inner UltimateSmoother filter."""

    accepted_samples: int
    price1: float
    price2: float
    output1: float
    output2: float


class UltimateChannelState(NamedTuple):
    """Immutable diagnostic snapshot of committed internal UltimateChannel state."""

    accepted_samples: int
    previous_close: Optional[float]
    center: SmootherState
    smoothed_true_range: SmootherState


def _unavailable_output() -> ChannelOutput:
    return ChannelOutput(math.nan, math.nan, math.nan, math.nan)


def _validate_period(value: object, name: str) -> float:
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        raise ValueError(f"{name} must be a finite real >= 1.0")
    try:
        numeric = float(value)
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError(f"{name} must be a finite real >= 1.0") from error
    if not math.isfinite(numeric) or numeric < MIN_PERIOD:
        raise ValueError(f"{name} must be a finite real >= 1.0")
    return numeric


def _validate_num_strs(value: object) -> float:
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        raise ValueError("num_strs must be a finite real >= 0.0")
    try:
        numeric = float(value)
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError("num_strs must be a finite real >= 0.0") from error
    if not math.isfinite(numeric) or numeric < 0.0:
        raise ValueError("num_strs must be a finite real >= 0.0")
    return numeric


def _validate_sample(value: object) -> float:
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        raise ValueError("sample must be a real number; NaN may mark missing data")
    try:
        numeric = float(value)
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError("sample must be finite or NaN") from error
    if math.isinf(numeric):
        raise ValueError("sample must be finite or NaN")
    return numeric


class _SmootherCore:
    """Internal second-order Ultimate Smoother with two-phase preview/commit."""

    __slots__ = (
        "c1",
        "c2",
        "c3",
        "count",
        "price1",
        "price2",
        "output1",
        "output2",
    )

    def __init__(self, period: float) -> None:
        angle = SQRT_TWO * PI / period
        a1 = math.exp(-angle)
        b1 = 2.0 * a1 * math.cos(angle)
        c2 = b1
        c3 = -a1 * a1
        c1 = (1.0 + c2 - c3) / 4.0

        self.c1: float = c1
        self.c2: float = c2
        self.c3: float = c3
        self.count: int = 0
        self.price1: float = 0.0
        self.price2: float = 0.0
        self.output1: float = 0.0
        self.output2: float = 0.0

    def reset(self) -> None:
        self.count = 0
        self.price1 = 0.0
        self.price2 = 0.0
        self.output1 = 0.0
        self.output2 = 0.0

    def preview(self, sample: float) -> float:
        if self.count < PASSTHROUGH_COUNT:
            candidate = sample
        else:
            candidate = (
                (1.0 - self.c1) * sample
                + (2.0 * self.c1 - self.c2) * self.price1
                - (self.c1 + self.c3) * self.price2
                + self.c2 * self.output1
                + self.c3 * self.output2
            )
        if not math.isfinite(candidate):
            raise ValueError("indicator arithmetic overflowed")
        return candidate

    def commit(self, sample: float, candidate: float) -> None:
        self.price2 = self.price1
        self.price1 = sample
        self.output2 = self.output1
        self.output1 = candidate
        self.count += 1

    def snapshot(self) -> SmootherState:
        return SmootherState(
            self.count,
            self.price1,
            self.price2,
            self.output1,
            self.output2,
        )


class UltimateChannel(Indicator):
    """John F. Ehlers' Ultimate Channel indicator (ULCH)."""

    def __init__(self, params: Optional[UltimateChannelParams] = None) -> None:
        source = default_params() if params is None else params
        if not isinstance(source, UltimateChannelParams):
            raise ValueError("params must be an UltimateChannelParams or None")

        length = _validate_period(source.length, "length")
        str_length = _validate_period(source.str_length, "str_length")
        num_strs = _validate_num_strs(source.num_strs)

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

        self._parameters = UltimateChannelParams(
            length=length,
            str_length=str_length,
            num_strs=num_strs,
            bar_component=source.bar_component,
            quote_component=source.quote_component,
            trade_component=source.trade_component,
        )
        self._length: float = length
        self._str_length: float = str_length
        self._num_strs: float = num_strs
        self._center_filter = _SmootherCore(length)
        self._range_filter = _SmootherCore(str_length)

        self.mnemonic: str = ultimate_channel_mnemonic(self._parameters)
        self.description: str = f"Ultimate Channel {self.mnemonic}"
        self._mnemonic_str: str = ultimate_channel_smoothed_true_range_mnemonic(
            self._parameters
        )
        self._description_str: str = (
            f"Ultimate Channel smoothed true range {self._mnemonic_str}"
        )
        self._mnemonic_upper: str = ultimate_channel_upper_mnemonic(self._parameters)
        self._description_upper: str = (
            f"Ultimate Channel upper {self._mnemonic_upper}"
        )
        self._mnemonic_lower: str = ultimate_channel_lower_mnemonic(self._parameters)
        self._description_lower: str = (
            f"Ultimate Channel lower {self._mnemonic_lower}"
        )
        self._mnemonic_band: str = ultimate_channel_band_mnemonic(self._parameters)
        self._description_band: str = f"Ultimate Channel band {self._mnemonic_band}"

        self._bar_func: Callable[[Bar], float] = bar_component_value(bar_comp)
        self._quote_func: Callable[[Quote], float] = quote_component_value(quote_comp)
        self._trade_func: Callable[[Trade], float] = trade_component_value(trade_comp)

        self._samples_seen: int = 0
        self._previous_close: Optional[float] = None
        self._output: ChannelOutput = _unavailable_output()
        self.reset()

    @staticmethod
    def create(params: Optional[UltimateChannelParams] = None) -> UltimateChannel:
        """Construct an instance from validated parameters."""
        return UltimateChannel(params)

    @staticmethod
    def create_default() -> UltimateChannel:
        """Construct an instance using Ehlers' May 2024 defaults."""
        return UltimateChannel(default_params())

    def reset(self) -> None:
        """Reset streaming state while preserving configuration."""
        self._center_filter.reset()
        self._range_filter.reset()
        self._samples_seen = 0
        self._previous_close = None
        self._output = _unavailable_output()

    @property
    def parameters(self) -> UltimateChannelParams:
        return self._parameters

    @property
    def length(self) -> float:
        return self._length

    @property
    def str_length(self) -> float:
        return self._str_length

    @property
    def num_strs(self) -> float:
        return self._num_strs

    @property
    def warmup_bars(self) -> int:
        return 0

    @property
    def samples_seen(self) -> int:
        return self._samples_seen

    @property
    def center(self) -> float:
        return self._output.center

    @property
    def smoothed_true_range(self) -> float:
        return self._output.smoothed_true_range

    @property
    def upper(self) -> float:
        return self._output.upper

    @property
    def lower(self) -> float:
        return self._output.lower

    @property
    def output(self) -> ChannelOutput:
        return self._output

    @property
    def state(self) -> UltimateChannelState:
        return UltimateChannelState(
            self._samples_seen,
            self._previous_close,
            self._center_filter.snapshot(),
            self._range_filter.snapshot(),
        )

    def is_primed(self) -> bool:
        return self._samples_seen >= 1

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.ULTIMATE_CHANNEL,
            self.mnemonic,
            self.description,
            [
                OutputText(mnemonic=self.mnemonic, description=self.description),
                OutputText(
                    mnemonic=self._mnemonic_str,
                    description=self._description_str,
                ),
                OutputText(
                    mnemonic=self._mnemonic_upper,
                    description=self._description_upper,
                ),
                OutputText(
                    mnemonic=self._mnemonic_lower,
                    description=self._description_lower,
                ),
                OutputText(
                    mnemonic=self._mnemonic_band,
                    description=self._description_band,
                ),
            ],
        )

    def _update_components(
        self,
        center_sample: object,
        close: object,
        high: object,
        low: object,
    ) -> ChannelOutput:
        center_price = _validate_sample(center_sample)
        close_price = _validate_sample(close)
        high_price = _validate_sample(high)
        low_price = _validate_sample(low)

        if (
            math.isnan(center_price)
            or math.isnan(close_price)
            or math.isnan(high_price)
            or math.isnan(low_price)
        ):
            return _unavailable_output()

        if low_price > close_price or close_price > high_price:
            raise ValueError("bar must satisfy low <= close <= high")

        if self._previous_close is None:
            true_range = high_price - low_price
        else:
            true_high = max(high_price, self._previous_close)
            true_low = min(low_price, self._previous_close)
            true_range = true_high - true_low

        if not math.isfinite(true_range):
            raise ValueError("true range arithmetic overflowed")

        center_value = self._center_filter.preview(center_price)
        str_value = self._range_filter.preview(true_range)
        displacement = self._num_strs * str_value
        upper_value = center_value + displacement
        lower_value = center_value - displacement
        if not math.isfinite(upper_value) or not math.isfinite(lower_value):
            raise ValueError("channel displacement overflowed")

        computed = ChannelOutput(center_value, str_value, upper_value, lower_value)
        self._center_filter.commit(center_price, center_value)
        self._range_filter.commit(true_range, str_value)
        self._previous_close = close_price
        self._samples_seen += 1
        self._output = computed
        return computed

    def update(self, close: float, high: float, low: float) -> ChannelOutput:
        """Consume one HLC observation and return center, smoothed_true_range, upper, lower."""
        return self._update_components(close, close, high, low)

    def _wrap(self, timestamp: datetime.datetime, computed: ChannelOutput) -> Output:
        if math.isnan(computed.lower) or math.isnan(computed.upper):
            band_item = Band.empty(timestamp)
        else:
            band_item = Band(timestamp, computed.lower, computed.upper)
        return [
            Scalar(timestamp, computed.center),
            Scalar(timestamp, computed.smoothed_true_range),
            Scalar(timestamp, computed.upper),
            Scalar(timestamp, computed.lower),
            band_item,
        ]

    def update_scalar(self, sample: Scalar) -> Output:
        price = _validate_sample(sample.value)
        return self._wrap(
            sample.time,
            self._update_components(price, price, price, price),
        )

    def update_bar(self, sample: Bar) -> Output:
        center_sample = self._bar_func(sample)
        return self._wrap(
            sample.time,
            self._update_components(
                center_sample,
                sample.close,
                sample.high,
                sample.low,
            ),
        )

    def update_quote(self, sample: Quote) -> Output:
        price = _validate_sample(self._quote_func(sample))
        return self._wrap(
            sample.time,
            self._update_components(price, price, price, price),
        )

    def update_trade(self, sample: Trade) -> Output:
        price = _validate_sample(self._trade_func(sample))
        return self._wrap(
            sample.time,
            self._update_components(price, price, price, price),
        )
