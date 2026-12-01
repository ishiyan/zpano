"""Unit tests for Ehlers' Laguerre Filter (LGFIL)."""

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
from py.indicators.core.descriptors import descriptor_of
from py.indicators.core.identifier import Identifier
from py.indicators.core.outputs.shape import Shape
from py.indicators.core.pane import Pane
from py.indicators.core.role import Role
from py.indicators.factory.factory import create_indicator
from py.indicators.john_ehlers.laguerre_filter import (
    LaguerreFilter,
    LaguerreFilterOutput,
    LaguerreFilterParams,
    default_params,
    format_number,
    laguerre_filter_mnemonic,
    laguerre_filter_ultimate_smoother_mnemonic,
)
from py.indicators.john_ehlers.laguerre_filter import test_testdata as testdata

TOLERANCE: float = 5e-13

REFERENCE_CASES: tuple[tuple[str, float, float, list[float], list[float]], ...] = (
    (
        "L40_G0_8",
        40.0,
        0.8,
        testdata.EXPECTED_L40_G0_8_LAGUERRE,
        testdata.EXPECTED_L40_G0_8_ULTIMATE_SMOOTHER,
    ),
    (
        "L30_G0_5",
        30.0,
        0.5,
        testdata.EXPECTED_L30_G0_5_LAGUERRE,
        testdata.EXPECTED_L30_G0_5_ULTIMATE_SMOOTHER,
    ),
    (
        "L30_G0_8",
        30.0,
        0.8,
        testdata.EXPECTED_L30_G0_8_LAGUERRE,
        testdata.EXPECTED_L30_G0_8_ULTIMATE_SMOOTHER,
    ),
    (
        "L60_G0_2",
        60.0,
        0.2,
        testdata.EXPECTED_L60_G0_2_LAGUERRE,
        testdata.EXPECTED_L60_G0_2_ULTIMATE_SMOOTHER,
    ),
    (
        "L20_G0_8",
        20.0,
        0.8,
        testdata.EXPECTED_L20_G0_8_LAGUERRE,
        testdata.EXPECTED_L20_G0_8_ULTIMATE_SMOOTHER,
    ),
    (
        "L1_G0",
        1.0,
        0.0,
        testdata.EXPECTED_L1_G0_LAGUERRE,
        testdata.EXPECTED_L1_G0_ULTIMATE_SMOOTHER,
    ),
    (
        "L2_G0_2",
        2.0,
        0.2,
        testdata.EXPECTED_L2_G0_2_LAGUERRE,
        testdata.EXPECTED_L2_G0_2_ULTIMATE_SMOOTHER,
    ),
    (
        "L5_G0_5",
        5.0,
        0.5,
        testdata.EXPECTED_L5_G0_5_LAGUERRE,
        testdata.EXPECTED_L5_G0_5_ULTIMATE_SMOOTHER,
    ),
    (
        "L10_G0_8",
        10.0,
        0.8,
        testdata.EXPECTED_L10_G0_8_LAGUERRE,
        testdata.EXPECTED_L10_G0_8_ULTIMATE_SMOOTHER,
    ),
    (
        "L20_G0",
        20.0,
        0.0,
        testdata.EXPECTED_L20_G0_LAGUERRE,
        testdata.EXPECTED_L20_G0_ULTIMATE_SMOOTHER,
    ),
    (
        "L20_G0_2",
        20.0,
        0.2,
        testdata.EXPECTED_L20_G0_2_LAGUERRE,
        testdata.EXPECTED_L20_G0_2_ULTIMATE_SMOOTHER,
    ),
    (
        "L20_G0_5",
        20.0,
        0.5,
        testdata.EXPECTED_L20_G0_5_LAGUERRE,
        testdata.EXPECTED_L20_G0_5_ULTIMATE_SMOOTHER,
    ),
    (
        "L20_G0_95",
        20.0,
        0.95,
        testdata.EXPECTED_L20_G0_95_LAGUERRE,
        testdata.EXPECTED_L20_G0_95_ULTIMATE_SMOOTHER,
    ),
    (
        "L20_G0_99",
        20.0,
        0.99,
        testdata.EXPECTED_L20_G0_99_LAGUERRE,
        testdata.EXPECTED_L20_G0_99_ULTIMATE_SMOOTHER,
    ),
    (
        "L20_5_G0_8",
        20.5,
        0.8,
        testdata.EXPECTED_L20_5_G0_8_LAGUERRE,
        testdata.EXPECTED_L20_5_G0_8_ULTIMATE_SMOOTHER,
    ),
    (
        "L252_G0_8",
        252.0,
        0.8,
        testdata.EXPECTED_L252_G0_8_LAGUERRE,
        testdata.EXPECTED_L252_G0_8_ULTIMATE_SMOOTHER,
    ),
)


class TestLaguerreFilter(unittest.TestCase):
    """Test suite for Ehlers' Laguerre Filter."""

    def _assert_close_or_nan(
        self,
        actual: float,
        expected: float,
        delta: float = TOLERANCE,
        message: str = "",
    ) -> None:
        if math.isnan(expected):
            self.assertTrue(math.isnan(actual), message)
        else:
            self.assertFalse(math.isnan(actual), message)
            scale = max(1.0, abs(expected))
            self.assertAlmostEqual(actual, expected, delta=delta * scale, msg=message)

    def test_reference_fixtures_all_sixteen_pairs(self) -> None:
        self.assertEqual(len(testdata.INPUT_CLOSE), 252)
        for (
            case_name,
            length,
            gamma,
            expected_laguerre,
            expected_smoother,
        ) in REFERENCE_CASES:
            with self.subTest(case=case_name):
                self.assertEqual(len(expected_laguerre), 252)
                self.assertEqual(len(expected_smoother), 252)
                indicator = LaguerreFilter(
                    LaguerreFilterParams(length=length, gamma=gamma)
                )
                self.assertEqual(indicator.warmup_bars, 0)
                self.assertFalse(indicator.is_primed())
                for bar_index, sample in enumerate(testdata.INPUT_CLOSE):
                    computed = indicator.update(sample)
                    self.assertTrue(indicator.is_primed())
                    self._assert_close_or_nan(
                        computed.laguerre,
                        expected_laguerre[bar_index],
                        message=f"{case_name} laguerre[{bar_index}]",
                    )
                    self._assert_close_or_nan(
                        computed.ultimate_smoother,
                        expected_smoother[bar_index],
                        message=f"{case_name} ulsm[{bar_index}]",
                    )
                    self._assert_close_or_nan(
                        indicator.value,
                        expected_laguerre[bar_index],
                        message=f"{case_name} value[{bar_index}]",
                    )
                    self._assert_close_or_nan(
                        indicator.laguerre,
                        expected_laguerre[bar_index],
                        message=f"{case_name} laguerre prop[{bar_index}]",
                    )
                    self._assert_close_or_nan(
                        indicator.ultimate_smoother,
                        expected_smoother[bar_index],
                        message=f"{case_name} ulsm prop[{bar_index}]",
                    )

    def test_mnemonics_metadata_and_descriptor(self) -> None:
        self.assertEqual(format_number(-0.0), "0")
        self.assertEqual(laguerre_filter_mnemonic(), "lgfil(40, 0.8)")
        self.assertEqual(
            laguerre_filter_ultimate_smoother_mnemonic(), "lgfil-ulsm(40, 0.8)"
        )
        self.assertEqual(laguerre_filter_mnemonic(default_params()), "lgfil(40, 0.8)")
        self.assertEqual(
            laguerre_filter_mnemonic(
                LaguerreFilterParams(
                    bar_component=DEFAULT_BAR_COMPONENT,
                    quote_component=DEFAULT_QUOTE_COMPONENT,
                    trade_component=DEFAULT_TRADE_COMPONENT,
                )
            ),
            "lgfil(40, 0.8)",
        )
        self.assertEqual(
            laguerre_filter_mnemonic(LaguerreFilterParams(length=20.5, gamma=0.0)),
            "lgfil(20.5, 0)",
        )
        self.assertEqual(
            laguerre_filter_ultimate_smoother_mnemonic(
                LaguerreFilterParams(length=20.5, gamma=0.0)
            ),
            "lgfil-ulsm(20.5, 0)",
        )
        self.assertEqual(
            laguerre_filter_mnemonic(
                LaguerreFilterParams(
                    length=30.0, gamma=0.5, bar_component=BarComponent.MEDIAN
                )
            ),
            "lgfil(30, 0.5, hl/2)",
        )
        self.assertEqual(
            laguerre_filter_mnemonic(
                LaguerreFilterParams(
                    length=30.0, gamma=0.5, quote_component=QuoteComponent.BID
                )
            ),
            "lgfil(30, 0.5, b)",
        )
        self.assertEqual(
            laguerre_filter_mnemonic(
                LaguerreFilterParams(
                    length=30.0, gamma=0.5, trade_component=TradeComponent.VOLUME
                )
            ),
            "lgfil(30, 0.5, v)",
        )
        self.assertEqual(
            laguerre_filter_mnemonic(
                LaguerreFilterParams(
                    length=30.0,
                    gamma=0.5,
                    bar_component=BarComponent.TYPICAL,
                    quote_component=QuoteComponent.ASK,
                )
            ),
            "lgfil(30, 0.5, hlc/3, a)",
        )
        self.assertEqual(
            laguerre_filter_mnemonic(
                LaguerreFilterParams(
                    length=30.0,
                    gamma=0.5,
                    bar_component=BarComponent.OPEN,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "lgfil(30, 0.5, o, v)",
        )
        self.assertEqual(
            laguerre_filter_mnemonic(
                LaguerreFilterParams(
                    length=30.0,
                    gamma=0.5,
                    quote_component=QuoteComponent.SPREAD_BP,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "lgfil(30, 0.5, spread bp, v)",
        )
        self.assertEqual(
            laguerre_filter_ultimate_smoother_mnemonic(
                LaguerreFilterParams(
                    length=20.5,
                    gamma=0.8,
                    bar_component=BarComponent.WEIGHTED,
                    quote_component=QuoteComponent.WEIGHTED_MID,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "lgfil-ulsm(20.5, 0.8, hlcc/4, (bas+abs)/(bs+as), v)",
        )

        indicator = LaguerreFilter.create_default()
        meta = indicator.metadata()
        self.assertEqual(meta.identifier, Identifier.LAGUERRE_FILTER)
        self.assertEqual(meta.mnemonic, "lgfil(40, 0.8)")
        self.assertEqual(meta.description, "Laguerre filter lgfil(40, 0.8)")
        self.assertEqual(len(meta.outputs), 2)
        self.assertEqual(meta.outputs[0].kind, LaguerreFilterOutput.VALUE)
        self.assertEqual(meta.outputs[0].shape, Shape.SCALAR)
        self.assertEqual(meta.outputs[0].mnemonic, "lgfil(40, 0.8)")
        self.assertEqual(meta.outputs[1].kind, LaguerreFilterOutput.ULTIMATE_SMOOTHER)
        self.assertEqual(meta.outputs[1].shape, Shape.SCALAR)
        self.assertEqual(meta.outputs[1].mnemonic, "lgfil-ulsm(40, 0.8)")

        descriptor = descriptor_of(Identifier.LAGUERRE_FILTER)
        assert descriptor is not None
        self.assertEqual(descriptor.family, "John Ehlers")
        self.assertEqual(len(descriptor.outputs), 2)
        self.assertEqual(descriptor.outputs[0].role, Role.SMOOTHER)
        self.assertEqual(descriptor.outputs[0].pane, Pane.PRICE)
        self.assertEqual(descriptor.outputs[1].role, Role.SMOOTHER)
        self.assertEqual(descriptor.outputs[1].pane, Pane.PRICE)

    def test_startup_zero_gamma_identity_validation_nan_reset_and_entities(self) -> None:
        for bad_length in (0, 0.5, -1.0, True, False, math.nan, math.inf, -math.inf, "40"):
            with self.assertRaises(ValueError):
                LaguerreFilter(LaguerreFilterParams(length=bad_length))  # type: ignore[arg-type]

        for bad_gamma in (-0.1, 1.0, 1.1, True, False, math.nan, math.inf, -math.inf, "0.8"):
            with self.assertRaises(ValueError):
                LaguerreFilter(LaguerreFilterParams(gamma=bad_gamma))  # type: ignore[arg-type]

        zero_gamma = LaguerreFilter(LaguerreFilterParams(length=20.0, gamma=0.0))
        smoother_history = [0.0, 0.0, 0.0, 0.0]
        for bar_index, sample in enumerate(testdata.INPUT_CLOSE[:20]):
            computed = zero_gamma.update(sample)
            if bar_index == 0:
                self.assertAlmostEqual(computed.ultimate_smoother, sample, delta=0.0)
                self.assertAlmostEqual(computed.laguerre, sample / 16.0, delta=0.0)
            expected_tap = (
                computed.ultimate_smoother
                + 4.0 * smoother_history[0]
                + 6.0 * smoother_history[1]
                + 4.0 * smoother_history[2]
                + smoother_history[3]
            ) / 16.0
            self.assertAlmostEqual(computed.laguerre, expected_tap, delta=1e-13)
            smoother_history = [computed.ultimate_smoother] + smoother_history[:3]

        reference = LaguerreFilter(LaguerreFilterParams(length=20.5, gamma=0.8))
        candidate = LaguerreFilter(LaguerreFilterParams(length=20.5, gamma=0.8))
        for sample in testdata.INPUT_CLOSE[:100]:
            reference.update(sample)
            candidate.update(sample)

        snapshot_before = candidate.state
        missing = candidate.update(math.nan)
        self.assertTrue(math.isnan(missing.laguerre))
        self.assertTrue(math.isnan(missing.ultimate_smoother))
        self.assertEqual(candidate.state, snapshot_before)

        for invalid_sample in (math.inf, -math.inf, True, "bad"):
            with self.assertRaises(ValueError):
                candidate.update(invalid_sample)  # type: ignore[arg-type]
        self.assertEqual(candidate.state, snapshot_before)

        for sample in testdata.INPUT_CLOSE[100:]:
            want = reference.update(sample)
            got = candidate.update(sample)
            self.assertAlmostEqual(got.laguerre, want.laguerre, delta=0.0)
            self.assertAlmostEqual(
                got.ultimate_smoother, want.ultimate_smoother, delta=0.0
            )

        candidate.reset()
        self.assertFalse(candidate.is_primed())
        self.assertEqual(candidate.samples_seen, 0)
        self.assertEqual(candidate.stages, (0.0, 0.0, 0.0, 0.0, 0.0))
        self.assertTrue(math.isnan(candidate.value))
        self.assertTrue(math.isnan(candidate.ultimate_smoother))

        for bar_index, sample in enumerate(testdata.INPUT_CLOSE):
            replayed = candidate.update(sample)
            self._assert_close_or_nan(
                replayed.laguerre,
                testdata.EXPECTED_L20_5_G0_8_LAGUERRE[bar_index],
            )

        bar_indicator = LaguerreFilter(
            LaguerreFilterParams(
                length=10.0, gamma=0.5, bar_component=BarComponent.MEDIAN
            )
        )
        direct_indicator = LaguerreFilter(
            LaguerreFilterParams(length=10.0, gamma=0.5)
        )
        timestamp = datetime.datetime(2025, 7, 1, tzinfo=datetime.timezone.utc)
        for bar_index in range(15):
            bar_sample = Bar(
                time=timestamp + datetime.timedelta(days=bar_index),
                open=testdata.INPUT_OPEN[bar_index],
                high=testdata.INPUT_HIGH[bar_index],
                low=testdata.INPUT_LOW[bar_index],
                close=testdata.INPUT_CLOSE[bar_index],
                volume=1000.0,
            )
            bar_out = bar_indicator.update_bar(bar_sample)
            direct_out = direct_indicator.update(bar_sample.median())
            self.assertEqual(len(bar_out), 2)
            self.assertAlmostEqual(bar_out[0].value, direct_out.laguerre, delta=0.0)
            self.assertAlmostEqual(
                bar_out[1].value, direct_out.ultimate_smoother, delta=0.0
            )

        entity_indicator = LaguerreFilter.create_default()
        self.assertEqual(
            len(entity_indicator.update_scalar(Scalar(timestamp, 100.0))), 2
        )
        self.assertEqual(
            len(
                entity_indicator.update_quote(
                    Quote(timestamp, 99.0, 101.0, 10.0, 10.0)
                )
            ),
            2,
        )
        self.assertEqual(
            len(entity_indicator.update_trade(Trade(timestamp, 102.0, 5.0))), 2
        )

    def test_factory_strict_parameters(self) -> None:
        default_inst = create_indicator(Identifier.LAGUERRE_FILTER, {})
        self.assertEqual(default_inst.metadata().mnemonic, "lgfil(40, 0.8)")

        zero_gamma_inst = create_indicator(
            Identifier.LAGUERRE_FILTER,
            {"length": 20.5, "gamma": 0, "barComponent": BarComponent.MEDIAN.value},
        )
        self.assertEqual(
            zero_gamma_inst.metadata().mnemonic, "lgfil(20.5, 0, hl/2)"
        )

        for bad_params in (
            {"unknown": 1},
            {"length": None},
            {"gamma": None},
            {"length": True},
            {"gamma": False},
            {"length": 0.5},
            {"gamma": -0.1},
            {"gamma": 1.0},
            {"barComponent": 5, "bar_component": 5},
        ):
            with self.assertRaises(ValueError):
                create_indicator(Identifier.LAGUERRE_FILTER, bad_params)


if __name__ == "__main__":
    unittest.main()
