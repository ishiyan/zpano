"""Streaming and integration tests for Rocket RSI."""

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
from py.indicators.john_ehlers.rocket_rsi import (
    RocketRsi, RocketRsiOutput, RocketRsiParams, default_params, rocket_rsi_mnemonic,
    test_testdata as data,
)


class TestRocketRsi(unittest.TestCase):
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
            (8, 125, data.EXPECTED_S8_R125),
            (8, 126, data.EXPECTED_S8_R126),
            (252, 10, data.EXPECTED_S252_R10),
        )
        for smooth_length, rsi_length, expected in cases:
            with self.subTest(smooth_length=smooth_length, rsi_length=rsi_length):
                indicator = RocketRsi(RocketRsiParams(smooth_length, rsi_length))
                self.assertEqual(indicator.smooth_length, smooth_length)
                self.assertEqual(indicator.warmup_bars(), 2 * rsi_length)
                for i, (sample, want) in enumerate(zip(data.INPUT_CLOSE, expected, strict=True)):
                    self.compare(indicator.update(sample), want)
                    self.compare(indicator.value, want)
                    self.assertEqual(indicator.is_primed(), i >= 2 * rsi_length)

    def test_clipping_flat_window_and_reset(self):
        limit = 0.5 * math.log(1.999 / (1.0 - 0.999))
        indicator = RocketRsi(RocketRsiParams(3, 2))
        for sign in (1, -1):
            indicator.reset()
            self.assertFalse(indicator.is_primed())
            self.assertTrue(math.isnan(indicator.value))
            values = [indicator.update(sign * t * t) for t in range(80)]
            for value in values[-10:]:
                self.compare(value, sign * limit)
        indicator.reset()
        ramp = [indicator.update(t) for t in range(500)]
        for value in ramp[-10:]:
            self.compare(value, limit)

        indicator = RocketRsi(RocketRsiParams(8.5, 10))
        first = [indicator.update(sample) for sample in data.INPUT_CLOSE]
        indicator.reset()
        for sample, want in zip(data.INPUT_CLOSE, first, strict=True):
            self.compare(indicator.update(sample), want)

    def test_rejected_updates_leave_state_intact(self):
        indicator = RocketRsi(RocketRsiParams(8, 2))
        control = RocketRsi(RocketRsiParams(8, 2))
        for sample, reject in ((-1e308, 1e308), (0.0, 1e308)):
            self.compare(indicator.update(sample), control.update(sample))
            with self.assertRaises(ValueError):
                indicator.update(reject)
            self.assertTrue(math.isnan(indicator.value))
        for _ in range(5):
            self.compare(indicator.update(0.0), control.update(0.0))

        indicator = RocketRsi()
        for i, (sample, want) in enumerate(zip(data.INPUT_CLOSE, data.EXPECTED_S8_R10, strict=True)):
            if i in (0, 9, 15, 21):
                old_value = indicator.value
                for invalid in (math.nan, math.inf, -math.inf):
                    with self.assertRaises(ValueError):
                        indicator.update(invalid)
                    self.compare(indicator.value, old_value)
            self.compare(indicator.update(sample), want)

    def test_entity_inputs_preserve_timestamps(self):
        configured = RocketRsi(RocketRsiParams(8, 10, BarComponent.OPEN, QuoteComponent.BID, TradeComponent.VOLUME))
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
        self.assertEqual(rocket_rsi_mnemonic(default_params()), "rorsi(8, 10)")
        bar = {"bar_component": BarComponent.OPEN}
        quote = {"quote_component": QuoteComponent.BID}
        trade = {"trade_component": TradeComponent.VOLUME}
        for components, suffix in (
            ({}, ""), (bar, ", o"), (quote, ", b"), (trade, ", v"),
            (bar | quote, ", o, b"), (bar | trade, ", o, v"), (quote | trade, ", b, v"),
        ):
            metadata = RocketRsi(RocketRsiParams(8.5, 10, **components)).metadata()
            self.assertEqual(metadata.identifier, Identifier.ROCKET_RSI)
            self.assertEqual(metadata.mnemonic, f"rorsi(8.5, 10{suffix})")
            self.assertIn("RORSI", metadata.description)
            output, = metadata.outputs
            self.assertEqual((output.kind, output.shape, output.mnemonic),
                             (RocketRsiOutput.VALUE, Shape.SCALAR, metadata.mnemonic))

        identifier = Identifier.ROCKET_RSI
        self.assertEqual(create_indicator(identifier, {}).metadata().mnemonic, "rorsi(8, 10)")
        self.assertEqual(create_indicator(identifier, {"smoothLength": 8.5, "rsi_length": 2}).metadata().mnemonic,
                         "rorsi(8.5, 2)")
        for options in ({"smoothLength": 2.9}, {"smoothLength": True}, {"smoothLength": math.inf},
                        {"smoothLength": 1e300}, {"rsiLength": 0}, {"rsiLength": 2.5}, {"rsiLength": True},
                        {"rsiLength": None}, {"unknown": 4}):
            with self.subTest(options=options), self.assertRaises(ValueError):
                create_indicator(identifier, options)
