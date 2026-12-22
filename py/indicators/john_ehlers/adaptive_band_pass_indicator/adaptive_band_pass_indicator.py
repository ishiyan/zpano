"""Streaming ADABPI from Ehlers' Cycle Analytics for Traders, Listing 11-4."""

from dataclasses import replace
from datetime import datetime
import math
from typing import NamedTuple

from ...core.build_metadata import OutputText, build_metadata
from ...core.identifier import Identifier
from ...core.indicator import Indicator
from ...core.metadata import Metadata
from ...core.output import Output
from ....entities.bar import Bar
from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT, bar_component_value
from ....entities.quote import Quote
from ....entities.quote_component import QuoteComponent, DEFAULT_QUOTE_COMPONENT, quote_component_value
from ....entities.scalar import Scalar
from ....entities.trade import Trade
from ....entities.trade_component import TradeComponent, DEFAULT_TRADE_COMPONENT, trade_component_value
from .._roofed_autocorrelation import CycleState, RoofedAutocorrelation, real
from .params import (
    AdaptiveBandPassIndicatorParams, default_params,
    adaptive_band_pass_indicator_mnemonic,
)


_PERIODOGRAM_DECAY = 0.995
_TUNING_FACTOR = 0.9
_PEAK_DECAY = 0.991
_LEAD_PEAK_DECAY = 0.93
_LEAD_GAIN = 1.3
_LEAD_SCALE = 0.7
_TWO_PI = 2.0 * math.pi


class BandPassOutput(NamedTuple):
    """Normalized signal, plotted trigger, dominant cycle, and tuned period."""

    signal: float
    trigger: float
    dominant_cycle: float
    tuned_period: float


_UNAVAILABLE = BandPassOutput(math.nan, math.nan, math.nan, math.nan)


class BandPassState(NamedTuple):
    """Committed diagnostics, including during warmup."""

    cycle: CycleState
    band_pass: float
    peak: float
    signal: float
    trigger: float
    tuned_period: float
    lead: float
    lead_peak: float
    lead_signal: float


def _band_pass_alpha(bandwidth: float, tuned_period: float) -> float:
    gamma = 1.0 / math.cos(_TWO_PI * bandwidth / tuned_period)
    return gamma - math.sqrt(gamma * gamma - 1.0)


class AdaptiveBandPassIndicator(Indicator):
    """Tune a band-pass resonator to the estimated dominant cycle."""

    def __init__(self, params: AdaptiveBandPassIndicatorParams | None = None) -> None:
        params = default_params() if params is None else replace(params)
        self._cycle = RoofedAutocorrelation(
            params.min_period, params.max_period, params.averaging_length,
            params.highpass_period, params.smoothing_period, _PERIODOGRAM_DECAY, "ADABPI",
        )
        bandwidth = real(params.bandwidth, "bandwidth")
        if not math.isfinite(bandwidth) or not 0.0 < bandwidth < _TUNING_FACTOR * params.min_period / 4.0:
            raise ValueError("bandwidth must satisfy 0 < bandwidth < 0.9 * min_period / 4")
        for period in (params.min_period, params.max_period):
            if not 0.0 < _band_pass_alpha(bandwidth, _TUNING_FACTOR * period) < 1.0:
                raise ValueError("bandwidth must yield resolvable stable band-pass poles")
        self._required = max(self._cycle.required, 4)
        self._params = replace(params, bandwidth=bandwidth)
        self._bar_func = bar_component_value(
            DEFAULT_BAR_COMPONENT if params.bar_component is None else BarComponent(params.bar_component))
        self._quote_func = quote_component_value(
            DEFAULT_QUOTE_COMPONENT if params.quote_component is None else QuoteComponent(params.quote_component))
        self._trade_func = trade_component_value(
            DEFAULT_TRADE_COMPONENT if params.trade_component is None else TradeComponent(params.trade_component))
        self._mnemonic = adaptive_band_pass_indicator_mnemonic(params)
        self.reset()

    def parameters(self) -> AdaptiveBandPassIndicatorParams:
        """Return a copy of the configuration."""
        return replace(self._params)

    def warmup_bars(self) -> int:
        """Return the number of accepted samples preceding the first output."""
        return self._required - 1

    def samples_seen(self) -> int:
        """Return the number of accepted samples since reset."""
        return self._count

    def is_primed(self) -> bool:
        """Report whether the required history has been accepted."""
        return self._count >= self._required

    def output(self) -> BandPassOutput:
        """Return the most recent accepted output."""
        return self._output

    def state(self) -> BandPassState:
        """Return a snapshot of the latest committed diagnostics."""
        return BandPassState(
            self._cycle.state(), self._band_pass1, self._peak, self._signal1,
            self._trigger, self._tuned_period, self._lead, self._lead_peak, self._lead_signal,
        )

    def reset(self) -> None:
        """Restore zero prehistory while retaining the configuration."""
        self._cycle.reset()
        self._band_pass1 = self._band_pass2 = self._peak = 0.0
        self._signal1 = self._signal2 = self._signal3 = 0.0
        self._trigger = self._lead = self._lead_peak = self._lead_signal = 0.0
        self._tuned_period = _TUNING_FACTOR * self._params.min_period
        self._count = 0
        self._output = _UNAVAILABLE

    def update(self, sample: float) -> BandPassOutput:
        """Process a single observation and publish the four outputs together."""
        sample = real(sample, "sample")
        if math.isnan(sample):
            return _UNAVAILABLE
        if not math.isfinite(sample):
            raise ValueError("sample must be finite or NaN")

        history, high, maximum, dominant_cycle = self._cycle.prepare(sample)
        tuned_period = _TUNING_FACTOR * dominant_cycle
        beta = math.cos(_TWO_PI / tuned_period)
        alpha = _band_pass_alpha(self._params.bandwidth, tuned_period)
        if not 0.0 < alpha < 1.0:
            raise ValueError("adaptive band-pass poles lost numerical resolution")

        band_pass = (0.5 * (1.0 - alpha) * (history[0] - history[2])
                     + beta * (1.0 + alpha) * self._band_pass1 - alpha * self._band_pass2)
        if self._count < 2:
            band_pass = 0.0
        peak = max(_PEAK_DECAY * self._peak, abs(band_pass))
        signal = band_pass / peak if peak != 0.0 else self._signal1
        trigger = _TUNING_FACTOR * self._signal1
        lead = _LEAD_GAIN * (signal + self._signal1 - self._signal2 - self._signal3) / 4.0
        lead_peak = max(_LEAD_PEAK_DECAY * self._lead_peak, abs(lead))
        lead_signal = _LEAD_SCALE * lead / lead_peak if lead_peak != 0.0 else self._lead_signal
        if not all(math.isfinite(part) for part in (band_pass, peak, signal, trigger, lead, lead_peak, lead_signal)):
            raise ValueError("adaptive band-pass arithmetic overflowed")

        self._cycle.commit(sample, high, maximum, dominant_cycle)
        self._band_pass2, self._band_pass1 = self._band_pass1, band_pass
        self._signal3, self._signal2, self._signal1 = self._signal2, self._signal1, signal
        self._peak, self._trigger, self._tuned_period = peak, trigger, tuned_period
        self._lead, self._lead_peak, self._lead_signal = lead, lead_peak, lead_signal
        self._count += 1
        if self.is_primed():
            self._output = BandPassOutput(signal, trigger, dominant_cycle, tuned_period)
        return self._output

    def metadata(self) -> Metadata:
        """Describe the oscillator, trigger, and periods."""
        description = f"Adaptive Band-Pass Indicator (ADABPI) {self._mnemonic}"
        suffix = self._mnemonic[len("adabpi"):]
        return build_metadata(
            Identifier.ADAPTIVE_BAND_PASS_INDICATOR, self._mnemonic, description,
            [OutputText(self._mnemonic, description),
             OutputText(f"adabpi-trig{suffix}", "Delayed signal trigger"),
             OutputText(f"adabpi-dc{suffix}", "Dominant cycle in bars"),
             OutputText(f"adabpi-tp{suffix}", "Tuned resonator period in bars")],
        )

    def _update_entity(self, time: datetime, sample: float) -> Output:
        return [Scalar(time, value) for value in self.update(sample)]

    def update_scalar(self, sample: Scalar) -> Output:
        return self._update_entity(sample.time, sample.value)

    def update_bar(self, sample: Bar) -> Output:
        return self._update_entity(sample.time, self._bar_func(sample))

    def update_quote(self, sample: Quote) -> Output:
        return self._update_entity(sample.time, self._quote_func(sample))

    def update_trade(self, sample: Trade) -> Output:
        return self._update_entity(sample.time, self._trade_func(sample))
