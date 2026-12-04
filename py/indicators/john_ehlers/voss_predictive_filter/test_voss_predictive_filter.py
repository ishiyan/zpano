"""Unit tests for Ehlers' Voss Predictive Filter (VOSS)."""

from __future__ import annotations

import datetime
import math
from typing import Any
import unittest

from py.entities.bar import Bar
from py.entities.bar_component import BarComponent
from py.entities.quote import Quote
from py.entities.quote_component import QuoteComponent
from py.entities.scalar import Scalar
from py.entities.trade import Trade
from py.entities.trade_component import TradeComponent
from py.indicators.core.descriptors import descriptor_of
from py.indicators.core.identifier import Identifier
from py.indicators.core.outputs.shape import Shape
from py.indicators.core.pane import Pane
from py.indicators.core.role import Role
from py.indicators.factory.factory import create_indicator
from py.indicators.john_ehlers.voss_predictive_filter import (
    VossPredictiveFilter,
    VossPredictiveFilterOutput,
    VossPredictiveFilterParams,
    default_params,
    voss_predictive_filter_bandpass_mnemonic,
    voss_predictive_filter_mnemonic,
)
from py.indicators.john_ehlers.voss_predictive_filter import test_testdata as testdata

TOLERANCE: float = 1e-13

REFERENCE_CASES: tuple[
    tuple[int, int, float, list[float], list[float]], ...
] = (
    (20, 3, 0.25, testdata.EXPECTED_P20_PR3_B0_25_VOSS, testdata.EXPECTED_P20_PR3_B0_25_BPF),
    (20, 1, 0.25, testdata.EXPECTED_P20_PR1_B0_25_VOSS, testdata.EXPECTED_P20_PR1_B0_25_BPF),
    (20, 2, 0.25, testdata.EXPECTED_P20_PR2_B0_25_VOSS, testdata.EXPECTED_P20_PR2_B0_25_BPF),
    (10, 1, 0.25, testdata.EXPECTED_P10_PR1_B0_25_VOSS, testdata.EXPECTED_P10_PR1_B0_25_BPF),
    (10, 3, 0.25, testdata.EXPECTED_P10_PR3_B0_25_VOSS, testdata.EXPECTED_P10_PR3_B0_25_BPF),
    (14, 1, 0.25, testdata.EXPECTED_P14_PR1_B0_25_VOSS, testdata.EXPECTED_P14_PR1_B0_25_BPF),
    (14, 3, 0.25, testdata.EXPECTED_P14_PR3_B0_25_VOSS, testdata.EXPECTED_P14_PR3_B0_25_BPF),
    (30, 1, 0.25, testdata.EXPECTED_P30_PR1_B0_25_VOSS, testdata.EXPECTED_P30_PR1_B0_25_BPF),
    (30, 3, 0.25, testdata.EXPECTED_P30_PR3_B0_25_VOSS, testdata.EXPECTED_P30_PR3_B0_25_BPF),
    (48, 1, 0.25, testdata.EXPECTED_P48_PR1_B0_25_VOSS, testdata.EXPECTED_P48_PR1_B0_25_BPF),
    (48, 3, 0.25, testdata.EXPECTED_P48_PR3_B0_25_VOSS, testdata.EXPECTED_P48_PR3_B0_25_BPF),
    (3, 1, 0.25, testdata.EXPECTED_P3_PR1_B0_25_VOSS, testdata.EXPECTED_P3_PR1_B0_25_BPF),
    (20, 3, 0.1, testdata.EXPECTED_P20_PR3_B0_1_VOSS, testdata.EXPECTED_P20_PR3_B0_1_BPF),
    (20, 3, 0.5, testdata.EXPECTED_P20_PR3_B0_5_VOSS, testdata.EXPECTED_P20_PR3_B0_5_BPF),
    (20, 3, 0.7, testdata.EXPECTED_P20_PR3_B0_7_VOSS, testdata.EXPECTED_P20_PR3_B0_7_BPF),
    (20, 0, 0.25, testdata.EXPECTED_P20_PR0_B0_25_VOSS, testdata.EXPECTED_P20_PR0_B0_25_BPF),
    (20, 4, 0.25, testdata.EXPECTED_P20_PR4_B0_25_VOSS, testdata.EXPECTED_P20_PR4_B0_25_BPF),
    (20, 8, 0.25, testdata.EXPECTED_P20_PR8_B0_25_VOSS, testdata.EXPECTED_P20_PR8_B0_25_BPF),
    (126, 3, 0.25, testdata.EXPECTED_P126_PR3_B0_25_VOSS, testdata.EXPECTED_P126_PR3_B0_25_BPF),
    (252, 3, 0.25, testdata.EXPECTED_P252_PR3_B0_25_VOSS, testdata.EXPECTED_P252_PR3_B0_25_BPF),
)


class TestVossPredictiveFilter(unittest.TestCase):
    """Tests for VossPredictiveFilter streaming behavior, metadata, and factory."""

    def _assert_close_or_nan(
        self,
        actual: float,
        expected: float,
        message: str = "",
    ) -> None:
        if math.isnan(expected):
            self.assertTrue(
                math.isnan(actual),
                message or f"expected NaN, got {actual}",
            )
            return
        self.assertFalse(
            math.isnan(actual),
            message or f"expected {expected}, got NaN",
        )
        allowed = max(TOLERANCE, TOLERANCE * abs(expected))
        self.assertAlmostEqual(actual, expected, delta=allowed, msg=message)

    def test_all_twenty_reference_cases(self) -> None:
        self.assertEqual(len(REFERENCE_CASES), 20)
        self.assertEqual(len(testdata.INPUT_CLOSE), 252)

        for period, predict, bandwidth, expected_voss, expected_bpf in REFERENCE_CASES:
            with self.subTest(period=period, predict=predict, bandwidth=bandwidth):
                indicator = VossPredictiveFilter(
                    VossPredictiveFilterParams(
                        period=period,
                        predict=predict,
                        bandwidth=bandwidth,
                    )
                )
                self.assertEqual(indicator.period, period)
                self.assertEqual(indicator.predict, predict)
                self.assertEqual(indicator.bandwidth, bandwidth)
                self.assertEqual(indicator.order, 3 * predict)
                self.assertEqual(indicator.warmup_bars, 5)
                self.assertFalse(indicator.is_primed())

                for index, close_price in enumerate(testdata.INPUT_CLOSE):
                    computed = indicator.update(close_price)
                    self.assertEqual(indicator.is_primed(), index >= 5)
                    self._assert_close_or_nan(
                        computed.voss,
                        expected_voss[index],
                        f"bar {index} voss",
                    )
                    self._assert_close_or_nan(
                        computed.bandpass,
                        expected_bpf[index],
                        f"bar {index} bandpass",
                    )
                    if index < 5:
                        self.assertTrue(math.isnan(indicator.voss))
                        self.assertTrue(math.isnan(indicator.bandpass))
                    else:
                        self.assertEqual(indicator.voss, computed.voss)
                        self.assertEqual(indicator.bandpass, computed.bandpass)

    def test_mnemonics_and_metadata(self) -> None:
        defaults = default_params()
        self.assertEqual(defaults.period, 20)
        self.assertEqual(defaults.predict, 3)
        self.assertEqual(defaults.bandwidth, 0.25)
        self.assertEqual(voss_predictive_filter_mnemonic(), "voss(20, 3, 0.25)")
        self.assertEqual(
            voss_predictive_filter_bandpass_mnemonic(),
            "voss-bpf(20, 3, 0.25)",
        )

        # Individual components and combinations of two
        self.assertEqual(
            voss_predictive_filter_mnemonic(
                VossPredictiveFilterParams(bar_component=BarComponent.MEDIAN)
            ),
            "voss(20, 3, 0.25, hl/2)",
        )
        self.assertEqual(
            voss_predictive_filter_mnemonic(
                VossPredictiveFilterParams(quote_component=QuoteComponent.BID)
            ),
            "voss(20, 3, 0.25, b)",
        )
        self.assertEqual(
            voss_predictive_filter_mnemonic(
                VossPredictiveFilterParams(trade_component=TradeComponent.VOLUME)
            ),
            "voss(20, 3, 0.25, v)",
        )
        self.assertEqual(
            voss_predictive_filter_mnemonic(
                VossPredictiveFilterParams(
                    period=14,
                    predict=1,
                    bandwidth=0.5,
                    bar_component=BarComponent.TYPICAL,
                    quote_component=QuoteComponent.ASK,
                )
            ),
            "voss(14, 1, 0.5, hlc/3, a)",
        )
        self.assertEqual(
            voss_predictive_filter_bandpass_mnemonic(
                VossPredictiveFilterParams(
                    bar_component=BarComponent.OPEN,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "voss-bpf(20, 3, 0.25, o, v)",
        )

        indicator = VossPredictiveFilter.create_default()
        meta = indicator.metadata()
        self.assertEqual(meta.identifier, Identifier.VOSS_PREDICTIVE_FILTER)
        self.assertEqual(meta.mnemonic, "voss(20, 3, 0.25)")
        self.assertEqual(meta.description, "Voss predictive filter voss(20, 3, 0.25)")
        self.assertEqual(len(meta.outputs), 2)
        self.assertEqual(meta.outputs[0].kind, VossPredictiveFilterOutput.VOSS)
        self.assertEqual(meta.outputs[0].shape, Shape.SCALAR)
        self.assertEqual(meta.outputs[0].mnemonic, "voss(20, 3, 0.25)")
        self.assertEqual(meta.outputs[1].kind, VossPredictiveFilterOutput.BANDPASS)
        self.assertEqual(meta.outputs[1].shape, Shape.SCALAR)
        self.assertEqual(meta.outputs[1].mnemonic, "voss-bpf(20, 3, 0.25)")

        descriptor = descriptor_of(Identifier.VOSS_PREDICTIVE_FILTER)
        self.assertIsNotNone(descriptor)
        assert descriptor is not None
        self.assertEqual(descriptor.family, "John Ehlers")
        self.assertEqual(descriptor.outputs[0].role, Role.OSCILLATOR)
        self.assertEqual(descriptor.outputs[0].pane, Pane.OWN)
        self.assertEqual(descriptor.outputs[1].role, Role.SIGNAL)
        self.assertEqual(descriptor.outputs[1].pane, Pane.OWN)

    def test_validation_nan_overflow_reset_and_zero_order(self) -> None:
        invalid_params: tuple[Any, ...] = (
            VossPredictiveFilterParams(period=0),
            VossPredictiveFilterParams(period=2),
            VossPredictiveFilterParams(period=-5),
            VossPredictiveFilterParams(period=True),  # type: ignore[arg-type]
            VossPredictiveFilterParams(period=20.0),  # type: ignore[arg-type]
            VossPredictiveFilterParams(predict=-1),
            VossPredictiveFilterParams(predict=True),  # type: ignore[arg-type]
            VossPredictiveFilterParams(predict=1.5),  # type: ignore[arg-type]
            VossPredictiveFilterParams(bandwidth=0.0),
            VossPredictiveFilterParams(bandwidth=-0.25),
            VossPredictiveFilterParams(bandwidth=5.0),
            VossPredictiveFilterParams(bandwidth=math.nan),
            VossPredictiveFilterParams(bandwidth=math.inf),
            VossPredictiveFilterParams(bandwidth=1e-20),
            VossPredictiveFilterParams(bandwidth=True),  # type: ignore[arg-type]
        )
        for bad_params in invalid_params:
            with self.assertRaises(ValueError):
                VossPredictiveFilter(bad_params)

        zero_order = VossPredictiveFilter(
            VossPredictiveFilterParams(period=20, predict=0, bandwidth=0.25)
        )
        for close_price in testdata.INPUT_CLOSE:
            pair = zero_order.update(close_price)
            if not math.isnan(pair.bandpass):
                self._assert_close_or_nan(pair.voss, 1.5 * pair.bandpass)

        reference = VossPredictiveFilter.create_default()
        subject = VossPredictiveFilter.create_default()
        for close_price in testdata.INPUT_CLOSE[:25]:
            reference.update(close_price)
            subject.update(close_price)

        snapshot = subject.state
        missing = subject.update(math.nan)
        self.assertTrue(math.isnan(missing.voss))
        self.assertTrue(math.isnan(missing.bandpass))
        self.assertEqual(subject.state, snapshot)

        for bad_sample in (math.inf, -math.inf, True, "bad"):
            with self.assertRaises(ValueError):
                subject.update(bad_sample)  # type: ignore[arg-type]
            self.assertEqual(subject.state, snapshot)

        for close_price in testdata.INPUT_CLOSE[25:]:
            self.assertEqual(subject.update(close_price), reference.update(close_price))

        extreme = VossPredictiveFilter.create_default()
        for _ in range(5):
            extreme.update(-1e308)
        with self.assertRaises(ValueError):
            extreme.update(1e308)
        self.assertEqual(extreme.samples_seen, 5)
        self.assertFalse(extreme.is_primed())

        subject.reset()
        self.assertFalse(subject.is_primed())
        self.assertEqual(subject.samples_seen, 0)
        for index, close_price in enumerate(testdata.INPUT_CLOSE):
            replayed = subject.update(close_price)
            self._assert_close_or_nan(
                replayed.voss,
                testdata.EXPECTED_P20_PR3_B0_25_VOSS[index],
            )
            self._assert_close_or_nan(
                replayed.bandpass,
                testdata.EXPECTED_P20_PR3_B0_25_BPF[index],
            )

    def test_entity_updates_and_factory(self) -> None:
        bar_indicator = VossPredictiveFilter(
            VossPredictiveFilterParams(bar_component=BarComponent.MEDIAN)
        )
        direct_indicator = VossPredictiveFilter.create_default()
        base_time = datetime.datetime(2020, 1, 1, tzinfo=datetime.timezone.utc)

        for index in range(20):
            bar_sample = Bar(
                time=base_time + datetime.timedelta(days=index),
                open=testdata.INPUT_OPEN[index],
                high=testdata.INPUT_HIGH[index],
                low=testdata.INPUT_LOW[index],
                close=testdata.INPUT_CLOSE[index],
                volume=1000.0,
            )
            bar_out = bar_indicator.update_bar(bar_sample)
            direct_out = direct_indicator.update(bar_sample.median())
            self.assertEqual(len(bar_out), 2)
            self._assert_close_or_nan(bar_out[0].value, direct_out.voss)
            self._assert_close_or_nan(bar_out[1].value, direct_out.bandpass)

        entity_indicator = VossPredictiveFilter.create_default()
        self.assertEqual(len(entity_indicator.update_scalar(Scalar(base_time, 100.0))), 2)
        self.assertEqual(
            len(entity_indicator.update_quote(Quote(base_time, 99.0, 101.0, 10.0, 10.0))),
            2,
        )
        self.assertEqual(
            len(entity_indicator.update_trade(Trade(base_time, 100.5, 5.0))),
            2,
        )

        from_factory_default = create_indicator(Identifier.VOSS_PREDICTIVE_FILTER, {})
        self.assertEqual(from_factory_default.metadata().mnemonic, "voss(20, 3, 0.25)")

        from_factory_custom = create_indicator(
            Identifier.VOSS_PREDICTIVE_FILTER,
            {
                "period": 14,
                "predict": 1,
                "bandwidth": 0.5,
                "barComponent": int(BarComponent.MEDIAN),
            },
        )
        self.assertEqual(
            from_factory_custom.metadata().mnemonic,
            "voss(14, 1, 0.5, hl/2)",
        )

        for bad_dict in (
            {"unknown": 1},
            {"period": None},
            {"predict": None},
            {"bandwidth": None},
            {"period": 2},
            {"predict": -1},
            {"bandwidth": 0.0},
            {"period": 10, "barComponent": 5, "bar_component": 5},
        ):
            with self.assertRaises(ValueError):
                create_indicator(Identifier.VOSS_PREDICTIVE_FILTER, bad_dict)


if __name__ == "__main__":
    unittest.main()
