"""Streaming and integration tests for My RSI."""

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
from py.indicators.john_ehlers.my_rsi import (
    MyRsi, MyRsiOutput, MyRsiParams, default_params, my_rsi_mnemonic,
    test_testdata as data,
)


class TestMyRsi(unittest.TestCase):
    def compare(self, actual, expected):
        if math.isnan(expected):
            self.assertTrue(math.isnan(actual))
        else:
            self.assertAlmostEqual(actual, expected, delta=1e-13)

    def test_reference_series(self):
        cases = (
            (8, 10, data.EXPECTED_S8_R10),
            (3, 1, data.EXPECTED_S3_R1),
            (3, 2, data.EXPECTED_S3_R2),
            (3, 5, data.EXPECTED_S3_R5),
            (3, 10, data.EXPECTED_S3_R10),
            (5, 10, data.EXPECTED_S5_R10),
            (10, 10, data.EXPECTED_S10_R10),
            (8.5, 10, data.EXPECTED_S8_5_R10),
            (20, 10, data.EXPECTED_S20_R10),
            (8, 5, data.EXPECTED_S8_R5),
            (8, 8, data.EXPECTED_S8_R8),
            (8, 14, data.EXPECTED_S8_R14),
            (8, 20, data.EXPECTED_S8_R20),
            (8, 30, data.EXPECTED_S8_R30),
            (10, 20, data.EXPECTED_S10_R20),
            (20, 40, data.EXPECTED_S20_R40),
            (40, 80, data.EXPECTED_S40_R80),
            (8, 250, data.EXPECTED_S8_R250),
            (8, 251, data.EXPECTED_S8_R251),
            (252, 10, data.EXPECTED_S252_R10),
        )
        for smooth_length, rsi_length, expected in cases:
            with self.subTest(smooth_length=smooth_length, rsi_length=rsi_length):
                indicator = MyRsi(MyRsiParams(smooth_length, rsi_length))
                self.assertEqual(indicator.smooth_length, smooth_length)
                self.assertEqual(indicator.warmup_bars(), rsi_length + 1)
                for i, (sample, want) in enumerate(zip(data.INPUT_CLOSE, expected, strict=True)):
                    self.compare(indicator.update(sample), want)
                    self.compare(indicator.value, want)
                    self.assertEqual(indicator.is_primed(), i >= rsi_length + 1)

    def test_full_swing_flat_window_and_reset(self):
        for sign in (1.0, -1.0):
            indicator = MyRsi()
            values = [indicator.update(sign * t) for t in range(80)]
            self.assertEqual(values[-10:], [sign] * 10)

        indicator = MyRsi(MyRsiParams(3, 1))
        previous_filtered = previous_value = math.nan
        retained_ties = 0
        for i in range(321):
            value = indicator.update(min(i, 20))
            filtered = indicator.filtered_value
            if i > 2 and filtered == previous_filtered:
                self.assertEqual(value, previous_value)
                self.assertIn(value, (-1.0, 1.0))
                retained_ties += 1
            previous_filtered, previous_value = filtered, value
        self.assertGreater(retained_ties, 0)
        indicator.reset()
        self.assertFalse(indicator.is_primed())
        self.assertTrue(math.isnan(indicator.filtered_value))
        self.assertTrue(math.isnan(indicator.value))
        self.assertTrue(math.isnan(indicator.update(0.0)))
        self.assertTrue(math.isnan(indicator.filtered_value))
        self.assertTrue(math.isnan(indicator.update(0.0)))
        self.assertEqual(indicator.filtered_value, 0.0)
        self.assertEqual(indicator.update(0.0), 0.0)

        indicator = MyRsi(MyRsiParams(8.5, 10))
        for _ in range(2):
            for sample, want in zip(data.INPUT_CLOSE, data.EXPECTED_S8_5_R10, strict=True):
                self.compare(indicator.update(sample), want)
            indicator.reset()

    def test_rejected_updates_leave_state_intact(self):
        indicator = MyRsi(MyRsiParams(8, 2))
        control = MyRsi(MyRsiParams(8, 2))
        self.compare(indicator.update(1e308), control.update(1e308))
        with self.assertRaises(ValueError):
            indicator.update(1e308)
        self.assertTrue(math.isnan(indicator.filtered_value))
        for sample in (-1e308, 0, 0, 0, 0):
            self.compare(indicator.update(sample), control.update(sample))
            self.compare(indicator.filtered_value, control.filtered_value)

        indicator = MyRsi()
        for i, (sample, want) in enumerate(zip(data.INPUT_CLOSE, data.EXPECTED_S8_R10, strict=True)):
            if i in (0, 9, 15):
                old_value, old_filtered = indicator.value, indicator.filtered_value
                for invalid in (math.nan, math.inf, -math.inf):
                    with self.assertRaises(ValueError):
                        indicator.update(invalid)
                    self.compare(indicator.value, old_value)
                    self.compare(indicator.filtered_value, old_filtered)
            self.compare(indicator.update(sample), want)

    def test_entity_inputs_preserve_timestamps(self):
        configured = MyRsi(MyRsiParams(8, 10, BarComponent.OPEN, QuoteComponent.BID, TradeComponent.VOLUME))
        for kind in ("scalar", "bar", "quote", "trade"):
            configured.reset()
            for i, (close, want) in enumerate(zip(data.INPUT_CLOSE, data.EXPECTED_S8_R10, strict=True)):
                time = datetime(2018, 5, 1) + timedelta(days=i)
                entity = {
                    "scalar": Scalar(time, close),
                    "bar": Bar(time, close, 5, 0, 0, 0),
                    "quote": Quote(time, close, 0, 0, 0),
                    "trade": Trade(time, 0, close),
                }[kind]
                output, = getattr(configured, f"update_{kind}")(entity)
                self.assertEqual(output.time, time)
                self.compare(output.value, want)

    def test_mnemonic_metadata_and_factory(self):
        self.assertEqual(my_rsi_mnemonic(default_params()), "myrsi(8, 10)")
        bar = {"bar_component": BarComponent.OPEN}
        quote = {"quote_component": QuoteComponent.BID}
        trade = {"trade_component": TradeComponent.VOLUME}
        for components, suffix in (
            ({}, ""), (bar, ", o"), (quote, ", b"), (trade, ", v"),
            (bar | quote, ", o, b"), (bar | trade, ", o, v"), (quote | trade, ", b, v"),
        ):
            metadata = MyRsi(MyRsiParams(8.5, 10, **components)).metadata()
            self.assertEqual(metadata.identifier, Identifier.MY_RSI)
            self.assertEqual(metadata.mnemonic, f"myrsi(8.5, 10{suffix})")
            self.assertIn("MYRSI", metadata.description)
            output, = metadata.outputs
            self.assertEqual((output.kind, output.shape, output.mnemonic),
                             (MyRsiOutput.VALUE, Shape.SCALAR, metadata.mnemonic))

        identifier = Identifier.MY_RSI
        self.assertEqual(create_indicator(identifier, {}).metadata().mnemonic, "myrsi(8, 10)")
        self.assertEqual(create_indicator(identifier, {"smoothLength": 8.5, "rsi_length": 2}).metadata().mnemonic,
                         "myrsi(8.5, 2)")
        for options in ({"smoothLength": 2.9}, {"smoothLength": True}, {"smoothLength": math.inf},
                        {"smoothLength": 1e300}, {"rsiLength": 0}, {"rsiLength": 2.5}, {"rsiLength": True},
                        {"rsiLength": None}, {"unknown": 4}):
            with self.subTest(options=options), self.assertRaises(ValueError):
                create_indicator(identifier, options)
