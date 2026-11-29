"""John F. Ehlers' Ultimate Bands indicator (TASC May 2024)."""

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
    UltimateBandsParams,
    default_params,
    ultimate_bands_band_mnemonic,
    ultimate_bands_lower_mnemonic,
    ultimate_bands_mnemonic,
    ultimate_bands_standard_deviation_mnemonic,
    ultimate_bands_upper_mnemonic,
)

PI: float = math.pi
SQRT_TWO: float = math.sqrt(2.0)
PASSTHROUGH_COUNT: int = 3


class BandsOutput(NamedTuple):
    """Four scalar outputs emitted per sample by UltimateBands."""

    center: float
    standard_deviation: float
    upper: float
    lower: float


class UltimateBandsState(NamedTuple):
    """Immutable diagnostic snapshot of committed internal UltimateBands state."""

    accepted_samples: int
    price1: float
    price2: float
    output1: float
    output2: float
    persistent_standard_deviation: float


def _unavailable_output() -> BandsOutput:
    return BandsOutput(math.nan, math.nan, math.nan, math.nan)


def _validate_length(value: object) -> int:
    if isinstance(value, bool) or not isinstance(value, int) or value < 1:
        raise ValueError("length must be an integer >= 1")
    return value


def _validate_num_standard_deviations(value: object) -> float:
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        raise ValueError("num_standard_deviations must be a finite real >= 0")
    try:
        numeric = float(value)
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError("num_standard_deviations must be a finite real >= 0") from error
    if not math.isfinite(numeric) or numeric < 0.0:
        raise ValueError("num_standard_deviations must be a finite real >= 0")
    return numeric


def _validate_sample(value: object) -> float:
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        raise ValueError("sample must be a real number; NaN may mark missing data")
    try:
        price = float(value)
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError("sample must be finite or NaN") from error
    if math.isinf(price):
        raise ValueError("sample must be finite or NaN")
    return price


class UltimateBands(Indicator):
    """John F. Ehlers' Ultimate Bands indicator (ULB)."""

    def __init__(self, params: Optional[UltimateBandsParams] = None) -> None:
        source = default_params() if params is None else params
        if not isinstance(source, UltimateBandsParams):
            raise ValueError("params must be an UltimateBandsParams or None")

        length = _validate_length(source.length)
        num_standard_deviations = _validate_num_standard_deviations(
            source.num_standard_deviations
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

        period = float(length)
        angle = SQRT_TWO * PI / period
        a1 = math.exp(-angle)
        b1 = 2.0 * a1 * math.cos(angle)
        c2 = b1
        c3 = -a1 * a1
        c1 = (1.0 + c2 - c3) / 4.0

        self._parameters = UltimateBandsParams(
            length=length,
            num_standard_deviations=num_standard_deviations,
            bar_component=source.bar_component,
            quote_component=source.quote_component,
            trade_component=source.trade_component,
        )
        self._length: int = length
        self._num_standard_deviations: float = num_standard_deviations
        self._c1: float = c1
        self._c2: float = c2
        self._c3: float = c3

        self.mnemonic: str = ultimate_bands_mnemonic(self._parameters)
        self.description: str = f"Ultimate Bands {self.mnemonic}"
        self._mnemonic_sd: str = ultimate_bands_standard_deviation_mnemonic(
            self._parameters
        )
        self._description_sd: str = (
            f"Ultimate Bands standard deviation {self._mnemonic_sd}"
        )
        self._mnemonic_upper: str = ultimate_bands_upper_mnemonic(self._parameters)
        self._description_upper: str = f"Ultimate Bands upper {self._mnemonic_upper}"
        self._mnemonic_lower: str = ultimate_bands_lower_mnemonic(self._parameters)
        self._description_lower: str = f"Ultimate Bands lower {self._mnemonic_lower}"
        self._mnemonic_band: str = ultimate_bands_band_mnemonic(self._parameters)
        self._description_band: str = f"Ultimate Bands band {self._mnemonic_band}"

        self._bar_func: Callable[[Bar], float] = bar_component_value(bar_comp)
        self._quote_func: Callable[[Quote], float] = quote_component_value(quote_comp)
        self._trade_func: Callable[[Trade], float] = trade_component_value(trade_comp)

        self._samples_seen: int = 0
        self._price1: float = 0.0
        self._price2: float = 0.0
        self._output1: float = 0.0
        self._output2: float = 0.0
        self._squares_ring: list[float] = [0.0] * self._length
        self._ring_head: int = 0
        self._persistent_sd: float = 0.0
        self._output: BandsOutput = _unavailable_output()
        self.reset()

    @staticmethod
    def create(params: Optional[UltimateBandsParams] = None) -> UltimateBands:
        """Construct an instance from validated parameters."""
        return UltimateBands(params)

    @staticmethod
    def create_default() -> UltimateBands:
        """Construct an instance using Ehlers' May 2024 defaults."""
        return UltimateBands(default_params())

    def reset(self) -> None:
        """Reset streaming state while preserving configuration."""
        self._samples_seen = 0
        self._price1 = 0.0
        self._price2 = 0.0
        self._output1 = 0.0
        self._output2 = 0.0
        for position in range(self._length):
            self._squares_ring[position] = 0.0
        self._ring_head = 0
        self._persistent_sd = 0.0
        self._output = _unavailable_output()

    @property
    def parameters(self) -> UltimateBandsParams:
        return self._parameters

    @property
    def length(self) -> int:
        return self._length

    @property
    def num_standard_deviations(self) -> float:
        return self._num_standard_deviations

    @property
    def warmup_bars(self) -> int:
        return self._length - 1

    @property
    def samples_seen(self) -> int:
        return self._samples_seen

    @property
    def center(self) -> float:
        return self._output.center

    @property
    def standard_deviation(self) -> float:
        return self._output.standard_deviation

    @property
    def upper(self) -> float:
        return self._output.upper

    @property
    def lower(self) -> float:
        return self._output.lower

    @property
    def output(self) -> BandsOutput:
        return self._output

    @property
    def state(self) -> UltimateBandsState:
        return UltimateBandsState(
            self._samples_seen,
            self._price1,
            self._price2,
            self._output1,
            self._output2,
            self._persistent_sd,
        )

    def is_primed(self) -> bool:
        return self._samples_seen >= self._length

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.ULTIMATE_BANDS,
            self.mnemonic,
            self.description,
            [
                OutputText(mnemonic=self.mnemonic, description=self.description),
                OutputText(mnemonic=self._mnemonic_sd, description=self._description_sd),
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

    def update(self, sample: float) -> BandsOutput:
        """Consume one scalar sample and return center, standard_deviation, upper, lower."""
        price = _validate_sample(sample)
        if math.isnan(price):
            return _unavailable_output()

        if self._samples_seen < PASSTHROUGH_COUNT:
            center = price
        else:
            center = (
                (1.0 - self._c1) * price
                + (2.0 * self._c1 - self._c2) * self._price1
                - (self._c1 + self._c3) * self._price2
                + self._c2 * self._output1
                + self._c3 * self._output2
            )

        if not math.isfinite(center):
            raise ValueError("indicator arithmetic overflowed")

        residual = price - center
        square = residual * residual
        if not math.isfinite(square):
            raise ValueError("residual square overflowed")

        prospective_count = self._samples_seen + 1
        next_sd = self._persistent_sd

        if prospective_count < self._length:
            computed = BandsOutput(center, math.nan, math.nan, math.nan)
        else:
            sum_squares = 0.0
            sum_squares += square
            cursor = self._ring_head
            for _ in range(1, self._length):
                cursor = self._length - 1 if cursor == 0 else cursor - 1
                sum_squares += self._squares_ring[cursor]
            if not math.isfinite(sum_squares):
                raise ValueError("residual sum of squares overflowed")

            if sum_squares != 0.0:
                next_sd = math.sqrt(sum_squares / self._length)

            displacement = self._num_standard_deviations * next_sd
            upper = center + displacement
            lower = center - displacement
            if not math.isfinite(upper) or not math.isfinite(lower):
                raise ValueError("band displacement overflowed")
            computed = BandsOutput(center, next_sd, upper, lower)

        self._price2 = self._price1
        self._price1 = price
        self._output2 = self._output1
        self._output1 = center
        self._squares_ring[self._ring_head] = square
        self._ring_head = (
            0 if self._ring_head + 1 == self._length else self._ring_head + 1
        )
        self._persistent_sd = next_sd
        self._samples_seen = prospective_count
        self._output = computed
        return computed

    def _wrap(self, timestamp: datetime.datetime, computed: BandsOutput) -> Output:
        if math.isnan(computed.lower) or math.isnan(computed.upper):
            band_item = Band.empty(timestamp)
        else:
            band_item = Band(timestamp, computed.lower, computed.upper)
        return [
            Scalar(timestamp, computed.center),
            Scalar(timestamp, computed.standard_deviation),
            Scalar(timestamp, computed.upper),
            Scalar(timestamp, computed.lower),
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
