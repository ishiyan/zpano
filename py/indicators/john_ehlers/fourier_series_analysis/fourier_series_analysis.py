"""Ehlers' Fourier Series Analysis (FSA), TASC June 2019."""

from __future__ import annotations

from dataclasses import replace
import math
from typing import NamedTuple, Optional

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
from .params import FourierSeriesAnalysisParams, default_params, fourier_series_analysis_mnemonic

TWO_PI = 2.0 * math.pi
FOUR_PI = 4.0 * math.pi
BANDWIDTH = 0.1


class FourierSeriesOutput(NamedTuple):
    """Wave and ROC in price units; unavailable components are NaN."""

    wave: float
    roc: float


class FourierSeriesAnalysis(Indicator):
    """Causal three-harmonic filter bank with O(F) storage and work per sample."""

    def __init__(self, params: Optional[FourierSeriesAnalysisParams] = None) -> None:
        source = default_params() if params is None else params
        if not isinstance(source, FourierSeriesAnalysisParams):
            raise ValueError("params must be FourierSeriesAnalysisParams or None")
        fundamental = source.fundamental
        if isinstance(fundamental, bool) or not isinstance(fundamental, int) or fundamental < 7:
            raise ValueError("fundamental must be an integer of at least 7")
        try:
            real_fundamental = float(fundamental)
        except OverflowError as error:
            raise ValueError("fundamental must yield stable binary64 coefficients") from error
        coefficients = []
        for harmonic in (1, 2, 3):
            period = real_fundamental / harmonic
            l = math.cos(TWO_PI / period)
            g = math.cos(BANDWIDTH * TWO_PI / period)
            decay = 1.0 / g - math.sqrt(1.0 / (g * g) - 1.0)
            if not (-1.0 < l < 1.0 and 0.0 < g < 1.0 and 0.0 < decay < 1.0):
                raise ValueError("fundamental must yield stable binary64 coefficients")
            coefficients.append((l, decay))
        for component, enum_type in (
            (source.bar_component, BarComponent),
            (source.quote_component, QuoteComponent),
            (source.trade_component, TradeComponent),
        ):
            if component is not None and (isinstance(component, bool) or not isinstance(component, enum_type)):
                raise ValueError("invalid input component")
        self._parameters = replace(source)
        self._coefficients = tuple(coefficients)
        self._quadrature_scale = real_fundamental / TWO_PI
        self._roc_scale = real_fundamental / FOUR_PI
        self._bar_func = bar_component_value(source.bar_component if source.bar_component is not None else DEFAULT_BAR_COMPONENT)
        self._quote_func = quote_component_value(source.quote_component if source.quote_component is not None else DEFAULT_QUOTE_COMPONENT)
        self._trade_func = trade_component_value(source.trade_component if source.trade_component is not None else DEFAULT_TRADE_COMPONENT)
        self.mnemonic = fourier_series_analysis_mnemonic(source)
        self.description = "Fourier series analysis (FSA) " + self.mnemonic
        self._history = [((0.0, 0.0, 0.0), (0.0, 0.0, 0.0))] * fundamental
        self.reset()

    @staticmethod
    def create(params: Optional[FourierSeriesAnalysisParams] = None) -> FourierSeriesAnalysis:
        """Construct an FSA from validated parameters."""
        return FourierSeriesAnalysis(params)

    @staticmethod
    def create_default() -> FourierSeriesAnalysis:
        """Construct an FSA with Ehlers' defaults."""
        return FourierSeriesAnalysis()

    @property
    def parameters(self) -> FourierSeriesAnalysisParams:
        """Return a configuration copy."""
        return replace(self._parameters)

    @property
    def fundamental(self) -> int:
        return self._parameters.fundamental

    @property
    def bandwidth(self) -> float:
        return BANDWIDTH

    @property
    def wave(self) -> float:
        return self._last_output.wave

    @property
    def roc(self) -> float:
        return self._last_output.roc

    @property
    def output(self) -> FourierSeriesOutput:
        return self._last_output

    def is_primed(self) -> bool:
        return self._samples_seen >= self.fundamental

    def reset(self) -> None:
        """Clear accepted history and restore the original zero seeds."""
        self._samples_seen = 0
        self._history_index = 0
        self._price1 = self._price2 = 0.0
        self._bp1 = self._bp2 = (0.0, 0.0, 0.0)
        self._wave1 = self._wave2 = 0.0
        self._last_output = FourierSeriesOutput(math.nan, math.nan)

    def metadata(self) -> Metadata:
        roc_mnemonic = self.mnemonic.replace("fsa(", "fsa-roc(", 1)
        return build_metadata(Identifier.FOURIER_SERIES_ANALYSIS, self.mnemonic, self.description, [
            OutputText(self.mnemonic, self.description + " Wave"),
            OutputText(roc_mnemonic, "Fourier series analysis (FSA) ROC " + roc_mnemonic),
        ])

    def update(self, sample: float) -> FourierSeriesOutput:
        """Accept one sample; NaN skips it, invalid arithmetic leaves state intact."""
        if isinstance(sample, bool) or not isinstance(sample, (int, float)):
            raise ValueError("sample must be finite or NaN")
        try:
            price = float(sample)
        except OverflowError as error:
            raise ValueError("sample must be finite or NaN") from error
        if math.isnan(price):
            return FourierSeriesOutput(math.nan, math.nan)
        if not math.isfinite(price):
            raise ValueError("sample must be finite or NaN")
        source_bar = self._samples_seen + 1
        difference = price - self._price2 if source_bar > 3 else 0.0
        band_pass = []
        quadrature = []
        for h, (l, decay) in enumerate(self._coefficients):
            bp = 0.0
            if source_bar > 3:
                bp = 0.5 * (1.0 - decay) * difference + l * (1.0 + decay) * self._bp1[h] - decay * self._bp2[h]
            q = self._quadrature_scale * (bp - self._bp1[h]) if source_bar > 4 else 0.0
            band_pass.append(bp)
            quadrature.append(q)
        powers = [0.0, 0.0, 0.0]
        count = min(self._samples_seen, self.fundamental - 1)
        for i in range(count + 1):
            old_bp, old_q = (band_pass, quadrature) if i == 0 else self._history[(self._history_index - i) % self.fundamental]
            for h in range(3):
                # Preserve (P + BP*BP) + Q*Q, newest to oldest.
                powers[h] = powers[h] + old_bp[h] * old_bp[h] + old_q[h] * old_q[h]
        wave = self._wave1
        if powers[0] != 0.0:
            wave = band_pass[0] + math.sqrt(powers[1] / powers[0]) * band_pass[1] + math.sqrt(powers[2] / powers[0]) * band_pass[2]
        roc = self._roc_scale * (wave - self._wave2)
        if not all(math.isfinite(value) for value in (difference, *band_pass, *quadrature, *powers, wave, roc)):
            raise ValueError("indicator arithmetic overflowed")
        output = FourierSeriesOutput(wave if source_bar >= self.fundamental else math.nan,
                                     roc if source_bar >= self.fundamental + 2 else math.nan)
        self._history[self._history_index] = (tuple(band_pass), tuple(quadrature))
        self._history_index = (self._history_index + 1) % self.fundamental
        self._price2, self._price1 = self._price1, price
        self._bp2, self._bp1 = self._bp1, tuple(band_pass)
        self._wave2, self._wave1 = self._wave1, wave
        self._samples_seen = source_bar
        self._last_output = output
        return output

    def update_scalar(self, sample: Scalar) -> Output:
        computed = self.update(sample.value)
        return [Scalar(sample.time, computed.wave), Scalar(sample.time, computed.roc)]

    def update_bar(self, sample: Bar) -> Output:
        return self.update_scalar(Scalar(sample.time, self._bar_func(sample)))

    def update_quote(self, sample: Quote) -> Output:
        return self.update_scalar(Scalar(sample.time, self._quote_func(sample)))

    def update_trade(self, sample: Trade) -> Output:
        return self.update_scalar(Scalar(sample.time, self._trade_func(sample)))
