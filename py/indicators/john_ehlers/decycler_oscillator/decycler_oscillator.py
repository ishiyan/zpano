"""Ehlers' Decycler Oscillator indicator (Cycle Analytics for Traders, Chapter 4, Listing 4-2)."""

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
    DecyclerOscillatorParams,
    decycler_oscillator_mnemonic,
    default_params,
)

TWO_PI: float = 2.0 * math.pi
SQRT_TWO: float = math.sqrt(2.0)
PRIME_COUNT: int = 3
MIN_PERIOD: float = 5.0


class DecyclerOscillatorState(NamedTuple):
    """Immutable diagnostic snapshot of committed internal DecyclerOscillator state."""

    accepted_samples: int
    high_pass1: float
    high_pass2: float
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


def _high_pass_alpha(angle: float) -> float:
    cosine = math.cos(angle)
    alpha_value = (cosine + math.sin(angle) - 1.0) / cosine
    if not (0.0 < alpha_value < 2.0 and math.isfinite(alpha_value)):
        raise ValueError("period must yield a resolvable stable high-pass pole")
    return alpha_value


def _two_pole_coefficients(period: float) -> tuple[float, float, float]:
    alpha_value = _high_pass_alpha(TWO_PI / (SQRT_TWO * period))
    pole = 1.0 - alpha_value
    if not (0.0 < pole < 1.0 and math.isfinite(pole)):
        raise ValueError("period must yield resolvable stable two-pole high-pass")
    half_complement = 1.0 - alpha_value / 2.0
    return (half_complement * half_complement, 2.0 * pole, pole * pole)


def _validate_sample(sample: object) -> float:
    if isinstance(sample, bool) or not isinstance(sample, (int, float)):
        raise ValueError("sample must be a real number")
    try:
        numeric = float(sample)
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError("sample must be finite or NaN") from error
    if math.isinf(numeric):
        raise ValueError("sample must be finite or NaN")
    return numeric


class DecyclerOscillator(Indicator):
    """Ehlers' Decycler Oscillator (`DCCLOSC`) subtracting two two-pole high-pass filters."""

    def __init__(self, params: Optional[DecyclerOscillatorParams] = None) -> None:
        source = default_params() if params is None else params

        period1 = _validate_real(
            source.highpass_period1, "highpass_period1", MIN_PERIOD
        )
        period2 = _validate_real(
            source.highpass_period2, "highpass_period2", MIN_PERIOD
        )
        hp1_c0, hp1_c1, hp1_c2 = _two_pole_coefficients(period1)
        hp2_c0, hp2_c1, hp2_c2 = _two_pole_coefficients(period2)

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

        self._parameters = DecyclerOscillatorParams(
            highpass_period1=period1,
            highpass_period2=period2,
            bar_component=source.bar_component,
            quote_component=source.quote_component,
            trade_component=source.trade_component,
        )
        self._highpass_period1: float = period1
        self._highpass_period2: float = period2
        self._hp1_c0: float = hp1_c0
        self._hp1_c1: float = hp1_c1
        self._hp1_c2: float = hp1_c2
        self._hp2_c0: float = hp2_c0
        self._hp2_c1: float = hp2_c1
        self._hp2_c2: float = hp2_c2

        mnemonic = decycler_oscillator_mnemonic(self._parameters)
        description = f"Decycler Oscillator {mnemonic}"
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
        self._older_close: float = 0.0
        self._hp1_lag1: float = 0.0
        self._hp1_lag2: float = 0.0
        self._hp2_lag1: float = 0.0
        self._hp2_lag2: float = 0.0
        self._internal_value: float = 0.0
        self._current_value: float = math.nan
        self.reset()

    @staticmethod
    def create(
        params: Optional[DecyclerOscillatorParams] = None,
    ) -> DecyclerOscillator:
        """Construct an instance from validated parameters."""
        return DecyclerOscillator(params)

    @staticmethod
    def create_default() -> DecyclerOscillator:
        """Construct an instance using Ehlers' Listing 4-2 defaults."""
        return DecyclerOscillator(default_params())

    def reset(self) -> None:
        """Reset streaming filter state while preserving configuration."""
        self._samples_seen = 0
        self._previous_close = 0.0
        self._older_close = 0.0
        self._hp1_lag1 = 0.0
        self._hp1_lag2 = 0.0
        self._hp2_lag1 = 0.0
        self._hp2_lag2 = 0.0
        self._internal_value = 0.0
        self._current_value = math.nan

    @property
    def parameters(self) -> DecyclerOscillatorParams:
        return self._parameters

    @property
    def highpass_period1(self) -> float:
        return self._highpass_period1

    @property
    def highpass_period2(self) -> float:
        return self._highpass_period2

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
    def state(self) -> DecyclerOscillatorState:
        return DecyclerOscillatorState(
            self._samples_seen,
            self._hp1_lag1,
            self._hp2_lag1,
            self._internal_value,
        )

    def is_primed(self) -> bool:
        return self._samples_seen >= PRIME_COUNT

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.DECYCLER_OSCILLATOR,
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
        """Consume one scalar sample and return the Decycler Oscillator value."""
        price = _validate_sample(sample)
        if math.isnan(price):
            return math.nan

        difference = price - 2.0 * self._previous_close + self._older_close
        candidate_hp1 = (
            self._hp1_c0 * difference
            + self._hp1_c1 * self._hp1_lag1
            - self._hp1_c2 * self._hp1_lag2
        )
        candidate_hp2 = (
            self._hp2_c0 * difference
            + self._hp2_c1 * self._hp2_lag1
            - self._hp2_c2 * self._hp2_lag2
        )
        candidate_value = candidate_hp2 - candidate_hp1
        if not (
            math.isfinite(difference)
            and math.isfinite(candidate_hp1)
            and math.isfinite(candidate_hp2)
            and math.isfinite(candidate_value)
        ):
            raise ValueError("indicator arithmetic overflowed")

        self._older_close = self._previous_close
        self._previous_close = price
        self._hp1_lag2 = self._hp1_lag1
        self._hp1_lag1 = candidate_hp1
        self._hp2_lag2 = self._hp2_lag1
        self._hp2_lag1 = candidate_hp2
        self._internal_value = candidate_value
        self._samples_seen += 1

        if self.is_primed():
            self._current_value = candidate_value
            return candidate_value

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
