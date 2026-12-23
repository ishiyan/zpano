"""Streaming ADACCI from Ehlers' Cycle Analytics for Traders, Listing 11-3."""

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
    AdaptiveCommodityChannelIndexParams, default_params,
    adaptive_commodity_channel_index_mnemonic,
)


_PERIODOGRAM_DECAY = 0.991


class AdaptiveOutput(NamedTuple):
    """The smoothed CCI and its adaptive cycle and lookback, in bars."""

    value: float
    dominant_cycle: float
    lookback_length: float


_UNAVAILABLE = AdaptiveOutput(math.nan, math.nan, math.nan)


class AdaptiveState(NamedTuple):
    """Committed diagnostics, including during warmup."""

    cycle: CycleState
    lookback_length: int
    raw_ratio: float
    value: float
    denominator: float
    mean: float
    rms: float


class AdaptiveCommodityChannelIndex(Indicator):
    """Smooth the historical-residual RMS CCI of roofed prices over the full dominant cycle."""

    def __init__(self, params: AdaptiveCommodityChannelIndexParams | None = None) -> None:
        params = default_params() if params is None else replace(params)
        self._cycle = RoofedAutocorrelation(
            params.min_period, params.max_period, params.averaging_length,
            params.highpass_period, params.smoothing_period, _PERIODOGRAM_DECAY, "ADACCI",
        )
        self._required = max(self._cycle.required, 2 * params.max_period - 1)
        self._params = params
        self._bar_func = bar_component_value(
            DEFAULT_BAR_COMPONENT if params.bar_component is None else BarComponent(params.bar_component))
        self._quote_func = quote_component_value(
            DEFAULT_QUOTE_COMPONENT if params.quote_component is None else QuoteComponent(params.quote_component))
        self._trade_func = trade_component_value(
            DEFAULT_TRADE_COMPONENT if params.trade_component is None else TradeComponent(params.trade_component))
        self._mnemonic = adaptive_commodity_channel_index_mnemonic(params)
        self._mean_history = [0.0] * params.max_period
        self.reset()

    def parameters(self) -> AdaptiveCommodityChannelIndexParams:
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

    def output(self) -> AdaptiveOutput:
        """Return the most recent accepted output."""
        return self._output

    def state(self) -> AdaptiveState:
        """Return a snapshot of the latest committed diagnostics."""
        return AdaptiveState(self._cycle.state(), self._lookback_length,
                             self._ratio, self._value1, self._denominator,
                             self._mean_history[0], self._rms)

    def reset(self) -> None:
        """Restore zero prehistory while retaining the configuration."""
        self._cycle.reset()
        for index in range(len(self._mean_history)):
            self._mean_history[index] = 0.0
        self._rms = 0.0
        self._ratio = self._denominator = self._value1 = self._value2 = 0.0
        self._lookback_length = self._params.min_period
        self._count = 0
        self._output = _UNAVAILABLE

    def update(self, sample: float) -> AdaptiveOutput:
        """Process a single observation and publish the three outputs together."""
        sample = real(sample, "sample")
        if math.isnan(sample):
            return _UNAVAILABLE
        if not math.isfinite(sample):
            raise ValueError("sample must be finite or NaN")

        history, high, maximum, dominant_cycle = self._cycle.prepare(sample)
        lookback_length = math.floor(dominant_cycle - 1.0) + 1
        mean = 0.0
        for index in range(lookback_length):
            mean += history[index]
        # The listing uses the real period as the divisor.
        mean /= dominant_cycle

        deviation = history[0] - mean
        energy = deviation * deviation
        for index in range(1, lookback_length):
            # Earlier prices are paired with the means computed on those bars.
            residual = history[index] - self._mean_history[index - 1]
            energy += residual * residual
        rms = math.sqrt(energy / dominant_cycle)
        denominator = 0.015 * rms
        ratio = deviation / denominator if denominator != 0.0 else self._ratio
        value = self._cycle.smooth(ratio, self._ratio, self._value1, self._value2)
        if not all(math.isfinite(part) for part in (mean, rms, denominator, ratio, value)):
            raise ValueError("adaptive CCI arithmetic overflowed")

        self._cycle.commit(sample, high, maximum, dominant_cycle)
        for index in range(len(self._mean_history) - 1, 0, -1):
            self._mean_history[index] = self._mean_history[index - 1]
        self._mean_history[0] = mean
        self._rms = rms
        self._denominator, self._ratio = denominator, ratio
        self._value2, self._value1 = self._value1, value
        self._lookback_length = lookback_length
        self._count += 1
        self._output = (AdaptiveOutput(value, dominant_cycle, float(lookback_length))
                        if self.is_primed() else _UNAVAILABLE)
        return self._output

    def metadata(self) -> Metadata:
        """Describe the oscillator and its two adaptive lengths."""
        description = f"Adaptive Commodity Channel Index (ADACCI) {self._mnemonic}"
        suffix = self._mnemonic[len("adacci"):]
        return build_metadata(
            Identifier.ADAPTIVE_COMMODITY_CHANNEL_INDEX, self._mnemonic, description,
            [OutputText(self._mnemonic, description),
             OutputText(f"adacci-dc{suffix}", "Dominant cycle in bars"),
             OutputText(f"adacci-lb{suffix}", "CCI lookback length in bars")],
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
