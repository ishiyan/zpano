"""Unit tests for Ehlers' Reversion Index (REVI) streaming indicator."""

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
from py.indicators.john_ehlers.reversion_index import (
    DEFAULT_LENGTH,
    DEFAULT_SMOOTH_PERIOD,
    DEFAULT_TRIGGER_PERIOD,
    ReversionIndex,
    ReversionIndexOutput,
    ReversionIndexParams,
    default_params,
    reversion_index_band_mnemonic,
    reversion_index_mnemonic,
    reversion_index_smooth_mnemonic,
    reversion_index_trigger_mnemonic,
)
from py.indicators.john_ehlers.reversion_index.test_testdata import (
    EXPECTED_L10_S12_T6_RATIO,
    EXPECTED_L10_S12_T6_SMOOTH,
    EXPECTED_L10_S12_T6_TRIGGER,
    EXPECTED_L10_S16_T8_RATIO,
    EXPECTED_L10_S16_T8_SMOOTH,
    EXPECTED_L10_S16_T8_TRIGGER,
    EXPECTED_L10_S4_T2_RATIO,
    EXPECTED_L10_S4_T2_SMOOTH,
    EXPECTED_L10_S4_T2_TRIGGER,
    EXPECTED_L10_S4_T8_RATIO,
    EXPECTED_L10_S4_T8_SMOOTH,
    EXPECTED_L10_S4_T8_TRIGGER,
    EXPECTED_L10_S8_5_T4_5_RATIO,
    EXPECTED_L10_S8_5_T4_5_SMOOTH,
    EXPECTED_L10_S8_5_T4_5_TRIGGER,
    EXPECTED_L10_S8_T4_RATIO,
    EXPECTED_L10_S8_T4_SMOOTH,
    EXPECTED_L10_S8_T4_TRIGGER,
    EXPECTED_L10_S8_T8_RATIO,
    EXPECTED_L10_S8_T8_SMOOTH,
    EXPECTED_L10_S8_T8_TRIGGER,
    EXPECTED_L14_S8_T4_RATIO,
    EXPECTED_L14_S8_T4_SMOOTH,
    EXPECTED_L14_S8_T4_TRIGGER,
    EXPECTED_L1_S8_T4_RATIO,
    EXPECTED_L1_S8_T4_SMOOTH,
    EXPECTED_L1_S8_T4_TRIGGER,
    EXPECTED_L20_S16_T8_RATIO,
    EXPECTED_L20_S16_T8_SMOOTH,
    EXPECTED_L20_S16_T8_TRIGGER,
    EXPECTED_L20_S8_T4_RATIO,
    EXPECTED_L20_S8_T4_SMOOTH,
    EXPECTED_L20_S8_T4_TRIGGER,
    EXPECTED_L251_S8_T4_RATIO,
    EXPECTED_L251_S8_T4_SMOOTH,
    EXPECTED_L251_S8_T4_TRIGGER,
    EXPECTED_L252_S8_T4_RATIO,
    EXPECTED_L252_S8_T4_SMOOTH,
    EXPECTED_L252_S8_T4_TRIGGER,
    EXPECTED_L2_S8_T4_RATIO,
    EXPECTED_L2_S8_T4_SMOOTH,
    EXPECTED_L2_S8_T4_TRIGGER,
    EXPECTED_L40_S8_T4_RATIO,
    EXPECTED_L40_S8_T4_SMOOTH,
    EXPECTED_L40_S8_T4_TRIGGER,
    EXPECTED_L5_S8_T4_RATIO,
    EXPECTED_L5_S8_T4_SMOOTH,
    EXPECTED_L5_S8_T4_TRIGGER,
    INPUT_CLOSE,
    INPUT_HIGH,
    INPUT_LOW,
    INPUT_OPEN,
)

TOLERANCE: float = 1e-13
BASE_TIME = datetime.datetime(2026, 1, 1, tzinfo=datetime.timezone.utc)

REFERENCE_CONFIGS = (
    (20, 8.0, 4.0, EXPECTED_L20_S8_T4_RATIO, EXPECTED_L20_S8_T4_SMOOTH, EXPECTED_L20_S8_T4_TRIGGER),
    (10, 8.0, 4.0, EXPECTED_L10_S8_T4_RATIO, EXPECTED_L10_S8_T4_SMOOTH, EXPECTED_L10_S8_T4_TRIGGER),
    (1, 8.0, 4.0, EXPECTED_L1_S8_T4_RATIO, EXPECTED_L1_S8_T4_SMOOTH, EXPECTED_L1_S8_T4_TRIGGER),
    (2, 8.0, 4.0, EXPECTED_L2_S8_T4_RATIO, EXPECTED_L2_S8_T4_SMOOTH, EXPECTED_L2_S8_T4_TRIGGER),
    (5, 8.0, 4.0, EXPECTED_L5_S8_T4_RATIO, EXPECTED_L5_S8_T4_SMOOTH, EXPECTED_L5_S8_T4_TRIGGER),
    (14, 8.0, 4.0, EXPECTED_L14_S8_T4_RATIO, EXPECTED_L14_S8_T4_SMOOTH, EXPECTED_L14_S8_T4_TRIGGER),
    (40, 8.0, 4.0, EXPECTED_L40_S8_T4_RATIO, EXPECTED_L40_S8_T4_SMOOTH, EXPECTED_L40_S8_T4_TRIGGER),
    (251, 8.0, 4.0, EXPECTED_L251_S8_T4_RATIO, EXPECTED_L251_S8_T4_SMOOTH, EXPECTED_L251_S8_T4_TRIGGER),
    (252, 8.0, 4.0, EXPECTED_L252_S8_T4_RATIO, EXPECTED_L252_S8_T4_SMOOTH, EXPECTED_L252_S8_T4_TRIGGER),
    (10, 4.0, 2.0, EXPECTED_L10_S4_T2_RATIO, EXPECTED_L10_S4_T2_SMOOTH, EXPECTED_L10_S4_T2_TRIGGER),
    (10, 12.0, 6.0, EXPECTED_L10_S12_T6_RATIO, EXPECTED_L10_S12_T6_SMOOTH, EXPECTED_L10_S12_T6_TRIGGER),
    (10, 16.0, 8.0, EXPECTED_L10_S16_T8_RATIO, EXPECTED_L10_S16_T8_SMOOTH, EXPECTED_L10_S16_T8_TRIGGER),
    (20, 16.0, 8.0, EXPECTED_L20_S16_T8_RATIO, EXPECTED_L20_S16_T8_SMOOTH, EXPECTED_L20_S16_T8_TRIGGER),
    (10, 8.0, 8.0, EXPECTED_L10_S8_T8_RATIO, EXPECTED_L10_S8_T8_SMOOTH, EXPECTED_L10_S8_T8_TRIGGER),
    (10, 4.0, 8.0, EXPECTED_L10_S4_T8_RATIO, EXPECTED_L10_S4_T8_SMOOTH, EXPECTED_L10_S4_T8_TRIGGER),
    (10, 8.5, 4.5, EXPECTED_L10_S8_5_T4_5_RATIO, EXPECTED_L10_S8_5_T4_5_SMOOTH, EXPECTED_L10_S8_5_T4_5_TRIGGER),
)


class TestReversionIndex(unittest.TestCase):
    """Full numerical, API, entity, and factory test suite for ReversionIndex."""

    def _assert_close_or_nan(
        self, actual: float, expected: float, context: str
    ) -> None:
        if math.isnan(expected):
            self.assertTrue(
                math.isnan(actual), f"{context}: expected NaN, got {actual}"
            )
        else:
            self.assertFalse(
                math.isnan(actual), f"{context}: expected {expected}, got NaN"
            )
            self.assertLessEqual(
                abs(actual - expected),
                TOLERANCE,
                f"{context}: diff {abs(actual - expected)} > {TOLERANCE} "
                f"(got {actual}, want {expected})",
            )

    def test_reference_grid_parity(self) -> None:
        self.assertEqual(len(INPUT_CLOSE), 252)
        self.assertEqual(len(INPUT_OPEN), 252)
        self.assertEqual(len(INPUT_HIGH), 252)
        self.assertEqual(len(INPUT_LOW), 252)

        for length, slow, fast, exp_ratio, exp_smooth, exp_trigger in REFERENCE_CONFIGS:
            with self.subTest(length=length, smooth_period=slow, trigger_period=fast):
                indicator = ReversionIndex(
                    ReversionIndexParams(
                        length=length,
                        smooth_period=slow,
                        trigger_period=fast,
                    )
                )
                self.assertEqual(indicator.warmup_bars, length)
                for index, close in enumerate(INPUT_CLOSE):
                    result = indicator.update(close)
                    self._assert_close_or_nan(
                        result.ratio, exp_ratio[index], f"ratio[{index}]"
                    )
                    self._assert_close_or_nan(
                        result.smooth, exp_smooth[index], f"smooth[{index}]"
                    )
                    self._assert_close_or_nan(
                        result.trigger, exp_trigger[index], f"trigger[{index}]"
                    )
                    if index < length:
                        self.assertFalse(indicator.is_primed())
                    else:
                        self.assertTrue(indicator.is_primed())

    def test_metadata_descriptor_and_mnemonics(self) -> None:
        indicator = ReversionIndex.create_default()
        self.assertEqual(indicator.length, DEFAULT_LENGTH)
        self.assertEqual(indicator.smooth_period, DEFAULT_SMOOTH_PERIOD)
        self.assertEqual(indicator.trigger_period, DEFAULT_TRIGGER_PERIOD)
        self.assertEqual(indicator.mnemonic, "revi(20, 8, 4)")
        self.assertEqual(indicator.description, "Reversion Index revi(20, 8, 4)")

        meta = indicator.metadata()
        self.assertEqual(meta.identifier, Identifier.REVERSION_INDEX)
        self.assertEqual(len(meta.outputs), 4)

        self.assertEqual(meta.outputs[ReversionIndexOutput.RATIO].mnemonic, "revi(20, 8, 4)")
        self.assertEqual(meta.outputs[ReversionIndexOutput.RATIO].shape, Shape.SCALAR)

        self.assertEqual(meta.outputs[ReversionIndexOutput.SMOOTH].mnemonic, "revi-smooth(20, 8, 4)")
        self.assertEqual(meta.outputs[ReversionIndexOutput.SMOOTH].shape, Shape.SCALAR)

        self.assertEqual(meta.outputs[ReversionIndexOutput.TRIGGER].mnemonic, "revi-trigger(20, 8, 4)")
        self.assertEqual(meta.outputs[ReversionIndexOutput.TRIGGER].shape, Shape.SCALAR)

        self.assertEqual(meta.outputs[ReversionIndexOutput.BAND].mnemonic, "revi-band(20, 8, 4)")
        self.assertEqual(meta.outputs[ReversionIndexOutput.BAND].shape, Shape.BAND)

        desc = descriptor_of(Identifier.REVERSION_INDEX)
        self.assertIsNotNone(desc)
        assert desc is not None
        self.assertEqual(desc.family, "John Ehlers")
        self.assertEqual(desc.adaptivity, Adaptivity.STATIC)
        self.assertEqual(desc.input_requirement, InputRequirement.SCALAR_INPUT)
        self.assertEqual(desc.volume_usage, VolumeUsage.NO_VOLUME)
        self.assertEqual(len(desc.outputs), 4)
        self.assertEqual(desc.outputs[ReversionIndexOutput.RATIO].role, Role.BOUNDED_OSCILLATOR)
        self.assertEqual(desc.outputs[ReversionIndexOutput.RATIO].pane, Pane.OWN)
        self.assertEqual(desc.outputs[ReversionIndexOutput.SMOOTH].role, Role.OSCILLATOR)
        self.assertEqual(desc.outputs[ReversionIndexOutput.SMOOTH].pane, Pane.OWN)
        self.assertEqual(desc.outputs[ReversionIndexOutput.TRIGGER].role, Role.SIGNAL)
        self.assertEqual(desc.outputs[ReversionIndexOutput.TRIGGER].pane, Pane.OWN)
        self.assertEqual(desc.outputs[ReversionIndexOutput.BAND].role, Role.ENVELOPE)
        self.assertEqual(desc.outputs[ReversionIndexOutput.BAND].pane, Pane.OWN)

        custom = ReversionIndexParams(
            length=10,
            smooth_period=8.5,
            trigger_period=4.5,
            bar_component=BarComponent.MEDIAN,
        )
        self.assertEqual(reversion_index_mnemonic(custom), "revi(10, 8.5, 4.5, hl/2)")
        self.assertEqual(
            reversion_index_smooth_mnemonic(custom), "revi-smooth(10, 8.5, 4.5, hl/2)"
        )
        self.assertEqual(
            reversion_index_trigger_mnemonic(custom),
            "revi-trigger(10, 8.5, 4.5, hl/2)",
        )
        self.assertEqual(
            reversion_index_band_mnemonic(custom), "revi-band(10, 8.5, 4.5, hl/2)"
        )
        mnemonic_cases = (
            (ReversionIndexParams(), "revi(20, 8, 4)"),
            (
                ReversionIndexParams(
                    bar_component=BarComponent.CLOSE,
                    quote_component=QuoteComponent.MID,
                    trade_component=TradeComponent.PRICE,
                ),
                "revi(20, 8, 4)",
            ),
            (ReversionIndexParams(bar_component=BarComponent.MEDIAN), "revi(20, 8, 4, hl/2)"),
            (ReversionIndexParams(quote_component=QuoteComponent.BID), "revi(20, 8, 4, b)"),
            (ReversionIndexParams(trade_component=TradeComponent.VOLUME), "revi(20, 8, 4, v)"),
            (
                ReversionIndexParams(
                    bar_component=BarComponent.MEDIAN,
                    quote_component=QuoteComponent.BID,
                ),
                "revi(20, 8, 4, hl/2, b)",
            ),
            (
                ReversionIndexParams(
                    bar_component=BarComponent.MEDIAN,
                    trade_component=TradeComponent.VOLUME,
                ),
                "revi(20, 8, 4, hl/2, v)",
            ),
            (
                ReversionIndexParams(
                    quote_component=QuoteComponent.BID,
                    trade_component=TradeComponent.VOLUME,
                ),
                "revi(20, 8, 4, b, v)",
            ),
            (
                ReversionIndexParams(
                    bar_component=BarComponent.MEDIAN,
                    quote_component=QuoteComponent.BID,
                    trade_component=TradeComponent.VOLUME,
                ),
                "revi(20, 8, 4, hl/2, b, v)",
            ),
        )
        for case_params, expected_mnemonic in mnemonic_cases:
            with self.subTest(expected=expected_mnemonic):
                self.assertEqual(reversion_index_mnemonic(case_params), expected_mnemonic)
        self.assertIsNotNone(descriptor_of(Identifier.REVERSION_INDEX))

    def test_literal_numerator_expression_order(self) -> None:
        indicator = ReversionIndex(ReversionIndexParams(length=2))
        for sample in (1e16, 1.0, 2.0):
            result = indicator.update(sample)
        self.assertEqual(result.ratio, -0.9999999999999998)
        reassociated = (2.0 - 1.0) + (1.0 - 1e16)
        denominator = abs(2.0 - 1.0) + abs(1.0 - 1e16)
        self.assertNotEqual(result.ratio, reassociated / denominator)

    def test_retained_ratio_on_flat_windows_and_subnormal_periods(self) -> None:
        flat = ReversionIndex(ReversionIndexParams(length=5))
        for index in range(16):
            result = flat.update(7.0)
            if index >= 5:
                self.assertEqual(result, (0.0, 0.0, 0.0))

        for direction in (-1.0, 1.0):
            retainer = ReversionIndex(ReversionIndexParams(length=1))
            retainer.update(10.0)
            first = retainer.update(10.0 + direction)
            self.assertEqual(first.ratio, direction)
            for _ in range(12):
                step = retainer.update(10.0 + direction)
                self.assertEqual(step.ratio, direction)

        tiny = ReversionIndex(
            ReversionIndexParams(
                length=1, smooth_period=5e-324, trigger_period=5e-324
            )
        )
        results = [tiny.update(v) for v in (1.0, 2.0, 3.0, 1.0, 4.0)]
        self.assertTrue(all(math.isnan(x) for x in results[0]))
        self.assertEqual(results[-1], (1.0, 0.0, 0.0))

    def test_nan_passthrough_invalid_inputs_overflow_and_reset(self) -> None:
        for bad_len in (True, 2.0, "2", None, 0, -1):
            with self.assertRaises(ValueError):
                ReversionIndex(ReversionIndexParams(length=bad_len))  # type: ignore[arg-type]
        for field in ("smooth_period", "trigger_period"):
            for bad_period in (True, "8", None, 0, -1, math.nan, math.inf, -math.inf):
                kwargs = {field: bad_period}
                with self.assertRaises(ValueError):
                    ReversionIndex(ReversionIndexParams(**kwargs))  # type: ignore[arg-type]

        a = ReversionIndex.create_default()
        b = ReversionIndex.create_default()
        for index, close in enumerate(INPUT_CLOSE[:40]):
            if index in (0, 5, 20, 25):
                nan_out = a.update(math.nan)
                self.assertTrue(all(math.isnan(v) for v in nan_out))
            for bad_sample in (True, "1", None, math.inf, -math.inf):
                with self.assertRaises(ValueError):
                    a.update(bad_sample)  # type: ignore[arg-type]
            res_a = a.update(close)
            res_b = b.update(close)
            self._assert_close_or_nan(res_a.ratio, res_b.ratio, f"ratio[{index}]")
            self._assert_close_or_nan(res_a.smooth, res_b.smooth, f"smooth[{index}]")
            self._assert_close_or_nan(res_a.trigger, res_b.trigger, f"trigger[{index}]")

        overflow_ind = ReversionIndex(ReversionIndexParams(length=1))
        overflow_ind.update(1e308)
        snapshot_before = overflow_ind.state
        with self.assertRaises(ValueError):
            overflow_ind.update(-1e308)
        self.assertEqual(overflow_ind.state, snapshot_before)
        valid_after = overflow_ind.update(1e308)
        self.assertEqual(valid_after, (0.0, 0.0, 0.0))

        a.reset()
        self.assertFalse(a.is_primed())
        self.assertEqual(a.samples_seen, 0)
        self.assertTrue(math.isnan(a.ratio))
        for index, close in enumerate(INPUT_CLOSE[:40]):
            res_reset = a.update(close)
            self._assert_close_or_nan(
                res_reset.smooth, EXPECTED_L20_S8_T4_SMOOTH[index], f"reset[{index}]"
            )

    def test_entity_updates_and_band_bounds(self) -> None:
        ind = ReversionIndex(
            ReversionIndexParams(
                length=5,
                smooth_period=8.0,
                trigger_period=4.0,
                bar_component=BarComponent.MEDIAN,
                quote_component=QuoteComponent.MID,
                trade_component=TradeComponent.PRICE,
            )
        )
        for index in range(25):
            ts = BASE_TIME + datetime.timedelta(days=index)
            bar = Bar(
                time=ts,
                open=INPUT_OPEN[index],
                high=INPUT_HIGH[index],
                low=INPUT_LOW[index],
                close=INPUT_CLOSE[index],
                volume=1000.0,
            )
            outputs = ind.update_bar(bar)
            self.assertEqual(len(outputs), 4)
            s_ratio, s_smooth, s_trigger, band = outputs
            assert isinstance(s_ratio, Scalar)
            assert isinstance(s_smooth, Scalar)
            assert isinstance(s_trigger, Scalar)
            assert isinstance(band, Band)
            if index < 5:
                self.assertTrue(band.is_empty())
            else:
                self.assertFalse(band.is_empty())
                self.assertEqual(band.lower, min(s_smooth.value, s_trigger.value))
                self.assertEqual(band.upper, max(s_smooth.value, s_trigger.value))

        q_ind = ReversionIndex(ReversionIndexParams(length=1))
        q_ind.update_quote(Quote(BASE_TIME, 99.0, 101.0, 10.0, 10.0))
        q_out = q_ind.update_quote(Quote(BASE_TIME, 101.0, 103.0, 10.0, 10.0))
        self.assertEqual(q_out[0].value, 1.0)  # type: ignore[union-attr]

        t_ind = ReversionIndex(ReversionIndexParams(length=1))
        t_ind.update_trade(Trade(BASE_TIME, 100.0, 5.0))
        t_out = t_ind.update_trade(Trade(BASE_TIME, 98.0, 5.0))
        self.assertEqual(t_out[0].value, -1.0)  # type: ignore[union-attr]

        s_ind = ReversionIndex(ReversionIndexParams(length=1))
        s_ind.update_scalar(Scalar(BASE_TIME, 50.0))
        s_out = s_ind.update_scalar(Scalar(BASE_TIME, 55.0))
        self.assertEqual(s_out[0].value, 1.0)  # type: ignore[union-attr]

    def test_factory_strict_validation(self) -> None:
        default_ind = create_indicator(Identifier.REVERSION_INDEX, {})
        self.assertEqual(default_ind.metadata().mnemonic, "revi(20, 8, 4)")

        custom_ind = create_indicator(
            Identifier.REVERSION_INDEX,
            {
                "length": 10,
                "smoothPeriod": 8.5,
                "triggerPeriod": 4.5,
                "barComponent": BarComponent.MEDIAN.value,
            },
        )
        self.assertEqual(custom_ind.metadata().mnemonic, "revi(10, 8.5, 4.5, hl/2)")

        for bad_params in (
            {"unknown": 1},
            {"smoothPeriod": 8, "smooth_period": 8},
            {"length": 0},
            {"length": 2.5},
            {"length": None},
            {"smoothPeriod": 0},
            {"triggerPeriod": -1},
        ):
            with self.assertRaises(ValueError):
                create_indicator(Identifier.REVERSION_INDEX, bad_params)


if __name__ == "__main__":
    unittest.main()
