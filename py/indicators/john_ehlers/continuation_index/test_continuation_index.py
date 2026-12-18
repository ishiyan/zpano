"""Tests for Ehlers' Continuation Index."""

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
from py.indicators.john_ehlers.continuation_index import (
    ContinuationIndex,
    ContinuationIndexOutput,
    ContinuationIndexParams,
    continuation_index_mnemonic,
    test_testdata as data,
)


REFERENCE_CASES = (
    (0.8, 8, 40, data.EXPECTED_G0_8_O8_L40),
    (0.8, 8, 20, data.EXPECTED_G0_8_O8_L20),
    (0.8, 8, 60, data.EXPECTED_G0_8_O8_L60),
    (0.8, 8, 21, data.EXPECTED_G0_8_O8_L21),
    (0.8, 8, 2, data.EXPECTED_G0_8_O8_L2),
    (0.8, 8, 252, data.EXPECTED_G0_8_O8_L252),
    (0.0, 8, 40, data.EXPECTED_G0_O8_L40),
    (0.4, 8, 40, data.EXPECTED_G0_4_O8_L40),
    (0.95, 8, 40, data.EXPECTED_G0_95_O8_L40),
    (0.999, 8, 40, data.EXPECTED_G0_999_O8_L40),
    (0.8, 1, 40, data.EXPECTED_G0_8_O1_L40),
    (0.8, 2, 40, data.EXPECTED_G0_8_O2_L40),
    (0.8, 4, 40, data.EXPECTED_G0_8_O4_L40),
    (0.8, 10, 40, data.EXPECTED_G0_8_O10_L40),
    (0.0, 1, 40, data.EXPECTED_G0_O1_L40),
    (0.4, 4, 20, data.EXPECTED_G0_4_O4_L20),
)


class TestContinuationIndex(unittest.TestCase):
    def assert_value(self, actual, expected, context=""):
        if math.isnan(expected):
            self.assertTrue(math.isnan(actual), context)
        else:
            self.assertAlmostEqual(actual, expected, delta=max(1e-13, 5e-13 * abs(expected)), msg=context)

    def test_reference_fixtures(self):
        for gamma, order, length, expected in REFERENCE_CASES:
            with self.subTest(gamma=gamma, order=order, length=length):
                indicator = ContinuationIndex(ContinuationIndexParams(gamma, order, length))
                self.assertFalse(indicator.is_primed())
                self.assertTrue(math.isnan(indicator.value))
                self.assertEqual(indicator.warmup_bars, length - 1)
                self.assertEqual(len(expected), len(data.INPUT_CLOSE))
                for i, (sample, want) in enumerate(zip(data.INPUT_CLOSE, expected)):
                    self.assertEqual(math.isnan(want), i < length - 1)
                    actual = indicator.update(sample)
                    self.assertEqual(indicator.is_primed(), i >= length - 1)
                    self.assert_value(actual, want, f"bar {i}")
                    self.assert_value(indicator.value, actual, f"latest value at bar {i}")

    def test_reset_and_invalid_samples(self):
        indicator = ContinuationIndex()
        for _ in range(2):
            for sample, want in zip(data.INPUT_CLOSE, data.EXPECTED_G0_8_O8_L40):
                before, primed = indicator.value, indicator.is_primed()
                self.assertTrue(math.isnan(indicator.update(math.nan)))
                with self.assertRaises(ValueError):
                    indicator.update(math.inf)
                with self.assertRaises(ValueError):
                    indicator.update(-math.inf)
                self.assert_value(indicator.value, before)
                self.assertEqual(indicator.is_primed(), primed)
                self.assert_value(indicator.update(sample), want)
            indicator.reset()
            self.assertFalse(indicator.is_primed())
            self.assertTrue(math.isnan(indicator.value))

    def test_zero_denominator_length_one_and_overflow(self):
        params = ContinuationIndexParams(gamma=0.0, order=2, length=1)
        indicator = ContinuationIndex(params)
        first = indicator.update(1.0)
        self.assertGreater(first, 0.0)
        self.assertTrue(indicator.is_primed())
        self.assertEqual(indicator.update(1.0), first)

        indicator.reset()
        control = ContinuationIndex(params)
        first = indicator.update(1e308)
        self.assertEqual(control.update(1e308), first)
        with self.assertRaises(ValueError):
            indicator.update(1e308)
        self.assertEqual(indicator.value, first)
        self.assertEqual(indicator.update(0.0), control.update(0.0))

        for sample, expected in ((100.0, 1.0), (-100.0, -1.0)):
            saturation = ContinuationIndex(ContinuationIndexParams(length=252))
            for _ in range(251):
                self.assertTrue(math.isnan(saturation.update(0.0)))
            self.assertEqual(saturation.update(sample), expected)

    def test_entity_routing(self):
        bar_open = ContinuationIndex(ContinuationIndexParams(bar_component=BarComponent.OPEN))
        scalar = ContinuationIndex()
        quote_mid = ContinuationIndex()
        trade_price = ContinuationIndex()
        bar_close = ContinuationIndex()
        start_time = datetime.datetime(2020, 1, 2, tzinfo=datetime.timezone.utc)
        for i, sample in enumerate(data.INPUT_OPEN):
            timestamp = start_time + datetime.timedelta(days=i)
            bar = Bar(timestamp, sample, data.INPUT_HIGH[i], data.INPUT_LOW[i], data.INPUT_CLOSE[i], 1000)
            scalar_out, = scalar.update_scalar(Scalar(timestamp, sample))
            outputs = (
                bar_open.update_bar(bar),
                quote_mid.update_quote(Quote(timestamp, sample - 1.0, sample + 1.0, 10, 10)),
                trade_price.update_trade(Trade(timestamp, sample, 10)),
            )
            self.assertEqual(scalar_out.time, timestamp)
            for output, in outputs:
                self.assertEqual(output.time, timestamp)
                self.assert_value(output.value, scalar_out.value)
            close_out, = bar_close.update_bar(bar)
            self.assert_value(close_out.value, data.EXPECTED_G0_8_O8_L40[i])

    def test_mnemonic_metadata_and_factory(self):
        cases = (
            ({}, ""),
            ({"bar_component": BarComponent.OPEN}, ", o"),
            ({"quote_component": QuoteComponent.BID}, ", b"),
            ({"trade_component": TradeComponent.VOLUME}, ", v"),
            ({"bar_component": BarComponent.OPEN, "quote_component": QuoteComponent.BID}, ", o, b"),
            ({"bar_component": BarComponent.OPEN, "trade_component": TradeComponent.VOLUME}, ", o, v"),
            ({"quote_component": QuoteComponent.BID, "trade_component": TradeComponent.VOLUME}, ", b, v"),
        )
        identifier = Identifier.CONTINUATION_INDEX
        for components, suffix in cases:
            params = ContinuationIndexParams(**components)
            mnemonic = f"coni(0.8, 8, 40{suffix})"
            self.assertEqual(continuation_index_mnemonic(params), mnemonic)
            self.assertEqual(ContinuationIndex(params).metadata().mnemonic, mnemonic)

        metadata = create_indicator(identifier).metadata()
        self.assertEqual(metadata.identifier, identifier)
        self.assertEqual(metadata.mnemonic, "coni(0.8, 8, 40)")
        self.assertEqual(metadata.description, "Continuation Index (CONI) coni(0.8, 8, 40)")
        output, = metadata.outputs
        self.assertEqual(output.kind, ContinuationIndexOutput.VALUE)
        self.assertEqual(output.shape, Shape.SCALAR)
        self.assertEqual(output.mnemonic, metadata.mnemonic)
        descriptor = descriptor_of(identifier)
        self.assertEqual(descriptor.outputs[0].role, Role.BOUNDED_OSCILLATOR)
        self.assertEqual(descriptor.outputs[0].pane, Pane.OWN)

        override = create_indicator(identifier, {"gamma": 0, "length": 1, "barComponent": BarComponent.OPEN.value})
        self.assertEqual(override.metadata().mnemonic, "coni(0, 8, 1, o)")
        for invalid in (
            {"gamma": -0.1}, {"gamma": 1.0}, {"gamma": math.nan}, {"gamma": math.inf},
            {"gamma": False}, {"order": 0}, {"order": 11}, {"order": 1.5}, {"order": True},
            {"length": 0}, {"length": -1}, {"length": 1.5}, {"length": True}, {"gamma": None},
        ):
            with self.subTest(invalid=invalid), self.assertRaises(ValueError):
                create_indicator(identifier, invalid)
