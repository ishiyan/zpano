"""Tests for Ehlers' MESA Stochastic."""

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
from py.indicators.john_ehlers.mesa_stochastic import (
    MesaStochastic, MesaStochasticParams, MesaStochasticOutput, default_params,
    mesa_stochastic_mnemonic, test_testdata as td,
)


REFERENCE_CASES = (
    (2, 10, 48, td.EXPECTED_N2_LP10_HP48),
    (5, 10, 48, td.EXPECTED_N5_LP10_HP48),
    (10, 10, 48, td.EXPECTED_N10_LP10_HP48),
    (14, 10, 48, td.EXPECTED_N14_LP10_HP48),
    (20, 10, 48, td.EXPECTED_N20_LP10_HP48),
    (30, 10, 48, td.EXPECTED_N30_LP10_HP48),
    (48, 10, 48, td.EXPECTED_N48_LP10_HP48),
    (100, 10, 48, td.EXPECTED_N100_LP10_HP48),
    (20, 5, 24, td.EXPECTED_N20_LP5_HP24),
    (20, 10.5, 48, td.EXPECTED_N20_LP10_5_HP48),
    (20, 20, 80, td.EXPECTED_N20_LP20_HP80),
    (40, 40, 80, td.EXPECTED_N40_LP40_HP80),
)


class TestMesaStochastic(unittest.TestCase):
    def assert_value(self, expected: float, actual: float, message: str = "") -> None:
        if math.isnan(expected):
            self.assertTrue(math.isnan(actual), message)
        else:
            self.assertAlmostEqual(expected, actual, delta=1e-13, msg=message)

    def test_reference_cases(self) -> None:
        self.assertEqual(len(td.INPUT_CLOSE), 252)
        self.assertEqual(default_params(), MesaStochasticParams(20, 10, 48))
        minimum, maximum = 1.0, 0.0
        for length, shortest, longest, expected in REFERENCE_CASES:
            with self.subTest(length=length, shortest=shortest, longest=longest):
                self.assertEqual(len(expected), 252)
                indicator = MesaStochastic(MesaStochasticParams(length, shortest, longest))
                self.assertEqual(indicator.warmup_bars(), length + 5)
                self.assertFalse(indicator.is_primed())
                self.assertTrue(math.isnan(indicator.value()))
                for index, (sample, target) in enumerate(zip(td.INPUT_CLOSE, expected)):
                    actual = indicator.update(sample)
                    self.assert_value(target, actual, f"bar {index + 1}")
                    self.assert_value(actual, indicator.value())
                    self.assertEqual(indicator.is_primed(), index >= length + 5)
                    if not math.isnan(actual):
                        minimum = min(minimum, actual)
                        maximum = max(maximum, actual)
        self.assertLess(minimum, 0.0)
        self.assertGreater(maximum, 1.0)

    def test_missing_invalid_and_reset(self) -> None:
        indicator = MesaStochastic.create_default()
        for replay in range(2):
            with self.subTest(replay=replay):
                self.assertFalse(indicator.is_primed())
                self.assertTrue(math.isnan(indicator.value()))
                for sample, expected in zip(td.INPUT_CLOSE, td.EXPECTED_N20_LP10_HP48):
                    latest, primed = indicator.value(), indicator.is_primed()
                    self.assertTrue(math.isnan(indicator.update(math.nan)))
                    for invalid in (math.inf, -math.inf):
                        with self.assertRaises(ValueError):
                            indicator.update(invalid)
                    self.assert_value(latest, indicator.value())
                    self.assertEqual(primed, indicator.is_primed())
                    self.assert_value(expected, indicator.update(sample))
                indicator.reset()

    def test_validation_and_flat_window(self) -> None:
        for changes in (
            {"length": 1}, {"length": 2.5}, {"length": True},
            {"shortest_cycle_period": 1.5}, {"shortest_cycle_period": math.nan},
            {"shortest_cycle_period": math.inf}, {"longest_cycle_period": 10},
            {"longest_cycle_period": math.inf}, {"longest_cycle_period": math.nan},
        ):
            with self.subTest(changes=changes), self.assertRaises(ValueError):
                MesaStochastic(MesaStochasticParams(**changes))
        indicator = MesaStochastic()
        for _ in range(252):
            indicator.update(-7.0)
        self.assert_value(0.5, indicator.value())

    def test_mnemonics_and_metadata(self) -> None:
        cases = (
            ({}, ""),
            ({"bar_component": BarComponent.OPEN}, ", o"),
            ({"quote_component": QuoteComponent.BID}, ", b"),
            ({"trade_component": TradeComponent.VOLUME}, ", v"),
            ({"bar_component": BarComponent.OPEN, "quote_component": QuoteComponent.BID}, ", o, b"),
            ({"bar_component": BarComponent.OPEN, "trade_component": TradeComponent.VOLUME}, ", o, v"),
            ({"quote_component": QuoteComponent.BID, "trade_component": TradeComponent.VOLUME}, ", b, v"),
        )
        for components, suffix in cases:
            with self.subTest(components=components):
                params = MesaStochasticParams(20, 10.5, 48, **components)
                expected = f"mesto(20, 10.5, 48{suffix})"
                meta = MesaStochastic(params).metadata()
                self.assertEqual(mesa_stochastic_mnemonic(params), expected)
                self.assertEqual(meta.identifier, Identifier.MESA_STOCHASTIC)
                self.assertEqual(meta.mnemonic, expected)
                self.assertEqual(meta.description, f"MESA Stochastic (MESTO) {expected}")
                self.assertEqual(len(meta.outputs), 1)
                self.assertEqual(meta.outputs[0].kind, MesaStochasticOutput.VALUE)
                self.assertEqual(meta.outputs[0].shape, Shape.SCALAR)
                self.assertEqual(meta.outputs[0].mnemonic, expected)

    def test_entities_and_factory(self) -> None:
        identifier = Identifier.MESA_STOCHASTIC
        self.assertEqual(create_indicator(identifier).metadata().mnemonic, "mesto(20, 10, 48)")
        for invalid in ({"length": 2.5}, {"shortestCyclePeriod": None}, {"tradeComponent": 100}):
            with self.subTest(invalid=invalid), self.assertRaises(ValueError):
                create_indicator(identifier, invalid)

        options = {"length": 5, "shortestCyclePeriod": 10.5, "longestCyclePeriod": 60}
        reference = create_indicator(identifier, options)
        configured = {**options, "barComponent": BarComponent.OPEN,
                      "quoteComponent": QuoteComponent.BID, "tradeComponent": TradeComponent.VOLUME}
        bar_indicator, quote_indicator, trade_indicator = [create_indicator(identifier, configured) for _ in range(3)]
        self.assertEqual(bar_indicator.metadata().mnemonic, "mesto(5, 10.5, 60, o, b, v)")
        timestamp = datetime(2024, 1, 2)
        for open_price, high, low, close in zip(td.INPUT_OPEN, td.INPUT_HIGH, td.INPUT_LOW, td.INPUT_CLOSE):
            expected, = reference.update_scalar(Scalar(timestamp, open_price))
            outputs = (
                bar_indicator.update_bar(Bar(timestamp, open_price, high, low, close, 1000.0)),
                quote_indicator.update_quote(Quote(timestamp, open_price, high, 1.0, 1.0)),
                trade_indicator.update_trade(Trade(timestamp, close, open_price)),
            )
            for (output,) in outputs:
                self.assertEqual(output.time, timestamp)
                self.assert_value(expected.value, output.value)
