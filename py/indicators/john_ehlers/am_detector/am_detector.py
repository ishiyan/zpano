"""AM Detector (AMD), John F. Ehlers, TASC May 2021.

Rectify Close-Open, take a complete-window sliding maximum, then average
complete envelopes newest to oldest. Default startup is ten missing outputs.
The alternative close_difference mode establishes a preceding close first.
Work and storage are O(envelope_length + average_length); no partial windows,
fabricated history, rolling-sum drift, or external dependencies are used.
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
from .params import AmDetectorParams, default_params, am_detector_mnemonic


class AmDetector(Indicator):
    """Streaming amplitude envelope detector with transactional updates."""

    def __init__(self, params: AmDetectorParams | None = None) -> None:
        source = default_params() if params is None else params
        if not isinstance(source, AmDetectorParams):
            raise ValueError('params must be AmDetectorParams or None')
        for name, value in (('envelope_length', source.envelope_length),
                            ('average_length', source.average_length)):
            if isinstance(value, bool) or not isinstance(value, int) or value < 1:
                raise ValueError(f'{name} must be an integer of at least 1')
        if source.input_mode not in ('close_open', 'close_difference'):
            raise ValueError('input_mode must be close_open or close_difference')
        self._envelope_length = source.envelope_length
        self._average_length = source.average_length
        self._input_mode = source.input_mode
        self._mnemonic = am_detector_mnemonic(source)
        self._description = f'AM Detector (AMD) {self._mnemonic}'
        self.reset()

    @property
    def envelope_length(self) -> int:
        """Number of absolute differences in each envelope."""
        return self._envelope_length

    @property
    def average_length(self) -> int:
        """Number of complete envelopes in each average."""
        return self._average_length

    @property
    def input_mode(self) -> str:
        """Fixed input mode for this instance."""
        return self._input_mode

    @property
    def warmup_bars(self) -> int:
        """NaN-prefix length and zero-based first numeric index."""
        return self._envelope_length + self._average_length - 2 \
            + int(self._input_mode == 'close_difference')

    @property
    def samples_seen(self) -> int:
        """Number of accepted observations."""
        return self._bars

    @property
    def value(self) -> float:
        """Last accepted output, or NaN before priming."""
        return self._output

    @property
    def output(self) -> float:
        """Alias for the current value."""
        return self._output

    def is_primed(self) -> bool:
        return self._bars > self.warmup_bars

    def reset(self) -> None:
        """Clear observations, retaining configuration."""
        self._bars = 0
        self._previous_close: float | None = None
        self._rectified: list[float] = []
        self._envelopes: list[float] = []
        self._output = math.nan

    def metadata(self) -> Metadata:
        return build_metadata(Identifier.AM_DETECTOR, self._mnemonic,
                              self._description,
                              [OutputText(self._mnemonic, self._description)])

    def update(self, close: float, open_value: float | None = None) -> float:
        """Accept a close/open pair, or one close in close_difference mode."""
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
            self._previous_close = close
            self._bars += 1
            self._output = math.nan
            return self._output
        derivative = close - reference
        if not math.isfinite(derivative):
            raise ValueError('bar-difference arithmetic must remain finite')
        rectified = [abs(derivative)] + self._rectified[:self._envelope_length - 1]
        envelopes = self._envelopes
        result = math.nan
        if len(rectified) == self._envelope_length:
            envelope = max(rectified)
            envelopes = [envelope] + self._envelopes[:self._average_length - 1]
            if len(envelopes) == self._average_length:
                sum = 0.0
                for value in envelopes:
                    sum = sum + value
                    if not math.isfinite(sum):
                        raise ValueError('envelope sum must remain finite')
                result = sum / self._average_length
        self._rectified = rectified
        self._envelopes = envelopes
        self._previous_close = close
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
