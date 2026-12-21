"""John F. Ehlers' Modified Relative Strength Index (2013, Listing 7-5)."""

import math
import sys
from typing import NamedTuple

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
from .._roof_filter import RoofFilter
from .params import (
    ModifiedRelativeStrengthIndexParams, default_params, modified_relative_strength_index_mnemonic,
)


class ModifiedRelativeStrengthIndexState(NamedTuple):
    """Immutable diagnostic values from the latest accepted sample."""

    high_pass: float = 0.0
    filtered: float = 0.0
    closes_up: float = 0.0
    closes_down: float = 0.0
    denominator: float = 0.0
    raw_ratio: float = 0.0
    value: float = 0.0
    smoothing_updated: bool = False


class ModifiedRelativeStrengthIndex(Indicator):
    """Smooth the finite-window gain fraction of a two-pole roofing filter."""

    def __init__(self, params: ModifiedRelativeStrengthIndexParams | None = None) -> None:
        params = default_params() if params is None else params
        length = params.length
        if isinstance(length, bool) or not isinstance(length, int) or not 1 <= length <= sys.maxsize // 8:
            raise ValueError("MODRSI length must be a positive integer that fits in memory")

        self._roof = RoofFilter(params.highpass_period, params.smoothing_period)
        for component in (params.bar_component, params.quote_component, params.trade_component):
            if component is not None and (isinstance(component, bool) or not isinstance(component, int)):
                raise ValueError("invalid MODRSI input component")
        bar_component = DEFAULT_BAR_COMPONENT if params.bar_component is None else BarComponent(params.bar_component)
        quote_component = DEFAULT_QUOTE_COMPONENT if params.quote_component is None else QuoteComponent(params.quote_component)
        trade_component = DEFAULT_TRADE_COMPONENT if params.trade_component is None else TradeComponent(params.trade_component)
        mnemonic = modified_relative_strength_index_mnemonic(params)
        self._line = LineIndicator(
            mnemonic, f"Modified Relative Strength Index (MODRSI) {mnemonic}",
            bar_component_value(bar_component), quote_component_value(quote_component),
            trade_component_value(trade_component), self.update,
        )
        self._parameters = params
        self._history = [0.0] * length
        self._next_index = 0
        self._samples_seen = 0
        self._older_value = 0.0
        self._state = ModifiedRelativeStrengthIndexState()

    @property
    def parameters(self) -> ModifiedRelativeStrengthIndexParams:
        """Return the immutable configuration."""
        return self._parameters

    @property
    def samples_seen(self) -> int:
        """Return the number of accepted samples since reset."""
        return self._samples_seen

    def warmup_bars(self) -> int:
        """Return the number of accepted samples preceding the first public value."""
        return self._parameters.length + 1

    def is_primed(self) -> bool:
        return self._samples_seen > self.warmup_bars()

    @property
    def value(self) -> float:
        """Return the latest accepted scalar, or NaN during warmup."""
        return self._state.value if self.is_primed() else math.nan

    @property
    def state(self) -> ModifiedRelativeStrengthIndexState:
        """Return the latest diagnostics, including during warmup."""
        return self._state

    def reset(self) -> None:
        """Restore zero prehistory for the configured filters and lookback."""
        self._history = [0.0] * self._parameters.length
        self._roof.reset()
        self._next_index = 0
        self._samples_seen = 0
        self._older_value = 0.0
        self._state = ModifiedRelativeStrengthIndexState()

    def update(self, sample: float) -> float:
        """Process one finite sample or skip a missing NaN."""
        if isinstance(sample, bool):
            raise ValueError("MODRSI input must be a real number")
        try:
            sample = float(sample)
        except (TypeError, ValueError, OverflowError) as error:
            raise ValueError("MODRSI input must be finite or NaN") from error
        if math.isnan(sample):
            return math.nan
        if not math.isfinite(sample):
            raise ValueError("MODRSI input must be finite or NaN")

        high_pass, filtered = self._roof.candidate(sample)
        length = self._parameters.length
        index = self._next_index
        newer = filtered
        closes_up = closes_down = 0.0
        for _ in range(length):
            index = index - 1 if index else length - 1
            older = self._history[index]
            if newer > older:
                closes_up += newer - older
            elif newer < older:
                closes_down += older - newer
            newer = older

        denominator = closes_up + closes_down
        previous = self._state
        ratio = closes_up / denominator if denominator != 0.0 else previous.raw_ratio
        smoothing_updated = denominator != 0.0 and previous.denominator != 0.0
        value = previous.value
        if smoothing_updated:
            value = self._roof.smooth(ratio, previous.raw_ratio, previous.value, self._older_value)
        if not all(map(math.isfinite, (closes_up, closes_down, denominator, ratio, value))):
            raise ValueError("MODRSI arithmetic overflowed")

        self._roof.commit(sample, high_pass, filtered)
        self._history[self._next_index] = filtered
        self._next_index = (self._next_index + 1) % length
        # The output lags advance even when the denominator guard holds the value.
        self._older_value = previous.value
        self._state = ModifiedRelativeStrengthIndexState(
            high_pass, filtered, closes_up, closes_down, denominator, ratio, value, smoothing_updated,
        )
        self._samples_seen += 1
        return self.value

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.MODIFIED_RELATIVE_STRENGTH_INDEX, self._line.mnemonic, self._line.description,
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
