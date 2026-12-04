"""Unit tests for Ehlers' Recursive Median Filter (RMF) indicator."""

from __future__ import annotations

from datetime import datetime, timezone
import math
import statistics
import unittest

from py.entities.bar import Bar
from py.entities.bar_component import BarComponent
from py.entities.quote import Quote
from py.entities.quote_component import QuoteComponent
from py.entities.scalar import Scalar
from py.entities.trade import Trade
from py.entities.trade_component import TradeComponent
from py.indicators.core.adaptivity import Adaptivity
from py.indicators.core.descriptors import descriptor_of
from py.indicators.core.identifier import Identifier
from py.indicators.core.input_requirement import InputRequirement
from py.indicators.core.outputs.shape import Shape
from py.indicators.core.pane import Pane
from py.indicators.core.role import Role
from py.indicators.core.volume_usage import VolumeUsage
from py.indicators.factory.factory import create_indicator
from py.indicators.john_ehlers.recursive_median_filter import (
    Output,
    Params,
    RecursiveMedianFilter,
    RecursiveMedianFilterOutput,
    RecursiveMedianFilterParams,
    default_params,
    recursive_median_filter_mnemonic,
)
from py.indicators.john_ehlers.recursive_median_filter.test_testdata import (
    EXPECTED_LP4_5,
    EXPECTED_LP5,
    EXPECTED_LP6,
    EXPECTED_LP8,
    EXPECTED_LP12,
    EXPECTED_LP16,
    EXPECTED_LP24,
    EXPECTED_LP30,
    EXPECTED_LP40,
    EXPECTED_LP100,
    EXPECTED_LP252,
    EXPECTED_LP500,
    INPUT_CLOSE,
    INPUT_HIGH,
    INPUT_LOW,
    INPUT_OPEN,
)

TOLERANCE: float = 5e-13

REFERENCE_FIXTURES: tuple[tuple[float, list[float]], ...] = (
    (4.5, EXPECTED_LP4_5),
    (5.0, EXPECTED_LP5),
    (6.0, EXPECTED_LP6),
    (8.0, EXPECTED_LP8),
    (12.0, EXPECTED_LP12),
    (16.0, EXPECTED_LP16),
    (24.0, EXPECTED_LP24),
    (30.0, EXPECTED_LP30),
    (40.0, EXPECTED_LP40),
    (100.0, EXPECTED_LP100),
    (252.0, EXPECTED_LP252),
    (500.0, EXPECTED_LP500),
)


def _article_reference(prices: list[float], period: float) -> list[float]:
    degrees = 360.0 / period
    cosine = math.cos(math.radians(degrees))
    alpha = (cosine + math.sin(math.radians(degrees)) - 1.0) / cosine
    previous = 0.0
    values = [math.nan] * min(4, len(prices))
    for index in range(4, len(prices)):
        median_value = statistics.median(prices[index - 4 : index + 1])
        previous = alpha * median_value + (1.0 - alpha) * previous
        values.append(previous)
    return values


class TestRecursiveMedianFilter(unittest.TestCase):
    """Comprehensive tests for RecursiveMedianFilter."""

    def assertCloseOrNaN(
        self, actual: float, expected: float, message: str = ""
    ) -> None:
        if math.isnan(expected):
            self.assertTrue(
                math.isnan(actual), message or f"expected NaN, got {actual}"
            )
        else:
            self.assertFalse(
                math.isnan(actual), message or f"expected {expected}, got NaN"
            )
            scale = max(1.0, abs(expected))
            self.assertAlmostEqual(
                actual, expected, delta=TOLERANCE * scale, msg=message
            )

    def test_all_12_reference_fixtures(self) -> None:
        self.assertEqual(len(INPUT_CLOSE), 252)
        for lowpass_period, expected_series in REFERENCE_FIXTURES:
            with self.subTest(lowpass_period=lowpass_period):
                self.assertEqual(len(expected_series), 252)
                indicator = RecursiveMedianFilter(
                    RecursiveMedianFilterParams(lowpass_period=lowpass_period)
                )
                self.assertEqual(indicator.warmup_bars, 4)
                self.assertFalse(indicator.is_primed())
                self.assertTrue(math.isnan(indicator.value))

                for bar_index, close_price in enumerate(INPUT_CLOSE):
                    computed = indicator.update(close_price)
                    self.assertEqual(indicator.samples_seen, bar_index + 1)
                    self.assertEqual(indicator.is_primed(), bar_index >= 4)
                    self.assertCloseOrNaN(
                        computed,
                        expected_series[bar_index],
                        f"lp={lowpass_period} bar={bar_index}",
                    )
                    self.assertCloseOrNaN(
                        indicator.value,
                        expected_series[bar_index],
                        f"value lp={lowpass_period} bar={bar_index}",
                    )
                self.assertTrue(indicator.is_primed())

    def test_default_alpha_and_invariants(self) -> None:
        indicator = RecursiveMedianFilter.create_default()
        self.assertEqual(indicator.lowpass_period, 12.0)
        self.assertAlmostEqual(
            indicator.alpha, 1.0 - 1.0 / math.sqrt(3.0), delta=1e-15
        )
        for close_price in INPUT_CLOSE[:4]:
            self.assertTrue(math.isnan(indicator.update(close_price)))
            self.assertFalse(indicator.is_primed())
            self.assertEqual(indicator.state.recursive_median, 0.0)
        first_primed = indicator.update(INPUT_CLOSE[4])
        self.assertTrue(indicator.is_primed())
        self.assertAlmostEqual(
            first_primed, indicator.alpha * 94.375, delta=1e-13
        )

        # Zero-seed analytic closed form on constant stream
        for lowpass_period, _ in REFERENCE_FIXTURES:
            constant_filter = RecursiveMedianFilter(
                Params(lowpass_period=lowpass_period)
            )
            pole = 1.0 - constant_filter.alpha
            for step in range(80):
                computed = constant_filter.update(100.0)
                if step < 4:
                    self.assertTrue(math.isnan(computed))
                else:
                    expected = 100.0 * (1.0 - pole ** (step - 3))
                    self.assertAlmostEqual(computed, expected, delta=5e-12)

        # 1- and 2-bar isolated outlier spike immunity
        baseline = [100.0] * 40
        for outliers in ({10: 1000.0}, {10: -1000.0}, {10: 1000.0, 11: 1000.0}):
            noisy_prices = baseline.copy()
            for outlier_index, outlier_value in outliers.items():
                noisy_prices[outlier_index] = outlier_value
            clean_filter = RecursiveMedianFilter()
            noisy_filter = RecursiveMedianFilter()
            for clean_price, noisy_price in zip(baseline, noisy_prices):
                self.assertCloseOrNaN(
                    noisy_filter.update(noisy_price),
                    clean_filter.update(clean_price),
                )

        # Sustained step reaches median on the 3rd changed observation
        stepped = [100.0] * 15 + [200.0] * 8
        step_filter = RecursiveMedianFilter()
        step_outputs = [step_filter.update(price) for price in stepped]
        clean_outputs = _article_reference([100.0] * len(stepped), 12.0)
        for index in range(17):
            self.assertCloseOrNaN(step_outputs[index], clean_outputs[index])
        self.assertGreater(step_outputs[17], clean_outputs[17])

        # Chronological window ordering through rank changes and ties
        tie_stream = [
            4.0, 100.0, 1.0, -2.0, 4.0, 0.0, 9.0, -100.0,
            9.0, 9.0, 2.0, 1.0, 50.0, -3.0, 5.0, 1.0,
        ]
        tie_filter = RecursiveMedianFilter(Params(lowpass_period=8.0))
        tie_reference = _article_reference(tie_stream, 8.0)
        for price, expected in zip(tie_stream, tie_reference):
            self.assertCloseOrNaN(tie_filter.update(price), expected)

    def test_mnemonic_metadata_and_descriptor(self) -> None:
        self.assertEqual(recursive_median_filter_mnemonic(), "rmf(12)")
        self.assertEqual(
            recursive_median_filter_mnemonic(Params(lowpass_period=4.5)),
            "rmf(4.5)",
        )
        self.assertEqual(
            recursive_median_filter_mnemonic(
                Params(lowpass_period=12.0, bar_component=BarComponent.MEDIAN)
            ),
            "rmf(12, hl/2)",
        )
        self.assertEqual(
            recursive_median_filter_mnemonic(
                Params(lowpass_period=12.0, quote_component=QuoteComponent.BID)
            ),
            "rmf(12, b)",
        )
        self.assertEqual(
            recursive_median_filter_mnemonic(
                Params(lowpass_period=12.0, trade_component=TradeComponent.VOLUME)
            ),
            "rmf(12, v)",
        )
        self.assertEqual(
            recursive_median_filter_mnemonic(
                Params(
                    lowpass_period=16.0,
                    bar_component=BarComponent.OPEN,
                    quote_component=QuoteComponent.BID,
                )
            ),
            "rmf(16, o, b)",
        )
        self.assertEqual(
            recursive_median_filter_mnemonic(
                Params(
                    lowpass_period=16.0,
                    bar_component=BarComponent.HIGH,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "rmf(16, h, v)",
        )
        self.assertEqual(
            recursive_median_filter_mnemonic(
                Params(
                    lowpass_period=16.0,
                    quote_component=QuoteComponent.ASK,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "rmf(16, a, v)",
        )
        self.assertEqual(
            recursive_median_filter_mnemonic(
                Params(
                    lowpass_period=16.0,
                    bar_component=BarComponent.AVERAGE,
                    quote_component=QuoteComponent.ASK,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "rmf(16, ohlc/4, a, v)",
        )

        self.assertEqual(Output.VALUE, 0)
        self.assertEqual(RecursiveMedianFilterOutput.VALUE, 0)

        indicator = RecursiveMedianFilter(default_params())
        meta = indicator.metadata()
        self.assertEqual(meta.identifier, Identifier.RECURSIVE_MEDIAN_FILTER)
        self.assertEqual(meta.mnemonic, "rmf(12)")
        self.assertEqual(meta.description, "Recursive median filter rmf(12)")
        self.assertEqual(len(meta.outputs), 1)
        self.assertEqual(meta.outputs[0].kind, 0)
        self.assertEqual(meta.outputs[0].shape, Shape.SCALAR)
        self.assertEqual(meta.outputs[0].mnemonic, "rmf(12)")
        self.assertEqual(
            meta.outputs[0].description, "Recursive median filter rmf(12)"
        )

        descriptor = descriptor_of(Identifier.RECURSIVE_MEDIAN_FILTER)
        self.assertIsNotNone(descriptor)
        assert descriptor is not None
        self.assertEqual(descriptor.family, "John Ehlers")
        self.assertEqual(descriptor.adaptivity, Adaptivity.STATIC)
        self.assertEqual(
            descriptor.input_requirement, InputRequirement.SCALAR_INPUT
        )
        self.assertEqual(descriptor.volume_usage, VolumeUsage.NO_VOLUME)
        self.assertEqual(len(descriptor.outputs), 1)
        self.assertEqual(descriptor.outputs[0].role, Role.SMOOTHER)
        self.assertEqual(descriptor.outputs[0].pane, Pane.PRICE)
        self.assertEqual(descriptor.outputs[0].shape, Shape.SCALAR)

    def test_entity_updates(self) -> None:
        timestamp = datetime(2026, 5, 1, tzinfo=timezone.utc)
        scalar_ind = RecursiveMedianFilter()
        bar_close_ind = RecursiveMedianFilter()
        bar_median_ind = RecursiveMedianFilter(
            Params(bar_component=BarComponent.MEDIAN)
        )
        bar_median_ref = RecursiveMedianFilter()
        quote_ind = RecursiveMedianFilter()
        trade_ind = RecursiveMedianFilter()

        for index in range(len(INPUT_CLOSE)):
            open_price = INPUT_OPEN[index]
            high_price = INPUT_HIGH[index]
            low_price = INPUT_LOW[index]
            close_price = INPUT_CLOSE[index]

            scalar_out = scalar_ind.update_scalar(
                Scalar(timestamp, close_price)
            )
            bar_out = bar_close_ind.update_bar(
                Bar(timestamp, open_price, high_price, low_price, close_price, 1000.0)
            )
            quote_out = quote_ind.update_quote(
                Quote(timestamp, close_price, close_price, 10.0, 10.0)
            )
            trade_out = trade_ind.update_trade(
                Trade(timestamp, close_price, 50.0)
            )

            expected = EXPECTED_LP12[index]
            self.assertCloseOrNaN(scalar_out[0].value, expected)
            self.assertCloseOrNaN(bar_out[0].value, expected)
            self.assertCloseOrNaN(quote_out[0].value, expected)
            self.assertCloseOrNaN(trade_out[0].value, expected)

            bar_med_out = bar_median_ind.update_bar(
                Bar(timestamp, open_price, high_price, low_price, close_price, 1000.0)
            )
            expected_med = bar_median_ref.update(0.5 * (high_price + low_price))
            self.assertCloseOrNaN(bar_med_out[0].value, expected_med)

    def test_nan_skip_validation_and_reset(self) -> None:
        for bad_period in (
            True,
            False,
            -1.0,
            0.0,
            1.0,
            2.0,
            3.0,
            4.0,
            math.nan,
            math.inf,
            -math.inf,
            1e300,
            "12",
        ):
            with self.assertRaises(ValueError):
                RecursiveMedianFilter(Params(lowpass_period=bad_period))  # type: ignore[arg-type]

        indicator = RecursiveMedianFilter(Params(lowpass_period=16.0))
        for index, close_price in enumerate(INPUT_CLOSE):
            if index in (0, 3, 4, 25):
                snapshot_before = indicator.state
                self.assertTrue(math.isnan(indicator.update(math.nan)))
                self.assertEqual(indicator.state, snapshot_before)
            for bad_sample in (math.inf, -math.inf, True, "100"):
                snapshot_before = indicator.state
                with self.assertRaises(ValueError):
                    indicator.update(bad_sample)  # type: ignore[arg-type]
                self.assertEqual(indicator.state, snapshot_before)
            computed = indicator.update(close_price)
            self.assertCloseOrNaN(computed, EXPECTED_LP16[index])

        indicator.reset()
        self.assertFalse(indicator.is_primed())
        self.assertEqual(indicator.samples_seen, 0)
        self.assertTrue(math.isnan(indicator.value))
        self.assertEqual(indicator.state.recursive_median, 0.0)
        for index, close_price in enumerate(INPUT_CLOSE):
            self.assertCloseOrNaN(
                indicator.update(close_price), EXPECTED_LP16[index]
            )

    def test_factory_registration_strict(self) -> None:
        default_ind = create_indicator(Identifier.RECURSIVE_MEDIAN_FILTER, {})
        self.assertEqual(default_ind.metadata().mnemonic, "rmf(12)")

        custom_ind = create_indicator(
            Identifier.RECURSIVE_MEDIAN_FILTER,
            {"lowpassPeriod": 4.5, "barComponent": 5},
        )
        self.assertEqual(custom_ind.metadata().mnemonic, "rmf(4.5, hl/2)")

        for bad_params in (
            {"unknownKey": 1},
            {"lowpassPeriod": None},
            {"lowpassPeriod": 4.0},
            {"lowpassPeriod": -2.0},
            {"lowpassPeriod": True},
            {"lowpassPeriod": "12"},
            {"lowpassPeriod": 12.0, "lowpass_period": 16.0},
        ):
            with self.assertRaises(ValueError):
                create_indicator(
                    Identifier.RECURSIVE_MEDIAN_FILTER, bad_params
                )


if __name__ == "__main__":
    unittest.main()
