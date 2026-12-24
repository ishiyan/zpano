"""Factory that maps an Identifier and an optional parameter dict to a fully
constructed Indicator instance, so callers don't need to import every indicator
module directly.

For indicators with Length / SmoothingFactor constructor variants the factory
auto-detects which to use: if the params dict contains a ``smoothing_factor``
key (or ``fast_limit_smoothing_factor``/``slow_limit_smoothing_factor`` for
MAMA, ``fastest_smoothing_factor``/``slowest_smoothing_factor`` for KAMA) the
SmoothingFactor variant is used; otherwise the Length variant.

For indicators with ``create`` / ``create_default`` static factories: if params
is ``None`` or an empty dict, ``create_default()`` is called; otherwise
``create(params)`` is used.
"""

from __future__ import annotations

from dataclasses import fields as dataclass_fields
from typing import Any, Optional

from ..core.identifier import Identifier
from ..core.indicator import Indicator


def _is_empty(params: Optional[dict[str, Any]]) -> bool:
    return params is None or len(params) == 0


def _has_key(params: Optional[dict[str, Any]], key: str) -> bool:
    return params is not None and key in params


def _apply(dc_instance: Any, params: Optional[dict[str, Any]]) -> Any:
    """Apply dict values onto a dataclass instance, returning the same instance."""
    if _is_empty(params):
        return dc_instance
    field_names = {f.name for f in dataclass_fields(dc_instance)}
    for k, v in params.items():
        if k in field_names:
            setattr(dc_instance, k, v)
    return dc_instance


def create_indicator(
    identifier: Identifier,
    params: Optional[dict[str, Any]] = None,
) -> Indicator:
    """Create an indicator from its identifier and an optional parameter dict.

    If *params* is ``None`` or empty, default parameters are used.
    """

    # ── common ────────────────────────────────────────────────────────────

    if identifier == Identifier.SIMPLE_MOVING_AVERAGE:
        from ..common.simple_moving_average.params import default_params
        from ..common.simple_moving_average.simple_moving_average import SimpleMovingAverage
        return SimpleMovingAverage(_apply(default_params(), params))

    if identifier == Identifier.WEIGHTED_MOVING_AVERAGE:
        from ..common.weighted_moving_average.params import default_params
        from ..common.weighted_moving_average.weighted_moving_average import WeightedMovingAverage
        return WeightedMovingAverage(_apply(default_params(), params))

    if identifier == Identifier.TRIANGULAR_MOVING_AVERAGE:
        from ..common.triangular_moving_average.params import default_params
        from ..common.triangular_moving_average.triangular_moving_average import TriangularMovingAverage
        return TriangularMovingAverage(_apply(default_params(), params))

    if identifier == Identifier.EXPONENTIAL_MOVING_AVERAGE:
        if _has_key(params, 'smoothing_factor'):
            from ..common.exponential_moving_average.params import ExponentialMovingAverageSmoothingFactorParams
            from ..common.exponential_moving_average.exponential_moving_average import ExponentialMovingAverage
            p = ExponentialMovingAverageSmoothingFactorParams()
            return ExponentialMovingAverage.from_smoothing_factor(_apply(p, params))
        from ..common.exponential_moving_average.params import default_length_params
        from ..common.exponential_moving_average.exponential_moving_average import ExponentialMovingAverage
        return ExponentialMovingAverage.from_length(_apply(default_length_params(), params))

    if identifier == Identifier.VARIANCE:
        from ..common.variance.params import default_params
        from ..common.variance.variance import Variance
        return Variance(_apply(default_params(), params))

    if identifier == Identifier.STANDARD_DEVIATION:
        from ..common.standard_deviation.params import default_params
        from ..common.standard_deviation.standard_deviation import StandardDeviation
        return StandardDeviation(_apply(default_params(), params))

    if identifier == Identifier.MOMENTUM:
        from ..common.momentum.params import default_params
        from ..common.momentum.momentum import Momentum
        return Momentum(_apply(default_params(), params))

    if identifier == Identifier.RATE_OF_CHANGE:
        from ..common.rate_of_change.params import default_params
        from ..common.rate_of_change.rate_of_change import RateOfChange
        return RateOfChange(_apply(default_params(), params))

    if identifier == Identifier.RATE_OF_CHANGE_PERCENT:
        from ..common.rate_of_change_percent.params import default_params
        from ..common.rate_of_change_percent.rate_of_change_percent import RateOfChangePercent
        return RateOfChangePercent(_apply(default_params(), params))

    if identifier == Identifier.RATE_OF_CHANGE_RATIO:
        from ..common.rate_of_change_ratio.params import default_params
        from ..common.rate_of_change_ratio.rate_of_change_ratio import RateOfChangeRatio
        return RateOfChangeRatio(_apply(default_params(), params))

    if identifier == Identifier.ABSOLUTE_PRICE_OSCILLATOR:
        from ..common.absolute_price_oscillator.params import default_params
        from ..common.absolute_price_oscillator.absolute_price_oscillator import AbsolutePriceOscillator
        return AbsolutePriceOscillator(_apply(default_params(), params))

    if identifier == Identifier.PEARSONS_CORRELATION_COEFFICIENT:
        from ..common.pearsons_correlation_coefficient.params import default_params
        from ..common.pearsons_correlation_coefficient.pearsons_correlation_coefficient import PearsonsCorrelationCoefficient
        return PearsonsCorrelationCoefficient(_apply(default_params(), params))

    if identifier == Identifier.LINEAR_REGRESSION:
        from ..common.linear_regression.params import default_params
        from ..common.linear_regression.linear_regression import LinearRegression
        return LinearRegression(_apply(default_params(), params))

    # ── arnaud legoux ─────────────────────────────────────────────────────

    if identifier == Identifier.ARNAUD_LEGOUX_MOVING_AVERAGE:
        from ..arnaud_legoux.arnaud_legoux_moving_average.params import default_params
        from ..arnaud_legoux.arnaud_legoux_moving_average.arnaud_legoux_moving_average import ArnaudLegouxMovingAverage
        return ArnaudLegouxMovingAverage(_apply(default_params(), params))

    # ── donald lambert ────────────────────────────────────────────────────

    if identifier == Identifier.COMMODITY_CHANNEL_INDEX:
        from ..donald_lambert.commodity_channel_index.params import default_params
        from ..donald_lambert.commodity_channel_index.commodity_channel_index import CommodityChannelIndex
        return CommodityChannelIndex(_apply(default_params(), params))

    # ── gene quong ────────────────────────────────────────────────────────

    if identifier == Identifier.MONEY_FLOW_INDEX:
        from ..gene_quong.money_flow_index.params import default_params
        from ..gene_quong.money_flow_index.money_flow_index import MoneyFlowIndex
        return MoneyFlowIndex(_apply(default_params(), params))

    # ── george lane ───────────────────────────────────────────────────────

    if identifier == Identifier.STOCHASTIC:
        from ..george_lane.stochastic.params import default_params
        from ..george_lane.stochastic.stochastic import Stochastic
        return Stochastic(_apply(default_params(), params))

    # ── gerald appel ──────────────────────────────────────────────────────

    if identifier == Identifier.PERCENTAGE_PRICE_OSCILLATOR:
        from ..gerald_appel.percentage_price_oscillator.params import default_params
        from ..gerald_appel.percentage_price_oscillator.percentage_price_oscillator import PercentagePriceOscillator
        return PercentagePriceOscillator(_apply(default_params(), params))

    if identifier == Identifier.MOVING_AVERAGE_CONVERGENCE_DIVERGENCE:
        from ..gerald_appel.moving_average_convergence_divergence.params import default_params
        from ..gerald_appel.moving_average_convergence_divergence.moving_average_convergence_divergence import MovingAverageConvergenceDivergence
        return MovingAverageConvergenceDivergence(_apply(default_params(), params))

    # ── igor livshin ──────────────────────────────────────────────────────

    if identifier == Identifier.BALANCE_OF_POWER:
        from ..igor_livshin.balance_of_power.params import default_params
        from ..igor_livshin.balance_of_power.balance_of_power import BalanceOfPower
        return BalanceOfPower(_apply(default_params(), params))

    # ── jack hutson ───────────────────────────────────────────────────────

    if identifier == Identifier.TRIPLE_EXPONENTIAL_MOVING_AVERAGE_OSCILLATOR:
        from ..jack_hutson.triple_exponential_moving_average_oscillator.params import default_params
        from ..jack_hutson.triple_exponential_moving_average_oscillator.triple_exponential_moving_average_oscillator import TripleExponentialMovingAverageOscillator
        return TripleExponentialMovingAverageOscillator(_apply(default_params(), params))

    # ── john bollinger ────────────────────────────────────────────────────

    if identifier == Identifier.BOLLINGER_BANDS:
        from ..john_bollinger.bollinger_bands.params import default_params
        from ..john_bollinger.bollinger_bands.bollinger_bands import BollingerBands
        return BollingerBands(_apply(default_params(), params))

    if identifier == Identifier.BOLLINGER_BANDS_TREND:
        from ..john_bollinger.bollinger_bands_trend.params import default_params
        from ..john_bollinger.bollinger_bands_trend.bollinger_bands_trend import BollingerBandsTrend
        return BollingerBandsTrend(_apply(default_params(), params))

    # ── john ehlers ───────────────────────────────────────────────────────

    if identifier == Identifier.SUPER_SMOOTHER:
        from ..john_ehlers.super_smoother.params import default_params
        from ..john_ehlers.super_smoother.super_smoother import SuperSmoother
        return SuperSmoother.create(_apply(default_params(), params))

    if identifier == Identifier.CENTER_OF_GRAVITY_OSCILLATOR:
        from ..john_ehlers.center_of_gravity_oscillator.params import default_params
        from ..john_ehlers.center_of_gravity_oscillator.center_of_gravity_oscillator import CenterOfGravityOscillator
        if _is_empty(params):
            return CenterOfGravityOscillator.create_default()
        alias_map = {
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        normalized = {alias_map.get(key, key): item for key, item in params.items()}
        return CenterOfGravityOscillator.create(_apply(default_params(), normalized))

    if identifier == Identifier.CYBER_CYCLE:
        if _has_key(params, 'smoothing_factor'):
            from ..john_ehlers.cyber_cycle.params import default_smoothing_factor_params
            from ..john_ehlers.cyber_cycle.cyber_cycle import CyberCycle
            return CyberCycle.from_smoothing_factor(_apply(default_smoothing_factor_params(), params))
        from ..john_ehlers.cyber_cycle.params import default_length_params
        from ..john_ehlers.cyber_cycle.cyber_cycle import CyberCycle
        return CyberCycle.from_length(_apply(default_length_params(), params))

    if identifier == Identifier.INSTANTANEOUS_TREND_LINE:
        if _has_key(params, 'smoothing_factor'):
            from ..john_ehlers.instantaneous_trend_line.params import default_smoothing_factor_params
            from ..john_ehlers.instantaneous_trend_line.instantaneous_trend_line import InstantaneousTrendLine
            return InstantaneousTrendLine.from_smoothing_factor(_apply(default_smoothing_factor_params(), params))
        from ..john_ehlers.instantaneous_trend_line.params import default_length_params
        from ..john_ehlers.instantaneous_trend_line.instantaneous_trend_line import InstantaneousTrendLine
        return InstantaneousTrendLine.from_length(_apply(default_length_params(), params))

    if identifier == Identifier.ZERO_LAG_EXPONENTIAL_MOVING_AVERAGE:
        from ..john_ehlers.zero_lag_exponential_moving_average.params import default_params
        from ..john_ehlers.zero_lag_exponential_moving_average.zero_lag_exponential_moving_average import ZeroLagExponentialMovingAverage
        return ZeroLagExponentialMovingAverage.create(_apply(default_params(), params))

    if identifier == Identifier.ZERO_LAG_ERROR_CORRECTING_EXPONENTIAL_MOVING_AVERAGE:
        from ..john_ehlers.zero_lag_error_correcting_exponential_moving_average.params import (
            default_length_params,
            default_smoothing_factor_params,
        )
        from ..john_ehlers.zero_lag_error_correcting_exponential_moving_average.zero_lag_error_correcting_exponential_moving_average import ZeroLagErrorCorrectingExponentialMovingAverage
        if _is_empty(params):
            return ZeroLagErrorCorrectingExponentialMovingAverage.create_default()
        assert params is not None
        alias_map = {
            "smoothingFactor": "smoothing_factor",
            "gainLimit": "gain_limit",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        normalized = {alias_map.get(key, key): item for key, item in params.items()}
        allowed_keys = {
            "length",
            "smoothing_factor",
            "gain_limit",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        unknown_keys = set(normalized.keys()) - allowed_keys
        if unknown_keys:
            raise ValueError(
                f"invalid zero-lag error-correcting exponential moving average parameters: unsupported keys {sorted(unknown_keys)}"
            )
        if "length" in normalized and "smoothing_factor" in normalized:
            raise ValueError(
                "invalid zero-lag error-correcting exponential moving average parameters: length and smoothing_factor are mutually exclusive"
            )
        if "smoothing_factor" in normalized:
            return ZeroLagErrorCorrectingExponentialMovingAverage.from_smoothing_factor(
                _apply(default_smoothing_factor_params(), normalized)
            )
        return ZeroLagErrorCorrectingExponentialMovingAverage.from_length(
            _apply(default_length_params(), normalized)
        )

    if identifier == Identifier.ROOFING_FILTER:
        from ..john_ehlers.roofing_filter.params import default_params
        from ..john_ehlers.roofing_filter.roofing_filter import RoofingFilter
        return RoofingFilter.create(_apply(default_params(), params))

    if identifier == Identifier.MESA_ADAPTIVE_MOVING_AVERAGE:
        if _has_key(params, 'fast_limit_smoothing_factor') or _has_key(params, 'slow_limit_smoothing_factor'):
            from ..john_ehlers.mesa_adaptive_moving_average.params import MesaAdaptiveMovingAverageSmoothingFactorParams
            from ..john_ehlers.mesa_adaptive_moving_average.mesa_adaptive_moving_average import MesaAdaptiveMovingAverage
            p = MesaAdaptiveMovingAverageSmoothingFactorParams()
            return MesaAdaptiveMovingAverage.from_smoothing_factor(_apply(p, params))
        if _is_empty(params):
            from ..john_ehlers.mesa_adaptive_moving_average.mesa_adaptive_moving_average import MesaAdaptiveMovingAverage
            from ..john_ehlers.mesa_adaptive_moving_average.params import MesaAdaptiveMovingAverageLengthParams
            return MesaAdaptiveMovingAverage.from_length(MesaAdaptiveMovingAverageLengthParams())
        from ..john_ehlers.mesa_adaptive_moving_average.params import MesaAdaptiveMovingAverageLengthParams
        from ..john_ehlers.mesa_adaptive_moving_average.mesa_adaptive_moving_average import MesaAdaptiveMovingAverage
        return MesaAdaptiveMovingAverage.from_length(_apply(MesaAdaptiveMovingAverageLengthParams(), params))

    if identifier == Identifier.FRACTAL_ADAPTIVE_MOVING_AVERAGE:
        from ..john_ehlers.fractal_adaptive_moving_average.params import default_params
        from ..john_ehlers.fractal_adaptive_moving_average.fractal_adaptive_moving_average import FractalAdaptiveMovingAverage
        if _is_empty(params):
            return FractalAdaptiveMovingAverage.create_default()
        alias_map = {
            "slowestSmoothingFactor": "slowest_smoothing_factor",
            "coefficientMode": "coefficient_mode",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        normalized = {alias_map.get(key, key): item for key, item in params.items()}
        return FractalAdaptiveMovingAverage.create(_apply(default_params(), normalized))

    if identifier == Identifier.DOMINANT_CYCLE:
        from ..john_ehlers.dominant_cycle.dominant_cycle import DominantCycle
        if _is_empty(params):
            return DominantCycle.create_default()
        from ..john_ehlers.dominant_cycle.params import default_params
        return DominantCycle.create(_apply(default_params(), params))

    if identifier == Identifier.SINE_WAVE:
        from ..john_ehlers.sine_wave.sine_wave import SineWave
        if _is_empty(params):
            return SineWave.create_default()
        from ..john_ehlers.sine_wave.params import default_params
        return SineWave.create(_apply(default_params(), params))

    if identifier == Identifier.HILBERT_TRANSFORMER_INSTANTANEOUS_TREND_LINE:
        from ..john_ehlers.hilbert_transformer_instantaneous_trend_line.hilbert_transformer_instantaneous_trend_line import HilbertTransformerInstantaneousTrendLine
        if _is_empty(params):
            return HilbertTransformerInstantaneousTrendLine.create_default()
        from ..john_ehlers.hilbert_transformer_instantaneous_trend_line.params import default_params
        return HilbertTransformerInstantaneousTrendLine.create(_apply(default_params(), params))

    if identifier == Identifier.TREND_CYCLE_MODE:
        from ..john_ehlers.trend_cycle_mode.trend_cycle_mode import TrendCycleMode
        if _is_empty(params):
            return TrendCycleMode.create_default()
        from ..john_ehlers.trend_cycle_mode.params import default_params
        return TrendCycleMode.create(_apply(default_params(), params))

    if identifier == Identifier.CORONA_SPECTRUM:
        from ..john_ehlers.corona_spectrum.params import default_params
        from ..john_ehlers.corona_spectrum.corona_spectrum import CoronaSpectrum
        return CoronaSpectrum(_apply(default_params(), params))

    if identifier == Identifier.CORONA_SIGNAL_TO_NOISE_RATIO:
        from ..john_ehlers.corona_signal_to_noise_ratio.params import default_params
        from ..john_ehlers.corona_signal_to_noise_ratio.corona_signal_to_noise_ratio import CoronaSignalToNoiseRatio
        return CoronaSignalToNoiseRatio(_apply(default_params(), params))

    if identifier == Identifier.CORONA_SWING_POSITION:
        from ..john_ehlers.corona_swing_position.params import default_params
        from ..john_ehlers.corona_swing_position.corona_swing_position import CoronaSwingPosition
        return CoronaSwingPosition(_apply(default_params(), params))

    if identifier == Identifier.CORONA_TREND_VIGOR:
        from ..john_ehlers.corona_trend_vigor.params import default_params
        from ..john_ehlers.corona_trend_vigor.corona_trend_vigor import CoronaTrendVigor
        return CoronaTrendVigor(_apply(default_params(), params))

    if identifier == Identifier.AUTO_CORRELATION_INDICATOR:
        from ..john_ehlers.auto_correlation_indicator.params import default_params
        from ..john_ehlers.auto_correlation_indicator.auto_correlation_indicator import AutoCorrelationIndicator
        return AutoCorrelationIndicator(_apply(default_params(), params))

    if identifier == Identifier.AUTO_CORRELATION_PERIODOGRAM:
        from ..john_ehlers.auto_correlation_periodogram.params import default_params
        from ..john_ehlers.auto_correlation_periodogram.auto_correlation_periodogram import AutoCorrelationPeriodogram
        if _is_empty(params):
            return AutoCorrelationPeriodogram.create_default()
        assert params is not None
        alias_map = {
            "source": "source",
            "minPeriod": "min_period",
            "maxPeriod": "max_period",
            "averagingLength": "averaging_length",
            "enhanceResolution": "enhance_resolution",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "source",
            "min_period",
            "max_period",
            "averaging_length",
            "enhance_resolution",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid autocorrelation periodogram parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid autocorrelation periodogram parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid autocorrelation periodogram parameters: {key!r} cannot be None"
                )
            normalized[mapped] = item
        return AutoCorrelationPeriodogram.create(_apply(default_params(), normalized))

    if identifier == Identifier.COMB_BAND_PASS_SPECTRUM:
        from ..john_ehlers.comb_band_pass_spectrum.params import default_params
        from ..john_ehlers.comb_band_pass_spectrum.comb_band_pass_spectrum import CombBandPassSpectrum
        if _is_empty(params):
            return CombBandPassSpectrum.create_default()
        assert params is not None
        alias_map = {
            "minPeriod": "min_period",
            "maxPeriod": "max_period",
            "bandwidth": "bandwidth",
            "highpassPeriod": "highpass_period",
            "smoothingPeriod": "smoothing_period",
            "spectralDilationCompensation": "spectral_dilation_compensation",
            "enhanceResolution": "enhance_resolution",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "min_period",
            "max_period",
            "bandwidth",
            "highpass_period",
            "smoothing_period",
            "spectral_dilation_compensation",
            "enhance_resolution",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid comb band-pass spectrum parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid comb band-pass spectrum parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid comb band-pass spectrum parameters: {key!r} cannot be None"
                )
            normalized[mapped] = item
        return CombBandPassSpectrum.create(_apply(default_params(), normalized))

    if identifier == Identifier.DISCRETE_FOURIER_TRANSFORM_SPECTRUM:
        from ..john_ehlers.discrete_fourier_transform_spectrum.params import default_params
        from ..john_ehlers.discrete_fourier_transform_spectrum.discrete_fourier_transform_spectrum import DiscreteFourierTransformSpectrum
        if _is_empty(params):
            return DiscreteFourierTransformSpectrum.create_default()
        assert params is not None
        alias_map = {
            "minPeriod": "min_period",
            "maxPeriod": "max_period",
            "windowLength": "window_length",
            "highpassPeriod": "highpass_period",
            "smoothingPeriod": "smoothing_period",
            "spectralDilationCompensation": "spectral_dilation_compensation",
            "enhanceResolution": "enhance_resolution",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "min_period",
            "max_period",
            "window_length",
            "highpass_period",
            "smoothing_period",
            "spectral_dilation_compensation",
            "enhance_resolution",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid discrete Fourier transform spectrum parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid discrete Fourier transform spectrum parameters: duplicate key {key!r}"
                )
            normalized[mapped] = item
        return DiscreteFourierTransformSpectrum.create(_apply(default_params(), normalized))

    if identifier == Identifier.TRANSFORMED_DISCRETE_FOURIER_TRANSFORM_SPECTRUM:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.transformed_discrete_fourier_transform_spectrum.params import default_params
        from ..john_ehlers.transformed_discrete_fourier_transform_spectrum.transformed_discrete_fourier_transform_spectrum import TransformedDiscreteFourierTransformSpectrum
        if _is_empty(params):
            return TransformedDiscreteFourierTransformSpectrum.create_default()
        assert params is not None
        alias_map = {
            "minPeriod": "min_period",
            "maxPeriod": "max_period",
            "windowLength": "window_length",
            "highpassPeriod": "highpass_period",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "min_period",
            "max_period",
            "window_length",
            "highpass_period",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid transformed discrete Fourier transform spectrum parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid transformed discrete Fourier transform spectrum parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid transformed discrete Fourier transform spectrum parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return TransformedDiscreteFourierTransformSpectrum.create(_apply(default_params(), normalized))

    if identifier == Identifier.AUTO_CORRELATION_HEATMAP:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.auto_correlation_heatmap.auto_correlation_heatmap import AutoCorrelationHeatmap
        from ..john_ehlers.auto_correlation_heatmap.params import default_params
        if _is_empty(params):
            return AutoCorrelationHeatmap.create_default()
        assert params is not None
        alias_map = {
            "smoothingPeriod": "smoothing_period",
            "maxLag": "max_lag",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "length",
            "smoothing_period",
            "max_lag",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid autocorrelation heatmap parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid autocorrelation heatmap parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid autocorrelation heatmap parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return AutoCorrelationHeatmap.create(_apply(default_params(), normalized))

    if identifier == Identifier.ROOFED_AUTO_CORRELATION_HEATMAP:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.roofed_auto_correlation_heatmap.params import default_params
        from ..john_ehlers.roofed_auto_correlation_heatmap.roofed_auto_correlation_heatmap import (
            RoofedAutoCorrelationHeatmap,
        )
        if _is_empty(params):
            return RoofedAutoCorrelationHeatmap.create_default()
        assert params is not None
        alias_map = {
            "minLag": "min_lag",
            "maxLag": "max_lag",
            "averagingLength": "averaging_length",
            "highpassPeriod": "highpass_period",
            "smoothingPeriod": "smoothing_period",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "min_lag",
            "max_lag",
            "averaging_length",
            "highpass_period",
            "smoothing_period",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid roofed autocorrelation heatmap parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid roofed autocorrelation heatmap parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid roofed autocorrelation heatmap parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return RoofedAutoCorrelationHeatmap.create(_apply(default_params(), normalized))

    if identifier == Identifier.FILTER_BANK_SPECTRUM:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.filter_bank_spectrum.params import default_params
        from ..john_ehlers.filter_bank_spectrum.filter_bank_spectrum import (
            FilterBankSpectrum,
        )
        if _is_empty(params):
            return FilterBankSpectrum.create_default()
        assert params is not None
        alias_map = {
            "minPeriod": "min_period",
            "maxPeriod": "max_period",
            "centroidMinPeriod": "centroid_min_period",
            "highpassPeriod": "highpass_period",
            "medianLength": "median_length",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "min_period",
            "max_period",
            "centroid_min_period",
            "highpass_period",
            "median_length",
            "bandwidth",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid filter bank spectrum parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid filter bank spectrum parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid filter bank spectrum parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return FilterBankSpectrum.create(_apply(default_params(), normalized))

    if identifier == Identifier.GRIFFITHS_SPECTRUM:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.griffiths_spectrum.params import default_params
        from ..john_ehlers.griffiths_spectrum.griffiths_spectrum import (
            GriffithsSpectrum,
        )
        if _is_empty(params):
            return GriffithsSpectrum.create_default()
        assert params is not None
        alias_map = {
            "lowerBound": "lower_bound",
            "upperBound": "upper_bound",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "lower_bound",
            "upper_bound",
            "length",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid griffiths spectrum parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid griffiths spectrum parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid griffiths spectrum parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return GriffithsSpectrum.create(_apply(default_params(), normalized))

    if identifier == Identifier.GRIFFITHS_DOMINANT_CYCLE:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.griffiths_dominant_cycle.params import default_params
        from ..john_ehlers.griffiths_dominant_cycle.griffiths_dominant_cycle import (
            GriffithsDominantCycle,
        )
        if _is_empty(params):
            return GriffithsDominantCycle.create_default()
        assert params is not None
        alias_map = {
            "lowerBound": "lower_bound",
            "upperBound": "upper_bound",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "lower_bound",
            "upper_bound",
            "length",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid griffiths dominant cycle parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid griffiths dominant cycle parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid griffiths dominant cycle parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return GriffithsDominantCycle.create(_apply(default_params(), normalized))

    if identifier == Identifier.GRIFFITHS_PREDICTOR:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.griffiths_predictor.params import default_params
        from ..john_ehlers.griffiths_predictor.griffiths_predictor import (
            GriffithsPredictor,
        )
        if _is_empty(params):
            return GriffithsPredictor.create_default()
        assert params is not None
        alias_map = {
            "lowerBound": "lower_bound",
            "upperBound": "upper_bound",
            "barsForward": "bars_forward",
            "predictorMode": "predictor_mode",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "lower_bound",
            "upper_bound",
            "length",
            "bars_forward",
            "predictor_mode",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid griffiths predictor parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid griffiths predictor parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid griffiths predictor parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return GriffithsPredictor.create(_apply(default_params(), normalized))

    if identifier == Identifier.BAND_PASS_INDICATOR:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.band_pass_indicator.params import default_params
        from ..john_ehlers.band_pass_indicator.band_pass_indicator import (
            BandPassIndicator,
        )
        if _is_empty(params):
            return BandPassIndicator.create_default()
        assert params is not None
        alias_map = {
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "period",
            "bandwidth",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid band-pass indicator parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid band-pass indicator parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid band-pass indicator parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return BandPassIndicator.create(_apply(default_params(), normalized))

    if identifier == Identifier.DECYCLER:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.decycler.params import default_params
        from ..john_ehlers.decycler.decycler import Decycler
        if _is_empty(params):
            return Decycler.create_default()
        assert params is not None
        alias_map = {
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "cutoff",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid decycler parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid decycler parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid decycler parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return Decycler.create(_apply(default_params(), normalized))

    if identifier == Identifier.DECYCLER_OSCILLATOR:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.decycler_oscillator.params import default_params
        from ..john_ehlers.decycler_oscillator.decycler_oscillator import (
            DecyclerOscillator,
        )
        if _is_empty(params):
            return DecyclerOscillator.create_default()
        assert params is not None
        alias_map = {
            "highpassPeriod1": "highpass_period1",
            "highpassPeriod2": "highpass_period2",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "highpass_period1",
            "highpass_period2",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid decycler oscillator parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid decycler oscillator parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid decycler oscillator parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return DecyclerOscillator.create(_apply(default_params(), normalized))

    if identifier == Identifier.HURST_COEFFICIENT:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.hurst_coefficient.params import default_params
        from ..john_ehlers.hurst_coefficient.hurst_coefficient import (
            HurstCoefficient,
        )
        if _is_empty(params):
            return HurstCoefficient.create_default()
        assert params is not None
        alias_map = {
            "smoothingPeriod": "smoothing_period",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "length",
            "smoothing_period",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid hurst coefficient parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid hurst coefficient parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid hurst coefficient parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return HurstCoefficient.create(_apply(default_params(), normalized))

    if identifier == Identifier.EMPIRICAL_MODE_DECOMPOSITION:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.empirical_mode_decomposition.params import default_params
        from ..john_ehlers.empirical_mode_decomposition.empirical_mode_decomposition import (
            EmpiricalModeDecomposition,
        )
        if _is_empty(params):
            return EmpiricalModeDecomposition.create_default()
        assert params is not None
        alias_map = {
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "period",
            "delta",
            "fraction",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid empirical mode decomposition parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid empirical mode decomposition parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid empirical mode decomposition parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return EmpiricalModeDecomposition.create(_apply(default_params(), normalized))

    if identifier == Identifier.DEVIATION_SCALED_MOVING_AVERAGE:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.deviation_scaled_moving_average.params import default_params
        from ..john_ehlers.deviation_scaled_moving_average.deviation_scaled_moving_average import (
            DeviationScaledMovingAverage,
        )
        if _is_empty(params):
            return DeviationScaledMovingAverage.create_default()
        assert params is not None
        alias_map = {
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "period",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid deviation scaled moving average parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid deviation scaled moving average parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid deviation scaled moving average parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return DeviationScaledMovingAverage.create(_apply(default_params(), normalized))

    if identifier == Identifier.DEVIATION_SCALED_OSCILLATOR:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.deviation_scaled_oscillator.params import default_params
        from ..john_ehlers.deviation_scaled_oscillator.deviation_scaled_oscillator import (
            DeviationScaledOscillator,
        )
        if _is_empty(params):
            return DeviationScaledOscillator.create_default()
        assert params is not None
        alias_map = {
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "period",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid deviation scaled oscillator parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid deviation scaled oscillator parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid deviation scaled oscillator parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return DeviationScaledOscillator.create(_apply(default_params(), normalized))

    if identifier == Identifier.ULTIMATE_SMOOTHER:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.ultimate_smoother.params import default_params
        from ..john_ehlers.ultimate_smoother.ultimate_smoother import UltimateSmoother
        if _is_empty(params):
            return UltimateSmoother.create_default()
        assert params is not None
        alias_map = {
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "period",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid ultimate smoother parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid ultimate smoother parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid ultimate smoother parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return UltimateSmoother.create(_apply(default_params(), normalized))

    if identifier == Identifier.ULTIMATE_OSCILLATOR_EHLERS:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.ultimate_oscillator.params import default_params
        from ..john_ehlers.ultimate_oscillator.ultimate_oscillator import UltimateOscillator
        if _is_empty(params):
            return UltimateOscillator.create_default()
        assert params is not None
        alias_map = {
            "bandEdge": "band_edge",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "band_edge",
            "bandwidth",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid ultimate oscillator parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid ultimate oscillator parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid ultimate oscillator parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return UltimateOscillator.create(_apply(default_params(), normalized))

    if identifier == Identifier.ULTIMATE_BANDS:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.ultimate_bands.params import default_params
        from ..john_ehlers.ultimate_bands.ultimate_bands import UltimateBands
        if _is_empty(params):
            return UltimateBands.create_default()
        assert params is not None
        alias_map = {
            "numStandardDeviations": "num_standard_deviations",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "length",
            "num_standard_deviations",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid ultimate bands parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid ultimate bands parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid ultimate bands parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return UltimateBands.create(_apply(default_params(), normalized))

    if identifier == Identifier.ULTIMATE_CHANNEL:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.ultimate_channel.params import default_params
        from ..john_ehlers.ultimate_channel.ultimate_channel import UltimateChannel
        if _is_empty(params):
            return UltimateChannel.create_default()
        assert params is not None
        alias_map = {
            "strLength": "str_length",
            "numStrs": "num_strs",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "length",
            "str_length",
            "num_strs",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid ultimate channel parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid ultimate channel parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid ultimate channel parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return UltimateChannel.create(_apply(default_params(), normalized))

    if identifier == Identifier.ULTIMATE_STRENGTH_INDEX:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.ultimate_strength_index.params import default_params
        from ..john_ehlers.ultimate_strength_index.ultimate_strength_index import UltimateStrengthIndex
        if _is_empty(params):
            return UltimateStrengthIndex.create_default()
        assert params is not None
        alias_map = {
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "length",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid ultimate strength index parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid ultimate strength index parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid ultimate strength index parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return UltimateStrengthIndex.create(_apply(default_params(), normalized))

    if identifier == Identifier.UNIVERSAL_OSCILLATOR:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.universal_oscillator.params import default_params
        from ..john_ehlers.universal_oscillator.universal_oscillator import UniversalOscillator
        if _is_empty(params):
            return UniversalOscillator.create_default()
        assert params is not None
        alias_map = {
            "bandEdge": "band_edge",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "band_edge",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid universal oscillator parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid universal oscillator parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid universal oscillator parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return UniversalOscillator.create(_apply(default_params(), normalized))

    if identifier == Identifier.SYNTHETIC_OSCILLATOR:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.synthetic_oscillator.params import default_params
        from ..john_ehlers.synthetic_oscillator.synthetic_oscillator import SyntheticOscillator
        if _is_empty(params):
            return SyntheticOscillator.create_default()
        assert params is not None
        alias_map = {
            "lowerBound": "lower_bound",
            "upperBound": "upper_bound",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "lower_bound",
            "upper_bound",
            "length",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid synthetic oscillator parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid synthetic oscillator parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid synthetic oscillator parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return SyntheticOscillator.create(_apply(default_params(), normalized))

    if identifier == Identifier.ELEGANT_OSCILLATOR:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.elegant_oscillator.params import default_params
        from ..john_ehlers.elegant_oscillator.elegant_oscillator import ElegantOscillator
        if _is_empty(params):
            return ElegantOscillator.create_default()
        assert params is not None
        alias_map = {
            "bandEdge": "band_edge",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "band_edge",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid elegant oscillator parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid elegant oscillator parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid elegant oscillator parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return ElegantOscillator.create(_apply(default_params(), normalized))

    if identifier == Identifier.CYBERNETIC_OSCILLATOR:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.cybernetic_oscillator.params import default_params
        from ..john_ehlers.cybernetic_oscillator.cybernetic_oscillator import CyberneticOscillator
        if _is_empty(params):
            return CyberneticOscillator.create_default()
        assert params is not None
        alias_map = {
            "highpassLength": "highpass_length",
            "lowpassLength": "lowpass_length",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "highpass_length",
            "lowpass_length",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid cybernetic oscillator parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid cybernetic oscillator parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid cybernetic oscillator parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return CyberneticOscillator.create(_apply(default_params(), normalized))

    if identifier == Identifier.REFLEX:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.reflex.params import default_params
        from ..john_ehlers.reflex.reflex import Reflex
        if _is_empty(params):
            return Reflex.create_default()
        assert params is not None
        alias_map = {
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "length",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(f"invalid reflex parameters: unsupported key {key!r}")
            if mapped in normalized:
                raise ValueError(f"invalid reflex parameters: duplicate key {key!r}")
            if item is None:
                raise ValueError(f"invalid reflex parameters: {key!r} cannot be None")
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return Reflex.create(_apply(default_params(), normalized))

    if identifier == Identifier.TRENDFLEX:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.trendflex.params import default_params
        from ..john_ehlers.trendflex.trendflex import Trendflex
        if _is_empty(params):
            return Trendflex.create_default()
        assert params is not None
        alias_map = {
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "length",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(f"invalid trendflex parameters: unsupported key {key!r}")
            if mapped in normalized:
                raise ValueError(f"invalid trendflex parameters: duplicate key {key!r}")
            if item is None:
                raise ValueError(f"invalid trendflex parameters: {key!r} cannot be None")
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return Trendflex.create(_apply(default_params(), normalized))

    if identifier == Identifier.PROJECTED_MOVING_AVERAGE:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.projected_moving_average.params import default_params
        from ..john_ehlers.projected_moving_average.projected_moving_average import (
            ProjectedMovingAverage,
        )
        if _is_empty(params):
            return ProjectedMovingAverage.create_default()
        assert params is not None
        alias_map = {
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "length",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid projected moving average parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid projected moving average parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid projected moving average parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return ProjectedMovingAverage.create(_apply(default_params(), normalized))

    if identifier == Identifier.LAGUERRE_FILTER:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.laguerre_filter.params import default_params
        from ..john_ehlers.laguerre_filter.laguerre_filter import (
            LaguerreFilter,
        )
        if _is_empty(params):
            return LaguerreFilter.create_default()
        assert params is not None
        alias_map = {
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "length",
            "gamma",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid laguerre filter parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid laguerre filter parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid laguerre filter parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return LaguerreFilter.create(_apply(default_params(), normalized))

    if identifier == Identifier.LAGUERRE_OSCILLATOR:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.laguerre_oscillator.params import default_params
        from ..john_ehlers.laguerre_oscillator.laguerre_oscillator import (
            LaguerreOscillator,
        )
        if _is_empty(params):
            return LaguerreOscillator.create_default()
        assert params is not None
        alias_map = {
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "length",
            "gamma",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid laguerre oscillator parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid laguerre oscillator parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid laguerre oscillator parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return LaguerreOscillator.create(_apply(default_params(), normalized))

    if identifier == Identifier.MOVING_AVERAGE_DIFFERENCE:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.moving_average_difference.params import default_params
        from ..john_ehlers.moving_average_difference.moving_average_difference import (
            MovingAverageDifference,
        )
        if _is_empty(params):
            return MovingAverageDifference.create_default()
        assert params is not None
        alias_map = {
            "shortLength": "short_length",
            "longLength": "long_length",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "short_length",
            "long_length",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid moving average difference parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid moving average difference parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid moving average difference parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return MovingAverageDifference.create(_apply(default_params(), normalized))

    if identifier == Identifier.MOVING_AVERAGE_DIFFERENCE_HANN:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.moving_average_difference_hann.params import default_params
        from ..john_ehlers.moving_average_difference_hann.moving_average_difference_hann import (
            MovingAverageDifferenceHann,
        )
        if _is_empty(params):
            return MovingAverageDifferenceHann.create_default()
        assert params is not None
        alias_map = {
            "shortLength": "short_length",
            "dominantCycle": "dominant_cycle",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "short_length",
            "dominant_cycle",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid moving average difference hann parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid moving average difference hann parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid moving average difference hann parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return MovingAverageDifferenceHann.create(_apply(default_params(), normalized))

    if identifier == Identifier.AUTO_CORRELATION_REVERSALS:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.auto_correlation_reversals.params import default_params
        from ..john_ehlers.auto_correlation_reversals.auto_correlation_reversals import (
            AutoCorrelationReversals,
        )
        if _is_empty(params):
            return AutoCorrelationReversals.create_default()
        assert params is not None
        alias_map = {
            "minLag": "min_lag",
            "maxLag": "max_lag",
            "averagingLength": "averaging_length",
            "highpassPeriod": "highpass_period",
            "smoothingPeriod": "smoothing_period",
            "signChangeThreshold": "sign_change_threshold",
            "source": "source",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "min_lag",
            "max_lag",
            "averaging_length",
            "highpass_period",
            "smoothing_period",
            "sign_change_threshold",
            "source",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid autocorrelation reversals parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid autocorrelation reversals parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid autocorrelation reversals parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return AutoCorrelationReversals.create(_apply(default_params(), normalized))

    if identifier == Identifier.CORRELATION_ANGLE:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.correlation_angle.correlation_angle import CorrelationAngle
        from ..john_ehlers.correlation_angle.params import default_params

        if _is_empty(params):
            return CorrelationAngle.create_default()
        assert params is not None
        alias_map = {
            "period": "period",
            "inputPeriod": "input_period",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "period",
            "input_period",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid correlation angle parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid correlation angle parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid correlation angle parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return CorrelationAngle.create(_apply(default_params(), normalized))

    if identifier == Identifier.CORRELATION_TREND:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.correlation_trend.correlation_trend import CorrelationTrend
        from ..john_ehlers.correlation_trend.params import default_params

        if _is_empty(params):
            return CorrelationTrend.create_default()
        assert params is not None
        alias_map = {
            "length": "length",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "length",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid correlation trend parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid correlation trend parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid correlation trend parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return CorrelationTrend.create(_apply(default_params(), normalized))

    if identifier == Identifier.VOSS_PREDICTIVE_FILTER:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.voss_predictive_filter.params import default_params
        from ..john_ehlers.voss_predictive_filter.voss_predictive_filter import (
            VossPredictiveFilter,
        )

        if _is_empty(params):
            return VossPredictiveFilter.create_default()
        assert params is not None
        alias_map = {
            "period": "period",
            "predict": "predict",
            "bandwidth": "bandwidth",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "period",
            "predict",
            "bandwidth",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid voss predictive filter parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid voss predictive filter parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid voss predictive filter parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return VossPredictiveFilter.create(_apply(default_params(), normalized))

    if identifier == Identifier.RECURSIVE_MEDIAN_FILTER:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.recursive_median_filter.params import default_params
        from ..john_ehlers.recursive_median_filter.recursive_median_filter import (
            RecursiveMedianFilter,
        )

        if _is_empty(params):
            return RecursiveMedianFilter.create_default()
        assert params is not None
        alias_map = {
            "lowpassPeriod": "lowpass_period",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "lowpass_period",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid recursive median filter parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid recursive median filter parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid recursive median filter parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return RecursiveMedianFilter.create(_apply(default_params(), normalized))

    if identifier == Identifier.MEDIAN_AVERAGE_ADAPTIVE_FILTER:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.median_average_adaptive_filter.median_average_adaptive_filter import (
            MedianAverageAdaptiveFilter,
        )
        from ..john_ehlers.median_average_adaptive_filter.params import default_params

        if _is_empty(params):
            return MedianAverageAdaptiveFilter.create_default()
        assert params is not None
        alias_map = {
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "threshold",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid median-average adaptive filter parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid median-average adaptive filter parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid median-average adaptive filter parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return MedianAverageAdaptiveFilter.create(_apply(default_params(), normalized))

    if identifier == Identifier.AUTO_TUNE_FILTER:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.autotune_filter.autotune_filter import AutoTuneFilter
        from ..john_ehlers.autotune_filter.params import default_params

        if _is_empty(params):
            return AutoTuneFilter.create_default()
        assert params is not None
        alias_map = {
            "window": "window",
            "bandwidth": "bandwidth",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "window",
            "bandwidth",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid autotune filter parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid autotune filter parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid autotune filter parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return AutoTuneFilter.create(_apply(default_params(), normalized))

    if identifier == Identifier.ONE_EURO_FILTER:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.one_euro_filter.one_euro_filter import OneEuroFilter
        from ..john_ehlers.one_euro_filter.params import default_params

        if _is_empty(params):
            return OneEuroFilter.create_default()
        assert params is not None
        alias_map = {
            "periodMin": "period_min",
            "beta": "beta",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "period_min",
            "beta",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid one euro filter parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid one euro filter parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid one euro filter parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return OneEuroFilter.create(_apply(default_params(), normalized))

    if identifier == Identifier.SUPER_PASSBAND_FILTER:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.super_passband_filter.params import default_params
        from ..john_ehlers.super_passband_filter.super_passband_filter import (
            SuperPassbandFilter,
        )

        if _is_empty(params):
            return SuperPassbandFilter.create_default()
        assert params is not None
        alias_map = {
            "period1": "period1",
            "period2": "period2",
            "rmsWindow": "rms_window",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "period1",
            "period2",
            "rms_window",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid super passband filter parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid super passband filter parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid super passband filter parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return SuperPassbandFilter.create(_apply(default_params(), normalized))

    if identifier == Identifier.TRUNCATED_BANDPASS_FILTER:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.truncated_bandpass_filter.params import default_params
        from ..john_ehlers.truncated_bandpass_filter.truncated_bandpass_filter import (
            TruncatedBandpassFilter,
        )

        if _is_empty(params):
            return TruncatedBandpassFilter.create_default()
        assert params is not None
        alias_map = {
            "period": "period",
            "bandwidth": "bandwidth",
            "length": "length",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "period",
            "bandwidth",
            "length",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid truncated bandpass filter parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid truncated bandpass filter parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid truncated bandpass filter parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return TruncatedBandpassFilter.create(_apply(default_params(), normalized))

    if identifier == Identifier.JACK_AND_JILL:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.jack_and_jill.jack_and_jill import JackAndJill
        from ..john_ehlers.jack_and_jill.params import default_params

        if _is_empty(params):
            return JackAndJill.create_default()
        assert params is not None
        alias_map = {
            "period0": "period0",
            "rmsLength": "rms_length",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "period0",
            "rms_length",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid jack and jill parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid jack and jill parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid jack and jill parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return JackAndJill.create(_apply(default_params(), normalized))

    if identifier == Identifier.QUOTIENT_TRANSFORM:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.quotient_transform.params import default_params
        from ..john_ehlers.quotient_transform.quotient_transform import (
            QuotientTransform,
        )

        if _is_empty(params):
            return QuotientTransform.create_default()
        assert params is not None
        alias_map = {
            "lowpassPeriod": "lowpass_period",
            "k": "k",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "lowpass_period",
            "k",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid quotient transform parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid quotient transform parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid quotient transform parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return QuotientTransform.create(_apply(default_params(), normalized))

    if identifier == Identifier.FOURIER_SERIES_ANALYSIS:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.fourier_series_analysis.params import default_params
        from ..john_ehlers.fourier_series_analysis.fourier_series_analysis import (
            FourierSeriesAnalysis,
        )
        if _is_empty(params):
            return FourierSeriesAnalysis.create_default()
        assert params is not None
        alias_map = {
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "fundamental",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid fourier series analysis parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid fourier series analysis parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid fourier series analysis parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return FourierSeriesAnalysis.create(_apply(default_params(), normalized))

    if identifier == Identifier.AM_DETECTOR:
        from ..john_ehlers.am_detector import AmDetector, default_params
        aliases = {"envelopeLength": "envelope_length", "averageLength": "average_length", "inputMode": "input_mode"}
        normalized = {aliases.get(key, key): value for key, value in (params or {}).items()}
        allowed = {"envelope_length", "average_length", "input_mode"}
        if any(key not in allowed for key in normalized):
            raise ValueError("unsupported AM Detector parameter")
        return AmDetector(_apply(default_params(), normalized))

    if identifier == Identifier.FM_DEMODULATOR:
        from ..john_ehlers.fm_demodulator import FmDemodulator, default_params
        aliases = {"inputMode": "input_mode"}
        normalized = {aliases.get(key, key): value for key, value in (params or {}).items()}
        if any(key not in {"period", "input_mode"} for key in normalized):
            raise ValueError("unsupported FM Demodulator parameter")
        return FmDemodulator(_apply(default_params(), normalized))

    if identifier == Identifier.REVERSION_INDEX:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.reversion_index.params import default_params
        from ..john_ehlers.reversion_index.reversion_index import ReversionIndex

        if _is_empty(params):
            return ReversionIndex.create_default()
        assert params is not None
        alias_map = {
            "length": "length",
            "smoothPeriod": "smooth_period",
            "triggerPeriod": "trigger_period",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed_keys = {
            "length",
            "smooth_period",
            "trigger_period",
            "bar_component",
            "quote_component",
            "trade_component",
        }
        normalized: dict[str, Any] = {}
        for key, item in params.items():
            mapped = alias_map.get(key, key)
            if mapped not in allowed_keys:
                raise ValueError(
                    f"invalid reversion index parameters: unsupported key {key!r}"
                )
            if mapped in normalized:
                raise ValueError(
                    f"invalid reversion index parameters: duplicate key {key!r}"
                )
            if item is None:
                raise ValueError(
                    f"invalid reversion index parameters: {key!r} cannot be None"
                )
            if mapped == "bar_component" and isinstance(item, int) and not isinstance(item, bool):
                item = BarComponent(item)
            elif mapped == "quote_component" and isinstance(item, int) and not isinstance(item, bool):
                item = QuoteComponent(item)
            elif mapped == "trade_component" and isinstance(item, int) and not isinstance(item, bool):
                item = TradeComponent(item)
            normalized[mapped] = item
        return ReversionIndex.create(_apply(default_params(), normalized))

    if identifier == Identifier.RELATIVE_VIGOR_INDEX:
        from ..john_ehlers.relative_vigor_index import RelativeVigorIndex, default_params

        normalized = {}
        for key, item in (params or {}).items():
            name = 'trigger_mode' if key == 'triggerMode' else key
            if name not in {'length', 'trigger_mode'} or name in normalized:
                raise ValueError(f'invalid Relative Vigor Index parameter: {key!r}')
            normalized[name] = item
        return RelativeVigorIndex(_apply(default_params(), normalized))

    if identifier == Identifier.CONTINUATION_INDEX:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.continuation_index import ContinuationIndex, default_params

        aliases = {
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        components = {
            "bar_component": BarComponent,
            "quote_component": QuoteComponent,
            "trade_component": TradeComponent,
        }
        normalized = {}
        for key, item in (params or {}).items():
            name = aliases.get(key, key)
            if (name not in {"gamma", "order", "length"} and name not in components
                    or name in normalized or item is None):
                raise ValueError(f"invalid Continuation Index parameter: {key!r}")
            if name in components and isinstance(item, int) and not isinstance(item, bool):
                item = components[name](item)
            normalized[name] = item
        return ContinuationIndex(_apply(default_params(), normalized))

    if identifier == Identifier.EVEN_BETTER_SINEWAVE:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.even_better_sinewave import EvenBetterSinewave, default_params

        aliases = {
            "smoothingPeriod": "smoothing_period",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        components = {
            "bar_component": BarComponent,
            "quote_component": QuoteComponent,
            "trade_component": TradeComponent,
        }
        normalized = {}
        for key, item in (params or {}).items():
            name = aliases.get(key, key)
            if name in normalized or item is None or isinstance(item, bool):
                raise ValueError(f"invalid Even Better Sinewave parameter: {key!r}")
            if name in components:
                item = components[name](item)
            elif name not in {"duration", "smoothing_period"} or not isinstance(item, (int, float)):
                raise ValueError(f"invalid Even Better Sinewave parameter: {key!r}")
            normalized[name] = item
        return EvenBetterSinewave(_apply(default_params(), normalized))

    if identifier == Identifier.HILBERT_TRANSFORMER_INDICATOR:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.hilbert_transformer_indicator import (
            HilbertTransformerIndicator, HilbertTransformerIndicatorParams,
        )

        aliases = {
            "highpassPeriod": "highpass_period",
            "smoothingPeriod": "smoothing_period",
            "quadraturePeriod": "quadrature_period",
            "smoothImaginary": "smooth_imaginary",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        components = {
            "bar_component": BarComponent,
            "quote_component": QuoteComponent,
            "trade_component": TradeComponent,
        }
        normalized = {}
        for key, value in (params or {}).items():
            name = aliases.get(key, key)
            message = f"invalid Hilbert Transformer Indicator parameter: {key!r}"
            if name in normalized:
                raise ValueError(message)
            if name in components:
                if not isinstance(value, int) or isinstance(value, bool):
                    raise ValueError(message)
                value = components[name](value)
            elif name == "smooth_imaginary":
                if not isinstance(value, bool):
                    raise ValueError(message)
            elif (name not in {"highpass_period", "smoothing_period", "quadrature_period"}
                  or not isinstance(value, (int, float)) or isinstance(value, bool)):
                raise ValueError(message)
            normalized[name] = value
        return HilbertTransformerIndicator(HilbertTransformerIndicatorParams(**normalized))

    if identifier == Identifier.MESA_STOCHASTIC:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.mesa_stochastic import MesaStochastic, MesaStochasticParams

        aliases = {
            "shortestCyclePeriod": "shortest_cycle_period",
            "longestCyclePeriod": "longest_cycle_period",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        components = {
            "bar_component": BarComponent,
            "quote_component": QuoteComponent,
            "trade_component": TradeComponent,
        }
        normalized = {}
        for key, value in (params or {}).items():
            name = aliases.get(key, key)
            if name in normalized:
                raise ValueError(f"duplicate MESA Stochastic parameter: {key!r}")
            if name in components:
                if not isinstance(value, int) or isinstance(value, bool):
                    raise ValueError(f"invalid MESA Stochastic component: {key!r}")
                value = components[name](value)
            elif name not in {"length", "shortest_cycle_period", "longest_cycle_period"}:
                raise ValueError(f"unknown MESA Stochastic parameter: {key!r}")
            normalized[name] = value
        return MesaStochastic(MesaStochasticParams(**normalized))

    if identifier == Identifier.SWISS_ARMY_KNIFE:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.swiss_army_knife import SwissArmyKnife, SwissArmyKnifeParams

        aliases = {
            "filterType": "filter_type",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        components = {
            "bar_component": BarComponent,
            "quote_component": QuoteComponent,
            "trade_component": TradeComponent,
        }
        normalized = {}
        for key, value in (params or {}).items():
            name = aliases.get(key, key)
            if name in normalized:
                raise ValueError(f"duplicate Swiss Army Knife parameter: {key!r}")
            if name in components:
                if not isinstance(value, int) or isinstance(value, bool):
                    raise ValueError(f"invalid Swiss Army Knife component: {key!r}")
                value = components[name](value)
            elif name not in {"filter_type", "n", "period", "delta"}:
                raise ValueError(f"unknown Swiss Army Knife parameter: {key!r}")
            normalized[name] = value
        return SwissArmyKnife(SwissArmyKnifeParams(**normalized))

    if identifier == Identifier.FISHER_ADAPTIVE_RELATIVE_STRENGTH_INDEX:
        from ..john_ehlers.fisher_adaptive_relative_strength_index import (
            FisherAdaptiveRelativeStrengthIndex, FisherAdaptiveRelativeStrengthIndexParams,
        )

        aliases = {
            "minPeriod": "min_period", "maxPeriod": "max_period",
            "averagingLength": "averaging_length", "highpassPeriod": "highpass_period",
            "smoothingPeriod": "smoothing_period", "barComponent": "bar_component",
            "quoteComponent": "quote_component", "tradeComponent": "trade_component",
        }
        names = {field.name for field in dataclass_fields(FisherAdaptiveRelativeStrengthIndexParams)}
        normalized = {}
        for key, value in (params or {}).items():
            name = aliases.get(key, key)
            if name not in names or name in normalized:
                raise ValueError(f"unknown or duplicate FARSI parameter: {key!r}")
            if name.endswith("_component") and (not isinstance(value, int) or isinstance(value, bool)):
                raise ValueError(f"invalid FARSI component: {key!r}")
            normalized[name] = value
        return FisherAdaptiveRelativeStrengthIndex(FisherAdaptiveRelativeStrengthIndexParams(**normalized))

    if identifier == Identifier.FISHER_DEVIATION_SCALED_OSCILLATOR:
        from ...entities.bar_component import BarComponent
        from ...entities.quote_component import QuoteComponent
        from ...entities.trade_component import TradeComponent
        from ..john_ehlers.fisher_deviation_scaled_oscillator import (
            FisherDeviationScaledOscillator,
            FisherDeviationScaledOscillatorParams,
        )

        aliases = {
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        components = {
            "bar_component": BarComponent,
            "quote_component": QuoteComponent,
            "trade_component": TradeComponent,
        }
        normalized: dict[str, Any] = {}
        for key, value in (params or {}).items():
            name = aliases.get(key, key)
            if (name != "period" and name not in components) or name in normalized:
                raise ValueError(f"unknown or duplicate FDSO parameter: {key!r}")
            if value is None:
                raise ValueError(f"FDSO parameter {key!r} cannot be None")
            component = components.get(name)
            if component is not None and isinstance(value, int) and not isinstance(value, bool):
                value = component(value)
            normalized[name] = value
        return FisherDeviationScaledOscillator.create(FisherDeviationScaledOscillatorParams(**normalized))

    if identifier == Identifier.INVERSE_FISHER_ADAPTIVE_STOCHASTIC:
        from ..john_ehlers.inverse_fisher_adaptive_stochastic import (
            InverseFisherAdaptiveStochastic, InverseFisherAdaptiveStochasticParams,
        )

        aliases = {
            "minPeriod": "min_period", "maxPeriod": "max_period",
            "averagingLength": "averaging_length", "highpassPeriod": "highpass_period",
            "smoothingPeriod": "smoothing_period", "barComponent": "bar_component",
            "quoteComponent": "quote_component", "tradeComponent": "trade_component",
        }
        names = {field.name for field in dataclass_fields(InverseFisherAdaptiveStochasticParams)}
        normalized = {}
        for key, value in (params or {}).items():
            name = aliases.get(key, key)
            if name not in names or name in normalized:
                raise ValueError(f"unknown or duplicate IFAST parameter: {key!r}")
            if name.endswith("_component") and (not isinstance(value, int) or isinstance(value, bool)):
                raise ValueError(f"invalid IFAST component: {key!r}")
            normalized[name] = value
        return InverseFisherAdaptiveStochastic(InverseFisherAdaptiveStochasticParams(**normalized))

    if identifier == Identifier.INVERSE_FISHER_CYBER_CYCLE:
        from ..john_ehlers.inverse_fisher_cyber_cycle import (
            InverseFisherCyberCycle, InverseFisherCyberCycleParams,
        )

        aliases = {
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        names = {field.name for field in dataclass_fields(InverseFisherCyberCycleParams)}
        normalized = {}
        for key, value in (params or {}).items():
            name = aliases.get(key, key)
            if name not in names or name in normalized:
                raise ValueError(f"unknown or duplicate IFCC parameter: {key!r}")
            if name.endswith("_component") and (not isinstance(value, int) or isinstance(value, bool)):
                raise ValueError(f"invalid IFCC component: {key!r}")
            normalized[name] = value
        return InverseFisherCyberCycle(InverseFisherCyberCycleParams(**normalized))

    if identifier == Identifier.DIRECTIONAL_MOVEMENT_HANN:
        from ..john_ehlers.directional_movement_hann import (
            DirectionalMovementHann, DirectionalMovementHannParams,
        )

        options = params if params is not None else {}
        if not isinstance(options, dict) or options.keys() - {'length'}:
            raise ValueError('DMH parameters must be an object with an optional length')
        return DirectionalMovementHann(DirectionalMovementHannParams(**options))

    if identifier == Identifier.RSI_HANN:
        from ..john_ehlers.rsi_hann import RsiHann, RsiHannParams

        if params is None:
            return RsiHann()
        if not isinstance(params, dict):
            raise ValueError("RSIH parameters must be an object")
        aliases = {
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        allowed = {"length", *aliases.values()}
        options: dict[str, Any] = {}
        for key, value in params.items():
            name = aliases.get(key, key)
            if name not in allowed or name in options or value is None:
                raise ValueError(f"invalid RSIH parameter: {key!r}")
            options[name] = value
        return RsiHann(RsiHannParams(**options))

    if identifier == Identifier.RSI_NET:
        from ..john_ehlers.rsi_net import RsiNet, RsiNetParams

        if params is None:
            return RsiNet()
        if not isinstance(params, dict):
            raise ValueError("RSIN parameters must be an object")
        aliases = {
            "rsiLength": "rsi_length",
            "netLength": "net_length",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        options: dict[str, Any] = {}
        for key, value in params.items():
            name = aliases.get(key, key)
            if name not in aliases.values() or name in options or value is None:
                raise ValueError(f"invalid RSIN parameter: {key!r}")
            options[name] = value
        return RsiNet(RsiNetParams(**options))

    if identifier == Identifier.ROCKET_RSI:
        from ..john_ehlers.rocket_rsi import RocketRsi, RocketRsiParams

        if params is None:
            return RocketRsi()
        if not isinstance(params, dict):
            raise ValueError("RORSI parameters must be an object")
        aliases = {
            "smoothLength": "smooth_length",
            "rsiLength": "rsi_length",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        options: dict[str, Any] = {}
        for key, value in params.items():
            name = aliases.get(key, key)
            if name not in aliases.values() or name in options or value is None:
                raise ValueError(f"invalid RORSI parameter: {key!r}")
            options[name] = value
        return RocketRsi(RocketRsiParams(**options))

    if identifier == Identifier.MY_RSI:
        from ..john_ehlers.my_rsi import MyRsi, MyRsiParams

        if params is None:
            return MyRsi()
        if not isinstance(params, dict):
            raise ValueError("MYRSI parameters must be an object")
        aliases = {
            "smoothLength": "smooth_length",
            "rsiLength": "rsi_length",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        options: dict[str, Any] = {}
        for key, value in params.items():
            name = aliases.get(key, key)
            if name not in aliases.values() or name in options or value is None:
                raise ValueError(f"invalid MYRSI parameter: {key!r}")
            options[name] = value
        return MyRsi(MyRsiParams(**options))

    if identifier == Identifier.MODIFIED_RELATIVE_STRENGTH_INDEX:
        from ..john_ehlers.modified_relative_strength_index import (
            ModifiedRelativeStrengthIndex, ModifiedRelativeStrengthIndexParams,
        )

        if params is None:
            return ModifiedRelativeStrengthIndex()
        if not isinstance(params, dict):
            raise ValueError("MODRSI parameters must be an object")
        aliases = {
            "length": "length",
            "highpassPeriod": "highpass_period",
            "smoothingPeriod": "smoothing_period",
            "barComponent": "bar_component",
            "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        options: dict[str, Any] = {}
        for key, value in params.items():
            name = aliases.get(key, key)
            if name not in aliases.values() or name in options or value is None:
                raise ValueError(f"invalid MODRSI parameter: {key!r}")
            options[name] = value
        return ModifiedRelativeStrengthIndex(ModifiedRelativeStrengthIndexParams(**options))

    if identifier == Identifier.ADAPTIVE_RELATIVE_STRENGTH_INDEX:
        from ..john_ehlers.adaptive_relative_strength_index import (
            AdaptiveRelativeStrengthIndex, AdaptiveRelativeStrengthIndexParams,
        )

        if params is None:
            return AdaptiveRelativeStrengthIndex()
        if not isinstance(params, dict):
            raise ValueError("ADARSI parameters must be an object")
        aliases = {
            "minPeriod": "min_period", "maxPeriod": "max_period",
            "averagingLength": "averaging_length", "highpassPeriod": "highpass_period",
            "smoothingPeriod": "smoothing_period", "barComponent": "bar_component",
            "quoteComponent": "quote_component", "tradeComponent": "trade_component",
        }
        names = {field.name for field in dataclass_fields(AdaptiveRelativeStrengthIndexParams)}
        normalized = {}
        for key, value in params.items():
            name = aliases.get(key, key)
            if name not in names or name in normalized:
                raise ValueError(f"unknown or duplicate ADARSI parameter: {key!r}")
            if name.endswith("_component") and (not isinstance(value, int) or isinstance(value, bool)):
                raise ValueError(f"invalid ADARSI component: {key!r}")
            normalized[name] = value
        return AdaptiveRelativeStrengthIndex(AdaptiveRelativeStrengthIndexParams(**normalized))

    if identifier == Identifier.ADAPTIVE_SUPER_SMOOTHER:
        from ..john_ehlers.adaptive_super_smoother import (
            AdaptiveSuperSmoother, AdaptiveSuperSmootherParams,
        )

        if params is None:
            return AdaptiveSuperSmoother()
        if not isinstance(params, dict):
            raise ValueError("ADASUS parameters must be an object")
        aliases = {
            "rmsLength": "rms_length", "barComponent": "bar_component",
            "quoteComponent": "quote_component", "tradeComponent": "trade_component",
        }
        names = {field.name for field in dataclass_fields(AdaptiveSuperSmootherParams)}
        normalized = {}
        for key, value in params.items():
            name = aliases.get(key, key)
            if name not in names or name in normalized:
                raise ValueError(f"unknown or duplicate ADASUS parameter: {key!r}")
            if name.endswith("_component") and (not isinstance(value, int) or isinstance(value, bool)):
                raise ValueError(f"invalid ADASUS component: {key!r}")
            normalized[name] = value
        return AdaptiveSuperSmoother(AdaptiveSuperSmootherParams(**normalized))

    if identifier == Identifier.ADAPTIVE_STOCHASTIC:
        from ..john_ehlers.adaptive_stochastic import (
            AdaptiveStochastic, AdaptiveStochasticParams,
        )

        if params is None:
            return AdaptiveStochastic()
        if not isinstance(params, dict):
            raise ValueError("ADASTO parameters must be an object")
        aliases = {
            "minPeriod": "min_period", "maxPeriod": "max_period",
            "averagingLength": "averaging_length", "highpassPeriod": "highpass_period",
            "smoothingPeriod": "smoothing_period", "barComponent": "bar_component",
            "quoteComponent": "quote_component", "tradeComponent": "trade_component",
        }
        names = {field.name for field in dataclass_fields(AdaptiveStochasticParams)}
        normalized = {}
        for key, value in params.items():
            name = aliases.get(key, key)
            if name not in names or name in normalized:
                raise ValueError(f"unknown or duplicate ADASTO parameter: {key!r}")
            if name.endswith("_component") and (not isinstance(value, int) or isinstance(value, bool)):
                raise ValueError(f"invalid ADASTO component: {key!r}")
            normalized[name] = value
        return AdaptiveStochastic(AdaptiveStochasticParams(**normalized))

    if identifier == Identifier.ADAPTIVE_BAND_PASS_INDICATOR:
        from ..john_ehlers.adaptive_band_pass_indicator import (
            AdaptiveBandPassIndicator, AdaptiveBandPassIndicatorParams,
        )

        if params is None:
            return AdaptiveBandPassIndicator()
        if not isinstance(params, dict):
            raise ValueError("ADABPI parameters must be an object")
        aliases = {
            "minPeriod": "min_period", "maxPeriod": "max_period",
            "averagingLength": "averaging_length", "highpassPeriod": "highpass_period",
            "smoothingPeriod": "smoothing_period", "barComponent": "bar_component",
            "quoteComponent": "quote_component", "tradeComponent": "trade_component",
        }
        names = {field.name for field in dataclass_fields(AdaptiveBandPassIndicatorParams)}
        normalized = {}
        for key, value in params.items():
            name = aliases.get(key, key)
            if name not in names or name in normalized:
                raise ValueError(f"unknown or duplicate ADABPI parameter: {key!r}")
            if name.endswith("_component") and (not isinstance(value, int) or isinstance(value, bool)):
                raise ValueError(f"invalid ADABPI component: {key!r}")
            normalized[name] = value
        return AdaptiveBandPassIndicator(AdaptiveBandPassIndicatorParams(**normalized))

    if identifier == Identifier.ADAPTIVE_COMMODITY_CHANNEL_INDEX:
        from ..john_ehlers.adaptive_commodity_channel_index import (
            AdaptiveCommodityChannelIndex, AdaptiveCommodityChannelIndexParams,
        )

        if params is None:
            return AdaptiveCommodityChannelIndex()
        if not isinstance(params, dict):
            raise ValueError("ADACCI parameters must be an object")
        aliases = {
            "minPeriod": "min_period", "maxPeriod": "max_period",
            "averagingLength": "averaging_length", "highpassPeriod": "highpass_period",
            "smoothingPeriod": "smoothing_period", "barComponent": "bar_component",
            "quoteComponent": "quote_component", "tradeComponent": "trade_component",
        }
        names = {field.name for field in dataclass_fields(AdaptiveCommodityChannelIndexParams)}
        normalized = {}
        for key, value in params.items():
            name = aliases.get(key, key)
            if name not in names or name in normalized:
                raise ValueError(f"unknown or duplicate ADACCI parameter: {key!r}")
            if name.endswith("_component") and (not isinstance(value, int) or isinstance(value, bool)):
                raise ValueError(f"invalid ADACCI component: {key!r}")
            normalized[name] = value
        return AdaptiveCommodityChannelIndex(AdaptiveCommodityChannelIndexParams(**normalized))

    if identifier == Identifier.SWAMI_COMMODITY_CHANNEL_INDEX:
        from ..john_ehlers.swami_commodity_channel_index import (
            SwamiCommodityChannelIndex, SwamiCommodityChannelIndexParams,
        )

        if params is None:
            return SwamiCommodityChannelIndex()
        if not isinstance(params, dict):
            raise ValueError("SWACCI parameters must be an object")
        aliases = {"minPeriod": "min_period", "maxPeriod": "max_period"}
        names = {field.name for field in dataclass_fields(SwamiCommodityChannelIndexParams)}
        normalized = {}
        for key, value in params.items():
            name = aliases.get(key, key)
            if name not in names or name in normalized:
                raise ValueError(f"unknown or duplicate SWACCI parameter: {key!r}")
            normalized[name] = value
        return SwamiCommodityChannelIndex(SwamiCommodityChannelIndexParams(**normalized))

    if identifier == Identifier.SWAMI_RELATIVE_STRENGTH_INDEX:
        from ..john_ehlers.swami_relative_strength_index import (
            SwamiRelativeStrengthIndex, SwamiRelativeStrengthIndexParams,
        )

        if params is None:
            return SwamiRelativeStrengthIndex()
        if not isinstance(params, dict):
            raise ValueError("SWARSI parameters must be an object")
        aliases = {
            "minPeriod": "min_period", "maxPeriod": "max_period",
            "shortestCyclePeriod": "shortest_cycle_period", "longestCyclePeriod": "longest_cycle_period",
            "barComponent": "bar_component", "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        names = {field.name for field in dataclass_fields(SwamiRelativeStrengthIndexParams)}
        normalized = {}
        for key, value in params.items():
            name = aliases.get(key, key)
            if name not in names or name in normalized:
                raise ValueError(f"unknown or duplicate SWARSI parameter: {key!r}")
            if value is None or (name.endswith("_component") and
                                 (not isinstance(value, int) or isinstance(value, bool))):
                raise ValueError(f"invalid SWARSI parameter: {key!r}")
            normalized[name] = value
        return SwamiRelativeStrengthIndex(SwamiRelativeStrengthIndexParams(**normalized))

    if identifier == Identifier.SWAMI_STOCHASTIC:
        from ..john_ehlers.swami_stochastic import (
            SwamiStochastic, SwamiStochasticParams,
        )

        if params is None:
            return SwamiStochastic()
        if not isinstance(params, dict):
            raise ValueError("SWASTO parameters must be an object")
        aliases = {
            "minPeriod": "min_period", "maxPeriod": "max_period",
            "rangeAlpha": "range_alpha", "outputAlpha": "output_alpha",
            "shortestCyclePeriod": "shortest_cycle_period", "longestCyclePeriod": "longest_cycle_period",
            "barComponent": "bar_component", "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        names = {field.name for field in dataclass_fields(SwamiStochasticParams)}
        normalized = {}
        for key, value in params.items():
            name = aliases.get(key, key)
            if name not in names or name in normalized:
                raise ValueError(f"unknown or duplicate SWASTO parameter: {key!r}")
            if value is None or (name.endswith("_component") and
                                 (not isinstance(value, int) or isinstance(value, bool))):
                raise ValueError(f"invalid SWASTO parameter: {key!r}")
            normalized[name] = value
        return SwamiStochastic(SwamiStochasticParams(**normalized))

    if identifier == Identifier.SWAMI_AROON:
        from ..john_ehlers.swami_aroon import SwamiAroon, SwamiAroonParams

        if params is None:
            return SwamiAroon()
        if not isinstance(params, dict):
            raise ValueError("SWAARO parameters must be an object")
        aliases = {"minPeriod": "min_period", "maxPeriod": "max_period"}
        names = {field.name for field in dataclass_fields(SwamiAroonParams)}
        normalized = {}
        for key, value in params.items():
            name = aliases.get(key, key)
            if name not in names or name in normalized:
                raise ValueError(f"unknown or duplicate SWAARO parameter: {key!r}")
            normalized[name] = value
        return SwamiAroon(SwamiAroonParams(**normalized))

    if identifier == Identifier.SWAMI_CONVOLUTION:
        from ..john_ehlers.swami_convolution import SwamiConvolution, SwamiConvolutionParams

        if params is None:
            return SwamiConvolution()
        if not isinstance(params, dict):
            raise ValueError("SWACON parameters must be an object")
        aliases = {
            "minPeriod": "min_period", "maxPeriod": "max_period",
            "shortestCyclePeriod": "shortest_cycle_period", "longestCyclePeriod": "longest_cycle_period",
            "barComponent": "bar_component", "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        names = {field.name for field in dataclass_fields(SwamiConvolutionParams)}
        normalized = {}
        for key, value in params.items():
            name = aliases.get(key, key)
            if name not in names or name in normalized:
                raise ValueError(f"unknown or duplicate SWACON parameter: {key!r}")
            if value is None or (name.endswith("_component") and
                                 (not isinstance(value, int) or isinstance(value, bool))):
                raise ValueError(f"invalid SWACON parameter: {key!r}")
            normalized[name] = value
        return SwamiConvolution(SwamiConvolutionParams(**normalized))

    if identifier == Identifier.SWAMI_MARKET_MODE:
        from ..john_ehlers.swami_market_mode import SwamiMarketMode, SwamiMarketModeParams

        if params is None:
            return SwamiMarketMode()
        if not isinstance(params, dict):
            raise ValueError("SWAMAM parameters must be an object")
        aliases = {
            "minPeriod": "min_period", "maxPeriod": "max_period",
            "peakAverageLength": "peak_average_length",
            "barComponent": "bar_component", "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        names = {field.name for field in dataclass_fields(SwamiMarketModeParams)}
        normalized = {}
        for key, value in params.items():
            name = aliases.get(key, key)
            if name not in names or name in normalized:
                raise ValueError(f"unknown or duplicate SWAMAM parameter: {key!r}")
            if value is None or (name.endswith("_component") and
                                 (not isinstance(value, int) or isinstance(value, bool))):
                raise ValueError(f"invalid SWAMAM parameter: {key!r}")
            normalized[name] = value
        return SwamiMarketMode(SwamiMarketModeParams(**normalized))

    if identifier == Identifier.SWAMI_SWING_WAVE:
        from ..john_ehlers.swami_swing_wave import SwamiSwingWave, SwamiSwingWaveParams

        if params is None:
            return SwamiSwingWave()
        if not isinstance(params, dict):
            raise ValueError("SWASW parameters must be an object")
        aliases = {
            "minPeriod": "min_period", "maxPeriod": "max_period",
            "barComponent": "bar_component", "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        names = {field.name for field in dataclass_fields(SwamiSwingWaveParams)}
        normalized = {}
        for key, value in params.items():
            name = aliases.get(key, key)
            if name not in names or name in normalized:
                raise ValueError(f"unknown or duplicate SWASW parameter: {key!r}")
            if value is None or (name.endswith("_component") and
                                 (not isinstance(value, int) or isinstance(value, bool))):
                raise ValueError(f"invalid SWASW parameter: {key!r}")
            normalized[name] = value
        return SwamiSwingWave(SwamiSwingWaveParams(**normalized))

    if identifier == Identifier.REVERSE_EMA:
        from ..john_ehlers.reverse_ema import ReverseEma, ReverseEmaParams

        if params is None:
            return ReverseEma.create_default()
        if not isinstance(params, dict):
            raise ValueError("REEMA parameters must be an object")
        aliases = {
            "barComponent": "bar_component", "quoteComponent": "quote_component",
            "tradeComponent": "trade_component",
        }
        names = {field.name for field in dataclass_fields(ReverseEmaParams)}
        normalized = {}
        for key, value in params.items():
            name = aliases.get(key, key)
            if name not in names or name in normalized:
                raise ValueError(f"unknown or duplicate REEMA parameter: {key!r}")
            if value is None or (name.endswith("_component") and
                                 (not isinstance(value, int) or isinstance(value, bool))):
                raise ValueError(f"invalid REEMA parameter: {key!r}")
            normalized[name] = value
        return ReverseEma.create(ReverseEmaParams(**normalized))

    # ── joseph granville ──────────────────────────────────────────────────

    if identifier == Identifier.ON_BALANCE_VOLUME:
        from ..joseph_granville.on_balance_volume.params import default_params
        from ..joseph_granville.on_balance_volume.on_balance_volume import OnBalanceVolume
        return OnBalanceVolume(_apply(default_params(), params))

    # ── larry williams ────────────────────────────────────────────────────

    if identifier == Identifier.WILLIAMS_PERCENT_R:
        from ..larry_williams.williams_percent_r.williams_percent_r import WilliamsPercentR
        length = 14
        if params and 'length' in params:
            length = params['length']
        return WilliamsPercentR(length)

    if identifier == Identifier.ULTIMATE_OSCILLATOR:
        from ..larry_williams.ultimate_oscillator.params import default_params
        from ..larry_williams.ultimate_oscillator.ultimate_oscillator import UltimateOscillator
        return UltimateOscillator(_apply(default_params(), params))

    # ── manfred durschner ─────────────────────────────────────────────────

    if identifier == Identifier.NEW_MOVING_AVERAGE:
        from ..manfred_dürschner.new_moving_average.params import default_params
        from ..manfred_dürschner.new_moving_average.new_moving_average import NewMovingAverage
        return NewMovingAverage(_apply(default_params(), params))

    # ── marc chaikin ──────────────────────────────────────────────────────

    if identifier == Identifier.ADVANCE_DECLINE:
        from ..marc_chaikin.advance_decline.params import default_params
        from ..marc_chaikin.advance_decline.advance_decline import AdvanceDecline
        return AdvanceDecline(_apply(default_params(), params))

    if identifier == Identifier.ADVANCE_DECLINE_OSCILLATOR:
        from ..marc_chaikin.advance_decline_oscillator.params import default_params
        from ..marc_chaikin.advance_decline_oscillator.advance_decline_oscillator import AdvanceDeclineOscillator
        return AdvanceDeclineOscillator(_apply(default_params(), params))

    # ── mark jurik ────────────────────────────────────────────────────────

    if identifier == Identifier.JURIK_MOVING_AVERAGE:
        from ..mark_jurik.jurik_moving_average.params import default_params
        from ..mark_jurik.jurik_moving_average.jurik_moving_average import JurikMovingAverage
        return JurikMovingAverage(_apply(default_params(), params))

    if identifier == Identifier.JURIK_RELATIVE_TREND_STRENGTH_INDEX:
        from ..mark_jurik.jurik_relative_trend_strength_index.params import default_params
        from ..mark_jurik.jurik_relative_trend_strength_index.jurik_relative_trend_strength_index import JurikRelativeTrendStrengthIndex
        return JurikRelativeTrendStrengthIndex(_apply(default_params(), params))

    if identifier == Identifier.JURIK_COMPOSITE_FRACTAL_BEHAVIOR_INDEX:
        from ..mark_jurik.jurik_composite_fractal_behavior_index.params import default_params
        from ..mark_jurik.jurik_composite_fractal_behavior_index.jurik_composite_fractal_behavior_index import JurikCompositeFractalBehaviorIndex
        return JurikCompositeFractalBehaviorIndex(_apply(default_params(), params))

    if identifier == Identifier.JURIK_ZERO_LAG_VELOCITY:
        from ..mark_jurik.jurik_zero_lag_velocity.params import default_params
        from ..mark_jurik.jurik_zero_lag_velocity.jurik_zero_lag_velocity import JurikZeroLagVelocity
        return JurikZeroLagVelocity(_apply(default_params(), params))

    if identifier == Identifier.JURIK_DIRECTIONAL_MOVEMENT_INDEX:
        from ..mark_jurik.jurik_directional_movement_index.params import default_params
        from ..mark_jurik.jurik_directional_movement_index.jurik_directional_movement_index import JurikDirectionalMovementIndex
        return JurikDirectionalMovementIndex(_apply(default_params(), params))

    if identifier == Identifier.JURIK_ADAPTIVE_RELATIVE_TREND_STRENGTH_INDEX:
        from ..mark_jurik.jurik_adaptive_relative_trend_strength_index.params import default_params
        from ..mark_jurik.jurik_adaptive_relative_trend_strength_index.jurik_adaptive_relative_trend_strength_index import JurikAdaptiveRelativeTrendStrengthIndex
        return JurikAdaptiveRelativeTrendStrengthIndex(_apply(default_params(), params))

    if identifier == Identifier.JURIK_ADAPTIVE_ZERO_LAG_VELOCITY:
        from ..mark_jurik.jurik_adaptive_zero_lag_velocity.params import default_params
        from ..mark_jurik.jurik_adaptive_zero_lag_velocity.jurik_adaptive_zero_lag_velocity import JurikAdaptiveZeroLagVelocity
        return JurikAdaptiveZeroLagVelocity(_apply(default_params(), params))

    if identifier == Identifier.JURIK_COMMODITY_CHANNEL_INDEX:
        from ..mark_jurik.jurik_commodity_channel_index.params import default_params
        from ..mark_jurik.jurik_commodity_channel_index.jurik_commodity_channel_index import JurikCommodityChannelIndex
        return JurikCommodityChannelIndex(_apply(default_params(), params))

    if identifier == Identifier.JURIK_FRACTAL_ADAPTIVE_ZERO_LAG_VELOCITY:
        from ..mark_jurik.jurik_fractal_adaptive_zero_lag_velocity.params import default_params
        from ..mark_jurik.jurik_fractal_adaptive_zero_lag_velocity.jurik_fractal_adaptive_zero_lag_velocity import JurikFractalAdaptiveZeroLagVelocity
        return JurikFractalAdaptiveZeroLagVelocity(_apply(default_params(), params))

    if identifier == Identifier.JURIK_TURNING_POINT_OSCILLATOR:
        from ..mark_jurik.jurik_turning_point_oscillator.params import default_params
        from ..mark_jurik.jurik_turning_point_oscillator.jurik_turning_point_oscillator import JurikTurningPointOscillator
        return JurikTurningPointOscillator(_apply(default_params(), params))

    if identifier == Identifier.JURIK_WAVELET_SAMPLER:
        from ..mark_jurik.jurik_wavelet_sampler.params import default_params
        from ..mark_jurik.jurik_wavelet_sampler.jurik_wavelet_sampler import JurikWaveletSampler
        return JurikWaveletSampler(_apply(default_params(), params))

    # ── patrick mulloy ────────────────────────────────────────────────────

    if identifier == Identifier.DOUBLE_EXPONENTIAL_MOVING_AVERAGE:
        if _has_key(params, 'smoothing_factor'):
            from ..patrick_mulloy.double_exponential_moving_average.params import DoubleExponentialMovingAverageSmoothingFactorParams
            from ..patrick_mulloy.double_exponential_moving_average.double_exponential_moving_average import DoubleExponentialMovingAverage
            p = DoubleExponentialMovingAverageSmoothingFactorParams()
            return DoubleExponentialMovingAverage.from_smoothing_factor(_apply(p, params))
        from ..patrick_mulloy.double_exponential_moving_average.params import default_length_params
        from ..patrick_mulloy.double_exponential_moving_average.double_exponential_moving_average import DoubleExponentialMovingAverage
        return DoubleExponentialMovingAverage.from_length(_apply(default_length_params(), params))

    if identifier == Identifier.TRIPLE_EXPONENTIAL_MOVING_AVERAGE:
        if _has_key(params, 'smoothing_factor'):
            from ..patrick_mulloy.triple_exponential_moving_average.params import TripleExponentialMovingAverageSmoothingFactorParams
            from ..patrick_mulloy.triple_exponential_moving_average.triple_exponential_moving_average import TripleExponentialMovingAverage
            p = TripleExponentialMovingAverageSmoothingFactorParams()
            return TripleExponentialMovingAverage.from_smoothing_factor(_apply(p, params))
        from ..patrick_mulloy.triple_exponential_moving_average.params import default_length_params
        from ..patrick_mulloy.triple_exponential_moving_average.triple_exponential_moving_average import TripleExponentialMovingAverage
        return TripleExponentialMovingAverage.from_length(_apply(default_length_params(), params))

    # ── perry kaufman ─────────────────────────────────────────────────────

    if identifier == Identifier.KAUFMAN_ADAPTIVE_MOVING_AVERAGE:
        if _has_key(params, 'fastest_smoothing_factor') or _has_key(params, 'slowest_smoothing_factor'):
            from ..perry_kaufman.kaufman_adaptive_moving_average.params import default_smoothing_factor_params
            from ..perry_kaufman.kaufman_adaptive_moving_average.kaufman_adaptive_moving_average import KaufmanAdaptiveMovingAverage
            return KaufmanAdaptiveMovingAverage.from_smoothing_factor(_apply(default_smoothing_factor_params(), params))
        from ..perry_kaufman.kaufman_adaptive_moving_average.params import default_length_params
        from ..perry_kaufman.kaufman_adaptive_moving_average.kaufman_adaptive_moving_average import KaufmanAdaptiveMovingAverage
        return KaufmanAdaptiveMovingAverage.from_length(_apply(default_length_params(), params))

    # ── tim tillson ───────────────────────────────────────────────────────

    if identifier == Identifier.T2_EXPONENTIAL_MOVING_AVERAGE:
        if _has_key(params, 'smoothing_factor'):
            from ..tim_tillson.t2_exponential_moving_average.params import default_smoothing_factor_params
            from ..tim_tillson.t2_exponential_moving_average.t2_exponential_moving_average import T2ExponentialMovingAverage
            return T2ExponentialMovingAverage.from_smoothing_factor(_apply(default_smoothing_factor_params(), params))
        from ..tim_tillson.t2_exponential_moving_average.params import default_length_params
        from ..tim_tillson.t2_exponential_moving_average.t2_exponential_moving_average import T2ExponentialMovingAverage
        return T2ExponentialMovingAverage.from_length(_apply(default_length_params(), params))

    if identifier == Identifier.T3_EXPONENTIAL_MOVING_AVERAGE:
        if _has_key(params, 'smoothing_factor'):
            from ..tim_tillson.t3_exponential_moving_average.params import default_smoothing_factor_params
            from ..tim_tillson.t3_exponential_moving_average.t3_exponential_moving_average import T3ExponentialMovingAverage
            return T3ExponentialMovingAverage.from_smoothing_factor(_apply(default_smoothing_factor_params(), params))
        from ..tim_tillson.t3_exponential_moving_average.params import default_length_params
        from ..tim_tillson.t3_exponential_moving_average.t3_exponential_moving_average import T3ExponentialMovingAverage
        return T3ExponentialMovingAverage.from_length(_apply(default_length_params(), params))

    # ── tushar chande ─────────────────────────────────────────────────────

    if identifier == Identifier.CHANDE_MOMENTUM_OSCILLATOR:
        from ..tushar_chande.chande_momentum_oscillator.params import default_params
        from ..tushar_chande.chande_momentum_oscillator.chande_momentum_oscillator import ChandeMomentumOscillator
        return ChandeMomentumOscillator(_apply(default_params(), params))

    if identifier == Identifier.STOCHASTIC_RELATIVE_STRENGTH_INDEX:
        from ..tushar_chande.stochastic_relative_strength_index.params import default_params
        from ..tushar_chande.stochastic_relative_strength_index.stochastic_relative_strength_index import StochasticRelativeStrengthIndex
        return StochasticRelativeStrengthIndex(_apply(default_params(), params))

    if identifier == Identifier.AROON:
        from ..tushar_chande.aroon.params import default_params
        from ..tushar_chande.aroon.aroon import Aroon
        return Aroon(_apply(default_params(), params))

    # ── vladimir kravchuk ─────────────────────────────────────────────────

    if identifier == Identifier.ADAPTIVE_TREND_AND_CYCLE_FILTER:
        from ..vladimir_kravchuk.adaptive_trend_and_cycle_filter.params import default_params
        from ..vladimir_kravchuk.adaptive_trend_and_cycle_filter.adaptive_trend_and_cycle_filter import AdaptiveTrendAndCycleFilter
        if _is_empty(params):
            return AdaptiveTrendAndCycleFilter(_apply(default_params(), None))
        return AdaptiveTrendAndCycleFilter(_apply(default_params(), params))

    # ── welles wilder ─────────────────────────────────────────────────────

    if identifier == Identifier.TRUE_RANGE:
        from ..welles_wilder.true_range.true_range import TrueRange
        return TrueRange()

    if identifier == Identifier.AVERAGE_TRUE_RANGE:
        from ..welles_wilder.average_true_range.params import default_params
        from ..welles_wilder.average_true_range.average_true_range import AverageTrueRange
        return AverageTrueRange(_apply(default_params(), params))

    if identifier == Identifier.NORMALIZED_AVERAGE_TRUE_RANGE:
        from ..welles_wilder.normalized_average_true_range.params import default_params
        from ..welles_wilder.normalized_average_true_range.normalized_average_true_range import NormalizedAverageTrueRange
        return NormalizedAverageTrueRange(_apply(default_params(), params))

    if identifier == Identifier.DIRECTIONAL_MOVEMENT_MINUS:
        from ..welles_wilder.directional_movement_minus.params import default_params
        from ..welles_wilder.directional_movement_minus.directional_movement_minus import DirectionalMovementMinus
        return DirectionalMovementMinus(_apply(default_params(), params))

    if identifier == Identifier.DIRECTIONAL_MOVEMENT_PLUS:
        from ..welles_wilder.directional_movement_plus.params import default_params
        from ..welles_wilder.directional_movement_plus.directional_movement_plus import DirectionalMovementPlus
        return DirectionalMovementPlus(_apply(default_params(), params))

    if identifier == Identifier.DIRECTIONAL_INDICATOR_MINUS:
        from ..welles_wilder.directional_indicator_minus.params import default_params
        from ..welles_wilder.directional_indicator_minus.directional_indicator_minus import DirectionalIndicatorMinus
        return DirectionalIndicatorMinus(_apply(default_params(), params))

    if identifier == Identifier.DIRECTIONAL_INDICATOR_PLUS:
        from ..welles_wilder.directional_indicator_plus.params import default_params
        from ..welles_wilder.directional_indicator_plus.directional_indicator_plus import DirectionalIndicatorPlus
        return DirectionalIndicatorPlus(_apply(default_params(), params))

    if identifier == Identifier.DIRECTIONAL_MOVEMENT_INDEX:
        from ..welles_wilder.directional_movement_index.params import default_params
        from ..welles_wilder.directional_movement_index.directional_movement_index import DirectionalMovementIndex
        return DirectionalMovementIndex(_apply(default_params(), params))

    if identifier == Identifier.AVERAGE_DIRECTIONAL_MOVEMENT_INDEX:
        from ..welles_wilder.average_directional_movement_index.params import default_params
        from ..welles_wilder.average_directional_movement_index.average_directional_movement_index import AverageDirectionalMovementIndex
        return AverageDirectionalMovementIndex(_apply(default_params(), params))

    if identifier == Identifier.AVERAGE_DIRECTIONAL_MOVEMENT_INDEX_RATING:
        from ..welles_wilder.average_directional_movement_index_rating.params import default_params
        from ..welles_wilder.average_directional_movement_index_rating.average_directional_movement_index_rating import AverageDirectionalMovementIndexRating
        return AverageDirectionalMovementIndexRating(_apply(default_params(), params))

    if identifier == Identifier.RELATIVE_STRENGTH_INDEX:
        from ..welles_wilder.relative_strength_index.params import default_params
        from ..welles_wilder.relative_strength_index.relative_strength_index import RelativeStrengthIndex
        return RelativeStrengthIndex(_apply(default_params(), params))

    if identifier == Identifier.PARABOLIC_STOP_AND_REVERSE:
        from ..welles_wilder.parabolic_stop_and_reverse.params import default_params
        from ..welles_wilder.parabolic_stop_and_reverse.parabolic_stop_and_reverse import ParabolicStopAndReverse
        return ParabolicStopAndReverse(_apply(default_params(), params))

    # ── custom ────────────────────────────────────────────────────────────

    if identifier == Identifier.GOERTZEL_SPECTRUM:
        from ..custom.goertzel_spectrum.params import default_params
        from ..custom.goertzel_spectrum.goertzel_spectrum import GoertzelSpectrum
        return GoertzelSpectrum(_apply(default_params(), params))

    if identifier == Identifier.MAXIMUM_ENTROPY_SPECTRUM:
        from ..custom.maximum_entropy_spectrum.params import default_params
        from ..custom.maximum_entropy_spectrum.maximum_entropy_spectrum import MaximumEntropySpectrum
        return MaximumEntropySpectrum(_apply(default_params(), params))

    # ── jean-philippe poton ───────────────────────────────────────────────

    if identifier == Identifier.FRACTAL_DIMENSION_INDEX:
        from ..jean_philippe_poton.fractal_dimension_index.params import default_params
        from ..jean_philippe_poton.fractal_dimension_index.fractal_dimension_index import FractalDimensionIndex
        return FractalDimensionIndex(_apply(default_params(), params))

    if identifier == Identifier.FRACTAL_GRAPH_DIMENSION_INDEX:
        from ..jean_philippe_poton.fractal_graph_dimension_index.params import default_params
        from ..jean_philippe_poton.fractal_graph_dimension_index.fractal_graph_dimension_index import FractalGraphDimensionIndex
        return FractalGraphDimensionIndex(_apply(default_params(), params))

    if identifier == Identifier.FRACTAL_ADAPTIVE_SIMPLE_MOVING_AVERAGE:
        from ..jean_philippe_poton.fractal_adaptive_simple_moving_average.params import default_params
        from ..jean_philippe_poton.fractal_adaptive_simple_moving_average.fractal_adaptive_simple_moving_average import FractalAdaptiveSimpleMovingAverage
        return FractalAdaptiveSimpleMovingAverage(_apply(default_params(), params))

    if identifier == Identifier.FRACTAL_ADAPTIVE_SIMPLE_MOVING_AVERAGE_2:
        from ..jean_philippe_poton.fractal_adaptive_simple_moving_average_2.params import default_params
        from ..jean_philippe_poton.fractal_adaptive_simple_moving_average_2.fractal_adaptive_simple_moving_average_2 import FractalAdaptiveSimpleMovingAverage2
        return FractalAdaptiveSimpleMovingAverage2(_apply(default_params(), params))

    if identifier == Identifier.RESCALED_FRACTAL_ADAPTIVE_SIMPLE_MOVING_AVERAGE:
        from ..jean_philippe_poton.rescaled_fractal_adaptive_simple_moving_average.params import default_params
        from ..jean_philippe_poton.rescaled_fractal_adaptive_simple_moving_average.rescaled_fractal_adaptive_simple_moving_average import RescaledFractalAdaptiveSimpleMovingAverage
        return RescaledFractalAdaptiveSimpleMovingAverage(_apply(default_params(), params))

    if identifier == Identifier.FRACTAL_BANDS:
        from ..jean_philippe_poton.fractal_bands.params import default_params
        from ..jean_philippe_poton.fractal_bands.fractal_bands import FractalBands
        return FractalBands(_apply(default_params(), params))

    if identifier == Identifier.FRACTAL_BANDS_HYBRIDE_ADAPTIVE:
        from ..jean_philippe_poton.fractal_bands_hybride_adaptive.params import default_params
        from ..jean_philippe_poton.fractal_bands_hybride_adaptive.fractal_bands_hybride_adaptive import FractalBandsHybrideAdaptive
        return FractalBandsHybrideAdaptive(_apply(default_params(), params))

    if identifier == Identifier.FRACTIONAL_BANDS:
        from ..jean_philippe_poton.fractional_bands.params import default_params
        from ..jean_philippe_poton.fractional_bands.fractional_bands import FractionalBands
        return FractionalBands(_apply(default_params(), params))

    if identifier == Identifier.HURST_DIFFERENCE:
        from ..jean_philippe_poton.hurst_difference.params import default_params
        from ..jean_philippe_poton.hurst_difference.hurst_difference import HurstDifference
        return HurstDifference(_apply(default_params(), params))

    # ── doug schaff ───────────────────────────────────────────────────────

    if identifier == Identifier.SCHAFF_TREND_CYCLE:
        from ..doug_schaff.schaff_trend_cycle.params import default_params
        from ..doug_schaff.schaff_trend_cycle.schaff_trend_cycle import SchaffTrendCycle
        return SchaffTrendCycle(_apply(default_params(), params))

    # ── don mak ───────────────────────────────────────────────────────────

    if identifier == Identifier.ADAPTIVE_EXPONENTIAL_MOVING_AVERAGE:
        from ..don_mak.adaptive_exponential_moving_average.params import default_params
        from ..don_mak.adaptive_exponential_moving_average.adaptive_exponential_moving_average import AdaptiveExponentialMovingAverage
        return AdaptiveExponentialMovingAverage(_apply(default_params(), params))

    if identifier == Identifier.INSTANTANEOUS_SINE_WAVE_PERIOD:
        from ..don_mak.instantaneous_sine_wave_period.params import default_params
        from ..don_mak.instantaneous_sine_wave_period.instantaneous_sine_wave_period import InstantaneousSineWavePeriod
        return InstantaneousSineWavePeriod(_apply(default_params(), params))

    if identifier == Identifier.POLYNOMIAL_FIT_DERIVATIVE:
        from ..don_mak.polynomial_fit_derivative.params import default_params
        from ..don_mak.polynomial_fit_derivative.polynomial_fit_derivative import PolynomialFitDerivative
        return PolynomialFitDerivative(_apply(default_params(), params))

    if identifier == Identifier.MEXICAN_HAT_WAVELET:
        from ..don_mak.mexican_hat_wavelet.params import default_params
        from ..don_mak.mexican_hat_wavelet.mexican_hat_wavelet import MexicanHatWavelet
        return MexicanHatWavelet(_apply(default_params(), params))

    if identifier == Identifier.SINC_WAVELET_BANDPASS:
        from ..don_mak.sinc_wavelet_bandpass.params import default_params
        from ..don_mak.sinc_wavelet_bandpass.sinc_wavelet_bandpass import SincWaveletBandpass
        return SincWaveletBandpass(_apply(default_params(), params))

    if identifier == Identifier.MODIFIED_EXPONENTIAL_MOVING_AVERAGE:
        from ..don_mak.modified_exponential_moving_average.params import default_params
        from ..don_mak.modified_exponential_moving_average.modified_exponential_moving_average import ModifiedExponentialMovingAverage
        return ModifiedExponentialMovingAverage(_apply(default_params(), params))

    if identifier == Identifier.VELOCITY_CORRECTED_EXPONENTIAL_MOVING_AVERAGE:
        from ..don_mak.velocity_corrected_exponential_moving_average.params import default_params
        from ..don_mak.velocity_corrected_exponential_moving_average.velocity_corrected_exponential_moving_average import VelocityCorrectedExponentialMovingAverage
        return VelocityCorrectedExponentialMovingAverage(_apply(default_params(), params))

    if identifier == Identifier.POLYNOMIAL_FORECAST:
        from ..don_mak.polynomial_forecast.params import default_params
        from ..don_mak.polynomial_forecast.polynomial_forecast import PolynomialForecast
        return PolynomialForecast(_apply(default_params(), params))

    if identifier == Identifier.PARABOLIC_VERTEX:
        from ..don_mak.parabolic_vertex.params import default_params
        from ..don_mak.parabolic_vertex.parabolic_vertex import ParabolicVertex
        return ParabolicVertex(_apply(default_params(), params))

    if identifier == Identifier.CUBIC_VERTEX:
        from ..don_mak.cubic_vertex.params import default_params
        from ..don_mak.cubic_vertex.cubic_vertex import CubicVertex
        return CubicVertex(_apply(default_params(), params))

    if identifier == Identifier.QUANTUM_PRICE_LEVELS:
        from ..raymond_lee.quantum_price_levels.params import default_params
        from ..raymond_lee.quantum_price_levels.quantum_price_levels import QuantumPriceLevels
        return QuantumPriceLevels(_apply(default_params(), params))

    if identifier == Identifier.MOVING_MINI_MAX:
        from ..zurab_silagadze.moving_mini_max.params import default_params
        from ..zurab_silagadze.moving_mini_max.moving_mini_max import MovingMiniMax
        return MovingMiniMax(_apply(default_params(), params))

    # ── william blau ──────────────────────────────────────────────────────

    if identifier == Identifier.TRUE_STRENGTH_INDEX:
        from ..william_blau.true_strength_index.params import default_params
        from ..william_blau.true_strength_index.true_strength_index import TrueStrengthIndex
        return TrueStrengthIndex(_apply(default_params(), params))

    if identifier == Identifier.ERGODIC_OSCILLATOR:
        from ..william_blau.ergodic_oscillator.params import default_params
        from ..william_blau.ergodic_oscillator.ergodic_oscillator import ErgodicOscillator
        return ErgodicOscillator(_apply(default_params(), params))

    if identifier == Identifier.MEAN_DEVIATION_INDEX:
        from ..william_blau.mean_deviation_index.params import default_params
        from ..william_blau.mean_deviation_index.mean_deviation_index import MeanDeviationIndex
        return MeanDeviationIndex(_apply(default_params(), params))

    if identifier == Identifier.MACD_INDEX:
        from ..william_blau.macd_index.params import default_params
        from ..william_blau.macd_index.macd_index import MacdIndex
        return MacdIndex(_apply(default_params(), params))

    if identifier == Identifier.DOUBLE_SMOOTHED_MOMENTA:
        from ..william_blau.double_smoothed_momenta.params import default_params
        from ..william_blau.double_smoothed_momenta.double_smoothed_momenta import DoubleSmoothedMomenta
        return DoubleSmoothedMomenta(_apply(default_params(), params))

    if identifier == Identifier.CANDLESTICK_MOMENTUM_INDEX:
        from ..william_blau.candlestick_momentum_index.params import default_params
        from ..william_blau.candlestick_momentum_index.candlestick_momentum_index import CandlestickMomentumIndex
        return CandlestickMomentumIndex(_apply(default_params(), params))

    if identifier == Identifier.CANDLESTICK_STRENGTH_INDEX:
        from ..william_blau.candlestick_strength_index.params import default_params
        from ..william_blau.candlestick_strength_index.candlestick_strength_index import CandlestickStrengthIndex
        return CandlestickStrengthIndex(_apply(default_params(), params))

    if identifier == Identifier.STOCHASTIC_MOMENTUM_INDEX:
        from ..william_blau.stochastic_momentum_index.params import default_params
        from ..william_blau.stochastic_momentum_index.stochastic_momentum_index import StochasticMomentumIndex
        return StochasticMomentumIndex(_apply(default_params(), params))

    if identifier == Identifier.DOUBLE_SMOOTHED_STOCHASTIC:
        from ..william_blau.double_smoothed_stochastic.params import default_params
        from ..william_blau.double_smoothed_stochastic.double_smoothed_stochastic import DoubleSmoothedStochastic
        return DoubleSmoothedStochastic(_apply(default_params(), params))

    if identifier == Identifier.DIRECTIONAL_TREND_INDEX:
        from ..william_blau.directional_trend_index.params import default_params
        from ..william_blau.directional_trend_index.directional_trend_index import DirectionalTrendIndex
        return DirectionalTrendIndex(_apply(default_params(), params))

    if identifier == Identifier.TICK_VOLUME_INDICATOR:
        from ..william_blau.tick_volume_indicator.params import default_params
        from ..william_blau.tick_volume_indicator.tick_volume_indicator import TickVolumeIndicator
        return TickVolumeIndicator(_apply(default_params(), params))

    if identifier == Identifier.SLOPE_DIVERGENCE_TSI_FILTER:
        from ..william_blau.slope_divergence_tsi_filter.params import default_params
        from ..william_blau.slope_divergence_tsi_filter.slope_divergence_tsi_filter import SlopeDivergenceTsiFilter
        return SlopeDivergenceTsiFilter(_apply(default_params(), params))

    if identifier == Identifier.ADX_TYPE_FILTER:
        from ..william_blau.adx_type_filter.params import default_params
        from ..william_blau.adx_type_filter.adx_type_filter import AdxTypeFilter
        return AdxTypeFilter(_apply(default_params(), params))

    if identifier == Identifier.NONAMBIGUOUS_TREND_FILTER:
        from ..william_blau.nonambiguous_trend_filter.params import default_params
        from ..william_blau.nonambiguous_trend_filter.nonambiguous_trend_filter import NonambiguousTrendFilter
        return NonambiguousTrendFilter(_apply(default_params(), params))

    if identifier == Identifier.BARTELS_PERIODICITY_SCORE:
        from ..lars_von_thienen.bartels_periodicity_score.params import default_params
        from ..lars_von_thienen.bartels_periodicity_score.bartels_periodicity_score import BartelsPeriodicityScore
        return BartelsPeriodicityScore(_apply(default_params(), params))

    if identifier == Identifier.COMPLETE_CYCLE_SCANNER:
        from ..lars_von_thienen.complete_cycle_scanner.params import default_params
        from ..lars_von_thienen.complete_cycle_scanner.complete_cycle_scanner import CompleteCycleScanner
        return CompleteCycleScanner(_apply(default_params(), params))

    if identifier == Identifier.COMPOSITE_CYCLE:
        from ..lars_von_thienen.composite_cycle.params import default_params
        from ..lars_von_thienen.composite_cycle.composite_cycle import CompositeCycle
        return CompositeCycle(_apply(default_params(), params))

    if identifier == Identifier.CYCLE_PHASE_SCORE:
        from ..lars_von_thienen.cycle_phase_score.params import default_params
        from ..lars_von_thienen.cycle_phase_score.cycle_phase_score import CyclePhaseScore
        return CyclePhaseScore(_apply(default_params(), params))

    if identifier == Identifier.CYCLE_POLARITY:
        from ..lars_von_thienen.cycle_polarity.params import default_params
        from ..lars_von_thienen.cycle_polarity.cycle_polarity import CyclePolarity
        return CyclePolarity(_apply(default_params(), params))

    if identifier == Identifier.CYCLE_STRENGTH:
        from ..lars_von_thienen.cycle_strength.params import default_params
        from ..lars_von_thienen.cycle_strength.cycle_strength import CycleStrength
        return CycleStrength(_apply(default_params(), params))

    if identifier == Identifier.CYCLE_SWING_MOMENTUM:
        from ..lars_von_thienen.cycle_swing_momentum.params import default_params
        from ..lars_von_thienen.cycle_swing_momentum.cycle_swing_momentum import CycleSwingMomentum
        return CycleSwingMomentum(_apply(default_params(), params))

    if identifier == Identifier.CYCLIC_SMOOTHED_RELATIVE_STRENGTH_INDEX:
        from ..lars_von_thienen.cyclic_smoothed_relative_strength_index.params import default_params
        from ..lars_von_thienen.cyclic_smoothed_relative_strength_index.cyclic_smoothed_relative_strength_index import CyclicSmoothedRelativeStrengthIndex
        return CyclicSmoothedRelativeStrengthIndex(_apply(default_params(), params))

    if identifier == Identifier.DETRENDED_RHYTHM_OSCILLATORS:
        from ..lars_von_thienen.detrended_rhythm_oscillators.params import default_params
        from ..lars_von_thienen.detrended_rhythm_oscillators.detrended_rhythm_oscillators import DetrendedRhythmOscillators
        return DetrendedRhythmOscillators(_apply(default_params(), params))

    if identifier == Identifier.DOMINANT_MARKET_VIBRATION:
        from ..lars_von_thienen.dominant_market_vibration.params import default_params
        from ..lars_von_thienen.dominant_market_vibration.dominant_market_vibration import DominantMarketVibration
        return DominantMarketVibration(_apply(default_params(), params))

    if identifier == Identifier.DYNAMIC_CYCLE_EXPLORER:
        from ..lars_von_thienen.dynamic_cycle_explorer.params import default_params
        from ..lars_von_thienen.dynamic_cycle_explorer.dynamic_cycle_explorer import DynamicCycleExplorer
        return DynamicCycleExplorer(_apply(default_params(), params))

    if identifier == Identifier.GOERTZEL_CYCLE_SPECTRUM:
        from ..lars_von_thienen.goertzel_cycle_spectrum.params import default_params
        from ..lars_von_thienen.goertzel_cycle_spectrum.goertzel_cycle_spectrum import GoertzelCycleSpectrum
        return GoertzelCycleSpectrum(_apply(default_params(), params))

    if identifier == Identifier.HODRICK_PRESCOTT_SMOOTHING_AND_DETRENDING:
        from ..lars_von_thienen.hodrick_prescott_smoothing_and_detrending.params import default_params
        from ..lars_von_thienen.hodrick_prescott_smoothing_and_detrending.hodrick_prescott_smoothing_and_detrending import HodrickPrescottSmoothingAndDetrending
        return HodrickPrescottSmoothingAndDetrending(_apply(default_params(), params))

    if identifier == Identifier.METONIC_RELATIVE_STRENGTH_INDEX:
        from ..lars_von_thienen.metonic_relative_strength_index.params import default_params
        from ..lars_von_thienen.metonic_relative_strength_index.metonic_relative_strength_index import MetonicRelativeStrengthIndex
        return MetonicRelativeStrengthIndex(_apply(default_params(), params))

    if identifier == Identifier.METONIC_SENTIMENT_INDEX:
        from ..lars_von_thienen.metonic_sentiment_index.params import default_params
        from ..lars_von_thienen.metonic_sentiment_index.metonic_sentiment_index import MetonicSentimentIndex
        return MetonicSentimentIndex(_apply(default_params(), params))

    if identifier == Identifier.METONIC_WILLIAMS_PERCENT_R:
        from ..lars_von_thienen.metonic_williams_percent_r.params import default_params
        from ..lars_von_thienen.metonic_williams_percent_r.metonic_williams_percent_r import MetonicWilliamsPercentR
        return MetonicWilliamsPercentR(_apply(default_params(), params))

    if identifier == Identifier.PHASING_OSCILLATOR:
        from ..lars_von_thienen.phasing_oscillator.params import default_params
        from ..lars_von_thienen.phasing_oscillator.phasing_oscillator import PhasingOscillator
        return PhasingOscillator(_apply(default_params(), params))

    if identifier == Identifier.LARS_VON_THIENEN_ZERO_LAG_EXPONENTIAL_MOVING_AVERAGE:
        from ..lars_von_thienen.zero_lag_exponential_moving_average.params import default_params
        from ..lars_von_thienen.zero_lag_exponential_moving_average.zero_lag_exponential_moving_average import LarsVonThienenZeroLagExponentialMovingAverage
        return LarsVonThienenZeroLagExponentialMovingAverage(_apply(default_params(), params))

    raise ValueError(f"unsupported indicator: {identifier}")
