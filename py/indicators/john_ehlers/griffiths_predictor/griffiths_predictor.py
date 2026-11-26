"""Ehlers' January 2025 Griffiths Predictor indicator."""

from __future__ import annotations

import datetime
import math
from typing import Callable, NamedTuple, Optional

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
from ...core.metadata import Metadata
from ...core.output import Output
from .params import (
    GriffithsPredictorMode,
    GriffithsPredictorParams,
    default_params,
    griffiths_predictor_mnemonic,
    griffiths_predictor_prediction_mnemonic,
)

SQRT_TWO: float = math.sqrt(2.0)
AGC_DECAY: float = 0.991
INITIAL_PEAK: float = 0.1
ARRAY_LIMIT: int = 200


class PredictorOutput(NamedTuple):
    """Normalized band-limited signal and multi-step linear prediction."""

    signal: float
    prediction: float


class PredictorState(NamedTuple):
    """Immutable diagnostic snapshot of committed internal Griffiths LMS state."""

    accepted_samples: int
    high_pass: float
    filtered: float
    peak: float
    signal: float
    fitted_value: float
    coefficients: tuple[float, ...]


def _validate_integer(value: object, name: str, minimum: int, maximum: int) -> int:
    if isinstance(value, bool) or not isinstance(value, int):
        raise ValueError(f"{name} must be an integer")
    if not minimum <= value <= maximum:
        raise ValueError(f"{name} must be in [{minimum}, {maximum}]")
    return value


def _validate_mode(
    value: object,
) -> GriffithsPredictorMode:
    if isinstance(value, bool) or not isinstance(value, str):
        raise ValueError('predictor_mode must be "article" or "tradestation"')
    if value == GriffithsPredictorMode.ARTICLE.value:
        return GriffithsPredictorMode.ARTICLE
    if value == GriffithsPredictorMode.TRADESTATION.value:
        return GriffithsPredictorMode.TRADESTATION
    raise ValueError('predictor_mode must be "article" or "tradestation"')


def _validate_sample(value: object) -> float:
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        raise ValueError("input must be a real number; NaN may mark missing data")
    try:
        price = float(value)
    except (ValueError, OverflowError) as error:
        raise ValueError("input cannot be represented as a float") from error
    if math.isinf(price):
        raise ValueError("input must be finite or NaN (missing sample)")
    return price


class GriffithsPredictor(Indicator):
    """Ehlers' January 2025 Griffiths Predictor indicator."""

    def __init__(
        self,
        params: Optional[GriffithsPredictorParams] = None,
    ) -> None:
        source = default_params() if params is None else params
        lower_bound = _validate_integer(
            source.lower_bound, "lower_bound", 3, ARRAY_LIMIT
        )
        upper_bound = _validate_integer(
            source.upper_bound, "upper_bound", 4, ARRAY_LIMIT
        )
        length = _validate_integer(source.length, "length", 2, ARRAY_LIMIT)
        bars_forward = _validate_integer(
            source.bars_forward, "bars_forward", 1, ARRAY_LIMIT
        )
        resolved_mode = _validate_mode(source.predictor_mode)
        if lower_bound >= upper_bound:
            raise ValueError("lower_bound must be less than upper_bound")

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

        self._parameters = GriffithsPredictorParams(
            lower_bound=lower_bound,
            upper_bound=upper_bound,
            length=length,
            bars_forward=bars_forward,
            predictor_mode=resolved_mode,
            bar_component=source.bar_component,
            quote_component=source.quote_component,
            trade_component=source.trade_component,
        )
        self._lower_bound: int = lower_bound
        self._upper_bound: int = upper_bound
        self._length: int = length
        self._bars_forward: int = bars_forward
        self._predictor_mode: GriffithsPredictorMode = resolved_mode
        self._mu_step: float = 1.0 / float(length)
        self._prime_count: int = max(4, length)

        hp_angle = SQRT_TWO * math.pi / upper_bound
        hp_alpha = math.exp(-hp_angle)
        self._hp2: float = 2.0 * hp_alpha * math.cos(hp_angle)
        self._hp3: float = -hp_alpha * hp_alpha
        self._hp1: float = (1.0 + self._hp2 - self._hp3) / 4.0

        ss_angle = SQRT_TWO * math.pi / lower_bound
        ss_alpha = math.exp(-ss_angle)
        self._ss2: float = 2.0 * ss_alpha * math.cos(ss_angle)
        self._ss3: float = -ss_alpha * ss_alpha
        self._ss1: float = 1.0 - self._ss2 - self._ss3

        self.mnemonic: str = griffiths_predictor_mnemonic(self._parameters)
        self.description: str = f"Griffiths predictor {self.mnemonic}"
        self._mnemonic_prediction: str = griffiths_predictor_prediction_mnemonic(
            self._parameters
        )
        self._description_prediction: str = (
            f"Griffiths predictor prediction {self._mnemonic_prediction}"
        )

        self._bar_func: Callable[[Bar], float] = bar_component_value(bar_comp)
        self._quote_func: Callable[[Quote], float] = quote_component_value(quote_comp)
        self._trade_func: Callable[[Trade], float] = trade_component_value(trade_comp)

        self._samples_seen: int = 0
        self._price_previous: float = 0.0
        self._price_older: float = 0.0
        self._hp_previous: float = 0.0
        self._hp_older: float = 0.0
        self._lp_previous: float = 0.0
        self._lp_older: float = 0.0
        self._peak: float = INITIAL_PEAK
        self._signal: float = 0.0
        self._xbar: float = 0.0
        self._history_values: list[float] = []
        self._coefficients: list[float] = []
        self._output: PredictorOutput = PredictorOutput(math.nan, math.nan)
        self.reset()

    @staticmethod
    def create(
        params: Optional[GriffithsPredictorParams] = None,
    ) -> GriffithsPredictor:
        """Construct an instance from validated parameters."""
        return GriffithsPredictor(params)

    @staticmethod
    def create_default() -> GriffithsPredictor:
        """Construct an instance using Ehlers' January 2025 article defaults."""
        return GriffithsPredictor(default_params())

    def reset(self) -> None:
        """Reset all streaming filter, AGC, and LMS predictor state."""
        self._samples_seen = 0
        self._price_previous = 0.0
        self._price_older = 0.0
        self._hp_previous = 0.0
        self._hp_older = 0.0
        self._lp_previous = 0.0
        self._lp_older = 0.0
        self._peak = INITIAL_PEAK
        self._signal = 0.0
        self._xbar = 0.0
        self._history_values = [0.0] * self._length
        self._coefficients = [0.0] * (self._length + 1)
        self._output = PredictorOutput(math.nan, math.nan)

    @property
    def parameters(self) -> GriffithsPredictorParams:
        return self._parameters

    @property
    def lower_bound(self) -> int:
        return self._lower_bound

    @property
    def upper_bound(self) -> int:
        return self._upper_bound

    @property
    def length(self) -> int:
        return self._length

    @property
    def bars_forward(self) -> int:
        return self._bars_forward

    @property
    def predictor_mode(self) -> GriffithsPredictorMode:
        return self._predictor_mode

    @property
    def warmup_bars(self) -> int:
        return self._prime_count - 1

    @property
    def samples_seen(self) -> int:
        return self._samples_seen

    @property
    def signal(self) -> float:
        return self._output.signal

    @property
    def prediction(self) -> float:
        return self._output.prediction

    @property
    def output(self) -> PredictorOutput:
        return self._output

    @property
    def state(self) -> PredictorState:
        return PredictorState(
            self._samples_seen,
            self._hp_previous,
            self._lp_previous,
            self._peak,
            self._signal,
            self._xbar,
            tuple(self._coefficients),
        )

    def is_primed(self) -> bool:
        return self._samples_seen >= self._prime_count

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.GRIFFITHS_PREDICTOR,
            self.mnemonic,
            self.description,
            [
                OutputText(mnemonic=self.mnemonic, description=self.description),
                OutputText(
                    mnemonic=self._mnemonic_prediction,
                    description=self._description_prediction,
                ),
            ],
        )

    def update(self, sample: float) -> PredictorOutput:
        """Consume one scalar sample and return the signal and prediction."""
        price = _validate_sample(sample)
        if math.isnan(price):
            return PredictorOutput(math.nan, math.nan)

        next_count = self._samples_seen + 1
        if next_count < 4:
            high_pass = 0.0
            filtered = 0.0
        else:
            high_pass = (
                self._hp1 * (price - 2.0 * self._price_previous + self._price_older)
                + self._hp2 * self._hp_previous
                + self._hp3 * self._hp_older
            )
            filtered = (
                self._ss1 * (high_pass + self._hp_previous) / 2.0
                + self._ss2 * self._lp_previous
                + self._ss3 * self._lp_older
            )
        if not math.isfinite(high_pass) or not math.isfinite(filtered):
            raise ValueError(
                "filter calculation overflowed; input magnitude is too large"
            )

        next_peak = AGC_DECAY * self._peak
        if abs(filtered) > next_peak:
            next_peak = abs(filtered)
        next_signal = filtered / next_peak if next_peak != 0.0 else self._signal
        if not math.isfinite(next_signal):
            raise ValueError("normalized signal overflowed")

        next_history = [next_signal] + self._history_values[:-1]
        window = [0.0] * (self._length + 1)
        for tap in range(1, self._length + 1):
            window[tap] = next_history[self._length - tap]

        fitted = 0.0
        for tap in range(1, self._length + 1):
            fitted += window[self._length - tap] * self._coefficients[tap]
        error_term = window[self._length] - fitted

        next_coefficients = self._coefficients.copy()
        for tap in range(1, self._length + 1):
            next_coefficients[tap] += (
                self._mu_step * error_term * window[self._length - tap]
            )
        if not all(math.isfinite(coefficient) for coefficient in next_coefficients):
            raise ValueError("adaptive coefficient calculation overflowed")

        forecast_window = window.copy()
        prediction = 0.0
        is_tradestation = (
            self._predictor_mode == GriffithsPredictorMode.TRADESTATION
        )
        for advance in range(1, self._bars_forward + 1):
            prediction = 0.0
            for tap in range(1, self._length + 1):
                prediction += (
                    forecast_window[self._length + 1 - tap]
                    * next_coefficients[tap]
                )
            if is_tradestation:
                for index in range(advance, self._length - advance + 1):
                    forecast_window[index] = forecast_window[index + 1]
            for index in range(1, self._length):
                forecast_window[index] = forecast_window[index + 1]
            forecast_window[self._length] = prediction
        if not math.isfinite(prediction):
            raise ValueError("forecast overflowed; shorten bars_forward")

        self._samples_seen = next_count
        self._price_older = self._price_previous
        self._price_previous = price
        self._hp_older = self._hp_previous
        self._hp_previous = high_pass
        self._lp_older = self._lp_previous
        self._lp_previous = filtered
        self._peak = next_peak
        self._signal = next_signal
        self._xbar = fitted
        self._history_values = next_history
        self._coefficients = next_coefficients

        if self.is_primed():
            computed = PredictorOutput(next_signal, prediction)
        else:
            computed = PredictorOutput(math.nan, math.nan)
        self._output = computed
        return computed

    def _wrap(self, time: datetime.datetime, computed: PredictorOutput) -> Output:
        return [
            Scalar(time, computed.signal),
            Scalar(time, computed.prediction),
        ]

    def update_scalar(self, sample: Scalar) -> Output:
        return self._wrap(sample.time, self.update(sample.value))

    def update_bar(self, sample: Bar) -> Output:
        return self._wrap(sample.time, self.update(self._bar_func(sample)))

    def update_quote(self, sample: Quote) -> Output:
        return self._wrap(sample.time, self.update(self._quote_func(sample)))

    def update_trade(self, sample: Trade) -> Output:
        return self._wrap(sample.time, self.update(self._trade_func(sample)))
