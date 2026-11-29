"""Tests for John F. Ehlers' Ultimate Bands indicator."""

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
from py.indicators.john_ehlers.ultimate_bands import (
    UltimateBands,
    UltimateBandsOutput,
    UltimateBandsParams,
    default_params,
    format_number,
    test_testdata as data,
    ultimate_bands_band_mnemonic,
    ultimate_bands_lower_mnemonic,
    ultimate_bands_mnemonic,
    ultimate_bands_standard_deviation_mnemonic,
    ultimate_bands_upper_mnemonic,
)

FIXTURE_TOLERANCE = 5e-12

REFERENCE_CASES: tuple[
    tuple[
        str,
        UltimateBandsParams,
        list[float],
        list[float],
        list[float],
        list[float],
    ],
    ...,
] = (
    (
        "L20_M1",
        UltimateBandsParams(20, 1.0),
        data.EXPECTED_L20_M1_CENTER,
        data.EXPECTED_L20_M1_SD,
        data.EXPECTED_L20_M1_UPPER,
        data.EXPECTED_L20_M1_LOWER,
    ),
    (
        "L1_M1",
        UltimateBandsParams(1, 1.0),
        data.EXPECTED_L1_M1_CENTER,
        data.EXPECTED_L1_M1_SD,
        data.EXPECTED_L1_M1_UPPER,
        data.EXPECTED_L1_M1_LOWER,
    ),
    (
        "L2_M1",
        UltimateBandsParams(2, 1.0),
        data.EXPECTED_L2_M1_CENTER,
        data.EXPECTED_L2_M1_SD,
        data.EXPECTED_L2_M1_UPPER,
        data.EXPECTED_L2_M1_LOWER,
    ),
    (
        "L3_M1",
        UltimateBandsParams(3, 1.0),
        data.EXPECTED_L3_M1_CENTER,
        data.EXPECTED_L3_M1_SD,
        data.EXPECTED_L3_M1_UPPER,
        data.EXPECTED_L3_M1_LOWER,
    ),
    (
        "L5_M1",
        UltimateBandsParams(5, 1.0),
        data.EXPECTED_L5_M1_CENTER,
        data.EXPECTED_L5_M1_SD,
        data.EXPECTED_L5_M1_UPPER,
        data.EXPECTED_L5_M1_LOWER,
    ),
    (
        "L8_M1",
        UltimateBandsParams(8, 1.0),
        data.EXPECTED_L8_M1_CENTER,
        data.EXPECTED_L8_M1_SD,
        data.EXPECTED_L8_M1_UPPER,
        data.EXPECTED_L8_M1_LOWER,
    ),
    (
        "L40_M1",
        UltimateBandsParams(40, 1.0),
        data.EXPECTED_L40_M1_CENTER,
        data.EXPECTED_L40_M1_SD,
        data.EXPECTED_L40_M1_UPPER,
        data.EXPECTED_L40_M1_LOWER,
    ),
    (
        "L60_M1",
        UltimateBandsParams(60, 1.0),
        data.EXPECTED_L60_M1_CENTER,
        data.EXPECTED_L60_M1_SD,
        data.EXPECTED_L60_M1_UPPER,
        data.EXPECTED_L60_M1_LOWER,
    ),
    (
        "L252_M1",
        UltimateBandsParams(252, 1.0),
        data.EXPECTED_L252_M1_CENTER,
        data.EXPECTED_L252_M1_SD,
        data.EXPECTED_L252_M1_UPPER,
        data.EXPECTED_L252_M1_LOWER,
    ),
    (
        "L20_M0",
        UltimateBandsParams(20, 0.0),
        data.EXPECTED_L20_M0_CENTER,
        data.EXPECTED_L20_M0_SD,
        data.EXPECTED_L20_M0_UPPER,
        data.EXPECTED_L20_M0_LOWER,
    ),
    (
        "L20_M0_5",
        UltimateBandsParams(20, 0.5),
        data.EXPECTED_L20_M0_5_CENTER,
        data.EXPECTED_L20_M0_5_SD,
        data.EXPECTED_L20_M0_5_UPPER,
        data.EXPECTED_L20_M0_5_LOWER,
    ),
    (
        "L20_M2",
        UltimateBandsParams(20, 2.0),
        data.EXPECTED_L20_M2_CENTER,
        data.EXPECTED_L20_M2_SD,
        data.EXPECTED_L20_M2_UPPER,
        data.EXPECTED_L20_M2_LOWER,
    ),
)


class TestUltimateBands(unittest.TestCase):
    """Comprehensive streaming, contract, and fixture tests for UltimateBands."""

    def _assert_scalar(self, actual: float, expected: float, label: str) -> None:
        if math.isnan(expected):
            self.assertTrue(math.isnan(actual), f"{label}: expected NaN, got {actual}")
        else:
            self.assertAlmostEqual(
                actual,
                expected,
                delta=FIXTURE_TOLERANCE,
                msg=label,
            )

    def test_all_twelve_reference_cases(self) -> None:
        self.assertEqual(len(data.INPUT_CLOSE), 252)
        for (
            name,
            parameters,
            expected_center,
            expected_sd,
            expected_upper,
            expected_lower,
        ) in REFERENCE_CASES:
            with self.subTest(case=name):
                indicator = UltimateBands(parameters)
                self.assertEqual(indicator.warmup_bars, parameters.length - 1)
                for bar_index, close in enumerate(data.INPUT_CLOSE):
                    computed = indicator.update(close)
                    self.assertEqual(
                        indicator.is_primed(),
                        bar_index >= parameters.length - 1,
                    )
                    self._assert_scalar(
                        computed.center,
                        expected_center[bar_index],
                        f"{name} center[{bar_index}]",
                    )
                    self._assert_scalar(
                        computed.standard_deviation,
                        expected_sd[bar_index],
                        f"{name} sd[{bar_index}]",
                    )
                    self._assert_scalar(
                        computed.upper,
                        expected_upper[bar_index],
                        f"{name} upper[{bar_index}]",
                    )
                    self._assert_scalar(
                        computed.lower,
                        expected_lower[bar_index],
                        f"{name} lower[{bar_index}]",
                    )

    def test_mnemonics_and_component_combinations(self) -> None:
        self.assertEqual(format_number(-0.0), "0")
        self.assertEqual(ultimate_bands_mnemonic(), "ulb(20, 1)")
        self.assertEqual(ultimate_bands_standard_deviation_mnemonic(), "ulb-sd(20, 1)")
        self.assertEqual(ultimate_bands_upper_mnemonic(), "ulb-upper(20, 1)")
        self.assertEqual(ultimate_bands_lower_mnemonic(), "ulb-lower(20, 1)")
        self.assertEqual(ultimate_bands_band_mnemonic(), "ulb-band(20, 1)")

        self.assertEqual(
            ultimate_bands_mnemonic(UltimateBandsParams(20, 0.5)),
            "ulb(20, 0.5)",
        )
        self.assertEqual(
            ultimate_bands_mnemonic(UltimateBandsParams(20, -0.0)),
            "ulb(20, 0)",
        )
        self.assertEqual(
            ultimate_bands_mnemonic(
                UltimateBandsParams(20, 1.0, bar_component=BarComponent.MEDIAN)
            ),
            "ulb(20, 1, hl/2)",
        )
        self.assertEqual(
            ultimate_bands_mnemonic(
                UltimateBandsParams(20, 1.0, quote_component=QuoteComponent.BID)
            ),
            "ulb(20, 1, b)",
        )
        self.assertEqual(
            ultimate_bands_mnemonic(
                UltimateBandsParams(20, 1.0, trade_component=TradeComponent.VOLUME)
            ),
            "ulb(20, 1, v)",
        )
        self.assertEqual(
            ultimate_bands_mnemonic(
                UltimateBandsParams(
                    20,
                    1.0,
                    bar_component=BarComponent.HIGH,
                    quote_component=QuoteComponent.ASK,
                )
            ),
            "ulb(20, 1, h, a)",
        )
        self.assertEqual(
            ultimate_bands_mnemonic(
                UltimateBandsParams(
                    20,
                    1.0,
                    bar_component=BarComponent.LOW,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "ulb(20, 1, l, v)",
        )
        self.assertEqual(
            ultimate_bands_mnemonic(
                UltimateBandsParams(
                    20,
                    1.0,
                    quote_component=QuoteComponent.WEIGHTED_MID,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "ulb(20, 1, (bas+abs)/(bs+as), v)",
        )

    def test_metadata_and_descriptor(self) -> None:
        indicator = UltimateBands.create_default()
        meta = indicator.metadata()
        self.assertEqual(meta.identifier, Identifier.ULTIMATE_BANDS)
        self.assertEqual(meta.mnemonic, "ulb(20, 1)")
        self.assertEqual(meta.description, "Ultimate Bands ulb(20, 1)")
        self.assertEqual(len(meta.outputs), 5)

        expected_mnemonics = [
            "ulb(20, 1)",
            "ulb-sd(20, 1)",
            "ulb-upper(20, 1)",
            "ulb-lower(20, 1)",
            "ulb-band(20, 1)",
        ]
        expected_shapes = [
            Shape.SCALAR,
            Shape.SCALAR,
            Shape.SCALAR,
            Shape.SCALAR,
            Shape.BAND,
        ]
        for position in range(5):
            self.assertEqual(meta.outputs[position].kind, position)
            self.assertEqual(meta.outputs[position].shape, expected_shapes[position])
            self.assertEqual(meta.outputs[position].mnemonic, expected_mnemonics[position])

        descriptor = descriptor_of(Identifier.ULTIMATE_BANDS)
        self.assertIsNotNone(descriptor)
        assert descriptor is not None
        self.assertEqual(descriptor.family, "John Ehlers")
        self.assertEqual(descriptor.adaptivity, Adaptivity.STATIC)
        self.assertEqual(descriptor.input_requirement, InputRequirement.SCALAR_INPUT)
        self.assertEqual(descriptor.volume_usage, VolumeUsage.NO_VOLUME)
        self.assertEqual(descriptor.outputs[0].role, Role.SMOOTHER)
        self.assertEqual(descriptor.outputs[0].pane, Pane.PRICE)
        self.assertEqual(descriptor.outputs[1].role, Role.VOLATILITY)
        self.assertEqual(descriptor.outputs[1].pane, Pane.OWN)
        self.assertEqual(descriptor.outputs[2].role, Role.ENVELOPE)
        self.assertEqual(descriptor.outputs[2].pane, Pane.PRICE)
        self.assertEqual(descriptor.outputs[3].role, Role.ENVELOPE)
        self.assertEqual(descriptor.outputs[3].pane, Pane.PRICE)
        self.assertEqual(descriptor.outputs[4].role, Role.ENVELOPE)
        self.assertEqual(descriptor.outputs[4].pane, Pane.PRICE)
        self.assertEqual(UltimateBandsOutput.BAND, 4)

    def test_passthrough_residuals_and_rms_about_zero(self) -> None:
        for window_length in (1, 2, 3):
            indicator = UltimateBands(UltimateBandsParams(length=window_length))
            outputs = [indicator.update(sample) for sample in (10.0, 12.0, 11.0)[:window_length]]
            self.assertEqual(outputs[-1].standard_deviation, 0.0)
            self.assertEqual(outputs[-1].upper, outputs[-1].center)
            self.assertEqual(outputs[-1].lower, outputs[-1].center)

        step_prices = [0.0] * 3 + [100.0] * 10
        indicator = UltimateBands(UltimateBandsParams(length=5))
        rows = [indicator.update(price) for price in step_prices]
        residuals = [step_prices[k] - rows[k].center for k in range(5)]
        residual_mean = sum(residuals) / 5.0
        rms = math.sqrt(sum(item * item for item in residuals) / 5.0)
        centered_stdev = math.sqrt(
            sum((item - residual_mean) ** 2 for item in residuals) / 5.0
        )
        self.assertGreater(abs(residual_mean), 0.01)
        self.assertAlmostEqual(rows[4].standard_deviation, rms, delta=1e-12)
        self.assertGreater(abs(rms - centered_stdev), 0.01)

    def test_conditional_zero_sum_retains_previous_sd(self) -> None:
        indicator = UltimateBands(UltimateBandsParams(length=1, num_standard_deviations=1.0))
        first = indicator.update(10.0)
        self.assertEqual(first.standard_deviation, 0.0)
        indicator.update(10.0)
        indicator.update(10.0)
        impulse = indicator.update(20.0)
        self.assertGreater(impulse.standard_deviation, 0.0)

        # Solve for exact fixed-point price on bar 4 so sample - center == 0.0
        state = indicator.state
        fixed_point_price = (
            (2.0 * indicator._c1 - indicator._c2) * state.price1
            - (indicator._c1 + indicator._c3) * state.price2
            + indicator._c2 * state.output1
            + indicator._c3 * state.output2
        ) / indicator._c1
        retained = indicator.update(fixed_point_price)
        if retained.center == fixed_point_price:
            self.assertEqual(retained.standard_deviation, impulse.standard_deviation)

    def test_nan_inf_invalid_params_and_reset(self) -> None:
        for invalid_length in (0, -1, 1.5, 20.0, True, False, "20"):
            with self.assertRaises(ValueError):
                UltimateBands(UltimateBandsParams(length=invalid_length))  # type: ignore[arg-type]

        for invalid_scale in (-0.1, math.nan, math.inf, -math.inf, True, "1"):
            with self.assertRaises(ValueError):
                UltimateBands(UltimateBandsParams(num_standard_deviations=invalid_scale))  # type: ignore[arg-type]

        first = UltimateBands(default_params())
        second = UltimateBands(default_params())
        for price in data.INPUT_CLOSE[:25]:
            first.update(price)
            second.update(price)

        missing = first.update(math.nan)
        self.assertTrue(math.isnan(missing.center))
        self.assertTrue(math.isnan(missing.standard_deviation))
        self.assertEqual(first.samples_seen, second.samples_seen)

        for bad_sample in (math.inf, -math.inf, True, "100"):
            with self.assertRaises(ValueError):
                first.update(bad_sample)  # type: ignore[arg-type]

        next_first = first.update(data.INPUT_CLOSE[25])
        next_second = second.update(data.INPUT_CLOSE[25])
        self.assertEqual(next_first, next_second)

        first.reset()
        self.assertFalse(first.is_primed())
        self.assertEqual(first.samples_seen, 0)
        self.assertTrue(math.isnan(first.center))
        replayed = [first.update(price) for price in data.INPUT_CLOSE]
        fresh = UltimateBands(default_params())
        expected = [fresh.update(price) for price in data.INPUT_CLOSE]
        self.assertEqual(replayed, expected)

    def test_entity_updates_and_factory(self) -> None:
        timestamp = datetime.datetime(2024, 5, 1, tzinfo=datetime.timezone.utc)
        indicator = UltimateBands(
            UltimateBandsParams(
                length=3,
                num_standard_deviations=1.0,
                bar_component=BarComponent.MEDIAN,
                quote_component=QuoteComponent.MID,
                trade_component=TradeComponent.PRICE,
            )
        )
        bar0 = Bar(
            time=timestamp,
            open=data.INPUT_OPEN[0],
            high=data.INPUT_HIGH[0],
            low=data.INPUT_LOW[0],
            close=data.INPUT_CLOSE[0],
            volume=1000.0,
        )
        out0 = indicator.update_bar(bar0)
        self.assertEqual(len(out0), 5)
        self.assertIsInstance(out0[4], Band)
        self.assertTrue(out0[4].is_empty())

        quote1 = Quote(
            time=timestamp,
            bid_price=99.0,
            ask_price=101.0,
            bid_size=10.0,
            ask_size=10.0,
        )
        out1 = indicator.update_quote(quote1)
        self.assertTrue(out1[4].is_empty())

        trade2 = Trade(time=timestamp, price=102.0, volume=50.0)
        out2 = indicator.update_trade(trade2)
        self.assertFalse(out2[4].is_empty())
        self.assertEqual(out2[4].lower, out2[3].value)
        self.assertEqual(out2[4].upper, out2[2].value)

        scalar3 = Scalar(time=timestamp, value=105.0)
        out3 = indicator.update_scalar(scalar3)
        self.assertFalse(out3[4].is_empty())
        self.assertLessEqual(out3[4].lower, out3[4].upper)

        created_default = create_indicator(Identifier.ULTIMATE_BANDS, None)
        self.assertEqual(created_default.metadata().mnemonic, "ulb(20, 1)")

        created_zero_width = create_indicator(
            Identifier.ULTIMATE_BANDS,
            {"length": 10, "numStandardDeviations": 0.0, "barComponent": 5},
        )
        self.assertEqual(created_zero_width.metadata().mnemonic, "ulb(10, 0, hl/2)")

        with self.assertRaises(ValueError):
            create_indicator(Identifier.ULTIMATE_BANDS, {"unknown": 1})
        with self.assertRaises(ValueError):
            create_indicator(
                Identifier.ULTIMATE_BANDS,
                {"numStandardDeviations": 1.0, "num_standard_deviations": 1.0},
            )


if __name__ == "__main__":
    unittest.main()
