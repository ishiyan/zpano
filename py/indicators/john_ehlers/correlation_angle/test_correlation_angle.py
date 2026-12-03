"""Unit tests for Ehlers' Correlation Angle (CORA)."""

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
from py.indicators.john_ehlers.correlation_angle import (
    CorrelationAngle,
    CorrelationAngleOutput,
    CorrelationAngleParams,
    correlation_angle_imag_mnemonic,
    correlation_angle_mnemonic,
    correlation_angle_real_mnemonic,
    correlation_angle_state_mnemonic,
    default_params,
)
from py.indicators.john_ehlers.correlation_angle import test_testdata as testdata

TOLERANCE: float = 1e-13

REFERENCE_CASES: tuple[
    tuple[int, float, list[float], list[float], list[float], list[float]], ...
] = (
    (
        20,
        20.0,
        testdata.EXPECTED_P20_IP20_ANGLE,
        testdata.EXPECTED_P20_IP20_STATE,
        testdata.EXPECTED_P20_IP20_REAL,
        testdata.EXPECTED_P20_IP20_IMAG,
    ),
    (
        14,
        0.0,
        testdata.EXPECTED_P14_IP0_ANGLE,
        testdata.EXPECTED_P14_IP0_STATE,
        testdata.EXPECTED_P14_IP0_REAL,
        testdata.EXPECTED_P14_IP0_IMAG,
    ),
    (
        20,
        0.0,
        testdata.EXPECTED_P20_IP0_ANGLE,
        testdata.EXPECTED_P20_IP0_STATE,
        testdata.EXPECTED_P20_IP0_REAL,
        testdata.EXPECTED_P20_IP0_IMAG,
    ),
    (
        10,
        0.0,
        testdata.EXPECTED_P10_IP0_ANGLE,
        testdata.EXPECTED_P10_IP0_STATE,
        testdata.EXPECTED_P10_IP0_REAL,
        testdata.EXPECTED_P10_IP0_IMAG,
    ),
    (
        40,
        0.0,
        testdata.EXPECTED_P40_IP0_ANGLE,
        testdata.EXPECTED_P40_IP0_STATE,
        testdata.EXPECTED_P40_IP0_REAL,
        testdata.EXPECTED_P40_IP0_IMAG,
    ),
    (
        60,
        0.0,
        testdata.EXPECTED_P60_IP0_ANGLE,
        testdata.EXPECTED_P60_IP0_STATE,
        testdata.EXPECTED_P60_IP0_REAL,
        testdata.EXPECTED_P60_IP0_IMAG,
    ),
    (
        3,
        0.0,
        testdata.EXPECTED_P3_IP0_ANGLE,
        testdata.EXPECTED_P3_IP0_STATE,
        testdata.EXPECTED_P3_IP0_REAL,
        testdata.EXPECTED_P3_IP0_IMAG,
    ),
    (
        4,
        0.0,
        testdata.EXPECTED_P4_IP0_ANGLE,
        testdata.EXPECTED_P4_IP0_STATE,
        testdata.EXPECTED_P4_IP0_REAL,
        testdata.EXPECTED_P4_IP0_IMAG,
    ),
    (
        5,
        0.0,
        testdata.EXPECTED_P5_IP0_ANGLE,
        testdata.EXPECTED_P5_IP0_STATE,
        testdata.EXPECTED_P5_IP0_REAL,
        testdata.EXPECTED_P5_IP0_IMAG,
    ),
    (
        252,
        0.0,
        testdata.EXPECTED_P252_IP0_ANGLE,
        testdata.EXPECTED_P252_IP0_STATE,
        testdata.EXPECTED_P252_IP0_REAL,
        testdata.EXPECTED_P252_IP0_IMAG,
    ),
    (
        253,
        0.0,
        testdata.EXPECTED_P253_IP0_ANGLE,
        testdata.EXPECTED_P253_IP0_STATE,
        testdata.EXPECTED_P253_IP0_REAL,
        testdata.EXPECTED_P253_IP0_IMAG,
    ),
    (
        20,
        21.0,
        testdata.EXPECTED_P20_IP21_ANGLE,
        testdata.EXPECTED_P20_IP21_STATE,
        testdata.EXPECTED_P20_IP21_REAL,
        testdata.EXPECTED_P20_IP21_IMAG,
    ),
    (
        20,
        30.0,
        testdata.EXPECTED_P20_IP30_ANGLE,
        testdata.EXPECTED_P20_IP30_STATE,
        testdata.EXPECTED_P20_IP30_REAL,
        testdata.EXPECTED_P20_IP30_IMAG,
    ),
    (
        20,
        15.0,
        testdata.EXPECTED_P20_IP15_ANGLE,
        testdata.EXPECTED_P20_IP15_STATE,
        testdata.EXPECTED_P20_IP15_REAL,
        testdata.EXPECTED_P20_IP15_IMAG,
    ),
    (
        20,
        40.0,
        testdata.EXPECTED_P20_IP40_ANGLE,
        testdata.EXPECTED_P20_IP40_STATE,
        testdata.EXPECTED_P20_IP40_REAL,
        testdata.EXPECTED_P20_IP40_IMAG,
    ),
    (
        20,
        20.5,
        testdata.EXPECTED_P20_IP20_5_ANGLE,
        testdata.EXPECTED_P20_IP20_5_STATE,
        testdata.EXPECTED_P20_IP20_5_REAL,
        testdata.EXPECTED_P20_IP20_5_IMAG,
    ),
)


class TestCorrelationAngle(unittest.TestCase):
    def _assert_close_or_nan(
        self,
        actual: float,
        expected: float,
        bar_index: int,
        label: str,
    ) -> None:
        if math.isnan(expected):
            self.assertTrue(
                math.isnan(actual),
                f"{label} bar {bar_index}: expected NaN, got {actual}",
            )
        else:
            allowed_delta = max(TOLERANCE, TOLERANCE * abs(expected))
            self.assertAlmostEqual(
                actual,
                expected,
                delta=allowed_delta,
                msg=f"{label} bar {bar_index}: expected {expected}, got {actual}",
            )

    def test_reference_series_all_sixteen_cases(self) -> None:
        input_close = testdata.INPUT_CLOSE
        self.assertEqual(len(input_close), 252)

        for (
            period,
            input_period,
            expected_angle,
            expected_state,
            expected_real,
            expected_imag,
        ) in REFERENCE_CASES:
            with self.subTest(period=period, input_period=input_period):
                indicator = CorrelationAngle(
                    CorrelationAngleParams(period=period, input_period=input_period)
                )
                self.assertEqual(indicator.warmup_bars, period - 1)

                for bar_index, close_price in enumerate(input_close):
                    computed = indicator.update(close_price)
                    self.assertEqual(indicator.is_primed(), bar_index >= period - 1)
                    self._assert_close_or_nan(
                        computed.angle, expected_angle[bar_index], bar_index, "angle"
                    )
                    if math.isnan(expected_state[bar_index]):
                        self.assertTrue(math.isnan(computed.state))
                    else:
                        self.assertEqual(computed.state, expected_state[bar_index])
                    self._assert_close_or_nan(
                        computed.real, expected_real[bar_index], bar_index, "real"
                    )
                    self._assert_close_or_nan(
                        computed.imag, expected_imag[bar_index], bar_index, "imag"
                    )

    def test_mnemonics_metadata_and_descriptor(self) -> None:
        self.assertEqual(correlation_angle_mnemonic(default_params()), "cora(20, 20)")
        self.assertEqual(
            correlation_angle_state_mnemonic(default_params()), "cora-state(20, 20)"
        )
        self.assertEqual(
            correlation_angle_real_mnemonic(default_params()), "cora-real(20, 20)"
        )
        self.assertEqual(
            correlation_angle_imag_mnemonic(default_params()), "cora-imag(20, 20)"
        )

        self.assertEqual(
            correlation_angle_mnemonic(
                CorrelationAngleParams(period=14, input_period=0.0)
            ),
            "cora(14, 0)",
        )
        self.assertEqual(
            correlation_angle_mnemonic(
                CorrelationAngleParams(
                    period=20,
                    input_period=20.5,
                    bar_component=BarComponent.MEDIAN,
                )
            ),
            "cora(20, 20.5, hl/2)",
        )
        self.assertEqual(
            correlation_angle_mnemonic(
                CorrelationAngleParams(
                    period=20,
                    input_period=0.0,
                    quote_component=QuoteComponent.BID,
                )
            ),
            "cora(20, 0, b)",
        )
        self.assertEqual(
            correlation_angle_mnemonic(
                CorrelationAngleParams(
                    period=20,
                    input_period=0.0,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "cora(20, 0, v)",
        )
        self.assertEqual(
            correlation_angle_mnemonic(
                CorrelationAngleParams(
                    period=20,
                    input_period=0.0,
                    bar_component=BarComponent.OPEN,
                    quote_component=QuoteComponent.ASK,
                )
            ),
            "cora(20, 0, o, a)",
        )
        self.assertEqual(
            correlation_angle_mnemonic(
                CorrelationAngleParams(
                    period=20,
                    input_period=0.0,
                    bar_component=BarComponent.HIGH,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "cora(20, 0, h, v)",
        )
        self.assertEqual(
            correlation_angle_mnemonic(
                CorrelationAngleParams(
                    period=20,
                    input_period=0.0,
                    quote_component=QuoteComponent.ASK,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "cora(20, 0, a, v)",
        )

        indicator = CorrelationAngle.create_default()
        meta = indicator.metadata()
        self.assertEqual(meta.identifier, Identifier.CORRELATION_ANGLE)
        self.assertEqual(meta.mnemonic, "cora(20, 20)")
        self.assertEqual(meta.description, "Correlation angle cora(20, 20)")
        self.assertEqual(len(meta.outputs), 4)
        self.assertEqual(meta.outputs[CorrelationAngleOutput.ANGLE].mnemonic, "cora(20, 20)")
        self.assertEqual(meta.outputs[CorrelationAngleOutput.STATE].mnemonic, "cora-state(20, 20)")
        self.assertEqual(meta.outputs[CorrelationAngleOutput.REAL].mnemonic, "cora-real(20, 20)")
        self.assertEqual(meta.outputs[CorrelationAngleOutput.IMAG].mnemonic, "cora-imag(20, 20)")
        for output_meta in meta.outputs:
            self.assertEqual(output_meta.shape, Shape.SCALAR)

        descriptor = descriptor_of(Identifier.CORRELATION_ANGLE)
        assert descriptor is not None
        self.assertEqual(descriptor.family, "John Ehlers")
        self.assertEqual(descriptor.outputs[0].role, Role.CYCLE_PHASE)
        self.assertEqual(descriptor.outputs[1].role, Role.REGIME_FLAG)
        self.assertEqual(descriptor.outputs[2].role, Role.CORRELATION)
        self.assertEqual(descriptor.outputs[3].role, Role.CORRELATION)
        for output_desc in descriptor.outputs:
            self.assertEqual(output_desc.pane, Pane.OWN)

    def test_validation_nan_reset_entities_and_factory(self) -> None:
        invalid_periods: tuple[Any, ...] = (0, -5, True, False, 20.0, "20")
        for bad_period in invalid_periods:
            with self.assertRaises(ValueError):
                CorrelationAngle(CorrelationAngleParams(period=bad_period))

        invalid_input_periods: tuple[Any, ...] = (-0.1, math.inf, -math.inf, math.nan, True)
        for bad_input_period in invalid_input_periods:
            with self.assertRaises(ValueError):
                CorrelationAngle(CorrelationAngleParams(period=20, input_period=bad_input_period))

        reference = CorrelationAngle(CorrelationAngleParams(period=20, input_period=20.0))
        candidate = CorrelationAngle(CorrelationAngleParams(period=20, input_period=20.0))
        for price in testdata.INPUT_CLOSE[:30]:
            reference.update(price)
            candidate.update(price)

        snapshot_before = candidate.state
        missing = candidate.update(math.nan)
        self.assertTrue(all(math.isnan(item) for item in missing))
        self.assertEqual(candidate.state, snapshot_before)

        invalid_samples: tuple[Any, ...] = (math.inf, -math.inf, True)
        for invalid_sample in invalid_samples:
            with self.assertRaises(ValueError):
                candidate.update(invalid_sample)
            self.assertEqual(candidate.state, snapshot_before)

        for price in testdata.INPUT_CLOSE[30:]:
            self.assertEqual(candidate.update(price), reference.update(price))

        overflow = CorrelationAngle(CorrelationAngleParams(period=3, input_period=0.0))
        overflow.update(3e153)
        overflow.update(-3e153)
        with self.assertRaises(ValueError):
            overflow.update(3e153)
        self.assertEqual(overflow.samples_seen, 2)

        tiny_input_period = CorrelationAngle(
            CorrelationAngleParams(period=20, input_period=5e-324)
        )
        with self.assertRaises(ValueError):
            tiny_input_period.update(1.0)
        self.assertEqual(tiny_input_period.samples_seen, 0)

        candidate.reset()
        self.assertFalse(candidate.is_primed())
        self.assertEqual(candidate.samples_seen, 0)
        for bar_index, price in enumerate(testdata.INPUT_CLOSE):
            replayed = candidate.update(price)
            self._assert_close_or_nan(
                replayed.angle, testdata.EXPECTED_P20_IP20_ANGLE[bar_index], bar_index, "reset"
            )

        bar_indicator = CorrelationAngle(
            CorrelationAngleParams(
                period=10,
                input_period=0.0,
                bar_component=BarComponent.MEDIAN,
            )
        )
        direct_indicator = CorrelationAngle(
            CorrelationAngleParams(period=10, input_period=0.0)
        )
        base_time = datetime.datetime(2026, 1, 1, tzinfo=datetime.timezone.utc)
        for bar_index in range(20):
            bar_sample = Bar(
                time=base_time + datetime.timedelta(minutes=bar_index),
                open=testdata.INPUT_OPEN[bar_index],
                high=testdata.INPUT_HIGH[bar_index],
                low=testdata.INPUT_LOW[bar_index],
                close=testdata.INPUT_CLOSE[bar_index],
                volume=1000.0,
            )
            bar_outputs = bar_indicator.update_bar(bar_sample)
            direct_outputs = direct_indicator.update(bar_sample.median())
            self.assertEqual(len(bar_outputs), 4)
            self._assert_close_or_nan(
                bar_outputs[0].value, direct_outputs.angle, bar_index, "bar.angle"
            )

        entity_indicator = CorrelationAngle(
            CorrelationAngleParams(period=2, input_period=0.0)
        )
        self.assertEqual(
            len(entity_indicator.update_scalar(Scalar(base_time, 100.0))), 4
        )
        self.assertEqual(
            len(entity_indicator.update_quote(Quote(base_time, 99.0, 101.0, 10.0, 10.0))),
            4,
        )
        self.assertEqual(
            len(entity_indicator.update_trade(Trade(base_time, 102.0, 5.0))), 4
        )

        factory_default = create_indicator(Identifier.CORRELATION_ANGLE, {})
        self.assertEqual(factory_default.metadata().mnemonic, "cora(20, 20)")

        factory_custom = create_indicator(
            Identifier.CORRELATION_ANGLE,
            {"period": 14, "inputPeriod": 0, "barComponent": BarComponent.MEDIAN.value},
        )
        self.assertEqual(factory_custom.metadata().mnemonic, "cora(14, 0, hl/2)")

        for bad_params in (
            {"unknown": 1},
            {"period": None},
            {"inputPeriod": None},
            {"period": 0},
            {"period": 3.5},
            {"period": True},
            {"inputPeriod": -1},
            {"inputPeriod": 1.0, "input_period": 2.0},
        ):
            with self.assertRaises(ValueError):
                create_indicator(Identifier.CORRELATION_ANGLE, bad_params)


if __name__ == "__main__":
    unittest.main()
