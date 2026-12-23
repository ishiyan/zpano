"""Reference fixtures and streaming contract for SWACCI."""

from datetime import datetime, timezone
import math
import unittest

from py.entities.bar import Bar
from py.entities.quote import Quote
from py.entities.scalar import Scalar
from py.entities.trade import Trade
from py.indicators.core.identifier import Identifier
from py.indicators.core.outputs.shape import Shape
from py.indicators.factory.factory import create_indicator
from py.indicators.john_ehlers.swami_commodity_channel_index import (
    SwamiCommodityChannelIndex, SwamiCommodityChannelIndexOutput,
    SwamiCommodityChannelIndexParams, default_params,
    test_testdata as fixtures,
)


REFERENCE_CASES = (
    ((12, 48, 0.33),
     fixtures.EXPECTED_P012_P148_A0_33_HEATMAP, fixtures.EXPECTED_P012_P148_A0_33_MIN,
     fixtures.EXPECTED_P012_P148_A0_33_MAX),
    ((2, 48, 0.33),
     fixtures.EXPECTED_P02_P148_A0_33_HEATMAP, fixtures.EXPECTED_P02_P148_A0_33_MIN,
     fixtures.EXPECTED_P02_P148_A0_33_MAX),
    ((12, 24, 0.33),
     fixtures.EXPECTED_P012_P124_A0_33_HEATMAP, fixtures.EXPECTED_P012_P124_A0_33_MIN,
     fixtures.EXPECTED_P012_P124_A0_33_MAX),
    ((48, 48, 0.33),
     fixtures.EXPECTED_P048_P148_A0_33_HEATMAP, fixtures.EXPECTED_P048_P148_A0_33_MIN,
     fixtures.EXPECTED_P048_P148_A0_33_MAX),
    ((12, 48, 0.1),
     fixtures.EXPECTED_P012_P148_A0_1_HEATMAP, fixtures.EXPECTED_P012_P148_A0_1_MIN,
     fixtures.EXPECTED_P012_P148_A0_1_MAX),
    ((12, 48, 0.5),
     fixtures.EXPECTED_P012_P148_A0_5_HEATMAP, fixtures.EXPECTED_P012_P148_A0_5_MIN,
     fixtures.EXPECTED_P012_P148_A0_5_MAX),
    ((12, 48, 1),
     fixtures.EXPECTED_P012_P148_A1_HEATMAP, fixtures.EXPECTED_P012_P148_A1_MIN,
     fixtures.EXPECTED_P012_P148_A1_MAX),
    ((12, 252, 0.33),
     fixtures.EXPECTED_P012_P1252_A0_33_HEATMAP, fixtures.EXPECTED_P012_P1252_A0_33_MIN,
     fixtures.EXPECTED_P012_P1252_A0_33_MAX),
)


class TestSwamiCommodityChannelIndex(unittest.TestCase):
    def test_reference_heatmap_columns(self):
        time = datetime(2020, 1, 2, tzinfo=timezone.utc)
        for params, heatmap, min_values, max_values in REFERENCE_CASES:
            with self.subTest(params=params):
                minimum, maximum, _ = params
                indicator = SwamiCommodityChannelIndex(SwamiCommodityChannelIndexParams(*params))
                self.assertEqual(indicator.warmup_bars, maximum - 1)
                rows = zip(fixtures.INPUT_OPEN, fixtures.INPUT_HIGH, fixtures.INPUT_LOW,
                           fixtures.INPUT_CLOSE, heatmap, min_values, max_values, strict=True)
                for index, (open_price, high, low, close, values, lower, upper) in enumerate(rows):
                    with self.subTest(index=index):
                        column, = indicator.update_bar(Bar(time, open_price, high, low, close, 0.0))
                        self.assertEqual(column.time, time)
                        self.assertEqual(
                            (column.parameter_first, column.parameter_last, column.parameter_resolution),
                            (minimum, maximum, 1.0))
                        self.assertEqual(len(values), maximum - minimum + 1)
                        self.assertEqual(indicator.is_primed(), index >= maximum - 1)
                        if index < maximum - 1:
                            self.assertTrue(column.is_empty())
                            self.assertTrue(all(math.isnan(value) for value in values))
                            self.assertTrue(math.isnan(lower) and math.isnan(upper))
                            self.assertTrue(math.isnan(column.value_min) and math.isnan(column.value_max))
                        else:
                            for actual, expected in zip(column.values, values, strict=True):
                                self.assertAlmostEqual(actual, expected, delta=1e-13)
                            self.assertAlmostEqual(column.value_min, lower, delta=1e-13)
                            self.assertAlmostEqual(column.value_max, upper, delta=1e-13)
                            self.assertEqual(column.value_min, min(column.values))
                            self.assertEqual(column.value_max, max(column.values))
                self.assertEqual(indicator.samples_seen, 252)

    def test_startup_reset_and_rejections(self):
        indicator = SwamiCommodityChannelIndex(SwamiCommodityChannelIndexParams(2, 4, 0.5))
        for _ in range(2):
            for _ in range(3):
                self.assertTrue(indicator.update(-10.0).is_empty())
            column = indicator.update(-10.0)
            self.assertEqual(column.values, [0.4375, 0.375, 0.25])

            self.assertTrue(indicator.update_hlc(0.0, math.nan, -1.0).is_empty())
            with self.assertRaises(ValueError):
                indicator.update_hlc(2.0, 1.0, -1.0)
            with self.assertRaises(ValueError):
                indicator.update(math.inf)
            with self.assertRaises(ValueError):
                indicator.update_hlc(1e308, 1e308, 1e308)
            self.assertEqual(indicator.samples_seen, 4)
            self.assertTrue(indicator.is_primed())
            self.assertEqual(indicator.update(-10.0).values, [0.46875, 0.4375, 0.375])
            self.assertEqual(column.values, [0.4375, 0.375, 0.25])

            column.values[0] = -1.0
            self.assertEqual(indicator.update(-10.0).values, [0.484375, 0.46875, 0.4375])
            indicator.reset()
            self.assertFalse(indicator.is_primed())
            self.assertEqual(indicator.samples_seen, 0)

    def test_rejects_overflow_without_advancing_the_window(self):
        indicator = SwamiCommodityChannelIndex(SwamiCommodityChannelIndexParams(2, 2))
        indicator.update(1e308)
        with self.assertRaises(ValueError):
            indicator.update(1e308)
        self.assertEqual(indicator.samples_seen, 1)
        control = SwamiCommodityChannelIndex(indicator.parameters)
        control.update(1e308)
        self.assertEqual(indicator.update(0.0).values, control.update(0.0).values)

    def test_clips_the_smoothed_color(self):
        indicator = SwamiCommodityChannelIndex(SwamiCommodityChannelIndexParams(12, 12))
        for _ in range(30):
            indicator.update(10.0)
        self.assertEqual(indicator.update(100.0).values, [1.0])

    def test_entity_routing(self):
        stamp = datetime(2020, 1, 2, tzinfo=timezone.utc)
        params = SwamiCommodityChannelIndexParams(2, 2)
        indicator, control = SwamiCommodityChannelIndex(params), SwamiCommodityChannelIndex(params)
        updates = (
            (indicator.update_bar, Bar(stamp, math.nan, 5.0, -1.0, 0.0, math.nan), 4.0 / 3.0),
            (indicator.update_quote, Quote(stamp, 2.0, 6.0, 1.0, 10.0), 4.0),
            (indicator.update_trade, Trade(stamp, 3.0, 100.0), 3.0),
            (indicator.update_scalar, Scalar(stamp, 2.0), 2.0),
        )
        for update, entity, price in updates:
            column, = update(entity)
            self.assertEqual(column.time, stamp)
            self.assertEqual(column.values, control.update(price).values)

    def test_factory_and_metadata(self):
        identifier = Identifier.SWAMI_COMMODITY_CHANNEL_INDEX
        indicator = create_indicator(identifier)
        self.assertEqual(indicator.parameters, default_params())
        self.assertEqual(indicator.warmup_bars, 47)
        meta = indicator.metadata()
        self.assertEqual(meta.identifier, identifier)
        self.assertEqual(meta.mnemonic, "swacci(12, 48, 0.33)")
        self.assertEqual(len(meta.outputs), 1)
        self.assertEqual(meta.outputs[0].mnemonic, meta.mnemonic)
        self.assertEqual(meta.outputs[0].shape, Shape.HEATMAP)
        self.assertEqual(meta.outputs[0].kind, SwamiCommodityChannelIndexOutput.VALUE)

        wide = create_indicator(identifier, {"minPeriod": 2, "maxPeriod": 258, "alpha": 1})
        self.assertEqual(wide.metadata().mnemonic, "swacci(2, 258, 1)")
        for params in ({"minPeriod": 1}, {"maxPeriod": 2}, {"minPeriod": True},
                       {"minPeriod": 2.5}, {"alpha": 0}, {"alpha": 1.1}, {"alpha": math.nan},
                       {"alpha": math.inf}, {"alpha": True}, {"unknown": 1}):
            with self.subTest(params=params), self.assertRaises(ValueError):
                create_indicator(identifier, params)
