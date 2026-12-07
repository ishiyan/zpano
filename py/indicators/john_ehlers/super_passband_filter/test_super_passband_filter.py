"""Tests for John F. Ehlers' Super Passband Filter (SPBF) indicator."""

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
from py.indicators.john_ehlers.super_passband_filter import (
    SuperPassbandFilter,
    SuperPassbandFilterOutput,
    SuperPassbandFilterParams,
    default_params,
    format_number,
    super_passband_filter_band_mnemonic,
    super_passband_filter_mnemonic,
    super_passband_filter_negative_rms_mnemonic,
    super_passband_filter_rms_mnemonic,
    test_testdata as data,
)

FIXTURE_TOLERANCE = 1e-13

REFERENCE_CASES: tuple[
    tuple[
        str,
        SuperPassbandFilterParams,
        list[float],
        list[float],
        list[float],
    ],
    ...,
] = (
    (
        "P12_6_P210_W50",
        SuperPassbandFilterParams(2.6, 10.0, 50),
        data.EXPECTED_P12_6_P210_W50_PB,
        data.EXPECTED_P12_6_P210_W50_RMS,
        data.EXPECTED_P12_6_P210_W50_NEG_RMS,
    ),
    (
        "P13_P24_W50",
        SuperPassbandFilterParams(3.0, 4.0, 50),
        data.EXPECTED_P13_P24_W50_PB,
        data.EXPECTED_P13_P24_W50_RMS,
        data.EXPECTED_P13_P24_W50_NEG_RMS,
    ),
    (
        "P14_P23_W50",
        SuperPassbandFilterParams(4.0, 3.0, 50),
        data.EXPECTED_P14_P23_W50_PB,
        data.EXPECTED_P14_P23_W50_RMS,
        data.EXPECTED_P14_P23_W50_NEG_RMS,
    ),
    (
        "P15_P210_W50",
        SuperPassbandFilterParams(5.0, 10.0, 50),
        data.EXPECTED_P15_P210_W50_PB,
        data.EXPECTED_P15_P210_W50_RMS,
        data.EXPECTED_P15_P210_W50_NEG_RMS,
    ),
    (
        "P110_P220_W50",
        SuperPassbandFilterParams(10.0, 20.0, 50),
        data.EXPECTED_P110_P220_W50_PB,
        data.EXPECTED_P110_P220_W50_RMS,
        data.EXPECTED_P110_P220_W50_NEG_RMS,
    ),
    (
        "P120_P240_W50",
        SuperPassbandFilterParams(20.0, 40.0, 50),
        data.EXPECTED_P120_P240_W50_PB,
        data.EXPECTED_P120_P240_W50_RMS,
        data.EXPECTED_P120_P240_W50_NEG_RMS,
    ),
    (
        "P140_P260_W50",
        SuperPassbandFilterParams(40.0, 60.0, 50),
        data.EXPECTED_P140_P260_W50_PB,
        data.EXPECTED_P140_P260_W50_RMS,
        data.EXPECTED_P140_P260_W50_NEG_RMS,
    ),
    (
        "P160_P240_W50",
        SuperPassbandFilterParams(60.0, 40.0, 50),
        data.EXPECTED_P160_P240_W50_PB,
        data.EXPECTED_P160_P240_W50_RMS,
        data.EXPECTED_P160_P240_W50_NEG_RMS,
    ),
    (
        "P140_P240_W50",
        SuperPassbandFilterParams(40.0, 40.0, 50),
        data.EXPECTED_P140_P240_W50_PB,
        data.EXPECTED_P140_P240_W50_RMS,
        data.EXPECTED_P140_P240_W50_NEG_RMS,
    ),
    (
        "P140_P241_W50",
        SuperPassbandFilterParams(40.0, 41.0, 50),
        data.EXPECTED_P140_P241_W50_PB,
        data.EXPECTED_P140_P241_W50_RMS,
        data.EXPECTED_P140_P241_W50_NEG_RMS,
    ),
    (
        "P140_5_P260_5_W50",
        SuperPassbandFilterParams(40.5, 60.5, 50),
        data.EXPECTED_P140_5_P260_5_W50_PB,
        data.EXPECTED_P140_5_P260_5_W50_RMS,
        data.EXPECTED_P140_5_P260_5_W50_NEG_RMS,
    ),
    (
        "P180_P2120_W50",
        SuperPassbandFilterParams(80.0, 120.0, 50),
        data.EXPECTED_P180_P2120_W50_PB,
        data.EXPECTED_P180_P2120_W50_RMS,
        data.EXPECTED_P180_P2120_W50_NEG_RMS,
    ),
    (
        "P1150_P2200_W50",
        SuperPassbandFilterParams(150.0, 200.0, 50),
        data.EXPECTED_P1150_P2200_W50_PB,
        data.EXPECTED_P1150_P2200_W50_RMS,
        data.EXPECTED_P1150_P2200_W50_NEG_RMS,
    ),
    (
        "P1200_P2252_W50",
        SuperPassbandFilterParams(200.0, 252.0, 50),
        data.EXPECTED_P1200_P2252_W50_PB,
        data.EXPECTED_P1200_P2252_W50_RMS,
        data.EXPECTED_P1200_P2252_W50_NEG_RMS,
    ),
    (
        "P140_P260_W1",
        SuperPassbandFilterParams(40.0, 60.0, 1),
        data.EXPECTED_P140_P260_W1_PB,
        data.EXPECTED_P140_P260_W1_RMS,
        data.EXPECTED_P140_P260_W1_NEG_RMS,
    ),
    (
        "P140_P260_W2",
        SuperPassbandFilterParams(40.0, 60.0, 2),
        data.EXPECTED_P140_P260_W2_PB,
        data.EXPECTED_P140_P260_W2_RMS,
        data.EXPECTED_P140_P260_W2_NEG_RMS,
    ),
    (
        "P140_P260_W10",
        SuperPassbandFilterParams(40.0, 60.0, 10),
        data.EXPECTED_P140_P260_W10_PB,
        data.EXPECTED_P140_P260_W10_RMS,
        data.EXPECTED_P140_P260_W10_NEG_RMS,
    ),
    (
        "P140_P260_W100",
        SuperPassbandFilterParams(40.0, 60.0, 100),
        data.EXPECTED_P140_P260_W100_PB,
        data.EXPECTED_P140_P260_W100_RMS,
        data.EXPECTED_P140_P260_W100_NEG_RMS,
    ),
    (
        "P140_P260_W252",
        SuperPassbandFilterParams(40.0, 60.0, 252),
        data.EXPECTED_P140_P260_W252_PB,
        data.EXPECTED_P140_P260_W252_RMS,
        data.EXPECTED_P140_P260_W252_NEG_RMS,
    ),
    (
        "P140_P260_W300",
        SuperPassbandFilterParams(40.0, 60.0, 300),
        data.EXPECTED_P140_P260_W300_PB,
        data.EXPECTED_P140_P260_W300_RMS,
        data.EXPECTED_P140_P260_W300_NEG_RMS,
    ),
)


class TestSuperPassbandFilter(unittest.TestCase):
    def _assert_scalar(self, actual: float, expected: float, label: str) -> None:
        if math.isnan(expected):
            self.assertTrue(
                math.isnan(actual),
                f"{label}: expected NaN, got {actual!r}",
            )
            return
        self.assertFalse(
            math.isnan(actual),
            f"{label}: expected {expected!r}, got NaN",
        )
        self.assertAlmostEqual(actual, expected, delta=FIXTURE_TOLERANCE, msg=label)
        if expected == 0.0:
            self.assertEqual(
                math.copysign(1.0, actual),
                math.copysign(1.0, expected),
                f"{label}: zero sign mismatch",
            )

    def test_all_twenty_reference_cases(self) -> None:
        self.assertEqual(len(data.INPUT_CLOSE), 252)
        self.assertEqual(len(REFERENCE_CASES), 20)
        for (
            name,
            parameters,
            expected_pb,
            expected_rms,
            expected_neg_rms,
        ) in REFERENCE_CASES:
            with self.subTest(case=name):
                indicator = SuperPassbandFilter(parameters)
                expected_warmup = max(1, parameters.rms_window - 1)
                self.assertEqual(indicator.passband_warmup_bars, 1)
                self.assertEqual(indicator.rms_warmup_bars, expected_warmup)
                self.assertEqual(indicator.warmup_bars, expected_warmup)

                for bar_index, close in enumerate(data.INPUT_CLOSE):
                    computed = indicator.update(close)
                    self.assertEqual(
                        indicator.is_passband_primed(),
                        bar_index >= 1,
                    )
                    self.assertEqual(
                        indicator.is_primed(),
                        bar_index >= expected_warmup,
                    )
                    self._assert_scalar(
                        computed.passband,
                        expected_pb[bar_index],
                        f"{name} pb[{bar_index}]",
                    )
                    self._assert_scalar(
                        computed.rms,
                        expected_rms[bar_index],
                        f"{name} rms[{bar_index}]",
                    )
                    self._assert_scalar(
                        computed.negative_rms,
                        expected_neg_rms[bar_index],
                        f"{name} neg_rms[{bar_index}]",
                    )

                last_index = len(data.INPUT_CLOSE) - 1
                self._assert_scalar(
                    indicator.passband,
                    expected_pb[last_index],
                    f"{name} property passband",
                )
                self._assert_scalar(
                    indicator.rms,
                    expected_rms[last_index],
                    f"{name} property rms",
                )
                self._assert_scalar(
                    indicator.negative_rms,
                    expected_neg_rms[last_index],
                    f"{name} property negative_rms",
                )
                self.assertEqual(indicator.output.passband, indicator.passband)

    def test_mnemonics_and_component_combinations(self) -> None:
        self.assertEqual(format_number(-0.0), "0")
        self.assertEqual(super_passband_filter_mnemonic(), "spbf(40, 60, 50)")
        self.assertEqual(super_passband_filter_rms_mnemonic(), "spbf-rms(40, 60, 50)")
        self.assertEqual(
            super_passband_filter_negative_rms_mnemonic(),
            "spbf-neg-rms(40, 60, 50)",
        )
        self.assertEqual(
            super_passband_filter_band_mnemonic(),
            "spbf-band(40, 60, 50)",
        )

        fractional = SuperPassbandFilterParams(40.5, 60.5, 50)
        self.assertEqual(
            super_passband_filter_mnemonic(fractional),
            "spbf(40.5, 60.5, 50)",
        )

        only_bar = SuperPassbandFilterParams(
            40.0, 60.0, 50, bar_component=BarComponent.MEDIAN
        )
        self.assertEqual(
            super_passband_filter_mnemonic(only_bar),
            "spbf(40, 60, 50, hl/2)",
        )

        only_quote = SuperPassbandFilterParams(
            40.0, 60.0, 50, quote_component=QuoteComponent.BID
        )
        self.assertEqual(
            super_passband_filter_rms_mnemonic(only_quote),
            "spbf-rms(40, 60, 50, b)",
        )

        only_trade = SuperPassbandFilterParams(
            40.0, 60.0, 50, trade_component=TradeComponent.VOLUME
        )
        self.assertEqual(
            super_passband_filter_negative_rms_mnemonic(only_trade),
            "spbf-neg-rms(40, 60, 50, v)",
        )

        bar_and_quote = SuperPassbandFilterParams(
            40.0,
            60.0,
            50,
            bar_component=BarComponent.TYPICAL,
            quote_component=QuoteComponent.ASK,
        )
        self.assertEqual(
            super_passband_filter_band_mnemonic(bar_and_quote),
            "spbf-band(40, 60, 50, hlc/3, a)",
        )

        bar_and_trade = SuperPassbandFilterParams(
            40.0,
            60.0,
            50,
            bar_component=BarComponent.OPEN,
            trade_component=TradeComponent.VOLUME,
        )
        self.assertEqual(
            super_passband_filter_mnemonic(bar_and_trade),
            "spbf(40, 60, 50, o, v)",
        )

        quote_and_trade = SuperPassbandFilterParams(
            40.0,
            60.0,
            50,
            quote_component=QuoteComponent.WEIGHTED,
            trade_component=TradeComponent.VOLUME,
        )
        self.assertEqual(
            super_passband_filter_mnemonic(quote_and_trade),
            "spbf(40, 60, 50, (bbs+aas)/(bs+as), v)",
        )

        all_three = SuperPassbandFilterParams(
            40.0,
            60.0,
            50,
            bar_component=BarComponent.AVERAGE,
            quote_component=QuoteComponent.ASK,
            trade_component=TradeComponent.VOLUME,
        )
        self.assertEqual(
            super_passband_filter_mnemonic(all_three),
            "spbf(40, 60, 50, ohlc/4, a, v)",
        )

    def test_metadata_and_descriptor(self) -> None:
        descriptor = descriptor_of(Identifier.SUPER_PASSBAND_FILTER)
        self.assertIsNotNone(descriptor)
        assert descriptor is not None
        self.assertEqual(descriptor.family, "John Ehlers")
        self.assertEqual(descriptor.adaptivity, Adaptivity.STATIC)
        self.assertEqual(descriptor.input_requirement, InputRequirement.SCALAR_INPUT)
        self.assertEqual(descriptor.volume_usage, VolumeUsage.NO_VOLUME)
        self.assertEqual(len(descriptor.outputs), 4)

        indicator = SuperPassbandFilter.create_default()
        meta = indicator.metadata()
        self.assertEqual(meta.identifier, Identifier.SUPER_PASSBAND_FILTER)
        self.assertEqual(meta.mnemonic, "spbf(40, 60, 50)")
        self.assertEqual(meta.description, "Super Passband Filter spbf(40, 60, 50)")
        self.assertEqual(len(meta.outputs), 4)

        expected_outputs = [
            (
                int(SuperPassbandFilterOutput.PASSBAND),
                Shape.SCALAR,
                Role.OSCILLATOR,
                Pane.OWN,
                "spbf(40, 60, 50)",
                "Super Passband Filter spbf(40, 60, 50)",
            ),
            (
                int(SuperPassbandFilterOutput.RMS),
                Shape.SCALAR,
                Role.ENVELOPE,
                Pane.OWN,
                "spbf-rms(40, 60, 50)",
                "Super Passband Filter RMS spbf-rms(40, 60, 50)",
            ),
            (
                int(SuperPassbandFilterOutput.NEGATIVE_RMS),
                Shape.SCALAR,
                Role.ENVELOPE,
                Pane.OWN,
                "spbf-neg-rms(40, 60, 50)",
                "Super Passband Filter negative RMS spbf-neg-rms(40, 60, 50)",
            ),
            (
                int(SuperPassbandFilterOutput.BAND),
                Shape.BAND,
                Role.ENVELOPE,
                Pane.OWN,
                "spbf-band(40, 60, 50)",
                "Super Passband Filter band spbf-band(40, 60, 50)",
            ),
        ]
        for position, (kind, shape, role, pane, mnemonic, description) in enumerate(
            expected_outputs
        ):
            self.assertEqual(meta.outputs[position].kind, kind)
            self.assertEqual(meta.outputs[position].shape, shape)
            self.assertEqual(descriptor.outputs[position].role, role)
            self.assertEqual(descriptor.outputs[position].pane, pane)
            self.assertEqual(meta.outputs[position].mnemonic, mnemonic)
            self.assertEqual(meta.outputs[position].description, description)

    def test_nan_inf_invalid_params_and_reset(self) -> None:
        for bad_period in (2.5, 2.0, 0.0, -5.0, math.nan, math.inf, -math.inf, True, "40"):
            with self.assertRaises(ValueError):
                SuperPassbandFilter(SuperPassbandFilterParams(period1=bad_period))  # type: ignore[arg-type]
            with self.assertRaises(ValueError):
                SuperPassbandFilter(SuperPassbandFilterParams(period2=bad_period))  # type: ignore[arg-type]

        for bad_window in (0, -1, 1.5, 50.0, True, False, "50"):
            with self.assertRaises(ValueError):
                SuperPassbandFilter(SuperPassbandFilterParams(rms_window=bad_window))  # type: ignore[arg-type]

        with self.assertRaises(ValueError):
            SuperPassbandFilter("invalid")  # type: ignore[arg-type]

        first = SuperPassbandFilter.create_default()
        second = SuperPassbandFilter.create_default()
        for price in data.INPUT_CLOSE[:55]:
            first.update(price)
            second.update(price)

        snapshot_before = first.state()
        missing = first.update(math.nan)
        self.assertTrue(math.isnan(missing.passband))
        self.assertTrue(math.isnan(missing.rms))
        self.assertTrue(math.isnan(missing.negative_rms))
        self.assertEqual(first.state(), snapshot_before)
        self.assertEqual(first.samples_seen, second.samples_seen)

        for bad_sample in (math.inf, -math.inf, True, "100"):
            with self.assertRaises(ValueError):
                first.update(bad_sample)  # type: ignore[arg-type]
            self.assertEqual(first.state(), snapshot_before)

        next_first = first.update(data.INPUT_CLOSE[55])
        next_second = second.update(data.INPUT_CLOSE[55])
        self.assertEqual(next_first, next_second)

        first.reset()
        self.assertFalse(first.is_passband_primed())
        self.assertFalse(first.is_primed())
        self.assertEqual(first.samples_seen, 0)
        self.assertTrue(math.isnan(first.passband))
        replayed = [first.update(price) for price in data.INPUT_CLOSE]
        fresh = SuperPassbandFilter.create_default()
        expected = [fresh.update(price) for price in data.INPUT_CLOSE]
        for bar_index, (actual_row, expected_row) in enumerate(zip(replayed, expected)):
            self._assert_scalar(actual_row.passband, expected_row.passband, f"replay pb[{bar_index}]")
            self._assert_scalar(actual_row.rms, expected_row.rms, f"replay rms[{bar_index}]")
            self._assert_scalar(actual_row.negative_rms, expected_row.negative_rms, f"replay neg_rms[{bar_index}]")

    def test_entity_updates_and_factory(self) -> None:
        timestamp = datetime.datetime(2024, 7, 1, tzinfo=datetime.timezone.utc)
        indicator = SuperPassbandFilter(
            SuperPassbandFilterParams(
                period1=10.0,
                period2=20.0,
                rms_window=3,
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
        self.assertEqual(len(out0), 4)
        self.assertTrue(math.isnan(out0[0].value))
        self.assertIsInstance(out0[3], Band)
        self.assertTrue(out0[3].is_empty())

        quote1 = Quote(
            time=timestamp,
            bid_price=99.0,
            ask_price=101.0,
            bid_size=10.0,
            ask_size=10.0,
        )
        out1 = indicator.update_quote(quote1)
        self.assertFalse(math.isnan(out1[0].value))
        self.assertTrue(out1[3].is_empty())

        trade2 = Trade(time=timestamp, price=104.0, volume=50.0)
        out2 = indicator.update_trade(trade2)
        self.assertFalse(out2[3].is_empty())
        self.assertEqual(out2[3].lower, out2[2].value)
        self.assertEqual(out2[3].upper, out2[1].value)

        scalar3 = Scalar(time=timestamp, value=106.0)
        out3 = indicator.update_scalar(scalar3)
        self.assertFalse(out3[3].is_empty())
        self.assertLessEqual(out3[3].lower, out3[3].upper)

        created_default = create_indicator(Identifier.SUPER_PASSBAND_FILTER, None)
        self.assertEqual(created_default.metadata().mnemonic, "spbf(40, 60, 50)")

        created_camel = create_indicator(
            Identifier.SUPER_PASSBAND_FILTER,
            {
                "period1": 20.0,
                "period2": 40.0,
                "rmsWindow": 30,
                "barComponent": int(BarComponent.MEDIAN),
            },
        )
        self.assertEqual(created_camel.metadata().mnemonic, "spbf(20, 40, 30, hl/2)")

        created_snake = create_indicator(
            Identifier.SUPER_PASSBAND_FILTER,
            {"period1": 20.0, "period2": 40.0, "rms_window": 30},
        )
        self.assertEqual(created_snake.metadata().mnemonic, "spbf(20, 40, 30)")

        with self.assertRaises(ValueError):
            create_indicator(Identifier.SUPER_PASSBAND_FILTER, {"unknownKey": 1})

        with self.assertRaises(ValueError):
            create_indicator(
                Identifier.SUPER_PASSBAND_FILTER,
                {"rmsWindow": 30, "rms_window": 40},
            )

        with self.assertRaises(ValueError):
            create_indicator(Identifier.SUPER_PASSBAND_FILTER, {"period1": None})


if __name__ == "__main__":
    unittest.main()
