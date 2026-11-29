"""Ehlers' Ultimate Smoother indicator (TASC April 2024)."""

from __future__ import annotations

import math
from typing import NamedTuple, Optional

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
from ...core.line_indicator import LineIndicator
from ...core.metadata import Metadata
from ...core.output import Output
from .params import (
    UltimateSmootherParams,
    default_params,
    ultimate_smoother_mnemonic,
)

PI: float = math.pi
SQRT_TWO: float = math.sqrt(2.0)
MIN_PERIOD: float = 1.0
PASSTHROUGH_COUNT: int = 3


class UltimateSmootherState(NamedTuple):
    """Immutable diagnostic snapshot of committed internal Ultimate Smoother state."""

    accepted_samples: int
    price1: float
    price2: float
    output1: float
    output2: float


def _validate_real(value: object, name: str, minimum: float) -> float:
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        raise ValueError(f"{name} must be a finite real >= {minimum}")
    try:
        numeric = float(value)
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError(f"{name} must be a finite real >= {minimum}") from error
    if not math.isfinite(numeric) or numeric < minimum:
        raise ValueError(f"{name} must be a finite real >= {minimum}")
    return numeric


def _validate_sample(sample: object) -> float:
    if isinstance(sample, bool) or not isinstance(sample, (int, float)):
        raise ValueError("sample must be finite or NaN")
    try:
        numeric = float(sample)
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError("sample must be finite or NaN") from error
    if math.isinf(numeric):
        raise ValueError("sample must be finite or NaN")
    return numeric


class UltimateSmoother(Indicator):
    """Ehlers' second-order Ultimate Smoother low-pass filter (ULSM)."""

    def __init__(self, params: Optional[UltimateSmootherParams] = None) -> None:
        source = default_params() if params is None else params
        if not isinstance(source, UltimateSmootherParams):
            raise ValueError("params must be an UltimateSmootherParams or None")

        period = _validate_real(source.period, "period", MIN_PERIOD)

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

        angle = SQRT_TWO * PI / period
        a1 = math.exp(-angle)
        b1 = 2.0 * a1 * math.cos(angle)
        c2 = b1
        c3 = -a1 * a1
        c1 = (1.0 + c2 - c3) / 4.0

        self._parameters = UltimateSmootherParams(
            period=period,
            bar_component=source.bar_component,
            quote_component=source.quote_component,
            trade_component=source.trade_component,
        )
        self._period: float = period
        self._c1: float = c1
        self._c2: float = c2
        self._c3: float = c3

        mnemonic = ultimate_smoother_mnemonic(self._parameters)
        description = f"Ultimate Smoother {mnemonic}"
        bar_func = bar_component_value(bar_comp)
        quote_func = quote_component_value(quote_comp)
        trade_func = trade_component_value(trade_comp)
        self._line = LineIndicator(
            mnemonic,
            description,
            bar_func,
            quote_func,
            trade_func,
            self.update,
        )

        self._samples_seen: int = 0
        self._price1: float = 0.0
        self._price2: float = 0.0
        self._output1: float = 0.0
        self._output2: float = 0.0
        self._current_value: float = math.nan
        self.reset()

    @staticmethod
    def create(params: Optional[UltimateSmootherParams] = None) -> UltimateSmoother:
        """Construct an instance from validated parameters."""
        return UltimateSmoother(params)

    @staticmethod
    def create_default() -> UltimateSmoother:
        """Construct an instance using Ehlers' April 2024 defaults."""
        return UltimateSmoother(default_params())

    def reset(self) -> None:
        """Reset streaming filter state while preserving configuration."""
        self._samples_seen = 0
        self._price1 = 0.0
        self._price2 = 0.0
        self._output1 = 0.0
        self._output2 = 0.0
        self._current_value = math.nan

    @property
    def parameters(self) -> UltimateSmootherParams:
        return self._parameters

    @property
    def period(self) -> float:
        return self._period

    @property
    def warmup_bars(self) -> int:
        return 0

    @property
    def samples_seen(self) -> int:
        return self._samples_seen

    @property
    def value(self) -> float:
        return self._current_value

    @property
    def output(self) -> float:
        return self._current_value

    @property
    def state(self) -> UltimateSmootherState:
        return UltimateSmootherState(
            self._samples_seen,
            self._price1,
            self._price2,
            self._output1,
            self._output2,
        )

    def is_primed(self) -> bool:
        return self._samples_seen >= 1

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.ULTIMATE_SMOOTHER,
            self._line.mnemonic,
            self._line.description,
            [
                OutputText(
                    mnemonic=self._line.mnemonic,
                    description=self._line.description,
                )
            ],
        )

    def update(self, sample: float) -> float:
        """Consume one scalar sample and return the Ultimate Smoother value."""
        price = _validate_sample(sample)
        if math.isnan(price):
            return math.nan

        if self._samples_seen < PASSTHROUGH_COUNT:
            candidate = price
        else:
            candidate = (
                (1.0 - self._c1) * price
                + (2.0 * self._c1 - self._c2) * self._price1
                - (self._c1 + self._c3) * self._price2
                + self._c2 * self._output1
                + self._c3 * self._output2
            )

        if not math.isfinite(candidate):
            raise ValueError("indicator arithmetic overflowed")

        self._price2 = self._price1
        self._price1 = price
        self._output2 = self._output1
        self._output1 = candidate
        self._samples_seen += 1
        self._current_value = candidate
        return candidate

    def update_scalar(self, sample: Scalar) -> Output:
        return self._line.update_scalar(sample)

    def update_bar(self, sample: Bar) -> Output:
        return self._line.update_bar(sample)

    def update_quote(self, sample: Quote) -> Output:
        return self._line.update_quote(sample)

    def update_trade(self, sample: Trade) -> Output:
        return self._line.update_trade(sample)
