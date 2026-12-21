"""Streaming and integration tests for Modified Relative Strength Index."""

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
from py.indicators.john_ehlers.modified_relative_strength_index import (
    ModifiedRelativeStrengthIndex, ModifiedRelativeStrengthIndexOutput, ModifiedRelativeStrengthIndexParams, default_params, modified_relative_strength_index_mnemonic,
    test_testdata as data,
)


class TestModifiedRelativeStrengthIndex(unittest.TestCase):
    def compare(self, actual, expected):
        if math.isnan(expected):
            self.assertTrue(math.isnan(actual))
        else:
            self.assertAlmostEqual(actual, expected, delta=1e-13)

    def test_reference_series(self):
        cases = (
            (10, 48, 10, data.EXPECTED_L10_HP48_LP10_VALUE),
            (1, 48, 10, data.EXPECTED_L1_HP48_LP10_VALUE),
            (2, 48, 10, data.EXPECTED_L2_HP48_LP10_VALUE),
            (5, 48, 10, data.EXPECTED_L5_HP48_LP10_VALUE),
            (14, 48, 10, data.EXPECTED_L14_HP48_LP10_VALUE),
            (20, 48, 10, data.EXPECTED_L20_HP48_LP10_VALUE),
            (40, 48, 10, data.EXPECTED_L40_HP48_LP10_VALUE),
            (10, 48, 10.5, data.EXPECTED_L10_HP48_LP10_5_VALUE),
            (10, 80, 20, data.EXPECTED_L10_HP80_LP20_VALUE),
            (5, 24, 6, data.EXPECTED_L5_HP24_LP6_VALUE),
            (250, 48, 10, data.EXPECTED_L250_HP48_LP10_VALUE),
            (251, 48, 10, data.EXPECTED_L251_HP48_LP10_VALUE),
        )
        for length, highpass, smoothing, expected in cases:
            with self.subTest(length=length, highpass=highpass, smoothing=smoothing):
                params = ModifiedRelativeStrengthIndexParams(length, highpass, smoothing)
                indicator = ModifiedRelativeStrengthIndex(params)
                self.assertEqual(indicator.parameters, params)
                self.assertEqual(indicator.warmup_bars(), length + 1)
                for i, (sample, want) in enumerate(zip(data.INPUT_CLOSE, expected, strict=True)):
                    self.compare(indicator.update(sample), want)
                    self.compare(indicator.value, want)
                    self.assertEqual(indicator.samples_seen, i + 1)
                    self.assertEqual(indicator.is_primed(), i >= length + 1)

    def test_denominator_guard_and_held_output_lags(self):
        indicator = ModifiedRelativeStrengthIndex(ModifiedRelativeStrengthIndexParams(length=1))
        self.assertTrue(math.isnan(indicator.update(0.0)))
        self.assertTrue(math.isnan(indicator.update(1.0)))
        self.assertGreater(indicator.state.high_pass, 0.0)
        self.assertGreater(indicator.state.filtered, 0.0)
        self.assertEqual(indicator.state.raw_ratio, 1.0)
        self.assertEqual(indicator.state.value, 0.0)
        self.assertFalse(indicator.state.smoothing_updated)
        self.assertGreater(indicator.update(2.0), 0.0)
        self.assertTrue(indicator.state.smoothing_updated)

        # Seed output feedback and feed an exactly flat roofing window.
        indicator.reset()
        indicator._state = indicator.state._replace(denominator=1.0, raw_ratio=0.6, value=0.4)
        indicator._older_value = 0.3
        indicator.update(0.0)
        self.assertEqual(indicator.state.denominator, 0.0)
        self.assertEqual(indicator.state.raw_ratio, 0.6)
        self.assertEqual(indicator.state.value, 0.4)
        self.assertEqual(indicator._older_value, 0.4)
        self.assertFalse(indicator.state.smoothing_updated)

    def test_overshoot_reset_and_replay(self):
        indicator = ModifiedRelativeStrengthIndex(ModifiedRelativeStrengthIndexParams(length=5))
        for _ in range(2):
            output = [indicator.update(sample) for sample in data.INPUT_CLOSE]
            self.assertTrue(any(value < 0.0 for value in output))
            self.assertTrue(any(value > 1.0 for value in output))
            for actual, expected in zip(output, data.EXPECTED_L5_HP48_LP10_VALUE, strict=True):
                self.compare(actual, expected)
            indicator.reset()
            self.assertFalse(indicator.is_primed())
            self.assertEqual(indicator.samples_seen, 0)
            self.assertTrue(math.isnan(indicator.value))
            self.assertEqual(indicator.state.value, 0.0)

    def test_missing_and_rejected_updates_preserve_state(self):
        indicator = ModifiedRelativeStrengthIndex()
        control = ModifiedRelativeStrengthIndex()
        for i, sample in enumerate(data.INPUT_CLOSE):
            if i in (0, 9, 15):
                state, count, value = indicator.state, indicator.samples_seen, indicator.value
                self.assertTrue(math.isnan(indicator.update(math.nan)))
                for invalid in (math.inf, -math.inf, True):
                    with self.assertRaises(ValueError):
                        indicator.update(invalid)
                self.assertEqual(indicator.state, state)
                self.assertEqual(indicator.samples_seen, count)
                self.compare(indicator.value, value)
            self.compare(indicator.update(sample), control.update(sample))
        self.compare(indicator.update(8e307), control.update(8e307))
        state = indicator.state
        with self.assertRaises(ValueError):
            indicator.update(-1.7e308)
        self.assertEqual(indicator.state, state)
        self.compare(indicator.update(90.0), control.update(90.0))
        self.assertEqual(indicator.state, control.state)

    def test_downstream_overflow_does_not_advance_roof(self):
        params = ModifiedRelativeStrengthIndexParams(length=2)
        indicator = ModifiedRelativeStrengthIndex(params)
        indicator._history[:] = [-1e308, 1e308]
        with self.assertRaises(ValueError):
            indicator.update(1.0)
        self.assertEqual(indicator.samples_seen, 0)
        self.assertEqual(indicator._history, [-1e308, 1e308])
        indicator._history[:] = [0.0, 0.0]
        control = ModifiedRelativeStrengthIndex(params)
        indicator.update(1.0)
        control.update(1.0)
        self.assertEqual(indicator.state, control.state)

    def test_entity_inputs_preserve_timestamps(self):
        configured = ModifiedRelativeStrengthIndex(ModifiedRelativeStrengthIndexParams(
            bar_component=BarComponent.OPEN, quote_component=QuoteComponent.BID, trade_component=TradeComponent.VOLUME,
        ))
        for kind in ("scalar", "bar", "quote", "trade"):
            configured.reset()
            for i, (close, want) in enumerate(zip(data.INPUT_CLOSE, data.EXPECTED_L10_HP48_LP10_VALUE, strict=True)):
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
        self.assertEqual(modified_relative_strength_index_mnemonic(default_params()), "modrsi(10, 48, 10)")
        bar = {"bar_component": BarComponent.OPEN}
        quote = {"quote_component": QuoteComponent.BID}
        trade = {"trade_component": TradeComponent.VOLUME}
        for components, suffix in (
            ({}, ""), (bar, ", o"), (quote, ", b"), (trade, ", v"),
            (bar | quote, ", o, b"), (bar | trade, ", o, v"), (quote | trade, ", b, v"),
        ):
            metadata = ModifiedRelativeStrengthIndex(ModifiedRelativeStrengthIndexParams(smoothing_period=10.5, **components)).metadata()
            self.assertEqual(metadata.identifier, Identifier.MODIFIED_RELATIVE_STRENGTH_INDEX)
            self.assertEqual(metadata.mnemonic, f"modrsi(10, 48, 10.5{suffix})")
            self.assertIn("MODRSI", metadata.description)
            output, = metadata.outputs
            self.assertEqual((output.kind, output.shape, output.mnemonic),
                             (ModifiedRelativeStrengthIndexOutput.VALUE, Shape.SCALAR, metadata.mnemonic))

        identifier = Identifier.MODIFIED_RELATIVE_STRENGTH_INDEX
        self.assertEqual(create_indicator(identifier, {}).metadata().mnemonic, "modrsi(10, 48, 10)")
        self.assertEqual(
            create_indicator(identifier, {"length": 2, "highpassPeriod": 24.5, "smoothing_period": 10.5}).metadata().mnemonic,
            "modrsi(2, 24.5, 10.5)",
        )
        for options in (
            {"length": 0}, {"length": 2.5}, {"length": True}, {"length": None},
            {"highpassPeriod": 4.9}, {"highpassPeriod": True}, {"highpassPeriod": math.inf},
            {"smoothingPeriod": 1.9}, {"smoothingPeriod": 1e300}, {"unknown": 4},
        ):
            with self.subTest(options=options), self.assertRaises(ValueError):
                create_indicator(identifier, options)
