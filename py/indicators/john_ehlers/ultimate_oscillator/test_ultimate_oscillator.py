"""Tests for Ehlers' Ultimate Oscillator indicator."""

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
from py.indicators.john_ehlers.ultimate_oscillator import test_testdata as data
from py.indicators.john_ehlers.ultimate_oscillator.output import (
    UltimateOscillatorOutput,
)
from py.indicators.john_ehlers.ultimate_oscillator.params import (
    UltimateOscillatorParams,
    default_params,
    format_number,
    ultimate_oscillator_mnemonic,
)
from py.indicators.john_ehlers.ultimate_oscillator.ultimate_oscillator import (
    UltimateOscillator,
)

FIXTURE_TOLERANCE = 5e-13
EXACT_TOLERANCE = 1e-13

REFERENCE_CASES: tuple[tuple[str, float, float, list[float]], ...] = (
    ("BE20_BW2", 20.0, 2.0, data.EXPECTED_BE20_BW2),
    ("BE1_BW2", 1.0, 2.0, data.EXPECTED_BE1_BW2),
    ("BE2_BW2", 2.0, 2.0, data.EXPECTED_BE2_BW2),
    ("BE3_BW2", 3.0, 2.0, data.EXPECTED_BE3_BW2),
    ("BE5_BW2", 5.0, 2.0, data.EXPECTED_BE5_BW2),
    ("BE10_BW2", 10.0, 2.0, data.EXPECTED_BE10_BW2),
    ("BE20_5_BW2", 20.5, 2.0, data.EXPECTED_BE20_5_BW2),
    ("BE30_BW2", 30.0, 2.0, data.EXPECTED_BE30_BW2),
    ("BE60_BW2", 60.0, 2.0, data.EXPECTED_BE60_BW2),
    ("BE100_BW2", 100.0, 2.0, data.EXPECTED_BE100_BW2),
    ("BE252_BW2", 252.0, 2.0, data.EXPECTED_BE252_BW2),
    ("BE20_BW1_4", 20.0, 1.4, data.EXPECTED_BE20_BW1_4),
    ("BE20_BW1_5", 20.0, 1.5, data.EXPECTED_BE20_BW1_5),
    ("BE20_BW3", 20.0, 3.0, data.EXPECTED_BE20_BW3),
    ("BE20_BW4", 20.0, 4.0, data.EXPECTED_BE20_BW4),
    ("BE20_BW8", 20.0, 8.0, data.EXPECTED_BE20_BW8),
)


class TestUltimateOscillator(unittest.TestCase):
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

    def test_reference_fixtures_all_16_cases(self) -> None:
        self.assertEqual(len(data.INPUT_CLOSE), 252)
        for case_name, band_edge_value, bandwidth_value, expected_series in REFERENCE_CASES:
            with self.subTest(case=case_name):
                self.assertEqual(len(expected_series), 252)
                indicator = UltimateOscillator(
                    UltimateOscillatorParams(
                        band_edge=band_edge_value, bandwidth=bandwidth_value
                    )
                )
                self.assertEqual(indicator.warmup_bars, 99)
                self.assertFalse(indicator.is_primed())
                self.assertTrue(math.isnan(indicator.value))

                for index, price in enumerate(data.INPUT_CLOSE):
                    actual = indicator.update(price)
                    self.assertEqual(indicator.samples_seen, index + 1)
                    if index < 99:
                        self.assertFalse(indicator.is_primed())
                        self.assertTrue(math.isnan(actual))
                    else:
                        self.assertTrue(indicator.is_primed())
                        self.assertTrue(math.isfinite(actual))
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
        self.assertEqual(ultimate_oscillator_mnemonic(), "ulosc(20, 2)")
        self.assertEqual(ultimate_oscillator_mnemonic(default_params()), "ulosc(20, 2)")
        self.assertEqual(
            ultimate_oscillator_mnemonic(
                UltimateOscillatorParams(
                    band_edge=20.0,
                    bandwidth=2.0,
                    bar_component=DEFAULT_BAR_COMPONENT,
                    quote_component=DEFAULT_QUOTE_COMPONENT,
                    trade_component=DEFAULT_TRADE_COMPONENT,
                )
            ),
            "ulosc(20, 2)",
        )
        self.assertEqual(
            ultimate_oscillator_mnemonic(
                UltimateOscillatorParams(band_edge=20.5, bandwidth=1.5)
            ),
            "ulosc(20.5, 1.5)",
        )
        self.assertEqual(
            ultimate_oscillator_mnemonic(
                UltimateOscillatorParams(
                    band_edge=20.0,
                    bandwidth=2.0,
                    bar_component=BarComponent.MEDIAN,
                )
            ),
            "ulosc(20, 2, hl/2)",
        )
        self.assertEqual(
            ultimate_oscillator_mnemonic(
                UltimateOscillatorParams(
                    band_edge=20.0,
                    bandwidth=2.0,
                    quote_component=QuoteComponent.BID,
                )
            ),
            "ulosc(20, 2, b)",
        )
        self.assertEqual(
            ultimate_oscillator_mnemonic(
                UltimateOscillatorParams(
                    band_edge=20.0,
                    bandwidth=2.0,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "ulosc(20, 2, v)",
        )
        self.assertEqual(
            ultimate_oscillator_mnemonic(
                UltimateOscillatorParams(
                    band_edge=20.0,
                    bandwidth=2.0,
                    bar_component=BarComponent.OPEN,
                    quote_component=QuoteComponent.BID,
                )
            ),
            "ulosc(20, 2, o, b)",
        )
        self.assertEqual(
            ultimate_oscillator_mnemonic(
                UltimateOscillatorParams(
                    band_edge=20.0,
                    bandwidth=2.0,
                    bar_component=BarComponent.HIGH,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "ulosc(20, 2, h, v)",
        )
        self.assertEqual(
            ultimate_oscillator_mnemonic(
                UltimateOscillatorParams(
                    band_edge=20.0,
                    bandwidth=2.0,
                    quote_component=QuoteComponent.ASK,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "ulosc(20, 2, a, v)",
        )

        instance = UltimateOscillator.create_default()
        meta = instance.metadata()
        self.assertEqual(meta.identifier, Identifier.ULTIMATE_OSCILLATOR_EHLERS)
        self.assertEqual(meta.mnemonic, "ulosc(20, 2)")
        self.assertEqual(meta.description, "Ultimate Oscillator ulosc(20, 2)")
        self.assertEqual(len(meta.outputs), 1)
        self.assertEqual(meta.outputs[0].kind, int(UltimateOscillatorOutput.VALUE))
        self.assertEqual(meta.outputs[0].shape, Shape.SCALAR)
        self.assertEqual(meta.outputs[0].mnemonic, "ulosc(20, 2)")
        self.assertEqual(
            meta.outputs[0].description, "Ultimate Oscillator ulosc(20, 2)"
        )

        descriptor = descriptor_of(Identifier.ULTIMATE_OSCILLATOR_EHLERS)
        self.assertIsNotNone(descriptor)
        assert descriptor is not None
        self.assertEqual(descriptor.family, "John Ehlers")
        self.assertEqual(descriptor.adaptivity, Adaptivity.STATIC)
        self.assertEqual(descriptor.input_requirement, InputRequirement.SCALAR_INPUT)
        self.assertEqual(descriptor.volume_usage, VolumeUsage.NO_VOLUME)
        self.assertEqual(len(descriptor.outputs), 1)
        self.assertEqual(descriptor.outputs[0].role, Role.OSCILLATOR)
        self.assertEqual(descriptor.outputs[0].pane, Pane.OWN)

    def test_entity_routing(self) -> None:
        base_time = datetime.datetime(2026, 1, 1, tzinfo=datetime.timezone.utc)
        bar_open = UltimateOscillator(
            UltimateOscillatorParams(bar_component=BarComponent.OPEN)
        )
        scalar_direct = UltimateOscillator.create_default()
        quote_mid = UltimateOscillator.create_default()
        trade_price = UltimateOscillator.create_default()

        for bar_index in range(130):
            stamp = base_time + datetime.timedelta(days=bar_index)
            open_price = data.INPUT_OPEN[bar_index]
            bar = Bar(
                time=stamp,
                open=open_price,
                high=data.INPUT_HIGH[bar_index],
                low=data.INPUT_LOW[bar_index],
                close=data.INPUT_CLOSE[bar_index],
                volume=1000.0,
            )
            scalar = Scalar(time=stamp, value=open_price)
            quote = Quote(
                time=stamp,
                bid_price=open_price - 0.5,
                ask_price=open_price + 0.5,
                bid_size=10.0,
                ask_size=10.0,
            )
            trade = Trade(time=stamp, price=open_price, volume=25.0)

            bar_out = bar_open.update_bar(bar)[0]
            scalar_out = scalar_direct.update_scalar(scalar)[0]
            quote_out = quote_mid.update_quote(quote)[0]
            trade_out = trade_price.update_trade(trade)[0]

            assert isinstance(bar_out, Scalar)
            assert isinstance(scalar_out, Scalar)
            assert isinstance(quote_out, Scalar)
            assert isinstance(trade_out, Scalar)

            self._assert_close_or_nan(
                bar_out.value, scalar_out.value, EXACT_TOLERANCE, "bar vs scalar"
            )
            self._assert_close_or_nan(
                quote_out.value, scalar_out.value, EXACT_TOLERANCE, "quote vs scalar"
            )
            self._assert_close_or_nan(
                trade_out.value, scalar_out.value, EXACT_TOLERANCE, "trade vs scalar"
            )

    def test_dc_ramp_conditionals_nan_inf_overflow_reset_and_validation(self) -> None:
        for _, band_edge_value, bandwidth_value, _ in REFERENCE_CASES:
            const_ind = UltimateOscillator(
                UltimateOscillatorParams(
                    band_edge=band_edge_value, bandwidth=bandwidth_value
                )
            )
            ramp_ind = UltimateOscillator(
                UltimateOscillatorParams(
                    band_edge=band_edge_value, bandwidth=bandwidth_value
                )
            )
            for step in range(252):
                const_out = const_ind.update(25.0)
                ramp_out = ramp_ind.update(10.0 + 0.75 * step)
                if step < 99:
                    self.assertTrue(math.isnan(const_out))
                    self.assertTrue(math.isnan(ramp_out))
                else:
                    self._assert_close_or_nan(const_out, 0.0, 1e-12, "constant")
                    self._assert_close_or_nan(ramp_out, 0.0, 1e-10, "ramp")

        # Conditional RMS persistence when a 100-bar zero window follows prior activity
        impulse = UltimateOscillator(UltimateOscillatorParams(band_edge=4.0, bandwidth=2.0))
        for _ in range(3):
            impulse.update(0.0)
        impulse.update(10.0)
        for _ in range(96):
            impulse.update(0.0)
        self.assertTrue(impulse.is_primed())
        self.assertGreater(impulse.state.last_rms, 0.0)

        # NaN inputs skip without mutating state
        subject = UltimateOscillator.create_default()
        clean = UltimateOscillator.create_default()
        for bar_index in range(130):
            if bar_index in (0, 2, 50, 99, 105):
                before_state = subject.state
                nan_out = subject.update(math.nan)
                self.assertTrue(math.isnan(nan_out))
                self.assertEqual(subject.state, before_state)
            self._assert_close_or_nan(
                subject.update(data.INPUT_CLOSE[bar_index]),
                clean.update(data.INPUT_CLOSE[bar_index]),
                EXACT_TOLERANCE,
                f"nan skip[{bar_index}]",
            )

        # Inf and invalid samples fail without mutating state
        snapshot = subject.state
        for bad_sample in (math.inf, -math.inf, True, "100"):
            with self.assertRaises(ValueError):
                subject.update(bad_sample)  # type: ignore[arg-type]
            self.assertEqual(subject.state, snapshot)

        # Overflow fails without mutating state
        overflow_ind = UltimateOscillator.create_default()
        overflow_ind.update(1e300)
        overflow_ind.update(-1e300)
        overflow_ind.update(1e300)
        overflow_before = overflow_ind.state
        with self.assertRaises(ValueError):
            overflow_ind.update(-1e300)
        self.assertEqual(overflow_ind.state, overflow_before)

        # Reset restores exact fresh state
        subject.reset()
        fresh = UltimateOscillator.create_default()
        self.assertEqual(subject.state, fresh.state)
        self.assertFalse(subject.is_primed())
        self.assertTrue(math.isnan(subject.value))
        for bar_index in range(120):
            self._assert_close_or_nan(
                subject.update(data.INPUT_CLOSE[bar_index]),
                fresh.update(data.INPUT_CLOSE[bar_index]),
                EXACT_TOLERANCE,
                f"reset[{bar_index}]",
            )

        # Parameter and factory validation
        for bad_edge in (0.0, 0.5, 0.999999, -1.0, math.nan, math.inf, -math.inf, True):
            with self.assertRaises(ValueError):
                UltimateOscillator(
                    UltimateOscillatorParams(band_edge=bad_edge)  # type: ignore[arg-type]
                )
        for bad_width in (0.0, 1.0, 1.399999, -2.0, math.nan, math.inf, -math.inf, False):
            with self.assertRaises(ValueError):
                UltimateOscillator(
                    UltimateOscillatorParams(bandwidth=bad_width)  # type: ignore[arg-type]
                )
        with self.assertRaises(ValueError):
            UltimateOscillator(UltimateOscillatorParams(band_edge=1e308, bandwidth=2.0))

        default_from_factory = create_indicator(Identifier.ULTIMATE_OSCILLATOR_EHLERS, {})
        self.assertEqual(default_from_factory.metadata().mnemonic, "ulosc(20, 2)")
        custom_from_factory = create_indicator(
            Identifier.ULTIMATE_OSCILLATOR_EHLERS,
            {"bandEdge": 20.5, "bandwidth": 1.5, "barComponent": 5},
        )
        self.assertEqual(
            custom_from_factory.metadata().mnemonic, "ulosc(20.5, 1.5, hl/2)"
        )
        for bad_payload in (
            {"unknown": 1},
            {"bandEdge": None},
            {"bandEdge": 20, "band_edge": 20},
            {"bandEdge": 0.5},
            {"bandwidth": 1.2},
            {"bandEdge": True},
        ):
            with self.assertRaises(ValueError):
                create_indicator(Identifier.ULTIMATE_OSCILLATOR_EHLERS, bad_payload)


if __name__ == "__main__":
    unittest.main()
