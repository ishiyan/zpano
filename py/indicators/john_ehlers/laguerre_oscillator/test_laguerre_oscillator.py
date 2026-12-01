"""Unit tests for Ehlers' Laguerre Oscillator (LGOSC)."""

from __future__ import annotations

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
from py.indicators.core.adaptivity import Adaptivity
from py.indicators.core.descriptors import descriptor_of
from py.indicators.core.identifier import Identifier
from py.indicators.core.input_requirement import InputRequirement
from py.indicators.core.outputs.shape import Shape
from py.indicators.core.pane import Pane
from py.indicators.core.role import Role
from py.indicators.core.volume_usage import VolumeUsage
from py.indicators.factory.factory import create_indicator
from py.indicators.john_ehlers.laguerre_oscillator import (
    LaguerreOscillator,
    LaguerreOscillatorOutput,
    LaguerreOscillatorParams,
    default_params,
    format_number,
    laguerre_oscillator_mnemonic,
)
from py.indicators.john_ehlers.laguerre_oscillator import test_testdata as data

FIXTURE_TOLERANCE: float = 5e-13
EXACT_TOLERANCE: float = 1e-13

REFERENCE_CASES: tuple[tuple[str, float, float, list[float]], ...] = (
    ("L40_G0_8", 40.0, 0.8, data.EXPECTED_L40_G0_8),
    ("L30_G0_5", 30.0, 0.5, data.EXPECTED_L30_G0_5),
    ("L30_G0_8", 30.0, 0.8, data.EXPECTED_L30_G0_8),
    ("L60_G0_2", 60.0, 0.2, data.EXPECTED_L60_G0_2),
    ("L20_G0_8", 20.0, 0.8, data.EXPECTED_L20_G0_8),
    ("L1_G0", 1.0, 0.0, data.EXPECTED_L1_G0),
    ("L2_G0_2", 2.0, 0.2, data.EXPECTED_L2_G0_2),
    ("L5_G0_5", 5.0, 0.5, data.EXPECTED_L5_G0_5),
    ("L10_G0_8", 10.0, 0.8, data.EXPECTED_L10_G0_8),
    ("L20_G0", 20.0, 0.0, data.EXPECTED_L20_G0),
    ("L20_G0_2", 20.0, 0.2, data.EXPECTED_L20_G0_2),
    ("L20_G0_5", 20.0, 0.5, data.EXPECTED_L20_G0_5),
    ("L20_G0_95", 20.0, 0.95, data.EXPECTED_L20_G0_95),
    ("L20_G0_99", 20.0, 0.99, data.EXPECTED_L20_G0_99),
    ("L20_5_G0_8", 20.5, 0.8, data.EXPECTED_L20_5_G0_8),
    ("L252_G0_8", 252.0, 0.8, data.EXPECTED_L252_G0_8),
)


class TestLaguerreOscillator(unittest.TestCase):
    """Test suite for Ehlers' Laguerre Oscillator."""

    def _assert_close_or_nan(
        self, actual: float, expected: float, tolerance: float
    ) -> None:
        if math.isnan(expected):
            self.assertTrue(
                math.isnan(actual), f"expected NaN, got {actual!r}"
            )
            return
        self.assertFalse(
            math.isnan(actual), f"expected {expected!r}, got NaN"
        )
        self.assertAlmostEqual(actual, expected, delta=tolerance)

    def test_reference_fixtures(self) -> None:
        self.assertEqual(len(data.INPUT_CLOSE), 252)
        self.assertEqual(len(data.INPUT_HIGH), 252)
        self.assertEqual(len(data.INPUT_LOW), 252)
        self.assertEqual(len(data.INPUT_OPEN), 252)

        for label, length, gamma, expected in REFERENCE_CASES:
            with self.subTest(case=label):
                self.assertEqual(len(expected), 252)
                indicator = LaguerreOscillator(
                    LaguerreOscillatorParams(length=length, gamma=gamma)
                )
                self.assertEqual(indicator.warmup_bars, 99)
                self.assertFalse(indicator.is_primed())
                self.assertTrue(math.isnan(indicator.value))
                self.assertTrue(math.isnan(indicator.rms))

                for bar_index, price in enumerate(data.INPUT_CLOSE):
                    actual = indicator.update(price)
                    self.assertEqual(indicator.samples_seen, bar_index + 1)
                    if bar_index < 3:
                        self.assertEqual(indicator.l0, price)
                    if bar_index < 99:
                        self.assertFalse(indicator.is_primed())
                        self.assertTrue(math.isnan(actual))
                        self.assertTrue(math.isnan(indicator.value))
                        self.assertTrue(math.isnan(indicator.rms))
                    else:
                        self.assertTrue(indicator.is_primed())
                        self.assertTrue(math.isfinite(actual))
                        self.assertTrue(math.isfinite(indicator.rms))

                    self._assert_close_or_nan(
                        actual, expected[bar_index], FIXTURE_TOLERANCE
                    )
                    self._assert_close_or_nan(
                        indicator.value, expected[bar_index], FIXTURE_TOLERANCE
                    )

        default_indicator = LaguerreOscillator.create_default()
        for bar_index, price in enumerate(data.INPUT_CLOSE):
            self._assert_close_or_nan(
                default_indicator.update(price),
                data.EXPECTED_L30_G0_5[bar_index],
                FIXTURE_TOLERANCE,
            )

    def test_mnemonics_metadata_and_descriptor(self) -> None:
        self.assertEqual(format_number(-0.0), "0")
        self.assertEqual(laguerre_oscillator_mnemonic(), "lgosc(30, 0.5)")
        self.assertEqual(
            laguerre_oscillator_mnemonic(default_params()), "lgosc(30, 0.5)"
        )
        self.assertEqual(
            laguerre_oscillator_mnemonic(
                LaguerreOscillatorParams(
                    length=30.0,
                    gamma=-0.0,
                    bar_component=BarComponent.CLOSE,
                    quote_component=QuoteComponent.MID,
                    trade_component=TradeComponent.PRICE,
                )
            ),
            "lgosc(30, 0)",
        )
        self.assertEqual(
            laguerre_oscillator_mnemonic(
                LaguerreOscillatorParams(
                    length=20.5,
                    gamma=0.8,
                    bar_component=BarComponent.MEDIAN,
                )
            ),
            "lgosc(20.5, 0.8, hl/2)",
        )
        self.assertEqual(
            laguerre_oscillator_mnemonic(
                LaguerreOscillatorParams(
                    length=30.0,
                    gamma=0.5,
                    quote_component=QuoteComponent.BID,
                )
            ),
            "lgosc(30, 0.5, b)",
        )
        self.assertEqual(
            laguerre_oscillator_mnemonic(
                LaguerreOscillatorParams(
                    length=30.0,
                    gamma=0.5,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "lgosc(30, 0.5, v)",
        )
        self.assertEqual(
            laguerre_oscillator_mnemonic(
                LaguerreOscillatorParams(
                    length=40.0,
                    gamma=0.8,
                    bar_component=BarComponent.OPEN,
                    quote_component=QuoteComponent.ASK,
                )
            ),
            "lgosc(40, 0.8, o, a)",
        )
        self.assertEqual(
            laguerre_oscillator_mnemonic(
                LaguerreOscillatorParams(
                    length=40.0,
                    gamma=0.8,
                    bar_component=BarComponent.HIGH,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "lgosc(40, 0.8, h, v)",
        )
        self.assertEqual(
            laguerre_oscillator_mnemonic(
                LaguerreOscillatorParams(
                    length=40.0,
                    gamma=0.8,
                    quote_component=QuoteComponent.WEIGHTED,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "lgosc(40, 0.8, (bbs+aas)/(bs+as), v)",
        )

        indicator = LaguerreOscillator.create_default()
        meta = indicator.metadata()
        self.assertEqual(meta.identifier, Identifier.LAGUERRE_OSCILLATOR)
        self.assertEqual(meta.mnemonic, "lgosc(30, 0.5)")
        self.assertEqual(meta.description, "Laguerre Oscillator lgosc(30, 0.5)")
        self.assertEqual(len(meta.outputs), 1)
        self.assertEqual(
            meta.outputs[0].kind, int(LaguerreOscillatorOutput.VALUE)
        )
        self.assertEqual(meta.outputs[0].shape, Shape.SCALAR)
        self.assertEqual(meta.outputs[0].mnemonic, "lgosc(30, 0.5)")
        self.assertEqual(
            meta.outputs[0].description, "Laguerre Oscillator lgosc(30, 0.5)"
        )

        descriptor = descriptor_of(Identifier.LAGUERRE_OSCILLATOR)
        self.assertIsNotNone(descriptor)
        assert descriptor is not None
        self.assertEqual(descriptor.family, "John Ehlers")
        self.assertEqual(descriptor.adaptivity, Adaptivity.STATIC)
        self.assertEqual(
            descriptor.input_requirement, InputRequirement.SCALAR_INPUT
        )
        self.assertEqual(descriptor.volume_usage, VolumeUsage.NO_VOLUME)
        self.assertEqual(len(descriptor.outputs), 1)
        self.assertEqual(descriptor.outputs[0].role, Role.OSCILLATOR)
        self.assertEqual(descriptor.outputs[0].pane, Pane.OWN)

    def test_invariants_zero_rms_and_entity_routing(self) -> None:
        zero_gamma = LaguerreOscillator(
            LaguerreOscillatorParams(length=20.0, gamma=0.0)
        )
        previous_l0 = 0.0
        for price in data.INPUT_CLOSE[:30]:
            zero_gamma.update(price)
            self.assertAlmostEqual(
                zero_gamma.l1, previous_l0, delta=EXACT_TOLERANCE
            )
            self.assertAlmostEqual(
                zero_gamma.signal,
                zero_gamma.l0 - previous_l0,
                delta=EXACT_TOLERANCE,
            )
            previous_l0 = zero_gamma.l0

        zero_stream = LaguerreOscillator.create_default()
        for bar_index in range(105):
            zero_value = zero_stream.update(0.0)
            if bar_index < 99:
                self.assertTrue(math.isnan(zero_value))
            else:
                self.assertEqual(zero_value, 0.0)
                self.assertEqual(zero_stream.rms, 0.0)

        retained_rms = LaguerreOscillator(
            LaguerreOscillatorParams(length=10.0, gamma=0.0)
        )
        for _ in range(100):
            retained_rms.update(50.0)
        prior_nonzero_rms = retained_rms.rms
        self.assertAlmostEqual(prior_nonzero_rms, 5.0, delta=EXACT_TOLERANCE)
        for _ in range(25):
            retained_rms.update(50.0)
        self.assertEqual(retained_rms.rms, prior_nonzero_rms)
        self.assertEqual(retained_rms.value, 0.0)

        base_ind = LaguerreOscillator.create_default()
        scaled_ind = LaguerreOscillator.create_default()
        negated_ind = LaguerreOscillator.create_default()
        for price in data.INPUT_CLOSE:
            base_out = base_ind.update(price)
            scaled_out = scaled_ind.update(8.0 * price)
            negated_out = negated_ind.update(-price)
            self._assert_close_or_nan(scaled_out, base_out, 1e-12)
            self._assert_close_or_nan(negated_out, -base_out, EXACT_TOLERANCE)

        start_time = datetime(2025, 7, 1, tzinfo=timezone.utc)
        entity_ind = LaguerreOscillator(
            LaguerreOscillatorParams(
                length=20.0,
                gamma=0.8,
                bar_component=BarComponent.TYPICAL,
                quote_component=QuoteComponent.MID,
                trade_component=TradeComponent.PRICE,
            )
        )
        scalar_ref = LaguerreOscillator(
            LaguerreOscillatorParams(length=20.0, gamma=0.8)
        )
        for bar_index in range(120):
            stamp = start_time + timedelta(minutes=bar_index)
            bar_sample = Bar(
                time=stamp,
                open=data.INPUT_OPEN[bar_index],
                high=data.INPUT_HIGH[bar_index],
                low=data.INPUT_LOW[bar_index],
                close=data.INPUT_CLOSE[bar_index],
                volume=1000.0,
            )
            typical_price = bar_sample.typical()
            expected_val = scalar_ref.update(typical_price)
            mode = bar_index % 4
            if mode == 0:
                entity_out = entity_ind.update_bar(bar_sample)
            elif mode == 1:
                entity_out = entity_ind.update_scalar(
                    Scalar(time=stamp, value=typical_price)
                )
            elif mode == 2:
                entity_out = entity_ind.update_quote(
                    Quote(
                        time=stamp,
                        bid_price=typical_price - 0.25,
                        ask_price=typical_price + 0.25,
                        bid_size=10.0,
                        ask_size=10.0,
                    )
                )
            else:
                entity_out = entity_ind.update_trade(
                    Trade(time=stamp, price=typical_price, volume=25.0)
                )
            self.assertEqual(len(entity_out), 1)
            scalar_item = entity_out[0]
            assert isinstance(scalar_item, Scalar)
            self.assertEqual(scalar_item.time, stamp)
            self._assert_close_or_nan(
                scalar_item.value, expected_val, EXACT_TOLERANCE
            )

    def test_validation_atomicity_reset_and_factory(self) -> None:
        subject = LaguerreOscillator.create_default()
        clean = LaguerreOscillator.create_default()
        for bar_index, price in enumerate(data.INPUT_CLOSE[:120]):
            if bar_index in (0, 2, 50, 99, 105):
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

        square_overflow = LaguerreOscillator.create_default()
        square_before = square_overflow.state
        with self.assertRaises(ValueError):
            square_overflow.update(1e200)
        self.assertEqual(square_overflow.state, square_before)

        subject.reset()
        fresh = LaguerreOscillator.create_default()
        self.assertEqual(subject.state, fresh.state)
        self.assertFalse(subject.is_primed())
        self.assertTrue(math.isnan(subject.value))
        for price in data.INPUT_CLOSE[:110]:
            self._assert_close_or_nan(
                subject.update(price), fresh.update(price), EXACT_TOLERANCE
            )

        for bad_params in (
            LaguerreOscillatorParams(length=0.0),
            LaguerreOscillatorParams(length=0.999999),
            LaguerreOscillatorParams(length=-5.0),
            LaguerreOscillatorParams(length=math.nan),
            LaguerreOscillatorParams(length=math.inf),
            LaguerreOscillatorParams(length=-math.inf),
            LaguerreOscillatorParams(length=True),  # type: ignore[arg-type]
            LaguerreOscillatorParams(gamma=-0.001),
            LaguerreOscillatorParams(gamma=1.0),
            LaguerreOscillatorParams(gamma=1.5),
            LaguerreOscillatorParams(gamma=math.nan),
            LaguerreOscillatorParams(gamma=math.inf),
            LaguerreOscillatorParams(gamma=False),  # type: ignore[arg-type]
        ):
            with self.subTest(bad_params=bad_params), self.assertRaises(
                ValueError
            ):
                LaguerreOscillator(bad_params)

        default_ind = create_indicator(Identifier.LAGUERRE_OSCILLATOR)
        self.assertEqual(default_ind.metadata().mnemonic, "lgosc(30, 0.5)")
        custom_ind = create_indicator(
            Identifier.LAGUERRE_OSCILLATOR,
            {
                "length": 20.5,
                "gamma": 0.8,
                "barComponent": int(BarComponent.MEDIAN),
            },
        )
        self.assertEqual(
            custom_ind.metadata().mnemonic, "lgosc(20.5, 0.8, hl/2)"
        )
        snake_ind = create_indicator(
            Identifier.LAGUERRE_OSCILLATOR,
            {"length": 40, "gamma": 0, "bar_component": BarComponent.OPEN},
        )
        self.assertEqual(snake_ind.metadata().mnemonic, "lgosc(40, 0, o)")

        for bad_dict in (
            {"unknown": 1},
            {"length": None},
            {"gamma": None},
            {"length": True},
            {"gamma": False},
            {"length": 0.5},
            {"gamma": 1.0},
            {"gamma": -0.1},
            {"length": "30"},
            {"gamma": "0.5"},
            {"barComponent": 1, "bar_component": 2},
        ):
            with self.subTest(bad_dict=bad_dict), self.assertRaises(ValueError):
                create_indicator(Identifier.LAGUERRE_OSCILLATOR, bad_dict)


if __name__ == "__main__":
    unittest.main()
