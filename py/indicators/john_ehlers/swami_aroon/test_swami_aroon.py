"""Reference fixtures and streaming contract for SWAARO."""

from datetime import datetime, timedelta, timezone
import math
import unittest

from py.entities.bar import Bar
from py.entities.quote import Quote
from py.entities.scalar import Scalar
from py.entities.trade import Trade
from py.indicators.core.identifier import Identifier
from py.indicators.core.outputs.shape import Shape
from py.indicators.factory.factory import create_indicator
from py.indicators.john_ehlers.swami_aroon import (
    SwamiAroon, SwamiAroonOutput, SwamiAroonParams, default_params,
    test_testdata as fixtures,
)


REFERENCE_CASES = (
    ((8, 48), fixtures.EXPECTED_P08_P148_HEATMAP,
     fixtures.EXPECTED_P08_P148_MIN, fixtures.EXPECTED_P08_P148_MAX),
    ((12, 48), fixtures.EXPECTED_P012_P148_HEATMAP,
     fixtures.EXPECTED_P012_P148_MIN, fixtures.EXPECTED_P012_P148_MAX),
    ((4, 60), fixtures.EXPECTED_P04_P160_HEATMAP,
     fixtures.EXPECTED_P04_P160_MIN, fixtures.EXPECTED_P04_P160_MAX),
    ((8, 24), fixtures.EXPECTED_P08_P124_HEATMAP,
     fixtures.EXPECTED_P08_P124_MIN, fixtures.EXPECTED_P08_P124_MAX),
    ((24, 48), fixtures.EXPECTED_P024_P148_HEATMAP,
     fixtures.EXPECTED_P024_P148_MIN, fixtures.EXPECTED_P024_P148_MAX),
    ((4, 4), fixtures.EXPECTED_P04_P14_HEATMAP,
     fixtures.EXPECTED_P04_P14_MIN, fixtures.EXPECTED_P04_P14_MAX),
    ((60, 60), fixtures.EXPECTED_P060_P160_HEATMAP,
     fixtures.EXPECTED_P060_P160_MIN, fixtures.EXPECTED_P060_P160_MAX),
    ((12, 32), fixtures.EXPECTED_P012_P132_HEATMAP,
     fixtures.EXPECTED_P012_P132_MIN, fixtures.EXPECTED_P012_P132_MAX),
)


class TestSwamiAroon(unittest.TestCase):
    def test_reference_heatmap_columns(self):
        start = datetime(2020, 1, 2, tzinfo=timezone.utc)
        for periods, heatmap, minimums, maximums in REFERENCE_CASES:
            with self.subTest(periods=periods):
                minimum, maximum = periods
                indicator = SwamiAroon(SwamiAroonParams(*periods))
                self.assertEqual(indicator.warmup_bars, 60)
                rows = zip(fixtures.INPUT_OPEN, fixtures.INPUT_HIGH, fixtures.INPUT_LOW,
                           fixtures.INPUT_CLOSE, heatmap, minimums, maximums, strict=True)
                for index, (open_price, high, low, close, values, lower, upper) in enumerate(rows):
                    with self.subTest(index=index):
                        stamp = start + timedelta(days=index)
                        column, = indicator.update_bar(Bar(stamp, open_price, high, low, close, 0.0))
                        self.assertEqual(column.time, stamp)
                        self.assertEqual(
                            (column.parameter_first, column.parameter_last, column.parameter_resolution),
                            (minimum, maximum, 1.0))
                        self.assertEqual(len(values), maximum - minimum + 1)
                        self.assertEqual(indicator.is_primed(), index >= 60)
                        if index < 60:
                            self.assertTrue(column.is_empty())
                            self.assertTrue(all(math.isnan(value) for value in values))
                            self.assertTrue(math.isnan(lower) and math.isnan(upper))
                            self.assertTrue(math.isnan(column.value_min) and math.isnan(column.value_max))
                        else:
                            self.assertEqual(column.values, values)
                            self.assertEqual((column.value_min, column.value_max), (lower, upper))
                self.assertEqual(indicator.samples_seen, 252)

    def test_retained_ages_missing_input_and_reset(self):
        indicator = SwamiAroon(SwamiAroonParams(4, 4))
        stamp = datetime(2020, 1, 2, tzinfo=timezone.utc)
        for _ in range(2):
            self.assertFalse(indicator.is_primed())
            self.assertEqual(indicator.samples_seen, 0)
            self.assertTrue(indicator.update(math.nan).is_empty())
            for value in (*range(56), 100, 70, 90, 60):
                self.assertTrue(indicator.update(value).is_empty())
            first = indicator.update(65)
            self.assertEqual(first.values, [0.0])

            missing = indicator.update_hlc(0.0, math.nan, -1.0, stamp)
            self.assertTrue(missing.is_empty())
            self.assertEqual(missing.time, stamp)
            with self.assertRaises(ValueError):
                indicator.update_hlc(math.nan, math.inf, 0.0)
            with self.assertRaises(ValueError):
                indicator.update_hlc(2.0, 1.0, 0.0)
            self.assertTrue(indicator.is_primed())
            self.assertEqual(indicator.samples_seen, 61)

            second = indicator.update(-1)
            self.assertEqual(second.values, [1.0])
            self.assertEqual(first.values, [0.0])
            second.values[0] = -1.0
            self.assertEqual(first.values, [0.0])
            indicator.reset()

    def test_entity_routing(self):
        stamp = datetime(2020, 1, 2, tzinfo=timezone.utc)
        params = SwamiAroonParams(4, 4)
        indicator, control = SwamiAroon(params), SwamiAroon(params)
        for _ in range(60):
            indicator.update(3)
            control.update(3)
        updates = (
            (indicator.update_scalar, Scalar(stamp, 3.0), (3.0, 3.0, 3.0)),
            (indicator.update_bar, Bar(stamp, math.nan, 8.0, -1.0, 0.0, math.nan), (0.0, 8.0, -1.0)),
            (indicator.update_quote, Quote(stamp, 2.0, 6.0, 1.0, 10.0), (4.0, 4.0, 4.0)),
            (indicator.update_trade, Trade(stamp, 3.0, 100.0), (3.0, 3.0, 3.0)),
        )
        for update, entity, prices in updates:
            column, = update(entity)
            self.assertEqual(column.time, stamp)
            self.assertEqual(column.values, control.update_hlc(*prices, stamp).values)

    def test_factory_and_metadata(self):
        identifier = Identifier.SWAMI_AROON
        indicator = create_indicator(identifier)
        self.assertEqual(indicator.parameters, default_params())
        metadata = indicator.metadata()
        self.assertEqual(metadata.identifier, identifier)
        self.assertEqual(metadata.mnemonic, "swaaro(8, 48)")
        self.assertEqual(metadata.description, "Swami Aroon (SWAARO) swaaro(8, 48)")
        output, = metadata.outputs
        self.assertEqual(output.mnemonic, metadata.mnemonic)
        self.assertEqual(output.shape, Shape.HEATMAP)
        self.assertEqual(output.kind, SwamiAroonOutput.VALUE)

        for params, mnemonic in (
            ({"minPeriod": 4, "maxPeriod": 4}, "swaaro(4, 4)"),
            ({"max_period": 60}, "swaaro(8, 60)"),
        ):
            self.assertEqual(create_indicator(identifier, params).metadata().mnemonic, mnemonic)
        for params in ({"minPeriod": 3}, {"maxPeriod": 61}, {"maxPeriod": 7},
                       {"minPeriod": True}, {"minPeriod": 4.5}, {"maxPeriod": None},
                       {"unknown": 1}, {"minPeriod": 4, "min_period": 5}):
            with self.subTest(params=params), self.assertRaises(ValueError):
                create_indicator(identifier, params)
