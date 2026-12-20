"""Tests for Ehlers' Inverse Fisher Cyber Cycle."""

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
from py.indicators.john_ehlers.inverse_fisher_cyber_cycle import (
    InverseFisherCyberCycle, InverseFisherCyberCycleOutput, InverseFisherCyberCycleParams,
    default_params, inverse_fisher_cyber_cycle_mnemonic, test_testdata as testdata,
)


class TestInverseFisherCyberCycle(unittest.TestCase):
    def test_reference_cases(self) -> None:
        cases = (
            (0.001, testdata.EXPECTED_A0_001), (0.005, testdata.EXPECTED_A0_005),
            (0.01, testdata.EXPECTED_A0_01), (0.03, testdata.EXPECTED_A0_03),
            (0.05, testdata.EXPECTED_A0_05), (0.07, testdata.EXPECTED_A0_07),
            (0.1, testdata.EXPECTED_A0_1), (0.15, testdata.EXPECTED_A0_15),
            (0.25, testdata.EXPECTED_A0_25), (0.5, testdata.EXPECTED_A0_5),
            (0.9, testdata.EXPECTED_A0_9), (1.0, testdata.EXPECTED_A1),
        )
        self.assertEqual(len(testdata.INPUT_CLOSE), 252)
        for alpha, expected in cases:
            with self.subTest(alpha=alpha):
                subject = InverseFisherCyberCycle(InverseFisherCyberCycleParams(alpha))
                self.assertEqual(subject.warmup_bars(), 0)
                self.assertFalse(subject.is_primed())
                self.assertTrue(math.isnan(subject.value()))
                for i, (price, target) in enumerate(zip(testdata.INPUT_CLOSE, expected, strict=True)):
                    actual = subject.update(price)
                    self.assertTrue(subject.is_primed())
                    self.assertTrue(math.isfinite(actual))
                    self.assertAlmostEqual(actual, target, delta=1e-13, msg=f"bar {i + 1}")
                    self.assertEqual(subject.value(), actual)

    def test_startup_nan_and_reset(self) -> None:
        subject = InverseFisherCyberCycle()
        self.assertTrue(math.isnan(subject.update(math.nan)))
        self.assertFalse(subject.is_primed())
        other_alpha = InverseFisherCyberCycle(InverseFisherCyberCycleParams(1.0))
        output = [subject.update(price) for price in testdata.INPUT_CLOSE[:6]]
        self.assertEqual(output, [other_alpha.update(price) for price in testdata.INPUT_CLOSE[:6]])
        self.assertTrue(math.isnan(subject.update(math.nan)))
        self.assertEqual(subject.value(), output[-1])
        seventh = subject.update(testdata.INPUT_CLOSE[6])
        self.assertAlmostEqual(seventh, testdata.EXPECTED_A0_07[6], delta=1e-13)
        self.assertNotAlmostEqual(seventh, other_alpha.update(testdata.INPUT_CLOSE[6]), delta=1e-13)
        subject.reset()
        self.assertFalse(subject.is_primed())
        self.assertTrue(math.isnan(subject.value()))
        self.assertEqual(output + [seventh], [subject.update(price) for price in testdata.INPUT_CLOSE[:7]])

    def test_invalid_updates_are_atomic(self) -> None:
        for first, message in ((7e307, "smoother overflowed"), (-7e307, "Cycle arithmetic overflowed")):
            subject = InverseFisherCyberCycle()
            control = InverseFisherCyberCycle()
            self.assertEqual(subject.update(first), math.copysign(1.0, first))
            control.update(first)
            before = subject.value()
            with self.assertRaisesRegex(ValueError, message):
                subject.update(7e307)
            self.assertEqual(subject.value(), before)
            for invalid in (math.inf, -math.inf, True, "10", 10**400):
                with self.subTest(invalid=type(invalid).__name__):
                    with self.assertRaises(ValueError):
                        subject.update(invalid)
                    self.assertEqual(subject.value(), before)
            self.assertEqual(subject.update(0.0), control.update(0.0))
            subject.reset()
            self.assertEqual(subject.update(4e-20), 0.0)

    def test_factory_validation(self) -> None:
        identifier = Identifier.INVERSE_FISHER_CYBER_CYCLE
        self.assertEqual(create_indicator(identifier).metadata().mnemonic, "ifcc(0.07)")
        custom = create_indicator(identifier, {"alpha": 0.5, "barComponent": BarComponent.MEDIAN})
        self.assertEqual(custom.metadata().mnemonic, "ifcc(0.5, hl/2)")
        for alpha in (0, -0.01, 1.01, math.inf, math.nan, 1e-300, True, "0.07", None, 10**400):
            with self.assertRaises(ValueError):
                create_indicator(identifier, {"alpha": alpha})

    def test_metadata_and_mnemonics(self) -> None:
        cases = (
            (default_params(), "ifcc(0.07)"),
            (InverseFisherCyberCycleParams(bar_component=BarComponent.OPEN), "ifcc(0.07, o)"),
            (InverseFisherCyberCycleParams(quote_component=QuoteComponent.BID), "ifcc(0.07, b)"),
            (InverseFisherCyberCycleParams(trade_component=TradeComponent.VOLUME), "ifcc(0.07, v)"),
            (InverseFisherCyberCycleParams(0.07, BarComponent.OPEN, QuoteComponent.BID), "ifcc(0.07, o, b)"),
            (InverseFisherCyberCycleParams(0.07, BarComponent.OPEN, None, TradeComponent.VOLUME), "ifcc(0.07, o, v)"),
            (InverseFisherCyberCycleParams(0.07, None, QuoteComponent.BID, TradeComponent.VOLUME), "ifcc(0.07, b, v)"),
            (InverseFisherCyberCycleParams(1.0, BarComponent.CLOSE, QuoteComponent.MID, TradeComponent.PRICE), "ifcc(1)"),
            (InverseFisherCyberCycleParams(1e-16, BarComponent.AVERAGE, QuoteComponent.WEIGHTED, TradeComponent.VOLUME),
             "ifcc(1e-16, ohlc/4, (bbs+aas)/(bs+as), v)"),
        )
        for params, mnemonic in cases:
            with self.subTest(mnemonic=mnemonic):
                self.assertEqual(inverse_fisher_cyber_cycle_mnemonic(params), mnemonic)
                meta = InverseFisherCyberCycle(params).metadata()
                self.assertEqual(meta.identifier, Identifier.INVERSE_FISHER_CYBER_CYCLE)
                self.assertEqual(meta.mnemonic, mnemonic)
                self.assertEqual(meta.description, f"Inverse Fisher Cyber Cycle (IFCC) {mnemonic}")
                self.assertEqual(len(meta.outputs), 1)
                self.assertEqual(meta.outputs[0].kind, InverseFisherCyberCycleOutput.VALUE)
                self.assertEqual(meta.outputs[0].shape, Shape.SCALAR)
                self.assertEqual(meta.outputs[0].mnemonic, mnemonic)

    def test_timestamped_entities_and_components(self) -> None:
        timestamp = datetime(2024, 1, 2)
        # Scale the fixture bar so both Open and Close yield distinguishable outputs.
        bar = Bar(timestamp, testdata.INPUT_OPEN[0] / 100, testdata.INPUT_HIGH[0] / 100,
                  testdata.INPUT_LOW[0] / 100, testdata.INPUT_CLOSE[0] / 100, 10.0)
        quote = Quote(timestamp, 1.0, 3.0, 4.0, 5.0)
        trade = Trade(timestamp, 2.0, 3.0)
        for params, expected in (
            (default_params(), (2.0, bar.close, 2.0, 2.0)),
            (InverseFisherCyberCycleParams(0.07, BarComponent.OPEN, QuoteComponent.BID, TradeComponent.VOLUME),
             (2.0, bar.open, 1.0, 3.0)),
        ):
            subject = InverseFisherCyberCycle(params)
            control = InverseFisherCyberCycle(params)
            outputs = (subject.update_scalar(Scalar(timestamp, 2.0)), subject.update_bar(bar),
                       subject.update_quote(quote), subject.update_trade(trade))
            for output, price in zip(outputs, expected, strict=True):
                self.assertEqual(len(output), 1)
                self.assertEqual(output[0].time, timestamp)
                self.assertEqual(output[0].value, control.update(price))
