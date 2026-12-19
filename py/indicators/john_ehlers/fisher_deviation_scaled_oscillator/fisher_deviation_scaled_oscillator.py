"""Ehlers' Fisher Deviation-Scaled Oscillator (FDSO), TASC October 2018."""

from __future__ import annotations

import math
from dataclasses import replace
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
    FisherDeviationScaledOscillatorParams,
    default_params,
    fisher_deviation_scaled_oscillator_mnemonic,
)

PI: float = math.pi
SQRT_TWO: float = math.sqrt(2.0)


class FisherDeviationScaledOscillatorState(NamedTuple):
    """Immutable diagnostic snapshot of committed internal FDSO state."""

    zeros: float
    filtered: float
    rms: float
    scaled_filtered: float
    fisher_filtered: float
    fisher_updated: bool
    oscillator: float


def _empty_state() -> FisherDeviationScaledOscillatorState:
    return FisherDeviationScaledOscillatorState(
        math.nan,
        math.nan,
        math.nan,
        math.nan,
        math.nan,
        False,
        math.nan,
    )


def _validate_period(period_value: object) -> tuple[int, float, float, float]:
    if isinstance(period_value, bool) or not isinstance(period_value, int) or period_value < 1:
        raise ValueError("period must be an integer of at least 1")
    try:
        real_period = float(period_value)
    except OverflowError as error:
        raise ValueError("period must yield representable stable coefficients") from error
    angle = SQRT_TWO * PI / (0.5 * real_period)
    a1 = math.exp(-angle)
    c2 = 2.0 * a1 * math.cos(angle)
    c3 = -a1 * a1
    c1 = 1.0 - c2 - c3
    if not (
        0.0 < a1 < 1.0
        and c1 > 0.0
        and math.isfinite(c1)
        and math.isfinite(c2)
        and math.isfinite(c3)
    ):
        raise ValueError("period must yield representable stable coefficients")
    return (period_value, c1, c2, c3)


def _validate_sample(sample_value: object) -> float:
    if isinstance(sample_value, bool) or not isinstance(sample_value, (int, float)):
        raise ValueError("sample must be a real number; NaN may mark missing data")
    try:
        price = float(sample_value)
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError("sample must be finite or NaN") from error
    if math.isinf(price):
        raise ValueError("sample must be finite or NaN")
    return price


class FisherDeviationScaledOscillator(Indicator):
    """Ehlers' Fisher Deviation-Scaled Oscillator (FDSO) applied to RMS-normalized smoothed displacement."""

    def __init__(
        self,
        params: Optional[FisherDeviationScaledOscillatorParams] = None,
    ) -> None:
        source = default_params() if params is None else params
        if not isinstance(source, FisherDeviationScaledOscillatorParams):
            raise ValueError("params must be FisherDeviationScaledOscillatorParams or None")

        period, c1, c2, c3 = _validate_period(source.period)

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

        self._parameters = FisherDeviationScaledOscillatorParams(
            period=period,
            bar_component=source.bar_component,
            quote_component=source.quote_component,
            trade_component=source.trade_component,
        )
        self._period: int = period
        self._c1: float = c1
        self._c2: float = c2
        self._c3: float = c3

        mnemonic = fisher_deviation_scaled_oscillator_mnemonic(self._parameters)
        description = f"Fisher Deviation-Scaled Oscillator (FDSO) {mnemonic}"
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

        self._filter_ring: list[float] = [0.0] * period
        self._filter_head: int = 0
        self._filter_count: int = 0
        self._samples_seen: int = 0
        self._previous_price: float = 0.0
        self._two_bars_ago_price: float = 0.0
        self._zeros1: float = 0.0
        self._filt1: float = 0.0
        self._filt2: float = 0.0
        self._scaled: float = 0.0
        self._fisher: float = 0.0
        self._state: FisherDeviationScaledOscillatorState = _empty_state()
        self.reset()

    @staticmethod
    def create(
        params: Optional[FisherDeviationScaledOscillatorParams] = None,
    ) -> FisherDeviationScaledOscillator:
        """Construct an instance from validated parameters."""
        return FisherDeviationScaledOscillator(params)

    @staticmethod
    def create_default() -> FisherDeviationScaledOscillator:
        """Construct an instance using Ehlers' October 2018 defaults (period=40)."""
        return FisherDeviationScaledOscillator(default_params())

    def reset(self) -> None:
        """Clear observed history and reset source recursive state while keeping configuration."""
        for index in range(self._period):
            self._filter_ring[index] = 0.0
        self._filter_head = 0
        self._filter_count = 0
        self._samples_seen = 0
        self._previous_price = 0.0
        self._two_bars_ago_price = 0.0
        self._zeros1 = 0.0
        self._filt1 = 0.0
        self._filt2 = 0.0
        self._scaled = 0.0
        self._fisher = 0.0
        self._state = _empty_state()

    @property
    def parameters(self) -> FisherDeviationScaledOscillatorParams:
        return replace(self._parameters)

    @property
    def mnemonic(self) -> str:
        return self._line.mnemonic

    @property
    def description(self) -> str:
        return self._line.description

    @property
    def period(self) -> int:
        return self._period

    @property
    def smooth_period(self) -> float:
        return 0.5 * self._period

    @property
    def warmup_bars(self) -> int:
        return self._period + 1

    @property
    def samples_seen(self) -> int:
        return self._samples_seen

    @property
    def value(self) -> float:
        return self._state.oscillator

    @property
    def output(self) -> float:
        return self._state.oscillator

    @property
    def state(self) -> FisherDeviationScaledOscillatorState:
        return self._state

    def is_primed(self) -> bool:
        return self._filter_count == self._period

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.FISHER_DEVIATION_SCALED_OSCILLATOR,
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
        """Consume one scalar sample and return the published FDSO value."""
        price = _validate_sample(sample)
        if math.isnan(price):
            return math.nan

        if self._samples_seen == 0:
            self._previous_price = price
            self._samples_seen = 1
            return math.nan

        if self._samples_seen == 1:
            self._two_bars_ago_price = self._previous_price
            self._previous_price = price
            self._samples_seen = 2
            return math.nan

        zeros = price - self._two_bars_ago_price
        pair = zeros + self._zeros1
        if not math.isfinite(zeros) or not math.isfinite(pair):
            raise ValueError("two-bar difference arithmetic must remain finite")

        filtered = (
            self._c1 * pair / 2.0
            + self._c2 * self._filt1
            + self._c3 * self._filt2
        )
        if not math.isfinite(filtered):
            raise ValueError("SuperSmoother arithmetic must remain finite")

        period = self._period
        sum = 0.0 + filtered * filtered
        if not math.isfinite(sum):
            raise ValueError("RMS square accumulation must remain finite")

        prior_count = min(self._filter_count, period - 1)
        cursor = self._filter_head
        for _ in range(prior_count):
            entry = self._filter_ring[cursor]
            sum = sum + entry * entry
            if not math.isfinite(sum):
                raise ValueError("RMS square accumulation must remain finite")
            cursor = period - 1 if cursor == 0 else cursor - 1

        rms = math.sqrt(sum / period)
        scaled = self._scaled
        if rms != 0.0:
            scaled = filtered / rms
        if not math.isfinite(scaled):
            raise ValueError("normalized oscillator arithmetic must remain finite")

        # The source holds the prior Fisher value at and beyond either endpoint.
        fisher = self._fisher
        fisher_updated = abs(scaled) < 2.0
        if fisher_updated:
            half_scaled = scaled / 2.0
            fisher = 0.5 * math.log((1.0 + half_scaled) / (1.0 - half_scaled))
            if not math.isfinite(fisher):
                raise ValueError("Fisher transform arithmetic must remain finite")

        next_head = 0 if self._filter_count == 0 else (self._filter_head + 1) % period
        next_count = (
            self._filter_count + 1
            if self._filter_count < period
            else period
        )
        published_value = fisher if next_count == period else math.nan

        self._filter_ring[next_head] = filtered
        self._filter_head = next_head
        self._filter_count = next_count
        self._two_bars_ago_price = self._previous_price
        self._previous_price = price
        self._samples_seen += 1
        self._zeros1 = zeros
        self._filt2 = self._filt1
        self._filt1 = filtered
        self._scaled = scaled
        self._fisher = fisher
        self._state = FisherDeviationScaledOscillatorState(
            zeros,
            filtered,
            rms,
            scaled,
            fisher,
            fisher_updated,
            published_value,
        )
        return published_value

    def update_scalar(self, sample: Scalar) -> Output:
        return self._line.update_scalar(sample)

    def update_bar(self, sample: Bar) -> Output:
        return self._line.update_bar(sample)

    def update_quote(self, sample: Quote) -> Output:
        return self._line.update_quote(sample)

    def update_trade(self, sample: Trade) -> Output:
        return self._line.update_trade(sample)
