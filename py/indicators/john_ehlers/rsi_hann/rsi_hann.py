"""Ehlers' RSI with Hann windowing (TASC, January 2022)."""

import math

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
from .params import RsiHannParams, default_params, rsi_hann_mnemonic


class RsiHann(Indicator):
    """Compare Hann-weighted gains and losses over consecutive price differences."""

    def __init__(self, params: RsiHannParams | None = None) -> None:
        params = default_params() if params is None else params
        length = params.length
        if isinstance(length, bool) or not isinstance(length, int) or length < 1:
            raise ValueError("RSIH length must be a positive integer")

        for component in (params.bar_component, params.quote_component, params.trade_component):
            if component is not None and (isinstance(component, bool) or not isinstance(component, int)):
                raise ValueError("invalid RSIH input component")
        bar_component = DEFAULT_BAR_COMPONENT if params.bar_component is None else BarComponent(params.bar_component)
        quote_component = DEFAULT_QUOTE_COMPONENT if params.quote_component is None else QuoteComponent(params.quote_component)
        trade_component = DEFAULT_TRADE_COMPONENT if params.trade_component is None else TradeComponent(params.trade_component)
        mnemonic = rsi_hann_mnemonic(params)
        self._line = LineIndicator(
            mnemonic, f"RSI with Hann windowing (RSIH) {mnemonic}",
            bar_component_value(bar_component), quote_component_value(quote_component),
            trade_component_value(trade_component), self.update,
        )

        # The source uses the interior Hann taps in degrees, including both endpoints of this loop.
        self._prices = [0.0] * (length + 1)
        self._weights = [1.0 - math.cos(math.radians(360.0 * i / (length + 1)))
                         for i in range(1, length + 1)]
        self.reset()

    @property
    def length(self) -> int:
        """Return the configured number of consecutive differences."""
        return len(self._weights)

    def warmup_bars(self) -> int:
        """Return the number of samples preceding the first available value."""
        return self.length

    def is_primed(self) -> bool:
        return self._price_count == len(self._prices)

    @property
    def value(self) -> float:
        """Return the latest accepted output, or NaN during warmup."""
        return self._last_output if self.is_primed() else math.nan

    def reset(self) -> None:
        """Discard accepted history and restore the initial ratio of zero."""
        self._price_count = 0
        self._next_index = 0
        self._last_output = 0.0

    def update(self, sample: float) -> float:
        """Process one finite sample, raising on invalid input or overflow."""
        try:
            sample = float(sample)
        except (TypeError, ValueError, OverflowError) as error:
            raise ValueError("RSIH input must be finite") from error
        if not math.isfinite(sample):
            raise ValueError("RSIH input must be finite")

        index = self._next_index - 1 if self._next_index else self.length
        if self._price_count and not math.isfinite(sample - self._prices[index]):
            raise ValueError("RSIH price differences must be finite")

        result = self._last_output
        if self._price_count >= self.length:
            # All earlier differences were checked when their newer price arrived.
            newer = sample
            gains = losses = 0.0
            for weight in self._weights:
                older = self._prices[index]
                up_change = newer - older
                down_change = older - newer
                if up_change > 0.0:
                    gains += weight * up_change
                if down_change > 0.0:
                    losses += weight * down_change
                newer = older
                index = index - 1 if index else self.length
            movement = gains + losses
            if not math.isfinite(movement):
                raise ValueError("RSIH weighted price-change sums must be finite")
            if movement != 0.0:
                result = (gains - losses) / movement

        self._prices[self._next_index] = sample
        self._next_index = (self._next_index + 1) % len(self._prices)
        if self._price_count < len(self._prices):
            self._price_count += 1
        self._last_output = result
        return self.value

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.RSI_HANN, self._line.mnemonic, self._line.description,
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
