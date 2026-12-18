"""Tests for Ehlers' Hilbert Transformer Indicator."""

import math
import unittest
from datetime import datetime, timezone

from py.entities.bar import Bar
from py.entities.bar_component import BarComponent
from py.entities.quote import Quote
from py.entities.quote_component import QuoteComponent
from py.entities.scalar import Scalar
from py.entities.trade import Trade
from py.entities.trade_component import TradeComponent
from py.indicators.core.descriptors import descriptor_of
from py.indicators.core.identifier import Identifier
from py.indicators.core.outputs.shape import Shape
from py.indicators.core.pane import Pane
from py.indicators.core.role import Role
from py.indicators.factory.factory import create_indicator
from py.indicators.john_ehlers.hilbert_transformer_indicator import (
    HilbertTransformerIndicator,
    HilbertTransformerIndicatorOutput,
    HilbertTransformerIndicatorParams,
    HilbertTransformerIndicatorState,
    hilbert_transformer_indicator_mnemonic,
    test_testdata as data,
)

REFERENCE_CASES = (
    ((48, 20, 10, True), data.EXPECTED_HP48_LP20_QP10_SI1_REAL, data.EXPECTED_HP48_LP20_QP10_SI1_IMAGINARY),
    ((48, 20, 10, False), data.EXPECTED_HP48_LP20_QP10_SI0_REAL, data.EXPECTED_HP48_LP20_QP10_SI0_IMAGINARY),
    ((48, 10, 10, True), data.EXPECTED_HP48_LP10_QP10_SI1_REAL, data.EXPECTED_HP48_LP10_QP10_SI1_IMAGINARY),
    ((48, 40, 10, True), data.EXPECTED_HP48_LP40_QP10_SI1_REAL, data.EXPECTED_HP48_LP40_QP10_SI1_IMAGINARY),
    ((48, 20.5, 10, True), data.EXPECTED_HP48_LP20_5_QP10_SI1_REAL, data.EXPECTED_HP48_LP20_5_QP10_SI1_IMAGINARY),
    ((48, 20, 10.5, True), data.EXPECTED_HP48_LP20_QP10_5_SI1_REAL, data.EXPECTED_HP48_LP20_QP10_5_SI1_IMAGINARY),
    ((48, 20, 2, True), data.EXPECTED_HP48_LP20_QP2_SI1_REAL, data.EXPECTED_HP48_LP20_QP2_SI1_IMAGINARY),
    ((48, 20, 20, True), data.EXPECTED_HP48_LP20_QP20_SI1_REAL, data.EXPECTED_HP48_LP20_QP20_SI1_IMAGINARY),
    ((24, 6, 6, True), data.EXPECTED_HP24_LP6_QP6_SI1_REAL, data.EXPECTED_HP24_LP6_QP6_SI1_IMAGINARY),
    ((80, 20, 10, True), data.EXPECTED_HP80_LP20_QP10_SI1_REAL, data.EXPECTED_HP80_LP20_QP10_SI1_IMAGINARY),
    ((48, 2, 10, False), data.EXPECTED_HP48_LP2_QP10_SI0_REAL, data.EXPECTED_HP48_LP2_QP10_SI0_IMAGINARY),
    ((48, 252, 10, True), data.EXPECTED_HP48_LP252_QP10_SI1_REAL, data.EXPECTED_HP48_LP252_QP10_SI1_IMAGINARY),
)


class TestHilbertTransformerIndicator(unittest.TestCase):
    def assert_values(self, actual, expected, context=""):
        for value, reference in zip(actual, expected):
            if math.isnan(reference):
                self.assertTrue(math.isnan(value), context)
            else:
                self.assertAlmostEqual(value, reference, delta=1e-13, msg=context)

    def test_reference_fixtures(self):
        self.assertEqual(len(data.INPUT_CLOSE), 252)
        for parameters, real, imaginary in REFERENCE_CASES:
            with self.subTest(parameters=parameters):
                indicator = HilbertTransformerIndicator(HilbertTransformerIndicatorParams(*parameters))
                warmup = 4 if parameters[3] else 3
                self.assertEqual(indicator.warmup_bars, warmup)
                self.assertEqual(len(real), 252)
                self.assertEqual(len(imaginary), 252)
                for i, sample in enumerate(data.INPUT_CLOSE):
                    self.assertEqual(math.isnan(real[i]), i < warmup)
                    self.assertEqual(math.isnan(imaginary[i]), i < warmup)
                    self.assert_values(indicator.update(sample), (real[i], imaginary[i]), f"bar {i}")
                    self.assert_values((indicator.real, indicator.imaginary), (real[i], imaginary[i]))
                    self.assertEqual(indicator.is_primed(), i >= warmup)
                    self.assertEqual(indicator.samples_seen, i + 1)

    def test_reset_and_atomic_rejection(self):
        indicator = HilbertTransformerIndicator()
        control = HilbertTransformerIndicator()
        for _ in range(2):
            self.assertEqual(indicator.state, HilbertTransformerIndicatorState())
            self.assertEqual(indicator.samples_seen, 0)
            self.assertFalse(indicator.is_primed())
            self.assert_values(indicator.output, (math.nan, math.nan))
            self.assert_values(indicator.update(math.nan), (math.nan, math.nan))
            for sample in (*data.INPUT_CLOSE[:10], 7e307):
                self.assert_values(indicator.update(sample), control.update(sample))
            state, count, output = indicator.state, indicator.samples_seen, indicator.output
            self.assert_values(indicator.update(math.nan), (math.nan, math.nan))
            for sample in (math.inf, -math.inf, -7e307, True, "invalid"):
                with self.assertRaises(ValueError):
                    indicator.update(sample)
                self.assertEqual((indicator.state, indicator.samples_seen, indicator.output), (state, count, output))
            # The rejected sample also leaves the older lags untouched.
            self.assertEqual(indicator.update(0.0), control.update(0.0))
            indicator.reset()
            control.reset()

    def test_zero_input(self):
        for smoothed in (True, False):
            indicator = HilbertTransformerIndicator(HilbertTransformerIndicatorParams(smooth_imaginary=smoothed))
            for _ in range(indicator.warmup_bars):
                self.assert_values(indicator.update(0.0), (math.nan, math.nan))
            self.assertEqual(indicator.update(0.0), (0.0, 0.0))

    def test_invalid_parameters(self):
        for field, minimum in (("highpass_period", 5), ("smoothing_period", 2), ("quadrature_period", 2)):
            for value in (minimum - 0.1, math.nan, math.inf, 1e300, True):
                with self.subTest(field=field, value=value), self.assertRaises(ValueError):
                    HilbertTransformerIndicator(HilbertTransformerIndicatorParams(**{field: value}))
        with self.assertRaises(ValueError):
            HilbertTransformerIndicator(HilbertTransformerIndicatorParams(smooth_imaginary=1))
        with self.assertRaises(ValueError):
            HilbertTransformerIndicator(HilbertTransformerIndicatorParams(quadrature_period=1, smooth_imaginary=False))

    def test_entity_routing(self):
        time = datetime(2020, 1, 2, tzinfo=timezone.utc)
        constructors = (
            ({}, lambda i, s: Scalar(time, s), "update_scalar"),
            ({}, lambda i, s: Bar(time, data.INPUT_OPEN[i], data.INPUT_HIGH[i], data.INPUT_LOW[i], s, 100), "update_bar"),
            ({"bar_component": BarComponent.HIGH}, lambda i, s: Bar(time, s - 1, s, s - 2, s - 1, 100), "update_bar"),
            ({}, lambda i, s: Quote(time, s - 1, s + 1, 100, 100), "update_quote"),
            ({"quote_component": QuoteComponent.BID}, lambda i, s: Quote(time, s, s + 2, 100, 100), "update_quote"),
            ({}, lambda i, s: Trade(time, s, s + 1), "update_trade"),
            ({"trade_component": TradeComponent.VOLUME}, lambda i, s: Trade(time, s + 1, s), "update_trade"),
        )
        real, imaginary = REFERENCE_CASES[0][1:]
        for params, entity, method in constructors:
            indicator = HilbertTransformerIndicator(HilbertTransformerIndicatorParams(**params))
            update = getattr(indicator, method)
            for i, sample in enumerate(data.INPUT_CLOSE[:10]):
                output = update(entity(i, sample))
                self.assertEqual([value.time for value in output], [time, time])
                self.assert_values([value.value for value in output], (real[i], imaginary[i]))
                self.assertEqual(indicator.samples_seen, i + 1)

    def test_mnemonic_metadata_and_factory(self):
        for mask in range(8):
            params = HilbertTransformerIndicatorParams(
                bar_component=BarComponent.HIGH if mask & 1 else None,
                quote_component=QuoteComponent.BID if mask & 2 else None,
                trade_component=TradeComponent.VOLUME if mask & 4 else None,
            )
            suffix = "".join(label for i, label in enumerate((", h", ", b", ", v")) if mask & (1 << i))
            self.assertEqual(hilbert_transformer_indicator_mnemonic(params), f"hti(48, 20, 10, true{suffix})")

        identifier = Identifier.HILBERT_TRANSFORMER_INDICATOR
        indicator = create_indicator(identifier)
        metadata = indicator.metadata()
        self.assertEqual(metadata.identifier, identifier)
        self.assertEqual(metadata.mnemonic, "hti(48, 20, 10, true)")
        self.assertIn("(HTI)", metadata.description)
        self.assertEqual([item.kind for item in metadata.outputs], list(HilbertTransformerIndicatorOutput))
        self.assertEqual([item.shape for item in metadata.outputs], [Shape.SCALAR] * 2)
        self.assertEqual([item.mnemonic for item in metadata.outputs],
                         ["hti-real(48, 20, 10, true)", "hti-imaginary(48, 20, 10, true)"])
        descriptor = descriptor_of(identifier)
        self.assertEqual([item.role for item in descriptor.outputs], [Role.BOUNDED_OSCILLATOR, Role.OSCILLATOR])
        self.assertEqual([item.pane for item in descriptor.outputs], [Pane.OWN, Pane.OWN])

        raw = create_indicator(identifier, {"smoothingPeriod": 20.5, "smoothImaginary": False, "barComponent": BarComponent.HIGH})
        self.assertEqual(raw.metadata().mnemonic, "hti(48, 20.5, 10, false, h)")
        self.assertEqual(raw.warmup_bars, 3)
        for invalid in ({"smoothImaginary": 0}, {"smoothImaginary": "false"}, {"highpassPeriod": None}, {"extra": 5}):
            with self.assertRaises(ValueError):
                create_indicator(identifier, invalid)
