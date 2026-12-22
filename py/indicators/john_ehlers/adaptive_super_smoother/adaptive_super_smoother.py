"""John F. Ehlers' Adaptive SuperSmoother (ADASUS), TASC September 2026."""

import math
from datetime import datetime
from typing import NamedTuple

from ....entities.bar import Bar
from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT, bar_component_value
from ....entities.quote import Quote
from ....entities.quote_component import QuoteComponent, DEFAULT_QUOTE_COMPONENT, quote_component_value
from ....entities.scalar import Scalar
from ....entities.trade import Trade
from ....entities.trade_component import TradeComponent, DEFAULT_TRADE_COMPONENT, trade_component_value
from ...core.build_metadata import OutputText, build_metadata
from ...core.identifier import Identifier
from ...core.indicator import Indicator
from ...core.metadata import Metadata
from ...core.output import Output
from .params import AdaptiveSuperSmootherParams, adaptive_super_smoother_mnemonic, default_params


class AdaptiveSuperSmootherResult(NamedTuple):
    """Adaptive line, fixed-period line, oscillator, and next-sample period."""

    ss: float
    fixed_ss: float
    osc: float
    period: float


_UNAVAILABLE = AdaptiveSuperSmootherResult(math.nan, math.nan, math.nan, math.nan)


def _coefficients(period: float) -> tuple[float, float, float]:
    radius = math.exp(-1.414 * 3.14159 / period)
    cosine = 0.0 if radius == 0.0 else 2.0 * radius * math.cos(
        math.radians(1.414 * 180.0 / period),
    )
    radius_squared = radius * radius
    return ((1.0 - cosine) + radius_squared) / 2.0, cosine, radius_squared


class _SuperSmoother(NamedTuple):
    period: float
    coefficients: tuple[float, float, float]
    startup_count: int = 0
    previous_input: float = 0.0
    previous_output: float = 0.0
    older_output: float = 0.0

    def advance(self, sample: float, period: float) -> "_SuperSmoother":
        if self.startup_count < 3:
            return _SuperSmoother(
                self.period, self.coefficients, self.startup_count + 1,
                sample, sample, self.previous_output,
            )

        coefficients = self.coefficients if period == self.period else _coefficients(period)
        a0, c1, c2 = coefficients
        output = (a0 * (sample + self.previous_input) + c1 * self.previous_output) \
            - c2 * self.older_output
        return _SuperSmoother(period, coefficients, 3, sample, output, self.previous_output)


class AdaptiveSuperSmoother(Indicator):
    """Stream four scalar outputs using the September 2026 TASC equations."""

    def __init__(self, params: AdaptiveSuperSmootherParams | None = None) -> None:
        params = default_params() if params is None else params
        if isinstance(params.period0, bool) or not isinstance(params.period0, (int, float)):
            raise ValueError("period0 must be finite and > 0")
        try:
            period0 = float(params.period0)
        except OverflowError as error:
            raise ValueError("period0 must be finite and > 0") from error
        if not math.isfinite(period0) or period0 <= 0.0:
            raise ValueError("period0 must be finite and > 0")
        if type(params.rms_length) is not int or params.rms_length < 1:
            raise ValueError("rmsLength must be an integer >= 1")

        self._period0 = period0
        self._rms_length = params.rms_length
        self._bar_func = bar_component_value(
            DEFAULT_BAR_COMPONENT if params.bar_component is None else BarComponent(params.bar_component),
        )
        self._quote_func = quote_component_value(
            DEFAULT_QUOTE_COMPONENT if params.quote_component is None else QuoteComponent(params.quote_component),
        )
        self._trade_func = trade_component_value(
            DEFAULT_TRADE_COMPONENT if params.trade_component is None else TradeComponent(params.trade_component),
        )
        self._mnemonic = adaptive_super_smoother_mnemonic(params)
        self._differences = [0.0] * self._rms_length
        self.reset()

    @property
    def period0(self) -> float:
        return self._period0

    @property
    def rms_length(self) -> int:
        return self._rms_length

    @property
    def warmup_bars(self) -> int:
        return self._rms_length

    @property
    def last_output(self) -> AdaptiveSuperSmootherResult:
        return self._last_output

    @property
    def ss_value(self) -> float:
        return self._last_output.ss

    @property
    def fixed_ss_value(self) -> float:
        return self._last_output.fixed_ss

    @property
    def osc_value(self) -> float:
        return self._last_output.osc

    @property
    def period_value(self) -> float:
        return self._last_output.period

    def reset(self) -> None:
        """Restart the filters and RMS warmup."""
        smoother = _SuperSmoother(self._period0, _coefficients(self._period0))
        self._adaptive = smoother
        self._fixed = smoother
        self._next_period = self._period0
        self._normalized_roc = 0.0
        self._next_slot = 0
        self._difference_count = 0
        self._last_output = _UNAVAILABLE

    def is_primed(self) -> bool:
        return self._difference_count == self._rms_length

    def metadata(self) -> Metadata:
        description = f"Adaptive SuperSmoother (ADASUS) {self._mnemonic}"
        suffix = self._mnemonic[len("adasus"):]
        return build_metadata(Identifier.ADAPTIVE_SUPER_SMOOTHER, self._mnemonic, description, [
            OutputText(self._mnemonic, description),
            OutputText(f"adasus-fixed{suffix}", f"Fixed SuperSmoother adasus-fixed{suffix}"),
            OutputText(f"adasus-osc{suffix}", f"Adaptive SuperSmoother oscillator adasus-osc{suffix}"),
            OutputText(f"adasus-period{suffix}", f"Tuned critical period adasus-period{suffix}"),
        ])

    def update(self, sample: float) -> AdaptiveSuperSmootherResult:
        """Advance by one sample. A NaN is skipped and returns four NaNs."""
        if isinstance(sample, bool) or not isinstance(sample, (int, float)):
            raise ValueError("sample must be finite or NaN")
        try:
            price = float(sample)
        except OverflowError as error:
            raise ValueError("sample must be finite or NaN") from error
        if math.isnan(price):
            return _UNAVAILABLE
        if not math.isfinite(price):
            raise ValueError("sample must be finite or NaN")

        adaptive = self._adaptive.advance(price, self._next_period)
        fixed = self._fixed.advance(price, self._period0)
        ss, fixed_ss = adaptive.previous_output, fixed.previous_output
        if not math.isfinite(ss) or not math.isfinite(fixed_ss):
            raise ValueError("smoother arithmetic overflowed")
        if self._adaptive.startup_count == 0:
            self._adaptive, self._fixed = adaptive, fixed
            return _UNAVAILABLE

        difference = ss - self._adaptive.previous_output
        if not math.isfinite(difference):
            raise ValueError("difference arithmetic overflowed")
        length = self._rms_length
        difference_count = min(self._difference_count + 1, length)

        # Check the candidate first and include the partial window during warmup.
        sum_squared = 0.0 + difference * difference
        index = self._next_slot
        for _ in range(1, difference_count):
            index = (index - 1) % length
            value = self._differences[index]
            sum_squared += value * value
        if not math.isfinite(sum_squared):
            raise ValueError("RMS arithmetic overflowed")

        output = _UNAVAILABLE
        if difference_count == length:
            rms = math.sqrt(sum_squared / length)
            normalized_roc = self._normalized_roc
            if rms != 0.0:
                normalized_roc = min(abs(difference / rms), 2.0)
            factor = 1.0 - 0.5 * normalized_roc
            period = max((self._period0 * factor) * factor, 2.0)
            osc = ss - fixed_ss
            if not math.isfinite(osc):
                raise ValueError("oscillator arithmetic overflowed")
            output = AdaptiveSuperSmootherResult(ss, fixed_ss, osc, period)
            self._next_period = period
            self._normalized_roc = normalized_roc

        self._adaptive, self._fixed = adaptive, fixed
        self._differences[self._next_slot] = difference
        self._next_slot = (self._next_slot + 1) % length
        self._difference_count = difference_count
        self._last_output = output
        return output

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
