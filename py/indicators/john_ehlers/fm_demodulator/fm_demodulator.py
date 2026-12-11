"""FM Demodulator (FMD), John F. Ehlers, TASC May 2021.

Hard-limit Close-Open with gain 10 and smooth with a two-pole recurrence.
The first two raw derivatives seed separate output and limited-input histories.
"""

import math

from ...core.indicator import Indicator
from ...core.metadata import Metadata
from ...core.output import Output
from ...core.identifier import Identifier
from ...core.build_metadata import build_metadata, OutputText
from ....entities.bar import Bar
from ....entities.quote import Quote
from ....entities.trade import Trade
from ....entities.scalar import Scalar
from .params import FmDemodulatorParams, default_params, fm_demodulator_mnemonic


class FmDemodulator(Indicator):
    """Hard-limited bar change followed by the article's initialized smoother.

    period: integer >=1, default 30; SuperSmoother critical period in bars.
    input_mode: 'close_open' (default) or 'close_difference'.
    Limiter gain remains the source constant 10; clipping levels are +/-1.
    The whole streaming algorithm needs O(1) work and O(1) state per bar.
    """

    def __init__(self, params: FmDemodulatorParams | None = None) -> None:
        source = default_params() if params is None else params
        if not isinstance(source, FmDemodulatorParams):
            raise ValueError('params must be FmDemodulatorParams or None')
        period, input_mode = source.period, source.input_mode
        if isinstance(period, bool) or not isinstance(period, int) or period < 1:
            raise ValueError('period must be an integer of at least 1')
        if input_mode not in ('close_open', 'close_difference'):
            raise ValueError('input_mode must be close_open or close_difference')
        # Full-precision substitution requested by the user. Radian cosine
        # argument sqrt(2)*pi/Period equals sqrt(2)*180/Period in degrees.
        root_two = math.sqrt(2.0)
        a1 = math.exp(-root_two * math.pi / period)
        b1 = 2.0 * a1 * math.cos(root_two * math.pi / period)
        c2 = b1
        c3 = -a1 * a1
        c1 = 1.0 - c2 - c3
        # Pole radius a1 is strictly inside the unit circle. Very large
        # integer periods can round it to 1 or destroy the resolvable gain.
        if not 0.0 < a1 < 1.0 or not math.isfinite(c1) or c1 <= 0.0:
            raise ValueError('period must yield numerically resolvable stable coefficients')
        self._period = period
        self._input_mode = input_mode
        self._c1, self._c2, self._c3 = c1, c2, c3
        self._mnemonic = fm_demodulator_mnemonic(source)
        self._description = f'FM Demodulator (FMD) {self._mnemonic}'
        self.reset()

    @property
    def period(self) -> int:
        """Read-only smoother critical period; not a price-window requirement."""
        return self._period

    @property
    def input_mode(self) -> str:
        """Read-only bar-difference input contract."""
        return self._input_mode

    @property
    def warmup_bars(self) -> int:
        """NaN-prefix length: zero for close/open, one for close-only mode."""
        return 1 if self._input_mode == 'close_difference' else 0

    def is_primed(self) -> bool:
        """Availability after the first derivative; independent of IIR settling."""
        return self._count > 0

    @property
    def samples_seen(self) -> int:
        """Number of accepted price observations."""
        return self._bars

    @property
    def value(self) -> float:
        """Latest accepted output, or NaN before priming."""
        return self._output

    def metadata(self) -> Metadata:
        return build_metadata(Identifier.FM_DEMODULATOR, self._mnemonic,
                              self._description,
                              [OutputText(self._mnemonic, self._description)])

    @property
    def output(self) -> float:
        """Latest accepted output; read without consuming another observation."""
        return self._output

    def reset(self) -> None:
        """Restore empty price history, zero feedback, and source bar numbering."""
        self._bars = 0
        self._count = 0  # Valid derivative bars; source CurrentBar.
        self._previous_close: float | None = None
        self._limited1 = 0.0  # Prior LIMITED derivative, not raw Deriv.
        self._output1 = 0.0  # Prior SS, raw derivative during first two bars.
        self._output2 = 0.0
        self._output = math.nan

    def update(self, close: float, open_value: float | None = None) -> float:
        """Consume one completed close/open bar, or one close in close-only mode.

        All candidate arithmetic precedes mutation. Invalid input/overflow
        therefore cannot advance either the price-bar or derivative-bar counter.
        """
        close = float(close)
        if not math.isfinite(close):
            raise ValueError('close must be finite')
        if self._input_mode == 'close_open':
            if open_value is None:
                raise ValueError('open_value is required in close_open mode')
            reference = float(open_value)
            if not math.isfinite(reference):
                raise ValueError('open_value must be finite')
        else:
            if open_value is not None:
                raise ValueError('omit open_value in close_difference mode')
            reference = self._previous_close
        if reference is None:
            # A missing first close-to-close difference is unavailable, not zero.
            # Do not advance smoother startup or limited-input feedback here.
            self._previous_close = close
            self._bars += 1
            self._output = math.nan
            return self._output
        derivative = close - reference
        if not math.isfinite(derivative):
            raise ValueError('bar-difference arithmetic must remain finite')
        limited = 10.0 * derivative
        if not math.isfinite(limited):
            raise ValueError('limiter multiplication must remain finite')
        if limited > 1.0:
            limited = 1.0
        if limited < -1.0:
            limited = -1.0
        current_bar = self._count + 1  # One-based VALID derivative observation.
        if current_bar < 3:
            # Exact source override SS=Deriv. Retain it for feedback even when
            # it exceeds the limiter range; do not seed with limited or zero.
            result = derivative
        else:
            # Source order: c1*(HL+HL[1])/2 + c2*SS[1] + c3*SS[2].
            result = self._c1 * (limited + self._limited1) / 2.0 \
                + self._c2 * self._output1 + self._c3 * self._output2
            if not math.isfinite(result):
                raise ValueError('SuperSmoother arithmetic must remain finite')
        # Keep limited-input and output histories distinct and commit together.
        self._limited1 = limited
        self._output2 = self._output1
        self._output1 = result
        self._previous_close = close
        self._count = current_bar
        self._bars += 1
        self._output = result
        return result

    def _update_entity(self, time, close: float, open_value: float) -> Output:
        value = self.update(close, open_value if self._input_mode == 'close_open' else None)
        return [Scalar(time, value)]

    def update_bar(self, sample: Bar) -> Output:
        return self._update_entity(sample.time, sample.close, sample.open)

    def update_quote(self, sample: Quote) -> Output:
        close = sample.ask_price if self._input_mode == 'close_open' else sample.mid()
        return self._update_entity(sample.time, close, sample.bid_price)

    def update_scalar(self, sample: Scalar) -> Output:
        return self._update_entity(sample.time, sample.value, sample.value)

    def update_trade(self, sample: Trade) -> Output:
        return self._update_entity(sample.time, sample.price, sample.price)
