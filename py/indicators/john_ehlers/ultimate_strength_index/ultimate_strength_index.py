"""Ehlers' Ultimate Strength Index indicator (TASC November 2024)."""

from __future__ import annotations

import math
from typing import NamedTuple, Optional

from ....entities.bar import Bar
from ....entities.bar_component import (
    BarComponent,
    DEFAULT_BAR_COMPONENT,
    bar_component_value,
)
from ....entities.quote import Quote
from ....entities.quote_component import (
    DEFAULT_QUOTE_COMPONENT,
    QuoteComponent,
    quote_component_value,
)
from ....entities.scalar import Scalar
from ....entities.trade import Trade
from ....entities.trade_component import (
    DEFAULT_TRADE_COMPONENT,
    TradeComponent,
    trade_component_value,
)
from ...core.build_metadata import OutputText, build_metadata
from ...core.identifier import Identifier
from ...core.indicator import Indicator
from ...core.line_indicator import LineIndicator
from ...core.metadata import Metadata
from ...core.output import Output
from .params import (
    UltimateStrengthIndexParams,
    default_params,
    ultimate_strength_index_mnemonic,
)

PI: float = math.pi
SQRT_TWO: float = math.sqrt(2.0)
MIN_LENGTH: float = 1.0
PREAVERAGE_LENGTH: int = 4
PASSTHROUGH_COUNT: int = 3
MINIMUM_STRENGTH: float = 0.01


class UltimateStrengthIndexState(NamedTuple):
    """Immutable diagnostic snapshot of committed internal Ultimate Strength Index state."""

    accepted_samples: int
    previous_close: float
    next_index: int
    up_history: tuple[float, float, float, float]
    down_history: tuple[float, float, float, float]
    up_input1: float
    up_input2: float
    up_output1: float
    up_output2: float
    down_input1: float
    down_input2: float
    down_output1: float
    down_output2: float
    last_output: float


def _validate_real(value: object, name: str, minimum: float) -> float:
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        raise ValueError(f"{name} must be a finite real >= {minimum}")
    try:
        numeric = float(value)
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError(f"{name} must be a finite real >= {minimum}") from error
    if not math.isfinite(numeric) or numeric < minimum:
        raise ValueError(f"{name} must be a finite real >= {minimum}")
    return numeric


def _validate_sample(sample: object) -> float:
    if isinstance(sample, bool) or not isinstance(sample, (int, float)):
        raise ValueError("sample must be finite or NaN")
    try:
        numeric = float(sample)
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError("sample must be finite or NaN") from error
    if math.isinf(numeric):
        raise ValueError("sample must be finite or NaN")
    return numeric


class UltimateStrengthIndex(Indicator):
    """Ehlers' low-lag Ultimate Strength Index (ULSI)."""

    def __init__(self, params: Optional[UltimateStrengthIndexParams] = None) -> None:
        source = default_params() if params is None else params
        if not isinstance(source, UltimateStrengthIndexParams):
            raise ValueError("params must be an UltimateStrengthIndexParams or None")

        length = _validate_real(source.length, "length", MIN_LENGTH)

        if source.bar_component is not None and (
            isinstance(source.bar_component, bool)
            or not isinstance(source.bar_component, BarComponent)
        ):
            raise ValueError("bar_component must be a BarComponent or None")
        if source.quote_component is not None and (
            isinstance(source.quote_component, bool)
            or not isinstance(source.quote_component, QuoteComponent)
        ):
            raise ValueError("quote_component must be a QuoteComponent or None")
        if source.trade_component is not None and (
            isinstance(source.trade_component, bool)
            or not isinstance(source.trade_component, TradeComponent)
        ):
            raise ValueError("trade_component must be a TradeComponent or None")

        bar_comp = (
            source.bar_component
            if source.bar_component is not None
            else DEFAULT_BAR_COMPONENT
        )
        quote_comp = (
            source.quote_component
            if source.quote_component is not None
            else DEFAULT_QUOTE_COMPONENT
        )
        trade_comp = (
            source.trade_component
            if source.trade_component is not None
            else DEFAULT_TRADE_COMPONENT
        )

        angle = SQRT_TWO * PI / length
        a1 = math.exp(-angle)
        b1 = 2.0 * a1 * math.cos(angle)
        c2 = b1
        c3 = -a1 * a1
        c1 = (1.0 + c2 - c3) / 4.0
        if not (math.isfinite(c1) and math.isfinite(c2) and math.isfinite(c3)):
            raise ValueError("length must yield finite smoother coefficients")

        self._parameters = UltimateStrengthIndexParams(
            length=length,
            bar_component=source.bar_component,
            quote_component=source.quote_component,
            trade_component=source.trade_component,
        )
        self._length: float = length
        self._c1: float = c1
        self._c2: float = c2
        self._c3: float = c3

        mnemonic = ultimate_strength_index_mnemonic(self._parameters)
        description = f"Ultimate Strength Index {mnemonic}"
        bar_func = bar_component_value(bar_comp)
        quote_func = quote_component_value(quote_comp)
        trade_func = trade_component_value(trade_comp)
        self._line = LineIndicator(
            mnemonic,
            description,
            bar_func,
            quote_func,
            trade_func,
            self.update,
        )

        self._samples_seen: int = 0
        self._previous_close: float = 0.0
        self._next_index: int = 0
        self._up_history: list[float] = [0.0] * PREAVERAGE_LENGTH
        self._down_history: list[float] = [0.0] * PREAVERAGE_LENGTH
        self._up_input1: float = 0.0
        self._up_input2: float = 0.0
        self._up_output1: float = 0.0
        self._up_output2: float = 0.0
        self._down_input1: float = 0.0
        self._down_input2: float = 0.0
        self._down_output1: float = 0.0
        self._down_output2: float = 0.0
        self._last_output: float = 0.0
        self._current_value: float = math.nan
        self.reset()

    @staticmethod
    def create(
        params: Optional[UltimateStrengthIndexParams] = None,
    ) -> UltimateStrengthIndex:
        """Construct an instance from validated parameters."""
        return UltimateStrengthIndex(params)

    @staticmethod
    def create_default() -> UltimateStrengthIndex:
        """Construct an instance using Ehlers' November 2024 defaults."""
        return UltimateStrengthIndex(default_params())

    def reset(self) -> None:
        """Reset streaming state while preserving configuration."""
        self._samples_seen = 0
        self._previous_close = 0.0
        self._next_index = 0
        for slot in range(PREAVERAGE_LENGTH):
            self._up_history[slot] = 0.0
            self._down_history[slot] = 0.0
        self._up_input1 = 0.0
        self._up_input2 = 0.0
        self._up_output1 = 0.0
        self._up_output2 = 0.0
        self._down_input1 = 0.0
        self._down_input2 = 0.0
        self._down_output1 = 0.0
        self._down_output2 = 0.0
        self._last_output = 0.0
        self._current_value = math.nan

    @property
    def parameters(self) -> UltimateStrengthIndexParams:
        return self._parameters

    @property
    def length(self) -> float:
        return self._length

    @property
    def warmup_bars(self) -> int:
        return 0

    @property
    def samples_seen(self) -> int:
        return self._samples_seen

    @property
    def value(self) -> float:
        return self._current_value

    @property
    def output(self) -> float:
        return self._current_value

    @property
    def state(self) -> UltimateStrengthIndexState:
        return UltimateStrengthIndexState(
            self._samples_seen,
            self._previous_close,
            self._next_index,
            (
                self._up_history[0],
                self._up_history[1],
                self._up_history[2],
                self._up_history[3],
            ),
            (
                self._down_history[0],
                self._down_history[1],
                self._down_history[2],
                self._down_history[3],
            ),
            self._up_input1,
            self._up_input2,
            self._up_output1,
            self._up_output2,
            self._down_input1,
            self._down_input2,
            self._down_output1,
            self._down_output2,
            self._last_output,
        )

    def is_primed(self) -> bool:
        return self._samples_seen >= 1

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.ULTIMATE_STRENGTH_INDEX,
            self._line.mnemonic,
            self._line.description,
            [
                OutputText(
                    mnemonic=self._line.mnemonic,
                    description=self._line.description,
                )
            ],
        )

    def update(self, sample: float) -> float:
        """Consume one scalar sample and return the Ultimate Strength Index value."""
        price = _validate_sample(sample)
        if math.isnan(price):
            return math.nan

        if self._samples_seen == 0:
            up = 0.0
            down = 0.0
        elif price > self._previous_close:
            up = price - self._previous_close
            down = 0.0
        elif price < self._previous_close:
            up = 0.0
            down = self._previous_close - price
        else:
            up = 0.0
            down = 0.0

        if not math.isfinite(up) or not math.isfinite(down):
            raise ValueError("one-bar price difference must be finite")

        write_index = self._next_index
        up_total = 0.0 + up
        down_total = 0.0 + down
        for lag in range(1, PREAVERAGE_LENGTH):
            ring_index = (write_index + PREAVERAGE_LENGTH - lag) % PREAVERAGE_LENGTH
            up_total = up_total + self._up_history[ring_index]
            down_total = down_total + self._down_history[ring_index]

        if not math.isfinite(up_total) or not math.isfinite(down_total):
            raise ValueError("four-bar strength sum must be finite")

        averaged_up = up_total / PREAVERAGE_LENGTH
        averaged_down = down_total / PREAVERAGE_LENGTH

        if self._samples_seen < PASSTHROUGH_COUNT:
            smoothed_up = averaged_up
            smoothed_down = averaged_down
        else:
            smoothed_up = (
                (1.0 - self._c1) * averaged_up
                + (2.0 * self._c1 - self._c2) * self._up_input1
                - (self._c1 + self._c3) * self._up_input2
                + self._c2 * self._up_output1
                + self._c3 * self._up_output2
            )
            smoothed_down = (
                (1.0 - self._c1) * averaged_down
                + (2.0 * self._c1 - self._c2) * self._down_input1
                - (self._c1 + self._c3) * self._down_input2
                + self._c2 * self._down_output1
                + self._c3 * self._down_output2
            )

        if not math.isfinite(smoothed_up) or not math.isfinite(smoothed_down):
            raise ValueError("indicator arithmetic overflowed")

        denominator = smoothed_up + smoothed_down
        if not math.isfinite(denominator):
            raise ValueError("indicator arithmetic overflowed")

        next_output = self._last_output
        if (
            denominator != 0.0
            and smoothed_up > MINIMUM_STRENGTH
            and smoothed_down > MINIMUM_STRENGTH
        ):
            next_output = (smoothed_up - smoothed_down) / denominator
            if not math.isfinite(next_output):
                raise ValueError("indicator arithmetic overflowed")

        self._up_history[write_index] = up
        self._down_history[write_index] = down
        self._next_index = (write_index + 1) % PREAVERAGE_LENGTH
        self._up_input2 = self._up_input1
        self._up_input1 = averaged_up
        self._up_output2 = self._up_output1
        self._up_output1 = smoothed_up
        self._down_input2 = self._down_input1
        self._down_input1 = averaged_down
        self._down_output2 = self._down_output1
        self._down_output1 = smoothed_down
        self._previous_close = price
        self._last_output = next_output
        self._samples_seen += 1
        self._current_value = next_output
        return next_output

    def update_scalar(self, sample: Scalar) -> Output:
        return self._line.update_scalar(sample)

    def update_bar(self, sample: Bar) -> Output:
        return self._line.update_bar(sample)

    def update_quote(self, sample: Quote) -> Output:
        return self._line.update_quote(sample)

    def update_trade(self, sample: Trade) -> Output:
        return self._line.update_trade(sample)
