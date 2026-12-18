"""Tests for the streaming Relative Vigor Index."""

from datetime import datetime, timezone
import math
import unittest

from py.entities.bar import Bar
from py.entities.quote import Quote
from py.entities.scalar import Scalar
from py.entities.trade import Trade
from py.indicators.core.descriptors import descriptor_of
from py.indicators.core.identifier import Identifier
from py.indicators.core.input_requirement import InputRequirement
from py.indicators.core.outputs.shape import Shape
from py.indicators.factory.factory import create_indicator
from py.indicators.john_ehlers.relative_vigor_index import (
    RelativeVigorIndex, RelativeVigorIndexOutput, RelativeVigorIndexParams,
)
from py.indicators.john_ehlers.relative_vigor_index import test_testdata as data

_TIME = datetime(2020, 1, 2, tzinfo=timezone.utc)
_CASES = (
    (1, 'fir', data.EXPECTED_L1_M0_RVI, data.EXPECTED_L1_M0_SIG),
    (1, 'lag', data.EXPECTED_L1_M1_RVI, data.EXPECTED_L1_M1_SIG),
    (2, 'fir', data.EXPECTED_L2_M0_RVI, data.EXPECTED_L2_M0_SIG),
    (2, 'lag', data.EXPECTED_L2_M1_RVI, data.EXPECTED_L2_M1_SIG),
    (3, 'fir', data.EXPECTED_L3_M0_RVI, data.EXPECTED_L3_M0_SIG),
    (3, 'lag', data.EXPECTED_L3_M1_RVI, data.EXPECTED_L3_M1_SIG),
    (5, 'fir', data.EXPECTED_L5_M0_RVI, data.EXPECTED_L5_M0_SIG),
    (5, 'lag', data.EXPECTED_L5_M1_RVI, data.EXPECTED_L5_M1_SIG),
    (8, 'fir', data.EXPECTED_L8_M0_RVI, data.EXPECTED_L8_M0_SIG),
    (8, 'lag', data.EXPECTED_L8_M1_RVI, data.EXPECTED_L8_M1_SIG),
    (9, 'fir', data.EXPECTED_L9_M0_RVI, data.EXPECTED_L9_M0_SIG),
    (9, 'lag', data.EXPECTED_L9_M1_RVI, data.EXPECTED_L9_M1_SIG),
    (10, 'fir', data.EXPECTED_L10_M0_RVI, data.EXPECTED_L10_M0_SIG),
    (10, 'lag', data.EXPECTED_L10_M1_RVI, data.EXPECTED_L10_M1_SIG),
    (14, 'fir', data.EXPECTED_L14_M0_RVI, data.EXPECTED_L14_M0_SIG),
    (14, 'lag', data.EXPECTED_L14_M1_RVI, data.EXPECTED_L14_M1_SIG),
    (20, 'fir', data.EXPECTED_L20_M0_RVI, data.EXPECTED_L20_M0_SIG),
    (20, 'lag', data.EXPECTED_L20_M1_RVI, data.EXPECTED_L20_M1_SIG),
    (64, 'fir', data.EXPECTED_L64_M0_RVI, data.EXPECTED_L64_M0_SIG),
    (64, 'lag', data.EXPECTED_L64_M1_RVI, data.EXPECTED_L64_M1_SIG),
    (246, 'fir', data.EXPECTED_L246_M0_RVI, data.EXPECTED_L246_M0_SIG),
    (246, 'lag', data.EXPECTED_L246_M1_RVI, data.EXPECTED_L246_M1_SIG),
    (248, 'fir', data.EXPECTED_L248_M0_RVI, data.EXPECTED_L248_M0_SIG),
    (248, 'lag', data.EXPECTED_L248_M1_RVI, data.EXPECTED_L248_M1_SIG),
    (249, 'fir', data.EXPECTED_L249_M0_RVI, data.EXPECTED_L249_M0_SIG),
    (249, 'lag', data.EXPECTED_L249_M1_RVI, data.EXPECTED_L249_M1_SIG),
    (252, 'fir', data.EXPECTED_L252_M0_RVI, data.EXPECTED_L252_M0_SIG),
    (252, 'lag', data.EXPECTED_L252_M1_RVI, data.EXPECTED_L252_M1_SIG),
)


class TestRelativeVigorIndex(unittest.TestCase):
    def assert_number(self, actual: float, expected: float) -> None:
        if math.isnan(expected):
            self.assertTrue(math.isnan(actual))
        else:
            self.assertAlmostEqual(actual, expected, delta=1e-14)

    def test_reference_bars(self) -> None:
        for length, mode, values, signals in _CASES:
            with self.subTest(length=length, mode=mode):
                subject = RelativeVigorIndex(RelativeVigorIndexParams(length, mode))
                for i, (open_price, high, low, close, value, signal) in enumerate(zip(
                    data.INPUT_OPEN, data.INPUT_HIGH, data.INPUT_LOW, data.INPUT_CLOSE,
                    values, signals, strict=True,
                )):
                    bar = Bar(_TIME, open_price, high, low, close, 0.0)
                    with self.subTest(bar=i):
                        value_output, signal_output = subject.update_bar(bar)
                        self.assertEqual((value_output.time, signal_output.time), (_TIME, _TIME))
                        self.assert_number(value_output.value, value)
                        self.assert_number(signal_output.value, signal)
                        self.assertEqual(subject.is_primed(), not math.isnan(value))
                        self.assertEqual(subject.is_signal_primed(), not math.isnan(signal))

    def test_invalid_samples_and_reset(self) -> None:
        for mode in ('fir', 'lag'):
            with self.subTest(mode=mode):
                subject = RelativeVigorIndex(RelativeVigorIndexParams(1, mode))
                for _ in range(3):
                    self.assert_number(subject.update_ohlc(0, 2, 0, 1).value, math.nan)
                for i in range(4):
                    prices = [0, 2, 0, 1]
                    prices[i] = math.nan
                    self.assertTrue(all(math.isnan(v) for v in subject.update_ohlc(*prices)))
                    prices[i] = math.inf
                    with self.assertRaisesRegex(ValueError, 'finite or NaN'):
                        subject.update_ohlc(*prices)
                for update, sample in (
                    (subject.update_scalar, Scalar(_TIME, 1)),
                    (subject.update_quote, Quote(_TIME, 1, 2, 0, 0)),
                    (subject.update_trade, Trade(_TIME, 1, 0)),
                ):
                    with self.assertRaisesRegex(ValueError, 'OHLC bar'):
                        update(sample)
                self.assertFalse(subject.is_primed())
                value, signal = subject.update_ohlc(0, 2, 0, 1)
                self.assertEqual(value, 0.5)
                self.assert_number(signal, math.nan)
                for _ in range(4):
                    subject.update_ohlc(2, 2, 2, 2)
                self.assertEqual(subject.value, 0.5)
                self.assertEqual(subject.signal, 0.5)

                subject.reset()
                self.assertFalse(subject.is_primed())
                self.assertFalse(subject.is_signal_primed())
                self.assertTrue(math.isnan(subject.value) and math.isnan(subject.signal))
                for i in range(7):
                    value, signal = subject.update_ohlc(2, 2, 2, 2)
                    self.assert_number(value, 0.0 if i >= 3 else math.nan)
                    first_signal = 6 if mode == 'fir' else 4
                    self.assert_number(signal, 0.0 if i >= first_signal else math.nan)

    def test_exact_nonzero_range_guard(self) -> None:
        for high, low, close, expected in ((0, 1, 1, -1), (1e-309, 0, 1e-309, 1)):
            subject = RelativeVigorIndex(RelativeVigorIndexParams(1))
            for _ in range(4):
                value, _ = subject.update_ohlc(0, high, low, close)
            self.assertEqual(value, expected)

    def test_factory_params_and_metadata(self) -> None:
        identifier = Identifier.RELATIVE_VIGOR_INDEX
        self.assertEqual(create_indicator(identifier).metadata().mnemonic, 'rvi(10, fir)')
        self.assertEqual(create_indicator(identifier, {'length': 3}).metadata().mnemonic,
                         'rvi(3, fir)')
        subject = create_indicator(identifier, {'length': 8, 'triggerMode': 'lag'})
        metadata = subject.metadata()
        self.assertEqual(metadata.identifier, identifier)
        self.assertEqual(metadata.mnemonic, 'rvi(8, lag)')
        self.assertEqual(metadata.description, 'Relative Vigor Index (RVI)')
        self.assertEqual([o.mnemonic for o in metadata.outputs],
                         ['rvi(8, lag)', 'rvi-signal(8, lag)'])
        self.assertEqual([o.kind for o in metadata.outputs], list(RelativeVigorIndexOutput))
        self.assertTrue(all(o.shape == Shape.SCALAR for o in metadata.outputs))
        self.assertEqual(descriptor_of(identifier).input_requirement, InputRequirement.BAR_INPUT)
        for params in (
            {'length': 0}, {'length': 1.5}, {'length': True}, {'length': None},
            {'trigger_mode': 'EMA'}, {'trigger_mode': None}, {'barComponent': 1},
        ):
            with self.subTest(params=params), self.assertRaises(ValueError):
                create_indicator(identifier, params)

