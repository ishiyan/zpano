"""Ehlers' One Euro Filter (OEF) streaming indicator (TASC December 2025)."""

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
    OneEuroFilterParams,
    default_params,
    one_euro_filter_mnemonic,
)

PERIOD_DX: float = 10.0
WARMUP_BARS: int = 0


class OneEuroFilterState(NamedTuple):
    """Immutable diagnostic snapshot of committed OEF internal state."""

    samples_seen: int
    previous_price: Optional[float]
    smoothed_dx: float
    smoothed: float
    cutoff: Optional[float]
    alpha: Optional[float]


def _validate_period_min(candidate: object) -> float:
    if isinstance(candidate, bool) or not isinstance(candidate, (int, float)):
        raise ValueError("period_min must be finite and greater than zero")
    try:
        period_value = float(candidate)
    except (ValueError, OverflowError) as error:
        raise ValueError(
            "period_min must be finite and greater than zero"
        ) from error
    if not math.isfinite(period_value) or period_value <= 0.0:
        raise ValueError("period_min must be finite and greater than zero")
    return period_value


def _validate_beta(candidate: object) -> float:
    if isinstance(candidate, bool) or not isinstance(candidate, (int, float)):
        raise ValueError("beta must be finite")
    try:
        beta_value = float(candidate)
    except (ValueError, OverflowError) as error:
        raise ValueError("beta must be finite") from error
    if not math.isfinite(beta_value):
        raise ValueError("beta must be finite")
    return beta_value


def _validate_sample(candidate: object) -> float:
    if isinstance(candidate, bool) or not isinstance(candidate, (int, float)):
        raise ValueError("sample must be a finite real number or NaN")
    try:
        price = float(candidate)
    except (ValueError, OverflowError) as error:
        raise ValueError("sample cannot be represented as a float") from error
    if math.isinf(price):
        raise ValueError("sample must be finite or NaN (missing sample)")
    return price


class OneEuroFilter(Indicator):
    """Ehlers' December 2025 period-based One Euro Filter (OEF) indicator."""

    def __init__(self, params: Optional[OneEuroFilterParams] = None) -> None:
        source = default_params() if params is None else params
        if not isinstance(source, OneEuroFilterParams):
            raise ValueError(
                "params must be a OneEuroFilterParams instance or None"
            )

        period_min_value = _validate_period_min(source.period_min)
        beta_value = _validate_beta(source.beta)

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

        bar_component = (
            source.bar_component
            if source.bar_component is not None
            else DEFAULT_BAR_COMPONENT
        )
        quote_component = (
            source.quote_component
            if source.quote_component is not None
            else DEFAULT_QUOTE_COMPONENT
        )
        trade_component = (
            source.trade_component
            if source.trade_component is not None
            else DEFAULT_TRADE_COMPONENT
        )

        normalized_beta = 0.0 if beta_value == 0.0 else beta_value
        self._parameters = OneEuroFilterParams(
            period_min=period_min_value,
            beta=normalized_beta,
            bar_component=source.bar_component,
            quote_component=source.quote_component,
            trade_component=source.trade_component,
        )
        self._period_min: float = period_min_value
        self._beta: float = normalized_beta
        self._alpha_dx: float = 2.0 * math.pi / (4.0 * math.pi + PERIOD_DX)

        mnemonic = one_euro_filter_mnemonic(self._parameters)
        description = f"One Euro filter {mnemonic}"
        bar_func = bar_component_value(bar_component)
        quote_func = quote_component_value(quote_component)
        trade_func = trade_component_value(trade_component)
        self._line = LineIndicator(
            mnemonic,
            description,
            bar_func,
            quote_func,
            trade_func,
            self.update,
        )

        self._samples_seen: int = 0
        self._previous_price: Optional[float] = None
        self._smoothed_dx: float = 0.0
        self._smoothed: float = math.nan
        self._current_value: float = math.nan
        self._cutoff: Optional[float] = None
        self._alpha: Optional[float] = None
        self._primed: bool = False

    @staticmethod
    def create(params: Optional[OneEuroFilterParams] = None) -> OneEuroFilter:
        """Create an instance from optional parameters."""
        return OneEuroFilter(params)

    @staticmethod
    def create_default() -> OneEuroFilter:
        """Create an instance using Ehlers' December 2025 defaults."""
        return OneEuroFilter(default_params())

    def reset(self) -> None:
        """Clear streaming state while preserving configuration."""
        self._samples_seen = 0
        self._previous_price = None
        self._smoothed_dx = 0.0
        self._smoothed = math.nan
        self._current_value = math.nan
        self._cutoff = None
        self._alpha = None
        self._primed = False

    @property
    def parameters(self) -> OneEuroFilterParams:
        return OneEuroFilterParams(
            period_min=self._parameters.period_min,
            beta=self._parameters.beta,
            bar_component=self._parameters.bar_component,
            quote_component=self._parameters.quote_component,
            trade_component=self._parameters.trade_component,
        )

    @property
    def period_min(self) -> float:
        return self._period_min

    @property
    def beta(self) -> float:
        return self._beta

    @property
    def alpha_dx(self) -> float:
        return self._alpha_dx

    @property
    def warmup_bars(self) -> int:
        return WARMUP_BARS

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
    def smoothed_dx(self) -> float:
        return self._smoothed_dx

    @property
    def cutoff(self) -> Optional[float]:
        return self._cutoff

    @property
    def alpha(self) -> Optional[float]:
        return self._alpha

    @property
    def state(self) -> OneEuroFilterState:
        return OneEuroFilterState(
            samples_seen=self._samples_seen,
            previous_price=self._previous_price,
            smoothed_dx=self._smoothed_dx,
            smoothed=self._smoothed,
            cutoff=self._cutoff,
            alpha=self._alpha,
        )

    def is_primed(self) -> bool:
        return self._primed

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.ONE_EURO_FILTER,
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
        """Consume one scalar sample and return the One Euro filtered value."""
        price = _validate_sample(sample)
        if math.isnan(price):
            return math.nan

        if self._previous_price is None:
            self._previous_price = price
            self._smoothed_dx = 0.0
            self._smoothed = price
            self._current_value = price
            self._cutoff = None
            self._alpha = None
            self._samples_seen = 1
            self._primed = True
            return price

        diff = price - self._previous_price
        smoothed_dx = (
            self._alpha_dx * diff
            + (1.0 - self._alpha_dx) * self._smoothed_dx
        )
        cutoff = self._period_min + self._beta * abs(smoothed_dx)
        if (
            not math.isfinite(smoothed_dx)
            or not math.isfinite(cutoff)
            or cutoff <= 0.0
        ):
            raise ValueError(
                "adaptive cutoff must be finite and greater than zero"
            )

        alpha = 2.0 * math.pi / (4.0 * math.pi + cutoff)
        smoothed = alpha * price + (1.0 - alpha) * self._smoothed
        if not math.isfinite(smoothed):
            raise ValueError("filtered output must be finite")

        self._previous_price = price
        self._smoothed_dx = smoothed_dx
        self._smoothed = smoothed
        self._current_value = smoothed
        self._cutoff = cutoff
        self._alpha = alpha
        self._samples_seen += 1
        self._primed = True
        return smoothed

    def update_scalar(self, sample: Scalar) -> Output:
        return self._line.update_scalar(sample)

    def update_bar(self, sample: Bar) -> Output:
        return self._line.update_bar(sample)

    def update_quote(self, sample: Quote) -> Output:
        return self._line.update_quote(sample)

    def update_trade(self, sample: Trade) -> Output:
        return self._line.update_trade(sample)
