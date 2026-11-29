"""Tests for Ehlers' Ultimate Smoother indicator."""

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
from py.indicators.john_ehlers.ultimate_smoother import test_testdata as data
from py.indicators.john_ehlers.ultimate_smoother.output import UltimateSmootherOutput
from py.indicators.john_ehlers.ultimate_smoother.params import (
    UltimateSmootherParams,
    default_params,
    format_number,
    ultimate_smoother_mnemonic,
)
from py.indicators.john_ehlers.ultimate_smoother.ultimate_smoother import (
    UltimateSmoother,
)

FIXTURE_TOLERANCE = 5e-12
EXACT_TOLERANCE = 1e-13

REFERENCE_CASES: tuple[tuple[str, float, list[float]], ...] = (
    ("P1", 1.0, data.EXPECTED_P1),
    ("P2", 2.0, data.EXPECTED_P2),
    ("P3", 3.0, data.EXPECTED_P3),
    ("P5", 5.0, data.EXPECTED_P5),
    ("P8", 8.0, data.EXPECTED_P8),
    ("P10_5", 10.5, data.EXPECTED_P10_5),
    ("P15", 15.0, data.EXPECTED_P15),
    ("P20", 20.0, data.EXPECTED_P20),
    ("P30", 30.0, data.EXPECTED_P30),
    ("P40", 40.0, data.EXPECTED_P40),
    ("P60", 60.0, data.EXPECTED_P60),
    ("P252", 252.0, data.EXPECTED_P252),
)


class TestUltimateSmoother(unittest.TestCase):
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

    def test_reference_fixtures_all_12_periods(self) -> None:
        self.assertEqual(len(data.INPUT_CLOSE), 252)
        for case_name, period_value, expected_series in REFERENCE_CASES:
            with self.subTest(case=case_name):
                self.assertEqual(len(expected_series), 252)
                indicator = UltimateSmoother(UltimateSmootherParams(period=period_value))
                self.assertEqual(indicator.warmup_bars, 0)
                self.assertFalse(indicator.is_primed())
                self.assertTrue(math.isnan(indicator.value))

                for index, price in enumerate(data.INPUT_CLOSE):
                    actual = indicator.update(price)
                    self.assertTrue(indicator.is_primed())
                    self.assertEqual(indicator.samples_seen, index + 1)
                    if index < 3:
                        self.assertEqual(actual, price)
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
        self.assertEqual(ultimate_smoother_mnemonic(), "ulsm(20)")
        self.assertEqual(ultimate_smoother_mnemonic(default_params()), "ulsm(20)")
        self.assertEqual(
            ultimate_smoother_mnemonic(
                UltimateSmootherParams(
                    period=20.0,
                    bar_component=DEFAULT_BAR_COMPONENT,
                    quote_component=DEFAULT_QUOTE_COMPONENT,
                    trade_component=DEFAULT_TRADE_COMPONENT,
                )
            ),
            "ulsm(20)",
        )
        self.assertEqual(
            ultimate_smoother_mnemonic(UltimateSmootherParams(period=10.5)),
            "ulsm(10.5)",
        )
        self.assertEqual(
            ultimate_smoother_mnemonic(
                UltimateSmootherParams(
                    period=15.0, bar_component=BarComponent.MEDIAN
                )
            ),
            "ulsm(15, hl/2)",
        )
        self.assertEqual(
            ultimate_smoother_mnemonic(
                UltimateSmootherParams(
                    period=15.0, quote_component=QuoteComponent.BID
                )
            ),
            "ulsm(15, b)",
        )
        self.assertEqual(
            ultimate_smoother_mnemonic(
                UltimateSmootherParams(
                    period=15.0, trade_component=TradeComponent.VOLUME
                )
            ),
            "ulsm(15, v)",
        )
        self.assertEqual(
            ultimate_smoother_mnemonic(
                UltimateSmootherParams(
                    period=15.0,
                    bar_component=BarComponent.TYPICAL,
                    quote_component=QuoteComponent.ASK,
                )
            ),
            "ulsm(15, hlc/3, a)",
        )
        self.assertEqual(
            ultimate_smoother_mnemonic(
                UltimateSmootherParams(
                    period=15.0,
                    bar_component=BarComponent.OPEN,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "ulsm(15, o, v)",
        )
        self.assertEqual(
            ultimate_smoother_mnemonic(
                UltimateSmootherParams(
                    period=15.0,
                    quote_component=QuoteComponent.WEIGHTED,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "ulsm(15, (bbs+aas)/(bs+as), v)",
        )
        self.assertEqual(
            ultimate_smoother_mnemonic(
                UltimateSmootherParams(
                    period=15.0,
                    bar_component=BarComponent.AVERAGE,
                    quote_component=QuoteComponent.ASK,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "ulsm(15, ohlc/4, a, v)",
        )

        indicator = UltimateSmoother.create_default()
        meta = indicator.metadata()
        self.assertEqual(meta.identifier, Identifier.ULTIMATE_SMOOTHER)
        self.assertEqual(meta.mnemonic, "ulsm(20)")
        self.assertEqual(meta.description, "Ultimate Smoother ulsm(20)")
        self.assertEqual(len(meta.outputs), 1)
        self.assertEqual(meta.outputs[0].kind, int(UltimateSmootherOutput.VALUE))
        self.assertEqual(meta.outputs[0].shape, Shape.SCALAR)
        self.assertEqual(meta.outputs[0].mnemonic, "ulsm(20)")
        self.assertEqual(meta.outputs[0].description, "Ultimate Smoother ulsm(20)")

        descriptor = descriptor_of(Identifier.ULTIMATE_SMOOTHER)
        self.assertIsNotNone(descriptor)
        assert descriptor is not None
        self.assertEqual(descriptor.family, "John Ehlers")
        self.assertEqual(descriptor.adaptivity, Adaptivity.STATIC)
        self.assertEqual(descriptor.input_requirement, InputRequirement.SCALAR_INPUT)
        self.assertEqual(descriptor.volume_usage, VolumeUsage.NO_VOLUME)
        self.assertEqual(len(descriptor.outputs), 1)
        self.assertEqual(descriptor.outputs[0].role, Role.SMOOTHER)
        self.assertEqual(descriptor.outputs[0].pane, Pane.PRICE)
        self.assertEqual(descriptor.outputs[0].shape, Shape.SCALAR)

    def test_entity_routing(self) -> None:
        base_time = datetime.datetime(2026, 1, 1, tzinfo=datetime.timezone.utc)
        bar_open = UltimateSmoother(
            UltimateSmootherParams(bar_component=BarComponent.OPEN)
        )
        scalar_direct = UltimateSmoother.create_default()
        quote_mid = UltimateSmoother.create_default()
        trade_price = UltimateSmoother.create_default()

        for index in range(30):
            timestamp = base_time + datetime.timedelta(days=index)
            open_price = data.INPUT_OPEN[index]
            bar = Bar(
                timestamp,
                open_price,
                data.INPUT_HIGH[index],
                data.INPUT_LOW[index],
                data.INPUT_CLOSE[index],
                1000.0,
            )
            scalar = Scalar(timestamp, open_price)
            quote = Quote(timestamp, open_price - 1.0, open_price + 1.0, 10.0, 10.0)
            trade = Trade(timestamp, open_price, 25.0)

            bar_out = bar_open.update_bar(bar)
            scalar_out = scalar_direct.update_scalar(scalar)
            quote_out = quote_mid.update_quote(quote)
            trade_out = trade_price.update_trade(trade)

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

    def test_constant_ramp_zero_and_scale_properties(self) -> None:
        zero_ind = UltimateSmoother.create_default()
        self.assertEqual(zero_ind.update(0.0), 0.0)
        self.assertTrue(zero_ind.is_primed())
        self.assertEqual(zero_ind.update(-1.0), -1.0)

        for _, period_value, _ in REFERENCE_CASES:
            const_ind = UltimateSmoother(UltimateSmootherParams(period=period_value))
            ramp_ind = UltimateSmoother(UltimateSmootherParams(period=period_value))
            for step in range(252):
                self.assertAlmostEqual(const_ind.update(25.0), 25.0, delta=1e-9)
                ramp_price = 10.0 + 0.75 * step
                self.assertAlmostEqual(
                    ramp_ind.update(ramp_price), ramp_price, delta=1e-8
                )

        base_ind = UltimateSmoother.create_default()
        scaled_ind = UltimateSmoother.create_default()
        for price in data.INPUT_CLOSE:
            base_out = base_ind.update(price)
            scaled_out = scaled_ind.update(8.0 * price)
            self._assert_close_or_nan(8.0 * base_out, scaled_out, 1e-10)

    def test_nan_invalid_overflow_reset_and_factory(self) -> None:
        subject = UltimateSmoother.create_default()
        clean = UltimateSmoother.create_default()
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

        overflow_ind = UltimateSmoother.create_default()
        for extreme in (1e308, -1e308, 1e308):
            overflow_ind.update(extreme)
        overflow_before = overflow_ind.state
        with self.assertRaises(ValueError):
            overflow_ind.update(1e308)
        self.assertEqual(overflow_ind.state, overflow_before)

        subject.reset()
        fresh = UltimateSmoother.create_default()
        self.assertEqual(subject.state, fresh.state)
        self.assertFalse(subject.is_primed())
        self.assertTrue(math.isnan(subject.value))
        for price in data.INPUT_CLOSE[:25]:
            self._assert_close_or_nan(
                subject.update(price), fresh.update(price), EXACT_TOLERANCE
            )

        for bad_params in (
            UltimateSmootherParams(period=0.0),
            UltimateSmootherParams(period=0.5),
            UltimateSmootherParams(period=0.999999),
            UltimateSmootherParams(period=-1.0),
            UltimateSmootherParams(period=math.nan),
            UltimateSmootherParams(period=math.inf),
            UltimateSmootherParams(period=-math.inf),
            UltimateSmootherParams(period=True),  # type: ignore[arg-type]
            UltimateSmootherParams(period=False),  # type: ignore[arg-type]
        ):
            with self.subTest(bad_params=bad_params), self.assertRaises(ValueError):
                UltimateSmoother(bad_params)

        default_ind = create_indicator(Identifier.ULTIMATE_SMOOTHER)
        self.assertEqual(default_ind.metadata().mnemonic, "ulsm(20)")
        custom_ind = create_indicator(
            Identifier.ULTIMATE_SMOOTHER,
            {"period": 10.5, "barComponent": int(BarComponent.MEDIAN)},
        )
        self.assertEqual(custom_ind.metadata().mnemonic, "ulsm(10.5, hl/2)")
        for bad_dict in (
            {"unknownKey": 1},
            {"period": None},
            {"period": True},
            {"period": 0.5},
            {"period": "20"},
        ):
            with self.subTest(bad_dict=bad_dict), self.assertRaises(ValueError):
                create_indicator(Identifier.ULTIMATE_SMOOTHER, bad_dict)


if __name__ == "__main__":
    unittest.main()
