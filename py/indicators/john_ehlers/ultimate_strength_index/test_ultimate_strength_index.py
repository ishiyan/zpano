"""Tests for Ehlers' Ultimate Strength Index indicator."""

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
from py.indicators.john_ehlers.ultimate_strength_index import test_testdata as data
from py.indicators.john_ehlers.ultimate_strength_index.output import (
    UltimateStrengthIndexOutput,
)
from py.indicators.john_ehlers.ultimate_strength_index.params import (
    UltimateStrengthIndexParams,
    default_params,
    format_number,
    ultimate_strength_index_mnemonic,
)
from py.indicators.john_ehlers.ultimate_strength_index.ultimate_strength_index import (
    UltimateStrengthIndex,
)

FIXTURE_TOLERANCE = 5e-13
EXACT_TOLERANCE = 1e-13

REFERENCE_CASES: tuple[tuple[str, float, list[float]], ...] = (
    ("L1", 1.0, data.EXPECTED_L1),
    ("L2", 2.0, data.EXPECTED_L2),
    ("L3", 3.0, data.EXPECTED_L3),
    ("L4", 4.0, data.EXPECTED_L4),
    ("L8", 8.0, data.EXPECTED_L8),
    ("L14", 14.0, data.EXPECTED_L14),
    ("L20", 20.0, data.EXPECTED_L20),
    ("L28", 28.0, data.EXPECTED_L28),
    ("L28_5", 28.5, data.EXPECTED_L28_5),
    ("L56", 56.0, data.EXPECTED_L56),
    ("L112", 112.0, data.EXPECTED_L112),
    ("L252", 252.0, data.EXPECTED_L252),
)


class TestUltimateStrengthIndex(unittest.TestCase):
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

    def test_reference_fixtures_all_12_lengths(self) -> None:
        self.assertEqual(len(data.INPUT_CLOSE), 252)
        expected_bar_two = (3.315 - 0.440) / (3.315 + 0.440)
        for case_name, length_value, expected_series in REFERENCE_CASES:
            with self.subTest(case=case_name):
                self.assertEqual(len(expected_series), 252)
                indicator = UltimateStrengthIndex(
                    UltimateStrengthIndexParams(length=length_value)
                )
                self.assertEqual(indicator.warmup_bars, 0)
                self.assertFalse(indicator.is_primed())
                self.assertTrue(math.isnan(indicator.value))
                self.assertTrue(math.isnan(indicator.output))

                for index, price in enumerate(data.INPUT_CLOSE):
                    actual = indicator.update(price)
                    self.assertTrue(indicator.is_primed())
                    self.assertEqual(indicator.samples_seen, index + 1)
                    self.assertGreaterEqual(actual, -1.0)
                    self.assertLessEqual(actual, 1.0)
                    if index in (0, 1):
                        self.assertEqual(actual, 0.0)
                    elif index == 2:
                        self._assert_close_or_nan(
                            actual, expected_bar_two, EXACT_TOLERANCE, f"{case_name} bar 2"
                        )
                    self._assert_close_or_nan(
                        actual,
                        expected_series[index],
                        FIXTURE_TOLERANCE,
                        f"{case_name} bar {index}",
                    )
                    self._assert_close_or_nan(
                        indicator.value,
                        expected_series[index],
                        FIXTURE_TOLERANCE,
                        f"{case_name} value {index}",
                    )
                self.assertEqual(indicator.samples_seen, 252)

    def test_mnemonics_metadata_and_descriptor(self) -> None:
        self.assertEqual(format_number(-0.0), "0")
        self.assertEqual(ultimate_strength_index_mnemonic(), "ulsi(14)")
        self.assertEqual(
            ultimate_strength_index_mnemonic(default_params()), "ulsi(14)"
        )
        self.assertEqual(
            ultimate_strength_index_mnemonic(
                UltimateStrengthIndexParams(
                    length=14.0,
                    bar_component=DEFAULT_BAR_COMPONENT,
                    quote_component=DEFAULT_QUOTE_COMPONENT,
                    trade_component=DEFAULT_TRADE_COMPONENT,
                )
            ),
            "ulsi(14)",
        )
        self.assertEqual(
            ultimate_strength_index_mnemonic(UltimateStrengthIndexParams(length=28.5)),
            "ulsi(28.5)",
        )
        self.assertEqual(
            ultimate_strength_index_mnemonic(
                UltimateStrengthIndexParams(
                    length=28.0, bar_component=BarComponent.MEDIAN
                )
            ),
            "ulsi(28, hl/2)",
        )
        self.assertEqual(
            ultimate_strength_index_mnemonic(
                UltimateStrengthIndexParams(
                    length=28.0, quote_component=QuoteComponent.BID
                )
            ),
            "ulsi(28, b)",
        )
        self.assertEqual(
            ultimate_strength_index_mnemonic(
                UltimateStrengthIndexParams(
                    length=28.0, trade_component=TradeComponent.VOLUME
                )
            ),
            "ulsi(28, v)",
        )
        self.assertEqual(
            ultimate_strength_index_mnemonic(
                UltimateStrengthIndexParams(
                    length=28.5,
                    bar_component=BarComponent.TYPICAL,
                    quote_component=QuoteComponent.WEIGHTED,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "ulsi(28.5, hlc/3, (bbs+aas)/(bs+as), v)",
        )

        indicator = UltimateStrengthIndex.create_default()
        meta = indicator.metadata()
        self.assertEqual(meta.identifier, Identifier.ULTIMATE_STRENGTH_INDEX)
        self.assertEqual(meta.mnemonic, "ulsi(14)")
        self.assertEqual(meta.description, "Ultimate Strength Index ulsi(14)")
        self.assertEqual(len(meta.outputs), 1)
        self.assertEqual(meta.outputs[0].kind, int(UltimateStrengthIndexOutput.VALUE))
        self.assertEqual(meta.outputs[0].shape, Shape.SCALAR)
        self.assertEqual(meta.outputs[0].mnemonic, "ulsi(14)")
        self.assertEqual(
            meta.outputs[0].description, "Ultimate Strength Index ulsi(14)"
        )

        descriptor = descriptor_of(Identifier.ULTIMATE_STRENGTH_INDEX)
        self.assertIsNotNone(descriptor)
        assert descriptor is not None
        self.assertEqual(descriptor.family, "John Ehlers")
        self.assertEqual(descriptor.adaptivity, Adaptivity.STATIC)
        self.assertEqual(descriptor.input_requirement, InputRequirement.SCALAR_INPUT)
        self.assertEqual(descriptor.volume_usage, VolumeUsage.NO_VOLUME)
        self.assertEqual(len(descriptor.outputs), 1)
        self.assertEqual(descriptor.outputs[0].shape, Shape.SCALAR)
        self.assertEqual(descriptor.outputs[0].role, Role.BOUNDED_OSCILLATOR)
        self.assertEqual(descriptor.outputs[0].pane, Pane.OWN)

    def test_entity_routing_parity(self) -> None:
        bar_close = UltimateStrengthIndex.create_default()
        scalar_direct = UltimateStrengthIndex.create_default()
        quote_mid = UltimateStrengthIndex.create_default()
        trade_price = UltimateStrengthIndex.create_default()
        bar_median = UltimateStrengthIndex(
            UltimateStrengthIndexParams(length=14.0, bar_component=BarComponent.MEDIAN)
        )
        scalar_median = UltimateStrengthIndex(UltimateStrengthIndexParams(length=14.0))

        timestamp = datetime.datetime(2024, 11, 1, 0, 0, 0)
        for index in range(len(data.INPUT_CLOSE)):
            close_price = data.INPUT_CLOSE[index]
            bar = Bar(
                time=timestamp,
                open=data.INPUT_OPEN[index],
                high=data.INPUT_HIGH[index],
                low=data.INPUT_LOW[index],
                close=close_price,
                volume=1000.0 + index,
            )
            scalar = Scalar(time=timestamp, value=close_price)
            quote = Quote(
                time=timestamp,
                bid_price=close_price - 0.25,
                ask_price=close_price + 0.25,
                bid_size=10.0,
                ask_size=10.0,
            )
            trade = Trade(time=timestamp, price=close_price, volume=100.0)

            bar_out = bar_close.update_bar(bar)
            scalar_out = scalar_direct.update_scalar(scalar)
            quote_out = quote_mid.update_quote(quote)
            trade_out = trade_price.update_trade(trade)
            bar_med_out = bar_median.update_bar(bar)
            scalar_med_out = scalar_median.update_scalar(
                Scalar(time=timestamp, value=bar.median())
            )

            self.assertEqual(len(bar_out), 1)
            self._assert_close_or_nan(
                bar_out[0].value, scalar_out[0].value, EXACT_TOLERANCE
            )
            self._assert_close_or_nan(
                quote_out[0].value, scalar_out[0].value, EXACT_TOLERANCE
            )
            self._assert_close_or_nan(
                trade_out[0].value, scalar_out[0].value, EXACT_TOLERANCE
            )
            self._assert_close_or_nan(
                bar_med_out[0].value, scalar_med_out[0].value, EXACT_TOLERANCE
            )

    def test_guarded_threshold_flat_monotone_shift_and_symmetry(self) -> None:
        # Strict > 0.01 threshold on both strengths: exact 0.01 must NOT trigger division
        exact_boundary = UltimateStrengthIndex.create_default()
        self.assertEqual(exact_boundary.update(0.0), 0.0)
        self.assertEqual(exact_boundary.update(0.04), 0.0)   # averaged_up == 0.01
        self.assertEqual(exact_boundary.update(-0.04), 0.0)  # averaged_up == 0.01 (not > 0.01), averaged_down == 0.02

        above_boundary = UltimateStrengthIndex.create_default()
        self.assertEqual(above_boundary.update(0.0), 0.0)
        self.assertEqual(above_boundary.update(0.0404), 0.0)  # averaged_up == 0.0101 > 0.01
        above_out = above_boundary.update(-0.0396)            # averaged_down == 0.02 > 0.01
        self._assert_close_or_nan(
            above_out, (0.0101 - 0.02) / (0.0101 + 0.02), 1e-12
        )

        # Flat and purely monotone series hold 0.0 from startup
        for _, length_value, _ in REFERENCE_CASES:
            const_ind = UltimateStrengthIndex(
                UltimateStrengthIndexParams(length=length_value)
            )
            rising_ind = UltimateStrengthIndex(
                UltimateStrengthIndexParams(length=length_value)
            )
            falling_ind = UltimateStrengthIndex(
                UltimateStrengthIndexParams(length=length_value)
            )
            for step in range(80):
                self.assertEqual(const_ind.update(50.0), 0.0)
                self.assertEqual(rising_ind.update(50.0 + 1.25 * step), 0.0)
                self.assertEqual(falling_ind.update(500.0 - 1.25 * step), 0.0)

        # Guarded hold preserves prior nonzero USI when market goes flat
        hold_ind = UltimateStrengthIndex(UltimateStrengthIndexParams(length=4.0))
        hold_ind.update(100.0)
        hold_ind.update(104.0)
        active_value = hold_ind.update(102.0)
        self.assertNotEqual(active_value, 0.0)
        for _ in range(40):
            last_held = hold_ind.update(102.0)
        self.assertNotEqual(last_held, 0.0)
        self.assertEqual(hold_ind.update(102.0), last_held)

        # Shift invariance and reflection antisymmetry
        base_ind = UltimateStrengthIndex.create_default()
        shifted_ind = UltimateStrengthIndex.create_default()
        negated_ind = UltimateStrengthIndex.create_default()
        for price in data.INPUT_CLOSE:
            base_out = base_ind.update(price)
            shifted_out = shifted_ind.update(price + 500.0)
            negated_out = negated_ind.update(-price)
            self._assert_close_or_nan(shifted_out, base_out, 1e-11)
            self._assert_close_or_nan(negated_out, -base_out, EXACT_TOLERANCE)

    def test_nan_invalid_overflow_reset_and_factory(self) -> None:
        subject = UltimateStrengthIndex.create_default()
        clean = UltimateStrengthIndex.create_default()
        for index, price in enumerate(data.INPUT_CLOSE[:40]):
            if index in (0, 2, 12):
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

        # One-bar difference overflow does not mutate state
        diff_overflow = UltimateStrengthIndex.create_default()
        diff_overflow.update(1e308)
        diff_before = diff_overflow.state
        with self.assertRaises(ValueError):
            diff_overflow.update(-1e308)
        self.assertEqual(diff_overflow.state, diff_before)

        # Four-bar sum overflow does not mutate state
        sum_overflow = UltimateStrengthIndex.create_default()
        sum_overflow.update(0.0)
        sum_overflow.update(1e308)
        sum_overflow.update(0.0)
        sum_before = sum_overflow.state
        with self.assertRaises(ValueError):
            sum_overflow.update(1e308)
        self.assertEqual(sum_overflow.state, sum_before)

        subject.reset()
        fresh = UltimateStrengthIndex.create_default()
        self.assertEqual(subject.state, fresh.state)
        self.assertFalse(subject.is_primed())
        self.assertTrue(math.isnan(subject.value))
        for price in data.INPUT_CLOSE[:25]:
            self._assert_close_or_nan(
                subject.update(price), fresh.update(price), EXACT_TOLERANCE
            )

        for bad_params in (
            UltimateStrengthIndexParams(length=0.0),
            UltimateStrengthIndexParams(length=0.5),
            UltimateStrengthIndexParams(length=0.999999),
            UltimateStrengthIndexParams(length=-1.0),
            UltimateStrengthIndexParams(length=math.nan),
            UltimateStrengthIndexParams(length=math.inf),
            UltimateStrengthIndexParams(length=-math.inf),
            UltimateStrengthIndexParams(length=True),  # type: ignore[arg-type]
            UltimateStrengthIndexParams(length=False),  # type: ignore[arg-type]
        ):
            with self.subTest(bad_params=bad_params), self.assertRaises(ValueError):
                UltimateStrengthIndex(bad_params)

        default_ind = create_indicator(Identifier.ULTIMATE_STRENGTH_INDEX)
        self.assertEqual(default_ind.metadata().mnemonic, "ulsi(14)")
        custom_ind = create_indicator(
            Identifier.ULTIMATE_STRENGTH_INDEX,
            {"length": 28.5, "barComponent": int(BarComponent.MEDIAN)},
        )
        self.assertEqual(custom_ind.metadata().mnemonic, "ulsi(28.5, hl/2)")
        for bad_dict in (
            {"unknownKey": 1},
            {"length": None},
            {"length": True},
            {"length": 0.5},
            {"length": "14"},
        ):
            with self.subTest(bad_dict=bad_dict), self.assertRaises(ValueError):
                create_indicator(Identifier.ULTIMATE_STRENGTH_INDEX, bad_dict)


if __name__ == "__main__":
    unittest.main()
