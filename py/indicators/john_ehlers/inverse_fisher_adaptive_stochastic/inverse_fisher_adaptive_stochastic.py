"""Streaming IFAST from Ehlers' Cycle Analytics for Traders, listings 11-2 and 15-2."""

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
    InverseFisherAdaptiveStochasticParams, default_params,
    inverse_fisher_adaptive_stochastic_mnemonic,
)


_PERIODOGRAM_DECAY = 0.995


class InverseFisherOutput(NamedTuple):
    """The inverse Fisher value, delayed trigger, and adaptive periods in bars."""

    value: float
    trigger: float
    dominant_cycle: float
    lookback_length: float


_UNAVAILABLE = InverseFisherOutput(math.nan, math.nan, math.nan, math.nan)


class InverseFisherAdaptiveStochastic(Indicator):
    """Apply the inverse Fisher transform to a roofed, full-cycle adaptive Stochastic."""

    def __init__(self, params: InverseFisherAdaptiveStochasticParams | None = None) -> None:
        params = default_params() if params is None else replace(params)
        self._cycle = RoofedAutocorrelation(
            params.min_period, params.max_period, params.averaging_length,
            params.highpass_period, params.smoothing_period, _PERIODOGRAM_DECAY, "IFAST",
        )
        self._required = self._cycle.required
        self._params = params
        self._bar_func = bar_component_value(
            DEFAULT_BAR_COMPONENT if params.bar_component is None else BarComponent(params.bar_component))
        self._quote_func = quote_component_value(
            DEFAULT_QUOTE_COMPONENT if params.quote_component is None else QuoteComponent(params.quote_component))
        self._trade_func = trade_component_value(
            DEFAULT_TRADE_COMPONENT if params.trade_component is None else TradeComponent(params.trade_component))
        self._mnemonic = inverse_fisher_adaptive_stochastic_mnemonic(params)
        self.reset()

    def parameters(self) -> InverseFisherAdaptiveStochasticParams:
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

    def output(self) -> InverseFisherOutput:
        """Return the most recent accepted output."""
        return self._output

    def reset(self) -> None:
        """Restore zero prehistory while retaining the configuration."""
        self._cycle.reset()
        self._ratio = self._base1 = self._base2 = self._previous_value = 0.0
        self._count = 0
        self._output = _UNAVAILABLE

    def update(self, sample: float) -> InverseFisherOutput:
        """Process a single observation and publish the four outputs together."""
        sample = real(sample, "sample")
        if math.isnan(sample):
            return _UNAVAILABLE
        if not math.isfinite(sample):
            raise ValueError("sample must be finite or NaN")

        history, high, maximum, dominant_cycle = self._cycle.prepare(sample)
        lookback_length = math.floor(dominant_cycle - 1.0) + 1
        highest = lowest = history[0]
        for j in range(lookback_length):
            highest = max(highest, history[j])
            lowest = min(lowest, history[j])
        denominator = highest - lowest
        ratio = (history[0] - lowest) / denominator if denominator != 0.0 else self._ratio
        base = self._cycle.smooth(ratio, self._ratio, self._base1, self._base2)
        if not all(math.isfinite(value) for value in (denominator, ratio, base)):
            raise ValueError("adaptive Stochastic arithmetic overflowed")

        exponent = 2.0 * 3.0 * (2.0 * (base - 0.5))
        if not math.isfinite(exponent):
            raise ValueError("inverse Fisher transform arithmetic overflowed")
        if exponent > 700.0:
            value = 1.0
        else:
            exponential = math.exp(exponent)
            value = (exponential - 1.0) / (exponential + 1.0)
        # The trigger uses the prior transform even when that bar was still warming up.
        trigger = 0.9 * self._previous_value

        self._cycle.commit(sample, high, maximum, dominant_cycle)
        self._ratio, self._previous_value = ratio, value
        self._base2, self._base1 = self._base1, base
        self._count += 1
        self._output = (InverseFisherOutput(value, trigger, dominant_cycle, float(lookback_length))
                        if self.is_primed() else _UNAVAILABLE)
        return self._output

    def metadata(self) -> Metadata:
        """Describe the oscillator, trigger, and adaptive lengths."""
        description = f"Inverse Fisher Adaptive Stochastic (IFAST) {self._mnemonic}"
        suffix = self._mnemonic[len("ifast"):]
        return build_metadata(
            Identifier.INVERSE_FISHER_ADAPTIVE_STOCHASTIC, self._mnemonic, description,
            [OutputText(self._mnemonic, description),
             OutputText(f"ifast-trig{suffix}", "Delayed inverse Fisher trigger"),
             OutputText(f"ifast-dc{suffix}", "Dominant cycle in bars"),
             OutputText(f"ifast-lb{suffix}", "Stochastic lookback length in bars")],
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
