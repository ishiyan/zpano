"""Reference columns and streaming contract for SWARSI."""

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
from py.indicators.john_ehlers.swami_relative_strength_index import (
    SwamiRelativeStrengthIndex, SwamiRelativeStrengthIndexOutput, SwamiRelativeStrengthIndexParams,
    swami_relative_strength_index_mnemonic, test_testdata as fixtures,
)

CASES = (
    ("V2012_P012_P148", dict(variant="classic_2012", min_period=12),
     fixtures.EXPECTED_V2012_P012_P148_HEATMAP,
     fixtures.EXPECTED_V2012_P012_P148_MIN, fixtures.EXPECTED_V2012_P012_P148_MAX),
    ("V2012_P012_P148_C1", dict(variant="classic_2012", contrast=1.0),
     fixtures.EXPECTED_V2012_P012_P148_C1_HEATMAP,
     fixtures.EXPECTED_V2012_P012_P148_C1_MIN, fixtures.EXPECTED_V2012_P012_P148_C1_MAX),
    ("V2012_P012_P124_A0_1", dict(variant="classic_2012", max_period=24, alpha=0.1),
     fixtures.EXPECTED_V2012_P012_P124_A0_1_HEATMAP,
     fixtures.EXPECTED_V2012_P012_P124_A0_1_MIN, fixtures.EXPECTED_V2012_P012_P124_A0_1_MAX),
    ("V2012_P01_P11", dict(variant="classic_2012", min_period=1, max_period=1),
     fixtures.EXPECTED_V2012_P01_P11_HEATMAP,
     fixtures.EXPECTED_V2012_P01_P11_MIN, fixtures.EXPECTED_V2012_P01_P11_MAX),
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


class TestSwamiRelativeStrengthIndex(unittest.TestCase):
    def test_reference(self):
        time = datetime(2020, 1, 2, tzinfo=timezone.utc)
        for name, options, heatmap, minima, maxima in CASES:
            with self.subTest(case=name):
                indicator = SwamiRelativeStrengthIndex(SwamiRelativeStrengthIndexParams(**options))
                minimum, maximum = indicator.parameters.min_period, indicator.parameters.max_period
                warmup = maximum if name.startswith("V2012") else maximum + 4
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
        for variant, flat in (("classic_2012", 0.5), ("roofed_2013", 0.0)):
            with self.subTest(variant=variant):
                options = SwamiRelativeStrengthIndexParams(1, 2, variant)
                first, control = SwamiRelativeStrengthIndex(options), SwamiRelativeStrengthIndex(options)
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
        for variant, prices, overflow in (("classic_2012", [1e308], -1e308),
                                          ("roofed_2013", [1.0, 1e308], 1.0)):
            with self.subTest(variant=variant):
                options = SwamiRelativeStrengthIndexParams(1, 1, variant)
                indicator = SwamiRelativeStrengthIndex(options)
                for price in prices:
                    indicator.update(price)
                with self.assertRaises(ValueError):
                    indicator.update(overflow)
                self.assertEqual(indicator.samples_seen, len(prices))

    def test_metadata_components_and_factory(self):
        for flags in range(8):
            options = SwamiRelativeStrengthIndexParams(
                1, 1, "classic_2012", bar_component=BarComponent.HIGH if flags & 1 else None,
                quote_component=QuoteComponent.BID if flags & 2 else None,
                trade_component=TradeComponent.VOLUME if flags & 4 else None,
            )
            subject = SwamiRelativeStrengthIndex(options)
            suffix = "".join(name for flag, name in ((1, ", h"), (2, ", b"), (4, ", v")) if flags & flag)
            self.assertEqual(swami_relative_strength_index_mnemonic(options), f"swarsi(2012, 1, 1, 0.33, 4{suffix})")
            control = SwamiRelativeStrengthIndex(options)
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

        identifier = Identifier.SWAMI_RELATIVE_STRENGTH_INDEX
        metadata = create_indicator(identifier).metadata()
        self.assertEqual(metadata.identifier, identifier)
        self.assertIn("(SWARSI)", metadata.description)
        self.assertEqual(metadata.mnemonic, "swarsi(2013, 5, 48, 10, 48)")
        output, = metadata.outputs
        self.assertEqual(output.kind, SwamiRelativeStrengthIndexOutput.VALUE)
        self.assertEqual(output.shape, Shape.HEATMAP)
        self.assertEqual(output.mnemonic, metadata.mnemonic)
        classic = create_indicator(identifier, {"variant": "classic_2012"})
        self.assertEqual(classic.metadata().mnemonic, "swarsi(2012, 12, 48, 0.33, 4)")
        for options in ({"variant": "unknown"}, {"minPeriod": 0}, {"maxPeriod": 4.5}, {"alpha": 0.5},
                        {"variant": "classic_2012", "shortestCyclePeriod": 9}, {"longestCyclePeriod": 10},
                        {"minPeriod": True}, {"contrast": None}, {"unknown": 1}):
            with self.subTest(options=options), self.assertRaises(ValueError):
                create_indicator(identifier, options)
