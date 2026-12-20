"""Streaming FARSI from Ehlers' Cycle Analytics for Traders, listings 11-1 and 15-1."""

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
from .._roofed_autocorrelation import RoofedAutocorrelation, real
from .params import (
    FisherAdaptiveRelativeStrengthIndexParams, default_params,
    fisher_adaptive_relative_strength_index_mnemonic,
)


_PERIODOGRAM_DECAY = 0.991


class FisherOutput(NamedTuple):
    """The Fisher value and its adaptive cycle and lookback, in bars."""

    value: float
    dominant_cycle: float
    lookback_length: float


_UNAVAILABLE = FisherOutput(math.nan, math.nan, math.nan)


class FisherAdaptiveRelativeStrengthIndex(Indicator):
    """Apply the Fisher transform to the roofed, half-cycle adaptive RSI."""

    def __init__(self, params: FisherAdaptiveRelativeStrengthIndexParams | None = None) -> None:
        params = default_params() if params is None else replace(params)
        self._cycle = RoofedAutocorrelation(
            params.min_period, params.max_period, params.averaging_length,
            params.highpass_period, params.smoothing_period, _PERIODOGRAM_DECAY, "FARSI",
        )
        self._required = self._cycle.required
        self._params = params
        self._bar_func = bar_component_value(
            DEFAULT_BAR_COMPONENT if params.bar_component is None else BarComponent(params.bar_component))
        self._quote_func = quote_component_value(
            DEFAULT_QUOTE_COMPONENT if params.quote_component is None else QuoteComponent(params.quote_component))
        self._trade_func = trade_component_value(
            DEFAULT_TRADE_COMPONENT if params.trade_component is None else TradeComponent(params.trade_component))
        self._mnemonic = fisher_adaptive_relative_strength_index_mnemonic(params)
        self.reset()

    def parameters(self) -> FisherAdaptiveRelativeStrengthIndexParams:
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

    def output(self) -> FisherOutput:
        """Return the most recent accepted output."""
        return self._output

    def reset(self) -> None:
        """Restore zero prehistory while retaining the configuration."""
        self._cycle.reset()
        self._ratio = self._denominator = self._base1 = self._base2 = 0.0
        self._count = 0
        self._output = _UNAVAILABLE

    def update(self, sample: float) -> FisherOutput:
        """Process a single observation and publish the three outputs together."""
        sample = real(sample, "sample")
        if math.isnan(sample):
            return _UNAVAILABLE
        if not math.isfinite(sample):
            raise ValueError("sample must be finite or NaN")

        history, high, maximum, dominant_cycle = self._cycle.prepare(sample)
        lookback_length = math.trunc(dominant_cycle / 2.0 - 1.0) + 1
        up = down = 0.0
        for j in range(lookback_length):
            newer, older = history[j], history[j + 1]
            if newer > older:
                up += newer - older
            elif newer < older:
                down += older - newer
        denominator = up + down
        ratio = up / denominator if denominator != 0.0 else self._ratio
        base = self._base1
        if denominator != 0.0 and self._denominator != 0.0:
            base = self._cycle.smooth(ratio, self._ratio, self._base1, self._base2)
        amplified = 1.5 * (2.0 * (base - 0.5))
        if not all(math.isfinite(value) for value in (denominator, ratio, base, amplified)):
            raise ValueError("adaptive RSI arithmetic overflowed")
        amplified = min(0.999, max(-0.999, amplified))
        value = 0.5 * math.log((1.0 + amplified) / (1.0 - amplified))
        if not math.isfinite(value):
            raise ValueError("Fisher transform arithmetic overflowed")

        self._cycle.commit(sample, high, maximum, dominant_cycle)
        self._denominator, self._ratio = denominator, ratio
        self._base2, self._base1 = self._base1, base
        self._count += 1
        self._output = (FisherOutput(value, dominant_cycle, float(lookback_length))
                        if self.is_primed() else _UNAVAILABLE)
        return self._output

    def metadata(self) -> Metadata:
        """Describe the oscillator and its two adaptive lengths."""
        description = f"Fisher Adaptive Relative Strength Index (FARSI) {self._mnemonic}"
        suffix = self._mnemonic[len("farsi"):]
        return build_metadata(
            Identifier.FISHER_ADAPTIVE_RELATIVE_STRENGTH_INDEX, self._mnemonic, description,
            [OutputText(self._mnemonic, description),
             OutputText(f"farsi-dc{suffix}", "Dominant cycle in bars"),
             OutputText(f"farsi-lb{suffix}", "RSI lookback length in bars")],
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
