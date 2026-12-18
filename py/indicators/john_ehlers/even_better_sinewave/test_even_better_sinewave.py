"""Tests for Ehlers' Even Better Sinewave."""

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
from py.indicators.john_ehlers.even_better_sinewave import (
    EvenBetterSinewave, EvenBetterSinewaveOutput, EvenBetterSinewaveParams,
    even_better_sinewave_mnemonic, test_testdata as data,
)

REFERENCE_CASES = (
    (40, 10, data.EXPECTED_D40_LP10_VALUE),
    (20, 10, data.EXPECTED_D20_LP10_VALUE),
    (5, 10, data.EXPECTED_D5_LP10_VALUE),
    (10, 10, data.EXPECTED_D10_LP10_VALUE),
    (60, 10, data.EXPECTED_D60_LP10_VALUE),
    (80, 10, data.EXPECTED_D80_LP10_VALUE),
    (40.5, 10, data.EXPECTED_D40_5_LP10_VALUE),
    (40, 10.5, data.EXPECTED_D40_LP10_5_VALUE),
    (40, 6, data.EXPECTED_D40_LP6_VALUE),
    (40, 20, data.EXPECTED_D40_LP20_VALUE),
    (252, 10, data.EXPECTED_D252_LP10_VALUE),
    (500, 10, data.EXPECTED_D500_LP10_VALUE),
)


class TestEvenBetterSinewave(unittest.TestCase):
    def assert_value(self, actual, expected, context=""):
        if math.isnan(expected):
            self.assertTrue(math.isnan(actual), context)
        else:
            self.assertAlmostEqual(actual, expected, delta=1e-13, msg=context)

    def test_reference_fixtures(self):
        for duration, smoothing_period, expected in REFERENCE_CASES:
            with self.subTest(duration=duration, smoothing_period=smoothing_period):
                indicator = EvenBetterSinewave(EvenBetterSinewaveParams(duration, smoothing_period))
                self.assertFalse(indicator.is_primed())
                self.assertTrue(math.isnan(indicator.value))
                self.assertEqual(len(expected), len(data.INPUT_CLOSE))
                for i, (sample, want) in enumerate(zip(data.INPUT_CLOSE, expected)):
                    self.assertEqual(math.isnan(want), i < 4)
                    self.assert_value(indicator.update(sample), want, f"bar {i}")
                    self.assertEqual(indicator.is_primed(), i >= 4)
                    self.assert_value(indicator.value, want, f"latest value at bar {i}")

    def test_recovery_and_reset(self):
        indicator = EvenBetterSinewave()
        for _ in range(2):
            self.assertFalse(indicator.is_primed())
            self.assertTrue(math.isnan(indicator.value))
            for i, (sample, want) in enumerate(zip(data.INPUT_CLOSE, data.EXPECTED_D40_LP10_VALUE)):
                before, primed = indicator.value, indicator.is_primed()
                self.assertTrue(math.isnan(indicator.update(math.nan)))
                for invalid in (math.inf, -math.inf, 1e308, True, "invalid"):
                    with self.assertRaises(ValueError):
                        indicator.update(invalid)
                self.assert_value(indicator.value, before)
                self.assertEqual(indicator.is_primed(), primed)
                self.assert_value(indicator.update(sample), want, f"bar {i}")
                self.assertEqual(indicator.is_primed(), i >= 4)
            indicator.reset()

    def test_zero_power(self):
        zero = EvenBetterSinewave()
        for _ in range(4):
            self.assertTrue(math.isnan(zero.update(0.0)))
        self.assertEqual(zero.update(0.0), 0.0)

        # After the impulse decays, its squared amplitudes underflow to zero.
        tiny = EvenBetterSinewave(EvenBetterSinewaveParams(5, 2))
        tiny.update(1e-159)
        for _ in range(6):
            previous = tiny.update(0.0)
        self.assertTrue(math.isfinite(previous))
        self.assertNotEqual(previous, 0.0)
        self.assertEqual(tiny.update(0.0), previous)

    def test_invalid_periods(self):
        for field, minimum in (("duration", 5), ("smoothing_period", 2)):
            for value in (minimum - 0.1, math.nan, math.inf, -math.inf, 1e300, True):
                with self.subTest(field=field, value=value), self.assertRaises(ValueError):
                    EvenBetterSinewave(EvenBetterSinewaveParams(**{field: value}))

    def test_entity_routing(self):
        scalar = EvenBetterSinewave()
        bar_close = EvenBetterSinewave()
        bar_open = EvenBetterSinewave(EvenBetterSinewaveParams(bar_component=BarComponent.OPEN))
        quote_mid = EvenBetterSinewave()
        quote_bid = EvenBetterSinewave(EvenBetterSinewaveParams(quote_component=QuoteComponent.BID))
        trade_price = EvenBetterSinewave()
        trade_volume = EvenBetterSinewave(EvenBetterSinewaveParams(trade_component=TradeComponent.VOLUME))
        open_control = EvenBetterSinewave()
        start = datetime.datetime(2020, 1, 2, tzinfo=datetime.timezone.utc)
        for i, sample in enumerate(data.INPUT_CLOSE):
            timestamp = start + datetime.timedelta(days=i)
            bar = Bar(timestamp, data.INPUT_OPEN[i], data.INPUT_HIGH[i], data.INPUT_LOW[i], sample, 1000)
            expected = data.EXPECTED_D40_LP10_VALUE[i]
            for output, in (
                scalar.update_scalar(Scalar(timestamp, sample)),
                bar_close.update_bar(bar),
                quote_mid.update_quote(Quote(timestamp, sample - 1, sample + 1, 10, 10)),
                quote_bid.update_quote(Quote(timestamp, sample, sample + 2, 10, 10)),
                trade_price.update_trade(Trade(timestamp, sample, 10)),
                trade_volume.update_trade(Trade(timestamp, 10, sample)),
            ):
                self.assertEqual(output.time, timestamp)
                self.assert_value(output.value, expected, f"bar {i}")
            output, = bar_open.update_bar(bar)
            self.assertEqual(output.time, timestamp)
            self.assert_value(output.value, open_control.update(data.INPUT_OPEN[i]), f"bar {i}")

    def test_mnemonic_metadata_and_factory(self):
        for components, suffix in (
            ({}, ""),
            ({"bar_component": BarComponent.CLOSE, "quote_component": QuoteComponent.MID,
              "trade_component": TradeComponent.PRICE}, ""),
            ({"bar_component": BarComponent.OPEN}, ", o"),
            ({"quote_component": QuoteComponent.BID}, ", b"),
            ({"trade_component": TradeComponent.VOLUME}, ", v"),
            ({"bar_component": BarComponent.OPEN, "quote_component": QuoteComponent.BID}, ", o, b"),
            ({"bar_component": BarComponent.OPEN, "trade_component": TradeComponent.VOLUME}, ", o, v"),
            ({"quote_component": QuoteComponent.BID, "trade_component": TradeComponent.VOLUME}, ", b, v"),
        ):
            params = EvenBetterSinewaveParams(**components)
            mnemonic = f"ebs(40, 10{suffix})"
            self.assertEqual(even_better_sinewave_mnemonic(params), mnemonic)
            self.assertEqual(EvenBetterSinewave(params).metadata().mnemonic, mnemonic)

        identifier = Identifier.EVEN_BETTER_SINEWAVE
        metadata = create_indicator(identifier).metadata()
        self.assertEqual(metadata.identifier, identifier)
        self.assertEqual(metadata.description, "Even Better Sinewave (EBS) ebs(40, 10)")
        output, = metadata.outputs
        self.assertEqual(output.kind, EvenBetterSinewaveOutput.VALUE)
        self.assertEqual(output.shape, Shape.SCALAR)
        self.assertEqual(output.mnemonic, metadata.mnemonic)
        descriptor, = descriptor_of(identifier).outputs
        self.assertEqual((descriptor.role, descriptor.pane), (Role.BOUNDED_OSCILLATOR, Pane.OWN))
        for params, mnemonic in (
            ({"duration": 40.5, "smoothingPeriod": 10.5}, "ebs(40.5, 10.5)"),
            ({"smoothing_period": 10.5}, "ebs(40, 10.5)"),
        ):
            self.assertEqual(create_indicator(identifier, params).metadata().mnemonic, mnemonic)
        with self.assertRaises(ValueError):
            create_indicator(identifier, {"smoothingPeriod": 1})
