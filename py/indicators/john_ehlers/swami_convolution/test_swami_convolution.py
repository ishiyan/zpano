"""Reference fixtures and streaming contract for SWACON."""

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
from py.indicators.john_ehlers.swami_convolution import (
    SwamiConvolution, SwamiConvolutionOutput, SwamiConvolutionParams, default_params,
    test_testdata as fixtures,
)


REFERENCE_CASES = (
    ((3, 48, 40, 80),
     fixtures.EXPECTED_P03_P148_LP40_HP80_HEATMAP,
     fixtures.EXPECTED_P03_P148_LP40_HP80_MIN,
     fixtures.EXPECTED_P03_P148_LP40_HP80_MAX,
     fixtures.EXPECTED_P03_P148_LP40_HP80_CORRELATION,
     fixtures.EXPECTED_P03_P148_LP40_HP80_STRENGTH,
     fixtures.EXPECTED_P03_P148_LP40_HP80_DIRECTION),
    ((3, 48, 10, 48),
     fixtures.EXPECTED_P03_P148_LP10_HP48_HEATMAP,
     fixtures.EXPECTED_P03_P148_LP10_HP48_MIN,
     fixtures.EXPECTED_P03_P148_LP10_HP48_MAX,
     fixtures.EXPECTED_P03_P148_LP10_HP48_CORRELATION,
     fixtures.EXPECTED_P03_P148_LP10_HP48_STRENGTH,
     fixtures.EXPECTED_P03_P148_LP10_HP48_DIRECTION),
    ((3, 48, 20, 80),
     fixtures.EXPECTED_P03_P148_LP20_HP80_HEATMAP,
     fixtures.EXPECTED_P03_P148_LP20_HP80_MIN,
     fixtures.EXPECTED_P03_P148_LP20_HP80_MAX,
     fixtures.EXPECTED_P03_P148_LP20_HP80_CORRELATION,
     fixtures.EXPECTED_P03_P148_LP20_HP80_STRENGTH,
     fixtures.EXPECTED_P03_P148_LP20_HP80_DIRECTION),
    ((3, 48, 40.5, 80),
     fixtures.EXPECTED_P03_P148_LP40_5_HP80_HEATMAP,
     fixtures.EXPECTED_P03_P148_LP40_5_HP80_MIN,
     fixtures.EXPECTED_P03_P148_LP40_5_HP80_MAX,
     fixtures.EXPECTED_P03_P148_LP40_5_HP80_CORRELATION,
     fixtures.EXPECTED_P03_P148_LP40_5_HP80_STRENGTH,
     fixtures.EXPECTED_P03_P148_LP40_5_HP80_DIRECTION),
    ((3, 24, 40, 80),
     fixtures.EXPECTED_P03_P124_LP40_HP80_HEATMAP,
     fixtures.EXPECTED_P03_P124_LP40_HP80_MIN,
     fixtures.EXPECTED_P03_P124_LP40_HP80_MAX,
     fixtures.EXPECTED_P03_P124_LP40_HP80_CORRELATION,
     fixtures.EXPECTED_P03_P124_LP40_HP80_STRENGTH,
     fixtures.EXPECTED_P03_P124_LP40_HP80_DIRECTION),
    ((3, 3, 10, 48),
     fixtures.EXPECTED_P03_P13_LP10_HP48_HEATMAP,
     fixtures.EXPECTED_P03_P13_LP10_HP48_MIN,
     fixtures.EXPECTED_P03_P13_LP10_HP48_MAX,
     fixtures.EXPECTED_P03_P13_LP10_HP48_CORRELATION,
     fixtures.EXPECTED_P03_P13_LP10_HP48_STRENGTH,
     fixtures.EXPECTED_P03_P13_LP10_HP48_DIRECTION),
    ((24, 48, 40, 80),
     fixtures.EXPECTED_P024_P148_LP40_HP80_HEATMAP,
     fixtures.EXPECTED_P024_P148_LP40_HP80_MIN,
     fixtures.EXPECTED_P024_P148_LP40_HP80_MAX,
     fixtures.EXPECTED_P024_P148_LP40_HP80_CORRELATION,
     fixtures.EXPECTED_P024_P148_LP40_HP80_STRENGTH,
     fixtures.EXPECTED_P024_P148_LP40_HP80_DIRECTION),
    ((3, 48, 40, 160),
     fixtures.EXPECTED_P03_P148_LP40_HP160_HEATMAP,
     fixtures.EXPECTED_P03_P148_LP40_HP160_MIN,
     fixtures.EXPECTED_P03_P148_LP40_HP160_MAX,
     fixtures.EXPECTED_P03_P148_LP40_HP160_CORRELATION,
     fixtures.EXPECTED_P03_P148_LP40_HP160_STRENGTH,
     fixtures.EXPECTED_P03_P148_LP40_HP160_DIRECTION),
)
STAMP = datetime(2020, 1, 2, tzinfo=timezone.utc)


class TestSwamiConvolution(unittest.TestCase):
    def test_reference_columns_and_diagnostics(self):
        for periods, heatmaps, minima, maxima, correlations, strengths, directions in REFERENCE_CASES:
            with self.subTest(periods=periods):
                minimum, maximum, _, _ = periods
                indicator = SwamiConvolution(SwamiConvolutionParams(*periods))
                self.assertEqual(indicator.warmup_bars, maximum + 1)
                rows = zip(fixtures.INPUT_CLOSE, heatmaps, minima, maxima, correlations,
                           strengths, directions, strict=True)
                for i, (close, values, lower, upper, correlation, strength, direction) in enumerate(rows):
                    with self.subTest(bar=i):
                        stamp = STAMP + timedelta(days=i)
                        result = indicator.update(close, stamp)
                        column = result.heatmap
                        self.assertEqual(column.time, stamp)
                        self.assertEqual(
                            (column.parameter_first, column.parameter_last, column.parameter_resolution),
                            (minimum, maximum, 1.0),
                        )
                        self.assertEqual(indicator.is_primed(), i >= maximum + 1)
                        if i < maximum + 1:
                            self.assertTrue(column.is_empty())
                            self.assertTrue(math.isnan(column.value_min) and math.isnan(column.value_max))
                            self.assertTrue(math.isnan(lower) and math.isnan(upper))
                            for actual, expected in (
                                (column.values, values), (result.correlation, correlation),
                                (result.strength, strength), (result.direction, direction),
                            ):
                                self.assertEqual(actual, [])
                                self.assertEqual(len(expected), maximum - minimum + 1)
                                self.assertTrue(all(math.isnan(value) for value in expected))
                        else:
                            self.assertAlmostEqual(column.value_min, lower, delta=5e-14)
                            self.assertAlmostEqual(column.value_max, upper, delta=5e-14)
                            self.assertEqual(result.direction, direction)
                            self.assertEqual(len(values), maximum - minimum + 1)
                            for actual, expected in (
                                (column.values, values), (result.correlation, correlation),
                                (result.strength, strength),
                            ):
                                for left, right in zip(actual, expected, strict=True):
                                    self.assertAlmostEqual(left, right, delta=5e-14)
                self.assertEqual(indicator.samples_seen, len(fixtures.INPUT_CLOSE))

    def test_missing_input_reset_and_snapshot_ownership(self):
        indicator = SwamiConvolution(SwamiConvolutionParams(3, 3))
        self.assertTrue(indicator.update(math.nan, STAMP).heatmap.is_empty())
        self.assertEqual(indicator.samples_seen, 0)
        samples = fixtures.INPUT_CLOSE[:5]
        for value in samples[:4]:
            self.assertTrue(indicator.update(value).heatmap.is_empty())
        first = indicator.update(samples[-1])
        saved = tuple(values.copy() for values in (first.heatmap.values, *first[1:]))
        missing = indicator.update(math.nan, STAMP)
        self.assertEqual(missing.heatmap.time, STAMP)
        self.assertTrue(missing.heatmap.is_empty())
        self.assertEqual(missing[1:], ([], [], []))
        for value in (-math.inf, math.inf):
            with self.assertRaises(ValueError):
                indicator.update(value)
        self.assertTrue(indicator.is_primed())
        self.assertEqual(indicator.samples_seen, 5)
        second = indicator.update(fixtures.INPUT_CLOSE[5])
        self.assertEqual((first.heatmap.values, *first[1:]), saved)
        for values in (second.heatmap.values, *second[1:]):
            values[0] = math.nan
        following = indicator.update(fixtures.INPUT_CLOSE[6])

        indicator.reset()
        self.assertFalse(indicator.is_primed())
        self.assertEqual(indicator.samples_seen, 0)
        for value in samples:
            replay = indicator.update(value)
        self.assertEqual((replay.heatmap.values, *replay[1:]), saved)
        indicator.update(fixtures.INPUT_CLOSE[5])
        replay = indicator.update(fixtures.INPUT_CLOSE[6])
        self.assertEqual((replay.heatmap.values, *replay[1:]),
                         (following.heatmap.values, *following[1:]))
        self.assertEqual(indicator.display_offset_bars, -4)

    def test_flat_prices_follow_the_degenerate_window_and_tie_rules(self):
        indicator = SwamiConvolution(SwamiConvolutionParams(3, 4))
        for _ in range(8):
            result = indicator.update(-10.0)
        self.assertEqual(result.heatmap.values, [-0.5, -0.5])
        self.assertEqual(result.heatmap.value_min, -0.5)
        self.assertEqual(result.heatmap.value_max, -0.5)
        self.assertEqual(result.correlation, [0.0, 0.0])
        self.assertEqual(result.strength, [0.5, 0.5])
        self.assertEqual(result.direction, [-1.0, -1.0])

    def test_entity_routing(self):
        params = SwamiConvolutionParams(
            3, 3, bar_component=BarComponent.HIGH, quote_component=QuoteComponent.BID,
            trade_component=TradeComponent.VOLUME,
        )
        for update, entity, value in (
            ("update_scalar", Scalar(STAMP, 8.0), 8.0),
            ("update_bar", Bar(STAMP, 4.0, 8.0, 2.0, 4.0, 0.0), 8.0),
            ("update_quote", Quote(STAMP, 8.0, 10.0, 0.0, 0.0), 8.0),
            ("update_trade", Trade(STAMP, 4.0, 8.0), 8.0),
        ):
            with self.subTest(update=update):
                indicator, control = SwamiConvolution(params), SwamiConvolution(params)
                for price in (1.0, 2.0, 1.0, 4.0):
                    indicator.update(price)
                    control.update(price)
                column, = getattr(indicator, update)(entity)
                self.assertEqual(column.time, STAMP)
                self.assertEqual(column.values, control.update(value, STAMP).heatmap.values)

    def test_metadata_and_component_mnemonics(self):
        for components, suffix in (
            ((None, None, None), ""),
            ((BarComponent.HIGH, None, None), ", h"),
            ((None, QuoteComponent.BID, None), ", b"),
            ((None, None, TradeComponent.VOLUME), ", v"),
            ((BarComponent.HIGH, QuoteComponent.BID, None), ", h, b"),
            ((BarComponent.HIGH, None, TradeComponent.VOLUME), ", h, v"),
            ((None, QuoteComponent.BID, TradeComponent.VOLUME), ", b, v"),
        ):
            with self.subTest(components=components):
                indicator = SwamiConvolution(SwamiConvolutionParams(3, 48, 40.5, 80, *components))
                metadata = indicator.metadata()
                expected = f"swacon(3, 48, 40.5, 80{suffix})"
                self.assertEqual(metadata.identifier, Identifier.SWAMI_CONVOLUTION)
                self.assertEqual(metadata.mnemonic, expected)
                self.assertIn("SWACON", metadata.description)
                output, = metadata.outputs
                self.assertEqual(output.kind, SwamiConvolutionOutput.VALUE)
                self.assertEqual(output.shape, Shape.HEATMAP)
                self.assertEqual(output.mnemonic, expected)

    def test_factory_defaults_overrides_and_invalid_parameters(self):
        identifier = Identifier.SWAMI_CONVOLUTION
        indicator = create_indicator(identifier)
        self.assertEqual(indicator.parameters, default_params())
        self.assertEqual(indicator.metadata().mnemonic, "swacon(3, 48, 40, 80)")
        configured = create_indicator(identifier, {"maxPeriod": 3, "shortest_cycle_period": 10.5})
        self.assertEqual(configured.metadata().mnemonic, "swacon(3, 3, 10.5, 80)")
        for params in (
            {"minPeriod": 2}, {"minPeriod": True}, {"maxPeriod": 3.5}, {"maxPeriod": None},
            {"minPeriod": 5, "maxPeriod": 3}, {"shortestCyclePeriod": 1.0},
            {"shortestCyclePeriod": math.inf}, {"longestCyclePeriod": 40},
            {"shortestCyclePeriod": 2.0, "longestCyclePeriod": 2.5},
            {"longestCyclePeriod": 1e300}, {"barComponent": 255}, {"unknown": 0},
        ):
            with self.subTest(params=params), self.assertRaises(ValueError):
                create_indicator(identifier, params)
