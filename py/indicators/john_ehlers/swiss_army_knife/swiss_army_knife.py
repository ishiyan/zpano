"""Ehlers' January 2006 Swiss Army Knife indicator."""

import math
from typing import NamedTuple

from ...core.build_metadata import OutputText, build_metadata
from ...core.identifier import Identifier
from ...core.indicator import Indicator
from ...core.line_indicator import LineIndicator
from ...core.metadata import Metadata
from ...core.output import Output
from ....entities.bar import Bar
from ....entities.bar_component import DEFAULT_BAR_COMPONENT, bar_component_value
from ....entities.quote import Quote
from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, quote_component_value
from ....entities.scalar import Scalar
from ....entities.trade import Trade
from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, trade_component_value
from .params import SwissArmyKnifeParams, default_params, swiss_army_knife_mnemonic


_FILTER_TYPES = ("EMA", "SMA", "Gauss", "Butter", "Smooth", "HP", "2PHP", "BP", "BS")


class _Coefficients(NamedTuple):
    c0: float
    c1: float
    b0: float
    b1: float
    b2: float
    a1: float
    a2: float


def _real(value: float, name: str) -> float:
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        raise ValueError(f"{name} must be a real number")
    try:
        return float(value)
    except OverflowError as error:
        raise ValueError(f"{name} cannot be represented as a float") from error


def _coefficients(filter_type: str, n: int, period: float, delta: float) -> _Coefficients:
    c0, c1, b0, b1, b2, a1, a2 = 1.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0
    angle = 2.0 * math.pi / period
    if filter_type in ("EMA", "HP"):
        cosine = math.cos(angle)
        alpha = (cosine + math.sin(angle) - 1.0) / cosine
        a1 = 1.0 - alpha
        if filter_type == "EMA":
            b0 = alpha
        else:
            c0, b1 = 1.0 - alpha / 2.0, -1.0
    elif filter_type == "SMA":
        c1 = b0 = 1.0 / n
        a1 = 1.0
    elif filter_type in ("Gauss", "Butter", "2PHP"):
        beta = (1.0 + math.sqrt(2.0)) * (1.0 - math.cos(angle))
        alpha = -beta + math.sqrt(beta * beta + 2.0 * beta)
        a1 = 2.0 * (1.0 - alpha)
        a2 = -(1.0 - alpha) * (1.0 - alpha)
        if filter_type == "Gauss":
            c0 = alpha * alpha
        elif filter_type == "Butter":
            c0, b1, b2 = alpha * alpha / 4.0, 2.0, 1.0
        else:
            c0 = (1.0 - alpha / 2.0) * (1.0 - alpha / 2.0)
            b1, b2 = -2.0, 1.0
    elif filter_type == "Smooth":
        c0, b1, b2 = 0.25, 2.0, 1.0
    else:
        beta = math.cos(angle)
        gamma = 1.0 / math.cos(4.0 * math.pi * delta / period)
        alpha = gamma - math.sqrt(gamma * gamma - 1.0)
        a1, a2 = beta * (1.0 + alpha), -alpha
        if filter_type == "BP":
            c0, b2 = (1.0 - alpha) / 2.0, -1.0
        else:
            c0, b1, b2 = (1.0 + alpha) / 2.0, -2.0 * beta, 1.0
    return _Coefficients(c0, c1, b0, b1, b2, a1, a2)


class SwissArmyKnife(Indicator):
    """Streams one of Ehlers' nine filter modes using the original startup gate."""

    def __init__(self, params: SwissArmyKnifeParams | None = None) -> None:
        params = default_params() if params is None else params
        filter_type, n = params.filter_type, params.n
        if not isinstance(filter_type, str) or filter_type not in _FILTER_TYPES:
            raise ValueError(f"unknown Swiss Army Knife filter type: {filter_type!r}")
        minimum = 1 if filter_type == "SMA" else 0
        if type(n) is not int or n < minimum:
            raise ValueError(f"n must be an integer >= {minimum} for {filter_type}")
        period, delta = _real(params.period, "period"), _real(params.delta, "delta")
        if not math.isfinite(period) or period <= 4.0:
            raise ValueError("period must be finite and exceed 4 bars")
        if not 0.05 <= delta <= 0.5:
            raise ValueError("delta must be in [0.05, 0.5]")

        mnemonic = swiss_army_knife_mnemonic(params)
        self._line = LineIndicator(
            mnemonic, f"Swiss Army Knife (SAKN) {mnemonic}",
            bar_component_value(DEFAULT_BAR_COMPONENT if params.bar_component is None else params.bar_component),
            quote_component_value(DEFAULT_QUOTE_COMPONENT if params.quote_component is None else params.quote_component),
            trade_component_value(DEFAULT_TRADE_COMPONENT if params.trade_component is None else params.trade_component),
            self.update,
        )
        self._filter_type = filter_type
        self._n = n
        self._coefficients = _coefficients(filter_type, n, period, delta)
        self.reset()

    def reset(self) -> None:
        """Restore zero prehistory and restart priming."""
        self._history = [0.0] * max(self._n, 2)
        self._write_index = 0
        self._filtered = self._previous_filtered = 0.0
        self._remaining = self._n
        self._current_value = math.nan

    def warmup_bars(self) -> int:
        """Return the number of accepted observations before the first output."""
        return self._n

    def value(self) -> float:
        """Return the latest visible output."""
        return self._current_value

    def is_primed(self) -> bool:
        """Report whether the filter has published its first output."""
        return not math.isnan(self._current_value)

    def metadata(self) -> Metadata:
        """Describe the indicator and its filtered scalar output."""
        return build_metadata(
            Identifier.SWISS_ARMY_KNIFE, self._line.mnemonic, self._line.description,
            [OutputText(self._line.mnemonic, self._line.description)],
        )

    def update(self, sample: float) -> float:
        """Consume one sample, skipping NaN and rejecting non-finite arithmetic."""
        sample = _real(sample, "sample")
        if math.isnan(sample):
            return math.nan
        if not math.isfinite(sample):
            raise ValueError("sample must be finite or NaN")

        if self._remaining:
            if self._filter_type in ("HP", "2PHP"):
                filtered = 0.0
            elif self._filter_type == "Smooth":
                filtered = self._filtered
            else:
                filtered = sample
        else:
            history = self._history
            input1 = history[self._write_index - 1]
            input2 = history[self._write_index - 2]
            delayed = history[self._write_index - self._n] if self._n else sample
            c = self._coefficients
            filtered = (c.c0 * (c.b0 * sample + c.b1 * input1 + c.b2 * input2)
                        + c.a1 * self._filtered + c.a2 * self._previous_filtered
                        - c.c1 * delayed)
            if not math.isfinite(filtered):
                raise ValueError("non-finite filter arithmetic")

        self._history[self._write_index] = sample
        self._write_index = (self._write_index + 1) % len(self._history)
        self._previous_filtered, self._filtered = self._filtered, filtered
        if self._remaining:
            self._remaining -= 1
            return math.nan
        self._current_value = filtered
        return filtered

    def update_scalar(self, sample: Scalar) -> Output:
        return self._line.update_scalar(sample)

    def update_bar(self, sample: Bar) -> Output:
        return self._line.update_bar(sample)

    def update_quote(self, sample: Quote) -> Output:
        return self._line.update_quote(sample)

    def update_trade(self, sample: Trade) -> Output:
        return self._line.update_trade(sample)
