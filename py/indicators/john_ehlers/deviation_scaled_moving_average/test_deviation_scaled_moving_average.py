"""Unit tests for Ehlers' Deviation-Scaled Moving Average (DSMA) indicator."""

from __future__ import annotations

from datetime import datetime, timezone
import math
import unittest

from py.entities.bar import Bar
from py.entities.bar_component import BarComponent
from py.entities.quote import Quote
from py.entities.quote_component import QuoteComponent
from py.entities.scalar import Scalar
from py.entities.trade import Trade
from py.entities.trade_component import TradeComponent
from py.indicators.core.identifier import Identifier
from py.indicators.core.outputs.shape import Shape
from py.indicators.john_ehlers.deviation_scaled_moving_average import (
    DeviationScaledMovingAverage,
    DeviationScaledMovingAverageOutput,
    DeviationScaledMovingAverageParams,
    Output,
    Params,
    default_params,
    deviation_scaled_moving_average_mnemonic,
)
from py.indicators.john_ehlers.deviation_scaled_moving_average.test_testdata import (
    EXPECTED_P1,
    EXPECTED_P2,
    EXPECTED_P3,
    EXPECTED_P5,
    EXPECTED_P8,
    EXPECTED_P10,
    EXPECTED_P14,
    EXPECTED_P20,
    EXPECTED_P24,
    EXPECTED_P25,
    EXPECTED_P26,
    EXPECTED_P30,
    EXPECTED_P40,
    EXPECTED_P50,
    EXPECTED_P80,
    EXPECTED_P100,
    EXPECTED_P200,
    EXPECTED_P249,
    EXPECTED_P250,
    EXPECTED_P251,
    INPUT_CLOSE,
    INPUT_HIGH,
    INPUT_LOW,
    INPUT_OPEN,
)

TOLERANCE: float = 5e-13

REFERENCE_FIXTURES: tuple[tuple[int, list[float]], ...] = (
    (40, EXPECTED_P40),
    (1, EXPECTED_P1),
    (2, EXPECTED_P2),
    (3, EXPECTED_P3),
    (5, EXPECTED_P5),
    (8, EXPECTED_P8),
    (10, EXPECTED_P10),
    (14, EXPECTED_P14),
    (20, EXPECTED_P20),
    (24, EXPECTED_P24),
    (25, EXPECTED_P25),
    (26, EXPECTED_P26),
    (30, EXPECTED_P30),
    (50, EXPECTED_P50),
    (80, EXPECTED_P80),
    (100, EXPECTED_P100),
    (200, EXPECTED_P200),
    (249, EXPECTED_P249),
    (250, EXPECTED_P250),
    (251, EXPECTED_P251),
)


class TestDeviationScaledMovingAverage(unittest.TestCase):
    """Verifies DeviationScaledMovingAverage against all 20 fixtures and standards."""

    def assertValueClose(
        self,
        actual: float,
        expected: float,
        tolerance: float = TOLERANCE,
        message: str = "",
    ) -> None:
        if math.isnan(expected):
            self.assertTrue(math.isnan(actual), message or f"expected NaN, got {actual}")
            return
        self.assertFalse(math.isnan(actual), message or f"expected {expected}, got NaN")
        scale = max(abs(actual), abs(expected))
        allowed_delta = max(tolerance, tolerance * scale)
        self.assertAlmostEqual(actual, expected, delta=allowed_delta, msg=message)

    def assertSeriesClose(
        self,
        actual: list[float],
        expected: list[float],
        tolerance: float = TOLERANCE,
    ) -> None:
        self.assertEqual(len(actual), len(expected))
        for index, (got_value, want_value) in enumerate(zip(actual, expected)):
            self.assertValueClose(
                got_value,
                want_value,
                tolerance=tolerance,
                message=f"mismatch at bar {index}: got {got_value}, want {want_value}",
            )

    def test_all_twenty_reference_fixtures(self) -> None:
        self.assertEqual(len(INPUT_CLOSE), 252)
        for period, expected_series in REFERENCE_FIXTURES:
            with self.subTest(period=period):
                indicator = DeviationScaledMovingAverage(Params(period=period))
                self.assertEqual(indicator.period, period)
                self.assertEqual(indicator.smooth_period, 0.5 * period)
                self.assertEqual(indicator.warmup_bars, period + 1)
                self.assertFalse(indicator.is_primed())
                self.assertTrue(math.isnan(indicator.value))

                expected_nan_prefix = min(period + 1, len(INPUT_CLOSE))
                outputs: list[float] = []
                for index, close_price in enumerate(INPUT_CLOSE):
                    computed = indicator.update(close_price)
                    outputs.append(computed)
                    if index < expected_nan_prefix:
                        self.assertFalse(indicator.is_primed())
                        self.assertTrue(math.isnan(computed))
                        self.assertTrue(math.isnan(indicator.value))
                    else:
                        self.assertTrue(indicator.is_primed())
                        self.assertTrue(math.isfinite(computed))
                        self.assertEqual(indicator.value, computed)

                self.assertSeriesClose(outputs, expected_series)

    def test_default_constructor_matches_p40(self) -> None:
        default_indicator = DeviationScaledMovingAverage.create_default()
        self.assertEqual(default_indicator.period, 40)
        self.assertSeriesClose(
            [default_indicator.update(price) for price in INPUT_CLOSE],
            EXPECTED_P40,
        )

    def test_mnemonics_and_components(self) -> None:
        cases = (
            (default_params(), "dsma(40)"),
            (DeviationScaledMovingAverageParams(period=20), "dsma(20)"),
            (
                DeviationScaledMovingAverageParams(
                    period=40,
                    bar_component=BarComponent.CLOSE,
                    quote_component=QuoteComponent.MID,
                    trade_component=TradeComponent.PRICE,
                ),
                "dsma(40)",
            ),
            (
                DeviationScaledMovingAverageParams(
                    period=14,
                    bar_component=BarComponent.MEDIAN,
                ),
                "dsma(14, hl/2)",
            ),
            (
                DeviationScaledMovingAverageParams(
                    period=14,
                    quote_component=QuoteComponent.BID,
                ),
                "dsma(14, b)",
            ),
            (
                DeviationScaledMovingAverageParams(
                    period=14,
                    trade_component=TradeComponent.VOLUME,
                ),
                "dsma(14, v)",
            ),
            (
                DeviationScaledMovingAverageParams(
                    period=14,
                    bar_component=BarComponent.OPEN,
                    quote_component=QuoteComponent.ASK,
                ),
                "dsma(14, o, a)",
            ),
            (
                DeviationScaledMovingAverageParams(
                    period=14,
                    bar_component=BarComponent.TYPICAL,
                    trade_component=TradeComponent.VOLUME,
                ),
                "dsma(14, hlc/3, v)",
            ),
            (
                DeviationScaledMovingAverageParams(
                    period=14,
                    quote_component=QuoteComponent.WEIGHTED_MID,
                    trade_component=TradeComponent.VOLUME,
                ),
                "dsma(14, (bas+abs)/(bs+as), v)",
            ),
            (
                DeviationScaledMovingAverageParams(
                    period=14,
                    bar_component=BarComponent.WEIGHTED,
                    quote_component=QuoteComponent.SPREAD_BP,
                    trade_component=TradeComponent.VOLUME,
                ),
                "dsma(14, hlcc/4, spread bp, v)",
            ),
        )
        for params_value, expected_mnemonic in cases:
            with self.subTest(expected=expected_mnemonic):
                self.assertEqual(
                    deviation_scaled_moving_average_mnemonic(params_value),
                    expected_mnemonic,
                )
                indicator = DeviationScaledMovingAverage(params_value)
                self.assertEqual(indicator.mnemonic, expected_mnemonic)
                self.assertEqual(
                    indicator.description,
                    f"Deviation-Scaled Moving Average {expected_mnemonic}",
                )

    def test_metadata_and_output_enum(self) -> None:
        self.assertEqual(Output.VALUE, 0)
        self.assertEqual(DeviationScaledMovingAverageOutput.VALUE, 0)
        indicator = DeviationScaledMovingAverage(
            DeviationScaledMovingAverageParams(
                period=25,
                bar_component=BarComponent.MEDIAN,
            )
        )
        meta = indicator.metadata()
        self.assertEqual(meta.identifier, Identifier.DEVIATION_SCALED_MOVING_AVERAGE)
        self.assertEqual(meta.mnemonic, "dsma(25, hl/2)")
        self.assertEqual(
            meta.description,
            "Deviation-Scaled Moving Average dsma(25, hl/2)",
        )
        self.assertEqual(len(meta.outputs), 1)
        self.assertEqual(meta.outputs[0].kind, DeviationScaledMovingAverageOutput.VALUE)
        self.assertEqual(meta.outputs[0].shape, Shape.SCALAR)
        self.assertEqual(meta.outputs[0].mnemonic, "dsma(25, hl/2)")
        self.assertEqual(
            meta.outputs[0].description,
            "Deviation-Scaled Moving Average dsma(25, hl/2)",
        )

    def test_entity_updates_scalar_bar_quote_trade(self) -> None:
        timestamp = datetime(2026, 1, 1, tzinfo=timezone.utc)
        bar_indicator = DeviationScaledMovingAverage(
            DeviationScaledMovingAverageParams(
                period=10,
                bar_component=BarComponent.MEDIAN,
                quote_component=QuoteComponent.ASK,
                trade_component=TradeComponent.VOLUME,
            )
        )
        direct_indicator = DeviationScaledMovingAverage(
            DeviationScaledMovingAverageParams(period=10)
        )
        for index in range(30):
            bar = Bar(
                timestamp,
                INPUT_OPEN[index],
                INPUT_HIGH[index],
                INPUT_LOW[index],
                INPUT_CLOSE[index],
                1000.0 + index,
            )
            bar_out = bar_indicator.update_bar(bar)
            expected = direct_indicator.update(bar.median())
            self.assertEqual(len(bar_out), 1)
            self.assertEqual(bar_out[0].time, timestamp)
            self.assertValueClose(bar_out[0].value, expected)

        scalar_indicator = DeviationScaledMovingAverage(
            DeviationScaledMovingAverageParams(period=5)
        )
        quote_indicator = DeviationScaledMovingAverage(
            DeviationScaledMovingAverageParams(
                period=5,
                quote_component=QuoteComponent.ASK,
            )
        )
        trade_indicator = DeviationScaledMovingAverage(
            DeviationScaledMovingAverageParams(
                period=5,
                trade_component=TradeComponent.VOLUME,
            )
        )
        for index in range(15):
            sample_price = INPUT_CLOSE[index]
            scalar_out = scalar_indicator.update_scalar(Scalar(timestamp, sample_price))
            quote_out = quote_indicator.update_quote(
                Quote(timestamp, sample_price - 0.5, sample_price, 10.0, 20.0)
            )
            trade_out = trade_indicator.update_trade(
                Trade(timestamp, 100.0, sample_price)
            )
            self.assertValueClose(scalar_out[0].value, EXPECTED_P5[index])
            self.assertValueClose(quote_out[0].value, EXPECTED_P5[index])
            self.assertValueClose(trade_out[0].value, EXPECTED_P5[index])

    def test_startup_and_prepublic_recursion(self) -> None:
        indicator = DeviationScaledMovingAverage(
            DeviationScaledMovingAverageParams(period=5)
        )
        prices = [10.0, 11.0, 14.0, 13.0, 16.0, 15.0, 18.0, 17.0]
        self.assertTrue(math.isnan(indicator.update(prices[0])))
        self.assertTrue(all(math.isnan(field) for field in indicator.state))
        self.assertTrue(math.isnan(indicator.update(prices[1])))
        self.assertTrue(all(math.isnan(field) for field in indicator.state))

        self.assertTrue(math.isnan(indicator.update(prices[2])))
        self.assertEqual(indicator.state.zeros, 4.0)
        self.assertGreater(indicator.state.filtered, 0.0)
        self.assertAlmostEqual(
            indicator.state.rms,
            indicator.state.filtered / math.sqrt(5.0),
            delta=1e-13,
        )
        self.assertAlmostEqual(
            indicator.state.scaled_filtered,
            math.sqrt(5.0),
            delta=1e-13,
        )
        self.assertAlmostEqual(
            indicator.state.alpha,
            math.sqrt(5.0),
            delta=1e-13,
        )
        self.assertAlmostEqual(
            indicator.state.recursive_dsma,
            indicator.state.alpha * prices[2],
            delta=1e-13,
        )
        self.assertTrue(math.isnan(indicator.state.dsma))

        for sample_price in prices[3:6]:
            self.assertTrue(math.isnan(indicator.update(sample_price)))
            self.assertFalse(indicator.is_primed())
            self.assertTrue(math.isfinite(indicator.state.recursive_dsma))

        primed_value = indicator.update(prices[6])
        self.assertTrue(indicator.is_primed())
        self.assertEqual(primed_value, indicator.state.recursive_dsma)
        self.assertEqual(primed_value, indicator.state.dsma)

    def test_constant_nyquist_zero_rms_retention_and_ramp(self) -> None:
        constant_ind = DeviationScaledMovingAverage(
            DeviationScaledMovingAverageParams(period=5)
        )
        constant_values = [constant_ind.update(100.0) for _ in range(12)]
        self.assertTrue(all(math.isnan(entry) for entry in constant_values[:6]))
        self.assertEqual(constant_values[6:], [0.0] * 6)

        nyquist_ind = DeviationScaledMovingAverage(
            DeviationScaledMovingAverageParams(period=5)
        )
        nyquist_values = [
            nyquist_ind.update(100.0 + (-1.0 if step % 2 else 1.0))
            for step in range(12)
        ]
        self.assertEqual(nyquist_values[6:], [0.0] * 6)

        period_one = DeviationScaledMovingAverage(
            DeviationScaledMovingAverageParams(period=1)
        )
        period_one_values = [period_one.update(price) for price in (1.0, 2.0, 4.0, 8.0, 16.0)]
        self.assertTrue(all(math.isnan(entry) for entry in period_one_values[:2]))
        self.assertEqual(period_one_values[2:], [20.0, -40.0, 240.0])
        self.assertEqual(period_one.state.alpha, 5.0)

        zero_rms_ind = DeviationScaledMovingAverage(
            DeviationScaledMovingAverageParams(period=2)
        )
        for sample_price in (10.0, 10.0, 10.0, 10.0):
            zero_rms_ind.update(sample_price)
        zero_rms_ind._scaled = -0.25
        zero_rms_ind._dsma = 8.0
        self.assertEqual(zero_rms_ind.update(10.0), 9.25)
        self.assertEqual(zero_rms_ind.state.rms, 0.0)
        self.assertEqual(zero_rms_ind.state.scaled_filtered, -0.25)
        self.assertEqual(zero_rms_ind.state.alpha, 0.625)

        underflow_ind = DeviationScaledMovingAverage(
            DeviationScaledMovingAverageParams(period=1)
        )
        for sample_price in (0.0, 0.0, 1e-200):
            underflow_ind.update(sample_price)
        self.assertEqual(underflow_ind.state.rms, 0.0)
        self.assertEqual(underflow_ind.state.scaled_filtered, 0.0)

        ramp_ind = DeviationScaledMovingAverage(
            DeviationScaledMovingAverageParams(period=10)
        )
        for step in range(300):
            ramp_ind.update(50.0 + 1.25 * step)
        self.assertAlmostEqual(ramp_ind.state.zeros, 2.5, delta=1e-13)
        self.assertAlmostEqual(ramp_ind.state.filtered, 2.5, delta=1e-11)
        self.assertAlmostEqual(ramp_ind.state.rms, 2.5, delta=1e-11)
        self.assertAlmostEqual(ramp_ind.state.alpha, 0.5, delta=1e-11)

    def test_alpha_boundary_scale_symmetry_nan_skip_and_reset(self) -> None:
        boundary = DeviationScaledMovingAverage(
            DeviationScaledMovingAverageParams(period=25)
        )
        self.assertEqual(boundary.smooth_period, 12.5)
        for sample_price in (10.0, 10.0, 14.0):
            boundary.update(sample_price)
        self.assertAlmostEqual(boundary.state.alpha, 1.0, delta=1e-13)
        for sample_price in INPUT_CLOSE:
            boundary.update(sample_price)
            if boundary.is_primed():
                self.assertLessEqual(boundary.state.alpha, 1.0 + 1e-15)

        baseline = DeviationScaledMovingAverage(
            DeviationScaledMovingAverageParams(period=14)
        )
        scaled = DeviationScaledMovingAverage(
            DeviationScaledMovingAverageParams(period=14)
        )
        negated = DeviationScaledMovingAverage(
            DeviationScaledMovingAverageParams(period=14)
        )
        factor = 3.5
        base_out = [baseline.update(price) for price in INPUT_CLOSE]
        scaled_out = [scaled.update(factor * price) for price in INPUT_CLOSE]
        negated_out = [negated.update(-price) for price in INPUT_CLOSE]
        self.assertSeriesClose(scaled_out, [factor * entry for entry in base_out])
        self.assertSeriesClose(negated_out, [-entry for entry in base_out])
        self.assertAlmostEqual(scaled.state.alpha, baseline.state.alpha, delta=1e-13)
        self.assertAlmostEqual(negated.state.alpha, baseline.state.alpha, delta=1e-13)

        nan_ind = DeviationScaledMovingAverage(
            DeviationScaledMovingAverageParams(period=10)
        )
        collected: list[float] = []
        for index, sample_price in enumerate(INPUT_CLOSE):
            if index in (0, 1, 2, 10, 11, 50):
                self.assertTrue(math.isnan(nan_ind.update(math.nan)))
            collected.append(nan_ind.update(sample_price))
        self.assertSeriesClose(collected, EXPECTED_P10)

        nan_ind.reset()
        self.assertFalse(nan_ind.is_primed())
        self.assertEqual(nan_ind.samples_seen, 0)
        self.assertTrue(math.isnan(nan_ind.value))
        self.assertTrue(all(math.isnan(field) for field in nan_ind.state))
        self.assertSeriesClose(
            [nan_ind.update(price) for price in INPUT_CLOSE],
            EXPECTED_P10,
        )

    def test_invalid_parameters_and_overflow_rejection(self) -> None:
        for bad_period in (True, False, 0, -1, 40.0, 8.5, math.nan, math.inf, 10**300):
            with self.subTest(bad_period=bad_period):
                with self.assertRaises(ValueError):
                    DeviationScaledMovingAverage(
                        DeviationScaledMovingAverageParams(period=bad_period)  # type: ignore[arg-type]
                    )

        indicator = DeviationScaledMovingAverage.create_default()
        collected = [indicator.update(price) for price in INPUT_CLOSE[:15]]
        for bad_sample in (math.inf, -math.inf, True, False, "100"):
            with self.assertRaises(ValueError):
                indicator.update(bad_sample)  # type: ignore[arg-type]
        collected.extend(indicator.update(price) for price in INPUT_CLOSE[15:])
        self.assertSeriesClose(collected, EXPECTED_P40)

        overflow_diff = DeviationScaledMovingAverage(
            DeviationScaledMovingAverageParams(period=40)
        )
        overflow_diff.update(-1e308)
        overflow_diff.update(0.0)
        with self.assertRaises(ValueError):
            overflow_diff.update(1e308)
        self.assertEqual(overflow_diff.samples_seen, 2)
        overflow_diff.update(-1e308)
        self.assertEqual(overflow_diff.state.zeros, 0.0)

        overflow_rms = DeviationScaledMovingAverage(
            DeviationScaledMovingAverageParams(period=40)
        )
        overflow_rms.update(0.0)
        overflow_rms.update(0.0)
        with self.assertRaises(ValueError):
            overflow_rms.update(1e200)
        self.assertEqual(overflow_rms.samples_seen, 2)
        overflow_rms.update(1.0)
        self.assertEqual(overflow_rms.state.zeros, 1.0)


    def test_factory_creation_and_strict_validation(self) -> None:
        from py.indicators.factory.factory import create_indicator

        default_created = create_indicator(
            Identifier.DEVIATION_SCALED_MOVING_AVERAGE, None
        )
        self.assertEqual(default_created.metadata().mnemonic, "dsma(40)")

        custom_created = create_indicator(
            Identifier.DEVIATION_SCALED_MOVING_AVERAGE,
            {"period": 14, "barComponent": BarComponent.MEDIAN.value},
        )
        self.assertEqual(custom_created.metadata().mnemonic, "dsma(14, hl/2)")

        for bad_payload in (
            {"unknown": 1},
            {"bar_component": 0, "barComponent": 0},
            {"period": None},
            {"period": 0},
            {"period": 20.5},
            {"period": True},
        ):
            with self.subTest(bad_payload=bad_payload):
                with self.assertRaises(ValueError):
                    create_indicator(
                        Identifier.DEVIATION_SCALED_MOVING_AVERAGE, bad_payload
                    )


if __name__ == "__main__":
    unittest.main()
