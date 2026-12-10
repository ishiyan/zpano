"""Fixture and integration tests for Fourier Series Analysis (FSA)."""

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
from py.indicators.john_ehlers.fourier_series_analysis import FourierSeriesAnalysis, Params, default_params
from py.indicators.john_ehlers.fourier_series_analysis import test_testdata as data

CASES = (
    (20, data.EXPECTED_F20_WAVE, data.EXPECTED_F20_ROC),
    (7, data.EXPECTED_F7_WAVE, data.EXPECTED_F7_ROC),
    (8, data.EXPECTED_F8_WAVE, data.EXPECTED_F8_ROC),
    (9, data.EXPECTED_F9_WAVE, data.EXPECTED_F9_ROC),
    (10, data.EXPECTED_F10_WAVE, data.EXPECTED_F10_ROC),
    (12, data.EXPECTED_F12_WAVE, data.EXPECTED_F12_ROC),
    (14, data.EXPECTED_F14_WAVE, data.EXPECTED_F14_ROC),
    (16, data.EXPECTED_F16_WAVE, data.EXPECTED_F16_ROC),
    (19, data.EXPECTED_F19_WAVE, data.EXPECTED_F19_ROC),
    (21, data.EXPECTED_F21_WAVE, data.EXPECTED_F21_ROC),
    (24, data.EXPECTED_F24_WAVE, data.EXPECTED_F24_ROC),
    (30, data.EXPECTED_F30_WAVE, data.EXPECTED_F30_ROC),
    (40, data.EXPECTED_F40_WAVE, data.EXPECTED_F40_ROC),
    (60, data.EXPECTED_F60_WAVE, data.EXPECTED_F60_ROC),
    (80, data.EXPECTED_F80_WAVE, data.EXPECTED_F80_ROC),
    (100, data.EXPECTED_F100_WAVE, data.EXPECTED_F100_ROC),
    (200, data.EXPECTED_F200_WAVE, data.EXPECTED_F200_ROC),
    (250, data.EXPECTED_F250_WAVE, data.EXPECTED_F250_ROC),
    (252, data.EXPECTED_F252_WAVE, data.EXPECTED_F252_ROC),
    (253, data.EXPECTED_F253_WAVE, data.EXPECTED_F253_ROC),
)


class TestFourierSeriesAnalysis(unittest.TestCase):
    def assertValue(self, actual, expected):
        if math.isnan(expected):
            self.assertTrue(math.isnan(actual))
        else:
            self.assertTrue(math.isfinite(actual))
            self.assertAlmostEqual(actual, expected, delta=1e-13)

    def assertPair(self, actual, expected):
        self.assertValue(actual.wave, expected.wave)
        self.assertValue(actual.roc, expected.roc)

    def test_all_fixtures_and_reset(self):
        for fundamental, wave, roc in CASES:
            with self.subTest(fundamental=fundamental):
                subject = FourierSeriesAnalysis(Params(fundamental=fundamental))
                self.assertEqual(len(wave), 252)
                self.assertEqual(len(roc), 252)
                for replay in range(2):
                    subject.reset()
                    self.assertFalse(subject.is_primed())
                    for i, price in enumerate(data.INPUT_CLOSE):
                        if i == 3 or i == fundamental - 1:
                            skipped = subject.update(math.nan)
                            self.assertTrue(math.isnan(skipped.wave) and math.isnan(skipped.roc))
                        actual = subject.update(price)
                        self.assertValue(actual.wave, wave[i])
                        self.assertValue(actual.roc, roc[i])
                        self.assertEqual(subject.is_primed(), i + 1 >= fundamental)
                    self.assertPair(subject.output, actual)

    def test_default_metadata_and_configuration(self):
        params = default_params()
        subject = FourierSeriesAnalysis.create(params)
        params.fundamental = 7
        subject.parameters.fundamental = 9
        self.assertEqual(subject.fundamental, 20)
        self.assertEqual(subject.bandwidth, 0.1)
        meta = subject.metadata()
        self.assertEqual(meta.identifier, Identifier.FOURIER_SERIES_ANALYSIS)
        self.assertEqual(meta.mnemonic, 'fsa(20)')
        self.assertEqual([output.kind for output in meta.outputs], [0, 1])
        self.assertEqual([output.shape for output in meta.outputs], [Shape.SCALAR, Shape.SCALAR])
        self.assertEqual([output.mnemonic for output in meta.outputs], ['fsa(20)', 'fsa-roc(20)'])
        self.assertIn('FSA', meta.description)
        with self.assertRaises(AttributeError):
            subject.fundamental = 7

    def test_components_mnemonics_and_entity_routing(self):
        cases = (
            ({}, 'fsa(20)'),
            ({'bar_component': BarComponent.HIGH}, 'fsa(20, h)'),
            ({'quote_component': QuoteComponent.BID}, 'fsa(20, b)'),
            ({'trade_component': TradeComponent.VOLUME}, 'fsa(20, v)'),
            ({'bar_component': BarComponent.HIGH, 'quote_component': QuoteComponent.BID}, 'fsa(20, h, b)'),
            ({'bar_component': BarComponent.HIGH, 'trade_component': TradeComponent.VOLUME}, 'fsa(20, h, v)'),
            ({'quote_component': QuoteComponent.BID, 'trade_component': TradeComponent.VOLUME}, 'fsa(20, b, v)'),
        )
        time = datetime(2026, 1, 1, tzinfo=timezone.utc)
        for params, mnemonic in cases:
            with self.subTest(mnemonic=mnemonic):
                subject = FourierSeriesAnalysis(Params(**params))
                self.assertEqual(subject.metadata().mnemonic, mnemonic)
        for kind in ('scalar', 'bar', 'quote', 'trade'):
            subject = FourierSeriesAnalysis(Params(bar_component=BarComponent.HIGH, quote_component=QuoteComponent.BID, trade_component=TradeComponent.VOLUME))
            for i, price in enumerate(data.INPUT_CLOSE):
                sample = {'scalar': Scalar(time, price), 'bar': Bar(time, 1, price, 2, 3, 4),
                          'quote': Quote(time, price, 1, 2, 3), 'trade': Trade(time, 1, price)}[kind]
                outputs = getattr(subject, 'update_' + kind)(sample)
                self.assertEqual(len(outputs), 2)
                self.assertEqual([output.time for output in outputs], [time, time])
                self.assertValue(outputs[0].value, data.EXPECTED_F20_WAVE[i])
                self.assertValue(outputs[1].value, data.EXPECTED_F20_ROC[i])

    def test_nan_and_overflow_leave_state_unchanged(self):
        subject = FourierSeriesAnalysis()
        oracle = FourierSeriesAnalysis()
        for price in data.INPUT_CLOSE[:30]:
            subject.update(price)
            oracle.update(price)
        previous = subject.output
        for sample in (math.nan, math.inf, -math.inf, 1e308):
            if math.isnan(sample):
                skipped = subject.update(sample)
                self.assertTrue(math.isnan(skipped.wave) and math.isnan(skipped.roc))
            else:
                with self.assertRaises(ValueError):
                    subject.update(sample)
            self.assertPair(subject.output, previous)
        for price in data.INPUT_CLOSE[30:]:
            self.assertPair(subject.update(price), oracle.update(price))

    def test_startup_zero_power_and_ring_history(self):
        subject = FourierSeriesAnalysis(Params(fundamental=7))
        for i in range(12):
            result = subject.update(100.0)
            if i < 3:
                self.assertEqual(subject._bp1, (0.0, 0.0, 0.0))
            if i >= 6:
                self.assertEqual(result.wave, 0.0)
            if i >= 8:
                self.assertEqual(result.roc, 0.0)
        self.assertEqual(len(subject._history), 7)
        subject.reset()
        subject._wave1 = 3.0
        for i in range(7):
            result = subject.update(100.0)
        self.assertEqual(result.wave, 3.0)

    def test_invalid_parameters_and_factory(self):
        for value in (True, False, 0, -1, 6, 7.0, 20.5, math.nan, math.inf, '20', 10**400, 10**12):
            with self.subTest(value=str(value)), self.assertRaises(ValueError):
                FourierSeriesAnalysis(Params(fundamental=value))
        for value in (True, '20', None, 0, 6, 7.5):
            with self.subTest(value=value), self.assertRaises(ValueError):
                create_indicator(Identifier.FOURIER_SERIES_ANALYSIS, {'fundamental': value})
        with self.assertRaises(ValueError):
            create_indicator(Identifier.FOURIER_SERIES_ANALYSIS, {'bandwidth': 0.2})
        subject = create_indicator(Identifier.FOURIER_SERIES_ANALYSIS)
        self.assertIsInstance(subject, FourierSeriesAnalysis)
        self.assertEqual(subject.metadata().mnemonic, 'fsa(20)')
        self.assertEqual(create_indicator(Identifier.FOURIER_SERIES_ANALYSIS, {'barComponent': BarComponent.HIGH}).metadata().mnemonic, 'fsa(20, h)')
