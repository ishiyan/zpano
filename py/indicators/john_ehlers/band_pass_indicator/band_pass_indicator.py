"""Ehlers' Band-Pass Indicator (Cycle Analytics for Traders, Listing 5-1)."""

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
    BandPassIndicatorParams,
    band_pass_indicator_mnemonic,
    band_pass_indicator_trigger_mnemonic,
    default_params,
)

TWO_PI: float = 2.0 * math.pi
AGC_DECAY: float = 0.991
PRIME_COUNT: int = 4


class BandPassOutput(NamedTuple):
    """AGC-normalized band-pass signal and high-passed leading trigger."""

    signal: float
    trigger: float


class BandPassState(NamedTuple):
    """Immutable diagnostic snapshot of committed internal Band-Pass state."""

    accepted_samples: int
    high_pass: float
    band_pass: float
    peak: float
    signal: float
    trigger: float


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
    value = (cosine + math.sin(angle) - 1.0) / cosine
    if not 0.0 < value < 2.0:
        raise ValueError("period must yield a resolvable stable high-pass pole")
    return value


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


class BandPassIndicator(Indicator):
    """Ehlers' fixed-period Band-Pass Indicator with AGC and high-pass trigger."""

    def __init__(
        self,
        params: Optional[BandPassIndicatorParams] = None,
    ) -> None:
        source = default_params() if params is None else params
        period = _validate_real(source.period, "period", 6.0)
        bandwidth = _validate_real(source.bandwidth, "bandwidth", 0.0)
        if not 0.0 < bandwidth < period / 6.0:
            raise ValueError("bandwidth must satisfy 0 < bandwidth < period/6")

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

        front_alpha = _alpha(TWO_PI * 0.25 * bandwidth / period)
        trigger_alpha = _alpha(TWO_PI * 1.5 * bandwidth / period)
        front_gain = 1.0 + front_alpha / 2.0
        front_pole = 1.0 - front_alpha
        trigger_gain = 1.0 + trigger_alpha / 2.0
        trigger_pole = 1.0 - trigger_alpha
        beta = math.cos(TWO_PI / period)
        gamma = 1.0 / math.cos(TWO_PI * bandwidth / period)
        bp_alpha = gamma - math.sqrt(gamma * gamma - 1.0)
        if not (
            0.0 < bp_alpha < 1.0
            and abs(front_pole) < 1.0
            and abs(trigger_pole) < 1.0
        ):
            raise ValueError("parameters must yield resolvable stable filter poles")

        self._parameters = BandPassIndicatorParams(
            period=period,
            bandwidth=bandwidth,
            bar_component=source.bar_component,
            quote_component=source.quote_component,
            trade_component=source.trade_component,
        )
        self._period: float = period
        self._bandwidth: float = bandwidth
        self._front_gain: float = front_gain
        self._front_pole: float = front_pole
        self._trigger_gain: float = trigger_gain
        self._trigger_pole: float = trigger_pole
        self._beta: float = beta
        self._bp_alpha: float = bp_alpha

        self.mnemonic: str = band_pass_indicator_mnemonic(self._parameters)
        self.description: str = f"Band-pass indicator {self.mnemonic}"
        self._mnemonic_trigger: str = band_pass_indicator_trigger_mnemonic(
            self._parameters
        )
        self._description_trigger: str = (
            f"Band-pass indicator trigger {self._mnemonic_trigger}"
        )

        self._bar_func: Callable[[Bar], float] = bar_component_value(bar_comp)
        self._quote_func: Callable[[Quote], float] = quote_component_value(quote_comp)
        self._trade_func: Callable[[Trade], float] = trade_component_value(trade_comp)

        self._samples_seen: int = 0
        self._price_previous: float = 0.0
        self._hp_previous: float = 0.0
        self._hp_older: float = 0.0
        self._bp_previous: float = 0.0
        self._bp_older: float = 0.0
        self._peak: float = 0.0
        self._signal_state: float = 0.0
        self._trigger_state: float = 0.0
        self._output: BandPassOutput = BandPassOutput(math.nan, math.nan)
        self.reset()

    @staticmethod
    def create(
        params: Optional[BandPassIndicatorParams] = None,
    ) -> BandPassIndicator:
        """Construct an instance from validated parameters."""
        return BandPassIndicator(params)

    @staticmethod
    def create_default() -> BandPassIndicator:
        """Construct an instance using Ehlers' Listing 5-1 defaults."""
        return BandPassIndicator(default_params())

    def reset(self) -> None:
        """Reset all streaming filter, AGC, and trigger state."""
        self._samples_seen = 0
        self._price_previous = 0.0
        self._hp_previous = 0.0
        self._hp_older = 0.0
        self._bp_previous = 0.0
        self._bp_older = 0.0
        self._peak = 0.0
        self._signal_state = 0.0
        self._trigger_state = 0.0
        self._output = BandPassOutput(math.nan, math.nan)

    @property
    def parameters(self) -> BandPassIndicatorParams:
        return self._parameters

    @property
    def period(self) -> float:
        return self._period

    @property
    def bandwidth(self) -> float:
        return self._bandwidth

    @property
    def warmup_bars(self) -> int:
        return PRIME_COUNT - 1

    @property
    def samples_seen(self) -> int:
        return self._samples_seen

    @property
    def signal(self) -> float:
        return self._output.signal

    @property
    def trigger(self) -> float:
        return self._output.trigger

    @property
    def output(self) -> BandPassOutput:
        return self._output

    @property
    def state(self) -> BandPassState:
        return BandPassState(
            self._samples_seen,
            self._hp_previous,
            self._bp_previous,
            self._peak,
            self._signal_state,
            self._trigger_state,
        )

    def is_primed(self) -> bool:
        return self._samples_seen >= PRIME_COUNT

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.BAND_PASS_INDICATOR,
            self.mnemonic,
            self.description,
            [
                OutputText(mnemonic=self.mnemonic, description=self.description),
                OutputText(
                    mnemonic=self._mnemonic_trigger,
                    description=self._description_trigger,
                ),
            ],
        )

    def update(self, sample: float) -> BandPassOutput:
        """Consume one scalar sample and return the signal and trigger."""
        price = _validate_sample(sample)
        if math.isnan(price):
            return BandPassOutput(math.nan, math.nan)

        high_pass = (
            self._front_gain * (price - self._price_previous)
            + self._front_pole * self._hp_previous
        )
        alpha = self._bp_alpha
        band_pass = (
            0.5 * (1.0 - alpha) * (high_pass - self._hp_older)
            + self._beta * (1.0 + alpha) * self._bp_previous
            - alpha * self._bp_older
        )
        if self._samples_seen < 2:
            band_pass = 0.0

        next_peak = AGC_DECAY * self._peak
        if abs(band_pass) > next_peak:
            next_peak = abs(band_pass)
        next_signal = (
            band_pass / next_peak if next_peak != 0.0 else self._signal_state
        )
        next_trigger = (
            self._trigger_gain * (next_signal - self._signal_state)
            + self._trigger_pole * self._trigger_state
        )
        if not all(
            math.isfinite(candidate)
            for candidate in (
                high_pass,
                band_pass,
                next_peak,
                next_signal,
                next_trigger,
            )
        ):
            raise ValueError("indicator arithmetic overflowed")

        self._price_previous = price
        self._hp_older = self._hp_previous
        self._hp_previous = high_pass
        self._bp_older = self._bp_previous
        self._bp_previous = band_pass
        self._peak = next_peak
        self._signal_state = next_signal
        self._trigger_state = next_trigger
        self._samples_seen += 1

        if self.is_primed():
            computed = BandPassOutput(next_signal, next_trigger)
        else:
            computed = BandPassOutput(math.nan, math.nan)
        self._output = computed
        return computed

    def _wrap(self, time: datetime.datetime, computed: BandPassOutput) -> Output:
        return [
            Scalar(time, computed.signal),
            Scalar(time, computed.trigger),
        ]

    def update_scalar(self, sample: Scalar) -> Output:
        return self._wrap(sample.time, self.update(sample.value))

    def update_bar(self, sample: Bar) -> Output:
        return self._wrap(sample.time, self.update(self._bar_func(sample)))

    def update_quote(self, sample: Quote) -> Output:
        return self._wrap(sample.time, self.update(self._quote_func(sample)))

    def update_trade(self, sample: Trade) -> Output:
        return self._wrap(sample.time, self.update(self._trade_func(sample)))
