"""Streaming MESA Stochastic from Ehlers' Cycle Analytics for Traders, listing 7-4."""

import math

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
from ..roofing_filter import RoofingFilter, RoofingFilterParams
from ..roofing_filter.roofing_filter import _smoother_coefficients
from .params import MesaStochasticParams, default_params, mesa_stochastic_mnemonic


class MesaStochastic(Indicator):
    """Two-pole Roofing Filter followed by rolling stochastic normalization and smoothing."""

    def __init__(self, params: MesaStochasticParams | None = None) -> None:
        params = default_params() if params is None else params
        if type(params.length) is not int or params.length < 2:
            raise ValueError("length must be an integer at least 2")

        self._roofing = RoofingFilter(RoofingFilterParams(
            shortest_cycle_period=params.shortest_cycle_period,
            longest_cycle_period=params.longest_cycle_period,
        ))
        self._c1, self._c2, self._c3 = _smoother_coefficients(params.shortest_cycle_period)
        mnemonic = mesa_stochastic_mnemonic(params)
        self._line = LineIndicator(
            mnemonic, f"MESA Stochastic (MESTO) {mnemonic}",
            bar_component_value(DEFAULT_BAR_COMPONENT if params.bar_component is None else params.bar_component),
            quote_component_value(DEFAULT_QUOTE_COMPONENT if params.quote_component is None else params.quote_component),
            trade_component_value(DEFAULT_TRADE_COMPONENT if params.trade_component is None else params.trade_component),
            self.update,
        )
        self._length = params.length
        self._window = [0.0] * self._length
        self._write_index = self._window_count = self._normalized_count = 0
        self._previous_stochastic = self._output1 = self._output2 = 0.0
        self._current_value = math.nan

    @staticmethod
    def create(params: MesaStochasticParams | None = None) -> "MesaStochastic":
        """Create a MESA Stochastic from parameters."""
        return MesaStochastic(params)

    @staticmethod
    def create_default() -> "MesaStochastic":
        """Create a MESA Stochastic with default parameters."""
        return MesaStochastic()

    def reset(self) -> None:
        """Clear all streaming state and the latest output."""
        self._roofing.reset()
        self._window[:] = [0.0] * self._length
        self._write_index = self._window_count = self._normalized_count = 0
        self._previous_stochastic = self._output1 = self._output2 = 0.0
        self._current_value = math.nan

    def warmup_bars(self) -> int:
        """Return the number of observations before the first visible output."""
        return self._length + 5

    def value(self) -> float:
        """Return the latest visible output, or NaN before priming."""
        return self._current_value

    def is_primed(self) -> bool:
        """Return whether the final smoother has processed three observations."""
        return self._normalized_count == 3

    def metadata(self) -> Metadata:
        """Describe the indicator and its scalar output."""
        return build_metadata(
            Identifier.MESA_STOCHASTIC, self._line.mnemonic, self._line.description,
            [OutputText(self._line.mnemonic, self._line.description)],
        )

    def update(self, sample: float) -> float:
        """Consume one scalar observation and return the current MESA Stochastic."""
        roofing = self._roofing.update(sample)
        if math.isnan(roofing):
            return math.nan

        self._window[self._write_index] = roofing
        self._write_index = (self._write_index + 1) % self._length
        if self._window_count < self._length:
            self._window_count += 1
            if self._window_count < self._length:
                return math.nan

        highest = lowest = roofing
        for value in self._window:
            if value > highest:
                highest = value
            if value < lowest:
                lowest = value
        span = highest - lowest
        stochastic = (roofing - lowest) / span if span != 0.0 else 0.5

        output = (
            self._c1 * (stochastic + self._previous_stochastic) / 2.0
            + self._c2 * self._output1
            + self._c3 * self._output2
        )
        self._previous_stochastic = stochastic
        self._output2, self._output1 = self._output1, output
        if self._normalized_count < 3:
            self._normalized_count += 1
            if self._normalized_count < 3:
                return math.nan

        self._current_value = output
        return output

    def update_scalar(self, sample: Scalar) -> Output:
        return self._line.update_scalar(sample)

    def update_bar(self, sample: Bar) -> Output:
        return self._line.update_bar(sample)

    def update_quote(self, sample: Quote) -> Output:
        return self._line.update_quote(sample)

    def update_trade(self, sample: Trade) -> Output:
        return self._line.update_trade(sample)
