"""Tests for Ehlers' Cybernetic Oscillator indicator."""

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
from py.indicators.john_ehlers.cybernetic_oscillator import (
    CyberneticOscillator,
    CyberneticOscillatorOutput,
    CyberneticOscillatorParams,
    cybernetic_oscillator_mnemonic,
    default_params,
    format_number,
)
from py.indicators.john_ehlers.cybernetic_oscillator import (
    test_testdata as data,
)

FIXTURE_TOLERANCE = 5e-13
EXACT_TOLERANCE = 1e-13

REFERENCE_CASES: tuple[tuple[str, float, float, list[float]], ...] = (
    ("HP30_LP20", 30.0, 20.0, data.EXPECTED_HP30_LP20),
    ("HP250_LP20", 250.0, 20.0, data.EXPECTED_HP250_LP20),
    ("HP55_LP20", 55.0, 20.0, data.EXPECTED_HP55_LP20),
    ("HP156_LP20", 156.0, 20.0, data.EXPECTED_HP156_LP20),
    ("HP1_LP1", 1.0, 1.0, data.EXPECTED_HP1_LP1),
    ("HP3_LP2", 3.0, 2.0, data.EXPECTED_HP3_LP2),
    ("HP12_LP8", 12.0, 8.0, data.EXPECTED_HP12_LP8),
    ("HP15_LP10", 15.0, 10.0, data.EXPECTED_HP15_LP10),
    ("HP20_LP14", 20.0, 14.0, data.EXPECTED_HP20_LP14),
    ("HP28_LP20", 28.0, 20.0, data.EXPECTED_HP28_LP20),
    ("HP30_5_LP20", 30.5, 20.0, data.EXPECTED_HP30_5_LP20),
    ("HP30_LP20_5", 30.0, 20.5, data.EXPECTED_HP30_LP20_5),
    ("HP60_LP40", 60.0, 40.0, data.EXPECTED_HP60_LP40),
    ("HP150_LP100", 150.0, 100.0, data.EXPECTED_HP150_LP100),
    ("HP252_LP180", 252.0, 180.0, data.EXPECTED_HP252_LP180),
    ("HP500_LP20", 500.0, 20.0, data.EXPECTED_HP500_LP20),
)


class TestCyberneticOscillator(unittest.TestCase):
    def _assert_close_or_nan(
        self, actual: float, expected: float, delta: float, label: str = ""
    ) -> None:
        if math.isnan(expected):
            self.assertTrue(
                math.isnan(actual), f"{label}: expected NaN, got {actual}"
            )
            return
        self.assertFalse(
            math.isnan(actual), f"{label}: expected {expected}, got NaN"
        )
        self.assertAlmostEqual(actual, expected, delta=delta, msg=label)

    def test_reference_fixtures_all_16_parameter_pairs(self) -> None:
        self.assertEqual(len(data.INPUT_CLOSE), 252)
        for (
            case_name,
            highpass_length,
            lowpass_length,
            expected_series,
        ) in REFERENCE_CASES:
            with self.subTest(case=case_name):
                self.assertEqual(len(expected_series), 252)
                indicator = CyberneticOscillator(
                    CyberneticOscillatorParams(
                        highpass_length=highpass_length,
                        lowpass_length=lowpass_length,
                    )
                )
                self.assertEqual(indicator.warmup_bars, 99)
                self.assertFalse(indicator.is_primed())
                self.assertTrue(math.isnan(indicator.value))
                self.assertTrue(math.isnan(indicator.output))
                self.assertTrue(math.isnan(indicator.rms))

                for bar_index, price in enumerate(data.INPUT_CLOSE):
                    actual = indicator.update(price)
                    self.assertEqual(indicator.samples_seen, bar_index + 1)
                    if bar_index < 3:
                        self.assertEqual(indicator.highpass, 0.0)
                        self.assertEqual(indicator.smoothed, 0.0)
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
        self.assertEqual(cybernetic_oscillator_mnemonic(), "cyosc(30, 20)")
        self.assertEqual(
            cybernetic_oscillator_mnemonic(default_params()), "cyosc(30, 20)"
        )
        self.assertEqual(
            cybernetic_oscillator_mnemonic(
                CyberneticOscillatorParams(
                    highpass_length=30.0,
                    lowpass_length=20.0,
                    bar_component=DEFAULT_BAR_COMPONENT,
                    quote_component=DEFAULT_QUOTE_COMPONENT,
                    trade_component=DEFAULT_TRADE_COMPONENT,
                )
            ),
            "cyosc(30, 20)",
        )
        self.assertEqual(
            cybernetic_oscillator_mnemonic(
                CyberneticOscillatorParams(
                    highpass_length=30.5, lowpass_length=20.5
                )
            ),
            "cyosc(30.5, 20.5)",
        )
        self.assertEqual(
            cybernetic_oscillator_mnemonic(
                CyberneticOscillatorParams(
                    highpass_length=30.0,
                    lowpass_length=20.0,
                    bar_component=BarComponent.MEDIAN,
                )
            ),
            "cyosc(30, 20, hl/2)",
        )
        self.assertEqual(
            cybernetic_oscillator_mnemonic(
                CyberneticOscillatorParams(
                    highpass_length=30.0,
                    lowpass_length=20.0,
                    quote_component=QuoteComponent.BID,
                )
            ),
            "cyosc(30, 20, b)",
        )
        self.assertEqual(
            cybernetic_oscillator_mnemonic(
                CyberneticOscillatorParams(
                    highpass_length=30.0,
                    lowpass_length=20.0,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "cyosc(30, 20, v)",
        )
        self.assertEqual(
            cybernetic_oscillator_mnemonic(
                CyberneticOscillatorParams(
                    highpass_length=55.0,
                    lowpass_length=20.0,
                    bar_component=BarComponent.TYPICAL,
                    quote_component=QuoteComponent.ASK,
                )
            ),
            "cyosc(55, 20, hlc/3, a)",
        )
        self.assertEqual(
            cybernetic_oscillator_mnemonic(
                CyberneticOscillatorParams(
                    highpass_length=55.0,
                    lowpass_length=20.0,
                    bar_component=BarComponent.OPEN,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "cyosc(55, 20, o, v)",
        )
        self.assertEqual(
            cybernetic_oscillator_mnemonic(
                CyberneticOscillatorParams(
                    highpass_length=55.0,
                    lowpass_length=20.0,
                    quote_component=QuoteComponent.WEIGHTED,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "cyosc(55, 20, (bbs+aas)/(bs+as), v)",
        )
        self.assertEqual(
            cybernetic_oscillator_mnemonic(
                CyberneticOscillatorParams(
                    highpass_length=55.0,
                    lowpass_length=20.0,
                    bar_component=BarComponent.WEIGHTED,
                    quote_component=QuoteComponent.SPREAD_BP,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "cyosc(55, 20, hlcc/4, spread bp, v)",
        )

        indicator = CyberneticOscillator.create_default()
        meta = indicator.metadata()
        self.assertEqual(meta.identifier, Identifier.CYBERNETIC_OSCILLATOR)
        self.assertEqual(meta.mnemonic, "cyosc(30, 20)")
        self.assertEqual(
            meta.description, "Cybernetic Oscillator cyosc(30, 20)"
        )
        self.assertEqual(len(meta.outputs), 1)
        self.assertEqual(
            meta.outputs[CyberneticOscillatorOutput.VALUE].kind, 0
        )
        self.assertEqual(
            meta.outputs[CyberneticOscillatorOutput.VALUE].shape, Shape.SCALAR
        )
        self.assertEqual(
            meta.outputs[CyberneticOscillatorOutput.VALUE].mnemonic,
            "cyosc(30, 20)",
        )
        self.assertEqual(
            meta.outputs[CyberneticOscillatorOutput.VALUE].description,
            "Cybernetic Oscillator cyosc(30, 20)",
        )

        descriptor = descriptor_of(Identifier.CYBERNETIC_OSCILLATOR)
        self.assertIsNotNone(descriptor)
        assert descriptor is not None
        self.assertEqual(descriptor.family, "John Ehlers")
        self.assertEqual(descriptor.adaptivity, Adaptivity.STATIC)
        self.assertEqual(
            descriptor.input_requirement, InputRequirement.SCALAR_INPUT
        )
        self.assertEqual(descriptor.volume_usage, VolumeUsage.NO_VOLUME)
        self.assertEqual(len(descriptor.outputs), 1)
        self.assertEqual(descriptor.outputs[0].shape, Shape.SCALAR)
        self.assertEqual(descriptor.outputs[0].role, Role.OSCILLATOR)
        self.assertEqual(descriptor.outputs[0].pane, Pane.OWN)

    def test_entity_routing_bar_quote_trade_scalar(self) -> None:
        self.assertEqual(len(data.INPUT_OPEN), 252)
        self.assertEqual(len(data.INPUT_HIGH), 252)
        self.assertEqual(len(data.INPUT_LOW), 252)

        close_ind = CyberneticOscillator.create_default()
        median_ind = CyberneticOscillator(
            CyberneticOscillatorParams(bar_component=BarComponent.MEDIAN)
        )
        median_scalar_ind = CyberneticOscillator.create_default()
        quote_ind = CyberneticOscillator(
            CyberneticOscillatorParams(quote_component=QuoteComponent.ASK)
        )
        trade_ind = CyberneticOscillator(
            CyberneticOscillatorParams(trade_component=TradeComponent.PRICE)
        )
        scalar_ind = CyberneticOscillator.create_default()

        base_time = datetime.datetime(
            2025, 1, 1, tzinfo=datetime.timezone.utc
        )
        for bar_index in range(len(data.INPUT_CLOSE)):
            stamp = base_time + datetime.timedelta(days=bar_index)
            bar_sample = Bar(
                time=stamp,
                open=data.INPUT_OPEN[bar_index],
                high=data.INPUT_HIGH[bar_index],
                low=data.INPUT_LOW[bar_index],
                close=data.INPUT_CLOSE[bar_index],
                volume=1000.0 + float(bar_index),
            )
            bar_out = close_ind.update_bar(bar_sample)[
                CyberneticOscillatorOutput.VALUE
            ]
            self.assertIsInstance(bar_out, Scalar)
            self.assertEqual(bar_out.time, stamp)
            self._assert_close_or_nan(
                bar_out.value,
                data.EXPECTED_HP30_LP20[bar_index],
                FIXTURE_TOLERANCE,
            )

            median_out = median_ind.update_bar(bar_sample)[0]
            expected_median = median_scalar_ind.update(bar_sample.median())
            self._assert_close_or_nan(
                median_out.value, expected_median, EXACT_TOLERANCE
            )

            quote_sample = Quote(
                time=stamp,
                bid_price=data.INPUT_LOW[bar_index],
                ask_price=data.INPUT_CLOSE[bar_index],
                bid_size=10.0,
                ask_size=20.0,
            )
            quote_out = quote_ind.update_quote(quote_sample)[0]
            self._assert_close_or_nan(
                quote_out.value,
                data.EXPECTED_HP30_LP20[bar_index],
                FIXTURE_TOLERANCE,
            )

            trade_sample = Trade(
                time=stamp,
                price=data.INPUT_CLOSE[bar_index],
                volume=50.0,
            )
            trade_out = trade_ind.update_trade(trade_sample)[0]
            self._assert_close_or_nan(
                trade_out.value,
                data.EXPECTED_HP30_LP20[bar_index],
                FIXTURE_TOLERANCE,
            )

            scalar_out = scalar_ind.update_scalar(
                Scalar(time=stamp, value=data.INPUT_CLOSE[bar_index])
            )[0]
            self._assert_close_or_nan(
                scalar_out.value,
                data.EXPECTED_HP30_LP20[bar_index],
                FIXTURE_TOLERANCE,
            )

    def test_invariants_flat_series_and_symmetry(self) -> None:
        flat_indicator = CyberneticOscillator.create_default()
        for bar_index in range(120):
            flat_out = flat_indicator.update(100.0)
            if bar_index < 99:
                self.assertTrue(math.isnan(flat_out))
            else:
                self.assertEqual(flat_out, 0.0)
                self.assertEqual(flat_indicator.rms, 0.0)

        base_ind = CyberneticOscillator.create_default()
        shifted_ind = CyberneticOscillator.create_default()
        scaled_ind = CyberneticOscillator.create_default()
        negated_ind = CyberneticOscillator.create_default()
        for price in data.INPUT_CLOSE:
            base_out = base_ind.update(price)
            shifted_out = shifted_ind.update(price + 128.0)
            scaled_out = scaled_ind.update(8.0 * price)
            negated_out = negated_ind.update(-price)
            self._assert_close_or_nan(shifted_out, base_out, 1e-10)
            self._assert_close_or_nan(scaled_out, base_out, 1e-11)
            self._assert_close_or_nan(negated_out, -base_out, EXACT_TOLERANCE)

    def test_nan_invalid_overflow_reset_and_factory(self) -> None:
        subject = CyberneticOscillator.create_default()
        clean = CyberneticOscillator.create_default()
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

        hp_overflow = CyberneticOscillator.create_default()
        hp_overflow.update(0.0)
        hp_overflow.update(0.0)
        hp_overflow.update(-1e308)
        hp_before = hp_overflow.state
        with self.assertRaises(ValueError):
            hp_overflow.update(1e308)
        self.assertEqual(hp_overflow.state, hp_before)

        square_overflow = CyberneticOscillator.create_default()
        square_overflow.update(0.0)
        square_overflow.update(0.0)
        square_overflow.update(0.0)
        square_before = square_overflow.state
        with self.assertRaises(ValueError):
            square_overflow.update(1e200)
        self.assertEqual(square_overflow.state, square_before)

        subject.reset()
        fresh = CyberneticOscillator.create_default()
        self.assertEqual(subject.state, fresh.state)
        self.assertFalse(subject.is_primed())
        self.assertTrue(math.isnan(subject.value))
        for price in data.INPUT_CLOSE[:110]:
            self._assert_close_or_nan(
                subject.update(price), fresh.update(price), EXACT_TOLERANCE
            )

        for bad_params in (
            CyberneticOscillatorParams(highpass_length=0.0),
            CyberneticOscillatorParams(highpass_length=0.999999),
            CyberneticOscillatorParams(highpass_length=-10.0),
            CyberneticOscillatorParams(highpass_length=math.nan),
            CyberneticOscillatorParams(highpass_length=math.inf),
            CyberneticOscillatorParams(highpass_length=-math.inf),
            CyberneticOscillatorParams(highpass_length=True),  # type: ignore[arg-type]
            CyberneticOscillatorParams(lowpass_length=0.0),
            CyberneticOscillatorParams(lowpass_length=0.999999),
            CyberneticOscillatorParams(lowpass_length=-5.0),
            CyberneticOscillatorParams(lowpass_length=math.nan),
            CyberneticOscillatorParams(lowpass_length=math.inf),
            CyberneticOscillatorParams(lowpass_length=False),  # type: ignore[arg-type]
        ):
            with self.subTest(bad_params=bad_params), self.assertRaises(
                ValueError
            ):
                CyberneticOscillator(bad_params)

        default_ind = create_indicator(Identifier.CYBERNETIC_OSCILLATOR)
        self.assertEqual(default_ind.metadata().mnemonic, "cyosc(30, 20)")
        custom_ind = create_indicator(
            Identifier.CYBERNETIC_OSCILLATOR,
            {
                "highpassLength": 30.5,
                "lowpassLength": 20.5,
                "barComponent": int(BarComponent.MEDIAN),
            },
        )
        self.assertEqual(
            custom_ind.metadata().mnemonic, "cyosc(30.5, 20.5, hl/2)"
        )
        snake_ind = create_indicator(
            Identifier.CYBERNETIC_OSCILLATOR,
            {"highpass_length": 55, "lowpass_length": 20},
        )
        self.assertEqual(snake_ind.metadata().mnemonic, "cyosc(55, 20)")
        for bad_dict in (
            {"unknownKey": 1},
            {"highpassLength": None},
            {"lowpassLength": None},
            {"highpassLength": True},
            {"lowpassLength": False},
            {"highpassLength": 0.5},
            {"lowpassLength": 0.5},
            {"highpassLength": "30"},
            {"highpassLength": 30, "highpass_length": 55},
            {"lowpassLength": 20, "lowpass_length": 14},
        ):
            with self.subTest(bad_dict=bad_dict), self.assertRaises(ValueError):
                create_indicator(Identifier.CYBERNETIC_OSCILLATOR, bad_dict)


if __name__ == "__main__":
    unittest.main()
