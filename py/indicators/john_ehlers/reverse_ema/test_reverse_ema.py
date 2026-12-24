"""Tests for Ehlers' Reverse EMA."""

from datetime import datetime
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
from py.indicators.john_ehlers.reverse_ema import (
    ReverseEma, ReverseEmaOutput, ReverseEmaParams, default_params, reverse_ema_mnemonic,
    test_testdata as testdata,
)


class TestReverseEma(unittest.TestCase):
    def test_reference_cases(self) -> None:
        cases = (
            (0.001, testdata.EXPECTED_A0_001), (0.005, testdata.EXPECTED_A0_005),
            (0.01, testdata.EXPECTED_A0_01), (0.02, testdata.EXPECTED_A0_02),
            (0.05, testdata.EXPECTED_A0_05), (0.075, testdata.EXPECTED_A0_075),
            (0.1, testdata.EXPECTED_A0_1), (0.15, testdata.EXPECTED_A0_15),
            (0.2, testdata.EXPECTED_A0_2), (0.3, testdata.EXPECTED_A0_3),
            (0.5, testdata.EXPECTED_A0_5), (0.8, testdata.EXPECTED_A0_8),
            (0.99, testdata.EXPECTED_A0_99), (1.0, testdata.EXPECTED_A1),
        )
        self.assertEqual(len(testdata.INPUT_CLOSE), 252)
        for alpha, expected in cases:
            with self.subTest(alpha=alpha):
                subject = ReverseEma.create(ReverseEmaParams(alpha=alpha))
                for i, (sample, expected_value) in enumerate(zip(testdata.INPUT_CLOSE, expected, strict=True)):
                    actual = subject.update(sample)
                    self.assertEqual(subject.is_primed(), i >= 8)
                    if math.isnan(expected_value):
                        self.assertTrue(math.isnan(actual), f"bar {i + 1}")
                    else:
                        self.assertAlmostEqual(actual, expected_value, delta=1e-13, msg=f"bar {i + 1}")

    def test_missing_and_invalid_samples_reset_and_replay(self) -> None:
        subject, control = ReverseEma.create_default(), ReverseEma.create_default()
        self.assertEqual(subject.alpha, 0.1)
        self.assertEqual(subject.warmup_bars(), 8)
        for i, sample in enumerate(testdata.INPUT_CLOSE):
            latest = subject.value()
            self.assertTrue(math.isnan(subject.update(math.nan)))
            for invalid in (math.inf, -math.inf):
                with self.assertRaisesRegex(ValueError, "sample must be finite or NaN"):
                    subject.update(invalid)
            if math.isnan(latest):
                self.assertTrue(math.isnan(subject.value()))
            else:
                self.assertEqual(subject.value(), latest)
            actual, expected = subject.update(sample), control.update(sample)
            if i < 8:
                self.assertTrue(math.isnan(actual))
            else:
                self.assertEqual(actual, expected)
        self.assertEqual(subject.value(), control.value())
        subject.reset()
        self.assertFalse(subject.is_primed())
        self.assertTrue(math.isnan(subject.value()))
        for sample in testdata.INPUT_CLOSE[:8]:
            self.assertTrue(math.isnan(subject.update(sample)))
        self.assertAlmostEqual(subject.update(testdata.INPUT_CLOSE[8]), testdata.EXPECTED_A0_1[8], delta=1e-13)

    def test_alpha_domain_and_eight_bar_difference(self) -> None:
        for alpha in (0, -0.1, 1.001, math.nan, math.inf, -math.inf):
            with self.subTest(alpha=alpha), self.assertRaisesRegex(ValueError, "alpha must be finite"):
                ReverseEma(ReverseEmaParams(alpha=alpha))
        self.assertEqual(ReverseEma(ReverseEmaParams(alpha=1e-300)).metadata().mnemonic, "reema(1e-300)")
        subject = ReverseEma(ReverseEmaParams(alpha=1))
        for i, sample in enumerate(testdata.INPUT_CLOSE):
            actual = subject.update(sample)
            if i >= 8:
                self.assertEqual(actual, sample - testdata.INPUT_CLOSE[i - 8])

    def test_mnemonic_metadata_and_factory(self) -> None:
        for bar, quote, trade, suffix in (
            (None, None, None, ""), (BarComponent.OPEN, None, None, ", o"),
            (None, QuoteComponent.BID, None, ", b"), (None, None, TradeComponent.VOLUME, ", v"),
            (BarComponent.OPEN, QuoteComponent.BID, None, ", o, b"),
            (BarComponent.OPEN, None, TradeComponent.VOLUME, ", o, v"),
            (None, QuoteComponent.BID, TradeComponent.VOLUME, ", b, v"),
            (BarComponent.CLOSE, QuoteComponent.MID, TradeComponent.PRICE, ""),
        ):
            params = ReverseEmaParams(0.1, bar, quote, trade)
            mnemonic = f"reema(0.1{suffix})"
            self.assertEqual(reverse_ema_mnemonic(params), mnemonic)
            metadata = ReverseEma(params).metadata()
            self.assertEqual(metadata.identifier, Identifier.REVERSE_EMA)
            self.assertEqual(metadata.mnemonic, mnemonic)
            self.assertEqual(metadata.description, f"Reverse EMA (REEMA) {mnemonic}")
            self.assertEqual(len(metadata.outputs), 1)
            self.assertEqual(metadata.outputs[0].mnemonic, mnemonic)
            self.assertEqual(metadata.outputs[0].shape, Shape.SCALAR)
            self.assertEqual(metadata.outputs[0].kind, ReverseEmaOutput.VALUE)

        self.assertEqual(create_indicator(Identifier.REVERSE_EMA).metadata().mnemonic, "reema(0.1)")
        self.assertEqual(create_indicator(Identifier.REVERSE_EMA, {
            "alpha": 0.5, "barComponent": BarComponent.OPEN,
        }).metadata().mnemonic, "reema(0.5, o)")
        for invalid in ({"alpha": 0}, {"alpha": None}, {"alpha": "0.1"}):
            with self.assertRaises(ValueError):
                create_indicator(Identifier.REVERSE_EMA, invalid)

    def test_timestamped_entities(self) -> None:
        time = datetime(2024, 1, 2)
        bar = Bar(time, testdata.INPUT_OPEN[0], testdata.INPUT_HIGH[0], testdata.INPUT_LOW[0],
                  testdata.INPUT_CLOSE[0], 10.0)
        quote, trade = Quote(time, 1.0, 3.0, 4.0, 5.0), Trade(time, 2.0, 3.0)
        for params, samples in (
            (default_params(), (2.0, bar.close, 2.0, 2.0)),
            (ReverseEmaParams(0.1, BarComponent.OPEN, QuoteComponent.BID, TradeComponent.VOLUME),
             (2.0, bar.open, 1.0, 3.0)),
        ):
            subject, control = ReverseEma(params), ReverseEma(params)
            for sample in testdata.INPUT_CLOSE[:8]:
                subject.update(sample)
                control.update(sample)
            outputs = (subject.update_scalar(Scalar(time, 2.0)), subject.update_bar(bar),
                       subject.update_quote(quote), subject.update_trade(trade))
            for output, sample in zip(outputs, samples, strict=True):
                self.assertEqual(len(output), 1)
                self.assertIsInstance(output[0], Scalar)
                self.assertEqual(output[0].time, time)
                self.assertEqual(output[0].value, control.update(sample))
