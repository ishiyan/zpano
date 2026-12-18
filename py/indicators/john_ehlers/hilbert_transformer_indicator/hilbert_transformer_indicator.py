"""John Ehlers' Hilbert Transformer Indicator (Cycle Analytics for Traders, Chapter 14)."""

import math
from datetime import datetime
from typing import NamedTuple

from ....entities.bar import Bar
from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT, bar_component_value
from ....entities.quote import Quote
from ....entities.quote_component import QuoteComponent, DEFAULT_QUOTE_COMPONENT, quote_component_value
from ....entities.scalar import Scalar
from ....entities.trade import Trade
from ....entities.trade_component import TradeComponent, DEFAULT_TRADE_COMPONENT, trade_component_value
from ...core.build_metadata import OutputText, build_metadata
from ...core.identifier import Identifier
from ...core.indicator import Indicator
from ...core.metadata import Metadata
from ...core.output import Output
from .params import HilbertTransformerIndicatorParams, default_params, hilbert_transformer_indicator_mnemonic

_PEAK_DECAY = 0.991
_SQRT_TWO = math.sqrt(2.0)
_NAME = "Hilbert Transformer Indicator (HTI)"


class HilbertTransformerIndicatorResult(NamedTuple):
    """Real and Imaginary outputs from one observation."""

    real: float
    imaginary: float


class HilbertTransformerIndicatorState(NamedTuple):
    """Snapshot of the committed filter and normalization state."""

    high_pass: float = 0.0
    filtered: float = 0.0
    in_phase_peak: float = 0.0
    real: float = 0.0
    raw_difference: float = 0.0
    quadrature_peak: float = 0.0
    normalized_quadrature: float = 0.0
    imaginary: float = 0.0


_UNAVAILABLE = HilbertTransformerIndicatorResult(math.nan, math.nan)


def _period(value: float, name: str, minimum: float) -> float:
    message = f"{name} must be finite and at least {minimum:g}"
    if isinstance(value, bool):
        raise ValueError(message)
    try:
        period = float(value)
    except (TypeError, ValueError, OverflowError) as error:
        raise ValueError(message) from error
    if not math.isfinite(period) or period < minimum:
        raise ValueError(message)
    return period


def _smoother_coefficients(period: float) -> tuple[float, float, float]:
    angle = _SQRT_TWO * math.pi / period
    damping = math.exp(-angle)
    c2 = 2.0 * damping * math.cos(angle)
    c3 = -damping * damping
    c1 = 1.0 - c2 - c3
    if not (0.0 < damping < 1.0 and c1 > 0.0):
        raise ValueError("periods must yield resolvable stable filter coefficients")
    return c1, c2, c3


def _apply_smoother(
    coefficients: tuple[float, float, float], sample: float, previous_input: float,
    previous_output: float, older_output: float,
) -> float:
    c1, c2, c3 = coefficients
    return c1 * (sample + previous_input) / 2.0 + c2 * previous_output + c3 * older_output


class HilbertTransformerIndicator(Indicator):
    """Stream the in-phase and quadrature series from Listing 14-2 or 14-3."""

    def __init__(self, params: HilbertTransformerIndicatorParams | None = None) -> None:
        source = default_params() if params is None else params
        highpass_period = _period(source.highpass_period, "highpass_period", 5.0)
        smoothing_period = _period(source.smoothing_period, "smoothing_period", 2.0)
        quadrature_period = _period(source.quadrature_period, "quadrature_period", 2.0)
        if not isinstance(source.smooth_imaginary, bool):
            raise ValueError("smooth_imaginary must be a boolean")

        angle = (2.0 * math.pi) / (_SQRT_TWO * highpass_period)
        cosine = math.cos(angle)
        alpha = (cosine + math.sin(angle) - 1.0) / cosine
        pole = 1.0 - alpha
        if not 0.0 < pole < 1.0:
            raise ValueError("periods must yield resolvable stable filter coefficients")
        gain = 1.0 - alpha / 2.0
        self._high_pass0 = gain * gain
        self._high_pass1 = 2.0 * pole
        self._high_pass2 = pole * pole
        self._roof_coefficients = _smoother_coefficients(smoothing_period)
        self._quadrature_coefficients = _smoother_coefficients(quadrature_period)

        bar_component = DEFAULT_BAR_COMPONENT if source.bar_component is None else source.bar_component
        quote_component = DEFAULT_QUOTE_COMPONENT if source.quote_component is None else source.quote_component
        trade_component = DEFAULT_TRADE_COMPONENT if source.trade_component is None else source.trade_component
        if not isinstance(bar_component, BarComponent):
            raise ValueError("bar_component must be a BarComponent or None")
        if not isinstance(quote_component, QuoteComponent):
            raise ValueError("quote_component must be a QuoteComponent or None")
        if not isinstance(trade_component, TradeComponent):
            raise ValueError("trade_component must be a TradeComponent or None")

        self._parameters = HilbertTransformerIndicatorParams(
            highpass_period, smoothing_period, quadrature_period, source.smooth_imaginary,
            bar_component, quote_component, trade_component,
        )
        self._bar_func = bar_component_value(bar_component)
        self._quote_func = quote_component_value(quote_component)
        self._trade_func = trade_component_value(trade_component)
        self._mnemonic = hilbert_transformer_indicator_mnemonic(self._parameters)
        self.reset()

    @property
    def parameters(self) -> HilbertTransformerIndicatorParams:
        """The resolved initialization parameters."""
        return self._parameters

    @property
    def warmup_bars(self) -> int:
        """The number of accepted observations with unavailable public outputs."""
        return 4 if self._parameters.smooth_imaginary else 3

    @property
    def samples_seen(self) -> int:
        """The number of accepted observations since initialization or reset."""
        return self._samples_seen

    def is_primed(self) -> bool:
        return self._samples_seen > self.warmup_bars

    @property
    def state(self) -> HilbertTransformerIndicatorState:
        """The committed diagnostic snapshot, including during warm-up."""
        return self._state

    @property
    def output(self) -> HilbertTransformerIndicatorResult:
        """The last accepted public output."""
        if not self.is_primed():
            return _UNAVAILABLE
        return HilbertTransformerIndicatorResult(self._state.real, self._state.imaginary)

    @property
    def real(self) -> float:
        """The last accepted public Real value."""
        return self.output.real

    @property
    def imaginary(self) -> float:
        """The last accepted public Imaginary value."""
        return self.output.imaginary

    def reset(self) -> None:
        """Clear the histories and restart the warm-up."""
        self._samples_seen = 0
        self._previous_sample = self._older_sample = 0.0
        self._older_high_pass = self._older_filtered = self._older_imaginary = 0.0
        self._state = HilbertTransformerIndicatorState()

    def metadata(self) -> Metadata:
        arguments = self._mnemonic[3:]
        return build_metadata(
            Identifier.HILBERT_TRANSFORMER_INDICATOR, self._mnemonic, f"{_NAME} {self._mnemonic}",
            [OutputText(f"hti-real{arguments}", f"{_NAME} Real"),
             OutputText(f"hti-imaginary{arguments}", f"{_NAME} Imaginary")],
        )

    def update(self, sample: float) -> HilbertTransformerIndicatorResult:
        """Advance one observation, or return two NaNs for a missing observation."""
        if isinstance(sample, bool):
            raise ValueError("sample must be finite or NaN")
        try:
            sample = float(sample)
        except (TypeError, ValueError, OverflowError) as error:
            raise ValueError("sample must be finite or NaN") from error
        if math.isnan(sample):
            return _UNAVAILABLE
        if math.isinf(sample):
            raise ValueError("sample must be finite or NaN")

        previous = self._state
        high_pass = (self._high_pass0 * (sample - 2.0 * self._previous_sample + self._older_sample)
                     + self._high_pass1 * previous.high_pass - self._high_pass2 * self._older_high_pass)
        filtered = _apply_smoother(
            self._roof_coefficients, high_pass, previous.high_pass, previous.filtered, self._older_filtered,
        )
        if not (math.isfinite(high_pass) and math.isfinite(filtered)):
            raise ValueError("Hilbert Transformer Indicator arithmetic overflowed")

        in_phase_peak = max(_PEAK_DECAY * previous.in_phase_peak, abs(filtered))
        real = filtered / in_phase_peak if in_phase_peak != 0.0 else previous.real
        raw_difference = real - previous.real
        quadrature_peak = max(_PEAK_DECAY * previous.quadrature_peak, abs(raw_difference))
        normalized_quadrature = (raw_difference / quadrature_peak
                                 if quadrature_peak != 0.0 else previous.normalized_quadrature)
        imaginary = normalized_quadrature
        if self._parameters.smooth_imaginary:
            imaginary = _apply_smoother(
                self._quadrature_coefficients, normalized_quadrature, previous.normalized_quadrature,
                previous.imaginary, self._older_imaginary,
            )
        if not all(math.isfinite(value) for value in (
            in_phase_peak, real, raw_difference, quadrature_peak, normalized_quadrature, imaginary,
        )):
            raise ValueError("Hilbert Transformer Indicator arithmetic overflowed")

        self._older_sample, self._previous_sample = self._previous_sample, sample
        self._older_high_pass = previous.high_pass
        self._older_filtered = previous.filtered
        self._older_imaginary = previous.imaginary
        self._state = HilbertTransformerIndicatorState(
            high_pass, filtered, in_phase_peak, real, raw_difference,
            quadrature_peak, normalized_quadrature, imaginary,
        )
        self._samples_seen += 1
        return self.output

    def update_scalar(self, sample: Scalar) -> Output:
        return self._update_entity(sample.time, sample.value)

    def update_bar(self, sample: Bar) -> Output:
        return self._update_entity(sample.time, self._bar_func(sample))

    def update_quote(self, sample: Quote) -> Output:
        return self._update_entity(sample.time, self._quote_func(sample))

    def update_trade(self, sample: Trade) -> Output:
        return self._update_entity(sample.time, self._trade_func(sample))

    def _update_entity(self, time: datetime, sample: float) -> Output:
        real, imaginary = self.update(sample)
        return [Scalar(time, real), Scalar(time, imaginary)]
