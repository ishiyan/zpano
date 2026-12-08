"""Tests for John F. Ehlers' Jack and Jill (JNJ) indicator."""

from __future__ import annotations

import datetime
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
from py.indicators.core.outputs.band import Band
from py.indicators.core.outputs.shape import Shape
from py.indicators.core.pane import Pane
from py.indicators.core.role import Role
from py.indicators.core.volume_usage import VolumeUsage
from py.indicators.factory.factory import create_indicator
from py.indicators.john_ehlers.jack_and_jill import (
    JackAndJill,
    JackAndJillOutput,
    JackAndJillParams,
    default_params,
    format_number,
    jack_and_jill_band_mnemonic,
    jack_and_jill_jill_mnemonic,
    jack_and_jill_mnemonic,
    jack_and_jill_osc_mnemonic,
    test_testdata as data,
)

FIXTURE_TOLERANCE = 1e-13

REFERENCE_CASES: tuple[
    tuple[
        str,
        JackAndJillParams,
        list[float],
        list[float],
        list[float],
    ],
    ...,
] = (
    ("P20_R81", JackAndJillParams(20.0, 81), data.EXPECTED_P20_R81_JACK, data.EXPECTED_P20_R81_JILL, data.EXPECTED_P20_R81_OSC),
    ("P2_R81", JackAndJillParams(2.0, 81), data.EXPECTED_P2_R81_JACK, data.EXPECTED_P2_R81_JILL, data.EXPECTED_P2_R81_OSC),
    ("P4_R81", JackAndJillParams(4.0, 81), data.EXPECTED_P4_R81_JACK, data.EXPECTED_P4_R81_JILL, data.EXPECTED_P4_R81_OSC),
    ("P7_5_R15", JackAndJillParams(7.5, 15), data.EXPECTED_P7_5_R15_JACK, data.EXPECTED_P7_5_R15_JILL, data.EXPECTED_P7_5_R15_OSC),
    ("P10_R81", JackAndJillParams(10.0, 81), data.EXPECTED_P10_R81_JACK, data.EXPECTED_P10_R81_JILL, data.EXPECTED_P10_R81_OSC),
    ("P12_R81", JackAndJillParams(12.0, 81), data.EXPECTED_P12_R81_JACK, data.EXPECTED_P12_R81_JILL, data.EXPECTED_P12_R81_OSC),
    ("P12_5_R81", JackAndJillParams(12.5, 81), data.EXPECTED_P12_5_R81_JACK, data.EXPECTED_P12_5_R81_JILL, data.EXPECTED_P12_5_R81_OSC),
    ("P14_R20", JackAndJillParams(14.0, 20), data.EXPECTED_P14_R20_JACK, data.EXPECTED_P14_R20_JILL, data.EXPECTED_P14_R20_OSC),
    ("P30_R81", JackAndJillParams(30.0, 81), data.EXPECTED_P30_R81_JACK, data.EXPECTED_P30_R81_JILL, data.EXPECTED_P30_R81_OSC),
    ("P40_R81", JackAndJillParams(40.0, 81), data.EXPECTED_P40_R81_JACK, data.EXPECTED_P40_R81_JILL, data.EXPECTED_P40_R81_OSC),
    ("P60_R81", JackAndJillParams(60.0, 81), data.EXPECTED_P60_R81_JACK, data.EXPECTED_P60_R81_JILL, data.EXPECTED_P60_R81_OSC),
    ("P120_R81", JackAndJillParams(120.0, 81), data.EXPECTED_P120_R81_JACK, data.EXPECTED_P120_R81_JILL, data.EXPECTED_P120_R81_OSC),
    ("P20_R1", JackAndJillParams(20.0, 1), data.EXPECTED_P20_R1_JACK, data.EXPECTED_P20_R1_JILL, data.EXPECTED_P20_R1_OSC),
    ("P20_R2", JackAndJillParams(20.0, 2), data.EXPECTED_P20_R2_JACK, data.EXPECTED_P20_R2_JILL, data.EXPECTED_P20_R2_OSC),
    ("P20_R10", JackAndJillParams(20.0, 10), data.EXPECTED_P20_R10_JACK, data.EXPECTED_P20_R10_JILL, data.EXPECTED_P20_R10_OSC),
    ("P20_R20", JackAndJillParams(20.0, 20), data.EXPECTED_P20_R20_JACK, data.EXPECTED_P20_R20_JILL, data.EXPECTED_P20_R20_OSC),
    ("P20_R50", JackAndJillParams(20.0, 50), data.EXPECTED_P20_R50_JACK, data.EXPECTED_P20_R50_JILL, data.EXPECTED_P20_R50_OSC),
    ("P20_R120", JackAndJillParams(20.0, 120), data.EXPECTED_P20_R120_JACK, data.EXPECTED_P20_R120_JILL, data.EXPECTED_P20_R120_OSC),
    ("P20_R251", JackAndJillParams(20.0, 251), data.EXPECTED_P20_R251_JACK, data.EXPECTED_P20_R251_JILL, data.EXPECTED_P20_R251_OSC),
    ("P20_R252", JackAndJillParams(20.0, 252), data.EXPECTED_P20_R252_JACK, data.EXPECTED_P20_R252_JILL, data.EXPECTED_P20_R252_OSC),
)


class TestJackAndJill(unittest.TestCase):
    def _assert_close_or_nan(
        self, actual: float, expected: float, label: str
    ) -> None:
        if math.isnan(expected):
            self.assertTrue(
                math.isnan(actual), f"{label}: expected NaN, got {actual}"
            )
            return
        self.assertFalse(
            math.isnan(actual), f"{label}: expected {expected}, got NaN"
        )
        scale = max(1.0, abs(expected))
        self.assertLessEqual(
            abs(actual - expected),
            FIXTURE_TOLERANCE * scale,
            f"{label}: expected {expected}, got {actual} (diff {abs(actual - expected)})",
        )

    def test_all_twenty_reference_cases(self) -> None:
        self.assertEqual(len(data.INPUT_CLOSE), 252)
        for case_name, params, exp_jack, exp_jill, exp_osc in REFERENCE_CASES:
            with self.subTest(case=case_name):
                indicator = JackAndJill(params)
                self.assertEqual(indicator.warmup_bars, params.rms_length)
                for bar_index, sample in enumerate(data.INPUT_CLOSE):
                    computed = indicator.update(sample)
                    self._assert_close_or_nan(
                        computed.jack, exp_jack[bar_index], f"{case_name}[{bar_index}].jack"
                    )
                    self._assert_close_or_nan(
                        computed.jill, exp_jill[bar_index], f"{case_name}[{bar_index}].jill"
                    )
                    self._assert_close_or_nan(
                        computed.osc, exp_osc[bar_index], f"{case_name}[{bar_index}].osc"
                    )
                    self.assertEqual(
                        indicator.is_primed(), bar_index >= params.rms_length
                    )

    def test_metadata_descriptor_and_mnemonics(self) -> None:
        self.assertEqual(format_number(-0.0), "0")
        self.assertEqual(format_number(20.0), "20")
        self.assertEqual(format_number(7.5), "7.5")
        self.assertEqual(jack_and_jill_mnemonic(), "jnj(20, 81)")
        self.assertEqual(jack_and_jill_jill_mnemonic(), "jnj-jill(20, 81)")
        self.assertEqual(jack_and_jill_osc_mnemonic(), "jnj-osc(20, 81)")
        self.assertEqual(jack_and_jill_band_mnemonic(), "jnj-band(20, 81)")

        custom = JackAndJillParams(
            period0=12.5,
            rms_length=20,
            bar_component=BarComponent.MEDIAN,
            quote_component=QuoteComponent.WEIGHTED,
            trade_component=TradeComponent.VOLUME,
        )
        self.assertEqual(
            jack_and_jill_mnemonic(custom),
            "jnj(12.5, 20, hl/2, (bbs+aas)/(bs+as), v)",
        )

        indicator = JackAndJill.create_default()
        meta = indicator.metadata()
        self.assertEqual(meta.identifier, Identifier.JACK_AND_JILL)
        self.assertEqual(meta.mnemonic, "jnj(20, 81)")
        self.assertEqual(meta.description, "Jack and Jill jnj(20, 81)")
        self.assertEqual(len(meta.outputs), 4)
        self.assertEqual(meta.outputs[0].kind, int(JackAndJillOutput.JACK))
        self.assertEqual(meta.outputs[0].shape, Shape.SCALAR)
        self.assertEqual(meta.outputs[0].mnemonic, "jnj(20, 81)")
        self.assertEqual(meta.outputs[1].kind, int(JackAndJillOutput.JILL))
        self.assertEqual(meta.outputs[1].shape, Shape.SCALAR)
        self.assertEqual(meta.outputs[1].mnemonic, "jnj-jill(20, 81)")
        self.assertEqual(
            meta.outputs[1].description,
            "Jack and Jill contra-adaptive smoother jnj-jill(20, 81)",
        )
        self.assertEqual(meta.outputs[2].kind, int(JackAndJillOutput.OSC))
        self.assertEqual(meta.outputs[2].shape, Shape.SCALAR)
        self.assertEqual(meta.outputs[2].mnemonic, "jnj-osc(20, 81)")
        self.assertEqual(
            meta.outputs[2].description,
            "Jack and Jill oscillator jnj-osc(20, 81)",
        )
        self.assertEqual(meta.outputs[3].kind, int(JackAndJillOutput.BAND))
        self.assertEqual(meta.outputs[3].shape, Shape.BAND)
        self.assertEqual(meta.outputs[3].mnemonic, "jnj-band(20, 81)")
        self.assertEqual(
            meta.outputs[3].description,
            "Jack and Jill band jnj-band(20, 81)",
        )

        descriptor = descriptor_of(Identifier.JACK_AND_JILL)
        self.assertIsNotNone(descriptor)
        assert descriptor is not None
        self.assertEqual(descriptor.family, "John Ehlers")
        self.assertEqual(descriptor.adaptivity, Adaptivity.ADAPTIVE)
        self.assertEqual(descriptor.input_requirement, InputRequirement.SCALAR_INPUT)
        self.assertEqual(descriptor.volume_usage, VolumeUsage.NO_VOLUME)
        self.assertEqual(len(descriptor.outputs), 4)
        self.assertEqual(descriptor.outputs[0].role, Role.SMOOTHER)
        self.assertEqual(descriptor.outputs[0].pane, Pane.PRICE)
        self.assertEqual(descriptor.outputs[1].role, Role.SMOOTHER)
        self.assertEqual(descriptor.outputs[1].pane, Pane.PRICE)
        self.assertEqual(descriptor.outputs[2].role, Role.OSCILLATOR)
        self.assertEqual(descriptor.outputs[2].pane, Pane.OWN)
        self.assertEqual(descriptor.outputs[3].role, Role.ENVELOPE)
        self.assertEqual(descriptor.outputs[3].pane, Pane.PRICE)

    def test_entity_updates_and_band_envelope(self) -> None:
        base_time = datetime.datetime(2026, 1, 1, tzinfo=datetime.timezone.utc)
        bar_indicator = JackAndJill(
            JackAndJillParams(period0=7.5, rms_length=15)
        )
        scalar_indicator = JackAndJill(
            JackAndJillParams(period0=7.5, rms_length=15)
        )
        quote_indicator = JackAndJill(
            JackAndJillParams(
                period0=7.5, rms_length=15, quote_component=QuoteComponent.MID
            )
        )
        trade_indicator = JackAndJill(
            JackAndJillParams(
                period0=7.5, rms_length=15, trade_component=TradeComponent.PRICE
            )
        )

        for bar_index in range(40):
            timestamp = base_time + datetime.timedelta(days=bar_index)
            close_price = data.INPUT_CLOSE[bar_index]
            bar_sample = Bar(
                timestamp,
                data.INPUT_OPEN[bar_index],
                data.INPUT_HIGH[bar_index],
                data.INPUT_LOW[bar_index],
                close_price,
                1000.0,
            )
            bar_outputs = bar_indicator.update_bar(bar_sample)
            scalar_outputs = scalar_indicator.update_scalar(
                Scalar(timestamp, close_price)
            )
            quote_outputs = quote_indicator.update_quote(
                Quote(timestamp, close_price - 0.5, close_price + 0.5, 10.0, 10.0)
            )
            trade_outputs = trade_indicator.update_trade(
                Trade(timestamp, close_price, 50.0)
            )

            self.assertEqual(len(bar_outputs), 4)
            band_item = bar_outputs[3]
            self.assertIsInstance(band_item, Band)
            assert isinstance(band_item, Band)

            if bar_index < 15:
                self.assertTrue(band_item.is_empty())
            else:
                expected_jack = data.EXPECTED_P7_5_R15_JACK[bar_index]
                expected_jill = data.EXPECTED_P7_5_R15_JILL[bar_index]
                self.assertFalse(band_item.is_empty())
                self.assertAlmostEqual(
                    band_item.lower, min(expected_jack, expected_jill), places=13
                )
                self.assertAlmostEqual(
                    band_item.upper, max(expected_jack, expected_jill), places=13
                )

            for channel in range(3):
                bar_scalar = bar_outputs[channel]
                scalar_val = scalar_outputs[channel]
                quote_val = quote_outputs[channel]
                trade_val = trade_outputs[channel]
                assert isinstance(bar_scalar, Scalar)
                assert isinstance(scalar_val, Scalar)
                assert isinstance(quote_val, Scalar)
                assert isinstance(trade_val, Scalar)
                self._assert_close_or_nan(
                    scalar_val.value, bar_scalar.value, f"scalar[{bar_index}][{channel}]"
                )
                self._assert_close_or_nan(
                    quote_val.value, bar_scalar.value, f"quote[{bar_index}][{channel}]"
                )
                self._assert_close_or_nan(
                    trade_val.value, bar_scalar.value, f"trade[{bar_index}][{channel}]"
                )

    def test_nan_invariance_invalid_samples_and_reset(self) -> None:
        indicator = JackAndJill(default_params())
        for sample in data.INPUT_CLOSE[:90]:
            indicator.update(sample)
        snapshot = indicator.state()
        last = indicator.output

        nan_result = indicator.update(math.nan)
        self.assertTrue(math.isnan(nan_result.jack))
        self.assertTrue(math.isnan(nan_result.jill))
        self.assertTrue(math.isnan(nan_result.osc))
        self.assertEqual(indicator.state(), snapshot)
        self.assertEqual(indicator.output, last)

        for bad_sample in (math.inf, -math.inf, True, False, "100.0", None):
            with self.assertRaises(ValueError):
                indicator.update(bad_sample)  # type: ignore[arg-type]
            self.assertEqual(indicator.state(), snapshot)

        indicator.reset()
        self.assertFalse(indicator.is_primed())
        self.assertEqual(indicator.samples_seen, 0)
        for bar_index, sample in enumerate(data.INPUT_CLOSE):
            replayed = indicator.update(sample)
            self._assert_close_or_nan(
                replayed.jack, data.EXPECTED_P20_R81_JACK[bar_index], f"replay[{bar_index}].jack"
            )

    def test_parameter_validation_and_factory(self) -> None:
        for bad_params in (
            JackAndJillParams(period0=1.999),
            JackAndJillParams(period0=math.nan),
            JackAndJillParams(period0=math.inf),
            JackAndJillParams(period0=True),  # type: ignore[arg-type]
            JackAndJillParams(rms_length=0),
            JackAndJillParams(rms_length=-5),
            JackAndJillParams(rms_length=1.5),  # type: ignore[arg-type]
            JackAndJillParams(rms_length=True),  # type: ignore[arg-type]
        ):
            with self.assertRaises(ValueError):
                JackAndJill(bad_params)

        default_inst = create_indicator(Identifier.JACK_AND_JILL, {})
        self.assertEqual(default_inst.metadata().mnemonic, "jnj(20, 81)")

        custom_inst = create_indicator(
            Identifier.JACK_AND_JILL,
            {"period0": 12.5, "rmsLength": 20, "barComponent": 5},
        )
        self.assertEqual(custom_inst.metadata().mnemonic, "jnj(12.5, 20, hl/2)")

        for bad_dict in (
            {"unknown": 1},
            {"period0": None},
            {"rmsLength": 20, "rms_length": 20},
            {"period0": 1.5},
            {"rmsLength": 0},
        ):
            with self.assertRaises(ValueError):
                create_indicator(Identifier.JACK_AND_JILL, bad_dict)

    def test_flat_series_relaxation_and_overflow_rollback(self) -> None:
        flat_indicator = JackAndJill(JackAndJillParams(period0=20.0, rms_length=5))
        for bar_index in range(20):
            computed = flat_indicator.update(100.0)
            if bar_index >= 5:
                self.assertEqual(computed.jack, 100.0)
                self.assertEqual(computed.jill, 100.0)
                self.assertEqual(computed.osc, 0.0)
                self.assertEqual(flat_indicator.jack_period, 20.0)
                self.assertEqual(flat_indicator.jill_period, 20.0)

        step_indicator = JackAndJill(JackAndJillParams(period0=4.0, rms_length=1))
        step_indicator.update(100.0)
        step_indicator.update(110.0)
        self.assertEqual(step_indicator.jack_period, 2.0)
        self.assertEqual(step_indicator.jill_period, 9.0)
        step_indicator.update(110.0)
        self.assertEqual(step_indicator.jack_period, 4.0)
        self.assertEqual(step_indicator.jill_period, 4.0)

        overflow_indicator = JackAndJill(JackAndJillParams(period0=20.0, rms_length=1))
        overflow_indicator.update(1e200)
        snapshot = overflow_indicator.state()
        with self.assertRaises(ValueError):
            overflow_indicator.update(-1e200)
        self.assertEqual(overflow_indicator.state(), snapshot)
        with self.assertRaises(ValueError):
            overflow_indicator.update(-1e308)
        self.assertEqual(overflow_indicator.state(), snapshot)


if __name__ == "__main__":
    unittest.main()
