"""Tests for Ehlers' Decycler Oscillator indicator."""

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
from py.indicators.john_ehlers.decycler_oscillator import (
    DecyclerOscillator,
    DecyclerOscillatorOutput,
    DecyclerOscillatorParams,
    decycler_oscillator_mnemonic,
    default_params,
    format_number,
    test_testdata as data,
)

FIXTURE_TOLERANCE = 5e-12
EXACT_TOLERANCE = 1e-12

REFERENCE_CASES: tuple[tuple[str, DecyclerOscillatorParams, list[float]], ...] = (
    (
        "HP130_HP260",
        DecyclerOscillatorParams(highpass_period1=30.0, highpass_period2=60.0),
        data.EXPECTED_HP130_HP260_VALUE,
    ),
    (
        "HP110_HP220",
        DecyclerOscillatorParams(highpass_period1=10.0, highpass_period2=20.0),
        data.EXPECTED_HP110_HP220_VALUE,
    ),
    (
        "HP120_HP240",
        DecyclerOscillatorParams(highpass_period1=20.0, highpass_period2=40.0),
        data.EXPECTED_HP120_HP240_VALUE,
    ),
    (
        "HP120_HP260",
        DecyclerOscillatorParams(highpass_period1=20.0, highpass_period2=60.0),
        data.EXPECTED_HP120_HP260_VALUE,
    ),
    (
        "HP140_HP280",
        DecyclerOscillatorParams(highpass_period1=40.0, highpass_period2=80.0),
        data.EXPECTED_HP140_HP280_VALUE,
    ),
    (
        "HP160_HP2120",
        DecyclerOscillatorParams(highpass_period1=60.0, highpass_period2=120.0),
        data.EXPECTED_HP160_HP2120_VALUE,
    ),
    (
        "HP130_5_HP260_5",
        DecyclerOscillatorParams(highpass_period1=30.5, highpass_period2=60.5),
        data.EXPECTED_HP130_5_HP260_5_VALUE,
    ),
    (
        "HP130_HP230",
        DecyclerOscillatorParams(highpass_period1=30.0, highpass_period2=30.0),
        data.EXPECTED_HP130_HP230_VALUE,
    ),
    (
        "HP160_HP230",
        DecyclerOscillatorParams(highpass_period1=60.0, highpass_period2=30.0),
        data.EXPECTED_HP160_HP230_VALUE,
    ),
    (
        "HP15_HP210",
        DecyclerOscillatorParams(highpass_period1=5.0, highpass_period2=10.0),
        data.EXPECTED_HP15_HP210_VALUE,
    ),
    (
        "HP1120_HP2252",
        DecyclerOscillatorParams(highpass_period1=120.0, highpass_period2=252.0),
        data.EXPECTED_HP1120_HP2252_VALUE,
    ),
    (
        "HP1252_HP2500",
        DecyclerOscillatorParams(highpass_period1=252.0, highpass_period2=500.0),
        data.EXPECTED_HP1252_HP2500_VALUE,
    ),
)


class TestDecyclerOscillator(unittest.TestCase):
    def _assert_close_or_nan(
        self,
        actual: float,
        expected: float,
        tolerance: float = FIXTURE_TOLERANCE,
        message: str = "",
    ) -> None:
        if math.isnan(expected):
            self.assertTrue(math.isnan(actual), message)
        else:
            self.assertTrue(math.isfinite(actual), message)
            self.assertAlmostEqual(actual, expected, delta=tolerance, msg=message)

    def test_all_twelve_reference_cases(self) -> None:
        self.assertEqual(len(data.INPUT_CLOSE), 252)
        for case_name, params, expected_values in REFERENCE_CASES:
            with self.subTest(case=case_name):
                self.assertEqual(len(expected_values), 252)
                indicator = DecyclerOscillator(params)
                self.assertEqual(indicator.warmup_bars, 2)
                self.assertFalse(indicator.is_primed())
                for bar_index, price in enumerate(data.INPUT_CLOSE):
                    actual = indicator.update(price)
                    self.assertEqual(indicator.is_primed(), bar_index >= 2)
                    if bar_index < 2:
                        self.assertTrue(math.isnan(expected_values[bar_index]))
                        self.assertTrue(math.isnan(actual))
                    else:
                        self.assertTrue(math.isfinite(expected_values[bar_index]))
                        self._assert_close_or_nan(
                            actual,
                            expected_values[bar_index],
                            FIXTURE_TOLERANCE,
                            f"{case_name} bar {bar_index}",
                        )
                self.assertEqual(indicator.samples_seen, 252)

    def test_mnemonics_metadata_and_descriptor(self) -> None:
        self.assertEqual(format_number(-0.0), "0")
        self.assertEqual(decycler_oscillator_mnemonic(), "dcclosc(30, 60)")
        self.assertEqual(
            decycler_oscillator_mnemonic(
                DecyclerOscillatorParams(
                    highpass_period1=30.0,
                    highpass_period2=60.0,
                    bar_component=DEFAULT_BAR_COMPONENT,
                    quote_component=DEFAULT_QUOTE_COMPONENT,
                    trade_component=DEFAULT_TRADE_COMPONENT,
                )
            ),
            "dcclosc(30, 60)",
        )
        self.assertEqual(
            decycler_oscillator_mnemonic(
                DecyclerOscillatorParams(highpass_period1=30.5, highpass_period2=60.5)
            ),
            "dcclosc(30.5, 60.5)",
        )
        self.assertEqual(
            decycler_oscillator_mnemonic(
                DecyclerOscillatorParams(
                    highpass_period1=30.0,
                    highpass_period2=60.0,
                    bar_component=BarComponent.MEDIAN,
                )
            ),
            "dcclosc(30, 60, hl/2)",
        )
        self.assertEqual(
            decycler_oscillator_mnemonic(
                DecyclerOscillatorParams(
                    highpass_period1=30.0,
                    highpass_period2=60.0,
                    quote_component=QuoteComponent.BID,
                )
            ),
            "dcclosc(30, 60, b)",
        )
        self.assertEqual(
            decycler_oscillator_mnemonic(
                DecyclerOscillatorParams(
                    highpass_period1=30.0,
                    highpass_period2=60.0,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "dcclosc(30, 60, v)",
        )
        self.assertEqual(
            decycler_oscillator_mnemonic(
                DecyclerOscillatorParams(
                    highpass_period1=30.0,
                    highpass_period2=60.0,
                    bar_component=BarComponent.TYPICAL,
                    quote_component=QuoteComponent.ASK,
                )
            ),
            "dcclosc(30, 60, hlc/3, a)",
        )
        self.assertEqual(
            decycler_oscillator_mnemonic(
                DecyclerOscillatorParams(
                    highpass_period1=30.0,
                    highpass_period2=60.0,
                    bar_component=BarComponent.OPEN,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "dcclosc(30, 60, o, v)",
        )
        self.assertEqual(
            decycler_oscillator_mnemonic(
                DecyclerOscillatorParams(
                    highpass_period1=30.0,
                    highpass_period2=60.0,
                    quote_component=QuoteComponent.WEIGHTED,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "dcclosc(30, 60, (bbs+aas)/(bs+as), v)",
        )

        indicator = DecyclerOscillator(default_params())
        meta = indicator.metadata()
        self.assertEqual(meta.identifier, Identifier.DECYCLER_OSCILLATOR)
        self.assertEqual(meta.mnemonic, "dcclosc(30, 60)")
        self.assertEqual(meta.description, "Decycler Oscillator dcclosc(30, 60)")
        self.assertEqual(len(meta.outputs), 1)
        self.assertEqual(meta.outputs[0].kind, int(DecyclerOscillatorOutput.VALUE))
        self.assertEqual(meta.outputs[0].shape, Shape.SCALAR)
        self.assertEqual(meta.outputs[0].mnemonic, "dcclosc(30, 60)")
        self.assertEqual(
            meta.outputs[0].description, "Decycler Oscillator dcclosc(30, 60)"
        )

        descriptor = descriptor_of(Identifier.DECYCLER_OSCILLATOR)
        self.assertEqual(descriptor.family, "John Ehlers")
        self.assertEqual(descriptor.adaptivity, Adaptivity.STATIC)
        self.assertEqual(descriptor.input_requirement, InputRequirement.SCALAR_INPUT)
        self.assertEqual(descriptor.volume_usage, VolumeUsage.NO_VOLUME)
        self.assertEqual(len(descriptor.outputs), 1)
        self.assertEqual(descriptor.outputs[0].role, Role.OSCILLATOR)
        self.assertEqual(descriptor.outputs[0].pane, Pane.OWN)

    def test_entity_routing_parity(self) -> None:
        bar_open = DecyclerOscillator(
            DecyclerOscillatorParams(bar_component=BarComponent.OPEN)
        )
        scalar_direct = DecyclerOscillator.create_default()
        quote_mid = DecyclerOscillator.create_default()
        trade_price = DecyclerOscillator.create_default()

        base_time = datetime.datetime(2024, 1, 1, tzinfo=datetime.timezone.utc)
        for bar_index in range(40):
            timestamp = base_time + datetime.timedelta(days=bar_index)
            open_price = data.INPUT_OPEN[bar_index]
            bar_entity = Bar(
                timestamp,
                open_price,
                data.INPUT_HIGH[bar_index],
                data.INPUT_LOW[bar_index],
                data.INPUT_CLOSE[bar_index],
                1000.0,
            )
            scalar_entity = Scalar(timestamp, open_price)
            quote_entity = Quote(
                timestamp, open_price - 1.0, open_price + 1.0, 10.0, 10.0
            )
            trade_entity = Trade(timestamp, open_price, 25.0)

            bar_out = bar_open.update_bar(bar_entity)
            scalar_out = scalar_direct.update_scalar(scalar_entity)
            quote_out = quote_mid.update_quote(quote_entity)
            trade_out = trade_price.update_trade(trade_entity)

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

    def test_equal_periods_antisymmetry_and_scale_equivariance(self) -> None:
        equal_ind = DecyclerOscillator(
            DecyclerOscillatorParams(highpass_period1=30.0, highpass_period2=30.0)
        )
        normal_ind = DecyclerOscillator.create_default()
        reverse_ind = DecyclerOscillator(
            DecyclerOscillatorParams(highpass_period1=60.0, highpass_period2=30.0)
        )
        scaled_ind = DecyclerOscillator.create_default()

        for price in data.INPUT_CLOSE:
            equal_out = equal_ind.update(price)
            normal_out = normal_ind.update(price)
            reverse_out = reverse_ind.update(price)
            scaled_out = scaled_ind.update(8.0 * price)

            self.assertEqual(equal_ind.state.value, 0.0)
            self.assertEqual(normal_ind.state.value, -reverse_ind.state.value)
            self._assert_close_or_nan(
                8.0 * normal_ind.state.value, scaled_ind.state.value, 1e-10
            )
            if math.isnan(normal_out):
                self.assertTrue(math.isnan(equal_out))
                self.assertTrue(math.isnan(reverse_out))
                self.assertTrue(math.isnan(scaled_out))
            else:
                self.assertEqual(equal_out, 0.0)
                self.assertEqual(normal_out, -reverse_out)
                self._assert_close_or_nan(8.0 * normal_out, scaled_out, 1e-10)

    def test_nan_invalid_overflow_reset_and_factory(self) -> None:
        subject = DecyclerOscillator.create_default()
        clean = DecyclerOscillator.create_default()
        for bar_index, price in enumerate(data.INPUT_CLOSE[:40]):
            if bar_index in (0, 1, 2, 12):
                before_state = subject.state
                nan_out = subject.update(math.nan)
                self.assertTrue(math.isnan(nan_out))
                self.assertEqual(subject.state, before_state)
            self._assert_close_or_nan(
                subject.update(price), clean.update(price), EXACT_TOLERANCE
            )

        snapshot = subject.state
        for invalid_sample in (math.inf, -math.inf, True, "100"):
            with self.assertRaises(ValueError):
                subject.update(invalid_sample)  # type: ignore[arg-type]
            self.assertEqual(subject.state, snapshot)

        overflow_ind = DecyclerOscillator(
            DecyclerOscillatorParams(highpass_period1=5.0, highpass_period2=10.0)
        )
        overflow_ind.update(1e308)
        overflow_before = overflow_ind.state
        with self.assertRaises(ValueError):
            overflow_ind.update(1e308)
        self.assertEqual(overflow_ind.state, overflow_before)

        subject.reset()
        fresh = DecyclerOscillator.create_default()
        self.assertEqual(subject.state, fresh.state)
        self.assertFalse(subject.is_primed())
        for price in data.INPUT_CLOSE[:25]:
            self._assert_close_or_nan(
                subject.update(price), fresh.update(price), EXACT_TOLERANCE
            )

        for bad_params in (
            DecyclerOscillatorParams(highpass_period1=4.0),
            DecyclerOscillatorParams(highpass_period1=4.999999),
            DecyclerOscillatorParams(highpass_period2=0.0),
            DecyclerOscillatorParams(highpass_period2=-10.0),
            DecyclerOscillatorParams(highpass_period1=math.nan),
            DecyclerOscillatorParams(highpass_period2=math.inf),
            DecyclerOscillatorParams(highpass_period1=1e300),
            DecyclerOscillatorParams(highpass_period2=1e300),
            DecyclerOscillatorParams(highpass_period1=True),  # type: ignore[arg-type]
            DecyclerOscillatorParams(highpass_period2=False),  # type: ignore[arg-type]
        ):
            with self.subTest(bad_params=bad_params), self.assertRaises(ValueError):
                DecyclerOscillator(bad_params)

        default_ind = create_indicator(Identifier.DECYCLER_OSCILLATOR)
        self.assertEqual(default_ind.metadata().mnemonic, "dcclosc(30, 60)")
        custom_ind = create_indicator(
            Identifier.DECYCLER_OSCILLATOR,
            {
                "highpassPeriod1": 30.5,
                "highpassPeriod2": 60.5,
                "barComponent": int(BarComponent.MEDIAN),
            },
        )
        self.assertEqual(custom_ind.metadata().mnemonic, "dcclosc(30.5, 60.5, hl/2)")
        for bad_dict in (
            {"unknownKey": 1},
            {"highpassPeriod1": None},
            {"highpassPeriod2": None},
            {"highpassPeriod1": True},
            {"highpassPeriod1": 4},
            {"highpassPeriod2": 4},
            {"highpassPeriod1": "30"},
        ):
            with self.subTest(bad_dict=bad_dict), self.assertRaises(ValueError):
                create_indicator(Identifier.DECYCLER_OSCILLATOR, bad_dict)


if __name__ == "__main__":
    unittest.main()
