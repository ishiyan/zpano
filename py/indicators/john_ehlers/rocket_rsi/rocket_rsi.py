"""John F. Ehlers' Rocket RSI (TASC, May 2018)."""

import math
import sys

from ...core.build_metadata import OutputText, build_metadata
from ...core.identifier import Identifier
from ...core.indicator import Indicator
from ...core.line_indicator import LineIndicator
from ...core.metadata import Metadata
from ...core.output import Output
from ....entities.bar import Bar
from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT, bar_component_value
from ....entities.quote import Quote
from ....entities.quote_component import QuoteComponent, DEFAULT_QUOTE_COMPONENT, quote_component_value
from ....entities.scalar import Scalar
from ....entities.trade import Trade
from ....entities.trade_component import TradeComponent, DEFAULT_TRADE_COMPONENT, trade_component_value
from .params import RocketRsiParams, default_params, rocket_rsi_mnemonic

_RATIO_LIMIT = 0.999


class RocketRsi(Indicator):
    """Fisher-transform the centered RSI of SuperSmoother-filtered momentum."""

    def __init__(self, params: RocketRsiParams | None = None) -> None:
        params = default_params() if params is None else params
        smooth_length = params.smooth_length
        if isinstance(smooth_length, bool) or not isinstance(smooth_length, (int, float)):
            raise ValueError("RORSI smoothing length must be finite and at least 3")
        try:
            self._smooth_length = float(smooth_length)
        except OverflowError as error:
            raise ValueError("RORSI smoothing length must be finite and at least 3") from error
        if not math.isfinite(self._smooth_length) or self._smooth_length < 3.0:
            raise ValueError("RORSI smoothing length must be finite and at least 3")
        length = params.rsi_length
        if isinstance(length, bool) or not isinstance(length, int) or not 1 <= length <= sys.maxsize // 8:
            raise ValueError("RORSI RSI length must be a positive integer that fits in memory")

        angle = math.sqrt(2.0) * math.pi / self._smooth_length
        pole = math.exp(-angle)
        self._c2 = 2.0 * pole * math.cos(angle)
        self._c3 = -pole * pole
        self._c1 = 1.0 - self._c2 - self._c3
        if not (0.0 < pole < 1.0 and self._c1 > 0.0):
            raise ValueError("RORSI smoothing length must yield representable stable coefficients")

        for component in (params.bar_component, params.quote_component, params.trade_component):
            if component is not None and (isinstance(component, bool) or not isinstance(component, int)):
                raise ValueError("invalid RORSI input component")
        bar_component = DEFAULT_BAR_COMPONENT if params.bar_component is None else BarComponent(params.bar_component)
        quote_component = DEFAULT_QUOTE_COMPONENT if params.quote_component is None else QuoteComponent(params.quote_component)
        trade_component = DEFAULT_TRADE_COMPONENT if params.trade_component is None else TradeComponent(params.trade_component)
        mnemonic = rocket_rsi_mnemonic(params)
        self._line = LineIndicator(
            mnemonic, f"Rocket RSI (RORSI) {mnemonic}",
            bar_component_value(bar_component), quote_component_value(quote_component),
            trade_component_value(trade_component), self.update,
        )
        self._prices = [0.0] * (length - 1)
        self._filtered_history = [0.0] * length
        self.reset()

    @property
    def smooth_length(self) -> float:
        """Return the configured SuperSmoother period."""
        return self._smooth_length

    @property
    def rsi_length(self) -> int:
        """Return the configured number of filtered changes."""
        return len(self._filtered_history)

    def warmup_bars(self) -> int:
        """Return the number of samples preceding the first available value."""
        return 2 * self.rsi_length

    def is_primed(self) -> bool:
        return not math.isnan(self._last_output)

    @property
    def value(self) -> float:
        """Return the latest accepted output, or NaN during warmup."""
        return self._last_output

    def reset(self) -> None:
        """Discard accepted history and restore the initial filter and ratio seeds."""
        self._price_count = 0
        self._price_index = 0
        self._previous_momentum: float | None = None
        self._previous_filtered = self._older_filtered = 0.0
        self._filtered_count = 0
        self._filtered_index = 0
        self._ratio = 0.0
        self._last_output = math.nan

    def update(self, sample: float) -> float:
        """Process one sample, raising on invalid input or overflow without changing state."""
        try:
            sample = float(sample)
        except (TypeError, ValueError, OverflowError) as error:
            raise ValueError("RORSI input must be finite") from error
        if not math.isfinite(sample):
            raise ValueError("RORSI input must be finite")

        if self._price_count < len(self._prices):
            self._prices[self._price_count] = sample
            self._price_count += 1
            return math.nan

        momentum = sample - self._prices[self._price_index] if self._prices else 0.0
        if not math.isfinite(momentum):
            raise ValueError("RORSI momentum must be finite")
        filtered = None
        ratio = self._ratio
        result = math.nan
        if self._previous_momentum is not None:
            pair = momentum + self._previous_momentum
            filtered = (self._c1 * pair / 2.0 + self._c2 * self._previous_filtered
                        + self._c3 * self._older_filtered)
            if not math.isfinite(pair) or not math.isfinite(filtered):
                raise ValueError("RORSI SuperSmoother arithmetic must be finite")
            if self._filtered_count == self.rsi_length:
                ratio = self._calculate_ratio(filtered)
                result = 0.5 * math.log((1.0 + ratio) / (1.0 - ratio))

        # Commit the candidate only after all its arithmetic has succeeded.
        if self._prices:
            self._prices[self._price_index] = sample
            self._price_index = (self._price_index + 1) % len(self._prices)
        self._previous_momentum = momentum
        if filtered is not None:
            self._older_filtered, self._previous_filtered = self._previous_filtered, filtered
            self._filtered_history[self._filtered_index] = filtered
            self._filtered_index = (self._filtered_index + 1) % self.rsi_length
            self._filtered_count = min(self._filtered_count + 1, self.rsi_length)
        self._ratio = ratio
        self._last_output = result
        return result

    def _calculate_ratio(self, filtered: float) -> float:
        # Treat the candidate as newest, then read the stored filter values backwards.
        index = self._filtered_index
        newer = filtered
        gains = losses = 0.0
        for _ in range(self.rsi_length):
            index = index - 1 if index else self.rsi_length - 1
            older = self._filtered_history[index]
            difference = newer - older
            if not math.isfinite(difference):
                raise ValueError("RORSI filtered changes must be finite")
            # Preserve the source's left-associated accumulation.
            if difference > 0.0:
                gains = (gains + newer) - older
            elif difference < 0.0:
                losses = (losses + older) - newer
            if not math.isfinite(gains) or not math.isfinite(losses):
                raise ValueError("RORSI gain and loss sums must be finite")
            newer = older
        total = gains + losses
        numerator = gains - losses
        if not math.isfinite(total) or not math.isfinite(numerator):
            raise ValueError("RORSI gain and loss totals must be finite")
        if total == 0.0:
            return self._ratio
        ratio = numerator / total
        if not math.isfinite(ratio):
            raise ValueError("RORSI ratio must be finite")
        return max(-_RATIO_LIMIT, min(_RATIO_LIMIT, ratio))

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.ROCKET_RSI, self._line.mnemonic, self._line.description,
            [OutputText(self._line.mnemonic, self._line.description)],
        )

    def update_scalar(self, sample: Scalar) -> Output:
        return self._line.update_scalar(sample)

    def update_bar(self, sample: Bar) -> Output:
        return self._line.update_bar(sample)

    def update_quote(self, sample: Quote) -> Output:
        return self._line.update_quote(sample)

    def update_trade(self, sample: Trade) -> Output:
        return self._line.update_trade(sample)
