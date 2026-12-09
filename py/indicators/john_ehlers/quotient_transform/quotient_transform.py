"""Ehlers' Quotient Transform (QUOTR) indicator (TASC August 2014)."""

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
    DEFAULT_K,
    QuotientTransformParams,
    default_params,
    quotient_transform_mnemonic,
)

HIGHPASS_PERIOD: float = 100.0
PEAK_DECAY: float = 0.991
MIN_LOWPASS_PERIOD: float = 2.0
WARMUP_BARS: int = 4


class QuotientTransformState(NamedTuple):
    """Immutable diagnostic snapshot of committed Quotient Transform state."""

    samples_seen: int
    price1: float
    price2: float
    hp1: float
    hp2: float
    filt1: float
    filt2: float
    peak: float
    normalized: float


def _validate_lowpass_period(candidate: object) -> float:
    if isinstance(candidate, bool) or not isinstance(candidate, (int, float)):
        raise ValueError("lowpass_period must be finite and at least 2 bars")
    try:
        numeric = float(candidate)
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError("lowpass_period must be finite and at least 2 bars") from error
    if not math.isfinite(numeric) or numeric < MIN_LOWPASS_PERIOD:
        raise ValueError("lowpass_period must be finite and at least 2 bars")
    return 0.0 if numeric == 0.0 else numeric


def _validate_k(candidate: object) -> float:
    if isinstance(candidate, bool) or not isinstance(candidate, (int, float)):
        raise ValueError("k must be finite and strictly between -1 and 1")
    try:
        numeric = float(candidate)
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError("k must be finite and strictly between -1 and 1") from error
    if not math.isfinite(numeric) or not (-1.0 < numeric < 1.0):
        raise ValueError("k must be finite and strictly between -1 and 1")
    return 0.0 if numeric == 0.0 else numeric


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


def apply_quotient_transform(
    normalized_input: float, k: float = DEFAULT_K
) -> float:
    """Apply (x + k) / (k * x + 1) to an oscillator bounded in [-1, 1]."""
    validated_k = _validate_k(k)
    if isinstance(normalized_input, bool) or not isinstance(
        normalized_input, (int, float)
    ):
        raise ValueError("normalized_input must be in [-1, 1] or NaN")
    numeric_input = float(normalized_input)
    if math.isnan(numeric_input):
        return math.nan
    if not math.isfinite(numeric_input) or not (-1.0 <= numeric_input <= 1.0):
        raise ValueError("normalized_input must be in [-1, 1] or NaN")
    return (numeric_input + validated_k) / (validated_k * numeric_input + 1.0)


quotient_transform = apply_quotient_transform


class QuotientTransform(Indicator):
    """Ehlers' Quotient Transform / Early-Onset Trend Indicator (QUOTR)."""

    def __init__(self, params: Optional[QuotientTransformParams] = None) -> None:
        source = default_params() if params is None else params
        if not isinstance(source, QuotientTransformParams):
            raise ValueError("params must be a QuotientTransformParams or None")

        lowpass_period = _validate_lowpass_period(source.lowpass_period)
        k_value = _validate_k(source.k)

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

        hp_angle = math.sqrt(2.0) * math.pi / HIGHPASS_PERIOD
        tangent = math.tan(hp_angle / 2.0)
        alpha1 = 2.0 * tangent / (1.0 + tangent)
        hp_gain = 1.0 - alpha1 / 2.0
        hp_decay = 1.0 - alpha1

        angle = math.sqrt(2.0) * math.pi / lowpass_period
        a1 = math.exp(-angle)
        c2 = 2.0 * a1 * math.cos(angle)
        c3 = -a1 * a1
        c1 = 1.0 - c2 - c3
        if not (
            math.isfinite(hp_gain)
            and math.isfinite(hp_decay)
            and math.isfinite(c1)
            and math.isfinite(c2)
            and math.isfinite(c3)
        ):
            raise ValueError("parameters must yield finite filter coefficients")

        self._parameters = QuotientTransformParams(
            lowpass_period=lowpass_period,
            k=k_value,
            bar_component=source.bar_component,
            quote_component=source.quote_component,
            trade_component=source.trade_component,
        )
        self._lowpass_period: float = lowpass_period
        self._k: float = k_value
        self._hp_gain: float = hp_gain
        self._hp_decay: float = hp_decay
        self._c1: float = c1
        self._c2: float = c2
        self._c3: float = c3

        mnemonic = quotient_transform_mnemonic(self._parameters)
        description = f"Quotient Transform {mnemonic}"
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
        self._price1: float = 0.0
        self._price2: float = 0.0
        self._hp1: float = 0.0
        self._hp2: float = 0.0
        self._filt1: float = 0.0
        self._filt2: float = 0.0
        self._peak: float = 0.0
        self._normalized: float = 0.0
        self._current_value: float = math.nan
        self.reset()

    @staticmethod
    def create(
        params: Optional[QuotientTransformParams] = None,
    ) -> QuotientTransform:
        """Create an instance from validated parameters."""
        return QuotientTransform(params)

    @staticmethod
    def create_default() -> QuotientTransform:
        """Create an instance using Ehlers' August 2014 defaults."""
        return QuotientTransform(default_params())

    def reset(self) -> None:
        """Clear all streaming state while preserving configuration."""
        self._samples_seen = 0
        self._price1 = 0.0
        self._price2 = 0.0
        self._hp1 = 0.0
        self._hp2 = 0.0
        self._filt1 = 0.0
        self._filt2 = 0.0
        self._peak = 0.0
        self._normalized = 0.0
        self._current_value = math.nan

    @property
    def parameters(self) -> QuotientTransformParams:
        return QuotientTransformParams(
            lowpass_period=self._parameters.lowpass_period,
            k=self._parameters.k,
            bar_component=self._parameters.bar_component,
            quote_component=self._parameters.quote_component,
            trade_component=self._parameters.trade_component,
        )

    @property
    def lowpass_period(self) -> float:
        return self._lowpass_period

    @property
    def k(self) -> float:
        return self._k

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
    def state(self) -> QuotientTransformState:
        return QuotientTransformState(
            samples_seen=self._samples_seen,
            price1=self._price1,
            price2=self._price2,
            hp1=self._hp1,
            hp2=self._hp2,
            filt1=self._filt1,
            filt2=self._filt2,
            peak=self._peak,
            normalized=self._normalized,
        )

    def is_primed(self) -> bool:
        return self._samples_seen > WARMUP_BARS

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.QUOTIENT_TRANSFORM,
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
        """Consume one scalar price sample and return this bar's quotient value."""
        price = _validate_sample(sample)
        if math.isnan(price):
            return math.nan

        if self._samples_seen < 2:
            hp = 0.0
            filt = 0.0
            peak = 0.0
            normalized = self._normalized
        else:
            second_difference = price - 2.0 * self._price1 + self._price2
            if not math.isfinite(second_difference):
                raise ValueError("second difference must be finite")
            hp = (
                self._hp_gain * self._hp_gain * second_difference
                + 2.0 * self._hp_decay * self._hp1
                - self._hp_decay * self._hp_decay * self._hp2
            )
            if not math.isfinite(hp):
                raise ValueError("highpass output must be finite")

            hp_sum = hp + self._hp1
            if not math.isfinite(hp_sum):
                raise ValueError("highpass input sum must be finite")
            filt = (
                self._c1 * hp_sum / 2.0
                + self._c2 * self._filt1
                + self._c3 * self._filt2
            )
            if not math.isfinite(filt):
                raise ValueError("supersmoother output must be finite")

            peak = PEAK_DECAY * self._peak
            if abs(filt) > peak:
                peak = abs(filt)

            normalized = filt / peak if peak != 0.0 else self._normalized

        quotient = (normalized + self._k) / (self._k * normalized + 1.0)
        if not math.isfinite(quotient):
            raise ValueError("quotient output must be finite")

        self._price2 = self._price1
        self._price1 = price
        self._hp2 = self._hp1
        self._hp1 = hp
        self._filt2 = self._filt1
        self._filt1 = filt
        self._peak = peak
        self._normalized = normalized
        self._samples_seen += 1

        if self._samples_seen > WARMUP_BARS:
            self._current_value = quotient
            return quotient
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
