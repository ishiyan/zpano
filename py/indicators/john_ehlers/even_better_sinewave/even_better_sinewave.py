"""John Ehlers' Even Better Sinewave (Cycle Analytics for Traders, Listing 12-1)."""

import math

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
from ...core.line_indicator import LineIndicator
from ...core.metadata import Metadata
from ...core.output import Output
from .params import EvenBetterSinewaveParams, default_params, even_better_sinewave_mnemonic

_PRIMING_COUNT = 5


def _period(value: float, name: str, minimum: float) -> float:
    message = f"{name} must be finite and at least {minimum:g}"
    if isinstance(value, bool):
        raise ValueError(message)
    try:
        period = float(value)
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError(message) from error
    if not math.isfinite(period) or period < minimum:
        raise ValueError(message)
    return period


class EvenBetterSinewave(Indicator):
    """Normalize the mean of three successive filtered samples by their RMS."""

    def __init__(self, params: EvenBetterSinewaveParams | None = None) -> None:
        source = default_params() if params is None else params
        duration = _period(source.duration, "duration", 5.0)
        smoothing_period = _period(source.smoothing_period, "smoothing_period", 2.0)

        high_pass_angle = 2.0 * math.pi / duration
        self._pole = (1.0 - math.sin(high_pass_angle)) / math.cos(high_pass_angle)
        self._high_pass_gain = 0.5 * (1.0 + self._pole)
        smoother_angle = math.sqrt(2.0) * math.pi / smoothing_period
        damping = math.exp(-smoother_angle)
        self._c2 = 2.0 * damping * math.cos(smoother_angle)
        self._c3 = -damping * damping
        self._c1 = 1.0 - self._c2 - self._c3
        if not (0.0 < self._pole < 1.0 and 0.0 < damping < 1.0 and self._c1 > 0.0):
            raise ValueError("periods must yield resolvable stable filter coefficients")

        bar_comp = DEFAULT_BAR_COMPONENT if source.bar_component is None else source.bar_component
        quote_comp = DEFAULT_QUOTE_COMPONENT if source.quote_component is None else source.quote_component
        trade_comp = DEFAULT_TRADE_COMPONENT if source.trade_component is None else source.trade_component
        if not isinstance(bar_comp, BarComponent):
            raise ValueError("bar_component must be a BarComponent or None")
        if not isinstance(quote_comp, QuoteComponent):
            raise ValueError("quote_component must be a QuoteComponent or None")
        if not isinstance(trade_comp, TradeComponent):
            raise ValueError("trade_component must be a TradeComponent or None")
        mnemonic = even_better_sinewave_mnemonic(source)
        self._line = LineIndicator(
            mnemonic, f"Even Better Sinewave (EBS) {mnemonic}",
            bar_component_value(bar_comp), quote_component_value(quote_comp),
            trade_component_value(trade_comp), self.update,
        )
        self.reset()

    def reset(self) -> None:
        """Clear the streaming history and priming state."""
        self._previous_sample = 0.0
        self._previous_high_pass = 0.0
        self._previous_filtered = 0.0
        self._older_filtered = 0.0
        self._normalized = 0.0
        self._sample_count = 0

    def is_primed(self) -> bool:
        return self._sample_count == _PRIMING_COUNT

    @property
    def value(self) -> float:
        """Last accepted public output, or NaN during warm-up."""
        return self._normalized if self.is_primed() else math.nan

    def metadata(self) -> Metadata:
        mnemonic, description = self._line.mnemonic, self._line.description
        return build_metadata(
            Identifier.EVEN_BETTER_SINEWAVE, mnemonic, description,
            [OutputText(mnemonic=mnemonic, description=description)],
        )

    def update(self, sample: float) -> float:
        """Consume one sample or return NaN for a missing observation."""
        if isinstance(sample, bool):
            raise ValueError("sample must be finite or NaN")
        try:
            sample = float(sample)
        except (TypeError, ValueError, OverflowError) as error:
            raise ValueError("sample must be finite or NaN") from error
        if math.isnan(sample):
            return math.nan
        if math.isinf(sample):
            raise ValueError("sample must be finite or NaN")

        high_pass = (self._high_pass_gain * (sample - self._previous_sample)
                     + self._pole * self._previous_high_pass)
        previous_filtered, older_filtered = self._previous_filtered, self._older_filtered
        filtered = (self._c1 * (high_pass + self._previous_high_pass) / 2.0
                    + self._c2 * previous_filtered + self._c3 * older_filtered)
        mean_wave = (filtered + previous_filtered + older_filtered) / 3.0
        mean_power = (filtered * filtered + previous_filtered * previous_filtered
                      + older_filtered * older_filtered) / 3.0
        normalized = mean_wave / math.sqrt(mean_power) if mean_power != 0.0 else self._normalized
        if not all(math.isfinite(value) for value in (high_pass, filtered, mean_wave, mean_power, normalized)):
            raise ValueError("Even Better Sinewave arithmetic overflowed")

        self._previous_sample = sample
        self._previous_high_pass = high_pass
        self._older_filtered = previous_filtered
        self._previous_filtered = filtered
        self._normalized = normalized
        # The oldest filtered term first has its full feedforward history on sample five.
        if self._sample_count < _PRIMING_COUNT:
            self._sample_count += 1
        return self.value

    def update_scalar(self, sample: Scalar) -> Output:
        return self._line.update_scalar(sample)

    def update_bar(self, sample: Bar) -> Output:
        return self._line.update_bar(sample)

    def update_quote(self, sample: Quote) -> Output:
        return self._line.update_quote(sample)

    def update_trade(self, sample: Trade) -> Output:
        return self._line.update_trade(sample)
