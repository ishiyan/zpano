"""The roofed autocorrelation cycle estimator from Ehlers’ Chapter 11."""

import math
import sys
from typing import NamedTuple


_DFT_LAG_START = 3


def real(value: float, name: str) -> float:
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        raise ValueError(f"{name} must be a real number")
    try:
        return float(value)
    except OverflowError as error:
        raise ValueError(f"{name} cannot be represented as a float") from error


class CycleState(NamedTuple):
    """Committed roofing values and periodogram diagnostics."""

    high_pass: float
    filtered: float
    correlations: tuple[float, ...]
    smoothed_power: tuple[float, ...]
    normalized_power: tuple[float, ...]
    normalization_maximum: float
    dominant_cycle: float
    has_cycle: bool


class RoofedAutocorrelation:
    """Stage one accepted sample at a time using zero prehistory."""

    def __init__(self, minimum: int, maximum: int, averaging: int, highpass: float,
                 smoothing: float, periodogram_decay: float, name: str) -> None:
        if type(minimum) is not int or minimum < 6:
            raise ValueError("min_period must be an integer >= 6")
        if type(maximum) is not int or maximum < minimum:
            raise ValueError("max_period must be an integer >= min_period")
        if type(averaging) is not int or averaging < 0 or averaging == 1:
            raise ValueError("averaging_length must be zero or an integer >= 2")
        highpass = real(highpass, "highpass_period")
        smoothing = real(smoothing, "smoothing_period")
        if not math.isfinite(highpass) or highpass < 5.0:
            raise ValueError("highpass_period must be finite and >= 5")
        if not math.isfinite(smoothing) or smoothing < 2.0:
            raise ValueError("smoothing_period must be finite and >= 2")

        self._min_period = minimum
        self._max_period = maximum
        self._averaging_length = averaging
        self._periodogram_decay = periodogram_decay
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

        self.required = maximum + (averaging or maximum)
        self._periods = range(minimum, maximum + 1)
        lags = range(_DFT_LAG_START, maximum + 1)
        if self.required > sys.maxsize // 8 or len(self._periods) * len(lags) > sys.maxsize // 8:
            raise ValueError(f"{name} history or periodogram size is too large")
        self._cosines = [tuple(math.cos((2.0 * math.pi) * lag / period) for lag in lags)
                         for period in self._periods]
        self._sines = [tuple(math.sin((2.0 * math.pi) * lag / period) for lag in lags)
                       for period in self._periods]
        self._history = [0.0] * self.required
        self._next_history = [0.0] * self.required
        self._correlations = [0.0] * (maximum + 1)
        self._next_correlations = [0.0] * (maximum + 1)
        self._power = [0.0] * len(self._periods)
        self._next_power = [0.0] * len(self._periods)
        self.reset()

    def reset(self) -> None:
        for values in (self._history, self._correlations, self._power):
            for i in range(len(values)):
                values[i] = 0.0
        self._price1 = self._price2 = self._high1 = self._high2 = 0.0
        self._maximum = 0.0
        self._dominant_cycle = float(self._min_period)

    def state(self) -> CycleState:
        """Return a snapshot of the most recently committed calculation."""
        maximum = self._maximum
        return CycleState(
            self._high1, self._history[0], tuple(self._correlations), tuple(self._power),
            tuple(power / maximum if maximum else 0.0 for power in self._power),
            maximum, self._dominant_cycle, maximum > 0.0,
        )

    def smooth(self, value: float, previous_value: float, output1: float, output2: float) -> float:
        return (self._smoother1 * (value + previous_value) / 2.0
                + self._smoother2 * output1 + self._smoother3 * output2)

    def prepare(self, sample: float) -> tuple[list[float], float, float, float]:
        """Expose scratch history and the candidate cycle until the next prepare or commit."""
        high = (self._highpass0 * (sample - 2.0 * self._price1 + self._price2)
                + self._highpass1 * self._high1 - self._highpass2 * self._high2)
        filtered = self.smooth(high, self._high1, self._history[0], self._history[1])
        if not math.isfinite(high) or not math.isfinite(filtered):
            raise ValueError("roofing arithmetic overflowed")
        history = self._next_history
        history[0] = filtered
        for i in range(1, len(history)):
            history[i] = self._history[i - 1]

        maximum, dominant_cycle = self._estimate_cycle(history)
        return history, high, maximum, dominant_cycle

    def commit(self, sample: float, high: float, maximum: float, dominant_cycle: float) -> None:
        self._history, self._next_history = self._next_history, self._history
        self._correlations, self._next_correlations = self._next_correlations, self._correlations
        self._power, self._next_power = self._next_power, self._power
        self._price2, self._price1 = self._price1, sample
        self._high2, self._high1 = self._high1, high
        self._maximum, self._dominant_cycle = maximum, dominant_cycle

    def _estimate_cycle(self, history: list[float]) -> tuple[float, float]:
        correlations = self._next_correlations
        for lag in range(len(correlations)):
            length = self._averaging_length or lag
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

        maximum = self._periodogram_decay * self._maximum
        for i, (cosines, sines) in enumerate(zip(self._cosines, self._sines)):
            cosine_part = sine_part = 0.0
            for j in range(len(cosines)):
                correlation = correlations[_DFT_LAG_START + j]
                cosine_part += correlation * cosines[j]
                sine_part += correlation * sines[j]
            squared_sum = cosine_part * cosine_part + sine_part * sine_part
            # The Chapter 11 listing squares the Fourier power before smoothing it.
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
        return maximum, min(float(self._max_period), max(float(self._min_period), dominant_cycle))
