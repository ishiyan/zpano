"""ADABPI reference fixtures and streaming contract tests."""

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
from py.indicators.john_ehlers.adaptive_band_pass_indicator import (
    AdaptiveBandPassIndicator, AdaptiveBandPassIndicatorOutput,
    AdaptiveBandPassIndicatorParams, default_params,
    test_testdata as data,
)


REFERENCE_CASES = (
    ((10, 48, 3, 48, 10, 0.3),
     data.EXPECTED_P010_P148_A3_HP48_LP10_B0_3_SIGNAL,
     data.EXPECTED_P010_P148_A3_HP48_LP10_B0_3_TRIGGER,
     data.EXPECTED_P010_P148_A3_HP48_LP10_B0_3_DOMINANT_CYCLE,
     data.EXPECTED_P010_P148_A3_HP48_LP10_B0_3_TUNED_PERIOD),
    ((10, 48, 0, 48, 10, 0.3),
     data.EXPECTED_P010_P148_A0_HP48_LP10_B0_3_SIGNAL,
     data.EXPECTED_P010_P148_A0_HP48_LP10_B0_3_TRIGGER,
     data.EXPECTED_P010_P148_A0_HP48_LP10_B0_3_DOMINANT_CYCLE,
     data.EXPECTED_P010_P148_A0_HP48_LP10_B0_3_TUNED_PERIOD),
    ((10, 48, 2, 48, 10, 0.3),
     data.EXPECTED_P010_P148_A2_HP48_LP10_B0_3_SIGNAL,
     data.EXPECTED_P010_P148_A2_HP48_LP10_B0_3_TRIGGER,
     data.EXPECTED_P010_P148_A2_HP48_LP10_B0_3_DOMINANT_CYCLE,
     data.EXPECTED_P010_P148_A2_HP48_LP10_B0_3_TUNED_PERIOD),
    ((10, 48, 5, 48, 10, 0.3),
     data.EXPECTED_P010_P148_A5_HP48_LP10_B0_3_SIGNAL,
     data.EXPECTED_P010_P148_A5_HP48_LP10_B0_3_TRIGGER,
     data.EXPECTED_P010_P148_A5_HP48_LP10_B0_3_DOMINANT_CYCLE,
     data.EXPECTED_P010_P148_A5_HP48_LP10_B0_3_TUNED_PERIOD),
    ((10, 48, 3, 48, 10, 0.1),
     data.EXPECTED_P010_P148_A3_HP48_LP10_B0_1_SIGNAL,
     data.EXPECTED_P010_P148_A3_HP48_LP10_B0_1_TRIGGER,
     data.EXPECTED_P010_P148_A3_HP48_LP10_B0_1_DOMINANT_CYCLE,
     data.EXPECTED_P010_P148_A3_HP48_LP10_B0_1_TUNED_PERIOD),
    ((10, 48, 3, 48, 10, 0.7),
     data.EXPECTED_P010_P148_A3_HP48_LP10_B0_7_SIGNAL,
     data.EXPECTED_P010_P148_A3_HP48_LP10_B0_7_TRIGGER,
     data.EXPECTED_P010_P148_A3_HP48_LP10_B0_7_DOMINANT_CYCLE,
     data.EXPECTED_P010_P148_A3_HP48_LP10_B0_7_TUNED_PERIOD),
    ((10, 48, 3, 48, 10.5, 0.3),
     data.EXPECTED_P010_P148_A3_HP48_LP10_5_B0_3_SIGNAL,
     data.EXPECTED_P010_P148_A3_HP48_LP10_5_B0_3_TRIGGER,
     data.EXPECTED_P010_P148_A3_HP48_LP10_5_B0_3_DOMINANT_CYCLE,
     data.EXPECTED_P010_P148_A3_HP48_LP10_5_B0_3_TUNED_PERIOD),
    ((10, 48, 3, 80, 20, 0.3),
     data.EXPECTED_P010_P148_A3_HP80_LP20_B0_3_SIGNAL,
     data.EXPECTED_P010_P148_A3_HP80_LP20_B0_3_TRIGGER,
     data.EXPECTED_P010_P148_A3_HP80_LP20_B0_3_DOMINANT_CYCLE,
     data.EXPECTED_P010_P148_A3_HP80_LP20_B0_3_TUNED_PERIOD),
    ((6, 24, 3, 24, 6, 0.3),
     data.EXPECTED_P06_P124_A3_HP24_LP6_B0_3_SIGNAL,
     data.EXPECTED_P06_P124_A3_HP24_LP6_B0_3_TRIGGER,
     data.EXPECTED_P06_P124_A3_HP24_LP6_B0_3_DOMINANT_CYCLE,
     data.EXPECTED_P06_P124_A3_HP24_LP6_B0_3_TUNED_PERIOD),
    ((20, 20, 3, 48, 10, 0.3),
     data.EXPECTED_P020_P120_A3_HP48_LP10_B0_3_SIGNAL,
     data.EXPECTED_P020_P120_A3_HP48_LP10_B0_3_TRIGGER,
     data.EXPECTED_P020_P120_A3_HP48_LP10_B0_3_DOMINANT_CYCLE,
     data.EXPECTED_P020_P120_A3_HP48_LP10_B0_3_TUNED_PERIOD),
    ((10, 48, 204, 48, 10, 0.3),
     data.EXPECTED_P010_P148_A204_HP48_LP10_B0_3_SIGNAL,
     data.EXPECTED_P010_P148_A204_HP48_LP10_B0_3_TRIGGER,
     data.EXPECTED_P010_P148_A204_HP48_LP10_B0_3_DOMINANT_CYCLE,
     data.EXPECTED_P010_P148_A204_HP48_LP10_B0_3_TUNED_PERIOD),
    ((24, 60, 3, 60, 12, 0.3),
     data.EXPECTED_P024_P160_A3_HP60_LP12_B0_3_SIGNAL,
     data.EXPECTED_P024_P160_A3_HP60_LP12_B0_3_TRIGGER,
     data.EXPECTED_P024_P160_A3_HP60_LP12_B0_3_DOMINANT_CYCLE,
     data.EXPECTED_P024_P160_A3_HP60_LP12_B0_3_TUNED_PERIOD),
)


class TestAdaptiveBandPassIndicator(unittest.TestCase):
    def assert_output(self, actual, expected):
        for value, target in zip(actual, expected, strict=True):
            if math.isnan(target):
                self.assertTrue(math.isnan(value))
            else:
                self.assertAlmostEqual(value, target, delta=1e-13 * max(1.0, abs(target)))

    def test_all_reference_cases(self):
        for params, *outputs in REFERENCE_CASES:
            with self.subTest(params=params):
                indicator = AdaptiveBandPassIndicator(AdaptiveBandPassIndicatorParams(*params))
                self.assertFalse(indicator.is_primed())
                for i, (sample, *expected) in enumerate(zip(data.INPUT_CLOSE, *outputs, strict=True)):
                    with self.subTest(index=i):
                        result = indicator.update(sample)
                        self.assert_output(result, expected)
                        self.assertEqual(indicator.is_primed(), not math.isnan(expected[0]))
                        if indicator.is_primed():
                            self.assertEqual(result.tuned_period, 0.9 * result.dominant_cycle)
                self.assertEqual(indicator.samples_seen(), len(data.INPUT_CLOSE))

    def test_resonator_startup_trigger_and_lead(self):
        indicator = AdaptiveBandPassIndicator()
        self.assertEqual(indicator.warmup_bars(), 50)
        signals = [0.0, 0.0, 0.0]
        lead_peak = 0.0
        previous_filtered = 0.0
        for i, sample in enumerate(data.INPUT_CLOSE):
            indicator.update(sample)
            state = indicator.state()
            if i < 2:
                self.assertEqual(state.band_pass, 0.0)
                self.assertEqual(state.signal, 0.0)
                self.assertNotEqual(state.cycle.filtered, previous_filtered)
            self.assertEqual(state.trigger, 0.9 * signals[0])
            lead = 1.3 * (state.signal + signals[0] - signals[1] - signals[2]) / 4.0
            lead_peak = max(0.93 * lead_peak, abs(lead))
            self.assertEqual(state.lead, lead)
            self.assertEqual(state.lead_peak, lead_peak)
            self.assertEqual(state.lead_signal, 0.7 * lead / lead_peak if lead_peak else 0.0)
            previous_filtered = state.cycle.filtered
            signals = [state.signal, signals[0], signals[1]]
        self.assertTrue(indicator.state().cycle.has_cycle)

    def test_skipped_and_rejected_samples_and_reset(self):
        indicator = AdaptiveBandPassIndicator()
        initial = indicator.state()
        _, *outputs = REFERENCE_CASES[0]
        for i, (sample, *expected) in enumerate(zip(data.INPUT_CLOSE, *outputs, strict=True)):
            if i in (2, 51):
                published, state = indicator.output(), indicator.state()
                self.assert_output(indicator.update(math.nan), (math.nan,) * 4)
                for bad in (math.inf, -1e308, True):
                    with self.assertRaises(ValueError):
                        indicator.update(bad)
                self.assertIs(indicator.output(), published)
                self.assertEqual(indicator.state(), state)
                self.assertEqual(indicator.samples_seen(), i)
            self.assert_output(indicator.update(sample), expected)
        indicator.reset()
        self.assertEqual(indicator.state(), initial)
        self.assertEqual(indicator.samples_seen(), 0)
        self.assertFalse(indicator.is_primed())
        self.assert_output(indicator.output(), (math.nan,) * 4)
        for _ in range(51):
            result = indicator.update(0.0)
        self.assert_output(result, (0.0, 0.0, 10.0, 9.0))
        self.assertFalse(indicator.state().cycle.has_cycle)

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
            params = AdaptiveBandPassIndicatorParams(smoothing_period=10.5, **components)
            metadata = AdaptiveBandPassIndicator(params).metadata()
            arguments = f"(10, 48, 3, 48, 10.5, 0.3{suffix})"
            self.assertEqual(metadata.identifier, Identifier.ADAPTIVE_BAND_PASS_INDICATOR)
            self.assertEqual(metadata.mnemonic, "adabpi" + arguments)
            self.assertEqual([entry.mnemonic for entry in metadata.outputs],
                             [prefix + arguments for prefix in ("adabpi", "adabpi-trig", "adabpi-dc", "adabpi-tp")])
            self.assertEqual([entry.kind for entry in metadata.outputs],
                             list(AdaptiveBandPassIndicatorOutput))
            self.assertTrue(all(entry.shape == Shape.SCALAR for entry in metadata.outputs))

    def test_entity_routing(self):
        time = datetime(2020, 1, 2, tzinfo=timezone.utc)
        params = AdaptiveBandPassIndicatorParams(
            bar_component=BarComponent.OPEN, quote_component=QuoteComponent.BID,
            trade_component=TradeComponent.VOLUME)
        indicator = AdaptiveBandPassIndicator(params)
        control = AdaptiveBandPassIndicator()
        for i, close in enumerate(data.INPUT_CLOSE):
            sample = close
            match i % 4:
                case 0:
                    sample = data.INPUT_OPEN[i]
                    result = indicator.update_bar(Bar(
                        time, sample, data.INPUT_HIGH[i], data.INPUT_LOW[i], close, 0))
                case 1:
                    result = indicator.update_quote(Quote(time, close, close + 2, 0, 0))
                case 2:
                    result = indicator.update_trade(Trade(time=time, price=-close, volume=close))
                case _:
                    result = indicator.update_scalar(Scalar(time, close))
            self.assertTrue(all(isinstance(item, Scalar) and item.time == time for item in result))
            self.assert_output([item.value for item in result], control.update(sample))

    def test_factory_validation(self):
        identifier = Identifier.ADAPTIVE_BAND_PASS_INDICATOR
        self.assertEqual(create_indicator(identifier).parameters(), default_params())
        indicator = create_indicator(identifier, {"averagingLength": 0, "smoothingPeriod": 10.5, "bandwidth": 0.1})
        self.assertEqual(indicator.warmup_bars(), 95)
        self.assertEqual(indicator.parameters().smoothing_period, 10.5)
        self.assertEqual(indicator.parameters().bandwidth, 0.1)
        for params in ({"minPeriod": 5}, {"maxPeriod": 9}, {"averagingLength": 1},
                       {"averagingLength": True}, {"highpassPeriod": 4}, {"smoothingPeriod": 1},
                       {"smoothingPeriod": math.nan}, {"highpassPeriod": 1e308},
                       {"bandwidth": 0}, {"bandwidth": 2.25}, {"bandwidth": 1e-10},
                       {"bandwidth": math.inf}, {"barComponent": 99}, {"unknown": 1}):
            with self.subTest(params=params), self.assertRaises(ValueError):
                create_indicator(identifier, params)
