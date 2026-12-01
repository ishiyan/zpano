"""Ehlers' Laguerre Filter (Technical Analysis of Stocks & Commodities, July 2025)."""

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
    LaguerreFilterParams,
    default_params,
    laguerre_filter_mnemonic,
    laguerre_filter_ultimate_smoother_mnemonic,
)

SQRT_TWO: float = math.sqrt(2.0)
PASSTHROUGH_COUNT: int = 3


class LaguerreFilterResult(NamedTuple):
    """Weighted five-tap Laguerre filter value and companion L0 Ultimate Smoother."""

    laguerre: float
    ultimate_smoother: float


class LaguerreFilterState(NamedTuple):
    """Immutable diagnostic snapshot of committed internal Laguerre Filter state."""

    accepted_samples: int
    price1: float
    price2: float
    output1: float
    output2: float
    stages: tuple[float, float, float, float, float]


def _validate_length(value: object) -> float:
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        raise ValueError("length must be a finite real >= 1.0")
    try:
        numeric = float(value)
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError("length must be a finite real >= 1.0") from error
    if not math.isfinite(numeric) or numeric < 1.0:
        raise ValueError("length must be a finite real >= 1.0")
    return numeric


def _validate_gamma(value: object) -> float:
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        raise ValueError("gamma must be a finite real in [0.0, 1.0)")
    try:
        numeric = float(value)
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError("gamma must be a finite real in [0.0, 1.0)") from error
    if not math.isfinite(numeric) or not 0.0 <= numeric < 1.0:
        raise ValueError("gamma must be a finite real in [0.0, 1.0)")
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


class LaguerreFilter(Indicator):
    """Ehlers' July 2025 five-tap Laguerre Filter with Ultimate Smoother L0 stage."""

    def __init__(
        self,
        params: Optional[LaguerreFilterParams] = None,
    ) -> None:
        source = default_params() if params is None else params
        length = _validate_length(source.length)
        gamma = _validate_gamma(source.gamma)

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

        angle = SQRT_TWO * math.pi / length
        a1 = math.exp(-angle)
        b1 = 2.0 * a1 * math.cos(angle)
        c2 = b1
        c3 = -a1 * a1
        c1 = (1.0 + c2 - c3) / 4.0

        self._parameters = LaguerreFilterParams(
            length=length,
            gamma=gamma,
            bar_component=source.bar_component,
            quote_component=source.quote_component,
            trade_component=source.trade_component,
        )
        self._length: float = length
        self._gamma: float = gamma
        self._c1: float = c1
        self._c2: float = c2
        self._c3: float = c3

        self.mnemonic: str = laguerre_filter_mnemonic(self._parameters)
        self.description: str = f"Laguerre filter {self.mnemonic}"
        self._mnemonic_ultimate_smoother: str = (
            laguerre_filter_ultimate_smoother_mnemonic(self._parameters)
        )
        self._description_ultimate_smoother: str = (
            f"Laguerre filter Ultimate Smoother {self._mnemonic_ultimate_smoother}"
        )

        self._bar_func: Callable[[Bar], float] = bar_component_value(bar_comp)
        self._quote_func: Callable[[Quote], float] = quote_component_value(quote_comp)
        self._trade_func: Callable[[Trade], float] = trade_component_value(trade_comp)

        self._samples_seen: int = 0
        self._price1: float = 0.0
        self._price2: float = 0.0
        self._output1: float = 0.0
        self._output2: float = 0.0
        self._stages: tuple[float, float, float, float, float] = (
            0.0,
            0.0,
            0.0,
            0.0,
            0.0,
        )
        self._output: LaguerreFilterResult = LaguerreFilterResult(math.nan, math.nan)

    @staticmethod
    def create(
        params: Optional[LaguerreFilterParams] = None,
    ) -> LaguerreFilter:
        """Construct an instance from validated parameters."""
        return LaguerreFilter(params)

    @staticmethod
    def create_default() -> LaguerreFilter:
        """Construct an instance using Ehlers' July 2025 TASC defaults."""
        return LaguerreFilter(default_params())

    def reset(self) -> None:
        """Reset all Ultimate Smoother and Laguerre stage histories."""
        self._samples_seen = 0
        self._price1 = 0.0
        self._price2 = 0.0
        self._output1 = 0.0
        self._output2 = 0.0
        self._stages = (0.0, 0.0, 0.0, 0.0, 0.0)
        self._output = LaguerreFilterResult(math.nan, math.nan)

    @property
    def parameters(self) -> LaguerreFilterParams:
        return self._parameters

    @property
    def length(self) -> float:
        return self._length

    @property
    def gamma(self) -> float:
        return self._gamma

    @property
    def warmup_bars(self) -> int:
        return 0

    @property
    def samples_seen(self) -> int:
        return self._samples_seen

    @property
    def value(self) -> float:
        return self._output.laguerre

    @property
    def laguerre(self) -> float:
        return self._output.laguerre

    @property
    def ultimate_smoother(self) -> float:
        return self._output.ultimate_smoother

    @property
    def output(self) -> LaguerreFilterResult:
        return self._output

    @property
    def stages(self) -> tuple[float, float, float, float, float]:
        return self._stages

    @property
    def state(self) -> LaguerreFilterState:
        return LaguerreFilterState(
            self._samples_seen,
            self._price1,
            self._price2,
            self._output1,
            self._output2,
            self._stages,
        )

    def is_primed(self) -> bool:
        return self._samples_seen >= 1

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.LAGUERRE_FILTER,
            self.mnemonic,
            self.description,
            [
                OutputText(mnemonic=self.mnemonic, description=self.description),
                OutputText(
                    mnemonic=self._mnemonic_ultimate_smoother,
                    description=self._description_ultimate_smoother,
                ),
            ],
        )

    def update(self, sample: float) -> LaguerreFilterResult:
        """Consume one scalar sample and return the Laguerre filter and L0 smoother."""
        price = _validate_sample(sample)
        if math.isnan(price):
            return LaguerreFilterResult(math.nan, math.nan)

        if self._samples_seen < PASSTHROUGH_COUNT:
            l0 = price
        else:
            l0 = (
                (1.0 - self._c1) * price
                + (2.0 * self._c1 - self._c2) * self._price1
                - (self._c1 + self._c3) * self._price2
                + self._c2 * self._output1
                + self._c3 * self._output2
            )

        old_stages = self._stages
        gamma = self._gamma
        l1 = -gamma * old_stages[0] + old_stages[0] + gamma * old_stages[1]
        l2 = -gamma * old_stages[1] + old_stages[1] + gamma * old_stages[2]
        l3 = -gamma * old_stages[2] + old_stages[2] + gamma * old_stages[3]
        l4 = -gamma * old_stages[3] + old_stages[3] + gamma * old_stages[4]
        laguerre = (l0 + 4.0 * l1 + 6.0 * l2 + 4.0 * l3 + l4) / 16.0

        if not all(
            math.isfinite(candidate)
            for candidate in (l0, l1, l2, l3, l4, laguerre)
        ):
            raise ValueError("indicator arithmetic overflowed")

        self._price2 = self._price1
        self._price1 = price
        self._output2 = self._output1
        self._output1 = l0
        self._stages = (l0, l1, l2, l3, l4)
        self._samples_seen += 1
        computed = LaguerreFilterResult(laguerre, l0)
        self._output = computed
        return computed

    def _wrap(
        self,
        time: datetime.datetime,
        computed: LaguerreFilterResult,
    ) -> Output:
        return [
            Scalar(time, computed.laguerre),
            Scalar(time, computed.ultimate_smoother),
        ]

    def update_scalar(self, sample: Scalar) -> Output:
        return self._wrap(sample.time, self.update(sample.value))

    def update_bar(self, sample: Bar) -> Output:
        return self._wrap(sample.time, self.update(self._bar_func(sample)))

    def update_quote(self, sample: Quote) -> Output:
        return self._wrap(sample.time, self.update(self._quote_func(sample)))

    def update_trade(self, sample: Trade) -> Output:
        return self._wrap(sample.time, self.update(self._trade_func(sample)))
