"""Unit tests for Ehlers' Median-Average Adaptive Filter (MAAF) indicator."""

from __future__ import annotations

from datetime import datetime, timezone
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
from py.indicators.john_ehlers.median_average_adaptive_filter import (
    MedianAverageAdaptiveFilter,
    MedianAverageAdaptiveFilterOutput,
    MedianAverageAdaptiveFilterParams,
    Output,
    Params,
    default_params,
    format_number,
    median_average_adaptive_filter_mnemonic,
)
from py.indicators.john_ehlers.median_average_adaptive_filter.test_testdata import (
    EXPECTED_T0,
    EXPECTED_T0_0001,
    EXPECTED_T0_0005,
    EXPECTED_T0_001,
    EXPECTED_T0_002,
    EXPECTED_T0_003,
    EXPECTED_T0_005,
    EXPECTED_T0_01,
    EXPECTED_T0_02,
    EXPECTED_T0_05,
    EXPECTED_T0_1,
    EXPECTED_T0_199,
    EXPECTED_T0_2,
    EXPECTED_T0_25,
    INPUT_CLOSE,
    INPUT_HIGH,
    INPUT_LOW,
    INPUT_OPEN,
)

FIXTURE_TOLERANCE: float = 3e-12
EXACT_TOLERANCE: float = 1e-13

REFERENCE_FIXTURES: tuple[tuple[float, list[float]], ...] = (
    (0.0, EXPECTED_T0),
    (0.0001, EXPECTED_T0_0001),
    (0.0005, EXPECTED_T0_0005),
    (0.001, EXPECTED_T0_001),
    (0.002, EXPECTED_T0_002),
    (0.003, EXPECTED_T0_003),
    (0.005, EXPECTED_T0_005),
    (0.01, EXPECTED_T0_01),
    (0.02, EXPECTED_T0_02),
    (0.05, EXPECTED_T0_05),
    (0.1, EXPECTED_T0_1),
    (0.199, EXPECTED_T0_199),
    (0.2, EXPECTED_T0_2),
    (0.25, EXPECTED_T0_25),
)


def _chronological_oracle(prices: list[float], threshold: float) -> list[float]:
    smooth = [0.0] * len(prices)
    trial_history = [0.0] * len(prices)
    filter_history = [0.0] * len(prices)
    outputs: list[float] = []
    for bar_index in range(len(prices)):
        if bar_index >= 3:
            smooth[bar_index] = (
                prices[bar_index]
                + 2.0 * prices[bar_index - 1]
                + 2.0 * prices[bar_index - 2]
                + prices[bar_index - 3]
            ) / 6.0
        if bar_index < 38:
            outputs.append(math.nan)
            continue
        previous_trial = trial_history[bar_index - 1]
        length = 39
        difference = 0.2
        trial = previous_trial
        while difference > threshold:
            ordered = sorted(smooth[bar_index - length + 1 : bar_index + 1])
            middle = ordered[(length - 1) // 2]
            trial = (
                2.0 / (length + 1.0) * smooth[bar_index]
                + (1.0 - 2.0 / (length + 1.0)) * previous_trial
            )
            if middle != 0.0:
                difference = abs(middle - trial) / middle
            length -= 2
            if length <= 0:
                break
        selected = max(3, length)
        filter_history[bar_index] = (
            2.0 / (selected + 1.0) * smooth[bar_index]
            + (1.0 - 2.0 / (selected + 1.0)) * filter_history[bar_index - 1]
        )
        trial_history[bar_index] = trial
        outputs.append(filter_history[bar_index])
    return outputs


class TestMedianAverageAdaptiveFilter(unittest.TestCase):
    """Comprehensive tests for MedianAverageAdaptiveFilter."""

    def assertCloseOrNaN(
        self,
        actual: float,
        expected: float,
        tolerance: float = FIXTURE_TOLERANCE,
        message: str = "",
    ) -> None:
        if math.isnan(expected):
            self.assertTrue(
                math.isnan(actual), message or f"expected NaN, got {actual}"
            )
        else:
            self.assertFalse(
                math.isnan(actual), message or f"expected {expected}, got NaN"
            )
            scale = max(1.0, abs(expected))
            self.assertAlmostEqual(
                actual, expected, delta=tolerance * scale, msg=message
            )

    def test_all_14_reference_fixtures(self) -> None:
        self.assertEqual(len(INPUT_CLOSE), 252)
        for threshold_value, expected_series in REFERENCE_FIXTURES:
            with self.subTest(threshold=threshold_value):
                self.assertEqual(len(expected_series), 252)
                indicator = MedianAverageAdaptiveFilter(
                    MedianAverageAdaptiveFilterParams(threshold=threshold_value)
                )
                self.assertEqual(indicator.warmup_bars, 38)
                self.assertFalse(indicator.is_primed())
                self.assertTrue(math.isnan(indicator.value))

                exact_series = _chronological_oracle(INPUT_CLOSE, threshold_value)
                for bar_index, close_price in enumerate(INPUT_CLOSE):
                    computed = indicator.update(close_price)
                    self.assertEqual(indicator.samples_seen, bar_index + 1)
                    self.assertEqual(indicator.is_primed(), bar_index >= 38)
                    self.assertCloseOrNaN(
                        computed,
                        expected_series[bar_index],
                        FIXTURE_TOLERANCE,
                        f"threshold={threshold_value} bar={bar_index}",
                    )
                    self.assertCloseOrNaN(
                        computed,
                        exact_series[bar_index],
                        EXACT_TOLERANCE,
                        f"exact threshold={threshold_value} bar={bar_index}",
                    )
                    self.assertCloseOrNaN(
                        indicator.value,
                        expected_series[bar_index],
                        FIXTURE_TOLERANCE,
                        f"value threshold={threshold_value} bar={bar_index}",
                    )
                self.assertTrue(indicator.is_primed())

    def test_algorithmic_invariants_and_edge_branches(self) -> None:
        # Startup zero smooth placeholders and first active bar
        default_filter = MedianAverageAdaptiveFilter.create_default()
        self.assertEqual(default_filter.threshold, 0.002)
        for bar_index, close_price in enumerate(INPUT_CLOSE[:38]):
            self.assertTrue(math.isnan(default_filter.update(close_price)))
            expected_smooth = (
                0.0
                if bar_index < 3
                else (
                    INPUT_CLOSE[bar_index]
                    + 2.0 * INPUT_CLOSE[bar_index - 1]
                    + 2.0 * INPUT_CLOSE[bar_index - 2]
                    + INPUT_CLOSE[bar_index - 3]
                )
                / 6.0
            )
            self.assertAlmostEqual(
                default_filter.state.smoothed_history[0],
                expected_smooth,
                delta=1e-13,
            )
            self.assertEqual(default_filter.state.candidate_ema, 0.0)
            self.assertEqual(default_filter.state.filtered, 0.0)
        first_active = default_filter.update(INPUT_CLOSE[38])
        self.assertTrue(default_filter.is_primed())
        self.assertEqual(
            default_filter.state.smoothed_history[-3:], (0.0, 0.0, 0.0)
        )
        self.assertAlmostEqual(
            first_active,
            default_filter.state.smoothed_history[0] / 2.0,
            delta=1e-13,
        )
        self.assertEqual(default_filter.selected_length, 3)

        # Unconditional length -= 2 decrement even on exact equality
        zero_threshold = MedianAverageAdaptiveFilter(Params(threshold=0.0))
        first_output = math.nan
        for _ in range(39):
            first_output = zero_threshold.update(100.0)
        self.assertAlmostEqual(first_output, 50.0, delta=1e-13)
        self.assertEqual(zero_threshold.evaluated_length, 1)
        self.assertEqual(zero_threshold.selected_length, 3)
        second_output = zero_threshold.update(100.0)
        self.assertEqual(zero_threshold.evaluated_length, 39)
        self.assertEqual(zero_threshold.selected_length, 37)
        self.assertEqual(zero_threshold.trial_count, 1)
        self.assertAlmostEqual(
            second_output,
            (2.0 / 38.0) * 100.0 + (1.0 - 2.0 / 38.0) * 50.0,
            delta=1e-13,
        )

        # Zero medians terminate safely via length <= 0 guard
        for threshold_value in (0.0, 0.002):
            zero_stream = MedianAverageAdaptiveFilter(
                Params(threshold=threshold_value)
            )
            for _ in range(45):
                output_value = zero_stream.update(0.0)
                if zero_stream.is_primed():
                    self.assertEqual(output_value, 0.0)
                    self.assertEqual(zero_stream.trial_count, 20)
                    self.assertEqual(zero_stream.evaluated_length, 1)
                    self.assertEqual(zero_stream.selected_length, 3)

        # Signed median denominator on negative values
        negative_stream = MedianAverageAdaptiveFilter.create_default()
        negative_output = math.nan
        for _ in range(39):
            negative_output = negative_stream.update(-100.0)
        self.assertEqual(negative_stream.evaluated_length, 39)
        self.assertEqual(negative_stream.selected_length, 37)
        self.assertAlmostEqual(negative_output, -100.0 / 19.0, delta=1e-13)

        # Sentinel thresholds >= 0.2 skip search loop
        for sentinel_threshold in (0.2, 0.25):
            skipped = MedianAverageAdaptiveFilter(
                Params(threshold=sentinel_threshold)
            )
            for close_price in INPUT_CLOSE[:50]:
                skipped.update(close_price)
            self.assertEqual(skipped.selected_length, 39)
            self.assertIsNone(skipped.evaluated_length)
            self.assertEqual(skipped.trial_count, 0)
            self.assertEqual(skipped.state.candidate_ema, 0.0)

        # Constant input unity DC convergence
        dc_filter = MedianAverageAdaptiveFilter.create_default()
        dc_output = math.nan
        for _ in range(2000):
            dc_output = dc_filter.update(100.0)
        self.assertAlmostEqual(dc_output, 100.0, delta=3e-12)

    def test_mnemonic_metadata_and_descriptor(self) -> None:
        self.assertEqual(format_number(-0.0), "0")
        self.assertEqual(median_average_adaptive_filter_mnemonic(), "maaf(0.002)")
        self.assertEqual(
            median_average_adaptive_filter_mnemonic(Params(threshold=0.0)),
            "maaf(0)",
        )
        self.assertEqual(
            median_average_adaptive_filter_mnemonic(
                Params(
                    threshold=0.002,
                    bar_component=DEFAULT_BAR_COMPONENT,
                    quote_component=DEFAULT_QUOTE_COMPONENT,
                    trade_component=DEFAULT_TRADE_COMPONENT,
                )
            ),
            "maaf(0.002)",
        )
        self.assertEqual(
            median_average_adaptive_filter_mnemonic(
                Params(threshold=0.002, bar_component=BarComponent.MEDIAN)
            ),
            "maaf(0.002, hl/2)",
        )
        self.assertEqual(
            median_average_adaptive_filter_mnemonic(
                Params(threshold=0.002, quote_component=QuoteComponent.BID)
            ),
            "maaf(0.002, b)",
        )
        self.assertEqual(
            median_average_adaptive_filter_mnemonic(
                Params(threshold=0.002, trade_component=TradeComponent.VOLUME)
            ),
            "maaf(0.002, v)",
        )
        self.assertEqual(
            median_average_adaptive_filter_mnemonic(
                Params(
                    threshold=0.01,
                    bar_component=BarComponent.OPEN,
                    quote_component=QuoteComponent.BID,
                )
            ),
            "maaf(0.01, o, b)",
        )
        self.assertEqual(
            median_average_adaptive_filter_mnemonic(
                Params(
                    threshold=0.01,
                    bar_component=BarComponent.HIGH,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "maaf(0.01, h, v)",
        )
        self.assertEqual(
            median_average_adaptive_filter_mnemonic(
                Params(
                    threshold=0.01,
                    quote_component=QuoteComponent.ASK,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "maaf(0.01, a, v)",
        )
        self.assertEqual(
            median_average_adaptive_filter_mnemonic(
                Params(
                    threshold=0.01,
                    bar_component=BarComponent.AVERAGE,
                    quote_component=QuoteComponent.ASK,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "maaf(0.01, ohlc/4, a, v)",
        )

        self.assertEqual(Output.VALUE, 0)
        self.assertEqual(MedianAverageAdaptiveFilterOutput.VALUE, 0)

        indicator = MedianAverageAdaptiveFilter(default_params())
        meta = indicator.metadata()
        self.assertEqual(
            meta.identifier, Identifier.MEDIAN_AVERAGE_ADAPTIVE_FILTER
        )
        self.assertEqual(meta.mnemonic, "maaf(0.002)")
        self.assertEqual(
            meta.description, "Median-average adaptive filter maaf(0.002)"
        )
        self.assertEqual(len(meta.outputs), 1)
        self.assertEqual(meta.outputs[0].kind, 0)
        self.assertEqual(meta.outputs[0].shape, Shape.SCALAR)
        self.assertEqual(meta.outputs[0].mnemonic, "maaf(0.002)")
        self.assertEqual(
            meta.outputs[0].description,
            "Median-average adaptive filter maaf(0.002)",
        )

        descriptor = descriptor_of(Identifier.MEDIAN_AVERAGE_ADAPTIVE_FILTER)
        self.assertIsNotNone(descriptor)
        assert descriptor is not None
        self.assertEqual(descriptor.family, "John Ehlers")
        self.assertEqual(descriptor.adaptivity, Adaptivity.ADAPTIVE)
        self.assertEqual(
            descriptor.input_requirement, InputRequirement.SCALAR_INPUT
        )
        self.assertEqual(descriptor.volume_usage, VolumeUsage.NO_VOLUME)
        self.assertEqual(len(descriptor.outputs), 1)
        self.assertEqual(descriptor.outputs[0].kind, 0)
        self.assertEqual(descriptor.outputs[0].shape, Shape.SCALAR)
        self.assertEqual(descriptor.outputs[0].role, Role.SMOOTHER)
        self.assertEqual(descriptor.outputs[0].pane, Pane.PRICE)

    def test_entity_routing(self) -> None:
        via_bar_close = MedianAverageAdaptiveFilter.create_default()
        via_bar_median = MedianAverageAdaptiveFilter(
            Params(threshold=0.002, bar_component=BarComponent.MEDIAN)
        )
        via_bar_median_ref = MedianAverageAdaptiveFilter.create_default()
        via_scalar = MedianAverageAdaptiveFilter.create_default()
        via_quote = MedianAverageAdaptiveFilter.create_default()
        via_trade = MedianAverageAdaptiveFilter.create_default()

        for bar_index in range(len(INPUT_CLOSE)):
            stamp = datetime(2026, 1, 1, tzinfo=timezone.utc)
            close_price = INPUT_CLOSE[bar_index]
            high_price = INPUT_HIGH[bar_index]
            low_price = INPUT_LOW[bar_index]
            open_price = INPUT_OPEN[bar_index]

            bar_entity = Bar(
                time=stamp,
                open=open_price,
                high=high_price,
                low=low_price,
                close=close_price,
                volume=1000.0,
            )
            scalar_entity = Scalar(time=stamp, value=close_price)
            quote_entity = Quote(
                time=stamp,
                bid_price=close_price,
                ask_price=close_price,
                bid_size=10.0,
                ask_size=10.0,
            )
            trade_entity = Trade(time=stamp, price=close_price, volume=50.0)

            bar_out = via_bar_close.update_bar(bar_entity)[0]
            scalar_out = via_scalar.update_scalar(scalar_entity)[0]
            quote_out = via_quote.update_quote(quote_entity)[0]
            trade_out = via_trade.update_trade(trade_entity)[0]
            assert isinstance(bar_out, Scalar)
            assert isinstance(scalar_out, Scalar)
            assert isinstance(quote_out, Scalar)
            assert isinstance(trade_out, Scalar)

            self.assertCloseOrNaN(
                bar_out.value, EXPECTED_T0_002[bar_index], FIXTURE_TOLERANCE
            )
            self.assertCloseOrNaN(
                bar_out.value, scalar_out.value, EXACT_TOLERANCE
            )
            self.assertCloseOrNaN(
                quote_out.value, scalar_out.value, EXACT_TOLERANCE
            )
            self.assertCloseOrNaN(
                trade_out.value, scalar_out.value, EXACT_TOLERANCE
            )

            bar_med_out = via_bar_median.update_bar(bar_entity)[0]
            assert isinstance(bar_med_out, Scalar)
            expected_med = via_bar_median_ref.update(
                0.5 * (high_price + low_price)
            )
            self.assertCloseOrNaN(
                bar_med_out.value, expected_med, EXACT_TOLERANCE
            )

    def test_validation_atomicity_and_reset(self) -> None:
        for invalid_threshold in (-0.01, math.inf, -math.inf, math.nan, True, "0.002", None):
            with self.assertRaises(ValueError):
                MedianAverageAdaptiveFilter(
                    Params(threshold=invalid_threshold)  # type: ignore[arg-type]
                )

        indicator = MedianAverageAdaptiveFilter(Params(threshold=0.005))
        for bar_index, close_price in enumerate(INPUT_CLOSE):
            if bar_index in (0, 3, 38, 80):
                snapshot_before = indicator.state
                previous_value = indicator.value
                self.assertTrue(math.isnan(indicator.update(math.nan)))
                self.assertEqual(indicator.state, snapshot_before)
                if math.isnan(previous_value):
                    self.assertTrue(math.isnan(indicator.value))
                else:
                    self.assertEqual(indicator.value, previous_value)
            for bad_sample in (math.inf, -math.inf, True, None, "100"):
                snapshot_before = indicator.state
                with self.assertRaises(ValueError):
                    indicator.update(bad_sample)  # type: ignore[arg-type]
                self.assertEqual(indicator.state, snapshot_before)
            self.assertCloseOrNaN(
                indicator.update(close_price), EXPECTED_T0_005[bar_index]
            )

        self.assertEqual(len(indicator.state.previous_prices), 4)
        self.assertEqual(len(indicator.state.smoothed_history), 39)

        overflowing = MedianAverageAdaptiveFilter.create_default()
        for _ in range(3):
            overflowing.update(1e308)
        snapshot_before_overflow = overflowing.state
        with self.assertRaises(ValueError):
            overflowing.update(1e308)
        self.assertEqual(overflowing.state, snapshot_before_overflow)

        indicator.reset()
        self.assertFalse(indicator.is_primed())
        self.assertEqual(indicator.samples_seen, 0)
        self.assertTrue(math.isnan(indicator.value))
        for bar_index, close_price in enumerate(INPUT_CLOSE):
            self.assertCloseOrNaN(
                indicator.update(close_price), EXPECTED_T0_005[bar_index]
            )

    def test_factory_registration_strict(self) -> None:
        default_indicator = create_indicator(
            Identifier.MEDIAN_AVERAGE_ADAPTIVE_FILTER, {}
        )
        self.assertEqual(default_indicator.metadata().mnemonic, "maaf(0.002)")

        zero_indicator = create_indicator(
            Identifier.MEDIAN_AVERAGE_ADAPTIVE_FILTER, {"threshold": 0}
        )
        self.assertEqual(zero_indicator.metadata().mnemonic, "maaf(0)")

        custom_indicator = create_indicator(
            Identifier.MEDIAN_AVERAGE_ADAPTIVE_FILTER,
            {"threshold": 0.005, "barComponent": 5},
        )
        self.assertEqual(
            custom_indicator.metadata().mnemonic, "maaf(0.005, hl/2)"
        )

        for bad_params in (
            {"unknownKey": 1},
            {"threshold": None},
            {"threshold": -0.001},
            {"threshold": True},
            {"threshold": "0.002"},
            {"threshold": 0.002, "threshold_extra": 1},
        ):
            with self.assertRaises(ValueError):
                create_indicator(
                    Identifier.MEDIAN_AVERAGE_ADAPTIVE_FILTER, bad_params
                )


if __name__ == "__main__":
    unittest.main()
