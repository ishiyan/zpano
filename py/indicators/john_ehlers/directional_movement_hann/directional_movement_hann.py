"""John Ehlers' Directional Movement using Hann Windowing (TASC, December 2021)."""

import math
from typing import NamedTuple

from ....entities.bar import Bar
from ....entities.quote import Quote
from ....entities.scalar import Scalar
from ....entities.trade import Trade
from ...core.build_metadata import OutputText, build_metadata
from ...core.identifier import Identifier
from ...core.indicator import Indicator
from ...core.metadata import Metadata
from ...core.output import Output
from .params import DirectionalMovementHannParams, default_params, directional_movement_hann_mnemonic


class DirectionalMovementHannState(NamedTuple):
    """Latest accepted movements, EMA and DMH. Unavailable values are NaN."""

    upper_move: float
    lower_move: float
    plus_dm: float
    minus_dm: float
    ema: float
    dmh: float


_INITIAL_STATE = DirectionalMovementHannState(math.nan, math.nan, math.nan, math.nan, 0.0, math.nan)


class DirectionalMovementHann(Indicator):
    """Smooth signed high/low extensions with an EMA and an interior Hann window."""

    def __init__(self, params: DirectionalMovementHannParams | None = None) -> None:
        if params is None:
            params = default_params()
        length = params.length
        if isinstance(length, bool) or not isinstance(length, int) or length < 1:
            raise ValueError('length must be a positive integer')

        self._length = length
        self._mnemonic = directional_movement_hann_mnemonic(params)
        self._description = f'Directional Movement using Hann Windowing (DMH) {self._mnemonic}'
        self._smoothing_factor = 1.0 / length
        self._retention = 1.0 - self._smoothing_factor
        self._weights = [1.0 - math.cos(math.radians(360.0 * (i + 1) / (length + 1))) for i in range(length)]
        self._coefficient = 0.0
        for weight in self._weights:
            self._coefficient += weight
        self._ema_history = [0.0] * length
        self.reset()

    @property
    def length(self) -> int:
        """Return the configured Hann window length."""
        return self._length

    @property
    def warmup_bars(self) -> int:
        """Return the number of leading unavailable outputs on accepted bars."""
        return self._length

    def is_primed(self) -> bool:
        """Report whether a full window of EMA observations exists."""
        return self._history_count == self._length

    @property
    def value(self) -> float:
        """Return the latest accepted DMH value, or NaN during warmup."""
        return self._state.dmh

    @property
    def state(self) -> DirectionalMovementHannState:
        """Return the most recent accepted diagnostic snapshot."""
        return self._state

    def reset(self) -> None:
        """Restore the zero EMA seed and discard accepted history."""
        self._has_previous = False
        self._previous_high = 0.0
        self._previous_low = 0.0
        self._history_count = 0
        self._next_index = 0
        self._state = _INITIAL_STATE

    def metadata(self) -> Metadata:
        """Describe the single scalar DMH output."""
        return build_metadata(Identifier.DIRECTIONAL_MOVEMENT_HANN, self._mnemonic, self._description,
                              [OutputText(self._mnemonic, self._description)])

    def update(self, high: float, low: float) -> float:
        """Consume a high/low pair, skipping NaN and rejecting invalid arithmetic."""
        try:
            high, low = float(high), float(low)
        except (TypeError, OverflowError) as error:
            raise ValueError('high and low must be numeric prices') from error
        if math.isnan(high) or math.isnan(low):
            return math.nan
        if not math.isfinite(high) or not math.isfinite(low) or high < low:
            raise ValueError('high and low must be finite with high >= low')

        if not self._has_previous:
            self._previous_high = high
            self._previous_low = low
            self._has_previous = True
            return math.nan

        upper_move = high - self._previous_high
        lower_move = self._previous_low - low
        if not math.isfinite(upper_move) or not math.isfinite(lower_move):
            raise ValueError('directional price differences overflowed')
        plus_dm = 0.0
        minus_dm = 0.0
        if upper_move > lower_move and upper_move > 0.0:
            plus_dm = upper_move
        elif lower_move > upper_move and lower_move > 0.0:
            minus_dm = lower_move

        ema = self._smoothing_factor * (plus_dm - minus_dm) + self._retention * self._state.ema
        if not math.isfinite(ema):
            raise ValueError('DMH EMA overflowed')

        dmh = math.nan
        if self._history_count >= self._length - 1:
            # Evaluate the prospective window before replacing its oldest observation.
            sum_ = 0.0
            sum_ += self._weights[0] * ema
            index = self._next_index
            for i in range(1, self._length):
                index = (index - 1) % self._length
                sum_ += self._weights[i] * self._ema_history[index]
            if not math.isfinite(sum_):
                raise ValueError('DMH Hann weighted sum overflowed')
            dmh = sum_ / self._coefficient if self._coefficient != 0.0 else 0.0
            if not math.isfinite(dmh):
                raise ValueError('DMH output overflowed')

        self._ema_history[self._next_index] = ema
        self._next_index = (self._next_index + 1) % self._length
        self._history_count = min(self._history_count + 1, self._length)
        self._previous_high = high
        self._previous_low = low
        self._state = DirectionalMovementHannState(upper_move, lower_move, plus_dm, minus_dm, ema, dmh)
        return dmh

    def update_bar(self, sample: Bar) -> Output:
        return [Scalar(sample.time, self.update(sample.high, sample.low))]

    def update_quote(self, sample: Quote) -> Output:
        return [Scalar(sample.time, self.update(sample.ask_price, sample.bid_price))]

    def update_scalar(self, sample: Scalar) -> Output:
        return [Scalar(sample.time, self.update(sample.value, sample.value))]

    def update_trade(self, sample: Trade) -> Output:
        return [Scalar(sample.time, self.update(sample.price, sample.price))]
