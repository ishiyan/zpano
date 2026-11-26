"""Tests for Ehlers' Filter Bank Spectrum indicator."""

from __future__ import annotations

import datetime
import math
import unittest

from py.entities.bar import Bar
from py.entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from py.entities.quote import Quote
from py.entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from py.entities.scalar import Scalar
from py.entities.trade import Trade
from py.entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from py.indicators.core.adaptivity import Adaptivity
from py.indicators.core.descriptors import descriptor_of
from py.indicators.core.identifier import Identifier
from py.indicators.core.input_requirement import InputRequirement
from py.indicators.core.output import Output
from py.indicators.core.outputs.heatmap import Heatmap
from py.indicators.core.outputs.shape import Shape
from py.indicators.core.pane import Pane
from py.indicators.core.role import Role
from py.indicators.core.volume_usage import VolumeUsage
from py.indicators.factory.factory import create_indicator
from py.indicators.john_ehlers.filter_bank_spectrum import (
    FilterBankSpectrum,
    FilterBankSpectrumOutput,
    FilterBankSpectrumParams,
    SpectrumOutput,
    SpectrumState,
    default_params,
    filter_bank_spectrum_cosine_mnemonic,
    filter_bank_spectrum_dominant_cycle_mnemonic,
    filter_bank_spectrum_mnemonic,
    filter_bank_spectrum_sine_mnemonic,
    test_testdata as data,
)

FIXTURE_TOLERANCE = 1e-13
ORACLE_TOLERANCE = 3e-11

REFERENCE_CASES: tuple[
    tuple[
        str,
        FilterBankSpectrumParams,
        list[list[float]],
        list[float],
        list[float],
        list[float],
        list[float],
        list[float],
    ],
    ...,
] = (
    (
        "P8_Q50_C10_HP40_M10_B0_15",
        FilterBankSpectrumParams(
            min_period=8,
            max_period=50,
            centroid_min_period=10,
            highpass_period=40.0,
            median_length=10,
            bandwidth=0.15,
        ),
        data.EXPECTED_P8_Q50_C10_HP40_M10_B0_15_HEATMAP,
        data.EXPECTED_P8_Q50_C10_HP40_M10_B0_15_MIN,
        data.EXPECTED_P8_Q50_C10_HP40_M10_B0_15_MAX,
        data.EXPECTED_P8_Q50_C10_HP40_M10_B0_15_DOMINANT_CYCLE,
        data.EXPECTED_P8_Q50_C10_HP40_M10_B0_15_SINE,
        data.EXPECTED_P8_Q50_C10_HP40_M10_B0_15_COSINE,
    ),
    (
        "P8_Q50_C8_HP40_M10_B0_15",
        FilterBankSpectrumParams(
            min_period=8,
            max_period=50,
            centroid_min_period=8,
            highpass_period=40.0,
            median_length=10,
            bandwidth=0.15,
        ),
        data.EXPECTED_P8_Q50_C8_HP40_M10_B0_15_HEATMAP,
        data.EXPECTED_P8_Q50_C8_HP40_M10_B0_15_MIN,
        data.EXPECTED_P8_Q50_C8_HP40_M10_B0_15_MAX,
        data.EXPECTED_P8_Q50_C8_HP40_M10_B0_15_DOMINANT_CYCLE,
        data.EXPECTED_P8_Q50_C8_HP40_M10_B0_15_SINE,
        data.EXPECTED_P8_Q50_C8_HP40_M10_B0_15_COSINE,
    ),
    (
        "P8_Q50_C10_HP40_M1_B0_15",
        FilterBankSpectrumParams(
            min_period=8,
            max_period=50,
            centroid_min_period=10,
            highpass_period=40.0,
            median_length=1,
            bandwidth=0.15,
        ),
        data.EXPECTED_P8_Q50_C10_HP40_M1_B0_15_HEATMAP,
        data.EXPECTED_P8_Q50_C10_HP40_M1_B0_15_MIN,
        data.EXPECTED_P8_Q50_C10_HP40_M1_B0_15_MAX,
        data.EXPECTED_P8_Q50_C10_HP40_M1_B0_15_DOMINANT_CYCLE,
        data.EXPECTED_P8_Q50_C10_HP40_M1_B0_15_SINE,
        data.EXPECTED_P8_Q50_C10_HP40_M1_B0_15_COSINE,
    ),
    (
        "P8_Q50_C10_HP40_M5_B0_15",
        FilterBankSpectrumParams(
            min_period=8,
            max_period=50,
            centroid_min_period=10,
            highpass_period=40.0,
            median_length=5,
            bandwidth=0.15,
        ),
        data.EXPECTED_P8_Q50_C10_HP40_M5_B0_15_HEATMAP,
        data.EXPECTED_P8_Q50_C10_HP40_M5_B0_15_MIN,
        data.EXPECTED_P8_Q50_C10_HP40_M5_B0_15_MAX,
        data.EXPECTED_P8_Q50_C10_HP40_M5_B0_15_DOMINANT_CYCLE,
        data.EXPECTED_P8_Q50_C10_HP40_M5_B0_15_SINE,
        data.EXPECTED_P8_Q50_C10_HP40_M5_B0_15_COSINE,
    ),
    (
        "P8_Q50_C10_HP40_M20_B0_15",
        FilterBankSpectrumParams(
            min_period=8,
            max_period=50,
            centroid_min_period=10,
            highpass_period=40.0,
            median_length=20,
            bandwidth=0.15,
        ),
        data.EXPECTED_P8_Q50_C10_HP40_M20_B0_15_HEATMAP,
        data.EXPECTED_P8_Q50_C10_HP40_M20_B0_15_MIN,
        data.EXPECTED_P8_Q50_C10_HP40_M20_B0_15_MAX,
        data.EXPECTED_P8_Q50_C10_HP40_M20_B0_15_DOMINANT_CYCLE,
        data.EXPECTED_P8_Q50_C10_HP40_M20_B0_15_SINE,
        data.EXPECTED_P8_Q50_C10_HP40_M20_B0_15_COSINE,
    ),
    (
        "P8_Q50_C10_HP40_M10_B0_1",
        FilterBankSpectrumParams(
            min_period=8,
            max_period=50,
            centroid_min_period=10,
            highpass_period=40.0,
            median_length=10,
            bandwidth=0.10,
        ),
        data.EXPECTED_P8_Q50_C10_HP40_M10_B0_1_HEATMAP,
        data.EXPECTED_P8_Q50_C10_HP40_M10_B0_1_MIN,
        data.EXPECTED_P8_Q50_C10_HP40_M10_B0_1_MAX,
        data.EXPECTED_P8_Q50_C10_HP40_M10_B0_1_DOMINANT_CYCLE,
        data.EXPECTED_P8_Q50_C10_HP40_M10_B0_1_SINE,
        data.EXPECTED_P8_Q50_C10_HP40_M10_B0_1_COSINE,
    ),
    (
        "P8_Q50_C10_HP40_M10_B0_25",
        FilterBankSpectrumParams(
            min_period=8,
            max_period=50,
            centroid_min_period=10,
            highpass_period=40.0,
            median_length=10,
            bandwidth=0.25,
        ),
        data.EXPECTED_P8_Q50_C10_HP40_M10_B0_25_HEATMAP,
        data.EXPECTED_P8_Q50_C10_HP40_M10_B0_25_MIN,
        data.EXPECTED_P8_Q50_C10_HP40_M10_B0_25_MAX,
        data.EXPECTED_P8_Q50_C10_HP40_M10_B0_25_DOMINANT_CYCLE,
        data.EXPECTED_P8_Q50_C10_HP40_M10_B0_25_SINE,
        data.EXPECTED_P8_Q50_C10_HP40_M10_B0_25_COSINE,
    ),
    (
        "P8_Q50_C10_HP20_M10_B0_15",
        FilterBankSpectrumParams(
            min_period=8,
            max_period=50,
            centroid_min_period=10,
            highpass_period=20.0,
            median_length=10,
            bandwidth=0.15,
        ),
        data.EXPECTED_P8_Q50_C10_HP20_M10_B0_15_HEATMAP,
        data.EXPECTED_P8_Q50_C10_HP20_M10_B0_15_MIN,
        data.EXPECTED_P8_Q50_C10_HP20_M10_B0_15_MAX,
        data.EXPECTED_P8_Q50_C10_HP20_M10_B0_15_DOMINANT_CYCLE,
        data.EXPECTED_P8_Q50_C10_HP20_M10_B0_15_SINE,
        data.EXPECTED_P8_Q50_C10_HP20_M10_B0_15_COSINE,
    ),
    (
        "P8_Q50_C10_HP80_M10_B0_15",
        FilterBankSpectrumParams(
            min_period=8,
            max_period=50,
            centroid_min_period=10,
            highpass_period=80.0,
            median_length=10,
            bandwidth=0.15,
        ),
        data.EXPECTED_P8_Q50_C10_HP80_M10_B0_15_HEATMAP,
        data.EXPECTED_P8_Q50_C10_HP80_M10_B0_15_MIN,
        data.EXPECTED_P8_Q50_C10_HP80_M10_B0_15_MAX,
        data.EXPECTED_P8_Q50_C10_HP80_M10_B0_15_DOMINANT_CYCLE,
        data.EXPECTED_P8_Q50_C10_HP80_M10_B0_15_SINE,
        data.EXPECTED_P8_Q50_C10_HP80_M10_B0_15_COSINE,
    ),
    (
        "P10_Q30_C10_HP40_M10_B0_15",
        FilterBankSpectrumParams(
            min_period=10,
            max_period=30,
            centroid_min_period=10,
            highpass_period=40.0,
            median_length=10,
            bandwidth=0.15,
        ),
        data.EXPECTED_P10_Q30_C10_HP40_M10_B0_15_HEATMAP,
        data.EXPECTED_P10_Q30_C10_HP40_M10_B0_15_MIN,
        data.EXPECTED_P10_Q30_C10_HP40_M10_B0_15_MAX,
        data.EXPECTED_P10_Q30_C10_HP40_M10_B0_15_DOMINANT_CYCLE,
        data.EXPECTED_P10_Q30_C10_HP40_M10_B0_15_SINE,
        data.EXPECTED_P10_Q30_C10_HP40_M10_B0_15_COSINE,
    ),
    (
        "P8_Q80_C10_HP40_M10_B0_15",
        FilterBankSpectrumParams(
            min_period=8,
            max_period=80,
            centroid_min_period=10,
            highpass_period=40.0,
            median_length=10,
            bandwidth=0.15,
        ),
        data.EXPECTED_P8_Q80_C10_HP40_M10_B0_15_HEATMAP,
        data.EXPECTED_P8_Q80_C10_HP40_M10_B0_15_MIN,
        data.EXPECTED_P8_Q80_C10_HP40_M10_B0_15_MAX,
        data.EXPECTED_P8_Q80_C10_HP40_M10_B0_15_DOMINANT_CYCLE,
        data.EXPECTED_P8_Q80_C10_HP40_M10_B0_15_SINE,
        data.EXPECTED_P8_Q80_C10_HP40_M10_B0_15_COSINE,
    ),
    (
        "P20_Q20_C20_HP40_M10_B0_15",
        FilterBankSpectrumParams(
            min_period=20,
            max_period=20,
            centroid_min_period=20,
            highpass_period=40.0,
            median_length=10,
            bandwidth=0.15,
        ),
        data.EXPECTED_P20_Q20_C20_HP40_M10_B0_15_HEATMAP,
        data.EXPECTED_P20_Q20_C20_HP40_M10_B0_15_MIN,
        data.EXPECTED_P20_Q20_C20_HP40_M10_B0_15_MAX,
        data.EXPECTED_P20_Q20_C20_HP40_M10_B0_15_DOMINANT_CYCLE,
        data.EXPECTED_P20_Q20_C20_HP40_M10_B0_15_SINE,
        data.EXPECTED_P20_Q20_C20_HP40_M10_B0_15_COSINE,
    ),
)


def article_batch_oracle(
    prices: list[float],
    params: FilterBankSpectrumParams,
) -> list[tuple[float, float, float, float, float, float, float, list[float], list[float]]]:
    count = len(prices)
    price_series = [0.0] + list(prices)
    high_pass = [0.0] * (count + 1)
    smooth = [0.0] * (count + 1)
    centroid = [0.0] * (count + 1)
    dominant = [0.0] * (count + 1)
    sine = [0.0] * (count + 1)
    cosine = [0.0] * (count + 1)
    inphase = [[0.0] * (params.max_period + 1) for _ in range(count + 1)]
    quadrature = [[0.0] * (params.max_period + 1) for _ in range(count + 1)]
    real_parts = [[0.0] * (params.max_period + 1) for _ in range(count + 1)]
    imag_parts = [[0.0] * (params.max_period + 1) for _ in range(count + 1)]
    amplitudes = [[0.0] * (params.max_period + 1) for _ in range(count + 1)]
    decibels = [[0.0] * (params.max_period + 1) for _ in range(count + 1)]
    snapshots: list[
        tuple[float, float, float, float, float, float, float, list[float], list[float]]
    ] = []
    weights = (1.0, 2.0, 3.0, 3.0, 2.0, 1.0)

    for step in range(1, count + 1):
        highpass_alpha = (
            1.0 - math.sin(2.0 * math.pi / params.highpass_period)
        ) / math.cos(2.0 * math.pi / params.highpass_period)
        high_pass[step] = (
            0.5 * (1.0 + highpass_alpha) * (price_series[step] - price_series[step - 1])
            + highpass_alpha * high_pass[step - 1]
        )
        smooth[step] = (
            sum(
                weights[lag] * high_pass[step - lag]
                for lag in range(6)
                if step - lag >= 0
            )
            / 12.0
        )
        if step < 7:
            smooth[step] = price_series[step] - price_series[step - 1]
        if step == 1:
            smooth[step] = 0.0
        delta = -0.015 * step + 0.5
        if delta < params.bandwidth:
            delta = params.bandwidth
        if step > 6:
            for period in range(params.min_period, params.max_period + 1):
                beta = math.cos(2.0 * math.pi / period)
                gamma = 1.0 / math.cos(4.0 * math.pi * delta / period)
                alpha = gamma - math.sqrt(gamma * gamma - 1.0)
                quadrature[step][period] = (period / (2.0 * math.pi)) * (
                    smooth[step] - smooth[step - 1]
                )
                inphase[step][period] = smooth[step]
                real_parts[step][period] = (
                    0.5 * (1.0 - alpha) * (inphase[step][period] - inphase[step - 2][period])
                    + beta * (1.0 + alpha) * real_parts[step - 1][period]
                    - alpha * real_parts[step - 2][period]
                )
                imag_parts[step][period] = (
                    0.5
                    * (1.0 - alpha)
                    * (quadrature[step][period] - quadrature[step - 2][period])
                    + beta * (1.0 + alpha) * imag_parts[step - 1][period]
                    - alpha * imag_parts[step - 2][period]
                )
                amplitudes[step][period] = (
                    real_parts[step][period] * real_parts[step][period]
                    + imag_parts[step][period] * imag_parts[step][period]
                )
        maximum = 0.0
        for period in range(params.min_period, params.max_period + 1):
            if amplitudes[step][period] > maximum:
                maximum = amplitudes[step][period]
        for period in range(params.min_period, params.max_period + 1):
            decibels[step][period] = decibels[step - 1][period]
            if maximum != 0.0 and amplitudes[step][period] / maximum > 0.0:
                decibels[step][period] = (
                    -10.0
                    * math.log(0.01 / (1.0 - 0.99 * amplitudes[step][period] / maximum))
                    / math.log(10.0)
                )
            if decibels[step][period] > 20.0:
                decibels[step][period] = 20.0
        numerator = 0.0
        denominator = 0.0
        centroid[step] = centroid[step - 1]
        for period in range(params.centroid_min_period, params.max_period + 1):
            if decibels[step][period] <= 3.0:
                numerator += period * (20.0 - decibels[step][period])
                denominator += 20.0 - decibels[step][period]
            if denominator != 0.0:
                centroid[step] = numerator / denominator
        ordered = sorted(
            centroid[step - lag] if step - lag >= 0 else 0.0
            for lag in range(params.median_length)
        )
        median_length = params.median_length
        dominant[step] = (
            ordered[median_length // 2]
            if median_length % 2 != 0
            else (ordered[median_length // 2 - 1] + ordered[median_length // 2]) / 2.0
        )
        if dominant[step] < 8.0:
            dominant[step] = 20.0
        beta = math.cos(2.0 * math.pi / dominant[step])
        gamma = 1.0 / math.cos(4.0 * math.pi * delta / dominant[step])
        alpha = gamma - math.sqrt(gamma * gamma - 1.0)
        older_sine = sine[step - 2] if step >= 2 else 0.0
        sine[step] = (
            0.5 * (1.0 - alpha) * (smooth[step] - smooth[step - 1])
            + beta * (1.0 + alpha) * sine[step - 1]
            - alpha * older_sine
        )
        cosine[step] = (dominant[step] / (2.0 * math.pi)) * (
            sine[step] - sine[step - 1]
        )
        snapshots.append(
            (
                high_pass[step],
                smooth[step],
                delta,
                centroid[step],
                dominant[step],
                sine[step],
                cosine[step],
                amplitudes[step][params.min_period :],
                decibels[step][params.min_period :],
            )
        )
    return snapshots


class TestFilterBankSpectrum(unittest.TestCase):
    def _assert_close(self, actual: float, expected: float, tolerance: float) -> None:
        if math.isnan(expected):
            self.assertTrue(math.isnan(actual), f"expected NaN, got {actual!r}")
            return
        self.assertFalse(math.isnan(actual), f"expected {expected!r}, got NaN")
        bound = max(tolerance, abs(expected) * tolerance)
        self.assertAlmostEqual(actual, expected, delta=bound)

    def _assert_same_float(self, actual: float, expected: float) -> None:
        if math.isnan(expected):
            self.assertTrue(math.isnan(actual), f"expected NaN, got {actual!r}")
            return
        self.assertEqual(actual, expected)

    def _assert_same_heatmap(self, actual: Heatmap, expected: Heatmap) -> None:
        self.assertEqual(actual.time, expected.time)
        self.assertEqual(actual.parameter_first, expected.parameter_first)
        self.assertEqual(actual.parameter_last, expected.parameter_last)
        self.assertEqual(actual.parameter_resolution, expected.parameter_resolution)
        self.assertEqual(actual.is_empty(), expected.is_empty())
        self._assert_same_float(actual.value_min, expected.value_min)
        self._assert_same_float(actual.value_max, expected.value_max)
        self.assertEqual(actual.values, expected.values)

    def _assert_same_spectrum_output(
        self, actual: SpectrumOutput, expected: SpectrumOutput
    ) -> None:
        self._assert_same_heatmap(actual.heatmap, expected.heatmap)
        self._assert_same_float(actual.dominant_cycle, expected.dominant_cycle)
        self._assert_same_float(actual.sine, expected.sine)
        self._assert_same_float(actual.cosine, expected.cosine)

    def _assert_same_entity_output(self, first: Output, second: Output) -> None:
        self.assertEqual(len(first), 4)
        self.assertEqual(len(second), 4)
        left_heatmap = first[0]
        right_heatmap = second[0]
        self.assertIsInstance(left_heatmap, Heatmap)
        self.assertIsInstance(right_heatmap, Heatmap)
        assert isinstance(left_heatmap, Heatmap)
        assert isinstance(right_heatmap, Heatmap)
        self.assertEqual(left_heatmap.time, right_heatmap.time)
        self.assertEqual(left_heatmap.parameter_first, right_heatmap.parameter_first)
        self.assertEqual(left_heatmap.parameter_last, right_heatmap.parameter_last)
        self.assertEqual(
            left_heatmap.parameter_resolution, right_heatmap.parameter_resolution
        )
        self.assertEqual(left_heatmap.is_empty(), right_heatmap.is_empty())
        if left_heatmap.is_empty():
            self.assertTrue(math.isnan(left_heatmap.value_min))
            self.assertTrue(math.isnan(left_heatmap.value_max))
            self.assertTrue(math.isnan(right_heatmap.value_min))
            self.assertTrue(math.isnan(right_heatmap.value_max))
        else:
            self.assertAlmostEqual(
                left_heatmap.value_min, right_heatmap.value_min, delta=FIXTURE_TOLERANCE
            )
            self.assertAlmostEqual(
                left_heatmap.value_max, right_heatmap.value_max, delta=FIXTURE_TOLERANCE
            )
            self.assertEqual(len(left_heatmap.values), len(right_heatmap.values))
            for left_value, right_value in zip(
                left_heatmap.values, right_heatmap.values
            ):
                self.assertAlmostEqual(
                    left_value, right_value, delta=FIXTURE_TOLERANCE
                )
        for output_index in (1, 2, 3):
            left_scalar = first[output_index]
            right_scalar = second[output_index]
            self.assertIsInstance(left_scalar, Scalar)
            self.assertIsInstance(right_scalar, Scalar)
            assert isinstance(left_scalar, Scalar)
            assert isinstance(right_scalar, Scalar)
            self.assertEqual(left_scalar.time, right_scalar.time)
            if math.isnan(left_scalar.value):
                self.assertTrue(math.isnan(right_scalar.value))
            else:
                self.assertAlmostEqual(
                    left_scalar.value, right_scalar.value, delta=FIXTURE_TOLERANCE
                )

    def test_all_reference_fixture_cases(self) -> None:
        for (
            case_name,
            case_params,
            expected_heatmap,
            expected_min,
            expected_max,
            expected_dc,
            expected_sine,
            expected_cosine,
        ) in REFERENCE_CASES:
            with self.subTest(case=case_name):
                indicator = FilterBankSpectrum(case_params)
                channel_count = case_params.max_period - case_params.min_period + 1
                for sample_index, price in enumerate(data.INPUT_CLOSE):
                    result = indicator.update(price, sample_index)
                    self.assertEqual(
                        result.heatmap.parameter_first, float(case_params.min_period)
                    )
                    self.assertEqual(
                        result.heatmap.parameter_last, float(case_params.max_period)
                    )
                    self.assertEqual(result.heatmap.parameter_resolution, 1.0)
                    if sample_index < indicator.warmup_bars:
                        self.assertFalse(indicator.is_primed())
                        self.assertTrue(result.heatmap.is_empty())
                        self.assertEqual(
                            len(expected_heatmap[sample_index]), channel_count
                        )
                        self.assertTrue(
                            all(
                                math.isnan(cell)
                                for cell in expected_heatmap[sample_index]
                            )
                        )
                        self.assertTrue(math.isnan(expected_min[sample_index]))
                        self.assertTrue(math.isnan(expected_max[sample_index]))
                        self.assertTrue(math.isnan(expected_dc[sample_index]))
                        self.assertTrue(math.isnan(expected_sine[sample_index]))
                        self.assertTrue(math.isnan(expected_cosine[sample_index]))
                        self.assertTrue(math.isnan(result.heatmap.value_min))
                        self.assertTrue(math.isnan(result.heatmap.value_max))
                        self.assertTrue(math.isnan(result.dominant_cycle))
                        self.assertTrue(math.isnan(result.sine))
                        self.assertTrue(math.isnan(result.cosine))
                    else:
                        self.assertTrue(indicator.is_primed())
                        self.assertEqual(len(result.heatmap.values), channel_count)
                        self.assertEqual(
                            len(expected_heatmap[sample_index]), channel_count
                        )
                        self._assert_close(
                            result.heatmap.value_min,
                            expected_min[sample_index],
                            FIXTURE_TOLERANCE,
                        )
                        self._assert_close(
                            result.heatmap.value_max,
                            expected_max[sample_index],
                            FIXTURE_TOLERANCE,
                        )
                        self._assert_close(
                            result.dominant_cycle,
                            expected_dc[sample_index],
                            FIXTURE_TOLERANCE,
                        )
                        self._assert_close(
                            result.sine,
                            expected_sine[sample_index],
                            FIXTURE_TOLERANCE,
                        )
                        self._assert_close(
                            result.cosine,
                            expected_cosine[sample_index],
                            FIXTURE_TOLERANCE,
                        )
                        for channel_index in range(channel_count):
                            self._assert_close(
                                result.heatmap.values[channel_index],
                                expected_heatmap[sample_index][channel_index],
                                FIXTURE_TOLERANCE,
                            )

    def test_matches_independent_article_oracle(self) -> None:
        for (
            case_name,
            case_params,
            _,
            _,
            _,
            _,
            _,
            _,
        ) in REFERENCE_CASES:
            with self.subTest(case=case_name):
                indicator = FilterBankSpectrum(case_params)
                oracle = article_batch_oracle(data.INPUT_CLOSE, case_params)
                for sample_index, (price, wanted) in enumerate(
                    zip(data.INPUT_CLOSE, oracle), 1
                ):
                    result = indicator.update(price, sample_index)
                    state = indicator.state
                    self.assertIsInstance(state, SpectrumState)
                    self.assertIsInstance(result, SpectrumOutput)
                    for actual_scalar, wanted_scalar in zip(state[:7], wanted[:7]):
                        self.assertTrue(
                            math.isclose(
                                actual_scalar,
                                wanted_scalar,
                                rel_tol=ORACLE_TOLERANCE,
                                abs_tol=ORACLE_TOLERANCE,
                            )
                        )
                    for actual_amp, wanted_amp in zip(state.amplitudes, wanted[7]):
                        self.assertTrue(
                            math.isclose(
                                actual_amp,
                                wanted_amp,
                                rel_tol=ORACLE_TOLERANCE,
                                abs_tol=ORACLE_TOLERANCE,
                            )
                        )
                    for actual_db, wanted_db in zip(state.decibels, wanted[8]):
                        self.assertTrue(
                            math.isclose(
                                actual_db,
                                wanted_db,
                                rel_tol=ORACLE_TOLERANCE,
                                abs_tol=ORACLE_TOLERANCE,
                            )
                        )

    def test_mnemonics_metadata_and_descriptor(self) -> None:
        cases = (
            (
                default_params(),
                "fbs(8, 50, 10, 40, 10, 0.15)",
                "fbs-dc(8, 50, 10, 40, 10, 0.15)",
                "fbs-sine(8, 50, 10, 40, 10, 0.15)",
                "fbs-cosine(8, 50, 10, 40, 10, 0.15)",
            ),
            (
                FilterBankSpectrumParams(
                    bar_component=DEFAULT_BAR_COMPONENT,
                    quote_component=DEFAULT_QUOTE_COMPONENT,
                    trade_component=DEFAULT_TRADE_COMPONENT,
                ),
                "fbs(8, 50, 10, 40, 10, 0.15)",
                "fbs-dc(8, 50, 10, 40, 10, 0.15)",
                "fbs-sine(8, 50, 10, 40, 10, 0.15)",
                "fbs-cosine(8, 50, 10, 40, 10, 0.15)",
            ),
            (
                FilterBankSpectrumParams(bar_component=BarComponent.MEDIAN),
                "fbs(8, 50, 10, 40, 10, 0.15, hl/2)",
                "fbs-dc(8, 50, 10, 40, 10, 0.15, hl/2)",
                "fbs-sine(8, 50, 10, 40, 10, 0.15, hl/2)",
                "fbs-cosine(8, 50, 10, 40, 10, 0.15, hl/2)",
            ),
            (
                FilterBankSpectrumParams(quote_component=QuoteComponent.BID),
                "fbs(8, 50, 10, 40, 10, 0.15, b)",
                "fbs-dc(8, 50, 10, 40, 10, 0.15, b)",
                "fbs-sine(8, 50, 10, 40, 10, 0.15, b)",
                "fbs-cosine(8, 50, 10, 40, 10, 0.15, b)",
            ),
            (
                FilterBankSpectrumParams(trade_component=TradeComponent.VOLUME),
                "fbs(8, 50, 10, 40, 10, 0.15, v)",
                "fbs-dc(8, 50, 10, 40, 10, 0.15, v)",
                "fbs-sine(8, 50, 10, 40, 10, 0.15, v)",
                "fbs-cosine(8, 50, 10, 40, 10, 0.15, v)",
            ),
            (
                FilterBankSpectrumParams(
                    bar_component=BarComponent.TYPICAL,
                    quote_component=QuoteComponent.ASK,
                ),
                "fbs(8, 50, 10, 40, 10, 0.15, hlc/3, a)",
                "fbs-dc(8, 50, 10, 40, 10, 0.15, hlc/3, a)",
                "fbs-sine(8, 50, 10, 40, 10, 0.15, hlc/3, a)",
                "fbs-cosine(8, 50, 10, 40, 10, 0.15, hlc/3, a)",
            ),
            (
                FilterBankSpectrumParams(
                    bar_component=BarComponent.OPEN,
                    trade_component=TradeComponent.VOLUME,
                ),
                "fbs(8, 50, 10, 40, 10, 0.15, o, v)",
                "fbs-dc(8, 50, 10, 40, 10, 0.15, o, v)",
                "fbs-sine(8, 50, 10, 40, 10, 0.15, o, v)",
                "fbs-cosine(8, 50, 10, 40, 10, 0.15, o, v)",
            ),
            (
                FilterBankSpectrumParams(
                    quote_component=QuoteComponent.WEIGHTED,
                    trade_component=TradeComponent.VOLUME,
                ),
                "fbs(8, 50, 10, 40, 10, 0.15, (bbs+aas)/(bs+as), v)",
                "fbs-dc(8, 50, 10, 40, 10, 0.15, (bbs+aas)/(bs+as), v)",
                "fbs-sine(8, 50, 10, 40, 10, 0.15, (bbs+aas)/(bs+as), v)",
                "fbs-cosine(8, 50, 10, 40, 10, 0.15, (bbs+aas)/(bs+as), v)",
            ),
            (
                FilterBankSpectrumParams(
                    min_period=10,
                    max_period=30,
                    centroid_min_period=12,
                    highpass_period=40.5,
                    median_length=5,
                    bandwidth=0.10,
                    bar_component=BarComponent.WEIGHTED,
                    quote_component=QuoteComponent.SPREAD_BP,
                    trade_component=TradeComponent.VOLUME,
                ),
                "fbs(10, 30, 12, 40.5, 5, 0.1, hlcc/4, spread bp, v)",
                "fbs-dc(10, 30, 12, 40.5, 5, 0.1, hlcc/4, spread bp, v)",
                "fbs-sine(10, 30, 12, 40.5, 5, 0.1, hlcc/4, spread bp, v)",
                "fbs-cosine(10, 30, 12, 40.5, 5, 0.1, hlcc/4, spread bp, v)",
            ),
        )
        for case_params, want_main, want_dc, want_sine, want_cosine in cases:
            with self.subTest(mnemonic=want_main):
                self.assertEqual(filter_bank_spectrum_mnemonic(case_params), want_main)
                self.assertEqual(
                    filter_bank_spectrum_dominant_cycle_mnemonic(case_params), want_dc
                )
                self.assertEqual(
                    filter_bank_spectrum_sine_mnemonic(case_params), want_sine
                )
                self.assertEqual(
                    filter_bank_spectrum_cosine_mnemonic(case_params), want_cosine
                )
                instance = FilterBankSpectrum(case_params)
                meta = instance.metadata()
                self.assertEqual(meta.identifier, Identifier.FILTER_BANK_SPECTRUM)
                self.assertEqual(meta.mnemonic, want_main)
                self.assertEqual(
                    meta.description, f"Filter bank spectrum {want_main}"
                )
                self.assertEqual(len(meta.outputs), 4)
                self.assertEqual(
                    meta.outputs[0].kind, int(FilterBankSpectrumOutput.VALUE)
                )
                self.assertEqual(meta.outputs[0].shape, Shape.HEATMAP)
                self.assertEqual(meta.outputs[0].mnemonic, want_main)
                self.assertEqual(
                    meta.outputs[1].kind, int(FilterBankSpectrumOutput.DOMINANT_CYCLE)
                )
                self.assertEqual(meta.outputs[1].shape, Shape.SCALAR)
                self.assertEqual(meta.outputs[1].mnemonic, want_dc)
                self.assertEqual(
                    meta.outputs[2].kind, int(FilterBankSpectrumOutput.SINE)
                )
                self.assertEqual(meta.outputs[2].shape, Shape.SCALAR)
                self.assertEqual(meta.outputs[2].mnemonic, want_sine)
                self.assertEqual(
                    meta.outputs[3].kind, int(FilterBankSpectrumOutput.COSINE)
                )
                self.assertEqual(meta.outputs[3].shape, Shape.SCALAR)
                self.assertEqual(meta.outputs[3].mnemonic, want_cosine)

        desc = descriptor_of(Identifier.FILTER_BANK_SPECTRUM)
        self.assertIsNotNone(desc)
        assert desc is not None
        self.assertEqual(desc.family, "John Ehlers")
        self.assertEqual(desc.adaptivity, Adaptivity.ADAPTIVE)
        self.assertEqual(desc.input_requirement, InputRequirement.SCALAR_INPUT)
        self.assertEqual(desc.volume_usage, VolumeUsage.NO_VOLUME)
        self.assertEqual(len(desc.outputs), 4)
        self.assertEqual(desc.outputs[0].role, Role.SPECTRUM)
        self.assertEqual(desc.outputs[0].pane, Pane.OWN)
        self.assertEqual(desc.outputs[1].role, Role.CYCLE_PERIOD)
        self.assertEqual(desc.outputs[1].pane, Pane.OWN)
        self.assertEqual(desc.outputs[2].role, Role.OSCILLATOR)
        self.assertEqual(desc.outputs[2].pane, Pane.OWN)
        self.assertEqual(desc.outputs[3].role, Role.SIGNAL)
        self.assertEqual(desc.outputs[3].pane, Pane.OWN)

    def test_silence_even_median_synthetic_sine_and_edge_behavior(self) -> None:
        for cutoff, expected in ((10, 30.0), (8, 29.0)):
            indicator = FilterBankSpectrum(
                FilterBankSpectrumParams(centroid_min_period=cutoff)
            )
            result = indicator.output
            for _ in range(40):
                result = indicator.update(0.0)
            self.assertEqual(result.heatmap.values, [0.0] * 43)
            self.assertEqual(result.dominant_cycle, expected)
            self.assertEqual(result.sine, 0.0)
            self.assertEqual(result.cosine, 0.0)

        startup = FilterBankSpectrum()
        for wanted_period in (20.0, 20.0, 20.0, 20.0, 15.0, 30.0):
            startup.update(0.0)
            self.assertEqual(startup.state.tuned_period, wanted_period)

        wave_indicator = FilterBankSpectrum()
        tail_periods: list[float] = []
        for step in range(1600):
            result = wave_indicator.update(math.sin(2.0 * math.pi * step / 24.0))
            if step >= 1500:
                tail_periods.append(result.dominant_cycle)
        self.assertLess(max(abs(period - 24.0) for period in tail_periods), 1.0)

    def test_nan_invalid_inputs_defensive_copy_and_reset(self) -> None:
        indicator = FilterBankSpectrum()
        control = FilterBankSpectrum()
        for price in data.INPUT_CLOSE[:80]:
            indicator.update(price)
            control.update(price)

        before_state = indicator.state
        before_output = indicator.output
        before_count = indicator.samples_seen

        missing = indicator.update(math.nan, "missing")
        self.assertTrue(missing.heatmap.is_empty())
        self.assertEqual(missing.heatmap.time, "missing")
        self.assertTrue(math.isnan(missing.dominant_cycle))
        self.assertTrue(math.isnan(missing.sine))
        self.assertTrue(math.isnan(missing.cosine))

        for invalid in (math.inf, -math.inf, True, "100", None, 1e308, 10**400):
            with self.assertRaises(ValueError):
                indicator.update(invalid)  # type: ignore[arg-type]
            self.assertEqual(indicator.state, before_state)
            self.assertIs(indicator.output, before_output)
            self.assertEqual(indicator.samples_seen, before_count)

        self._assert_same_spectrum_output(
            indicator.update(data.INPUT_CLOSE[80]),
            control.update(data.INPUT_CLOSE[80]),
        )

        last_result = indicator.update(100.0)
        control.update(100.0)
        copied_values = last_result.heatmap.values.copy()
        indicator.update(101.0)
        control.update(101.0)
        self.assertEqual(last_result.heatmap.values, copied_values)
        last_result.heatmap.values[0] = -999.0
        self._assert_same_spectrum_output(
            indicator.update(102.0), control.update(102.0)
        )

        indicator.reset()
        fresh = FilterBankSpectrum()
        for price in data.INPUT_CLOSE:
            actual = indicator.update(price)
            expected = fresh.update(price)
            if indicator.is_primed():
                self._assert_same_spectrum_output(actual, expected)
            else:
                self.assertTrue(actual.heatmap.is_empty())

    def test_parameter_validation(self) -> None:
        invalid_params = (
            FilterBankSpectrumParams(min_period=7),
            FilterBankSpectrumParams(min_period=True),  # type: ignore[arg-type]
            FilterBankSpectrumParams(min_period=20, max_period=19),
            FilterBankSpectrumParams(centroid_min_period=7),
            FilterBankSpectrumParams(centroid_min_period=51),
            FilterBankSpectrumParams(highpass_period=4.0),
            FilterBankSpectrumParams(highpass_period=math.inf),
            FilterBankSpectrumParams(median_length=0),
            FilterBankSpectrumParams(median_length=3.0),  # type: ignore[arg-type]
            FilterBankSpectrumParams(bandwidth=0.0),
            FilterBankSpectrumParams(bandwidth=0.51),
            FilterBankSpectrumParams(bandwidth=math.nan),
        )
        for bad_params in invalid_params:
            with self.subTest(bad_params=bad_params), self.assertRaises(ValueError):
                FilterBankSpectrum(bad_params)

    def test_entity_updates_and_factory(self) -> None:
        scalar_ind = FilterBankSpectrum()
        bar_ind = FilterBankSpectrum()
        quote_ind = FilterBankSpectrum()
        trade_ind = FilterBankSpectrum()
        open_ind = FilterBankSpectrum(
            FilterBankSpectrumParams(bar_component=BarComponent.OPEN)
        )
        open_ref = FilterBankSpectrum()

        base_time = datetime.datetime(2026, 1, 1)
        for sample_index in range(len(data.INPUT_CLOSE)):
            timestamp = base_time + datetime.timedelta(days=sample_index)
            close_price = data.INPUT_CLOSE[sample_index]
            open_price = data.INPUT_OPEN[sample_index]
            high_price = data.INPUT_HIGH[sample_index]
            low_price = data.INPUT_LOW[sample_index]

            out_scalar = scalar_ind.update_scalar(Scalar(timestamp, close_price))
            out_bar = bar_ind.update_bar(
                Bar(timestamp, open_price, high_price, low_price, close_price, 1000.0)
            )
            out_quote = quote_ind.update_quote(
                Quote(timestamp, close_price, close_price, 10.0, 10.0)
            )
            out_trade = trade_ind.update_trade(Trade(timestamp, close_price, 10.0))
            self._assert_same_entity_output(out_scalar, out_bar)
            self._assert_same_entity_output(out_scalar, out_quote)
            self._assert_same_entity_output(out_scalar, out_trade)

            out_open_bar = open_ind.update_bar(
                Bar(timestamp, open_price, high_price, low_price, close_price, 1000.0)
            )
            out_open_scalar = open_ref.update_scalar(Scalar(timestamp, open_price))
            self._assert_same_entity_output(out_open_bar, out_open_scalar)

        default_created = create_indicator(Identifier.FILTER_BANK_SPECTRUM, {})
        self.assertEqual(
            default_created.metadata().mnemonic, "fbs(8, 50, 10, 40, 10, 0.15)"
        )

        custom_created = create_indicator(
            Identifier.FILTER_BANK_SPECTRUM,
            {
                "minPeriod": 10,
                "maxPeriod": 30,
                "centroidMinPeriod": 12,
                "highpassPeriod": 40.5,
                "medianLength": 5,
                "bandwidth": 0.10,
                "barComponent": 5,
            },
        )
        self.assertEqual(
            custom_created.metadata().mnemonic,
            "fbs(10, 30, 12, 40.5, 5, 0.1, hl/2)",
        )

        for bad_dict in (
            {"unknownKey": 1},
            {"minPeriod": None},
            {"minPeriod": 7},
            {"centroidMinPeriod": 51},
            {"medianLength": 0},
            {"highpassPeriod": 4.0},
            {"bandwidth": 0.0},
            {"minPeriod": 10, "min_period": 10},
        ):
            with self.assertRaises(ValueError):
                create_indicator(Identifier.FILTER_BANK_SPECTRUM, bad_dict)


if __name__ == "__main__":
    unittest.main()
