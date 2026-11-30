"""Tests for Ehlers' Elegant Oscillator indicator."""

from __future__ import annotations

import datetime
import math
import unittest

from py.entities.bar import Bar
from py.entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
from py.entities.quote import Quote
from py.entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
from py.entities.scalar import Scalar
from py.entities.trade import Trade
from py.entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
from py.indicators.core.adaptivity import Adaptivity
from py.indicators.core.descriptors import descriptor_of
from py.indicators.core.identifier import Identifier
from py.indicators.core.input_requirement import InputRequirement
from py.indicators.core.outputs.shape import Shape
from py.indicators.core.pane import Pane
from py.indicators.core.role import Role
from py.indicators.core.volume_usage import VolumeUsage
from py.indicators.factory.factory import create_indicator
from py.indicators.john_ehlers.elegant_oscillator import test_testdata as data
from py.indicators.john_ehlers.elegant_oscillator.elegant_oscillator import (
    ElegantOscillator,
)
from py.indicators.john_ehlers.elegant_oscillator.output import (
    ElegantOscillatorOutput,
)
from py.indicators.john_ehlers.elegant_oscillator.params import (
    ElegantOscillatorParams,
    default_params,
    elegant_oscillator_mnemonic,
    format_number,
)

FIXTURE_TOLERANCE = 5e-13
EXACT_TOLERANCE = 1e-13

REFERENCE_CASES: tuple[tuple[str, float, list[float]], ...] = (
    ("BE1", 1.0, data.EXPECTED_BE1),
    ("BE2", 2.0, data.EXPECTED_BE2),
    ("BE3", 3.0, data.EXPECTED_BE3),
    ("BE5", 5.0, data.EXPECTED_BE5),
    ("BE8", 8.0, data.EXPECTED_BE8),
    ("BE10", 10.0, data.EXPECTED_BE10),
    ("BE15", 15.0, data.EXPECTED_BE15),
    ("BE20", 20.0, data.EXPECTED_BE20),
    ("BE20_5", 20.5, data.EXPECTED_BE20_5),
    ("BE30", 30.0, data.EXPECTED_BE30),
    ("BE50", 50.0, data.EXPECTED_BE50),
    ("BE252", 252.0, data.EXPECTED_BE252),
)


class TestElegantOscillator(unittest.TestCase):
    def _assert_close_or_nan(
        self, actual: float, expected: float, delta: float, label: str = ""
    ) -> None:
        if math.isnan(expected):
            self.assertTrue(math.isnan(actual), f"{label}: expected NaN, got {actual}")
            return
        self.assertFalse(
            math.isnan(actual), f"{label}: expected {expected}, got NaN"
        )
        self.assertAlmostEqual(actual, expected, delta=delta, msg=label)

    def test_reference_fixtures_all_12_band_edges(self) -> None:
        self.assertEqual(len(data.INPUT_CLOSE), 252)
        for case_name, band_edge_value, expected_series in REFERENCE_CASES:
            with self.subTest(case=case_name):
                self.assertEqual(len(expected_series), 252)
                indicator = ElegantOscillator(
                    ElegantOscillatorParams(band_edge=band_edge_value)
                )
                self.assertEqual(indicator.warmup_bars, 51)
                self.assertFalse(indicator.is_primed())
                self.assertTrue(math.isnan(indicator.value))
                self.assertTrue(math.isnan(indicator.output))

                for bar_index, price in enumerate(data.INPUT_CLOSE):
                    actual = indicator.update(price)
                    self.assertEqual(indicator.samples_seen, bar_index + 1)
                    if bar_index < 51:
                        self.assertFalse(indicator.is_primed())
                        self.assertTrue(math.isnan(actual))
                        self.assertTrue(math.isnan(indicator.value))
                    else:
                        self.assertTrue(indicator.is_primed())
                        self.assertTrue(math.isfinite(actual))
                    self._assert_close_or_nan(
                        actual,
                        expected_series[bar_index],
                        FIXTURE_TOLERANCE,
                        f"{case_name} bar {bar_index}",
                    )
                    self._assert_close_or_nan(
                        indicator.value,
                        expected_series[bar_index],
                        FIXTURE_TOLERANCE,
                        f"{case_name} value {bar_index}",
                    )
                self.assertEqual(indicator.samples_seen, 252)

        self.assertLess(min(data.EXPECTED_BE2[51:]), -1.0)
        self.assertGreater(max(data.EXPECTED_BE5[51:]), 1.0)

    def test_mnemonics_metadata_and_descriptor(self) -> None:
        self.assertEqual(format_number(-0.0), "0")
        self.assertEqual(elegant_oscillator_mnemonic(), "elosc(20)")
        self.assertEqual(
            elegant_oscillator_mnemonic(default_params()), "elosc(20)"
        )
        self.assertEqual(
            elegant_oscillator_mnemonic(
                ElegantOscillatorParams(
                    band_edge=20.0,
                    bar_component=DEFAULT_BAR_COMPONENT,
                    quote_component=DEFAULT_QUOTE_COMPONENT,
                    trade_component=DEFAULT_TRADE_COMPONENT,
                )
            ),
            "elosc(20)",
        )
        self.assertEqual(
            elegant_oscillator_mnemonic(
                ElegantOscillatorParams(band_edge=20.5)
            ),
            "elosc(20.5)",
        )
        self.assertEqual(
            elegant_oscillator_mnemonic(
                ElegantOscillatorParams(
                    band_edge=30.0, bar_component=BarComponent.MEDIAN
                )
            ),
            "elosc(30, hl/2)",
        )
        self.assertEqual(
            elegant_oscillator_mnemonic(
                ElegantOscillatorParams(
                    band_edge=30.0, quote_component=QuoteComponent.BID
                )
            ),
            "elosc(30, b)",
        )
        self.assertEqual(
            elegant_oscillator_mnemonic(
                ElegantOscillatorParams(
                    band_edge=30.0, trade_component=TradeComponent.VOLUME
                )
            ),
            "elosc(30, v)",
        )
        self.assertEqual(
            elegant_oscillator_mnemonic(
                ElegantOscillatorParams(
                    band_edge=30.0,
                    bar_component=BarComponent.TYPICAL,
                    quote_component=QuoteComponent.ASK,
                )
            ),
            "elosc(30, hlc/3, a)",
        )
        self.assertEqual(
            elegant_oscillator_mnemonic(
                ElegantOscillatorParams(
                    band_edge=30.0,
                    bar_component=BarComponent.OPEN,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "elosc(30, o, v)",
        )
        self.assertEqual(
            elegant_oscillator_mnemonic(
                ElegantOscillatorParams(
                    band_edge=30.0,
                    quote_component=QuoteComponent.ASK,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "elosc(30, a, v)",
        )
        self.assertEqual(
            elegant_oscillator_mnemonic(
                ElegantOscillatorParams(
                    band_edge=30.0,
                    bar_component=BarComponent.AVERAGE,
                    quote_component=QuoteComponent.ASK,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "elosc(30, ohlc/4, a, v)",
        )

        indicator = ElegantOscillator.create_default()
        self.assertEqual(indicator.band_edge, 20.0)
        meta = indicator.metadata()
        self.assertEqual(meta.identifier, Identifier.ELEGANT_OSCILLATOR)
        self.assertEqual(meta.mnemonic, "elosc(20)")
        self.assertEqual(meta.description, "Elegant Oscillator elosc(20)")
        self.assertEqual(len(meta.outputs), 1)
        self.assertEqual(meta.outputs[0].kind, ElegantOscillatorOutput.VALUE)
        self.assertEqual(meta.outputs[0].shape, Shape.SCALAR)
        self.assertEqual(meta.outputs[0].mnemonic, "elosc(20)")
        self.assertEqual(
            meta.outputs[0].description, "Elegant Oscillator elosc(20)"
        )

        descriptor = descriptor_of(Identifier.ELEGANT_OSCILLATOR)
        self.assertIsNotNone(descriptor)
        assert descriptor is not None
        self.assertEqual(descriptor.family, "John Ehlers")
        self.assertEqual(descriptor.adaptivity, Adaptivity.STATIC)
        self.assertEqual(descriptor.input_requirement, InputRequirement.SCALAR_INPUT)
        self.assertEqual(descriptor.volume_usage, VolumeUsage.NO_VOLUME)
        self.assertEqual(len(descriptor.outputs), 1)
        self.assertEqual(descriptor.outputs[0].role, Role.OSCILLATOR)
        self.assertEqual(descriptor.outputs[0].pane, Pane.OWN)
        self.assertEqual(descriptor.outputs[0].shape, Shape.SCALAR)

    def test_entity_adapters_match_scalar_stream(self) -> None:
        via_bar = ElegantOscillator(
            ElegantOscillatorParams(
                band_edge=20.0, bar_component=BarComponent.OPEN
            )
        )
        via_scalar = ElegantOscillator.create_default()
        via_quote = ElegantOscillator(
            ElegantOscillatorParams(
                band_edge=20.0, quote_component=QuoteComponent.MID
            )
        )
        via_trade = ElegantOscillator(
            ElegantOscillatorParams(
                band_edge=20.0, trade_component=TradeComponent.PRICE
            )
        )

        base_time = datetime.datetime(2026, 1, 1, tzinfo=datetime.timezone.utc)
        for bar_index in range(80):
            stamp = base_time + datetime.timedelta(days=bar_index)
            open_price = data.INPUT_OPEN[bar_index]
            bar_entity = Bar(
                time=stamp,
                open=open_price,
                high=data.INPUT_HIGH[bar_index],
                low=data.INPUT_LOW[bar_index],
                close=data.INPUT_CLOSE[bar_index],
                volume=1000.0,
            )
            quote_entity = Quote(
                time=stamp,
                bid_price=open_price - 0.25,
                ask_price=open_price + 0.25,
                bid_size=10.0,
                ask_size=10.0,
            )
            trade_entity = Trade(time=stamp, price=open_price, volume=5.0)
            scalar_entity = Scalar(time=stamp, value=open_price)

            bar_outputs = via_bar.update_bar(bar_entity)
            quote_outputs = via_quote.update_quote(quote_entity)
            trade_outputs = via_trade.update_trade(trade_entity)
            scalar_outputs = via_scalar.update_scalar(scalar_entity)

            self.assertEqual(len(bar_outputs), 1)
            self.assertEqual(len(quote_outputs), 1)
            self.assertEqual(len(trade_outputs), 1)
            self.assertEqual(len(scalar_outputs), 1)
            self.assertIsInstance(bar_outputs[0], Scalar)
            self.assertIsInstance(quote_outputs[0], Scalar)
            self.assertIsInstance(trade_outputs[0], Scalar)
            self.assertIsInstance(scalar_outputs[0], Scalar)
            assert isinstance(bar_outputs[0], Scalar)
            assert isinstance(quote_outputs[0], Scalar)
            assert isinstance(trade_outputs[0], Scalar)
            assert isinstance(scalar_outputs[0], Scalar)
            self.assertEqual(bar_outputs[0].time, stamp)
            self.assertEqual(quote_outputs[0].time, stamp)
            self.assertEqual(trade_outputs[0].time, stamp)
            self.assertEqual(scalar_outputs[0].time, stamp)
            self._assert_close_or_nan(
                bar_outputs[0].value, scalar_outputs[0].value, EXACT_TOLERANCE
            )
            self._assert_close_or_nan(
                quote_outputs[0].value, scalar_outputs[0].value, EXACT_TOLERANCE
            )
            self._assert_close_or_nan(
                trade_outputs[0].value, scalar_outputs[0].value, EXACT_TOLERANCE
            )

    def test_warmup_invariants_flat_window_and_symmetries(self) -> None:
        indicator = ElegantOscillator.create_default()
        angle = math.sqrt(2.0) * math.pi / 20.0
        a1 = math.exp(-angle)
        c2 = 2.0 * a1 * math.cos(angle)
        c3 = -a1 * a1
        c1 = 1.0 - c2 - c3

        for bar_index, price in enumerate(data.INPUT_CLOSE):
            published = indicator.update(price)
            current_state = indicator.state
            self.assertEqual(
                current_state.rms_count, min(50, max(0, bar_index - 1))
            )
            if bar_index < 2:
                self.assertTrue(math.isnan(current_state.derivative))
            else:
                self._assert_close_or_nan(
                    current_state.derivative,
                    data.INPUT_CLOSE[bar_index] - data.INPUT_CLOSE[bar_index - 2],
                    EXACT_TOLERANCE,
                )
            if bar_index < 51:
                self.assertTrue(math.isnan(published))
                self.assertTrue(math.isnan(current_state.rms))
                self.assertEqual(current_state.normalized_derivative, 0.0)
                self.assertEqual(current_state.inverse_fisher, 0.0)
                self.assertEqual(current_state.super_smoother, 0.0)
            else:
                if bar_index == 51:
                    self._assert_close_or_nan(
                        published,
                        c1 * current_state.inverse_fisher / 2.0,
                        EXACT_TOLERANCE,
                    )
                self.assertLessEqual(
                    abs(current_state.normalized_derivative),
                    math.sqrt(50.0) + 1e-14,
                )
                self.assertAlmostEqual(
                    current_state.inverse_fisher,
                    math.tanh(current_state.normalized_derivative),
                    places=14,
                )
                self.assertLessEqual(abs(current_state.inverse_fisher), 1.0)

        flat_indicator = ElegantOscillator.create_default()
        for bar_index in range(120):
            flat_out = flat_indicator.update(100.0)
            if bar_index < 51:
                self.assertTrue(math.isnan(flat_out))
            else:
                self.assertEqual(flat_out, 0.0)

        for _ in range(52):
            indicator.update(data.INPUT_CLOSE[-1])
        self.assertEqual(indicator.state.rms, 0.0)
        self.assertEqual(indicator.state.normalized_derivative, 0.0)
        self.assertEqual(indicator.state.inverse_fisher, 0.0)
        prior_ss1 = indicator.state.ss1
        prior_ss2 = indicator.state.ss2
        decayed = indicator.update(data.INPUT_CLOSE[-1])
        self._assert_close_or_nan(
            decayed, c2 * prior_ss1 + c3 * prior_ss2, EXACT_TOLERANCE
        )

        base_ind = ElegantOscillator.create_default()
        shifted_ind = ElegantOscillator.create_default()
        scaled_ind = ElegantOscillator.create_default()
        negated_ind = ElegantOscillator.create_default()
        for price in data.INPUT_CLOSE:
            base_out = base_ind.update(price)
            shifted_out = shifted_ind.update(price + 128.0)
            scaled_out = scaled_ind.update(8.0 * price)
            negated_out = negated_ind.update(-price)
            self._assert_close_or_nan(shifted_out, base_out, 1e-11)
            self._assert_close_or_nan(scaled_out, base_out, 1e-11)
            self._assert_close_or_nan(negated_out, -base_out, EXACT_TOLERANCE)

    def test_nan_invalid_overflow_reset_and_factory(self) -> None:
        subject = ElegantOscillator.create_default()
        clean = ElegantOscillator.create_default()
        for bar_index, price in enumerate(data.INPUT_CLOSE[:80]):
            if bar_index in (0, 2, 51, 60):
                before_state = subject.state
                before_value = subject.value
                nan_out = subject.update(math.nan)
                self.assertTrue(math.isnan(nan_out))
                self.assertEqual(subject.state, before_state)
                if math.isnan(before_value):
                    self.assertTrue(math.isnan(subject.value))
                else:
                    self.assertEqual(subject.value, before_value)
            self._assert_close_or_nan(
                subject.update(price), clean.update(price), EXACT_TOLERANCE
            )

        snapshot = subject.state
        for invalid_sample in (math.inf, -math.inf, True, "100"):
            with self.assertRaises(ValueError):
                subject.update(invalid_sample)
            self.assertEqual(subject.state, snapshot)

        diff_overflow = ElegantOscillator.create_default()
        diff_overflow.update(1e308)
        diff_overflow.update(0.0)
        diff_before = diff_overflow.state
        with self.assertRaises(ValueError):
            diff_overflow.update(-1e308)
        self.assertEqual(diff_overflow.state, diff_before)

        square_overflow = ElegantOscillator.create_default()
        square_overflow.update(1e200)
        square_overflow.update(0.0)
        square_before = square_overflow.state
        with self.assertRaises(ValueError):
            square_overflow.update(0.0)
        self.assertEqual(square_overflow.state, square_before)

        subject.reset()
        fresh = ElegantOscillator.create_default()
        self.assertEqual(subject.state, fresh.state)
        self.assertFalse(subject.is_primed())
        self.assertTrue(math.isnan(subject.value))
        for price in data.INPUT_CLOSE[:60]:
            self._assert_close_or_nan(
                subject.update(price), fresh.update(price), EXACT_TOLERANCE
            )

        for bad_params in (
            ElegantOscillatorParams(band_edge=0.0),
            ElegantOscillatorParams(band_edge=0.999999),
            ElegantOscillatorParams(band_edge=-10.0),
            ElegantOscillatorParams(band_edge=math.nan),
            ElegantOscillatorParams(band_edge=math.inf),
            ElegantOscillatorParams(band_edge=-math.inf),
            ElegantOscillatorParams(band_edge=True),
            ElegantOscillatorParams(band_edge=False),
        ):
            with self.subTest(bad_params=bad_params), self.assertRaises(ValueError):
                ElegantOscillator(bad_params)

        default_ind = create_indicator(Identifier.ELEGANT_OSCILLATOR)
        self.assertEqual(default_ind.metadata().mnemonic, "elosc(20)")
        custom_ind = create_indicator(
            Identifier.ELEGANT_OSCILLATOR,
            {"bandEdge": 20.5, "barComponent": int(BarComponent.MEDIAN)},
        )
        self.assertEqual(custom_ind.metadata().mnemonic, "elosc(20.5, hl/2)")
        for bad_dict in (
            {"unknownKey": 1},
            {"bandEdge": None},
            {"bandEdge": True},
            {"bandEdge": 0.5},
            {"bandEdge": "20"},
            {"bandEdge": 20, "band_edge": 30},
        ):
            with self.subTest(bad_dict=bad_dict), self.assertRaises(ValueError):
                create_indicator(Identifier.ELEGANT_OSCILLATOR, bad_dict)


if __name__ == "__main__":
    unittest.main()
