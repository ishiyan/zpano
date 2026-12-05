"""Ehlers' AutoTune Filter (AUTF) streaming indicator (TASC May 2026)."""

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
    AutoTuneFilterParams,
    autotune_filter_dominant_cycle_mnemonic,
    autotune_filter_filt_mnemonic,
    autotune_filter_min_corr_mnemonic,
    autotune_filter_mnemonic,
    autotune_filter_roc_mnemonic,
    default_params,
)

PI: float = math.pi
BANDPASS_WARMUP_BARS: int = 3
HIGHPASS_WARMUP_BARS: int = 4
MAX_DC_STEP: float = 2.0
MIN_WINDOW: int = 2
MAX_WINDOW: int = 100_000


class AutoTuneFilterResult(NamedTuple):
    """Five scalar outputs emitted per sample by AutoTuneFilter."""

    bandpass: float
    roc: float
    dominant_cycle: float
    min_corr: float
    filt: float


class AutoTuneFilterState(NamedTuple):
    """Immutable snapshot of committed internal AutoTuneFilter state."""

    accepted_samples: int
    bandpass: float
    roc: float
    dominant_cycle: float
    min_corr: float
    filt: float


def _unavailable_output() -> AutoTuneFilterResult:
    return AutoTuneFilterResult(
        bandpass=math.nan,
        roc=math.nan,
        dominant_cycle=math.nan,
        min_corr=math.nan,
        filt=math.nan,
    )


def _validate_window(window_value: object) -> int:
    if (
        isinstance(window_value, bool)
        or not isinstance(window_value, int)
        or window_value < MIN_WINDOW
        or window_value > MAX_WINDOW
    ):
        raise ValueError(f"window must be an integer in [{MIN_WINDOW}, {MAX_WINDOW}]")
    return window_value


def _validate_bandwidth(bandwidth_value: object) -> float:
    if isinstance(bandwidth_value, bool) or not isinstance(bandwidth_value, (int, float)):
        raise ValueError("bandwidth must be a finite float in (0, 0.5)")
    converted = float(bandwidth_value)
    if (
        not math.isfinite(converted)
        or not (0.0 < converted < 0.5)
        or not (math.cos(converted * PI) > 0.0)
    ):
        raise ValueError("bandwidth must be finite with 0 < bandwidth < 0.5")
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


class AutoTuneFilter(Indicator):
    """Ehlers' May 2026 AutoTune Filter (AUTF) streaming indicator."""

    def __init__(
        self,
        params: Optional[AutoTuneFilterParams] = None,
    ) -> None:
        source = default_params() if params is None else params
        if not isinstance(source, AutoTuneFilterParams):
            raise ValueError("params must be AutoTuneFilterParams or None")

        window = _validate_window(source.window)
        bandwidth = _validate_bandwidth(source.bandwidth)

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

        window_float = float(window)
        pole_q = math.exp(-1.414 * PI / window_float)
        hp_c1 = 2.0 * pole_q * math.cos(1.414 * PI / window_float)
        hp_c2 = pole_q * pole_q
        hp_a0 = (1.0 + hp_c1 + hp_c2) / 4.0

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

        self._parameters = AutoTuneFilterParams(
            window=window,
            bandwidth=bandwidth,
            bar_component=source.bar_component,
            quote_component=source.quote_component,
            trade_component=source.trade_component,
        )
        self._window: int = window
        self._bandwidth: float = bandwidth
        self._hp_a0: float = hp_a0
        self._hp_c1: float = hp_c1
        self._hp_c2: float = hp_c2
        self._ring_size: int = 2 * window
        self._prime_count: int = max(2 * window, 5)

        self.mnemonic: str = autotune_filter_mnemonic(self._parameters)
        self.description: str = f"AutoTune filter {self.mnemonic}"
        self._mnemonic_roc: str = autotune_filter_roc_mnemonic(self._parameters)
        self._description_roc: str = f"AutoTune filter ROC {self._mnemonic_roc}"
        self._mnemonic_dc: str = autotune_filter_dominant_cycle_mnemonic(
            self._parameters
        )
        self._description_dc: str = (
            f"AutoTune filter dominant cycle {self._mnemonic_dc}"
        )
        self._mnemonic_min_corr: str = autotune_filter_min_corr_mnemonic(
            self._parameters
        )
        self._description_min_corr: str = (
            f"AutoTune filter minimum correlation {self._mnemonic_min_corr}"
        )
        self._mnemonic_filt: str = autotune_filter_filt_mnemonic(self._parameters)
        self._description_filt: str = f"AutoTune filter highpass {self._mnemonic_filt}"

        self._bar_func: Callable[[Bar], float] = bar_component_value(bar_comp)
        self._quote_func: Callable[[Quote], float] = quote_component_value(quote_comp)
        self._trade_func: Callable[[Trade], float] = trade_component_value(trade_comp)

        self._filt_ring: list[float] = [0.0] * self._ring_size
        self._correlations: list[float] = [0.0] * (window + 1)
        self._filt_head: int = 0
        self._samples_seen: int = 0
        self._price_lag_one: float = 0.0
        self._price_lag_two: float = 0.0
        self._filt_lag_one: float = 0.0
        self._filt_lag_two: float = 0.0
        self._bp_lag_one: float = 0.0
        self._bp_lag_two: float = 0.0
        self._dc_previous: float = 0.0
        self._output: AutoTuneFilterResult = _unavailable_output()

    @classmethod
    def create_default(cls) -> AutoTuneFilter:
        """Create an instance with Ehlers' May 2026 TASC defaults (`window=20, bandwidth=0.25`)."""
        return cls(default_params())

    @classmethod
    def create(
        cls,
        params: Optional[AutoTuneFilterParams] = None,
    ) -> AutoTuneFilter:
        """Create an instance from optional AutoTuneFilterParams."""
        return cls(params)

    def reset(self) -> None:
        """Restore zero highpass/bandpass/autocorrelation state and restart priming."""
        for slot in range(self._ring_size):
            self._filt_ring[slot] = 0.0
        for slot in range(self._window + 1):
            self._correlations[slot] = 0.0
        self._filt_head = 0
        self._samples_seen = 0
        self._price_lag_one = 0.0
        self._price_lag_two = 0.0
        self._filt_lag_one = 0.0
        self._filt_lag_two = 0.0
        self._bp_lag_one = 0.0
        self._bp_lag_two = 0.0
        self._dc_previous = 0.0
        self._output = _unavailable_output()

    @property
    def parameters(self) -> AutoTuneFilterParams:
        return AutoTuneFilterParams(
            window=self._parameters.window,
            bandwidth=self._parameters.bandwidth,
            bar_component=self._parameters.bar_component,
            quote_component=self._parameters.quote_component,
            trade_component=self._parameters.trade_component,
        )

    @property
    def window(self) -> int:
        return self._window

    @property
    def bandwidth(self) -> float:
        return self._bandwidth

    @property
    def warmup_bars(self) -> int:
        return self._prime_count - 1

    @property
    def samples_seen(self) -> int:
        return self._samples_seen

    @property
    def bandpass(self) -> float:
        return self._output.bandpass

    @property
    def roc(self) -> float:
        return self._output.roc

    @property
    def dominant_cycle(self) -> float:
        return self._output.dominant_cycle

    @property
    def min_corr(self) -> float:
        return self._output.min_corr

    @property
    def filt(self) -> float:
        return self._output.filt

    @property
    def output(self) -> AutoTuneFilterResult:
        return self._output

    @property
    def state(self) -> AutoTuneFilterState:
        return AutoTuneFilterState(
            accepted_samples=self._samples_seen,
            bandpass=self._output.bandpass,
            roc=self._output.roc,
            dominant_cycle=self._output.dominant_cycle,
            min_corr=self._output.min_corr,
            filt=self._output.filt,
        )

    def is_primed(self) -> bool:
        return self._samples_seen >= self._prime_count

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.AUTO_TUNE_FILTER,
            self.mnemonic,
            self.description,
            [
                OutputText(mnemonic=self.mnemonic, description=self.description),
                OutputText(
                    mnemonic=self._mnemonic_roc,
                    description=self._description_roc,
                ),
                OutputText(
                    mnemonic=self._mnemonic_dc,
                    description=self._description_dc,
                ),
                OutputText(
                    mnemonic=self._mnemonic_min_corr,
                    description=self._description_min_corr,
                ),
                OutputText(
                    mnemonic=self._mnemonic_filt,
                    description=self._description_filt,
                ),
            ],
        )

    def update(self, sample: float) -> AutoTuneFilterResult:
        """Consume one scalar sample and return `(bandpass, roc, dominant_cycle, min_corr, filt)`."""
        validated = _validate_sample(sample)
        if math.isnan(validated):
            return _unavailable_output()

        bar_index = self._samples_seen
        if bar_index < HIGHPASS_WARMUP_BARS:
            filt_internal = 0.0
            filt_out = math.nan
        else:
            filt_internal = (
                self._hp_a0
                * (validated - 2.0 * self._price_lag_one + self._price_lag_two)
                + self._hp_c1 * self._filt_lag_one
                - self._hp_c2 * self._filt_lag_two
            )
            if not math.isfinite(filt_internal):
                raise ValueError("highpass arithmetic must remain finite")
            filt_out = filt_internal

        min_corr_out = math.nan
        dc_out = math.nan
        dc_next = self._dc_previous

        window_size = self._window
        ring_size = self._ring_size
        filt_head = self._filt_head
        filt_ring = self._filt_ring
        correlations = self._correlations

        if bar_index >= 2 * window_size - 1:
            window_float = float(window_size)
            for lag in range(1, window_size + 1):
                sum_x = 0.0
                sum_y = 0.0
                sum_xx = 0.0
                sum_xy = 0.0
                sum_yy = 0.0
                for sample_offset in range(window_size):
                    current_filt = (
                        filt_internal
                        if sample_offset == 0
                        else filt_ring[(filt_head + ring_size - sample_offset) % ring_size]
                    )
                    lagged_offset = lag + sample_offset
                    lagged_filt = filt_ring[
                        (filt_head + ring_size - lagged_offset) % ring_size
                    ]
                    sum_x += current_filt
                    sum_y += lagged_filt
                    sum_xx += current_filt * current_filt
                    sum_xy += current_filt * lagged_filt
                    sum_yy += lagged_filt * lagged_filt
                denom_x = window_float * sum_xx - sum_x * sum_x
                denom_y = window_float * sum_yy - sum_y * sum_y
                if denom_x > 0.0 and denom_y > 0.0:
                    correlation = (window_float * sum_xy - sum_x * sum_y) / math.sqrt(
                        denom_x * denom_y
                    )
                    correlations[lag] = correlation
                else:
                    correlations[lag] = 0.0

            min_corr_value = 1.0
            dc_raw = self._dc_previous
            for lag in range(1, window_size + 1):
                if correlations[lag] < min_corr_value:
                    min_corr_value = correlations[lag]
                    dc_raw = 2.0 * float(lag)

            previous_dc = self._dc_previous
            if dc_raw > previous_dc + MAX_DC_STEP:
                dc_raw = previous_dc + MAX_DC_STEP
            if dc_raw < previous_dc - MAX_DC_STEP:
                dc_raw = previous_dc - MAX_DC_STEP
            dc_next = dc_raw
            dc_out = dc_raw
            min_corr_out = min_corr_value

        bp_out = math.nan
        if bar_index >= BANDPASS_WARMUP_BARS and not math.isnan(dc_out):
            if dc_out <= 0.0:
                bp_out = 0.0
            else:
                bp_l1 = math.cos(2.0 * PI / dc_out)
                bp_g1 = math.cos(self._bandwidth * 2.0 * PI / dc_out)
                if bp_g1 <= 0.0:
                    bp_out = math.nan
                else:
                    radicand = 1.0 / (bp_g1 * bp_g1) - 1.0
                    bp_s1 = 1.0 / bp_g1 - math.sqrt(
                        0.0 if radicand < 0.0 else radicand
                    )
                    bp_a0 = 0.5 * (1.0 - bp_s1)
                    bp_a1 = bp_l1 * (1.0 + bp_s1)
                    bp_a2 = -bp_s1
                    bp_out = (
                        bp_a0 * (validated - self._price_lag_two)
                        + bp_a1 * self._bp_lag_one
                        + bp_a2 * self._bp_lag_two
                    )
                    if not math.isfinite(bp_out):
                        raise ValueError("bandpass arithmetic must remain finite")

        bp_internal = 0.0 if math.isnan(bp_out) else bp_out
        roc_out = math.nan
        if bar_index >= 2 and not math.isnan(bp_out):
            roc_out = bp_internal - self._bp_lag_two

        filt_ring[filt_head] = filt_internal
        self._filt_head = (filt_head + 1) % ring_size
        self._price_lag_two = self._price_lag_one
        self._price_lag_one = validated
        self._filt_lag_two = self._filt_lag_one
        self._filt_lag_one = filt_internal
        self._bp_lag_two = self._bp_lag_one
        self._bp_lag_one = bp_internal
        self._dc_previous = dc_next
        self._samples_seen = bar_index + 1

        computed = AutoTuneFilterResult(
            bandpass=bp_out,
            roc=roc_out,
            dominant_cycle=dc_out,
            min_corr=min_corr_out,
            filt=filt_out,
        )
        self._output = computed
        return computed

    def _wrap(
        self,
        timestamp: datetime.datetime,
        computed: AutoTuneFilterResult,
    ) -> IndicatorOutput:
        return [
            Scalar(timestamp, computed.bandpass),
            Scalar(timestamp, computed.roc),
            Scalar(timestamp, computed.dominant_cycle),
            Scalar(timestamp, computed.min_corr),
            Scalar(timestamp, computed.filt),
        ]

    def update_scalar(self, sample: Scalar) -> IndicatorOutput:
        return self._wrap(sample.time, self.update(sample.value))

    def update_bar(self, sample: Bar) -> IndicatorOutput:
        return self._wrap(sample.time, self.update(self._bar_func(sample)))

    def update_quote(self, sample: Quote) -> IndicatorOutput:
        return self._wrap(sample.time, self.update(self._quote_func(sample)))

    def update_trade(self, sample: Trade) -> IndicatorOutput:
        return self._wrap(sample.time, self.update(self._trade_func(sample)))
