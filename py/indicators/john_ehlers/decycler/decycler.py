"""Ehlers' Decycler indicator (Cycle Analytics for Traders, Chapter 4, Listing 4-1)."""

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
from .params import DecyclerParams, decycler_mnemonic, default_params

TWO_PI: float = 2.0 * math.pi
PRIME_COUNT: int = 2


class DecyclerState(NamedTuple):
    """Immutable diagnostic snapshot of committed internal Decycler state."""

    accepted_samples: int
    previous_close: float
    value: float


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


def _alpha(angle: float) -> float:
    cosine = math.cos(angle)
    alpha_value = (cosine + math.sin(angle) - 1.0) / cosine
    if not 0.0 < alpha_value < 2.0:
        raise ValueError("cutoff must yield a resolvable stable high-pass pole")
    return alpha_value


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


class Decycler(Indicator):
    """Ehlers' single-pole Decycler low-pass trend filter (DCCL)."""

    def __init__(self, params: Optional[DecyclerParams] = None) -> None:
        source = default_params() if params is None else params
        if not isinstance(source, DecyclerParams):
            raise ValueError("params must be DecyclerParams or None")

        cutoff = _validate_real(source.cutoff, "cutoff", 5.0)
        alpha_value = _alpha(TWO_PI / cutoff)
        gain = alpha_value / 2.0
        pole = 1.0 - alpha_value
        if not 0.0 < pole < 1.0:
            raise ValueError("cutoff must yield a resolvable stable low-pass pole")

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

        self._parameters = DecyclerParams(
            cutoff=cutoff,
            bar_component=source.bar_component,
            quote_component=source.quote_component,
            trade_component=source.trade_component,
        )
        self._cutoff: float = cutoff
        self._gain: float = gain
        self._pole: float = pole

        mnemonic = decycler_mnemonic(self._parameters)
        description = f"Decycler {mnemonic}"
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
        self._previous_close: float = 0.0
        self._previous_value: float = 0.0
        self._current_value: float = math.nan
        self.reset()

    @staticmethod
    def create(params: Optional[DecyclerParams] = None) -> Decycler:
        """Construct an instance from validated parameters."""
        return Decycler(params)

    @staticmethod
    def create_default() -> Decycler:
        """Construct an instance using Ehlers' Listing 4-1 defaults."""
        return Decycler(default_params())

    def reset(self) -> None:
        """Reset streaming filter state while preserving configuration."""
        self._samples_seen = 0
        self._previous_close = 0.0
        self._previous_value = 0.0
        self._current_value = math.nan

    @property
    def parameters(self) -> DecyclerParams:
        return self._parameters

    @property
    def cutoff(self) -> float:
        return self._cutoff

    @property
    def warmup_bars(self) -> int:
        return PRIME_COUNT - 1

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
    def state(self) -> DecyclerState:
        return DecyclerState(
            self._samples_seen,
            self._previous_close,
            self._previous_value,
        )

    def is_primed(self) -> bool:
        return self._samples_seen >= PRIME_COUNT

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.DECYCLER,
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
        """Consume one scalar sample and return the Decycler trend value."""
        price = _validate_sample(sample)
        if math.isnan(price):
            return math.nan

        candidate = (
            self._gain * (price + self._previous_close)
            + self._pole * self._previous_value
        )
        if not math.isfinite(candidate):
            raise ValueError("indicator arithmetic overflowed")

        self._previous_close = price
        self._previous_value = candidate
        self._samples_seen += 1

        if self.is_primed():
            self._current_value = candidate
            return candidate

        self._current_value = math.nan
        return math.nan

    def update_scalar(self, sample: Scalar) -> Output:
        return self._line.update_scalar(sample)

    def update_bar(self, sample: Bar) -> Output:
        return self._line.update_bar(sample)

    def update_quote(self, sample: Quote) -> Output:
        return self._line.update_quote(sample)

    def update_trade(self, sample: Trade) -> Output:
        return self._line.update_trade(sample)
