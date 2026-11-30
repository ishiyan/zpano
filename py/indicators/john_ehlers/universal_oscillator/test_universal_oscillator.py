"""Tests for Ehlers' Universal Oscillator indicator."""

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
from py.indicators.john_ehlers.universal_oscillator import test_testdata as data
from py.indicators.john_ehlers.universal_oscillator.output import (
    UniversalOscillatorOutput,
)
from py.indicators.john_ehlers.universal_oscillator.params import (
    UniversalOscillatorParams,
    default_params,
    format_number,
    universal_oscillator_mnemonic,
)
from py.indicators.john_ehlers.universal_oscillator.universal_oscillator import (
    UniversalOscillator,
)

FIXTURE_TOLERANCE = 5e-13
EXACT_TOLERANCE = 1e-13

REFERENCE_CASES: tuple[tuple[str, float, list[float]], ...] = (
    ("BE2", 2.0, data.EXPECTED_BE2),
    ("BE4", 4.0, data.EXPECTED_BE4),
    ("BE5", 5.0, data.EXPECTED_BE5),
    ("BE10", 10.0, data.EXPECTED_BE10),
    ("BE20", 20.0, data.EXPECTED_BE20),
    ("BE20_5", 20.5, data.EXPECTED_BE20_5),
    ("BE30", 30.0, data.EXPECTED_BE30),
    ("BE50", 50.0, data.EXPECTED_BE50),
    ("BE100", 100.0, data.EXPECTED_BE100),
    ("BE150", 150.0, data.EXPECTED_BE150),
    ("BE200", 200.0, data.EXPECTED_BE200),
    ("BE252", 252.0, data.EXPECTED_BE252),
)


class TestUniversalOscillator(unittest.TestCase):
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
                indicator = UniversalOscillator(
                    UniversalOscillatorParams(band_edge=band_edge_value)
                )
                self.assertEqual(indicator.warmup_bars, 3)
                self.assertFalse(indicator.is_primed())
                self.assertTrue(math.isnan(indicator.value))
                self.assertTrue(math.isnan(indicator.output))

                for bar_index, price in enumerate(data.INPUT_CLOSE):
                    actual = indicator.update(price)
                    self.assertEqual(indicator.samples_seen, bar_index + 1)
                    if bar_index < 3:
                        self.assertFalse(indicator.is_primed())
                        self.assertTrue(math.isnan(actual))
                        self.assertTrue(math.isnan(indicator.value))
                    else:
                        self.assertTrue(indicator.is_primed())
                        self.assertGreaterEqual(actual, -1.0)
                        self.assertLessEqual(actual, 1.0)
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

    def test_mnemonics_metadata_and_descriptor(self) -> None:
        self.assertEqual(format_number(-0.0), "0")
        self.assertEqual(universal_oscillator_mnemonic(), "unosc(20)")
        self.assertEqual(
            universal_oscillator_mnemonic(default_params()), "unosc(20)"
        )
        self.assertEqual(
            universal_oscillator_mnemonic(
                UniversalOscillatorParams(
                    band_edge=20.0,
                    bar_component=DEFAULT_BAR_COMPONENT,
                    quote_component=DEFAULT_QUOTE_COMPONENT,
                    trade_component=DEFAULT_TRADE_COMPONENT,
                )
            ),
            "unosc(20)",
        )
        self.assertEqual(
            universal_oscillator_mnemonic(
                UniversalOscillatorParams(band_edge=20.5)
            ),
            "unosc(20.5)",
        )
        self.assertEqual(
            universal_oscillator_mnemonic(
                UniversalOscillatorParams(
                    band_edge=30.0, bar_component=BarComponent.MEDIAN
                )
            ),
            "unosc(30, hl/2)",
        )
        self.assertEqual(
            universal_oscillator_mnemonic(
                UniversalOscillatorParams(
                    band_edge=30.0, quote_component=QuoteComponent.BID
                )
            ),
            "unosc(30, b)",
        )
        self.assertEqual(
            universal_oscillator_mnemonic(
                UniversalOscillatorParams(
                    band_edge=30.0, trade_component=TradeComponent.VOLUME
                )
            ),
            "unosc(30, v)",
        )
        self.assertEqual(
            universal_oscillator_mnemonic(
                UniversalOscillatorParams(
                    band_edge=30.0,
                    bar_component=BarComponent.TYPICAL,
                    quote_component=QuoteComponent.ASK,
                )
            ),
            "unosc(30, hlc/3, a)",
        )
        self.assertEqual(
            universal_oscillator_mnemonic(
                UniversalOscillatorParams(
                    band_edge=30.0,
                    bar_component=BarComponent.OPEN,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "unosc(30, o, v)",
        )
        self.assertEqual(
            universal_oscillator_mnemonic(
                UniversalOscillatorParams(
                    band_edge=30.0,
                    quote_component=QuoteComponent.ASK,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "unosc(30, a, v)",
        )
        self.assertEqual(
            universal_oscillator_mnemonic(
                UniversalOscillatorParams(
                    band_edge=30.0,
                    bar_component=BarComponent.AVERAGE,
                    quote_component=QuoteComponent.ASK,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "unosc(30, ohlc/4, a, v)",
        )

        indicator = UniversalOscillator.create_default()
        self.assertEqual(indicator.band_edge, 20.0)
        meta = indicator.metadata()
        self.assertEqual(meta.identifier, Identifier.UNIVERSAL_OSCILLATOR)
        self.assertEqual(meta.mnemonic, "unosc(20)")
        self.assertEqual(meta.description, "Universal Oscillator unosc(20)")
        self.assertEqual(len(meta.outputs), 1)
        self.assertEqual(meta.outputs[0].kind, UniversalOscillatorOutput.VALUE)
        self.assertEqual(meta.outputs[0].shape, Shape.SCALAR)
        self.assertEqual(meta.outputs[0].mnemonic, "unosc(20)")
        self.assertEqual(
            meta.outputs[0].description, "Universal Oscillator unosc(20)"
        )

        descriptor = descriptor_of(Identifier.UNIVERSAL_OSCILLATOR)
        self.assertIsNotNone(descriptor)
        assert descriptor is not None
        self.assertEqual(descriptor.family, "John Ehlers")
        self.assertEqual(descriptor.adaptivity, Adaptivity.STATIC)
        self.assertEqual(descriptor.input_requirement, InputRequirement.SCALAR_INPUT)
        self.assertEqual(descriptor.volume_usage, VolumeUsage.NO_VOLUME)
        self.assertEqual(len(descriptor.outputs), 1)
        self.assertEqual(descriptor.outputs[0].role, Role.BOUNDED_OSCILLATOR)
        self.assertEqual(descriptor.outputs[0].pane, Pane.OWN)
        self.assertEqual(descriptor.outputs[0].shape, Shape.SCALAR)

    def test_entity_adapters_match_scalar_stream(self) -> None:
        via_bar = UniversalOscillator(
            UniversalOscillatorParams(
                band_edge=20.0, bar_component=BarComponent.OPEN
            )
        )
        via_scalar = UniversalOscillator.create_default()
        via_quote = UniversalOscillator(
            UniversalOscillatorParams(
                band_edge=20.0, quote_component=QuoteComponent.MID
            )
        )
        via_trade = UniversalOscillator(
            UniversalOscillatorParams(
                band_edge=20.0, trade_component=TradeComponent.PRICE
            )
        )

        base_time = datetime.datetime(2026, 1, 1, tzinfo=datetime.timezone.utc)
        for bar_index in range(40):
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

            expected = via_scalar.update(open_price)
            bar_out = via_bar.update_bar(bar_entity)
            quote_out = via_quote.update_quote(quote_entity)
            trade_out = via_trade.update_trade(trade_entity)

            self.assertEqual(len(bar_out), 1)
            self.assertIsInstance(bar_out[0], Scalar)
            assert isinstance(bar_out[0], Scalar)
            assert isinstance(quote_out[0], Scalar)
            assert isinstance(trade_out[0], Scalar)
            self.assertEqual(bar_out[0].time, stamp)
            self._assert_close_or_nan(bar_out[0].value, expected, EXACT_TOLERANCE)
            self._assert_close_or_nan(quote_out[0].value, expected, EXACT_TOLERANCE)
            self._assert_close_or_nan(trade_out[0].value, expected, EXACT_TOLERANCE)

            direct_scalar = UniversalOscillator.create_default()
            for step in range(bar_index):
                direct_scalar.update(data.INPUT_OPEN[step])
            scalar_out = direct_scalar.update_scalar(scalar_entity)
            assert isinstance(scalar_out[0], Scalar)
            self._assert_close_or_nan(
                scalar_out[0].value, expected, EXACT_TOLERANCE
            )

    def test_startup_invariants_and_synthetic_signals(self) -> None:
        indicator = UniversalOscillator.create_default()
        for bar_index, price in enumerate(data.INPUT_CLOSE[:3]):
            self.assertTrue(math.isnan(indicator.update(price)))
            self.assertEqual(indicator.state.filt1, 0.0)
            self.assertAlmostEqual(
                indicator.state.peak,
                1e-7 * (0.991**bar_index),
                delta=1e-22,
            )
            self.assertFalse(indicator.is_primed())

        expected_white_bar_three = (
            data.INPUT_CLOSE[2] - data.INPUT_CLOSE[0]
        ) / 2.0
        self.assertAlmostEqual(
            indicator.state.white1, expected_white_bar_three, delta=EXACT_TOLERANCE
        )
        bar_four = indicator.update(data.INPUT_CLOSE[3])
        self.assertTrue(indicator.is_primed())
        self.assertTrue(math.isfinite(bar_four))

        for _, band_edge_value, _ in REFERENCE_CASES:
            constant_ind = UniversalOscillator(
                UniversalOscillatorParams(band_edge=band_edge_value)
            )
            for step in range(60):
                out = constant_ind.update(100.0)
                if step < 3:
                    self.assertTrue(math.isnan(out))
                else:
                    self.assertEqual(out, 0.0)

        base_ind = UniversalOscillator.create_default()
        shifted_ind = UniversalOscillator.create_default()
        negated_ind = UniversalOscillator.create_default()
        for price in data.INPUT_CLOSE:
            base_out = base_ind.update(price)
            shifted_out = shifted_ind.update(price + 500.0)
            negated_out = negated_ind.update(-price)
            self._assert_close_or_nan(shifted_out, base_out, 1e-11)
            self._assert_close_or_nan(negated_out, -base_out, EXACT_TOLERANCE)

    def test_nan_invalid_overflow_reset_and_factory(self) -> None:
        subject = UniversalOscillator.create_default()
        clean = UniversalOscillator.create_default()
        for bar_index, price in enumerate(data.INPUT_CLOSE[:40]):
            if bar_index in (0, 2, 12):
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
                subject.update(invalid_sample)  # type: ignore[arg-type]
            self.assertEqual(subject.state, snapshot)

        diff_overflow = UniversalOscillator.create_default()
        diff_overflow.update(1e308)
        diff_overflow.update(0.0)
        diff_before = diff_overflow.state
        with self.assertRaises(ValueError):
            diff_overflow.update(-1e308)
        self.assertEqual(diff_overflow.state, diff_before)

        subject.reset()
        fresh = UniversalOscillator.create_default()
        self.assertEqual(subject.state, fresh.state)
        self.assertFalse(subject.is_primed())
        self.assertTrue(math.isnan(subject.value))
        for price in data.INPUT_CLOSE[:25]:
            self._assert_close_or_nan(
                subject.update(price), fresh.update(price), EXACT_TOLERANCE
            )

        for bad_params in (
            UniversalOscillatorParams(band_edge=0.0),
            UniversalOscillatorParams(band_edge=1.0),
            UniversalOscillatorParams(band_edge=1.999999),
            UniversalOscillatorParams(band_edge=-10.0),
            UniversalOscillatorParams(band_edge=math.nan),
            UniversalOscillatorParams(band_edge=math.inf),
            UniversalOscillatorParams(band_edge=-math.inf),
            UniversalOscillatorParams(band_edge=True),  # type: ignore[arg-type]
            UniversalOscillatorParams(band_edge=False),  # type: ignore[arg-type]
        ):
            with self.subTest(bad_params=bad_params), self.assertRaises(ValueError):
                UniversalOscillator(bad_params)

        default_ind = create_indicator(Identifier.UNIVERSAL_OSCILLATOR)
        self.assertEqual(default_ind.metadata().mnemonic, "unosc(20)")
        custom_ind = create_indicator(
            Identifier.UNIVERSAL_OSCILLATOR,
            {"bandEdge": 20.5, "barComponent": int(BarComponent.MEDIAN)},
        )
        self.assertEqual(custom_ind.metadata().mnemonic, "unosc(20.5, hl/2)")
        for bad_dict in (
            {"unknownKey": 1},
            {"bandEdge": None},
            {"bandEdge": True},
            {"bandEdge": 1.5},
            {"bandEdge": "20"},
            {"bandEdge": 20, "band_edge": 30},
        ):
            with self.subTest(bad_dict=bad_dict), self.assertRaises(ValueError):
                create_indicator(Identifier.UNIVERSAL_OSCILLATOR, bad_dict)


if __name__ == "__main__":
    unittest.main()
