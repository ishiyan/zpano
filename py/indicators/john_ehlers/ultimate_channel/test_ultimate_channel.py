"""Unit tests for Ehlers' Ultimate Channel indicator."""

from __future__ import annotations

import datetime
import math
import unittest

from ....entities.bar import Bar
from ....entities.bar_component import BarComponent
from ....entities.quote import Quote
from ....entities.quote_component import QuoteComponent
from ....entities.scalar import Scalar
from ....entities.trade import Trade
from ....entities.trade_component import TradeComponent
from ...core.adaptivity import Adaptivity
from ...core.descriptors import descriptor_of
from ...core.identifier import Identifier
from ...core.input_requirement import InputRequirement
from ...core.outputs.band import Band
from ...core.outputs.shape import Shape
from ...core.pane import Pane
from ...core.role import Role
from ...core.volume_usage import VolumeUsage
from ...factory.factory import create_indicator
from . import (
    ChannelOutput,
    Output,
    UltimateChannel,
    UltimateChannelOutput,
    UltimateChannelParams,
    default_params,
    ultimate_channel_band_mnemonic,
    ultimate_channel_lower_mnemonic,
    ultimate_channel_mnemonic,
    ultimate_channel_smoothed_true_range_mnemonic,
    ultimate_channel_upper_mnemonic,
)
from . import test_testdata as td

FIXTURE_TOLERANCE: float = 5e-12


class TestUltimateChannel(unittest.TestCase):
    """Tests for UltimateChannel across reference fixtures and edge cases."""

    def _assert_series(
        self,
        actual: list[float],
        expected: list[float],
        label: str,
        tolerance: float = FIXTURE_TOLERANCE,
    ) -> None:
        self.assertEqual(len(actual), len(expected), f"{label}: length mismatch")
        for bar_index, (got, want) in enumerate(zip(actual, expected)):
            if math.isnan(want):
                self.assertTrue(
                    math.isnan(got),
                    f"{label}[{bar_index}]: expected NaN, got {got!r}",
                )
            else:
                self.assertTrue(
                    math.isfinite(got) and abs(got - want) <= tolerance,
                    f"{label}[{bar_index}]: expected {want!r}, got {got!r} (diff={abs(got - want):.3e})",
                )

    def test_reference_cases(self) -> None:
        cases = [
            (
                "L20_S20_M1",
                UltimateChannelParams(20.0, 20.0, 1.0),
                td.EXPECTED_L20_S20_M1_CENTER,
                td.EXPECTED_L20_S20_M1_STR,
                td.EXPECTED_L20_S20_M1_UPPER,
                td.EXPECTED_L20_S20_M1_LOWER,
            ),
            (
                "L1_S1_M1",
                UltimateChannelParams(1.0, 1.0, 1.0),
                td.EXPECTED_L1_S1_M1_CENTER,
                td.EXPECTED_L1_S1_M1_STR,
                td.EXPECTED_L1_S1_M1_UPPER,
                td.EXPECTED_L1_S1_M1_LOWER,
            ),
            (
                "L2_S2_M1",
                UltimateChannelParams(2.0, 2.0, 1.0),
                td.EXPECTED_L2_S2_M1_CENTER,
                td.EXPECTED_L2_S2_M1_STR,
                td.EXPECTED_L2_S2_M1_UPPER,
                td.EXPECTED_L2_S2_M1_LOWER,
            ),
            (
                "L3_S3_M1",
                UltimateChannelParams(3.0, 3.0, 1.0),
                td.EXPECTED_L3_S3_M1_CENTER,
                td.EXPECTED_L3_S3_M1_STR,
                td.EXPECTED_L3_S3_M1_UPPER,
                td.EXPECTED_L3_S3_M1_LOWER,
            ),
            (
                "L5_S5_M1",
                UltimateChannelParams(5.0, 5.0, 1.0),
                td.EXPECTED_L5_S5_M1_CENTER,
                td.EXPECTED_L5_S5_M1_STR,
                td.EXPECTED_L5_S5_M1_UPPER,
                td.EXPECTED_L5_S5_M1_LOWER,
            ),
            (
                "L10_5_S10_5_M1",
                UltimateChannelParams(10.5, 10.5, 1.0),
                td.EXPECTED_L10_5_S10_5_M1_CENTER,
                td.EXPECTED_L10_5_S10_5_M1_STR,
                td.EXPECTED_L10_5_S10_5_M1_UPPER,
                td.EXPECTED_L10_5_S10_5_M1_LOWER,
            ),
            (
                "L40_S40_M1",
                UltimateChannelParams(40.0, 40.0, 1.0),
                td.EXPECTED_L40_S40_M1_CENTER,
                td.EXPECTED_L40_S40_M1_STR,
                td.EXPECTED_L40_S40_M1_UPPER,
                td.EXPECTED_L40_S40_M1_LOWER,
            ),
            (
                "L252_S252_M1",
                UltimateChannelParams(252.0, 252.0, 1.0),
                td.EXPECTED_L252_S252_M1_CENTER,
                td.EXPECTED_L252_S252_M1_STR,
                td.EXPECTED_L252_S252_M1_UPPER,
                td.EXPECTED_L252_S252_M1_LOWER,
            ),
            (
                "L20_S5_M1",
                UltimateChannelParams(20.0, 5.0, 1.0),
                td.EXPECTED_L20_S5_M1_CENTER,
                td.EXPECTED_L20_S5_M1_STR,
                td.EXPECTED_L20_S5_M1_UPPER,
                td.EXPECTED_L20_S5_M1_LOWER,
            ),
            (
                "L5_S20_M1",
                UltimateChannelParams(5.0, 20.0, 1.0),
                td.EXPECTED_L5_S20_M1_CENTER,
                td.EXPECTED_L5_S20_M1_STR,
                td.EXPECTED_L5_S20_M1_UPPER,
                td.EXPECTED_L5_S20_M1_LOWER,
            ),
            (
                "L20_S60_M1",
                UltimateChannelParams(20.0, 60.0, 1.0),
                td.EXPECTED_L20_S60_M1_CENTER,
                td.EXPECTED_L20_S60_M1_STR,
                td.EXPECTED_L20_S60_M1_UPPER,
                td.EXPECTED_L20_S60_M1_LOWER,
            ),
            (
                "L60_S20_M1",
                UltimateChannelParams(60.0, 20.0, 1.0),
                td.EXPECTED_L60_S20_M1_CENTER,
                td.EXPECTED_L60_S20_M1_STR,
                td.EXPECTED_L60_S20_M1_UPPER,
                td.EXPECTED_L60_S20_M1_LOWER,
            ),
            (
                "L20_S10_5_M1",
                UltimateChannelParams(20.0, 10.5, 1.0),
                td.EXPECTED_L20_S10_5_M1_CENTER,
                td.EXPECTED_L20_S10_5_M1_STR,
                td.EXPECTED_L20_S10_5_M1_UPPER,
                td.EXPECTED_L20_S10_5_M1_LOWER,
            ),
            (
                "L20_S20_M0",
                UltimateChannelParams(20.0, 20.0, 0.0),
                td.EXPECTED_L20_S20_M0_CENTER,
                td.EXPECTED_L20_S20_M0_STR,
                td.EXPECTED_L20_S20_M0_UPPER,
                td.EXPECTED_L20_S20_M0_LOWER,
            ),
            (
                "L20_S20_M0_5",
                UltimateChannelParams(20.0, 20.0, 0.5),
                td.EXPECTED_L20_S20_M0_5_CENTER,
                td.EXPECTED_L20_S20_M0_5_STR,
                td.EXPECTED_L20_S20_M0_5_UPPER,
                td.EXPECTED_L20_S20_M0_5_LOWER,
            ),
            (
                "L20_S20_M2",
                UltimateChannelParams(20.0, 20.0, 2.0),
                td.EXPECTED_L20_S20_M2_CENTER,
                td.EXPECTED_L20_S20_M2_STR,
                td.EXPECTED_L20_S20_M2_UPPER,
                td.EXPECTED_L20_S20_M2_LOWER,
            ),
        ]

        for (
            name,
            params,
            expected_center,
            expected_str,
            expected_upper,
            expected_lower,
        ) in cases:
            with self.subTest(case=name):
                indicator = UltimateChannel(params)
                self.assertEqual(indicator.warmup_bars, 0)
                self.assertFalse(indicator.is_primed())

                centers: list[float] = []
                strs: list[float] = []
                uppers: list[float] = []
                lowers: list[float] = []

                for close_price, high_price, low_price in zip(
                    td.INPUT_CLOSE,
                    td.INPUT_HIGH,
                    td.INPUT_LOW,
                ):
                    computed = indicator.update(close_price, high_price, low_price)
                    self.assertTrue(indicator.is_primed())
                    centers.append(computed.center)
                    strs.append(computed.smoothed_true_range)
                    uppers.append(computed.upper)
                    lowers.append(computed.lower)

                self._assert_series(centers, expected_center, f"{name}.center")
                self._assert_series(strs, expected_str, f"{name}.str")
                self._assert_series(uppers, expected_upper, f"{name}.upper")
                self._assert_series(lowers, expected_lower, f"{name}.lower")

    def test_mnemonics_and_metadata(self) -> None:
        neg_zero = math.copysign(0.0, -1.0)
        self.assertEqual(ultimate_channel_mnemonic(), "ulch(20, 20, 1)")
        self.assertEqual(
            ultimate_channel_smoothed_true_range_mnemonic(),
            "ulch-str(20, 20, 1)",
        )
        self.assertEqual(ultimate_channel_upper_mnemonic(), "ulch-upper(20, 20, 1)")
        self.assertEqual(ultimate_channel_lower_mnemonic(), "ulch-lower(20, 20, 1)")
        self.assertEqual(ultimate_channel_band_mnemonic(), "ulch-band(20, 20, 1)")

        self.assertEqual(
            ultimate_channel_mnemonic(
                UltimateChannelParams(
                    length=10.5,
                    str_length=20.0,
                    num_strs=neg_zero,
                    bar_component=BarComponent.MEDIAN,
                )
            ),
            "ulch(10.5, 20, 0, hl/2)",
        )
        self.assertEqual(
            ultimate_channel_mnemonic(UltimateChannelParams(bar_component=BarComponent.MEDIAN)),
            "ulch(20, 20, 1, hl/2)",
        )
        self.assertEqual(
            ultimate_channel_mnemonic(UltimateChannelParams(quote_component=QuoteComponent.BID)),
            "ulch(20, 20, 1, b)",
        )
        self.assertEqual(
            ultimate_channel_mnemonic(UltimateChannelParams(trade_component=TradeComponent.VOLUME)),
            "ulch(20, 20, 1, v)",
        )
        self.assertEqual(
            ultimate_channel_mnemonic(
                UltimateChannelParams(
                    bar_component=BarComponent.HIGH,
                    quote_component=QuoteComponent.ASK,
                )
            ),
            "ulch(20, 20, 1, h, a)",
        )
        self.assertEqual(
            ultimate_channel_mnemonic(
                UltimateChannelParams(
                    bar_component=BarComponent.LOW,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "ulch(20, 20, 1, l, v)",
        )
        self.assertEqual(
            ultimate_channel_mnemonic(
                UltimateChannelParams(
                    quote_component=QuoteComponent.WEIGHTED_MID,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "ulch(20, 20, 1, (bas+abs)/(bs+as), v)",
        )

        indicator = UltimateChannel.create_default()
        meta = indicator.metadata()
        self.assertEqual(meta.identifier, Identifier.ULTIMATE_CHANNEL)
        self.assertEqual(meta.mnemonic, "ulch(20, 20, 1)")
        self.assertEqual(meta.description, "Ultimate Channel ulch(20, 20, 1)")
        self.assertEqual(len(meta.outputs), 5)
        self.assertEqual(meta.outputs[0].shape, Shape.SCALAR)
        self.assertEqual(meta.outputs[1].mnemonic, "ulch-str(20, 20, 1)")
        self.assertEqual(meta.outputs[4].shape, Shape.BAND)
        self.assertEqual(meta.outputs[4].mnemonic, "ulch-band(20, 20, 1)")

        descriptor = descriptor_of(Identifier.ULTIMATE_CHANNEL)
        assert descriptor is not None
        self.assertEqual(descriptor.family, "John Ehlers")
        self.assertEqual(descriptor.adaptivity, Adaptivity.STATIC)
        self.assertEqual(descriptor.input_requirement, InputRequirement.BAR_INPUT)
        self.assertEqual(descriptor.volume_usage, VolumeUsage.NO_VOLUME)
        self.assertEqual(len(descriptor.outputs), 5)
        self.assertEqual(descriptor.outputs[0].role, Role.SMOOTHER)
        self.assertEqual(descriptor.outputs[0].pane, Pane.PRICE)
        self.assertEqual(descriptor.outputs[1].role, Role.VOLATILITY)
        self.assertEqual(descriptor.outputs[1].pane, Pane.OWN)
        self.assertEqual(descriptor.outputs[4].shape, Shape.BAND)
        self.assertEqual(Output, UltimateChannelOutput)
        self.assertEqual(UltimateChannelOutput.BAND, 4)

    def test_startup_gaps_and_negative_str_overshoot(self) -> None:
        indicator = UltimateChannel.create_default()
        self.assertEqual(indicator.update(100.0, 101.0, 99.0), ChannelOutput(100.0, 2.0, 102.0, 98.0))
        self.assertEqual(indicator.update(111.0, 112.0, 110.0), ChannelOutput(111.0, 12.0, 123.0, 99.0))
        self.assertEqual(indicator.update(90.0, 91.0, 89.0), ChannelOutput(90.0, 22.0, 112.0, 68.0))

        overshoot = UltimateChannel(UltimateChannelParams(20.0, 20.0, 1.0))
        timestamp = datetime.datetime(2024, 5, 1, tzinfo=datetime.timezone.utc)
        for _ in range(50):
            overshoot.update_bar(Bar(timestamp, 100.0, 150.0, 50.0, 100.0, 1000.0))
        saw_negative_str = False
        for _ in range(80):
            outputs = overshoot.update_bar(Bar(timestamp, 100.0, 100.0, 100.0, 100.0, 1000.0))
            str_scalar = outputs[UltimateChannelOutput.SMOOTHED_TRUE_RANGE]
            upper_scalar = outputs[UltimateChannelOutput.UPPER]
            lower_scalar = outputs[UltimateChannelOutput.LOWER]
            band_output = outputs[UltimateChannelOutput.BAND]
            assert isinstance(str_scalar, Scalar)
            assert isinstance(upper_scalar, Scalar)
            assert isinstance(lower_scalar, Scalar)
            assert isinstance(band_output, Band)
            if str_scalar.value < 0.0:
                saw_negative_str = True
                self.assertLess(upper_scalar.value, lower_scalar.value)
                self.assertLessEqual(band_output.lower, band_output.upper)
        self.assertTrue(saw_negative_str)

    def test_validation_nan_passthrough_reset_entities_and_factory(self) -> None:
        for invalid_period in (0, 0.5, -2.0, math.nan, math.inf, True, "20"):
            with self.assertRaises(ValueError):
                UltimateChannel(UltimateChannelParams(length=invalid_period))  # type: ignore[arg-type]
            with self.assertRaises(ValueError):
                UltimateChannel(UltimateChannelParams(str_length=invalid_period))  # type: ignore[arg-type]
        for invalid_multiplier in (-0.1, math.nan, math.inf, False, "1"):
            with self.assertRaises(ValueError):
                UltimateChannel(UltimateChannelParams(num_strs=invalid_multiplier))  # type: ignore[arg-type]

        first = UltimateChannel(default_params())
        second = UltimateChannel(default_params())
        for bar_index in range(30):
            first.update(td.INPUT_CLOSE[bar_index], td.INPUT_HIGH[bar_index], td.INPUT_LOW[bar_index])
            second.update(td.INPUT_CLOSE[bar_index], td.INPUT_HIGH[bar_index], td.INPUT_LOW[bar_index])

        missing = first.update(math.nan, td.INPUT_HIGH[30], td.INPUT_LOW[30])
        self.assertTrue(all(math.isnan(field) for field in missing))

        for bad_bar in (
            (math.inf, 105.0, 95.0),
            (100.0, -math.inf, 95.0),
            (100.0, 99.0, 98.0),
            (100.0, 102.0, 101.0),
            (1e308, 1e308, -1e308),
        ):
            with self.assertRaises(ValueError):
                first.update(*bad_bar)

        self.assertEqual(
            first.update(td.INPUT_CLOSE[30], td.INPUT_HIGH[30], td.INPUT_LOW[30]),
            second.update(td.INPUT_CLOSE[30], td.INPUT_HIGH[30], td.INPUT_LOW[30]),
        )

        first.reset()
        self.assertFalse(first.is_primed())
        self.assertEqual(first.samples_seen, 0)
        self.assertTrue(math.isnan(first.center))
        fresh = UltimateChannel(default_params())
        for close_price, high_price, low_price in zip(
            td.INPUT_CLOSE,
            td.INPUT_HIGH,
            td.INPUT_LOW,
        ):
            self.assertEqual(
                first.update(close_price, high_price, low_price),
                fresh.update(close_price, high_price, low_price),
            )

        timestamp = datetime.datetime(2024, 5, 1, tzinfo=datetime.timezone.utc)
        entity_ind = UltimateChannel(
            UltimateChannelParams(
                length=5.0,
                str_length=5.0,
                num_strs=1.0,
                bar_component=BarComponent.MEDIAN,
            )
        )
        bar_out = entity_ind.update_bar(Bar(timestamp, 100.0, 110.0, 90.0, 105.0, 500.0))
        assert isinstance(bar_out[0], Scalar)
        assert isinstance(bar_out[1], Scalar)
        self.assertEqual(bar_out[0].value, 100.0)
        self.assertEqual(bar_out[1].value, 20.0)

        nan_bar_out = entity_ind.update_bar(Bar(timestamp, 100.0, math.nan, 90.0, 105.0, 500.0))
        assert isinstance(nan_bar_out[4], Band)
        self.assertTrue(nan_bar_out[4].is_empty())

        quote_out = entity_ind.update_quote(Quote(timestamp, 108.0, 112.0, 10.0, 10.0))
        assert isinstance(quote_out[0], Scalar)
        assert isinstance(quote_out[1], Scalar)
        self.assertEqual(quote_out[0].value, 110.0)
        self.assertEqual(quote_out[1].value, 5.0)

        trade_out = entity_ind.update_trade(Trade(timestamp, 104.0, 25.0))
        assert isinstance(trade_out[0], Scalar)
        self.assertEqual(trade_out[0].value, 104.0)

        scalar_out = entity_ind.update_scalar(Scalar(timestamp, 106.0))
        assert isinstance(scalar_out[4], Band)
        self.assertFalse(scalar_out[4].is_empty())

        created_default = create_indicator(Identifier.ULTIMATE_CHANNEL, None)
        self.assertEqual(created_default.metadata().mnemonic, "ulch(20, 20, 1)")
        created_custom = create_indicator(
            Identifier.ULTIMATE_CHANNEL,
            {
                "length": 10.5,
                "strLength": 15.5,
                "numStrs": 0,
                "barComponent": 5,
            },
        )
        self.assertEqual(created_custom.metadata().mnemonic, "ulch(10.5, 15.5, 0, hl/2)")
        for bad_params in (
            {"unknown": 1},
            {"strLength": 10, "str_length": 10},
            {"length": None},
            {"length": 0.5},
            {"numStrs": -1},
        ):
            with self.assertRaises(ValueError):
                create_indicator(Identifier.ULTIMATE_CHANNEL, bad_params)


if __name__ == "__main__":
    unittest.main()
