"""Reference and streaming tests for Ehlers' Swami Market Mode."""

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
from py.indicators.john_ehlers.swami_market_mode import (
    SwamiMarketMode, SwamiMarketModeOutput, SwamiMarketModeParams, default_params,
)
from py.indicators.john_ehlers.swami_market_mode import test_testdata as fixtures

CASES = (
    (SwamiMarketModeParams(4, 48, 0.25, 0.25, 50),
     fixtures.EXPECTED_P04_P148_D0_25_F0_25_PA50_HEATMAP, fixtures.EXPECTED_P04_P148_D0_25_F0_25_PA50_MIN, fixtures.EXPECTED_P04_P148_D0_25_F0_25_PA50_MAX,
     fixtures.EXPECTED_P04_P148_D0_25_F0_25_PA50_MEAN, fixtures.EXPECTED_P04_P148_D0_25_F0_25_PA50_UPPER, fixtures.EXPECTED_P04_P148_D0_25_F0_25_PA50_LOWER),
    (SwamiMarketModeParams(12, 48, 0.5, 0.1, 50),
     fixtures.EXPECTED_P012_P148_D0_5_F0_1_PA50_HEATMAP, fixtures.EXPECTED_P012_P148_D0_5_F0_1_PA50_MIN, fixtures.EXPECTED_P012_P148_D0_5_F0_1_PA50_MAX,
     fixtures.EXPECTED_P012_P148_D0_5_F0_1_PA50_MEAN, fixtures.EXPECTED_P012_P148_D0_5_F0_1_PA50_UPPER, fixtures.EXPECTED_P012_P148_D0_5_F0_1_PA50_LOWER),
    (SwamiMarketModeParams(4, 24, 0.25, 0.25, 50),
     fixtures.EXPECTED_P04_P124_D0_25_F0_25_PA50_HEATMAP, fixtures.EXPECTED_P04_P124_D0_25_F0_25_PA50_MIN, fixtures.EXPECTED_P04_P124_D0_25_F0_25_PA50_MAX,
     fixtures.EXPECTED_P04_P124_D0_25_F0_25_PA50_MEAN, fixtures.EXPECTED_P04_P124_D0_25_F0_25_PA50_UPPER, fixtures.EXPECTED_P04_P124_D0_25_F0_25_PA50_LOWER),
    (SwamiMarketModeParams(4, 48, 0.1, 0.25, 50),
     fixtures.EXPECTED_P04_P148_D0_1_F0_25_PA50_HEATMAP, fixtures.EXPECTED_P04_P148_D0_1_F0_25_PA50_MIN, fixtures.EXPECTED_P04_P148_D0_1_F0_25_PA50_MAX,
     fixtures.EXPECTED_P04_P148_D0_1_F0_25_PA50_MEAN, fixtures.EXPECTED_P04_P148_D0_1_F0_25_PA50_UPPER, fixtures.EXPECTED_P04_P148_D0_1_F0_25_PA50_LOWER),
    (SwamiMarketModeParams(4, 48, 0.25, 0.1, 50),
     fixtures.EXPECTED_P04_P148_D0_25_F0_1_PA50_HEATMAP, fixtures.EXPECTED_P04_P148_D0_25_F0_1_PA50_MIN, fixtures.EXPECTED_P04_P148_D0_25_F0_1_PA50_MAX,
     fixtures.EXPECTED_P04_P148_D0_25_F0_1_PA50_MEAN, fixtures.EXPECTED_P04_P148_D0_25_F0_1_PA50_UPPER, fixtures.EXPECTED_P04_P148_D0_25_F0_1_PA50_LOWER),
    (SwamiMarketModeParams(4, 48, 0.25, 0.5, 50),
     fixtures.EXPECTED_P04_P148_D0_25_F0_5_PA50_HEATMAP, fixtures.EXPECTED_P04_P148_D0_25_F0_5_PA50_MIN, fixtures.EXPECTED_P04_P148_D0_25_F0_5_PA50_MAX,
     fixtures.EXPECTED_P04_P148_D0_25_F0_5_PA50_MEAN, fixtures.EXPECTED_P04_P148_D0_25_F0_5_PA50_UPPER, fixtures.EXPECTED_P04_P148_D0_25_F0_5_PA50_LOWER),
    (SwamiMarketModeParams(4, 48, 0.25, 0.25, 20),
     fixtures.EXPECTED_P04_P148_D0_25_F0_25_PA20_HEATMAP, fixtures.EXPECTED_P04_P148_D0_25_F0_25_PA20_MIN, fixtures.EXPECTED_P04_P148_D0_25_F0_25_PA20_MAX,
     fixtures.EXPECTED_P04_P148_D0_25_F0_25_PA20_MEAN, fixtures.EXPECTED_P04_P148_D0_25_F0_25_PA20_UPPER, fixtures.EXPECTED_P04_P148_D0_25_F0_25_PA20_LOWER),
    (SwamiMarketModeParams(4, 48, 0.25, 0.25, 251),
     fixtures.EXPECTED_P04_P148_D0_25_F0_25_PA251_HEATMAP, fixtures.EXPECTED_P04_P148_D0_25_F0_25_PA251_MIN, fixtures.EXPECTED_P04_P148_D0_25_F0_25_PA251_MAX,
     fixtures.EXPECTED_P04_P148_D0_25_F0_25_PA251_MEAN, fixtures.EXPECTED_P04_P148_D0_25_F0_25_PA251_UPPER, fixtures.EXPECTED_P04_P148_D0_25_F0_25_PA251_LOWER),
)

STAMP = datetime(2020, 1, 2, tzinfo=timezone.utc)


def result_values(result):
    return result.heatmap.values, result.mean, result.upper, result.lower


class TestSwamiMarketMode(unittest.TestCase):
    def test_reference(self):
        self.assertEqual(len(fixtures.INPUT_HIGH), 252)
        self.assertEqual(len(fixtures.INPUT_LOW), 252)
        for params, heatmaps, minima, maxima, means, uppers, lowers in CASES:
            with self.subTest(params=params):
                indicator = SwamiMarketMode(params)
                warmup = max(2 * params.max_period, params.peak_average_length) + 1
                width = params.max_period - params.min_period + 1
                self.assertEqual(indicator.warmup_bars, warmup)
                for series in (heatmaps, minima, maxima, means, uppers, lowers):
                    self.assertEqual(len(series), 252)
                for i, (high, low) in enumerate(zip(fixtures.INPUT_HIGH, fixtures.INPUT_LOW)):
                    stamp = STAMP + timedelta(days=i)
                    result = indicator.update((high + low) / 2.0, stamp)
                    column = result.heatmap
                    self.assertEqual(column.time, stamp)
                    self.assertEqual((column.parameter_first, column.parameter_last, column.parameter_resolution),
                                     (params.min_period, params.max_period, 1))
                    self.assertEqual(indicator.is_primed(), i >= warmup)
                    expected = (heatmaps[i], means[i], uppers[i], lowers[i])
                    self.assertTrue(all(len(row) == width for row in expected))
                    if i < warmup:
                        self.assertTrue(all(math.isnan(value) for value in
                                            (column.value_min, column.value_max, minima[i], maxima[i])))
                        self.assertTrue(all(math.isnan(value) for row in expected for value in row))
                        self.assertEqual(result_values(result), ([], [], [], []))
                        continue
                    self.assertEqual((column.value_min, column.value_max), (minima[i], maxima[i]))
                    self.assertEqual(column.values, heatmaps[i])
                    for field, (actual, target) in enumerate(zip(result[1:], expected[1:])):
                        self.assertEqual(len(actual), width)
                        for j, (value, reference) in enumerate(zip(actual, target)):
                            self.assertAlmostEqual(value, reference, delta=5e-14,
                                                   msg=f"bar {i}, diagnostic {field}, bin {j}")
                self.assertEqual(indicator.samples_seen, 252)

    def test_skipped_input_reset_and_ownership(self):
        indicator = SwamiMarketMode(SwamiMarketModeParams(3, 3, peak_average_length=1))
        self.assertTrue(indicator.update(math.nan).heatmap.is_empty())
        samples = fixtures.INPUT_HIGH[:10]
        outputs = [indicator.update(value, STAMP) for value in samples[:8]]
        self.assertTrue(all(output.heatmap.is_empty() for output in outputs[:7]))
        first = outputs[-1]
        saved = tuple(row.copy() for row in result_values(first))
        missing = indicator.update(math.nan, STAMP)
        self.assertEqual(missing.heatmap.time, STAMP)
        self.assertTrue(math.isnan(missing.heatmap.value_min) and math.isnan(missing.heatmap.value_max))
        self.assertEqual(result_values(missing), ([], [], [], []))
        for invalid in (math.inf, -math.inf):
            with self.assertRaises(ValueError):
                indicator.update(invalid)
        self.assertTrue(indicator.is_primed())
        self.assertEqual(indicator.samples_seen, 8)
        for row in result_values(indicator.update(samples[8], STAMP)):
            row[0] = math.nan
        following = indicator.update(samples[9], STAMP)
        self.assertEqual(result_values(first), saved)
        indicator.reset()
        self.assertFalse(indicator.is_primed())
        self.assertEqual(indicator.samples_seen, 0)
        replay = [indicator.update(value, STAMP) for value in samples]
        self.assertEqual(result_values(replay[7]), saved)
        self.assertEqual(result_values(replay[-1]), result_values(following))

    def test_flat_prices_and_wide_bank(self):
        indicator = SwamiMarketMode(SwamiMarketModeParams(3, 259, peak_average_length=1))
        for _ in range(indicator.warmup_bars + 1):
            result = indicator.update(-10.0)
        self.assertEqual(result.heatmap.values, [0.5] * 257)
        self.assertEqual((result.heatmap.value_min, result.heatmap.value_max), (0.5, 0.5))
        self.assertEqual(result[1:], ([0.0] * 257,) * 3)

    def test_entity_routing(self):
        params = SwamiMarketModeParams(3, 5, peak_average_length=5,
                                      bar_component=BarComponent.HIGH, quote_component=QuoteComponent.BID,
                                      trade_component=TradeComponent.VOLUME)
        for route, entity in (
            ("update_scalar", lambda price, i: Scalar(STAMP, price)),
            ("update_bar", lambda price, i: Bar(STAMP, 10.0, price, 0.0, 10.0 + i % 3, 0.0)),
            ("update_quote", lambda price, i: Quote(STAMP, price, 200.0 + 10.0 * (i % 4), 1.0, 1.0)),
            ("update_trade", lambda price, i: Trade(STAMP, 100.0 + 20.0 * (i % 3), price)),
        ):
            with self.subTest(route=route):
                indicator, control = SwamiMarketMode(params), SwamiMarketMode(params)
                for i, price in enumerate(fixtures.INPUT_HIGH):
                    column, = getattr(indicator, route)(entity(price, i))
                    self.assertEqual(column.time, STAMP)
                    self.assertEqual(column.values, control.update(price, STAMP).heatmap.values)
        indicator, control = SwamiMarketMode(), SwamiMarketMode()
        for high, low in zip(fixtures.INPUT_HIGH, fixtures.INPUT_LOW):
            column, = indicator.update_bar(Bar(STAMP, low, high, low, low, 0.0))
            self.assertEqual(column.values, control.update((high + low) / 2.0, STAMP).heatmap.values)

    def test_metadata_component_mnemonics_and_factory(self):
        identifier = Identifier.SWAMI_MARKET_MODE
        self.assertEqual(create_indicator(identifier).parameters, default_params())
        for components, suffix in (
            ((None, None, None), ", hl/2"),
            ((BarComponent.HIGH, None, None), ", h"),
            ((None, QuoteComponent.BID, None), ", hl/2, b"),
            ((None, None, TradeComponent.VOLUME), ", hl/2, v"),
            ((BarComponent.HIGH, QuoteComponent.BID, None), ", h, b"),
            ((BarComponent.HIGH, None, TradeComponent.VOLUME), ", h, v"),
            ((None, QuoteComponent.BID, TradeComponent.VOLUME), ", hl/2, b, v"),
        ):
            with self.subTest(components=components):
                metadata = SwamiMarketMode(SwamiMarketModeParams(4, 48, 0.25, 0.25, 50, *components)).metadata()
                expected = f"swamam(4, 48, 0.25, 0.25, 50{suffix})"
                self.assertEqual(metadata.identifier, identifier)
                self.assertEqual(metadata.mnemonic, expected)
                self.assertIn("SWAMAM", metadata.description)
                output, = metadata.outputs
                self.assertEqual((output.kind, output.shape, output.mnemonic),
                                 (SwamiMarketModeOutput.VALUE, Shape.HEATMAP, expected))
        configured = create_indicator(identifier, {"maxPeriod": 5, "delta": 0.1, "peak_average_length": 2})
        self.assertEqual(configured.metadata().mnemonic, "swamam(4, 5, 0.1, 0.25, 2, hl/2)")
        for params in (
            {"minPeriod": 2}, {"minPeriod": True}, {"maxPeriod": 3.5}, {"maxPeriod": None},
            {"minPeriod": 5, "maxPeriod": 4}, {"delta": 0}, {"delta": 0.5}, {"delta": 1e-20},
            {"delta": math.inf}, {"fraction": 0}, {"fraction": -1}, {"fraction": math.nan},
            {"peakAverageLength": 0}, {"peakAverageLength": 1.5}, {"barComponent": 255}, {"unknown": 0},
        ):
            with self.subTest(params=params), self.assertRaises(ValueError):
                create_indicator(identifier, params)
