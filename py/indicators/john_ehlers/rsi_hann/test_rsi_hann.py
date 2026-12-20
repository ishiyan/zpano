"""Streaming and integration tests for RSI Hann."""

from datetime import datetime, timedelta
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
from py.indicators.factory.factory import create_indicator
from py.indicators.john_ehlers.rsi_hann import (
    RsiHann, RsiHannOutput, RsiHannParams, default_params, rsi_hann_mnemonic, test_testdata,
)


class TestRsiHann(unittest.TestCase):
    def compare(self, actual, expected):
        if math.isnan(expected):
            self.assertTrue(math.isnan(actual))
        else:
            self.assertAlmostEqual(actual, expected, delta=1e-13)
            self.assertLessEqual(abs(actual), 1.0)

    def test_reference_series(self):
        cases = (
            (1, test_testdata.EXPECTED_L1), (2, test_testdata.EXPECTED_L2),
            (3, test_testdata.EXPECTED_L3), (5, test_testdata.EXPECTED_L5),
            (8, test_testdata.EXPECTED_L8), (10, test_testdata.EXPECTED_L10),
            (14, test_testdata.EXPECTED_L14), (20, test_testdata.EXPECTED_L20),
            (30, test_testdata.EXPECTED_L30), (126, test_testdata.EXPECTED_L126),
            (251, test_testdata.EXPECTED_L251), (252, test_testdata.EXPECTED_L252),
        )
        for length, expected in cases:
            with self.subTest(length=length):
                indicator = RsiHann(RsiHannParams(length))
                self.assertEqual(indicator.warmup_bars(), length)
                for i, (sample, want) in enumerate(zip(test_testdata.INPUT_CLOSE, expected, strict=True)):
                    self.compare(indicator.update(sample), want)
                    self.compare(indicator.value, want)
                    self.assertEqual(indicator.is_primed(), i >= length)

    def test_flat_windows_and_reset(self):
        indicator = RsiHann(RsiHannParams(3))
        for sample in (-2.0, -1.0, 0.0):
            self.assertTrue(math.isnan(indicator.update(sample)))
        for _ in range(4):
            self.assertEqual(indicator.update(1.0), 1.0)
        indicator.reset()
        self.assertFalse(indicator.is_primed())
        self.assertTrue(math.isnan(indicator.value))
        for _ in range(3):
            self.assertTrue(math.isnan(indicator.update(1.0)))
        self.assertEqual(indicator.update(1.0), 0.0)
        indicator = RsiHann()
        first = [indicator.update(sample) for sample in test_testdata.INPUT_CLOSE]
        indicator.reset()
        for sample, want in zip(test_testdata.INPUT_CLOSE, first, strict=True):
            self.compare(indicator.update(sample), want)

    def test_invalid_samples_leave_state_intact(self):
        indicator = RsiHann(RsiHannParams(2))
        self.assertTrue(math.isnan(indicator.update(-1e308)))
        for sample in (math.nan, math.inf, -math.inf, 1e308):
            with self.assertRaises(ValueError):
                indicator.update(sample)
        self.assertTrue(math.isnan(indicator.update(-1e308)))
        self.assertEqual(indicator.update(-1e308), 0.0)

        indicator = RsiHann(RsiHannParams(1))
        indicator.update(0.0)
        self.assertEqual(indicator.update(1.0), 1.0)
        with self.assertRaises(ValueError):
            indicator.update(1e308)
        self.assertTrue(indicator.is_primed())
        self.assertEqual(indicator.value, 1.0)
        self.assertEqual(indicator.update(1.0), 1.0)

    def test_bar_input_matches_reference(self):
        indicator = RsiHann()
        start = datetime(2022, 1, 1)
        for i, (open_price, high, low, close, want) in enumerate(zip(
            test_testdata.INPUT_OPEN, test_testdata.INPUT_HIGH, test_testdata.INPUT_LOW,
            test_testdata.INPUT_CLOSE, test_testdata.EXPECTED_L14, strict=True,
        )):
            time = start + timedelta(days=i)
            output, = indicator.update_bar(Bar(time, open_price, high, low, close, 0.0))
            self.assertEqual(output.time, time)
            self.compare(output.value, want)

    def test_configured_inputs(self):
        indicator = RsiHann(RsiHannParams(1, BarComponent.OPEN, QuoteComponent.BID, TradeComponent.VOLUME))
        time = datetime(2022, 1, 1)
        updates = (
            (indicator.update_bar, Bar(time, 1, 5, 0, 4, 0), Bar(time, 2, 5, 0, 3, 0)),
            (indicator.update_quote, Quote(time, 1, 9, 0, 0), Quote(time, 2, 5, 0, 0)),
            (indicator.update_trade, Trade(time, 4, 1), Trade(time, 3, 2)),
            (indicator.update_scalar, Scalar(time, 1), Scalar(time, 2)),
        )
        for update, first, second in updates:
            indicator.reset()
            self.assertTrue(math.isnan(update(first)[0].value))
            output, = update(second)
            self.assertEqual(output.time, time)
            self.assertEqual(output.value, 1.0)

    def test_metadata_and_mnemonics(self):
        self.assertEqual(rsi_hann_mnemonic(default_params()), "rsih(14)")
        for bar, quote, trade, suffix in (
            (None, None, None, ""),
            (BarComponent.OPEN, None, None, ", o"),
            (None, QuoteComponent.BID, None, ", b"),
            (None, None, TradeComponent.VOLUME, ", v"),
            (BarComponent.OPEN, QuoteComponent.BID, None, ", o, b"),
            (BarComponent.OPEN, None, TradeComponent.VOLUME, ", o, v"),
            (None, QuoteComponent.BID, TradeComponent.VOLUME, ", b, v"),
        ):
            metadata = RsiHann(RsiHannParams(14, bar, quote, trade)).metadata()
            self.assertEqual(metadata.identifier, Identifier.RSI_HANN)
            self.assertEqual(metadata.mnemonic, f"rsih(14{suffix})")
            self.assertIn("RSIH", metadata.description)
            output, = metadata.outputs
            self.assertEqual(output.kind, RsiHannOutput.VALUE)
            self.assertEqual(output.shape, Shape.SCALAR)
            self.assertEqual(output.mnemonic, metadata.mnemonic)

    def test_factory_defaults_and_validation(self):
        self.assertEqual(create_indicator(Identifier.RSI_HANN, {}).metadata().mnemonic, "rsih(14)")
        configured = create_indicator(Identifier.RSI_HANN, {"length": 1, "barComponent": BarComponent.OPEN})
        self.assertEqual(configured.metadata().mnemonic, "rsih(1, o)")
        for length in (0, -1, 1.5, True, None, "14"):
            with self.subTest(length=length), self.assertRaises(ValueError):
                create_indicator(Identifier.RSI_HANN, {"length": length})
