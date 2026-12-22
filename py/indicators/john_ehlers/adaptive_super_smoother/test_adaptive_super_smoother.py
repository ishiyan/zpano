"""Streaming ADASUS fixture, metadata, and factory tests."""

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
from py.indicators.john_ehlers.adaptive_super_smoother import (
    AdaptiveSuperSmoother,
    AdaptiveSuperSmootherOutput,
    AdaptiveSuperSmootherParams,
    adaptive_super_smoother_mnemonic,
    default_params,
)
from py.indicators.john_ehlers.adaptive_super_smoother import test_testdata as fixtures


_CASES = (
    (20, 81, (fixtures.EXPECTED_P20_R81_SS, fixtures.EXPECTED_P20_R81_FIXED, fixtures.EXPECTED_P20_R81_OSC, fixtures.EXPECTED_P20_R81_PERIOD)),
    (10, 81, (fixtures.EXPECTED_P10_R81_SS, fixtures.EXPECTED_P10_R81_FIXED, fixtures.EXPECTED_P10_R81_OSC, fixtures.EXPECTED_P10_R81_PERIOD)),
    (12, 81, (fixtures.EXPECTED_P12_R81_SS, fixtures.EXPECTED_P12_R81_FIXED, fixtures.EXPECTED_P12_R81_OSC, fixtures.EXPECTED_P12_R81_PERIOD)),
    (4, 81, (fixtures.EXPECTED_P4_R81_SS, fixtures.EXPECTED_P4_R81_FIXED, fixtures.EXPECTED_P4_R81_OSC, fixtures.EXPECTED_P4_R81_PERIOD)),
    (2, 81, (fixtures.EXPECTED_P2_R81_SS, fixtures.EXPECTED_P2_R81_FIXED, fixtures.EXPECTED_P2_R81_OSC, fixtures.EXPECTED_P2_R81_PERIOD)),
    (30, 81, (fixtures.EXPECTED_P30_R81_SS, fixtures.EXPECTED_P30_R81_FIXED, fixtures.EXPECTED_P30_R81_OSC, fixtures.EXPECTED_P30_R81_PERIOD)),
    (40, 81, (fixtures.EXPECTED_P40_R81_SS, fixtures.EXPECTED_P40_R81_FIXED, fixtures.EXPECTED_P40_R81_OSC, fixtures.EXPECTED_P40_R81_PERIOD)),
    (60, 81, (fixtures.EXPECTED_P60_R81_SS, fixtures.EXPECTED_P60_R81_FIXED, fixtures.EXPECTED_P60_R81_OSC, fixtures.EXPECTED_P60_R81_PERIOD)),
    (20, 2, (fixtures.EXPECTED_P20_R2_SS, fixtures.EXPECTED_P20_R2_FIXED, fixtures.EXPECTED_P20_R2_OSC, fixtures.EXPECTED_P20_R2_PERIOD)),
    (20, 10, (fixtures.EXPECTED_P20_R10_SS, fixtures.EXPECTED_P20_R10_FIXED, fixtures.EXPECTED_P20_R10_OSC, fixtures.EXPECTED_P20_R10_PERIOD)),
    (20, 20, (fixtures.EXPECTED_P20_R20_SS, fixtures.EXPECTED_P20_R20_FIXED, fixtures.EXPECTED_P20_R20_OSC, fixtures.EXPECTED_P20_R20_PERIOD)),
    (20, 50, (fixtures.EXPECTED_P20_R50_SS, fixtures.EXPECTED_P20_R50_FIXED, fixtures.EXPECTED_P20_R50_OSC, fixtures.EXPECTED_P20_R50_PERIOD)),
    (20, 120, (fixtures.EXPECTED_P20_R120_SS, fixtures.EXPECTED_P20_R120_FIXED, fixtures.EXPECTED_P20_R120_OSC, fixtures.EXPECTED_P20_R120_PERIOD)),
    (14, 20, (fixtures.EXPECTED_P14_R20_SS, fixtures.EXPECTED_P14_R20_FIXED, fixtures.EXPECTED_P14_R20_OSC, fixtures.EXPECTED_P14_R20_PERIOD)),
    (12.5, 81, (fixtures.EXPECTED_P12_5_R81_SS, fixtures.EXPECTED_P12_5_R81_FIXED, fixtures.EXPECTED_P12_5_R81_OSC, fixtures.EXPECTED_P12_5_R81_PERIOD)),
    (20, 251, (fixtures.EXPECTED_P20_R251_SS, fixtures.EXPECTED_P20_R251_FIXED, fixtures.EXPECTED_P20_R251_OSC, fixtures.EXPECTED_P20_R251_PERIOD)),
)
_FIXTURE_TOLERANCES = (1e-9, 1e-12, 1e-9, 2e-8)


class TestAdaptiveSuperSmoother(unittest.TestCase):
    def assert_values(self, actual, expected, tolerances) -> None:
        for value, reference, tolerance in zip(actual, expected, tolerances):
            if math.isnan(reference):
                self.assertTrue(math.isnan(value))
            else:
                self.assertAlmostEqual(value, reference, delta=tolerance)

    def test_reference_grid(self) -> None:
        for period0, rms_length, expected in _CASES:
            with self.subTest(period0=period0, rms_length=rms_length):
                indicator = AdaptiveSuperSmoother(AdaptiveSuperSmootherParams(period0, rms_length))
                self.assertEqual(indicator.warmup_bars, rms_length)
                self.assertTrue(all(len(series) == len(fixtures.INPUT_CLOSE) for series in expected))
                for i, (sample, values) in enumerate(zip(fixtures.INPUT_CLOSE, zip(*expected))):
                    with self.subTest(index=i):
                        result = indicator.update(sample)
                        self.assert_values(result, values, _FIXTURE_TOLERANCES)
                        self.assertEqual(indicator.is_primed(), i >= rms_length)
                        if i == rms_length:
                            self.assertEqual(result.ss, result.fixed_ss)
                            self.assertEqual(result.osc, 0.0)
                        if period0 == 2 and i >= rms_length:
                            self.assertEqual(result.ss, result.fixed_ss)
                            self.assertEqual(result.osc, 0.0)
                            self.assertEqual(result.period, 2.0)

    def test_chronological_reference(self) -> None:
        period0, rms_length = 60.0, 81
        indicator = AdaptiveSuperSmoother(AdaptiveSuperSmootherParams(period0, rms_length))
        adaptive, fixed, differences = [], [], []
        period, normalized_roc = period0, 0.0

        def smoother(history, i, cutoff):
            sample = fixtures.INPUT_CLOSE[i]
            if i < 3:
                return sample
            radius = math.exp(-1.414 * 3.14159 / cutoff)
            c1 = 2.0 * radius * math.cos(math.radians(1.414 * 180.0 / cutoff))
            c2 = radius * radius
            a0 = ((1.0 - c1) + c2) / 2.0
            return (a0 * (sample + fixtures.INPUT_CLOSE[i - 1]) + c1 * history[-1]) - c2 * history[-2]

        for i, sample in enumerate(fixtures.INPUT_CLOSE):
            adaptive.append(smoother(adaptive, i, period))
            fixed.append(smoother(fixed, i, period0))
            if i > 0:
                differences.append(adaptive[-1] - adaptive[-2])
            result = indicator.update(sample)
            if i < rms_length:
                continue
            sum_squared = 0.0
            for value in reversed(differences[-rms_length:]):
                sum_squared += value * value
            rms = math.sqrt(sum_squared / rms_length)
            if rms != 0.0:
                normalized_roc = min(abs(differences[-1] / rms), 2.0)
            factor = 1.0 - 0.5 * normalized_roc
            period = max((period0 * factor) * factor, 2.0)
            with self.subTest(index=i):
                self.assert_values(result, (adaptive[-1], fixed[-1], adaptive[-1] - fixed[-1], period), (1e-13,) * 4)

    def test_feedback_retention_and_reset(self) -> None:
        indicator = AdaptiveSuperSmoother(AdaptiveSuperSmootherParams(rms_length=1))
        self.assertTrue(all(math.isnan(value) for value in indicator.update(100.0)))
        self.assertFalse(indicator.is_primed())
        self.assertTrue(all(math.isnan(value) for value in indicator.update(math.nan)))
        for invalid in (math.inf, -math.inf, 1e200):
            with self.assertRaises(ValueError):
                indicator.update(invalid)
            self.assertFalse(indicator.is_primed())

        self.assertEqual(indicator.update(110.0), (110.0, 110.0, 0.0, 5.0))
        self.assertEqual(indicator.update(110.0), (110.0, 110.0, 0.0, 5.0))
        result = indicator.update(120.0)
        self.assertNotEqual(result.ss, result.fixed_ss)
        self.assertEqual(result, indicator.last_output)
        self.assertEqual(result, (indicator.ss_value, indicator.fixed_ss_value, indicator.osc_value, indicator.period_value))
        indicator.update(math.nan)
        self.assertEqual(indicator.last_output, result)

        indicator.reset()
        self.assertFalse(indicator.is_primed())
        self.assertTrue(all(math.isnan(value) for value in indicator.last_output))
        self.assertTrue(all(math.isnan(value) for value in indicator.update(100.0)))
        self.assertEqual(indicator.update(110.0), (110.0, 110.0, 0.0, 5.0))

        warming_up = AdaptiveSuperSmoother(AdaptiveSuperSmootherParams(rms_length=3))
        warming_up.update(0.0)
        warming_up.update(1e154)
        with self.assertRaises(ValueError):
            warming_up.update(0.0)
        self.assertFalse(warming_up.is_primed())
        warming_up.update(1e154)
        self.assertTrue(all(math.isfinite(value) for value in warming_up.update(1e154)))
        self.assertTrue(warming_up.is_primed())

    def test_short_windows_and_tiny_period(self) -> None:
        indicator = AdaptiveSuperSmoother(AdaptiveSuperSmootherParams(math.ulp(0.0), 1))
        for sample in (10.0, 12.0, 14.0):
            indicator.update(sample)
        result = indicator.update(16.0)
        self.assertEqual(result.fixed_ss, 15.0)
        self.assertEqual(result.period, 2.0)
        self.assertTrue(math.isfinite(result.ss))

        indicator = AdaptiveSuperSmoother(AdaptiveSuperSmootherParams(rms_length=252))
        for sample in fixtures.INPUT_CLOSE:
            self.assertTrue(all(math.isnan(value) for value in indicator.update(sample)))
        self.assertFalse(indicator.is_primed())

    def test_components_metadata_and_factory(self) -> None:
        identifier = Identifier.ADAPTIVE_SUPER_SMOOTHER
        default = create_indicator(identifier, {})
        self.assertEqual(default_params(), AdaptiveSuperSmootherParams())
        self.assertEqual(default.metadata().mnemonic, "adasus(20, 81)")
        for bar, quote, trade, suffix in (
            (None, None, None, ""),
            (BarComponent.CLOSE, QuoteComponent.MID, TradeComponent.PRICE, ""),
            (BarComponent.OPEN, None, None, ", o"),
            (None, QuoteComponent.BID, None, ", b"),
            (None, None, TradeComponent.VOLUME, ", v"),
            (BarComponent.OPEN, QuoteComponent.BID, None, ", o, b"),
            (BarComponent.OPEN, None, TradeComponent.VOLUME, ", o, v"),
            (None, QuoteComponent.BID, TradeComponent.VOLUME, ", b, v"),
        ):
            params = AdaptiveSuperSmootherParams(12.5, 2, bar, quote, trade)
            self.assertEqual(adaptive_super_smoother_mnemonic(params), f"adasus(12.5, 2{suffix})")

        entity_indicator = create_indicator(identifier, {
            "period0": 12.5, "rmsLength": 1,
            "barComponent": BarComponent.OPEN, "quoteComponent": QuoteComponent.BID,
            "tradeComponent": TradeComponent.VOLUME,
        })
        metadata = entity_indicator.metadata()
        self.assertEqual(metadata.identifier, identifier)
        self.assertEqual(metadata.mnemonic, "adasus(12.5, 1, o, b, v)")
        self.assertEqual([output.kind for output in metadata.outputs], list(AdaptiveSuperSmootherOutput))
        self.assertEqual([output.shape for output in metadata.outputs], [Shape.SCALAR] * 4)
        self.assertEqual([output.mnemonic for output in metadata.outputs], [
            f"{prefix}(12.5, 1, o, b, v)" for prefix in ("adasus", "adasus-fixed", "adasus-osc", "adasus-period")
        ])

        time = datetime(2026, 9, 1, tzinfo=timezone.utc)
        numeric = AdaptiveSuperSmoother(AdaptiveSuperSmootherParams(12.5, 1))
        bar = Bar(time, fixtures.INPUT_OPEN[1], fixtures.INPUT_HIGH[1],
                  fixtures.INPUT_LOW[1], fixtures.INPUT_CLOSE[1], 1.0)
        for update, entity, sample in (
            (entity_indicator.update_scalar, Scalar(time, 10.0), 10.0),
            (entity_indicator.update_bar, bar, bar.open),
            (entity_indicator.update_quote, Quote(time, 14.0, 24.0, 1.0, 1.0), 14.0),
            (entity_indicator.update_trade, Trade(time, 35.0, 23.0), 23.0),
        ):
            outputs = update(entity)
            self.assertEqual(len(outputs), 4)
            self.assertEqual([item.time for item in outputs], [time] * 4)
            self.assert_values([item.value for item in outputs], numeric.update(sample), (0.0,) * 4)

        for params in ({"period0": 0}, {"period0": math.inf}, {"period0": True},
                       {"rmsLength": 0}, {"rmsLength": 1.5}, {"rmsLength": False},
                       {"rmsLength": None}, {"unknown": 2}):
            with self.subTest(params=params), self.assertRaises(ValueError):
                create_indicator(identifier, params)
