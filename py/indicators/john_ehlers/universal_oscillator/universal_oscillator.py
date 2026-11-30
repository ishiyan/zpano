"""Ehlers' Universal Oscillator indicator (TASC January 2015)."""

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
    UniversalOscillatorParams,
    default_params,
    universal_oscillator_mnemonic,
)

PI: float = math.pi
SQRT_TWO: float = math.sqrt(2.0)
MIN_BAND_EDGE: float = 2.0
WARMUP_BARS: int = 3
PEAK_DECAY: float = 0.991
INITIAL_PEAK: float = 0.0000001


class UniversalOscillatorState(NamedTuple):
    """Immutable diagnostic snapshot of committed internal Universal Oscillator state."""

    accepted_samples: int
    price1: float
    price2: float
    white1: float
    filt1: float
    filt2: float
    peak: float
    universal: float


def _validate_real(candidate: object, name: str, minimum: float) -> float:
    if isinstance(candidate, bool) or not isinstance(candidate, (int, float)):
        raise ValueError(f"{name} must be a finite real >= {minimum}")
    try:
        numeric = float(candidate)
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


class UniversalOscillator(Indicator):
    """Ehlers' Universal Oscillator (UNOSC)."""

    def __init__(self, params: Optional[UniversalOscillatorParams] = None) -> None:
        source = default_params() if params is None else params
        if not isinstance(source, UniversalOscillatorParams):
            raise ValueError("params must be a UniversalOscillatorParams or None")

        band_edge = _validate_real(source.band_edge, "band_edge", MIN_BAND_EDGE)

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

        angle = SQRT_TWO * PI / band_edge
        a1 = math.exp(-angle)
        c2 = 2.0 * a1 * math.cos(angle)
        c3 = -a1 * a1
        c1 = 1.0 - c2 - c3
        if not (math.isfinite(c1) and math.isfinite(c2) and math.isfinite(c3)):
            raise ValueError("band_edge must yield finite smoother coefficients")

        self._parameters = UniversalOscillatorParams(
            band_edge=band_edge,
            bar_component=source.bar_component,
            quote_component=source.quote_component,
            trade_component=source.trade_component,
        )
        self._band_edge: float = band_edge
        self._c1: float = c1
        self._c2: float = c2
        self._c3: float = c3

        mnemonic = universal_oscillator_mnemonic(self._parameters)
        description = f"Universal Oscillator {mnemonic}"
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
        self._white1: float = 0.0
        self._filt1: float = 0.0
        self._filt2: float = 0.0
        self._peak: float = 0.0
        self._universal: float = 0.0
        self._current_value: float = math.nan
        self.reset()

    @staticmethod
    def create(
        params: Optional[UniversalOscillatorParams] = None,
    ) -> UniversalOscillator:
        """Construct an instance from validated parameters."""
        return UniversalOscillator(params)

    @staticmethod
    def create_default() -> UniversalOscillator:
        """Construct an instance using Ehlers' January 2015 defaults."""
        return UniversalOscillator(default_params())

    def reset(self) -> None:
        """Reset streaming state while preserving configuration."""
        self._samples_seen = 0
        self._price1 = 0.0
        self._price2 = 0.0
        self._white1 = 0.0
        self._filt1 = 0.0
        self._filt2 = 0.0
        self._peak = 0.0
        self._universal = 0.0
        self._current_value = math.nan

    @property
    def parameters(self) -> UniversalOscillatorParams:
        return self._parameters

    @property
    def band_edge(self) -> float:
        return self._band_edge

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
    def state(self) -> UniversalOscillatorState:
        return UniversalOscillatorState(
            self._samples_seen,
            self._price1,
            self._price2,
            self._white1,
            self._filt1,
            self._filt2,
            self._peak,
            self._universal,
        )

    def is_primed(self) -> bool:
        return self._samples_seen > WARMUP_BARS

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.UNIVERSAL_OSCILLATOR,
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
        """Consume one scalar sample and return the Universal Oscillator value."""
        price = _validate_sample(sample)
        if math.isnan(price):
            return math.nan

        if self._samples_seen >= 2:
            difference = price - self._price2
            if not math.isfinite(difference):
                raise ValueError("two-bar price difference must be finite")
            white = difference / 2.0
        else:
            white = 0.0

        if self._samples_seen < WARMUP_BARS:
            filtered = 0.0
        else:
            white_sum = white + self._white1
            if not math.isfinite(white_sum):
                raise ValueError("whitened input sum must be finite")
            filtered = (
                self._c1 * white_sum / 2.0
                + self._c2 * self._filt1
                + self._c3 * self._filt2
            )
            if not math.isfinite(filtered):
                raise ValueError("indicator arithmetic overflowed")

        peak = INITIAL_PEAK if self._samples_seen == 0 else PEAK_DECAY * self._peak
        if abs(filtered) > peak:
            peak = abs(filtered)
        if not math.isfinite(peak):
            raise ValueError("indicator arithmetic overflowed")

        universal = filtered / peak if peak != 0.0 else self._universal
        if not math.isfinite(universal):
            raise ValueError("indicator arithmetic overflowed")

        self._price2 = self._price1
        self._price1 = price
        self._white1 = white
        self._filt2 = self._filt1
        self._filt1 = filtered
        self._peak = peak
        self._universal = universal
        self._samples_seen += 1

        published = universal if self._samples_seen > WARMUP_BARS else math.nan
        self._current_value = published
        return published

    def update_scalar(self, sample: Scalar) -> Output:
        return self._line.update_scalar(sample)

    def update_bar(self, sample: Bar) -> Output:
        return self._line.update_bar(sample)

    def update_quote(self, sample: Quote) -> Output:
        return self._line.update_quote(sample)

    def update_trade(self, sample: Trade) -> Output:
        return self._line.update_trade(sample)
