"""Reference columns and streaming contract for SWASTO."""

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
from py.indicators.john_ehlers.swami_stochastic import (
    SwamiStochastic, SwamiStochasticOutput, SwamiStochasticParams,
    swami_stochastic_mnemonic, test_testdata as fixtures,
)

CASES = (
    ("V2012_P06_P148", dict(variant="classic_2012", min_period=6),
     fixtures.EXPECTED_V2012_P06_P148_HEATMAP,
     fixtures.EXPECTED_V2012_P06_P148_MIN, fixtures.EXPECTED_V2012_P06_P148_MAX),
    ("V2012_P06_P148_RA1_OA0_5", dict(variant="classic_2012", range_alpha=1.0, output_alpha=0.5),
     fixtures.EXPECTED_V2012_P06_P148_RA1_OA0_5_HEATMAP,
     fixtures.EXPECTED_V2012_P06_P148_RA1_OA0_5_MIN, fixtures.EXPECTED_V2012_P06_P148_RA1_OA0_5_MAX),
    ("V2012_P06_P124", dict(variant="classic_2012", max_period=24),
     fixtures.EXPECTED_V2012_P06_P124_HEATMAP,
     fixtures.EXPECTED_V2012_P06_P124_MIN, fixtures.EXPECTED_V2012_P06_P124_MAX),
    ("V2012_P02_P12", dict(variant="classic_2012", min_period=2, max_period=2),
     fixtures.EXPECTED_V2012_P02_P12_HEATMAP,
     fixtures.EXPECTED_V2012_P02_P12_MIN, fixtures.EXPECTED_V2012_P02_P12_MAX),
    ("V2013_P05_P148", {},
     fixtures.EXPECTED_V2013_P05_P148_HEATMAP,
     fixtures.EXPECTED_V2013_P05_P148_MIN, fixtures.EXPECTED_V2013_P05_P148_MAX),
    ("V2013_P05_P124", dict(max_period=24),
     fixtures.EXPECTED_V2013_P05_P124_HEATMAP,
     fixtures.EXPECTED_V2013_P05_P124_MIN, fixtures.EXPECTED_V2013_P05_P124_MAX),
    ("V2013_P05_P148_LP10_5", dict(shortest_cycle_period=10.5),
     fixtures.EXPECTED_V2013_P05_P148_LP10_5_HEATMAP,
     fixtures.EXPECTED_V2013_P05_P148_LP10_5_MIN, fixtures.EXPECTED_V2013_P05_P148_LP10_5_MAX),
    ("V2013_P05_P148_LP20_HP80", dict(shortest_cycle_period=20.0, longest_cycle_period=80.0),
     fixtures.EXPECTED_V2013_P05_P148_LP20_HP80_HEATMAP,
     fixtures.EXPECTED_V2013_P05_P148_LP20_HP80_MIN, fixtures.EXPECTED_V2013_P05_P148_LP20_HP80_MAX),
)


class TestSwamiStochastic(unittest.TestCase):
    def test_reference(self):
        time = datetime(2020, 1, 2, tzinfo=timezone.utc)
        for name, options, heatmap, minima, maxima in CASES:
            with self.subTest(case=name):
                indicator = SwamiStochastic(SwamiStochasticParams(**options))
                minimum, maximum = indicator.parameters.min_period, indicator.parameters.max_period
                warmup = maximum - 1 if name.startswith("V2012") else maximum + 3
                self.assertEqual(indicator.warmup_bars, warmup)
                rows = zip(fixtures.INPUT_OPEN, fixtures.INPUT_HIGH, fixtures.INPUT_LOW, fixtures.INPUT_CLOSE,
                           heatmap, minima, maxima, strict=True)
                for i, (open_price, high, low, close, values, lower, upper) in enumerate(rows):
                    column, = indicator.update_bar(Bar(time, open_price, high, low, close, 0.0))
                    self.assertEqual(column.time, time)
                    self.assertEqual((column.parameter_first, column.parameter_last, column.parameter_resolution),
                                     (minimum, maximum, 1.0))
                    self.assertEqual(len(values), maximum - minimum + 1)
                    self.assertEqual(indicator.is_primed(), i >= warmup)
                    if i < warmup:
                        self.assertTrue(column.is_empty())
                        self.assertTrue(all(math.isnan(value) for value in (*values, lower, upper)))
                        self.assertTrue(math.isnan(column.value_min) and math.isnan(column.value_max))
                    else:
                        for actual, expected in zip(column.values, values, strict=True):
                            self.assertAlmostEqual(actual, expected, delta=1e-13)
                        self.assertAlmostEqual(column.value_min, lower, delta=1e-13)
                        self.assertAlmostEqual(column.value_max, upper, delta=1e-13)
                        self.assertEqual((column.value_min, column.value_max), (min(column.values), max(column.values)))
                self.assertEqual(indicator.samples_seen, 252)

    def test_reset_skip_ownership_and_flat_input(self):
        for variant, flat in (("classic_2012", 0.0), ("roofed_2013", 0.5)):
            with self.subTest(variant=variant):
                options = SwamiStochasticParams(2, 3, variant)
                first, control = SwamiStochastic(options), SwamiStochastic(options)
                prices = [9, 8, 7, 11, 5, 12, 13, 9]
                for price in prices:
                    column = first.update(price)
                    self.assertEqual(column.values, control.update(price).values)
                saved = column.values.copy()
                self.assertTrue(first.update(math.nan).is_empty())
                with self.assertRaises(ValueError):
                    first.update(math.inf)
                self.assertEqual(first.samples_seen, len(prices))
                self.assertTrue(first.is_primed())
                self.assertEqual(first.update(5).values, control.update(5).values)
                self.assertEqual(column.values, saved)
                column.values[:] = [-1]
                first.reset()
                self.assertEqual(first.samples_seen, 0)
                for price in prices:
                    column = first.update(price)
                self.assertEqual(column.values, saved)
                first.reset()
                for _ in range(160):
                    output = first.update(-10.0)
                for value in output.values:
                    self.assertAlmostEqual(value, flat, delta=1e-13)

    def test_overflow_preserves_state(self):
        for variant, prices, overflow in (("classic_2012", [8e307], -1.1e308),
                                          ("roofed_2013", [8e307, 1.0], 1e308)):
            with self.subTest(variant=variant):
                filter_periods = {} if variant == "classic_2012" else {
                    "shortest_cycle_period": 2.0, "longest_cycle_period": 2.5,
                }
                options = SwamiStochasticParams(2, 2, variant, **filter_periods)
                indicator, control = SwamiStochastic(options), SwamiStochastic(options)
                for price in prices:
                    indicator.update(price)
                    control.update(price)
                with self.assertRaises(ValueError):
                    indicator.update(overflow)
                self.assertEqual(indicator.samples_seen, len(prices))
                for price in range(2, 8):
                    self.assertEqual(indicator.update(price).values, control.update(price).values)

    def test_classic_negative_prices(self):
        indicator = SwamiStochastic(SwamiStochasticParams(2, 2, "classic_2012"))
        self.assertTrue(indicator.update(-10).is_empty())
        self.assertAlmostEqual(indicator.update(-8).values[0], 0.2, delta=1e-13)
        self.assertAlmostEqual(indicator.update(-9).values[0], 0.26, delta=1e-13)

    def test_short_roofing_periods_and_negative_prices(self):
        prices = [-10, -9, -12, -8, -13, -7, -11, -5, -8]
        for longest in (2.5, 2.0 * math.sqrt(2.0)):
            with self.subTest(longest=longest):
                options = SwamiStochasticParams(2, 2, shortest_cycle_period=2.0,
                                                longest_cycle_period=longest)
                indicator = SwamiStochastic(options)
                for i, price in enumerate(prices):
                    column = indicator.update(price)
                    self.assertEqual(column.is_empty(), i < 5)
                    for value in column.values:
                        self.assertTrue(0.0 <= value <= 1.0)

    def test_metadata_components_and_factory(self):
        for flags in range(8):
            options = SwamiStochasticParams(
                2, 2, "classic_2012", bar_component=BarComponent.HIGH if flags & 1 else None,
                quote_component=QuoteComponent.BID if flags & 2 else None,
                trade_component=TradeComponent.VOLUME if flags & 4 else None,
            )
            subject = SwamiStochastic(options)
            suffix = "".join(name for flag, name in ((1, ", h"), (2, ", b"), (4, ", v")) if flags & flag)
            self.assertEqual(swami_stochastic_mnemonic(options), f"swasto(2012, 2, 2, 0.5, 0.2{suffix})")
            control = SwamiStochastic(options)
            time = datetime(2020, 1, 2, tzinfo=timezone.utc)
            samples = (
                (subject.update_bar, Bar(time, 5, 11, 1, 5, 2), 11 if flags & 1 else 5),
                (subject.update_quote, Quote(time, 9, 13, 1, 2), 9 if flags & 2 else 11),
                (subject.update_trade, Trade(time, 8, 15), 15 if flags & 4 else 8),
                (subject.update_scalar, Scalar(time, 4), 4),
            )
            for update, entity, price in samples:
                column, = update(entity)
                self.assertEqual(column.time, time)
                self.assertEqual(column.values, control.update(price, time).values)

        identifier = Identifier.SWAMI_STOCHASTIC
        metadata = create_indicator(identifier).metadata()
        self.assertEqual(metadata.identifier, identifier)
        self.assertIn("(SWASTO)", metadata.description)
        self.assertEqual(metadata.mnemonic, "swasto(2013, 5, 48, 10, 48)")
        output, = metadata.outputs
        self.assertEqual(output.kind, SwamiStochasticOutput.VALUE)
        self.assertEqual(output.shape, Shape.HEATMAP)
        self.assertEqual(output.mnemonic, metadata.mnemonic)
        classic = create_indicator(identifier, {"variant": "classic_2012"})
        self.assertEqual(classic.metadata().mnemonic, "swasto(2012, 6, 48, 0.5, 0.2)")
        for options in ({"variant": "unknown"}, {"minPeriod": 1}, {"maxPeriod": 4.5}, {"rangeAlpha": 0.7},
                        {"variant": "classic_2012", "shortestCyclePeriod": 9}, {"longestCyclePeriod": 10},
                        {"minPeriod": True}, {"outputAlpha": None}, {"unknown": 1}):
            with self.subTest(options=options), self.assertRaises(ValueError):
                create_indicator(identifier, options)
