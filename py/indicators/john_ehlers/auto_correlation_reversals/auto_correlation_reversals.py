"""Ehlers' Autocorrelation Reversals (Cycle Analytics for Traders, 2013, Listing 8-4)."""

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
    AutoCorrelationReversalsParams,
    AutoCorrelationReversalsSource,
    auto_correlation_reversals_mnemonic,
    auto_correlation_reversals_sign_changes_mnemonic,
    default_params,
)

TWO_PI: float = 2.0 * math.pi
SQRT_TWO: float = math.sqrt(2.0)
BOOK_HIGHPASS_PERIOD: float = 48.0


class AutoCorrelationReversalsResult(NamedTuple):
    """Reversal event pulse and strict half-level crossing count."""

    reversal: float
    sign_changes: float


class AutoCorrelationReversalsState(NamedTuple):
    """Immutable diagnostic snapshot of committed internal state."""

    high_pass: float
    filtered: float
    correlations: tuple[float, ...]
    previous_correlations: tuple[float, ...]
    sign_changes: int
    reversal: float


def _validate_integer(value: object, name: str, minimum: int) -> int:
    if isinstance(value, bool) or not isinstance(value, int) or value < minimum:
        raise ValueError(f"{name} must be an integer >= {minimum}")
    return value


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


def _validate_source(value: object) -> AutoCorrelationReversalsSource:
    if isinstance(value, AutoCorrelationReversalsSource):
        return value
    if isinstance(value, str):
        if value == AutoCorrelationReversalsSource.BOOK.value:
            return AutoCorrelationReversalsSource.BOOK
        if value == AutoCorrelationReversalsSource.CONFIGURED_HIGHPASS.value:
            return AutoCorrelationReversalsSource.CONFIGURED_HIGHPASS
    raise ValueError("source must be 'book' or 'configured-highpass'")


def _validate_sample(value: object) -> float:
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        raise ValueError("input must be a real number; NaN may mark missing data")
    try:
        price = float(value)
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError("input must be finite or NaN") from error
    if math.isinf(price):
        raise ValueError("input must be finite or NaN")
    return price


def _compute_roof_coefficients(
    highpass_period: float,
    smoothing_period: float,
) -> tuple[float, float, float, float, float, float]:
    angle = TWO_PI / (SQRT_TWO * highpass_period)
    cosine = math.cos(angle)
    alpha = (cosine + math.sin(angle) - 1.0) / cosine
    pole = 1.0 - alpha
    attenuation = math.exp(-SQRT_TWO * math.pi / smoothing_period)
    hp0 = (1.0 - alpha / 2.0) * (1.0 - alpha / 2.0)
    hp1 = 2.0 * pole
    hp2 = pole * pole
    ss2 = 2.0 * attenuation * math.cos(SQRT_TWO * math.pi / smoothing_period)
    ss3 = -attenuation * attenuation
    ss1 = 1.0 - ss2 - ss3
    if not (
        0.0 < pole < 1.0
        and 0.0 < attenuation < 1.0
        and ss1 > 0.0
        and all(math.isfinite(coefficient) for coefficient in (hp0, hp1, hp2, ss1, ss2, ss3))
    ):
        raise ValueError("periods must produce finite resolvable stable coefficients")
    return hp0, hp1, hp2, ss1, ss2, ss3


class AutoCorrelationReversals(Indicator):
    """Ehlers' 2013 Autocorrelation Reversals (Listing 8-4) streaming indicator."""

    def __init__(
        self,
        params: Optional[AutoCorrelationReversalsParams] = None,
    ) -> None:
        configuration = default_params() if params is None else params
        min_lag = _validate_integer(configuration.min_lag, "min_lag", 3)
        max_lag = _validate_integer(configuration.max_lag, "max_lag", min_lag)
        averaging_length = _validate_integer(
            configuration.averaging_length,
            "averaging_length",
            0,
        )
        highpass_period = _validate_real(
            configuration.highpass_period,
            "highpass_period",
            5.0,
        )
        smoothing_period = _validate_real(
            configuration.smoothing_period,
            "smoothing_period",
            2.0,
        )
        sign_change_threshold = _validate_integer(
            configuration.sign_change_threshold,
            "sign_change_threshold",
            0,
        )
        source_mode = _validate_source(configuration.source)

        if configuration.bar_component is not None and (
            isinstance(configuration.bar_component, bool)
            or not isinstance(configuration.bar_component, BarComponent)
        ):
            raise ValueError("bar_component must be a BarComponent or None")
        if configuration.quote_component is not None and (
            isinstance(configuration.quote_component, bool)
            or not isinstance(configuration.quote_component, QuoteComponent)
        ):
            raise ValueError("quote_component must be a QuoteComponent or None")
        if configuration.trade_component is not None and (
            isinstance(configuration.trade_component, bool)
            or not isinstance(configuration.trade_component, TradeComponent)
        ):
            raise ValueError("trade_component must be a TradeComponent or None")

        effective_highpass = (
            BOOK_HIGHPASS_PERIOD
            if source_mode == AutoCorrelationReversalsSource.BOOK
            else highpass_period
        )
        hp0, hp1, hp2, ss1, ss2, ss3 = _compute_roof_coefficients(
            effective_highpass,
            smoothing_period,
        )

        bar_comp = (
            configuration.bar_component
            if configuration.bar_component is not None
            else DEFAULT_BAR_COMPONENT
        )
        quote_comp = (
            configuration.quote_component
            if configuration.quote_component is not None
            else DEFAULT_QUOTE_COMPONENT
        )
        trade_comp = (
            configuration.trade_component
            if configuration.trade_component is not None
            else DEFAULT_TRADE_COMPONENT
        )

        self._parameters = AutoCorrelationReversalsParams(
            min_lag=min_lag,
            max_lag=max_lag,
            averaging_length=averaging_length,
            highpass_period=highpass_period,
            smoothing_period=smoothing_period,
            sign_change_threshold=sign_change_threshold,
            source=source_mode,
            bar_component=configuration.bar_component,
            quote_component=configuration.quote_component,
            trade_component=configuration.trade_component,
        )
        self._effective_highpass_period: float = effective_highpass
        self._hp0: float = hp0
        self._hp1: float = hp1
        self._hp2: float = hp2
        self._ss1: float = ss1
        self._ss2: float = ss2
        self._ss3: float = ss3
        self._history_length: int = max_lag + (
            averaging_length if averaging_length > 0 else max_lag
        )
        self._lags: tuple[int, ...] = tuple(range(min_lag, max_lag + 1))

        self.mnemonic: str = auto_correlation_reversals_mnemonic(self._parameters)
        self.description: str = f"Autocorrelation reversals {self.mnemonic}"
        self._mnemonic_sign_changes: str = (
            auto_correlation_reversals_sign_changes_mnemonic(self._parameters)
        )
        self._description_sign_changes: str = (
            f"Autocorrelation reversals sign changes {self._mnemonic_sign_changes}"
        )

        self._bar_func: Callable[[Bar], float] = bar_component_value(bar_comp)
        self._quote_func: Callable[[Quote], float] = quote_component_value(quote_comp)
        self._trade_func: Callable[[Trade], float] = trade_component_value(trade_comp)

        self._x1: float = 0.0
        self._x2: float = 0.0
        self._h1: float = 0.0
        self._h2: float = 0.0
        self._f1: float = 0.0
        self._f2: float = 0.0
        self._history: list[float] = []
        self._correlations: list[float] = []
        self._previous_correlations: list[float] = []
        self._sign_changes: int = 0
        self._reversal: float = 0.0
        self._samples_seen: int = 0
        self._output: AutoCorrelationReversalsResult = AutoCorrelationReversalsResult(
            math.nan,
            math.nan,
        )
        self.reset()

    @staticmethod
    def create(
        params: Optional[AutoCorrelationReversalsParams] = None,
    ) -> AutoCorrelationReversals:
        """Construct an instance from validated parameters."""
        return AutoCorrelationReversals(params)

    @staticmethod
    def create_default() -> AutoCorrelationReversals:
        """Construct an instance using Ehlers' Listing 8-4 defaults."""
        return AutoCorrelationReversals(default_params())

    def reset(self) -> None:
        """Reset streaming state while preserving configuration and filter coefficients."""
        self._x1 = 0.0
        self._x2 = 0.0
        self._h1 = 0.0
        self._h2 = 0.0
        self._f1 = 0.0
        self._f2 = 0.0
        self._history = [0.0] * self._history_length
        self._correlations = [0.0] * len(self._lags)
        self._previous_correlations = [0.0] * len(self._lags)
        self._sign_changes = 0
        self._reversal = 0.0
        self._samples_seen = 0
        self._output = AutoCorrelationReversalsResult(math.nan, math.nan)

    @property
    def parameters(self) -> AutoCorrelationReversalsParams:
        return self._parameters

    @property
    def min_lag(self) -> int:
        return self._parameters.min_lag

    @property
    def max_lag(self) -> int:
        return self._parameters.max_lag

    @property
    def averaging_length(self) -> int:
        return self._parameters.averaging_length

    @property
    def highpass_period(self) -> float:
        return self._parameters.highpass_period

    @property
    def effective_highpass_period(self) -> float:
        return self._effective_highpass_period

    @property
    def smoothing_period(self) -> float:
        return self._parameters.smoothing_period

    @property
    def sign_change_threshold(self) -> int:
        return self._parameters.sign_change_threshold

    @property
    def source(self) -> AutoCorrelationReversalsSource | str:
        return self._parameters.source

    @property
    def warmup_bars(self) -> int:
        return self._history_length

    @property
    def samples_seen(self) -> int:
        return self._samples_seen

    @property
    def reversal(self) -> float:
        return self._output.reversal

    @property
    def sign_changes(self) -> float:
        return self._output.sign_changes

    @property
    def output(self) -> AutoCorrelationReversalsResult:
        return self._output

    @property
    def state(self) -> AutoCorrelationReversalsState:
        return AutoCorrelationReversalsState(
            high_pass=self._h1,
            filtered=self._f1,
            correlations=tuple(self._correlations),
            previous_correlations=tuple(self._previous_correlations),
            sign_changes=self._sign_changes,
            reversal=self._reversal,
        )

    def is_primed(self) -> bool:
        return self._samples_seen > self._history_length

    def metadata(self) -> Metadata:
        return build_metadata(
            Identifier.AUTO_CORRELATION_REVERSALS,
            self.mnemonic,
            self.description,
            [
                OutputText(mnemonic=self.mnemonic, description=self.description),
                OutputText(
                    mnemonic=self._mnemonic_sign_changes,
                    description=self._description_sign_changes,
                ),
            ],
        )

    def update(self, sample: float) -> AutoCorrelationReversalsResult:
        """Consume one scalar sample and return the reversal pulse and crossing count."""
        price = _validate_sample(sample)
        if math.isnan(price):
            return AutoCorrelationReversalsResult(math.nan, math.nan)

        high = (
            self._hp0 * (price - 2.0 * self._x1 + self._x2)
            + self._hp1 * self._h1
            - self._hp2 * self._h2
        )
        filtered = (
            self._ss1 * (high + self._h1) / 2.0
            + self._ss2 * self._f1
            + self._ss3 * self._f2
        )
        if not (math.isfinite(high) and math.isfinite(filtered)):
            raise ValueError("roofing arithmetic overflowed")

        next_history = [filtered] + self._history[:-1]
        previous = self._correlations.copy()
        correlations = previous.copy()
        configured_window = self._parameters.averaging_length

        for index, lag in enumerate(self._lags):
            window = configured_window if configured_window > 0 else lag
            sum_x = 0.0
            sum_y = 0.0
            sum_xx = 0.0
            sum_xy = 0.0
            sum_yy = 0.0
            for count in range(window):
                sample_x = next_history[count]
                sample_y = next_history[lag + count]
                sum_x = sum_x + sample_x
                sum_y = sum_y + sample_y
                sum_xx = sum_xx + sample_x * sample_x
                sum_xy = sum_xy + sample_x * sample_y
                sum_yy = sum_yy + sample_y * sample_y

            denominator = (window * sum_xx - sum_x * sum_x) * (
                window * sum_yy - sum_y * sum_y
            )
            if not all(
                math.isfinite(candidate)
                for candidate in (sum_x, sum_y, sum_xx, sum_xy, sum_yy, denominator)
            ):
                raise ValueError("indicator arithmetic overflowed")
            if denominator > 0.0:
                correlations[index] = (window * sum_xy - sum_x * sum_y) / math.sqrt(
                    denominator
                )
            correlations[index] = 0.5 * (correlations[index] + 1.0)
            if not math.isfinite(correlations[index]):
                raise ValueError("indicator arithmetic overflowed")

        crossing_count = 0
        for current_value, previous_value in zip(correlations, previous):
            if (current_value > 0.5 and previous_value < 0.5) or (
                current_value < 0.5 and previous_value > 0.5
            ):
                crossing_count += 1

        reversal = (
            1.0
            if crossing_count > self._parameters.sign_change_threshold
            else 0.0
        )

        self._x2 = self._x1
        self._x1 = price
        self._h2 = self._h1
        self._h1 = high
        self._f2 = self._f1
        self._f1 = filtered
        self._history = next_history
        self._correlations = correlations
        self._previous_correlations = previous
        self._sign_changes = crossing_count
        self._reversal = reversal
        self._samples_seen += 1

        computed = (
            AutoCorrelationReversalsResult(reversal, float(crossing_count))
            if self.is_primed()
            else AutoCorrelationReversalsResult(math.nan, math.nan)
        )
        self._output = computed
        return computed

    def _wrap(
        self,
        time: datetime.datetime,
        computed: AutoCorrelationReversalsResult,
    ) -> Output:
        return [
            Scalar(time, computed.reversal),
            Scalar(time, computed.sign_changes),
        ]

    def update_scalar(self, sample: Scalar) -> Output:
        return self._wrap(sample.time, self.update(sample.value))

    def update_bar(self, sample: Bar) -> Output:
        return self._wrap(sample.time, self.update(self._bar_func(sample)))

    def update_quote(self, sample: Quote) -> Output:
        return self._wrap(sample.time, self.update(self._quote_func(sample)))

    def update_trade(self, sample: Trade) -> Output:
        return self._wrap(sample.time, self.update(self._trade_func(sample)))
