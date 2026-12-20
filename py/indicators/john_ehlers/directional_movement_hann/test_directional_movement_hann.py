"""Tests for John Ehlers' Directional Movement Hann."""

from datetime import datetime
import math
import unittest

from py.entities.bar import Bar
from py.entities.quote import Quote
from py.entities.scalar import Scalar
from py.entities.trade import Trade
from py.indicators.core.identifier import Identifier
from py.indicators.core.outputs.shape import Shape
from py.indicators.factory.factory import create_indicator
from py.indicators.john_ehlers.directional_movement_hann import (
    DirectionalMovementHann, DirectionalMovementHannOutput, DirectionalMovementHannParams,
    default_params, directional_movement_hann_mnemonic, test_testdata as testdata,
)


class TestDirectionalMovementHann(unittest.TestCase):
    def test_reference_cases(self) -> None:
        timestamp = datetime(2024, 1, 2)
        bars = [Bar(timestamp, open_price, high, low, close, 0.0)
                for open_price, high, low, close in zip(testdata.INPUT_OPEN, testdata.INPUT_HIGH,
                                                       testdata.INPUT_LOW, testdata.INPUT_CLOSE, strict=True)]
        self.assertEqual(len(bars), 252)
        cases = (
            (1, testdata.EXPECTED_L1), (2, testdata.EXPECTED_L2), (3, testdata.EXPECTED_L3),
            (5, testdata.EXPECTED_L5), (8, testdata.EXPECTED_L8), (10, testdata.EXPECTED_L10),
            (14, testdata.EXPECTED_L14), (20, testdata.EXPECTED_L20), (30, testdata.EXPECTED_L30),
            (126, testdata.EXPECTED_L126), (251, testdata.EXPECTED_L251), (252, testdata.EXPECTED_L252),
        )
        for length, expected in cases:
            with self.subTest(length=length):
                subject = DirectionalMovementHann(DirectionalMovementHannParams(length))
                self.assertFalse(subject.is_primed())
                self.assertEqual(subject.warmup_bars, length)
                self.assertTrue(math.isnan(subject.value))
                for i, (bar, target) in enumerate(zip(bars, expected, strict=True)):
                    output, = subject.update_bar(bar)
                    self.assertEqual(output.time, timestamp)
                    self.assertEqual(subject.is_primed(), i >= length, f'bar {i}')
                    self.assertEqual(math.isnan(target), i < length, f'bar {i}')
                    if i < length:
                        self.assertTrue(math.isnan(output.value), f'bar {i}')
                        self.assertTrue(math.isnan(subject.value), f'bar {i}')
                    else:
                        self.assertAlmostEqual(output.value, target, delta=1e-13, msg=f'bar {i}')
                        self.assertEqual(subject.value, output.value)
                if length == len(bars):
                    self.assertTrue(math.isfinite(subject.update(bars[-1].high, bars[-1].low)))
                    self.assertTrue(subject.is_primed())

    def test_movement_selection_and_reset(self) -> None:
        subject = DirectionalMovementHann(DirectionalMovementHannParams(1))
        for _ in range(2):
            self.assertFalse(subject.is_primed())
            self.assertTrue(math.isnan(subject.update(10, 8)))
            self.assertEqual(subject.update(13, 6), 3)
            self.assertEqual(subject.state, (3, 2, 3, 0, 3, 3))
            self.assertEqual(subject.update(14, 5), 0)  # Equal outside extensions.
            self.assertEqual(subject.update(13, 6), 0)  # Inside bar.
            self.assertEqual(subject.update(14, 3), -3)
            self.assertEqual(subject.state, (1, 3, 0, 3, -3, -3))
            subject.reset()
            self.assertEqual(subject.state.ema, 0)
            self.assertTrue(math.isnan(subject.value))

    def test_skipped_and_rejected_updates_are_atomic(self) -> None:
        subject = DirectionalMovementHann(DirectionalMovementHannParams(1))
        self.assertTrue(math.isnan(subject.update(math.nan, 0)))
        self.assertTrue(math.isnan(subject.update(0, 0)))
        self.assertEqual(subject.update(1, 0), 1)
        before = subject.state
        self.assertTrue(math.isnan(subject.update(0, math.nan)))
        for high, low in ((math.inf, 0), (0, -math.inf), (1, 2), (1e308, 0)):
            with self.subTest(high=high, low=low), self.assertRaises(ValueError):
                subject.update(high, low)
        self.assertEqual(subject.state, before)
        self.assertEqual(subject.update(2, 0), 1)

        subject.reset()
        subject.update(-1e308, -1e308)
        with self.assertRaisesRegex(ValueError, 'differences overflowed'):
            subject.update(1e308, 1e308)
        self.assertFalse(subject.is_primed())
        self.assertEqual(subject.update(-1e308, -1e308), 0)

    def test_entity_adapters(self) -> None:
        timestamp = datetime(2024, 1, 2)
        subject = DirectionalMovementHann(DirectionalMovementHannParams(1))
        cases = (
            (subject.update_bar, Bar(timestamp, 0, 10, 8, 0, 0), Bar(timestamp, 0, 13, 6, 0, 0), 3),
            (subject.update_quote, Quote(timestamp, 8, 10, 0, 0), Quote(timestamp, 6, 13, 0, 0), 3),
            (subject.update_scalar, Scalar(timestamp, 10), Scalar(timestamp, 13), 3),
            (subject.update_trade, Trade(timestamp, 10, 0), Trade(timestamp, 7, 0), -3),
        )
        for update, first, second, expected in cases:
            subject.reset()
            first_output, = update(first)
            self.assertTrue(math.isnan(first_output.value))
            output, = update(second)
            self.assertIsInstance(output, Scalar)
            self.assertEqual(output.time, timestamp)
            self.assertEqual(output.value, expected)

    def test_metadata_and_factory(self) -> None:
        identifier = Identifier.DIRECTIONAL_MOVEMENT_HANN
        self.assertEqual(default_params().length, 14)
        self.assertEqual(directional_movement_hann_mnemonic(default_params()), 'dmh(14)')
        for params, mnemonic in (({}, 'dmh(14)'), ({'length': 2}, 'dmh(2)')):
            meta = create_indicator(identifier, params).metadata()
            self.assertEqual(meta.identifier, identifier)
            self.assertEqual(meta.mnemonic, mnemonic)
            self.assertEqual(meta.description, f'Directional Movement using Hann Windowing (DMH) {mnemonic}')
            output, = meta.outputs
            self.assertEqual(output.mnemonic, mnemonic)
            self.assertEqual(output.kind, DirectionalMovementHannOutput.VALUE)
            self.assertEqual(output.shape, Shape.SCALAR)
        for length in (0, -1, 1.5, True, math.nan, math.inf, None, '14'):
            with self.subTest(length=length), self.assertRaises(ValueError):
                create_indicator(identifier, {'length': length})
        with self.assertRaises(ValueError):
            create_indicator(identifier, {'barComponent': 1})
