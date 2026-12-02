"""Unit tests for Ehlers' Moving Average Difference (MAD) indicator."""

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
from py.indicators.john_ehlers.moving_average_difference import (
    MovingAverageDifference,
    MovingAverageDifferenceOutput,
    MovingAverageDifferenceParams,
    MovingAverageDifferenceState,
    Output,
    Params,
    default_params,
    moving_average_difference_mnemonic,
)
from py.indicators.john_ehlers.moving_average_difference.test_testdata import (
    EXPECTED_SL1_LL2,
    EXPECTED_SL1_LL23,
    EXPECTED_SL2_LL3,
    EXPECTED_SL5_LL10,
    EXPECTED_SL5_LL20,
    EXPECTED_SL5_LL30,
    EXPECTED_SL8_LL8,
    EXPECTED_SL8_LL16,
    EXPECTED_SL8_LL23,
    EXPECTED_SL10_LL25,
    EXPECTED_SL15_LL30,
    EXPECTED_SL20_LL40,
    EXPECTED_SL23_LL8,
    EXPECTED_SL30_LL60,
    EXPECTED_SL60_LL120,
    EXPECTED_SL126_LL252,
    INPUT_CLOSE,
    INPUT_HIGH,
    INPUT_LOW,
    INPUT_OPEN,
)

TOLERANCE: float = 5e-13
EXACT_TOLERANCE: float = 1e-14

REFERENCE_FIXTURES: tuple[tuple[int, int, list[float]], ...] = (
    (8, 23, EXPECTED_SL8_LL23),
    (5, 20, EXPECTED_SL5_LL20),
    (5, 30, EXPECTED_SL5_LL30),
    (8, 16, EXPECTED_SL8_LL16),
    (1, 2, EXPECTED_SL1_LL2),
    (1, 23, EXPECTED_SL1_LL23),
    (2, 3, EXPECTED_SL2_LL3),
    (23, 8, EXPECTED_SL23_LL8),
    (5, 10, EXPECTED_SL5_LL10),
    (10, 25, EXPECTED_SL10_LL25),
    (15, 30, EXPECTED_SL15_LL30),
    (20, 40, EXPECTED_SL20_LL40),
    (30, 60, EXPECTED_SL30_LL60),
    (60, 120, EXPECTED_SL60_LL120),
    (126, 252, EXPECTED_SL126_LL252),
    (8, 8, EXPECTED_SL8_LL8),
)


class TestMovingAverageDifference(unittest.TestCase):
    """Verifies MovingAverageDifference against all 16 reference fixtures and architecture rules."""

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

    def test_all_sixteen_reference_fixtures_and_partial_diagnostics(self) -> None:
        self.assertEqual(len(INPUT_CLOSE), 252)
        for short_length, long_length, expected in REFERENCE_FIXTURES:
            with self.subTest(short_length=short_length, long_length=long_length):
                indicator = MovingAverageDifference(
                    MovingAverageDifferenceParams(
                        short_length=short_length,
                        long_length=long_length,
                    )
                )
                warmup = max(short_length, long_length) - 1
                self.assertEqual(indicator.warmup_bars, warmup)
                outputs: list[float] = []
                for index, close_price in enumerate(INPUT_CLOSE):
                    computed = indicator.update(close_price)
                    outputs.append(computed)
                    self.assertEqual(indicator.is_primed(), index >= warmup)
                    self.assertEqual(math.isnan(computed), index < warmup)
                    self.assertEqual(
                        math.isnan(indicator.state.short_average),
                        index < short_length - 1,
                    )
                    self.assertEqual(
                        math.isnan(indicator.state.long_average),
                        index < long_length - 1,
                    )
                self.assertSeriesClose(outputs, expected)

    def test_metadata_descriptor_and_mnemonics(self) -> None:
        default_indicator = MovingAverageDifference.create_default()
        meta = default_indicator.metadata()
        self.assertEqual(meta.identifier, Identifier.MOVING_AVERAGE_DIFFERENCE)
        self.assertEqual(meta.mnemonic, "mad(8, 23)")
        self.assertEqual(meta.description, "Moving Average Difference mad(8, 23)")
        self.assertEqual(len(meta.outputs), 1)
        self.assertEqual(meta.outputs[0].kind, int(MovingAverageDifferenceOutput.VALUE))
        self.assertEqual(meta.outputs[0].kind, int(Output.VALUE))
        self.assertEqual(meta.outputs[0].shape, Shape.SCALAR)
        self.assertEqual(meta.outputs[0].mnemonic, "mad(8, 23)")
        self.assertEqual(meta.outputs[0].description, "Moving Average Difference mad(8, 23)")

        descriptor = descriptor_of(Identifier.MOVING_AVERAGE_DIFFERENCE)
        self.assertIsNotNone(descriptor)
        assert descriptor is not None
        self.assertEqual(descriptor.family, "John Ehlers")
        self.assertEqual(descriptor.adaptivity, Adaptivity.STATIC)
        self.assertEqual(descriptor.input_requirement, InputRequirement.SCALAR_INPUT)
        self.assertEqual(descriptor.volume_usage, VolumeUsage.NO_VOLUME)
        self.assertEqual(len(descriptor.outputs), 1)
        self.assertEqual(descriptor.outputs[0].role, Role.OSCILLATOR)
        self.assertEqual(descriptor.outputs[0].pane, Pane.OWN)

        cases = (
            ("all components omitted", Params(short_length=5, long_length=20), "mad(5, 20)"),
            (
                "only bar component set",
                Params(short_length=5, long_length=20, bar_component=BarComponent.MEDIAN),
                "mad(5, 20, hl/2)",
            ),
            (
                "only quote component set",
                Params(short_length=5, long_length=20, quote_component=QuoteComponent.BID),
                "mad(5, 20, b)",
            ),
            (
                "only trade component set",
                Params(short_length=5, long_length=20, trade_component=TradeComponent.VOLUME),
                "mad(5, 20, v)",
            ),
            (
                "bar and quote components set",
                Params(
                    short_length=5,
                    long_length=20,
                    bar_component=BarComponent.OPEN,
                    quote_component=QuoteComponent.BID,
                ),
                "mad(5, 20, o, b)",
            ),
            (
                "bar and trade components set",
                Params(
                    short_length=5,
                    long_length=20,
                    bar_component=BarComponent.HIGH,
                    trade_component=TradeComponent.VOLUME,
                ),
                "mad(5, 20, h, v)",
            ),
            (
                "quote and trade components set",
                Params(
                    short_length=5,
                    long_length=20,
                    quote_component=QuoteComponent.ASK,
                    trade_component=TradeComponent.VOLUME,
                ),
                "mad(5, 20, a, v)",
            ),
        )
        for label, case_params, expected_mnemonic in cases:
            with self.subTest(label=label):
                self.assertEqual(
                    moving_average_difference_mnemonic(case_params),
                    expected_mnemonic,
                )
                instance = MovingAverageDifference(case_params)
                self.assertEqual(instance.metadata().mnemonic, expected_mnemonic)
                self.assertEqual(
                    instance.metadata().description,
                    f"Moving Average Difference {expected_mnemonic}",
                )

    def test_entity_update_routing_parity(self) -> None:
        scalar_indicator = MovingAverageDifference.create_default()
        bar_indicator = MovingAverageDifference.create_default()
        quote_indicator = MovingAverageDifference.create_default()
        trade_indicator = MovingAverageDifference.create_default()
        median_bar_indicator = MovingAverageDifference(
            MovingAverageDifferenceParams(bar_component=BarComponent.MEDIAN)
        )
        median_scalar_indicator = MovingAverageDifference.create_default()

        base_time = datetime(2026, 1, 1, tzinfo=timezone.utc)
        for index in range(len(INPUT_CLOSE)):
            open_price = INPUT_OPEN[index]
            high_price = INPUT_HIGH[index]
            low_price = INPUT_LOW[index]
            close_price = INPUT_CLOSE[index]

            direct = scalar_indicator.update(close_price)
            scalar_out = bar_indicator.update_scalar(Scalar(base_time, close_price))
            bar_sample = Bar(base_time, open_price, high_price, low_price, close_price, 1000.0)
            quote_out = quote_indicator.update_quote(
                Quote(base_time, close_price, close_price, 10.0, 10.0)
            )
            trade_out = trade_indicator.update_trade(Trade(base_time, close_price, 10.0))

            self.assertValueClose(scalar_out[0].value, direct, EXACT_TOLERANCE)
            self.assertValueClose(quote_out[0].value, direct, EXACT_TOLERANCE)
            self.assertValueClose(trade_out[0].value, direct, EXACT_TOLERANCE)

            median_bar_out = median_bar_indicator.update_bar(bar_sample)
            median_direct = median_scalar_indicator.update(0.5 * (high_price + low_price))
            self.assertValueClose(median_bar_out[0].value, median_direct, EXACT_TOLERANCE)

    def test_constant_equal_singleton_zero_denominator_and_reversed_windows(self) -> None:
        constant_indicator = MovingAverageDifference.create_default()
        constant_values = [constant_indicator.update(42.0) for _ in range(100)]
        self.assertTrue(all(math.isnan(entry) for entry in constant_values[:22]))
        self.assertEqual(constant_values[22:], [0.0] * 78)

        singleton = MovingAverageDifference(
            MovingAverageDifferenceParams(short_length=1, long_length=1)
        )
        self.assertEqual(singleton.update(42.0), 0.0)
        self.assertTrue(singleton.is_primed())

        zero_denom = MovingAverageDifference(
            MovingAverageDifferenceParams(short_length=1, long_length=2)
        )
        self.assertTrue(math.isnan(zero_denom.update(1.0)))
        self.assertTrue(math.isnan(zero_denom.update(-1.0)))
        self.assertTrue(zero_denom.is_primed())
        self.assertIsInstance(zero_denom.state, MovingAverageDifferenceState)
        self.assertTrue(math.isnan(zero_denom.state.mad))
        self.assertEqual(zero_denom.long_average, 0.0)
        self.assertEqual(zero_denom.difference, -1.0)
        self.assertAlmostEqual(zero_denom.update(3.0), 200.0, delta=EXACT_TOLERANCE)

        flat_zero = MovingAverageDifference(
            MovingAverageDifferenceParams(short_length=2, long_length=3)
        )
        for _ in range(10):
            self.assertTrue(math.isnan(flat_zero.update(0.0)))
        self.assertTrue(flat_zero.is_primed())
        self.assertEqual(flat_zero.difference, 0.0)
        self.assertAlmostEqual(flat_zero.update(3.0), 50.0, delta=EXACT_TOLERANCE)

        forward = MovingAverageDifference(
            MovingAverageDifferenceParams(short_length=8, long_length=23)
        )
        reverse = MovingAverageDifference(
            MovingAverageDifferenceParams(short_length=23, long_length=8)
        )
        for close_price in INPUT_CLOSE:
            forward_val = forward.update(close_price)
            reverse_val = reverse.update(close_price)
            if forward.is_primed():
                self.assertEqual(forward.short_average, reverse.long_average)
                self.assertAlmostEqual(
                    reverse_val,
                    -100.0 * forward_val / (100.0 + forward_val),
                    delta=1e-12,
                )

    def test_linear_trend_scale_invariance_and_fir_cycle_response(self) -> None:
        step = 0.5
        trend = MovingAverageDifference.create_default()
        for index in range(100):
            price = 100.0 + step * index
            mad_value = trend.update(price)
            if trend.is_primed():
                short_expected = price - step * (8 - 1) / 2.0
                long_expected = price - step * (23 - 1) / 2.0
                self.assertAlmostEqual(trend.short_average, short_expected, delta=EXACT_TOLERANCE)
                self.assertAlmostEqual(trend.long_average, long_expected, delta=EXACT_TOLERANCE)
                self.assertAlmostEqual(trend.difference, step * (23 - 8) / 2.0, delta=EXACT_TOLERANCE)
                self.assertAlmostEqual(
                    mad_value,
                    100.0 * (short_expected - long_expected) / long_expected,
                    delta=EXACT_TOLERANCE,
                )

        for factor in (8.0, -1.0):
            scaled = MovingAverageDifference.create_default()
            scaled_outputs = [scaled.update(factor * price) for price in INPUT_CLOSE]
            self.assertSeriesClose(scaled_outputs, EXPECTED_SL8_LL23, EXACT_TOLERANCE)

        omega = 2.0 * math.pi / 30.0

        def sma_response(window_length: int) -> complex:
            return sum(cmath.exp(-1j * omega * lag) for lag in range(window_length)) / window_length

        for short_length, long_length in ((5, 20), (8, 23), (5, 30)):
            osc = MovingAverageDifference(
                MovingAverageDifferenceParams(
                    short_length=short_length,
                    long_length=long_length,
                )
            )
            gain = sma_response(short_length) - sma_response(long_length)
            for step_index in range(100):
                osc.update(100.0 + math.sin(omega * step_index))
                if osc.is_primed():
                    expected_diff = (gain * cmath.exp(1j * omega * step_index)).imag
                    self.assertAlmostEqual(osc.difference, expected_diff, delta=1e-12)

    def test_nan_skip_overflow_reset_validation_and_factory(self) -> None:
        subject = MovingAverageDifference(
            MovingAverageDifferenceParams(short_length=5, long_length=10)
        )
        for index, close_price in enumerate(INPUT_CLOSE):
            if index in (0, 3, 9, 50):
                before = subject.state
                seen_before = subject.samples_seen
                self.assertTrue(math.isnan(subject.update(math.nan)))
                self.assertEqual(subject.state, before)
                self.assertEqual(subject.samples_seen, seen_before)
            self.assertValueClose(subject.update(close_price), EXPECTED_SL5_LL10[index])

        for bad_sample in (math.inf, -math.inf, True, "bad"):
            snapshot = subject.state
            seen_before = subject.samples_seen
            with self.assertRaises(ValueError):
                subject.update(bad_sample)  # type: ignore[arg-type]
            self.assertEqual(subject.state, snapshot)
            self.assertEqual(subject.samples_seen, seen_before)

        overflow_probe = MovingAverageDifference(
            MovingAverageDifferenceParams(short_length=1, long_length=2)
        )
        overflow_probe.update(1e308)
        overflow_snapshot = overflow_probe.state
        with self.assertRaises(ValueError):
            overflow_probe.update(1e308)
        self.assertEqual(overflow_probe.samples_seen, 1)
        self.assertEqual(overflow_probe.state, overflow_snapshot)

        subject.reset()
        self.assertFalse(subject.is_primed())
        self.assertEqual(subject.samples_seen, 0)
        replayed = [subject.update(price) for price in INPUT_CLOSE]
        self.assertSeriesClose(replayed, EXPECTED_SL5_LL10)

        for invalid_length in (0, -1, True, 2.0, 1.5, math.nan, math.inf):
            with self.assertRaises(ValueError):
                MovingAverageDifference(
                    MovingAverageDifferenceParams(
                        short_length=invalid_length,  # type: ignore[arg-type]
                        long_length=23,
                    )
                )
            with self.assertRaises(ValueError):
                MovingAverageDifference(
                    MovingAverageDifferenceParams(
                        short_length=8,
                        long_length=invalid_length,  # type: ignore[arg-type]
                    )
                )

        default_from_factory = create_indicator(Identifier.MOVING_AVERAGE_DIFFERENCE, {})
        self.assertEqual(default_from_factory.metadata().mnemonic, "mad(8, 23)")
        custom_from_factory = create_indicator(
            Identifier.MOVING_AVERAGE_DIFFERENCE,
            {"shortLength": 5, "longLength": 20, "barComponent": BarComponent.MEDIAN},
        )
        self.assertEqual(custom_from_factory.metadata().mnemonic, "mad(5, 20, hl/2)")

        for invalid_payload in (
            {"unknown": 1},
            {"shortLength": None},
            {"longLength": None},
            {"shortLength": 0},
            {"longLength": -1},
            {"shortLength": 8.5},
            {"shortLength": True},
            {"shortLength": 5, "short_length": 5},
        ):
            with self.assertRaises(ValueError):
                create_indicator(Identifier.MOVING_AVERAGE_DIFFERENCE, invalid_payload)


if __name__ == "__main__":
    unittest.main()
