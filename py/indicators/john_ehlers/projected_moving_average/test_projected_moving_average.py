"""Unit tests for Ehlers' Projected Moving Average (PMA)."""

from __future__ import annotations

import datetime
import math
import unittest

from py.entities.bar import Bar
from py.entities.bar_component import BarComponent
from py.entities.quote import Quote
from py.entities.quote_component import QuoteComponent
from py.entities.scalar import Scalar
from py.entities.trade import Trade
from py.entities.trade_component import TradeComponent
from py.indicators.core.descriptors import descriptor_of
from py.indicators.core.identifier import Identifier
from py.indicators.core.outputs.shape import Shape
from py.indicators.core.pane import Pane
from py.indicators.core.role import Role
from py.indicators.factory.factory import create_indicator
from py.indicators.john_ehlers.projected_moving_average import (
    ProjectedMovingAverage,
    ProjectedMovingAverageOutput,
    ProjectedMovingAverageParams,
    default_params,
    projected_moving_average_mnemonic,
    projected_moving_average_prediction_mnemonic,
    projected_moving_average_slope_mnemonic,
    projected_moving_average_slope_prediction_mnemonic,
    projected_moving_average_sma_mnemonic,
)
from py.indicators.john_ehlers.projected_moving_average import test_testdata as testdata

TOLERANCE: float = 5e-13

REFERENCE_CASES: tuple[
    tuple[int, list[float], list[float], list[float], list[float], list[float]], ...
] = (
    (
        2,
        testdata.EXPECTED_L2_PMA,
        testdata.EXPECTED_L2_SLOPE,
        testdata.EXPECTED_L2_PREDICTION,
        testdata.EXPECTED_L2_SLOPE_PREDICTION,
        testdata.EXPECTED_L2_SMA,
    ),
    (
        3,
        testdata.EXPECTED_L3_PMA,
        testdata.EXPECTED_L3_SLOPE,
        testdata.EXPECTED_L3_PREDICTION,
        testdata.EXPECTED_L3_SLOPE_PREDICTION,
        testdata.EXPECTED_L3_SMA,
    ),
    (
        4,
        testdata.EXPECTED_L4_PMA,
        testdata.EXPECTED_L4_SLOPE,
        testdata.EXPECTED_L4_PREDICTION,
        testdata.EXPECTED_L4_SLOPE_PREDICTION,
        testdata.EXPECTED_L4_SMA,
    ),
    (
        5,
        testdata.EXPECTED_L5_PMA,
        testdata.EXPECTED_L5_SLOPE,
        testdata.EXPECTED_L5_PREDICTION,
        testdata.EXPECTED_L5_SLOPE_PREDICTION,
        testdata.EXPECTED_L5_SMA,
    ),
    (
        8,
        testdata.EXPECTED_L8_PMA,
        testdata.EXPECTED_L8_SLOPE,
        testdata.EXPECTED_L8_PREDICTION,
        testdata.EXPECTED_L8_SLOPE_PREDICTION,
        testdata.EXPECTED_L8_SMA,
    ),
    (
        14,
        testdata.EXPECTED_L14_PMA,
        testdata.EXPECTED_L14_SLOPE,
        testdata.EXPECTED_L14_PREDICTION,
        testdata.EXPECTED_L14_SLOPE_PREDICTION,
        testdata.EXPECTED_L14_SMA,
    ),
    (
        20,
        testdata.EXPECTED_L20_PMA,
        testdata.EXPECTED_L20_SLOPE,
        testdata.EXPECTED_L20_PREDICTION,
        testdata.EXPECTED_L20_SLOPE_PREDICTION,
        testdata.EXPECTED_L20_SMA,
    ),
    (
        30,
        testdata.EXPECTED_L30_PMA,
        testdata.EXPECTED_L30_SLOPE,
        testdata.EXPECTED_L30_PREDICTION,
        testdata.EXPECTED_L30_SLOPE_PREDICTION,
        testdata.EXPECTED_L30_SMA,
    ),
    (
        60,
        testdata.EXPECTED_L60_PMA,
        testdata.EXPECTED_L60_SLOPE,
        testdata.EXPECTED_L60_PREDICTION,
        testdata.EXPECTED_L60_SLOPE_PREDICTION,
        testdata.EXPECTED_L60_SMA,
    ),
    (
        100,
        testdata.EXPECTED_L100_PMA,
        testdata.EXPECTED_L100_SLOPE,
        testdata.EXPECTED_L100_PREDICTION,
        testdata.EXPECTED_L100_SLOPE_PREDICTION,
        testdata.EXPECTED_L100_SMA,
    ),
    (
        200,
        testdata.EXPECTED_L200_PMA,
        testdata.EXPECTED_L200_SLOPE,
        testdata.EXPECTED_L200_PREDICTION,
        testdata.EXPECTED_L200_SLOPE_PREDICTION,
        testdata.EXPECTED_L200_SMA,
    ),
    (
        252,
        testdata.EXPECTED_L252_PMA,
        testdata.EXPECTED_L252_SLOPE,
        testdata.EXPECTED_L252_PREDICTION,
        testdata.EXPECTED_L252_SLOPE_PREDICTION,
        testdata.EXPECTED_L252_SMA,
    ),
)


class TestProjectedMovingAverage(unittest.TestCase):
    """Verify ProjectedMovingAverage against reference vectors and contracts."""

    def _assert_series(
        self,
        actual: list[float],
        expected: list[float],
        label: str,
    ) -> None:
        self.assertEqual(len(actual), len(expected), label)
        for bar_index, (actual_value, expected_value) in enumerate(
            zip(actual, expected)
        ):
            if math.isnan(expected_value):
                self.assertTrue(
                    math.isnan(actual_value),
                    f"{label}[{bar_index}]: expected NaN, got {actual_value}",
                )
            else:
                self.assertTrue(
                    math.isfinite(actual_value),
                    f"{label}[{bar_index}]: expected finite {expected_value}, got {actual_value}",
                )
                scale = max(1.0, abs(expected_value))
                self.assertAlmostEqual(
                    actual_value,
                    expected_value,
                    delta=TOLERANCE * scale,
                    msg=f"{label}[{bar_index}]",
                )

    def test_all_reference_lengths_and_staged_priming(self) -> None:
        for (
            length,
            expected_pma,
            expected_slope,
            expected_prediction,
            expected_slope_prediction,
            expected_sma,
        ) in REFERENCE_CASES:
            with self.subTest(length=length):
                indicator = ProjectedMovingAverage(
                    ProjectedMovingAverageParams(length=length)
                )
                self.assertEqual(indicator.length, length)
                self.assertEqual(indicator.warmup_bars, length - 1)
                self.assertEqual(indicator.prediction_warmup_bars, length + 1)
                self.assertEqual(indicator.slope_prediction_warmup_bars, length + 3)

                actual_pma: list[float] = []
                actual_slope: list[float] = []
                actual_prediction: list[float] = []
                actual_slope_prediction: list[float] = []
                actual_sma: list[float] = []

                for bar_index, close_price in enumerate(testdata.INPUT_CLOSE):
                    computed = indicator.update(close_price)
                    actual_pma.append(computed.pma)
                    actual_slope.append(computed.slope)
                    actual_prediction.append(computed.prediction)
                    actual_slope_prediction.append(computed.slope_prediction)
                    actual_sma.append(computed.sma)

                    self.assertEqual(indicator.is_primed(), bar_index >= length - 1)
                    self.assertEqual(
                        indicator.is_prediction_primed(), bar_index >= length + 1
                    )
                    self.assertEqual(
                        indicator.is_slope_prediction_primed(),
                        bar_index >= length + 3,
                    )

                self._assert_series(actual_pma, expected_pma, f"L{length}_PMA")
                self._assert_series(actual_slope, expected_slope, f"L{length}_SLOPE")
                self._assert_series(
                    actual_prediction, expected_prediction, f"L{length}_PREDICTION"
                )
                self._assert_series(
                    actual_slope_prediction,
                    expected_slope_prediction,
                    f"L{length}_SLOPE_PREDICTION",
                )
                self._assert_series(actual_sma, expected_sma, f"L{length}_SMA")

    def test_mnemonics_metadata_and_descriptor(self) -> None:
        defaults = default_params()
        self.assertEqual(defaults.length, 20)
        self.assertEqual(projected_moving_average_mnemonic(defaults), "pma(20)")
        self.assertEqual(
            projected_moving_average_slope_mnemonic(defaults), "pma-slope(20)"
        )
        self.assertEqual(
            projected_moving_average_prediction_mnemonic(defaults), "pma-pred(20)"
        )
        self.assertEqual(
            projected_moving_average_slope_prediction_mnemonic(defaults),
            "pma-slope-pred(20)",
        )
        self.assertEqual(
            projected_moving_average_sma_mnemonic(defaults), "pma-sma(20)"
        )

        component_cases = (
            (ProjectedMovingAverageParams(length=14), "pma(14)"),
            (
                ProjectedMovingAverageParams(
                    length=14, bar_component=BarComponent.MEDIAN
                ),
                "pma(14, hl/2)",
            ),
            (
                ProjectedMovingAverageParams(
                    length=14, quote_component=QuoteComponent.WEIGHTED
                ),
                "pma(14, (bbs+aas)/(bs+as))",
            ),
            (
                ProjectedMovingAverageParams(
                    length=14, trade_component=TradeComponent.VOLUME
                ),
                "pma(14, v)",
            ),
            (
                ProjectedMovingAverageParams(
                    length=14,
                    bar_component=BarComponent.TYPICAL,
                    quote_component=QuoteComponent.ASK,
                ),
                "pma(14, hlc/3, a)",
            ),
            (
                ProjectedMovingAverageParams(
                    length=14,
                    bar_component=BarComponent.OPEN,
                    quote_component=QuoteComponent.BID,
                    trade_component=TradeComponent.VOLUME,
                ),
                "pma(14, o, b, v)",
            ),
        )
        for case_params, expected_mnemonic in component_cases:
            self.assertEqual(
                projected_moving_average_mnemonic(case_params), expected_mnemonic
            )

        indicator = ProjectedMovingAverage.create_default()
        meta = indicator.metadata()
        self.assertEqual(meta.identifier, Identifier.PROJECTED_MOVING_AVERAGE)
        self.assertEqual(meta.mnemonic, "pma(20)")
        self.assertEqual(meta.description, "Projected moving average pma(20)")
        self.assertEqual(len(meta.outputs), 5)

        expected_outputs = (
            (
                ProjectedMovingAverageOutput.VALUE,
                "pma(20)",
                "Projected moving average pma(20)",
            ),
            (
                ProjectedMovingAverageOutput.SLOPE,
                "pma-slope(20)",
                "Projected moving average slope pma-slope(20)",
            ),
            (
                ProjectedMovingAverageOutput.PREDICTION,
                "pma-pred(20)",
                "Projected moving average prediction pma-pred(20)",
            ),
            (
                ProjectedMovingAverageOutput.SLOPE_PREDICTION,
                "pma-slope-pred(20)",
                "Projected moving average slope prediction pma-slope-pred(20)",
            ),
            (
                ProjectedMovingAverageOutput.SMA,
                "pma-sma(20)",
                "Projected moving average SMA pma-sma(20)",
            ),
        )
        for expected_kind, expected_mn, expected_desc in expected_outputs:
            output_meta = meta.outputs[int(expected_kind)]
            self.assertEqual(output_meta.kind, int(expected_kind))
            self.assertEqual(output_meta.shape, Shape.SCALAR)
            self.assertEqual(output_meta.mnemonic, expected_mn)
            self.assertEqual(output_meta.description, expected_desc)

        desc = descriptor_of(Identifier.PROJECTED_MOVING_AVERAGE)
        self.assertIsNotNone(desc)
        assert desc is not None
        self.assertEqual(desc.family, "John Ehlers")
        self.assertEqual(len(desc.outputs), 5)
        self.assertEqual(desc.outputs[0].role, Role.SMOOTHER)
        self.assertEqual(desc.outputs[0].pane, Pane.PRICE)
        self.assertEqual(desc.outputs[1].role, Role.OSCILLATOR)
        self.assertEqual(desc.outputs[1].pane, Pane.OWN)
        self.assertEqual(desc.outputs[2].role, Role.FORECAST)
        self.assertEqual(desc.outputs[2].pane, Pane.PRICE)
        self.assertEqual(desc.outputs[3].role, Role.SIGNAL)
        self.assertEqual(desc.outputs[3].pane, Pane.OWN)
        self.assertEqual(desc.outputs[4].role, Role.SMOOTHER)
        self.assertEqual(desc.outputs[4].pane, Pane.PRICE)

    def test_analytic_constant_and_linear_ramp(self) -> None:
        for length in (2, 20, 200):
            indicator = ProjectedMovingAverage(
                ProjectedMovingAverageParams(length=length)
            )
            for _ in range(length + 5):
                computed = indicator.update(-10.0)
            self.assertAlmostEqual(computed.pma, -10.0, delta=1e-13)
            self.assertAlmostEqual(computed.slope, 0.0, delta=1e-13)
            self.assertAlmostEqual(computed.prediction, -10.0, delta=1e-13)
            self.assertAlmostEqual(computed.slope_prediction, 0.0, delta=1e-13)
            self.assertAlmostEqual(computed.sma, -10.0, delta=1e-13)

        for length in (2, 3, 20):
            indicator = ProjectedMovingAverage(
                ProjectedMovingAverageParams(length=length)
            )
            step = 2.5
            base = 50.0
            for bar_index in range(length + 5):
                current_price = base + step * bar_index
                computed = indicator.update(current_price)
            self.assertAlmostEqual(
                computed.pma, current_price + 0.5 * step, delta=1e-12
            )
            self.assertAlmostEqual(computed.slope, step, delta=1e-12)
            self.assertAlmostEqual(
                computed.prediction, current_price + 0.5 * step, delta=1e-12
            )
            self.assertAlmostEqual(computed.slope_prediction, step, delta=1e-12)

    def test_entity_updates_reset_and_validation(self) -> None:
        for bad_length in (0, 1, -2, 2.5, 20.0, True, False):
            with self.assertRaises(ValueError):
                ProjectedMovingAverage(
                    ProjectedMovingAverageParams(length=bad_length)  # type: ignore[arg-type]
                )

        reference = ProjectedMovingAverage.create_default()
        candidate = ProjectedMovingAverage.create_default()
        for close_price in testdata.INPUT_CLOSE[:80]:
            reference.update(close_price)
            candidate.update(close_price)

        missing = candidate.update(math.nan)
        self.assertTrue(all(math.isnan(field) for field in missing))
        for bad_sample in (math.inf, -math.inf, True, "91.5"):
            with self.assertRaises(ValueError):
                candidate.update(bad_sample)  # type: ignore[arg-type]

        for close_price in testdata.INPUT_CLOSE[80:]:
            expected_step = reference.update(close_price)
            actual_step = candidate.update(close_price)
            for field_index in range(5):
                if math.isnan(expected_step[field_index]):
                    self.assertTrue(math.isnan(actual_step[field_index]))
                else:
                    self.assertAlmostEqual(
                        actual_step[field_index],
                        expected_step[field_index],
                        delta=1e-14,
                    )

        candidate.reset()
        self.assertFalse(candidate.is_primed())
        self.assertFalse(candidate.is_prediction_primed())
        self.assertFalse(candidate.is_slope_prediction_primed())
        self.assertEqual(candidate.samples_seen, 0)

        replayed_pma = [candidate.update(price).pma for price in testdata.INPUT_CLOSE]
        self._assert_series(replayed_pma, testdata.EXPECTED_L20_PMA, "reset_replay")

        timestamp = datetime.datetime(2025, 3, 1, 0, 0, 0)
        bar_indicator = ProjectedMovingAverage(
            ProjectedMovingAverageParams(length=5, bar_component=BarComponent.MEDIAN)
        )
        direct_indicator = ProjectedMovingAverage(ProjectedMovingAverageParams(length=5))
        for bar_index in range(12):
            bar = Bar(
                time=timestamp,
                open=testdata.INPUT_OPEN[bar_index],
                high=testdata.INPUT_HIGH[bar_index],
                low=testdata.INPUT_LOW[bar_index],
                close=testdata.INPUT_CLOSE[bar_index],
                volume=1000.0,
            )
            bar_outputs = bar_indicator.update_bar(bar)
            direct_outputs = direct_indicator.update(bar.median())
            self.assertEqual(len(bar_outputs), 5)
            for out_index in range(5):
                scalar_item = bar_outputs[out_index]
                assert isinstance(scalar_item, Scalar)
                if math.isnan(direct_outputs[out_index]):
                    self.assertTrue(math.isnan(scalar_item.value))
                else:
                    self.assertAlmostEqual(
                        scalar_item.value, direct_outputs[out_index], delta=1e-14
                    )

        entity_indicator = ProjectedMovingAverage(ProjectedMovingAverageParams(length=2))
        self.assertEqual(
            len(entity_indicator.update_scalar(Scalar(timestamp, 100.0))), 5
        )
        self.assertEqual(
            len(entity_indicator.update_quote(Quote(timestamp, 101.0, 103.0, 10.0, 10.0))),
            5,
        )
        self.assertEqual(
            len(entity_indicator.update_trade(Trade(timestamp, 104.0, 5.0))), 5
        )
        self.assertTrue(entity_indicator.is_primed())

    def test_factory_registration(self) -> None:
        default_instance = create_indicator(Identifier.PROJECTED_MOVING_AVERAGE, {})
        self.assertEqual(default_instance.metadata().mnemonic, "pma(20)")
        self.assertEqual(len(default_instance.metadata().outputs), 5)

        custom_instance = create_indicator(
            Identifier.PROJECTED_MOVING_AVERAGE,
            {"length": 14, "barComponent": int(BarComponent.MEDIAN)},
        )
        self.assertEqual(custom_instance.metadata().mnemonic, "pma(14, hl/2)")

        for invalid_payload in (
            {"length": 1},
            {"length": 20.5},
            {"length": True},
            {"length": None},
            {"unknown": 5},
        ):
            with self.assertRaises(ValueError):
                create_indicator(Identifier.PROJECTED_MOVING_AVERAGE, invalid_payload)


if __name__ == "__main__":
    unittest.main()
