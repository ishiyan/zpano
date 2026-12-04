"""Ehlers' Voss Predictive Filter (VOSS) streaming indicator (TASC August 2019)."""

from __future__ import annotations

import datetime
import math
from typing import Any, Callable, NamedTuple, Optional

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
from ...core.output import Output as IndicatorOutput
from .params import (
    VossPredictiveFilterParams,
    default_params,
    voss_predictive_filter_bandpass_mnemonic,
    voss_predictive_filter_mnemonic,
)

PI: float = math.pi
DEG_TO_RAD: float = PI / 180.0
WARMUP_BARS: int = 5
MAX_PREDICT_BARS: int = 1_000_000


class VossPredictiveFilterResult(NamedTuple):
    """Two scalar outputs emitted per sample by VossPredictiveFilter."""

    voss: float
    bandpass: float


class VossPredictiveFilterState(NamedTuple):
    """Immutable snapshot of committed internal VossPredictiveFilter state."""

    accepted_samples: int
    voss: float
    bandpass: float


def _unavailable_output() -> VossPredictiveFilterResult:
    return VossPredictiveFilterResult(voss=math.nan, bandpass=math.nan)


def _validate_period(period_value: object) -> int:
    if isinstance(period_value, bool) or not isinstance(period_value, int) or period_value < 3:
        raise ValueError("period must be an integer of at least 3")
    return period_value


def _validate_predict(predict_value: object) -> int:
    if (
        isinstance(predict_value, bool)
        or not isinstance(predict_value, int)
        or predict_value < 0
        or predict_value > MAX_PREDICT_BARS
    ):
        raise ValueError(f"predict must be an integer in [0, {MAX_PREDICT_BARS}]")
    return predict_value


def _validate_bandwidth(bandwidth_value: object, period: int) -> float:
    if isinstance(bandwidth_value, bool) or not isinstance(bandwidth_value, (int, float)):
        raise ValueError("bandwidth must be a finite positive fraction")
    converted = float(bandwidth_value)
    if not math.isfinite(converted) or not (0.0 < converted < period / 4.0):
        raise ValueError("bandwidth must be finite with 0 < bandwidth < period/4")
    return converted


def _validate_sample(sample_value: Any) -> float:
    if isinstance(sample_value, bool):
        raise ValueError("sample must be a real number")
    try:
        converted = float(sample_value)
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError("sample must be finite or NaN") from error
    if math.isinf(converted):
        raise ValueError("sample must be finite or NaN")
    return converted


class VossPredictiveFilter(Indicator):
    """Ehlers' August 2019 Voss Predictive Filter (VOSS) indicator."""

    def __init__(
        self,
        params: Optional[VossPredictiveFilterParams] = None,
    ) -> None:
        source = default_params() if params is None else params
        if not isinstance(source, VossPredictiveFilterParams):
            raise ValueError("params must be VossPredictiveFilterParams or None")

        period = _validate_period(source.period)
        predict = _validate_predict(source.predict)
        bandwidth = _validate_bandwidth(source.bandwidth, period)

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

        period_float = float(period)
        f1 = math.cos((360.0 / period_float) * DEG_TO_RAD)
        g1 = math.cos((bandwidth * 360.0 / period_float) * DEG_TO_RAD)
        if not (0.0 < g1 < 1.0):
            raise ValueError("parameters must produce numerically resolvable stable coefficients")
        radicand = 1.0 / (g1 * g1) - 1.0
        if not math.isfinite(radicand) or radicand < 0.0:
            raise ValueError("parameters must produce numerically resolvable stable coefficients")
        s1 = 1.0 / g1 - math.sqrt(radicand)
        if not (0.0 < s1 < 1.0) or not (-1.0 < f1 < 1.0):
            raise ValueError("parameters must produce numerically resolvable stable coefficients")

        order = 3 * predict
        feedback_weights = [
            (count + 1.0) / order for count in range(order)
        ]
        gain = (3.0 + order) / 2.0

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

        self._parameters = VossPredictiveFilterParams(
            period=period,
            predict=predict,
            bandwidth=bandwidth,
            bar_component=source.bar_component,
            quote_component=source.quote_component,
            trade_component=source.trade_component,
        )
        self._period: int = period
        self._predict: int = predict
        self._bandwidth: float = bandwidth
        self._order: int = order
        self._f1: float = f1
        self._g1: float = g1
        self._s1: float = s1
        self._gain: float = gain
        self._feedback_weights: list[float] = feedback_weights

        self.mnemonic: str = voss_predictive_filter_mnemonic(self._parameters)
        self.description: str = f"Voss predictive filter {self.mnemonic}"
        self._mnemonic_bandpass: str = voss_predictive_filter_bandpass_mnemonic(
            self._parameters
        )
        self._description_bandpass: str = (
            f"Voss predictive filter bandpass {self._mnemonic_bandpass}"
        )

        self._bar_func: Callable[[Bar], float] = bar_component_value(bar_comp)
        self._quote_func: Callable[[Quote], float] = quote_component_value(quote_comp)
        self._trade_func: Callable[[Trade], float] = trade_component_value(trade_comp)

        self._voss_ring: list[float] = [0.0] * order
        self._voss_head: int = 0
        self._samples_seen: int = 0
        self._price_lag_one: float = 0.0
        self._price_lag_two: float = 0.0
        self._filter_lag_one: float = 0.0
        self._filter_lag_two: float = 0.0
        self._output: VossPredictiveFilterResult = _unavailable_output()

    @classmethod
    def create_default(cls) -> VossPredictiveFilter:
        """Create an instance with Ehlers' August 2019 defaults (`period=20, predict=3, bandwidth=0.25`)."""
        return cls(default_params())

    @classmethod
    def create(
        cls,
        params: Optional[VossPredictiveFilterParams] = None,
    ) -> VossPredictiveFilter:
        """Create an instance from optional VossPredictiveFilterParams."""
        return cls(params)

    def reset(self) -> None:
        """Restore zero BPF/predictor state, discard price history, and restart the five-bar warmup."""
        for slot in range(self._order):
            self._voss_ring[slot] = 0.0
        self._voss_head = 0
        self._samples_seen = 0
        self._price_lag_one = 0.0
        self._price_lag_two = 0.0
        self._filter_lag_one = 0.0
        self._filter_lag_two = 0.0
        self._output = _unavailable_output()

    @property
    def parameters(self) -> VossPredictiveFilterParams:
        return VossPredictiveFilterParams(
            period=self._parameters.period,
            predict=self._parameters.predict,
            bandwidth=self._parameters.bandwidth,
            bar_component=self._parameters.bar_component,
            quote_component=self._parameters.quote_component,
            trade_component=self._parameters.trade_component,
        )

    @property
    def period(self) -> int:
        return self._period

    @property
    def predict(self) -> int:
        return self._predict

    @property
    def bandwidth(self) -> float:
        return self._bandwidth

    @property
    def order(self) -> int:
        return self._order

    @property
    def warmup_bars(self) -> int:
        return WARMUP_BARS

    @property
    def samples_seen(self) -> int:
        return self._samples_seen

    @property
    def voss(self) -> float:
        return self._output.voss

    @property
    def bandpass(self) -> float:
        return self._output.bandpass

    @property
    def output(self) -> VossPredictiveFilterResult:
        return self._output

    @property
    def state(self) -> VossPredictiveFilterState:
        return VossPredictiveFilterState(
            accepted_samples=self._samples_seen,
            voss=self._output.voss,
            bandpass=self._output.bandpass,
        )

    def is_primed(self) -> bool:
        return self._samples_seen > WARMUP_BARS

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.VOSS_PREDICTIVE_FILTER,
            self.mnemonic,
            self.description,
            [
                OutputText(mnemonic=self.mnemonic, description=self.description),
                OutputText(
                    mnemonic=self._mnemonic_bandpass,
                    description=self._description_bandpass,
                ),
            ],
        )

    def update(self, sample: float) -> VossPredictiveFilterResult:
        """Consume one scalar sample and return `(voss, bandpass)`."""
        validated = _validate_sample(sample)
        if math.isnan(validated):
            return _unavailable_output()

        current_bar = self._samples_seen + 1
        if current_bar <= WARMUP_BARS:
            bandpass_value = 0.0
        else:
            difference = validated - self._price_lag_two
            bandpass_value = (
                0.5 * (1.0 - self._s1) * difference
                + self._f1 * (1.0 + self._s1) * self._filter_lag_one
                - self._s1 * self._filter_lag_two
            )
            if not math.isfinite(difference) or not math.isfinite(bandpass_value):
                raise ValueError("bandpass arithmetic must remain finite")

        sum_c = 0.0
        order = self._order
        if order > 0:
            head = self._voss_head
            weights = self._feedback_weights
            ring = self._voss_ring
            for count in range(order):
                sum_c = sum_c + weights[count] * ring[(head + count) % order]

        voss_value = self._gain * bandpass_value - sum_c
        if not math.isfinite(sum_c) or not math.isfinite(voss_value):
            raise ValueError("predictor arithmetic must remain finite")

        self._price_lag_two = self._price_lag_one
        self._price_lag_one = validated
        self._filter_lag_two = self._filter_lag_one
        self._filter_lag_one = bandpass_value
        if order > 0:
            self._voss_ring[self._voss_head] = voss_value
            self._voss_head = (self._voss_head + 1) % order
        self._samples_seen = current_bar

        if current_bar > WARMUP_BARS:
            computed = VossPredictiveFilterResult(
                voss=voss_value,
                bandpass=bandpass_value,
            )
        else:
            computed = _unavailable_output()
        self._output = computed
        return computed

    def _wrap(
        self,
        timestamp: datetime.datetime,
        computed: VossPredictiveFilterResult,
    ) -> IndicatorOutput:
        return [
            Scalar(timestamp, computed.voss),
            Scalar(timestamp, computed.bandpass),
        ]

    def update_scalar(self, sample: Scalar) -> IndicatorOutput:
        return self._wrap(sample.time, self.update(sample.value))

    def update_bar(self, sample: Bar) -> IndicatorOutput:
        return self._wrap(sample.time, self.update(self._bar_func(sample)))

    def update_quote(self, sample: Quote) -> IndicatorOutput:
        return self._wrap(sample.time, self.update(self._quote_func(sample)))

    def update_trade(self, sample: Trade) -> IndicatorOutput:
        return self._wrap(sample.time, self.update(self._trade_func(sample)))
