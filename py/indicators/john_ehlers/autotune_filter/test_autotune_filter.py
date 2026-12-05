"""Unit tests for Ehlers' AutoTune Filter (AUTF)."""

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
from py.indicators.core.adaptivity import Adaptivity
from py.indicators.core.descriptors import descriptor_of
from py.indicators.core.identifier import Identifier
from py.indicators.core.input_requirement import InputRequirement
from py.indicators.core.outputs.shape import Shape
from py.indicators.core.pane import Pane
from py.indicators.core.role import Role
from py.indicators.core.volume_usage import VolumeUsage
from py.indicators.factory.factory import create_indicator
from py.indicators.john_ehlers.autotune_filter import (
    AutoTuneFilter,
    AutoTuneFilterOutput,
    AutoTuneFilterParams,
    autotune_filter_dominant_cycle_mnemonic,
    autotune_filter_filt_mnemonic,
    autotune_filter_min_corr_mnemonic,
    autotune_filter_mnemonic,
    autotune_filter_roc_mnemonic,
    default_params,
)
from py.indicators.john_ehlers.autotune_filter import test_testdata as testdata

TOLERANCE: float = 1e-13

REFERENCE_CASES: tuple[
    tuple[int, float, list[float], list[float], list[float], list[float], list[float]],
    ...,
] = (
    (
        10,
        0.20,
        testdata.EXPECTED_W10_B0_20_BP,
        testdata.EXPECTED_W10_B0_20_ROC,
        testdata.EXPECTED_W10_B0_20_DC,
        testdata.EXPECTED_W10_B0_20_MINCORR,
        testdata.EXPECTED_W10_B0_20_FILT,
    ),
    (
        10,
        0.22,
        testdata.EXPECTED_W10_B0_22_BP,
        testdata.EXPECTED_W10_B0_22_ROC,
        testdata.EXPECTED_W10_B0_22_DC,
        testdata.EXPECTED_W10_B0_22_MINCORR,
        testdata.EXPECTED_W10_B0_22_FILT,
    ),
    (
        10,
        0.25,
        testdata.EXPECTED_W10_B0_25_BP,
        testdata.EXPECTED_W10_B0_25_ROC,
        testdata.EXPECTED_W10_B0_25_DC,
        testdata.EXPECTED_W10_B0_25_MINCORR,
        testdata.EXPECTED_W10_B0_25_FILT,
    ),
    (
        19,
        0.20,
        testdata.EXPECTED_W19_B0_20_BP,
        testdata.EXPECTED_W19_B0_20_ROC,
        testdata.EXPECTED_W19_B0_20_DC,
        testdata.EXPECTED_W19_B0_20_MINCORR,
        testdata.EXPECTED_W19_B0_20_FILT,
    ),
    (
        19,
        0.22,
        testdata.EXPECTED_W19_B0_22_BP,
        testdata.EXPECTED_W19_B0_22_ROC,
        testdata.EXPECTED_W19_B0_22_DC,
        testdata.EXPECTED_W19_B0_22_MINCORR,
        testdata.EXPECTED_W19_B0_22_FILT,
    ),
    (
        19,
        0.25,
        testdata.EXPECTED_W19_B0_25_BP,
        testdata.EXPECTED_W19_B0_25_ROC,
        testdata.EXPECTED_W19_B0_25_DC,
        testdata.EXPECTED_W19_B0_25_MINCORR,
        testdata.EXPECTED_W19_B0_25_FILT,
    ),
    (
        20,
        0.20,
        testdata.EXPECTED_W20_B0_20_BP,
        testdata.EXPECTED_W20_B0_20_ROC,
        testdata.EXPECTED_W20_B0_20_DC,
        testdata.EXPECTED_W20_B0_20_MINCORR,
        testdata.EXPECTED_W20_B0_20_FILT,
    ),
    (
        20,
        0.22,
        testdata.EXPECTED_W20_B0_22_BP,
        testdata.EXPECTED_W20_B0_22_ROC,
        testdata.EXPECTED_W20_B0_22_DC,
        testdata.EXPECTED_W20_B0_22_MINCORR,
        testdata.EXPECTED_W20_B0_22_FILT,
    ),
    (
        20,
        0.25,
        testdata.EXPECTED_W20_B0_25_BP,
        testdata.EXPECTED_W20_B0_25_ROC,
        testdata.EXPECTED_W20_B0_25_DC,
        testdata.EXPECTED_W20_B0_25_MINCORR,
        testdata.EXPECTED_W20_B0_25_FILT,
    ),
    (
        26,
        0.20,
        testdata.EXPECTED_W26_B0_20_BP,
        testdata.EXPECTED_W26_B0_20_ROC,
        testdata.EXPECTED_W26_B0_20_DC,
        testdata.EXPECTED_W26_B0_20_MINCORR,
        testdata.EXPECTED_W26_B0_20_FILT,
    ),
    (
        26,
        0.22,
        testdata.EXPECTED_W26_B0_22_BP,
        testdata.EXPECTED_W26_B0_22_ROC,
        testdata.EXPECTED_W26_B0_22_DC,
        testdata.EXPECTED_W26_B0_22_MINCORR,
        testdata.EXPECTED_W26_B0_22_FILT,
    ),
    (
        26,
        0.25,
        testdata.EXPECTED_W26_B0_25_BP,
        testdata.EXPECTED_W26_B0_25_ROC,
        testdata.EXPECTED_W26_B0_25_DC,
        testdata.EXPECTED_W26_B0_25_MINCORR,
        testdata.EXPECTED_W26_B0_25_FILT,
    ),
)


class TestAutoTuneFilter(unittest.TestCase):
    """Tests for AutoTuneFilter streaming behavior, metadata, and factory."""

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

    def test_all_twelve_reference_cases(self) -> None:
        self.assertEqual(len(REFERENCE_CASES), 12)
        self.assertEqual(len(testdata.INPUT_CLOSE), 252)

        for (
            window,
            bandwidth,
            expected_bp,
            expected_roc,
            expected_dc,
            expected_min_corr,
            expected_filt,
        ) in REFERENCE_CASES:
            with self.subTest(window=window, bandwidth=bandwidth):
                indicator = AutoTuneFilter(
                    AutoTuneFilterParams(window=window, bandwidth=bandwidth)
                )
                self.assertEqual(indicator.window, window)
                self.assertEqual(indicator.bandwidth, bandwidth)
                self.assertEqual(indicator.warmup_bars, 2 * window - 1)
                self.assertFalse(indicator.is_primed())

                for index, close_price in enumerate(testdata.INPUT_CLOSE):
                    computed = indicator.update(close_price)
                    self.assertEqual(indicator.is_primed(), index >= 2 * window - 1)
                    self._assert_close_or_nan(
                        computed.bandpass,
                        expected_bp[index],
                        f"bar {index} bandpass",
                    )
                    self._assert_close_or_nan(
                        computed.roc,
                        expected_roc[index],
                        f"bar {index} roc",
                    )
                    self._assert_close_or_nan(
                        computed.dominant_cycle,
                        expected_dc[index],
                        f"bar {index} dominant_cycle",
                    )
                    self._assert_close_or_nan(
                        computed.min_corr,
                        expected_min_corr[index],
                        f"bar {index} min_corr",
                    )
                    self._assert_close_or_nan(
                        computed.filt,
                        expected_filt[index],
                        f"bar {index} filt",
                    )
                    self._assert_close_or_nan(indicator.bandpass, expected_bp[index])
                    self._assert_close_or_nan(indicator.roc, expected_roc[index])
                    self._assert_close_or_nan(
                        indicator.dominant_cycle, expected_dc[index]
                    )
                    self._assert_close_or_nan(
                        indicator.min_corr, expected_min_corr[index]
                    )
                    self._assert_close_or_nan(indicator.filt, expected_filt[index])

    def test_window_two_priming_waits_for_highpass(self) -> None:
        indicator = AutoTuneFilter(AutoTuneFilterParams(window=2, bandwidth=0.25))
        self.assertEqual(indicator.warmup_bars, 4)
        for index in range(4):
            computed = indicator.update(testdata.INPUT_CLOSE[index])
            self.assertFalse(indicator.is_primed())
            self.assertTrue(math.isnan(computed.filt))
        fifth = indicator.update(testdata.INPUT_CLOSE[4])
        self.assertTrue(indicator.is_primed())
        self.assertFalse(math.isnan(fifth.bandpass))
        self.assertFalse(math.isnan(fifth.roc))
        self.assertFalse(math.isnan(fifth.dominant_cycle))
        self.assertFalse(math.isnan(fifth.min_corr))
        self.assertFalse(math.isnan(fifth.filt))

    def test_parameter_validation(self) -> None:
        for bad_window in (0, 1, -5, 100_001, True, 20.0, "20", None):
            with self.assertRaises(ValueError):
                AutoTuneFilter(
                    AutoTuneFilterParams(window=bad_window)  # type: ignore[arg-type]
                )
        for bad_bandwidth in (0.0, -0.1, 0.5, 0.75, math.nan, math.inf, False, "0.25"):
            with self.assertRaises(ValueError):
                AutoTuneFilter(
                    AutoTuneFilterParams(bandwidth=bad_bandwidth)  # type: ignore[arg-type]
                )
        with self.assertRaises(ValueError):
            AutoTuneFilter("invalid")  # type: ignore[arg-type]

    def test_nan_and_inf_and_reset(self) -> None:
        indicator = AutoTuneFilter.create_default()
        for index in range(45):
            indicator.update(testdata.INPUT_CLOSE[index])
        snapshot_before = indicator.state

        nan_result = indicator.update(math.nan)
        self.assertTrue(math.isnan(nan_result.bandpass))
        self.assertTrue(math.isnan(nan_result.roc))
        self.assertTrue(math.isnan(nan_result.dominant_cycle))
        self.assertTrue(math.isnan(nan_result.min_corr))
        self.assertTrue(math.isnan(nan_result.filt))
        self.assertEqual(indicator.state, snapshot_before)

        for bad_sample in (math.inf, -math.inf, True):
            with self.assertRaises(ValueError):
                indicator.update(bad_sample)  # type: ignore[arg-type]
        self.assertEqual(indicator.state, snapshot_before)

        indicator.reset()
        self.assertFalse(indicator.is_primed())
        self.assertEqual(indicator.samples_seen, 0)
        self.assertTrue(math.isnan(indicator.bandpass))
        for index, close_price in enumerate(testdata.INPUT_CLOSE[:50]):
            replayed = indicator.update(close_price)
            self._assert_close_or_nan(
                replayed.bandpass, testdata.EXPECTED_W20_B0_25_BP[index]
            )

    def test_mnemonics_metadata_and_descriptor(self) -> None:
        self.assertEqual(autotune_filter_mnemonic(), "autf(20, 0.25)")
        self.assertEqual(autotune_filter_roc_mnemonic(), "autf-roc(20, 0.25)")
        self.assertEqual(
            autotune_filter_dominant_cycle_mnemonic(), "autf-dc(20, 0.25)"
        )
        self.assertEqual(
            autotune_filter_min_corr_mnemonic(), "autf-mincorr(20, 0.25)"
        )
        self.assertEqual(autotune_filter_filt_mnemonic(), "autf-filt(20, 0.25)")

        self.assertEqual(
            autotune_filter_mnemonic(
                AutoTuneFilterParams(
                    window=19, bandwidth=0.2, bar_component=BarComponent.MEDIAN
                )
            ),
            "autf(19, 0.2, hl/2)",
        )
        self.assertEqual(
            autotune_filter_mnemonic(
                AutoTuneFilterParams(
                    window=19, bandwidth=0.2, quote_component=QuoteComponent.BID
                )
            ),
            "autf(19, 0.2, b)",
        )
        self.assertEqual(
            autotune_filter_mnemonic(
                AutoTuneFilterParams(
                    window=19, bandwidth=0.2, trade_component=TradeComponent.VOLUME
                )
            ),
            "autf(19, 0.2, v)",
        )
        self.assertEqual(
            autotune_filter_mnemonic(
                AutoTuneFilterParams(
                    window=19,
                    bandwidth=0.2,
                    bar_component=BarComponent.TYPICAL,
                    quote_component=QuoteComponent.ASK,
                )
            ),
            "autf(19, 0.2, hlc/3, a)",
        )
        self.assertEqual(
            autotune_filter_mnemonic(
                AutoTuneFilterParams(
                    window=19,
                    bandwidth=0.2,
                    bar_component=BarComponent.TYPICAL,
                    quote_component=QuoteComponent.ASK,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "autf(19, 0.2, hlc/3, a, v)",
        )

        indicator = AutoTuneFilter(default_params())
        meta = indicator.metadata()
        self.assertEqual(meta.identifier, Identifier.AUTO_TUNE_FILTER)
        self.assertEqual(meta.mnemonic, "autf(20, 0.25)")
        self.assertEqual(meta.description, "AutoTune filter autf(20, 0.25)")
        self.assertEqual(len(meta.outputs), 5)
        self.assertEqual(meta.outputs[AutoTuneFilterOutput.BANDPASS].shape, Shape.SCALAR)
        self.assertEqual(
            meta.outputs[AutoTuneFilterOutput.BANDPASS].mnemonic, "autf(20, 0.25)"
        )
        self.assertEqual(
            meta.outputs[AutoTuneFilterOutput.ROC].mnemonic, "autf-roc(20, 0.25)"
        )
        self.assertEqual(
            meta.outputs[AutoTuneFilterOutput.DOMINANT_CYCLE].mnemonic,
            "autf-dc(20, 0.25)",
        )
        self.assertEqual(
            meta.outputs[AutoTuneFilterOutput.MIN_CORR].mnemonic,
            "autf-mincorr(20, 0.25)",
        )
        self.assertEqual(
            meta.outputs[AutoTuneFilterOutput.FILT].mnemonic, "autf-filt(20, 0.25)"
        )

        descriptor = descriptor_of(Identifier.AUTO_TUNE_FILTER)
        self.assertIsNotNone(descriptor)
        assert descriptor is not None
        self.assertEqual(descriptor.family, "John Ehlers")
        self.assertEqual(descriptor.adaptivity, Adaptivity.ADAPTIVE)
        self.assertEqual(descriptor.input_requirement, InputRequirement.SCALAR_INPUT)
        self.assertEqual(descriptor.volume_usage, VolumeUsage.NO_VOLUME)
        self.assertEqual(
            [entry.role for entry in descriptor.outputs],
            [
                Role.OSCILLATOR,
                Role.SIGNAL,
                Role.CYCLE_PERIOD,
                Role.CORRELATION,
                Role.OSCILLATOR,
            ],
        )
        self.assertEqual([entry.pane for entry in descriptor.outputs], [Pane.OWN] * 5)

    def test_entity_updates_and_factory(self) -> None:
        timestamp = datetime.datetime(2026, 5, 1, 12, 0, tzinfo=datetime.timezone.utc)
        indicator = AutoTuneFilter(
            AutoTuneFilterParams(
                window=10,
                bandwidth=0.25,
                bar_component=BarComponent.MEDIAN,
                quote_component=QuoteComponent.MID,
                trade_component=TradeComponent.PRICE,
            )
        )
        for index in range(19):
            price = testdata.INPUT_CLOSE[index]
            indicator.update_bar(Bar(timestamp, price, price + 1.0, price - 1.0, price, 100.0))
        outputs: list[Any] = indicator.update_scalar(
            Scalar(timestamp, testdata.INPUT_CLOSE[19])
        )
        self.assertEqual(len(outputs), 5)
        self._assert_close_or_nan(
            outputs[0].value, testdata.EXPECTED_W10_B0_25_BP[19]
        )
        self._assert_close_or_nan(
            outputs[4].value, testdata.EXPECTED_W10_B0_25_FILT[19]
        )

        quote_outputs = indicator.update_quote(
            Quote(timestamp, testdata.INPUT_CLOSE[20] - 0.5, testdata.INPUT_CLOSE[20] + 0.5, 10.0, 10.0)
        )
        self._assert_close_or_nan(
            quote_outputs[0].value, testdata.EXPECTED_W10_B0_25_BP[20]
        )

        trade_outputs = indicator.update_trade(
            Trade(timestamp, testdata.INPUT_CLOSE[21], 50.0)
        )
        self._assert_close_or_nan(
            trade_outputs[0].value, testdata.EXPECTED_W10_B0_25_BP[21]
        )

        created_default = create_indicator(Identifier.AUTO_TUNE_FILTER, {})
        self.assertEqual(created_default.metadata().mnemonic, "autf(20, 0.25)")
        created_custom = create_indicator(
            Identifier.AUTO_TUNE_FILTER,
            {"window": 19, "bandwidth": 0.2, "barComponent": int(BarComponent.MEDIAN)},
        )
        self.assertEqual(created_custom.metadata().mnemonic, "autf(19, 0.2, hl/2)")

        for bad_params in (
            {"unknown": 1},
            {"window": None},
            {"window": 1},
            {"bandwidth": 0.5},
            {"window": 10, "window": 10, "barComponent": None},
        ):
            with self.assertRaises(ValueError):
                create_indicator(Identifier.AUTO_TUNE_FILTER, bad_params)


if __name__ == "__main__":
    unittest.main()
