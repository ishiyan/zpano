"""ADARSI reference fixtures and streaming contract tests."""

from datetime import datetime, timezone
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
from py.indicators.john_ehlers.adaptive_relative_strength_index import (
    AdaptiveRelativeStrengthIndex, AdaptiveRelativeStrengthIndexOutput,
    AdaptiveRelativeStrengthIndexParams, default_params,
    test_testdata as data,
)


REFERENCE_CASES = (
    ((10, 48, 3, 48, 10),
     data.EXPECTED_P010_P148_A3_HP48_LP10_VALUE,
     data.EXPECTED_P010_P148_A3_HP48_LP10_DOMINANT_CYCLE,
     data.EXPECTED_P010_P148_A3_HP48_LP10_LOOKBACK_LENGTH),
    ((10, 48, 0, 48, 10),
     data.EXPECTED_P010_P148_A0_HP48_LP10_VALUE,
     data.EXPECTED_P010_P148_A0_HP48_LP10_DOMINANT_CYCLE,
     data.EXPECTED_P010_P148_A0_HP48_LP10_LOOKBACK_LENGTH),
    ((10, 48, 2, 48, 10),
     data.EXPECTED_P010_P148_A2_HP48_LP10_VALUE,
     data.EXPECTED_P010_P148_A2_HP48_LP10_DOMINANT_CYCLE,
     data.EXPECTED_P010_P148_A2_HP48_LP10_LOOKBACK_LENGTH),
    ((10, 48, 5, 48, 10),
     data.EXPECTED_P010_P148_A5_HP48_LP10_VALUE,
     data.EXPECTED_P010_P148_A5_HP48_LP10_DOMINANT_CYCLE,
     data.EXPECTED_P010_P148_A5_HP48_LP10_LOOKBACK_LENGTH),
    ((10, 48, 20, 48, 10),
     data.EXPECTED_P010_P148_A20_HP48_LP10_VALUE,
     data.EXPECTED_P010_P148_A20_HP48_LP10_DOMINANT_CYCLE,
     data.EXPECTED_P010_P148_A20_HP48_LP10_LOOKBACK_LENGTH),
    ((10, 48, 100, 48, 10),
     data.EXPECTED_P010_P148_A100_HP48_LP10_VALUE,
     data.EXPECTED_P010_P148_A100_HP48_LP10_DOMINANT_CYCLE,
     data.EXPECTED_P010_P148_A100_HP48_LP10_LOOKBACK_LENGTH),
    ((10, 48, 3, 48, 10.5),
     data.EXPECTED_P010_P148_A3_HP48_LP10_5_VALUE,
     data.EXPECTED_P010_P148_A3_HP48_LP10_5_DOMINANT_CYCLE,
     data.EXPECTED_P010_P148_A3_HP48_LP10_5_LOOKBACK_LENGTH),
    ((10, 48, 3, 80, 20),
     data.EXPECTED_P010_P148_A3_HP80_LP20_VALUE,
     data.EXPECTED_P010_P148_A3_HP80_LP20_DOMINANT_CYCLE,
     data.EXPECTED_P010_P148_A3_HP80_LP20_LOOKBACK_LENGTH),
    ((6, 24, 3, 24, 6),
     data.EXPECTED_P06_P124_A3_HP24_LP6_VALUE,
     data.EXPECTED_P06_P124_A3_HP24_LP6_DOMINANT_CYCLE,
     data.EXPECTED_P06_P124_A3_HP24_LP6_LOOKBACK_LENGTH),
    ((20, 20, 3, 48, 10),
     data.EXPECTED_P020_P120_A3_HP48_LP10_VALUE,
     data.EXPECTED_P020_P120_A3_HP48_LP10_DOMINANT_CYCLE,
     data.EXPECTED_P020_P120_A3_HP48_LP10_LOOKBACK_LENGTH),
    ((10, 48, 204, 48, 10),
     data.EXPECTED_P010_P148_A204_HP48_LP10_VALUE,
     data.EXPECTED_P010_P148_A204_HP48_LP10_DOMINANT_CYCLE,
     data.EXPECTED_P010_P148_A204_HP48_LP10_LOOKBACK_LENGTH),
    ((24, 60, 3, 60, 12),
     data.EXPECTED_P024_P160_A3_HP60_LP12_VALUE,
     data.EXPECTED_P024_P160_A3_HP60_LP12_DOMINANT_CYCLE,
     data.EXPECTED_P024_P160_A3_HP60_LP12_LOOKBACK_LENGTH),
)


class TestAdaptiveRelativeStrengthIndex(unittest.TestCase):
    def assert_output(self, actual, expected):
        for i, (value, target) in enumerate(zip(actual, expected, strict=True)):
            if math.isnan(target):
                self.assertTrue(math.isnan(value))
            elif i == 2:
                self.assertEqual(value, target)
            else:
                self.assertAlmostEqual(value, target, delta=1e-13 * max(1.0, abs(target)))

    def test_all_reference_cases(self):
        for params, value, cycle, lookback in REFERENCE_CASES:
            with self.subTest(params=params):
                indicator = AdaptiveRelativeStrengthIndex(
                    AdaptiveRelativeStrengthIndexParams(*params))
                self.assertFalse(indicator.is_primed())
                for i, (sample, *expected) in enumerate(zip(data.INPUT_CLOSE, value, cycle, lookback, strict=True)):
                    with self.subTest(index=i):
                        self.assert_output(indicator.update(sample), expected)
                        self.assertEqual(indicator.is_primed(), not math.isnan(expected[0]))
                self.assertEqual(indicator.samples_seen(), 252)

    def test_missing_rejected_and_reset(self):
        indicator = AdaptiveRelativeStrengthIndex()
        self.assertEqual(indicator.warmup_bars(), 50)
        _, value, cycle, lookback = REFERENCE_CASES[0]
        reset_state = indicator.state()
        for _ in range(2):
            for i, (sample, *expected) in enumerate(zip(data.INPUT_CLOSE, value, cycle, lookback, strict=True)):
                before = indicator.output()
                state = indicator.state()
                self.assertTrue(all(math.isnan(v) for v in indicator.update(math.nan)))
                for bad in (math.inf, -1e308, True):
                    with self.assertRaises(ValueError):
                        indicator.update(bad)
                self.assertIs(indicator.output(), before)
                self.assertEqual(indicator.state(), state)
                self.assertEqual(indicator.samples_seen(), i)
                self.assert_output(indicator.update(sample), expected)
            indicator.reset()
            self.assertFalse(indicator.is_primed())
            self.assertEqual(indicator.state(), reset_state)
            self.assertEqual(indicator.parameters(), default_params())

    def test_flat_input(self):
        indicator = AdaptiveRelativeStrengthIndex()
        for _ in range(51):
            result = indicator.update(0.0)
        self.assert_output(result, (0.0, 10.0, 5.0))

        self.assertFalse(indicator.state().cycle.has_cycle)

    def test_smoothing_guard_and_diagnostics(self):
        indicator = AdaptiveRelativeStrengthIndex()
        indicator.update(1.0)
        first = indicator.state()
        self.assertGreater(first.denominator, 0.0)
        self.assertEqual(first.raw_ratio, 1.0)
        self.assertEqual(first.value, 0.0)
        self.assertFalse(first.cycle.has_cycle)
        indicator.update(2.0)
        self.assertGreater(indicator.state().value, 0.0)
        for sample in data.INPUT_CLOSE:
            indicator.update(sample)
        current = indicator.state()
        cycle = current.cycle
        self.assertTrue(cycle.has_cycle)
        self.assertGreaterEqual(cycle.normalization_maximum, max(cycle.smoothed_power))
        self.assertEqual(cycle.normalized_power,
                         tuple(power / cycle.normalization_maximum for power in cycle.smoothed_power))
        self.assertEqual(current.lookback_length, indicator.output().lookback_length)
        indicator.reset()
        self.assertNotEqual(current, indicator.state())
        self.assertEqual(first.value, 0.0)
        self.assertTrue(all(power == 0.0 for power in first.cycle.smoothed_power))

    def test_metadata_and_mnemonics(self):
        cases = (
            ({}, ""), ({"bar_component": BarComponent.OPEN}, ", o"),
            ({"quote_component": QuoteComponent.BID}, ", b"),
            ({"trade_component": TradeComponent.VOLUME}, ", v"),
            ({"bar_component": BarComponent.OPEN, "quote_component": QuoteComponent.BID}, ", o, b"),
            ({"bar_component": BarComponent.OPEN, "trade_component": TradeComponent.VOLUME}, ", o, v"),
            ({"quote_component": QuoteComponent.BID, "trade_component": TradeComponent.VOLUME}, ", b, v"),
        )
        for components, suffix in cases:
            params = AdaptiveRelativeStrengthIndexParams(smoothing_period=10.5, **components)
            metadata = AdaptiveRelativeStrengthIndex(params).metadata()
            arguments = f"(10, 48, 3, 48, 10.5{suffix})"
            self.assertEqual(metadata.identifier, Identifier.ADAPTIVE_RELATIVE_STRENGTH_INDEX)
            self.assertEqual(metadata.mnemonic, "adarsi" + arguments)
            self.assertEqual([entry.mnemonic for entry in metadata.outputs],
                             [prefix + arguments for prefix in ("adarsi", "adarsi-dc", "adarsi-lb")])
            self.assertEqual([entry.kind for entry in metadata.outputs],
                             list(AdaptiveRelativeStrengthIndexOutput))
            self.assertTrue(all(entry.shape == Shape.SCALAR for entry in metadata.outputs))

    def test_entity_routing(self):
        time = datetime(2020, 1, 2, tzinfo=timezone.utc)
        params = AdaptiveRelativeStrengthIndexParams(
            bar_component=BarComponent.OPEN, quote_component=QuoteComponent.BID,
            trade_component=TradeComponent.VOLUME)
        indicator = AdaptiveRelativeStrengthIndex(params)
        control = AdaptiveRelativeStrengthIndex()
        for i, close in enumerate(data.INPUT_CLOSE):
            match i % 4:
                case 0:
                    result = indicator.update_bar(Bar(time, close, close, -close, -close, 0))
                case 1:
                    result = indicator.update_quote(Quote(time, close, close + 2, 0, 0))
                case 2:
                    result = indicator.update_trade(Trade(time=time, price=-close, volume=close))
                case _:
                    result = indicator.update_scalar(Scalar(time, close))
            self.assertTrue(all(isinstance(item, Scalar) and item.time == time for item in result))
            self.assert_output([item.value for item in result], control.update(close))

    def test_factory_validation(self):
        identifier = Identifier.ADAPTIVE_RELATIVE_STRENGTH_INDEX
        self.assertEqual(create_indicator(identifier).parameters(), default_params())
        indicator = create_indicator(identifier, {"averagingLength": 0, "smoothingPeriod": 10.5})
        self.assertEqual(indicator.warmup_bars(), 95)
        self.assertEqual(indicator.parameters().smoothing_period, 10.5)
        for params in ({"minPeriod": 5}, {"maxPeriod": 9}, {"averagingLength": 1},
                       {"averagingLength": True}, {"highpassPeriod": 4}, {"smoothingPeriod": 1},
                       {"smoothingPeriod": math.nan}, {"highpassPeriod": 1e308},
                       {"barComponent": 99}, {"unknown": 1}):
            with self.subTest(params=params), self.assertRaises(ValueError):
                create_indicator(identifier, params)
