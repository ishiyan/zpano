"""Reference and streaming tests for Ehlers' Swami Swing Wave."""

from datetime import datetime, timedelta, timezone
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
from py.indicators.john_ehlers.swami_swing_wave import (
    SwamiSwingWave, SwamiSwingWaveOutput, SwamiSwingWaveParams, default_params,
)
from py.indicators.john_ehlers.swami_swing_wave import test_testdata as fixtures

CASES = (
    (SwamiSwingWaveParams(8, 40, 0.1), fixtures.EXPECTED_P08_P140_D0_1_HEATMAP,
     fixtures.EXPECTED_P08_P140_D0_1_MIN, fixtures.EXPECTED_P08_P140_D0_1_MAX),
    (SwamiSwingWaveParams(16, 48, 0.1), fixtures.EXPECTED_P016_P148_D0_1_HEATMAP,
     fixtures.EXPECTED_P016_P148_D0_1_MIN, fixtures.EXPECTED_P016_P148_D0_1_MAX),
    (SwamiSwingWaveParams(3, 12, 0.1), fixtures.EXPECTED_P03_P112_D0_1_HEATMAP,
     fixtures.EXPECTED_P03_P112_D0_1_MIN, fixtures.EXPECTED_P03_P112_D0_1_MAX),
    (SwamiSwingWaveParams(8, 24, 0.1), fixtures.EXPECTED_P08_P124_D0_1_HEATMAP,
     fixtures.EXPECTED_P08_P124_D0_1_MIN, fixtures.EXPECTED_P08_P124_D0_1_MAX),
    (SwamiSwingWaveParams(8, 40, 0.25), fixtures.EXPECTED_P08_P140_D0_25_HEATMAP,
     fixtures.EXPECTED_P08_P140_D0_25_MIN, fixtures.EXPECTED_P08_P140_D0_25_MAX),
    (SwamiSwingWaveParams(8, 40, 0.5), fixtures.EXPECTED_P08_P140_D0_5_HEATMAP,
     fixtures.EXPECTED_P08_P140_D0_5_MIN, fixtures.EXPECTED_P08_P140_D0_5_MAX),
    (SwamiSwingWaveParams(40, 40, 0.1), fixtures.EXPECTED_P040_P140_D0_1_HEATMAP,
     fixtures.EXPECTED_P040_P140_D0_1_MIN, fixtures.EXPECTED_P040_P140_D0_1_MAX),
    (SwamiSwingWaveParams(8, 250, 0.1), fixtures.EXPECTED_P08_P1250_D0_1_HEATMAP,
     fixtures.EXPECTED_P08_P1250_D0_1_MIN, fixtures.EXPECTED_P08_P1250_D0_1_MAX),
)

STAMP = datetime(2020, 1, 2, tzinfo=timezone.utc)


class TestSwamiSwingWave(unittest.TestCase):
    def test_reference(self):
        self.assertEqual(len(fixtures.INPUT_CLOSE), 252)
        for params, heatmaps, minima, maxima in CASES:
            with self.subTest(params=params):
                indicator = SwamiSwingWave(params)
                warmup = params.max_period + 1
                width = params.max_period - params.min_period + 1
                self.assertEqual(indicator.warmup_bars, warmup)
                self.assertEqual((len(heatmaps), len(minima), len(maxima)), (252, 252, 252))
                for i, price in enumerate(fixtures.INPUT_CLOSE):
                    stamp = STAMP + timedelta(days=i)
                    column = indicator.update(price, stamp)
                    self.assertEqual(column.time, stamp)
                    self.assertEqual((column.parameter_first, column.parameter_last, column.parameter_resolution),
                                     (params.min_period, params.max_period, 1))
                    self.assertEqual(indicator.is_primed(), i >= warmup)
                    self.assertEqual(len(heatmaps[i]), width)
                    if i < warmup:
                        self.assertTrue(column.is_empty())
                        self.assertTrue(all(map(math.isnan, (column.value_min, column.value_max, minima[i], maxima[i]))))
                        self.assertTrue(all(map(math.isnan, heatmaps[i])))
                        continue
                    self.assertEqual(len(column.values), width)
                    self.assertAlmostEqual(column.value_min, minima[i], delta=1e-13)
                    self.assertAlmostEqual(column.value_max, maxima[i], delta=1e-13)
                    self.assertEqual((column.value_min, column.value_max), (min(column.values), max(column.values)))
                    for j, (value, expected) in enumerate(zip(column.values, heatmaps[i])):
                        self.assertAlmostEqual(value, expected, delta=1e-13, msg=f"bar {i}, bin {j}")
                self.assertEqual(indicator.samples_seen, 252)

    def test_skipped_input_reset_and_ownership(self):
        indicator = SwamiSwingWave(SwamiSwingWaveParams(3, 5))
        samples = fixtures.INPUT_CLOSE[:12]
        self.assertTrue(indicator.update(math.nan).is_empty())
        self.assertTrue(indicator.update(samples[0]).is_empty())
        self.assertTrue(indicator.update(math.nan).is_empty())
        columns = [indicator.update(price, STAMP) for price in samples[1:7]]
        self.assertTrue(all(column.is_empty() for column in columns[:-1]))
        first = columns[-1]
        saved = first.values.copy()

        missing = indicator.update(math.nan, STAMP)
        self.assertEqual(missing.time, STAMP)
        self.assertTrue(missing.is_empty())
        self.assertTrue(math.isnan(missing.value_min) and math.isnan(missing.value_max))
        for invalid in (math.inf, -math.inf):
            with self.assertRaises(ValueError):
                indicator.update(invalid)
        self.assertTrue(indicator.is_primed())
        self.assertEqual(indicator.samples_seen, 7)
        indicator.update(samples[7], STAMP).values[0] = math.nan
        following = [indicator.update(price, STAMP).values for price in samples[8:]]
        self.assertEqual(first.values, saved)

        indicator.reset()
        self.assertFalse(indicator.is_primed())
        self.assertEqual(indicator.samples_seen, 0)
        replay = [indicator.update(price, STAMP).values for price in samples]
        self.assertEqual(replay[:6], [[]] * 6)
        self.assertEqual(replay[6], saved)
        self.assertEqual(replay[8:], following)

    def test_flat_input_and_raw_fallback(self):
        indicator = SwamiSwingWave(SwamiSwingWaveParams(8, 8, 0.5))
        for _ in range(10):
            column = indicator.update(-10.0)
        self.assertEqual(column.values, [0.0])
        indicator.reset()
        for i in range(500):
            column = indicator.update(20.0 * i)
        self.assertAlmostEqual(column.values[0], 20.0 * math.sqrt(2.0), delta=1e-10)
        self.assertEqual((column.value_min, column.value_max), (column.values[0], column.values[0]))

    def test_entity_routing(self):
        params = SwamiSwingWaveParams(3, 5, bar_component=BarComponent.HIGH,
                                      quote_component=QuoteComponent.BID, trade_component=TradeComponent.VOLUME)
        for route, entity in (
            ("update_scalar", lambda price: Scalar(STAMP, price)),
            ("update_bar", lambda price: Bar(STAMP, 10.0, price, 0.0, 10.0, 0.0)),
            ("update_quote", lambda price: Quote(STAMP, price, 200.0, 1.0, 1.0)),
            ("update_trade", lambda price: Trade(STAMP, 100.0, price)),
        ):
            with self.subTest(route=route):
                indicator, control = SwamiSwingWave(params), SwamiSwingWave(params)
                for price in fixtures.INPUT_CLOSE[:30]:
                    column, = getattr(indicator, route)(entity(price))
                    self.assertEqual(column.time, STAMP)
                    self.assertEqual(column.values, control.update(price, STAMP).values)

        indicator, control = SwamiSwingWave(), SwamiSwingWave()
        for price in fixtures.INPUT_CLOSE[:50]:
            column, = indicator.update_bar(Bar(STAMP, 10.0, 120.0, 0.0, price, 0.0))
            self.assertEqual(column.values, control.update(price, STAMP).values)

    def test_metadata_component_mnemonics_and_factory(self):
        identifier = Identifier.SWAMI_SWING_WAVE
        self.assertEqual(create_indicator(identifier).parameters, default_params())
        for components, suffix in (
            ((None, None, None), ""),
            ((BarComponent.CLOSE, QuoteComponent.MID, TradeComponent.PRICE), ""),
            ((BarComponent.HIGH, None, None), ", h"),
            ((None, QuoteComponent.BID, None), ", b"),
            ((None, None, TradeComponent.VOLUME), ", v"),
            ((BarComponent.HIGH, QuoteComponent.BID, None), ", h, b"),
            ((BarComponent.HIGH, None, TradeComponent.VOLUME), ", h, v"),
            ((None, QuoteComponent.BID, TradeComponent.VOLUME), ", b, v"),
        ):
            with self.subTest(components=components):
                metadata = SwamiSwingWave(SwamiSwingWaveParams(8, 40, 0.1, *components)).metadata()
                expected = f"swasw(8, 40, 0.1{suffix})"
                self.assertEqual(metadata.identifier, identifier)
                self.assertEqual(metadata.mnemonic, expected)
                self.assertIn("SWASW", metadata.description)
                output, = metadata.outputs
                self.assertEqual((output.kind, output.shape, output.mnemonic),
                                 (SwamiSwingWaveOutput.VALUE, Shape.HEATMAP, expected))

        configured = create_indicator(identifier, {"maxPeriod": 12, "delta": 0.25, "barComponent": BarComponent.HIGH})
        self.assertEqual(configured.metadata().mnemonic, "swasw(8, 12, 0.25, h)")
        for params in (
            {"minPeriod": 2}, {"minPeriod": True}, {"maxPeriod": 9.5}, {"maxPeriod": None},
            {"max_period": 7}, {"delta": 0}, {"delta": 1}, {"delta": 1e-20},
            {"delta": math.inf}, {"delta": math.nan}, {"barComponent": 255},
            {"min_period": 8, "minPeriod": 8}, {"unknown": 0},
        ):
            with self.subTest(params=params), self.assertRaises(ValueError):
                create_indicator(identifier, params)
