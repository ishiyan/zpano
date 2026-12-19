"""Streaming FARSI from Ehlers' Cycle Analytics for Traders, listings 11-1 and 15-1."""

from dataclasses import replace
from datetime import datetime
import math
import sys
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
from .params import (
    FisherAdaptiveRelativeStrengthIndexParams, default_params,
    fisher_adaptive_relative_strength_index_mnemonic,
)


_DFT_LAG_START = 3
_PERIODOGRAM_DECAY = 0.991


class FisherOutput(NamedTuple):
    """The Fisher value and its adaptive cycle and lookback, in bars."""

    value: float
    dominant_cycle: float
    lookback_length: float


_UNAVAILABLE = FisherOutput(math.nan, math.nan, math.nan)


def _real(value: float, name: str) -> float:
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        raise ValueError(f"{name} must be a real number")
    try:
        return float(value)
    except OverflowError as error:
        raise ValueError(f"{name} cannot be represented as a float") from error


class FisherAdaptiveRelativeStrengthIndex(Indicator):
    """Apply the Fisher transform to the roofed, half-cycle adaptive RSI."""

    def __init__(self, params: FisherAdaptiveRelativeStrengthIndexParams | None = None) -> None:
        params = default_params() if params is None else replace(params)
        minimum, maximum, averaging = params.min_period, params.max_period, params.averaging_length
        if type(minimum) is not int or minimum < 6:
            raise ValueError("min_period must be an integer >= 6")
        if type(maximum) is not int or maximum < minimum:
            raise ValueError("max_period must be an integer >= min_period")
        if type(averaging) is not int or averaging < 0 or averaging == 1:
            raise ValueError("averaging_length must be zero or an integer >= 2")
        highpass = _real(params.highpass_period, "highpass_period")
        smoothing = _real(params.smoothing_period, "smoothing_period")
        if not math.isfinite(highpass) or highpass < 5.0:
            raise ValueError("highpass_period must be finite and >= 5")
        if not math.isfinite(smoothing) or smoothing < 2.0:
            raise ValueError("smoothing_period must be finite and >= 2")

        sqrt_two = math.sqrt(2.0)
        angle = (2.0 * math.pi) / (sqrt_two * highpass)
        cosine = math.cos(angle)
        alpha = (cosine + math.sin(angle) - 1.0) / cosine
        pole = 1.0 - alpha
        angle = sqrt_two * math.pi / smoothing
        decay = math.exp(-angle)
        self._highpass0 = (1.0 - alpha / 2.0) * (1.0 - alpha / 2.0)
        self._highpass1 = 2.0 * pole
        self._highpass2 = pole * pole
        self._smoother2 = 2.0 * decay * math.cos(angle)
        self._smoother3 = -decay * decay
        self._smoother1 = 1.0 - self._smoother2 - self._smoother3
        if not (0.0 < pole < 1.0 and 0.0 < decay < 1.0 and self._smoother1 > 0.0):
            raise ValueError("filter periods must yield stable coefficients")

        self._required = max(maximum + (averaging or maximum), maximum // 2 + 2)
        capacity = max(self._required, maximum + 2)
        self._periods = range(minimum, maximum + 1)
        lags = range(_DFT_LAG_START, maximum + 1)
        if capacity > sys.maxsize // 8 or len(self._periods) * len(lags) > sys.maxsize // 8:
            raise ValueError("FARSI history or periodogram size is too large")
        self._cosines = [tuple(math.cos((2.0 * math.pi) * lag / period) for lag in lags)
                         for period in self._periods]
        self._sines = [tuple(math.sin((2.0 * math.pi) * lag / period) for lag in lags)
                       for period in self._periods]
        self._history = [0.0] * capacity
        self._next_history = [0.0] * capacity
        self._correlations = [0.0] * (maximum + 1)
        self._next_correlations = [0.0] * (maximum + 1)
        self._power = [0.0] * len(self._periods)
        self._next_power = [0.0] * len(self._periods)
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
        for values in (self._history, self._correlations, self._power):
            for i in range(len(values)):
                values[i] = 0.0
        self._price1 = self._price2 = self._high1 = self._high2 = 0.0
        self._maximum = self._ratio = self._denominator = self._base1 = self._base2 = 0.0
        self._dominant_cycle = float(self._params.min_period)
        self._count = 0
        self._output = _UNAVAILABLE

    def update(self, sample: float) -> FisherOutput:
        """Process a single observation and publish the three outputs together."""
        sample = _real(sample, "sample")
        if math.isnan(sample):
            return _UNAVAILABLE
        if not math.isfinite(sample):
            raise ValueError("sample must be finite or NaN")

        high = (self._highpass0 * (sample - 2.0 * self._price1 + self._price2)
                + self._highpass1 * self._high1 - self._highpass2 * self._high2)
        filtered = (self._smoother1 * (high + self._high1) / 2.0
                    + self._smoother2 * self._history[0] + self._smoother3 * self._history[1])
        if not math.isfinite(high) or not math.isfinite(filtered):
            raise ValueError("roofing arithmetic overflowed")
        history = self._next_history
        history[0] = filtered
        for i in range(1, len(history)):
            history[i] = self._history[i - 1]

        maximum, dominant_cycle = self._estimate_cycle(history)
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
            base = (self._smoother1 * (ratio + self._ratio) / 2.0
                    + self._smoother2 * self._base1 + self._smoother3 * self._base2)
        amplified = 1.5 * (2.0 * (base - 0.5))
        if not all(math.isfinite(value) for value in (denominator, ratio, base, amplified)):
            raise ValueError("adaptive RSI arithmetic overflowed")
        amplified = min(0.999, max(-0.999, amplified))
        value = 0.5 * math.log((1.0 + amplified) / (1.0 - amplified))
        if not math.isfinite(value):
            raise ValueError("Fisher transform arithmetic overflowed")

        # Scratch buffers become visible only after every stage succeeds.
        self._history, self._next_history = history, self._history
        self._correlations, self._next_correlations = self._next_correlations, self._correlations
        self._power, self._next_power = self._next_power, self._power
        self._price2, self._price1 = self._price1, sample
        self._high2, self._high1 = self._high1, high
        self._maximum, self._dominant_cycle = maximum, dominant_cycle
        self._denominator, self._ratio = denominator, ratio
        self._base2, self._base1 = self._base1, base
        self._count += 1
        self._output = (FisherOutput(value, dominant_cycle, float(lookback_length))
                        if self.is_primed() else _UNAVAILABLE)
        return self._output

    def _estimate_cycle(self, history: list[float]) -> tuple[float, float]:
        correlations = self._next_correlations
        for lag in range(len(correlations)):
            length = self._params.averaging_length or lag
            sx = sy = sxx = sxy = syy = 0.0
            for j in range(length):
                x, y = history[j], history[lag + j]
                sx += x
                sy += y
                sxx += x * x
                sxy += x * y
                syy += y * y
            denominator = (length * sxx - sx * sx) * (length * syy - sy * sy)
            if not all(math.isfinite(value) for value in (sx, sy, sxx, sxy, syy, denominator)):
                raise ValueError("Pearson arithmetic overflowed")
            correlation = self._correlations[lag]
            if denominator > 0.0:
                correlation = (length * sxy - sx * sy) / math.sqrt(denominator)
            if not math.isfinite(correlation):
                raise ValueError("Pearson correlation overflowed")
            correlations[lag] = correlation

        maximum = _PERIODOGRAM_DECAY * self._maximum
        for i, (cosines, sines) in enumerate(zip(self._cosines, self._sines)):
            cosine_part = sine_part = 0.0
            for j in range(len(cosines)):
                correlation = correlations[_DFT_LAG_START + j]
                cosine_part += correlation * cosines[j]
                sine_part += correlation * sines[j]
            squared_sum = cosine_part * cosine_part + sine_part * sine_part
            power = 0.2 * squared_sum * squared_sum + 0.8 * self._power[i]
            if not math.isfinite(power):
                raise ValueError("periodogram arithmetic overflowed")
            self._next_power[i] = power
            maximum = max(maximum, power)

        weight = weighted_period = 0.0
        if maximum != 0.0:
            for period, power in zip(self._periods, self._next_power):
                normalized = power / maximum
                if normalized >= 0.5:
                    weighted_period += period * normalized
                    weight += normalized
        dominant_cycle = weighted_period / weight if weight != 0.0 else self._dominant_cycle
        if not math.isfinite(dominant_cycle):
            raise ValueError("dominant period arithmetic overflowed")
        return maximum, min(float(self._params.max_period), max(float(self._params.min_period), dominant_cycle))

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
