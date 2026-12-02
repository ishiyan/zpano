"""Unit tests for Ehlers' Moving Average Difference-Hann (MADH) indicator."""

from __future__ import annotations

import cmath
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
from py.indicators.core.adaptivity import Adaptivity
from py.indicators.core.descriptors import descriptor_of
from py.indicators.core.identifier import Identifier
from py.indicators.core.input_requirement import InputRequirement
from py.indicators.core.outputs.shape import Shape
from py.indicators.core.pane import Pane
from py.indicators.core.role import Role
from py.indicators.core.volume_usage import VolumeUsage
from py.indicators.factory.factory import create_indicator
from py.indicators.john_ehlers.moving_average_difference_hann import (
    MovingAverageDifferenceHann,
    MovingAverageDifferenceHannOutput,
    MovingAverageDifferenceHannParams,
    MovingAverageDifferenceHannState,
    Output,
    Params,
    default_params,
    moving_average_difference_hann_mnemonic,
)
from py.indicators.john_ehlers.moving_average_difference_hann.test_testdata import (
    EXPECTED_SL1_DC1,
    EXPECTED_SL1_DC2,
    EXPECTED_SL2_DC4,
    EXPECTED_SL5_DC30,
    EXPECTED_SL8_DC1,
    EXPECTED_SL8_DC16,
    EXPECTED_SL8_DC26,
    EXPECTED_SL8_DC27,
    EXPECTED_SL8_DC27_5,
    EXPECTED_SL8_DC28,
    EXPECTED_SL10_DC30,
    EXPECTED_SL15_DC30,
    EXPECTED_SL20_DC40,
    EXPECTED_SL30_DC60,
    EXPECTED_SL60_DC120,
    EXPECTED_SL126_DC252,
    INPUT_CLOSE,
    INPUT_HIGH,
    INPUT_LOW,
    INPUT_OPEN,
)

TOLERANCE: float = 5e-13
EXACT_TOLERANCE: float = 1e-14

REFERENCE_FIXTURES: tuple[tuple[int, float, list[float]], ...] = (
    (8, 27.0, EXPECTED_SL8_DC27),
    (8, 26.0, EXPECTED_SL8_DC26),
    (8, 28.0, EXPECTED_SL8_DC28),
    (8, 27.5, EXPECTED_SL8_DC27_5),
    (1, 1.0, EXPECTED_SL1_DC1),
    (1, 2.0, EXPECTED_SL1_DC2),
    (2, 4.0, EXPECTED_SL2_DC4),
    (5, 30.0, EXPECTED_SL5_DC30),
    (8, 16.0, EXPECTED_SL8_DC16),
    (10, 30.0, EXPECTED_SL10_DC30),
    (15, 30.0, EXPECTED_SL15_DC30),
    (20, 40.0, EXPECTED_SL20_DC40),
    (30, 60.0, EXPECTED_SL30_DC60),
    (60, 120.0, EXPECTED_SL60_DC120),
    (126, 252.0, EXPECTED_SL126_DC252),
    (8, 1.0, EXPECTED_SL8_DC1),
)


class TestMovingAverageDifferenceHann(unittest.TestCase):
    """Verifies MovingAverageDifferenceHann against all 16 reference fixtures and architecture rules."""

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
        allowed = max(tolerance, tolerance * scale)
        self.assertAlmostEqual(actual, expected, delta=allowed, msg=message)

    def assertSeriesClose(
        self,
        actual: list[float],
        expected: list[float],
        tolerance: float = TOLERANCE,
    ) -> None:
        self.assertEqual(len(actual), len(expected))
        for index, (actual_item, expected_item) in enumerate(zip(actual, expected)):
            self.assertValueClose(
                actual_item,
                expected_item,
                tolerance=tolerance,
                message=f"bar {index}",
            )

    def test_all_sixteen_reference_fixtures_and_partial_state(self) -> None:
        self.assertEqual(len(INPUT_CLOSE), 252)
        self.assertEqual(len(INPUT_HIGH), 252)
        self.assertEqual(len(INPUT_LOW), 252)
        self.assertEqual(len(INPUT_OPEN), 252)

        for short_length, dominant_cycle, expected in REFERENCE_FIXTURES:
            with self.subTest(short_length=short_length, dominant_cycle=dominant_cycle):
                indicator = MovingAverageDifferenceHann(
                    MovingAverageDifferenceHannParams(
                        short_length=short_length,
                        dominant_cycle=dominant_cycle,
                    )
                )
                derived_long = math.trunc(short_length + dominant_cycle / 2.0)
                warmup = derived_long - 1
                self.assertEqual(indicator.long_length, derived_long)
                self.assertEqual(indicator.warmup_bars, warmup)
                self.assertFalse(indicator.is_primed())

                for index, close_price in enumerate(INPUT_CLOSE):
                    computed = indicator.update(close_price)
                    self.assertEqual(indicator.is_primed(), index >= warmup)
                    self.assertEqual(
                        math.isnan(indicator.short_filter), index < short_length - 1
                    )
                    self.assertEqual(
                        math.isnan(indicator.long_filter), index < derived_long - 1
                    )
                    if index < warmup:
                        self.assertEqual(indicator.state.madh, 0.0)
                    self.assertValueClose(
                        computed, expected[index], message=f"bar {index}"
                    )
                    self.assertValueClose(
                        indicator.value, expected[index], message=f"value bar {index}"
                    )

    def test_metadata_descriptor_and_mnemonic_combinations(self) -> None:
        self.assertIs(Params, MovingAverageDifferenceHannParams)
        self.assertIs(Output, MovingAverageDifferenceHannOutput)
        self.assertEqual(int(MovingAverageDifferenceHannOutput.VALUE), 0)

        defaults = default_params()
        self.assertEqual(defaults.short_length, 8)
        self.assertEqual(defaults.dominant_cycle, 27.0)
        self.assertIsNone(defaults.bar_component)
        self.assertIsNone(defaults.quote_component)
        self.assertIsNone(defaults.trade_component)

        indicator = MovingAverageDifferenceHann.create_default()
        self.assertEqual(indicator.long_length, 21)
        meta = indicator.metadata()
        self.assertEqual(meta.identifier, Identifier.MOVING_AVERAGE_DIFFERENCE_HANN)
        self.assertEqual(meta.mnemonic, "madh(8, 27)")
        self.assertEqual(meta.description, "Moving Average Difference Hann madh(8, 27)")
        self.assertEqual(len(meta.outputs), 1)
        self.assertEqual(meta.outputs[0].kind, int(MovingAverageDifferenceHannOutput.VALUE))
        self.assertEqual(meta.outputs[0].shape, Shape.SCALAR)
        self.assertEqual(meta.outputs[0].mnemonic, "madh(8, 27)")
        self.assertEqual(
            meta.outputs[0].description, "Moving Average Difference Hann madh(8, 27)"
        )

        fractional = MovingAverageDifferenceHann(
            MovingAverageDifferenceHannParams(short_length=8, dominant_cycle=27.5)
        )
        self.assertEqual(fractional.metadata().mnemonic, "madh(8, 27.5)")
        self.assertEqual(fractional.long_length, 21)

        descriptor = descriptor_of(Identifier.MOVING_AVERAGE_DIFFERENCE_HANN)
        self.assertIsNotNone(descriptor)
        assert descriptor is not None
        self.assertEqual(descriptor.family, "John Ehlers")
        self.assertEqual(descriptor.adaptivity, Adaptivity.STATIC)
        self.assertEqual(descriptor.input_requirement, InputRequirement.SCALAR_INPUT)
        self.assertEqual(descriptor.volume_usage, VolumeUsage.NO_VOLUME)
        self.assertEqual(len(descriptor.outputs), 1)
        self.assertEqual(descriptor.outputs[0].kind, 0)
        self.assertEqual(descriptor.outputs[0].shape, Shape.SCALAR)
        self.assertEqual(descriptor.outputs[0].role, Role.OSCILLATOR)
        self.assertEqual(descriptor.outputs[0].pane, Pane.OWN)

        mnemonic_cases = (
            (MovingAverageDifferenceHannParams(short_length=5, dominant_cycle=30.0), "madh(5, 30)"),
            (
                MovingAverageDifferenceHannParams(
                    short_length=5, dominant_cycle=30.0, bar_component=BarComponent.MEDIAN
                ),
                "madh(5, 30, hl/2)",
            ),
            (
                MovingAverageDifferenceHannParams(
                    short_length=5, dominant_cycle=30.0, quote_component=QuoteComponent.BID
                ),
                "madh(5, 30, b)",
            ),
            (
                MovingAverageDifferenceHannParams(
                    short_length=5, dominant_cycle=30.0, trade_component=TradeComponent.VOLUME
                ),
                "madh(5, 30, v)",
            ),
            (
                MovingAverageDifferenceHannParams(
                    short_length=5,
                    dominant_cycle=30.0,
                    bar_component=BarComponent.OPEN,
                    quote_component=QuoteComponent.BID,
                ),
                "madh(5, 30, o, b)",
            ),
            (
                MovingAverageDifferenceHannParams(
                    short_length=5,
                    dominant_cycle=30.0,
                    bar_component=BarComponent.HIGH,
                    trade_component=TradeComponent.VOLUME,
                ),
                "madh(5, 30, h, v)",
            ),
            (
                MovingAverageDifferenceHannParams(
                    short_length=5,
                    dominant_cycle=30.0,
                    quote_component=QuoteComponent.ASK,
                    trade_component=TradeComponent.VOLUME,
                ),
                "madh(5, 30, a, v)",
            ),
        )
        for params_case, expected_mnemonic in mnemonic_cases:
            with self.subTest(expected_mnemonic=expected_mnemonic):
                self.assertEqual(
                    moving_average_difference_hann_mnemonic(params_case),
                    expected_mnemonic,
                )
                created = MovingAverageDifferenceHann(params_case)
                self.assertEqual(created.metadata().mnemonic, expected_mnemonic)

    def test_entity_routing_parity(self) -> None:
        direct_indicator = MovingAverageDifferenceHann.create_default()
        scalar_indicator = MovingAverageDifferenceHann.create_default()
        bar_indicator = MovingAverageDifferenceHann.create_default()
        quote_indicator = MovingAverageDifferenceHann.create_default()
        trade_indicator = MovingAverageDifferenceHann.create_default()
        median_bar_indicator = MovingAverageDifferenceHann(
            MovingAverageDifferenceHannParams(
                short_length=8, dominant_cycle=27.0, bar_component=BarComponent.MEDIAN
            )
        )
        median_scalar_indicator = MovingAverageDifferenceHann.create_default()

        base_time = datetime(2026, 1, 1, tzinfo=timezone.utc)
        for index, close_price in enumerate(INPUT_CLOSE):
            direct_value = direct_indicator.update(close_price)
            scalar_out = scalar_indicator.update_scalar(Scalar(base_time, close_price))[0]
            bar_sample = Bar(
                base_time,
                INPUT_OPEN[index],
                INPUT_HIGH[index],
                INPUT_LOW[index],
                close_price,
                1000.0,
            )
            bar_out = bar_indicator.update_bar(bar_sample)[0]
            quote_out = quote_indicator.update_quote(
                Quote(base_time, close_price, close_price, 10.0, 10.0)
            )[0]
            trade_out = trade_indicator.update_trade(
                Trade(base_time, close_price, 25.0)
            )[0]
            median_bar_out = median_bar_indicator.update_bar(bar_sample)[0]
            median_direct = median_scalar_indicator.update(
                0.5 * (INPUT_HIGH[index] + INPUT_LOW[index])
            )

            assert isinstance(scalar_out, Scalar)
            assert isinstance(bar_out, Scalar)
            assert isinstance(quote_out, Scalar)
            assert isinstance(trade_out, Scalar)
            assert isinstance(median_bar_out, Scalar)

            self.assertValueClose(scalar_out.value, direct_value, EXACT_TOLERANCE)
            self.assertValueClose(bar_out.value, direct_value, EXACT_TOLERANCE)
            self.assertValueClose(quote_out.value, direct_value, EXACT_TOLERANCE)
            self.assertValueClose(trade_out.value, direct_value, EXACT_TOLERANCE)
            self.assertValueClose(median_bar_out.value, median_direct, EXACT_TOLERANCE)

    def test_hann_kernel_truncation_zero_hold_linear_trend_and_frequency_response(
        self,
    ) -> None:
        for window_length in (1, 2, 3, 8, 21, 252):
            weights, coefficient = MovingAverageDifferenceHann._kernel(window_length)
            self.assertGreater(weights[0], 0.0)
            self.assertGreater(weights[-1], 0.0)
            self.assertAlmostEqual(coefficient, float(window_length + 1), delta=1e-11)
            for left, right in zip(weights, reversed(weights)):
                self.assertAlmostEqual(left, right, delta=1e-13)
            centroid = (
                sum(lag * weight for lag, weight in enumerate(weights)) / coefficient
            )
            self.assertAlmostEqual(centroid, (window_length - 1) / 2.0, delta=1e-12)

        singleton = MovingAverageDifferenceHann(
            MovingAverageDifferenceHannParams(short_length=1, dominant_cycle=1.0)
        )
        self.assertEqual(singleton.long_length, 1)
        self.assertEqual(singleton.update(12.5), 0.0)
        self.assertEqual(singleton.short_filter, 12.5)

        for cycle in (26.0, 27.0, 27.5, 27.999):
            truncated = MovingAverageDifferenceHann(
                MovingAverageDifferenceHannParams(short_length=8, dominant_cycle=cycle)
            )
            self.assertEqual(truncated.long_length, 21)
            series = [truncated.update(price) for price in INPUT_CLOSE]
            self.assertSeriesClose(series, EXPECTED_SL8_DC27, TOLERANCE)

        zero_hold = MovingAverageDifferenceHann(
            MovingAverageDifferenceHannParams(short_length=1, dominant_cycle=2.0)
        )
        self.assertTrue(math.isnan(zero_hold.update(1.0)))
        prior_nonzero = zero_hold.update(3.0)
        self.assertNotEqual(prior_nonzero, 0.0)
        zero_hold.update(0.0)
        persisted_before_zero = zero_hold.state.madh
        self.assertEqual(zero_hold.update(0.0), persisted_before_zero)
        self.assertTrue(zero_hold.is_primed())
        self.assertEqual(zero_hold.long_filter, 0.0)
        self.assertEqual(zero_hold.difference, 0.0)
        self.assertNotEqual(zero_hold.update(2.0), persisted_before_zero)

        flat_zero = MovingAverageDifferenceHann.create_default()
        flat_outputs = [flat_zero.update(0.0) for _ in range(100)]
        self.assertTrue(all(math.isnan(item) for item in flat_outputs[:20]))
        self.assertEqual(flat_outputs[20:], [0.0] * 80)
        self.assertEqual(flat_zero.state.madh, 0.0)

        trend = MovingAverageDifferenceHann.create_default()
        step = 0.5
        for step_index in range(100):
            price = 100.0 + step * step_index
            madh_value = trend.update(price)
            if trend.is_primed():
                short_expected = price - step * (8 - 1) / 2.0
                long_expected = price - step * (21 - 1) / 2.0
                self.assertAlmostEqual(trend.short_filter, short_expected, delta=1e-12)
                self.assertAlmostEqual(trend.long_filter, long_expected, delta=1e-12)
                self.assertAlmostEqual(
                    trend.difference, step * (21 - 8) / 2.0, delta=1e-12
                )
                self.assertAlmostEqual(
                    madh_value,
                    100.0 * (short_expected - long_expected) / long_expected,
                    delta=1e-12,
                )

        for factor in (8.0, -1.0):
            scaled = MovingAverageDifferenceHann.create_default()
            scaled_outputs = [scaled.update(factor * price) for price in INPUT_CLOSE]
            self.assertSeriesClose(scaled_outputs, EXPECTED_SL8_DC27, TOLERANCE)

        omega = 2.0 * math.pi / 30.0

        def hann_response(window_length: int) -> complex:
            weights, coefficient = MovingAverageDifferenceHann._kernel(window_length)
            return (
                sum(
                    weight * cmath.exp(-1j * omega * lag)
                    for lag, weight in enumerate(weights)
                )
                / coefficient
            )

        for short_length, dominant_cycle in ((5, 30.0), (8, 27.0), (10, 30.0)):
            oscillator = MovingAverageDifferenceHann(
                MovingAverageDifferenceHannParams(
                    short_length=short_length,
                    dominant_cycle=dominant_cycle,
                )
            )
            gain = hann_response(short_length) - hann_response(oscillator.long_length)
            for step_index in range(100):
                oscillator.update(100.0 + math.sin(omega * step_index))
                if oscillator.is_primed():
                    expected_diff = (gain * cmath.exp(1j * omega * step_index)).imag
                    self.assertAlmostEqual(
                        oscillator.difference, expected_diff, delta=1e-12
                    )

    def test_nan_skip_overflow_reset_validation_and_factory(self) -> None:
        subject = MovingAverageDifferenceHann(
            MovingAverageDifferenceHannParams(short_length=8, dominant_cycle=16.0)
        )
        for index, close_price in enumerate(INPUT_CLOSE):
            if index in (0, 3, 9, 50):
                before = subject.state
                seen_before = subject.samples_seen
                self.assertTrue(math.isnan(subject.update(math.nan)))
                self.assertEqual(subject.state, before)
                self.assertEqual(subject.samples_seen, seen_before)
            self.assertValueClose(subject.update(close_price), EXPECTED_SL8_DC16[index])

        for bad_sample in (math.inf, -math.inf, True, "bad"):
            snapshot = subject.state
            seen_before = subject.samples_seen
            with self.assertRaises(ValueError):
                subject.update(bad_sample)  # type: ignore[arg-type]
            self.assertEqual(subject.state, snapshot)
            self.assertEqual(subject.samples_seen, seen_before)

        overflow_probe = MovingAverageDifferenceHann(
            MovingAverageDifferenceHannParams(short_length=1, dominant_cycle=2.0)
        )
        overflow_probe.update(8e307)
        overflow_snapshot = overflow_probe.state
        with self.assertRaises(ValueError):
            overflow_probe.update(8e307)
        self.assertEqual(overflow_probe.samples_seen, 1)
        self.assertEqual(overflow_probe.state, overflow_snapshot)

        subject.reset()
        self.assertFalse(subject.is_primed())
        self.assertEqual(subject.samples_seen, 0)
        self.assertEqual(subject.state, MovingAverageDifferenceHannState(math.nan, math.nan, math.nan, 0.0))
        replayed = [subject.update(price) for price in INPUT_CLOSE]
        self.assertSeriesClose(replayed, EXPECTED_SL8_DC16)

        for invalid_short in (0, -1, True, 8.0, 1.5, math.nan, math.inf):
            with self.assertRaises(ValueError):
                MovingAverageDifferenceHann(
                    MovingAverageDifferenceHannParams(
                        short_length=invalid_short,  # type: ignore[arg-type]
                        dominant_cycle=27.0,
                    )
                )
        for invalid_cycle in (0, 0.5, -1.0, True, math.nan, math.inf, -math.inf, 1e100):
            with self.assertRaises(ValueError):
                MovingAverageDifferenceHann(
                    MovingAverageDifferenceHannParams(
                        short_length=8,
                        dominant_cycle=invalid_cycle,  # type: ignore[arg-type]
                    )
                )

        default_from_factory = create_indicator(
            Identifier.MOVING_AVERAGE_DIFFERENCE_HANN, {}
        )
        self.assertEqual(default_from_factory.metadata().mnemonic, "madh(8, 27)")
        custom_from_factory = create_indicator(
            Identifier.MOVING_AVERAGE_DIFFERENCE_HANN,
            {"shortLength": 8, "dominantCycle": 27.5, "barComponent": BarComponent.MEDIAN},
        )
        self.assertEqual(custom_from_factory.metadata().mnemonic, "madh(8, 27.5, hl/2)")

        for invalid_payload in (
            {"unknown": 1},
            {"shortLength": None},
            {"dominantCycle": None},
            {"shortLength": 0},
            {"dominantCycle": 0.5},
            {"shortLength": 8.5},
            {"shortLength": True},
            {"dominantCycle": True},
            {"shortLength": 5, "short_length": 5},
            {"dominantCycle": 27, "dominant_cycle": 27},
        ):
            with self.assertRaises(ValueError):
                create_indicator(
                    Identifier.MOVING_AVERAGE_DIFFERENCE_HANN, invalid_payload
                )


if __name__ == "__main__":
    unittest.main()
