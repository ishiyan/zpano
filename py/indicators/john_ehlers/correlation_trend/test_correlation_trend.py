"""Unit tests for Ehlers' Correlation Trend (CORT) indicator."""

from __future__ import annotations

from datetime import datetime, timezone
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
from py.indicators.core.outputs.shape import Shape
from py.indicators.core.pane import Pane
from py.indicators.core.role import Role
from py.indicators.core.volume_usage import VolumeUsage
from py.indicators.factory.factory import create_indicator
from py.indicators.john_ehlers.correlation_trend import (
    CorrelationTrend,
    CorrelationTrendOutput,
    CorrelationTrendParams,
    Output,
    Params,
    correlation_trend_mnemonic,
    default_params,
)
from py.indicators.john_ehlers.correlation_trend.test_testdata import (
    EXPECTED_L1,
    EXPECTED_L2,
    EXPECTED_L3,
    EXPECTED_L5,
    EXPECTED_L10,
    EXPECTED_L20,
    EXPECTED_L40,
    EXPECTED_L60,
    EXPECTED_L126,
    EXPECTED_L251,
    EXPECTED_L252,
    EXPECTED_L253,
    INPUT_CLOSE,
    INPUT_HIGH,
    INPUT_LOW,
    INPUT_OPEN,
)

TOLERANCE: float = 5e-13

REFERENCE_FIXTURES: tuple[tuple[int, list[float]], ...] = (
    (20, EXPECTED_L20),
    (1, EXPECTED_L1),
    (2, EXPECTED_L2),
    (3, EXPECTED_L3),
    (5, EXPECTED_L5),
    (10, EXPECTED_L10),
    (40, EXPECTED_L40),
    (60, EXPECTED_L60),
    (126, EXPECTED_L126),
    (251, EXPECTED_L251),
    (252, EXPECTED_L252),
    (253, EXPECTED_L253),
)


class TestCorrelationTrend(unittest.TestCase):
    """Verifies CorrelationTrend against all 12 reference fixtures and architecture rules."""

    def assertValueClose(
        self,
        actual: float,
        expected: float,
        tolerance: float = TOLERANCE,
        message: str = "",
    ) -> None:
        if math.isnan(expected):
            self.assertTrue(
                math.isnan(actual), message or f"expected NaN, got {actual}"
            )
            return
        self.assertFalse(
            math.isnan(actual), message or f"expected {expected}, got NaN"
        )
        scale = max(abs(actual), abs(expected))
        allowed_delta = max(tolerance, tolerance * scale)
        self.assertAlmostEqual(actual, expected, delta=allowed_delta, msg=message)

    def assertSeriesClose(
        self,
        actual: list[float],
        expected: list[float],
        tolerance: float = TOLERANCE,
    ) -> None:
        self.assertEqual(len(actual), len(expected))
        for index, (got_value, want_value) in enumerate(zip(actual, expected)):
            self.assertValueClose(
                got_value,
                want_value,
                tolerance=tolerance,
                message=f"mismatch at bar {index}: got {got_value}, want {want_value}",
            )

    def test_all_twelve_reference_fixtures(self) -> None:
        self.assertEqual(len(INPUT_CLOSE), 252)
        for length, expected in REFERENCE_FIXTURES:
            with self.subTest(length=length):
                indicator = CorrelationTrend(CorrelationTrendParams(length=length))
                self.assertEqual(indicator.warmup_bars, length - 1)
                outputs: list[float] = []
                for index, close_price in enumerate(INPUT_CLOSE):
                    computed = indicator.update(close_price)
                    outputs.append(computed)
                    self.assertEqual(indicator.is_primed(), index >= length - 1)
                    if index < length - 1:
                        self.assertTrue(math.isnan(computed))
                        self.assertFalse(indicator.state.variance_valid)
                self.assertEqual(
                    sum(math.isnan(item) for item in outputs),
                    min(252, length - 1),
                )
                self.assertSeriesClose(outputs, expected)

        boundary = CorrelationTrend(CorrelationTrendParams(length=253))
        for close_price in INPUT_CLOSE:
            self.assertTrue(math.isnan(boundary.update(close_price)))
        self.assertFalse(boundary.is_primed())
        self.assertTrue(math.isfinite(boundary.update(INPUT_CLOSE[-1])))
        self.assertTrue(boundary.is_primed())

    def test_metadata_and_descriptor(self) -> None:
        indicator = CorrelationTrend.create_default()
        self.assertEqual(indicator.mnemonic, "cort(20)")
        self.assertEqual(indicator.description, "Correlation trend cort(20)")
        self.assertIs(Output, CorrelationTrendOutput)
        self.assertIs(Params, CorrelationTrendParams)
        self.assertEqual(CorrelationTrendOutput.VALUE, 0)

        meta = indicator.metadata()
        self.assertEqual(meta.identifier, Identifier.CORRELATION_TREND)
        self.assertEqual(meta.mnemonic, "cort(20)")
        self.assertEqual(meta.description, "Correlation trend cort(20)")
        self.assertEqual(len(meta.outputs), 1)
        self.assertEqual(meta.outputs[0].kind, int(CorrelationTrendOutput.VALUE))
        self.assertEqual(meta.outputs[0].shape, Shape.SCALAR)
        self.assertEqual(meta.outputs[0].mnemonic, "cort(20)")
        self.assertEqual(meta.outputs[0].description, "Correlation trend cort(20)")

        descriptor = descriptor_of(Identifier.CORRELATION_TREND)
        self.assertIsNotNone(descriptor)
        assert descriptor is not None
        self.assertEqual(descriptor.family, "John Ehlers")
        self.assertEqual(descriptor.adaptivity, Adaptivity.STATIC)
        self.assertEqual(descriptor.input_requirement, InputRequirement.SCALAR_INPUT)
        self.assertEqual(descriptor.volume_usage, VolumeUsage.NO_VOLUME)
        self.assertEqual(len(descriptor.outputs), 1)
        self.assertEqual(descriptor.outputs[0].kind, 0)
        self.assertEqual(descriptor.outputs[0].shape, Shape.SCALAR)
        self.assertEqual(descriptor.outputs[0].role, Role.CORRELATION)
        self.assertEqual(descriptor.outputs[0].pane, Pane.OWN)

    def test_mnemonics_component_combinations(self) -> None:
        cases: tuple[tuple[CorrelationTrendParams, str], ...] = (
            (default_params(), "cort(20)"),
            (
                CorrelationTrendParams(
                    length=20,
                    bar_component=BarComponent.CLOSE,
                    quote_component=QuoteComponent.MID,
                    trade_component=TradeComponent.PRICE,
                ),
                "cort(20)",
            ),
            (
                CorrelationTrendParams(length=14, bar_component=BarComponent.MEDIAN),
                "cort(14, hl/2)",
            ),
            (
                CorrelationTrendParams(length=14, quote_component=QuoteComponent.BID),
                "cort(14, b)",
            ),
            (
                CorrelationTrendParams(
                    length=14, trade_component=TradeComponent.VOLUME
                ),
                "cort(14, v)",
            ),
            (
                CorrelationTrendParams(
                    length=14,
                    bar_component=BarComponent.OPEN,
                    quote_component=QuoteComponent.BID,
                ),
                "cort(14, o, b)",
            ),
            (
                CorrelationTrendParams(
                    length=14,
                    bar_component=BarComponent.HIGH,
                    trade_component=TradeComponent.VOLUME,
                ),
                "cort(14, h, v)",
            ),
            (
                CorrelationTrendParams(
                    length=14,
                    quote_component=QuoteComponent.ASK,
                    trade_component=TradeComponent.VOLUME,
                ),
                "cort(14, a, v)",
            ),
            (
                CorrelationTrendParams(
                    length=14,
                    bar_component=BarComponent.TYPICAL,
                    quote_component=QuoteComponent.WEIGHTED,
                    trade_component=TradeComponent.VOLUME,
                ),
                "cort(14, hlc/3, (bbs+aas)/(bs+as), v)",
            ),
        )
        for params, want_mnemonic in cases:
            with self.subTest(want=want_mnemonic):
                self.assertEqual(correlation_trend_mnemonic(params), want_mnemonic)
                indicator = CorrelationTrend(params)
                self.assertEqual(indicator.mnemonic, want_mnemonic)
                self.assertEqual(
                    indicator.description, f"Correlation trend {want_mnemonic}"
                )

    def test_entity_updates_and_ohlc_fixtures(self) -> None:
        self.assertEqual(len(INPUT_OPEN), 252)
        self.assertEqual(len(INPUT_HIGH), 252)
        self.assertEqual(len(INPUT_LOW), 252)

        via_bar = CorrelationTrend(
            CorrelationTrendParams(length=10, bar_component=BarComponent.MEDIAN)
        )
        via_scalar = CorrelationTrend(CorrelationTrendParams(length=10))
        via_quote = CorrelationTrend(CorrelationTrendParams(length=10))
        via_trade = CorrelationTrend(CorrelationTrendParams(length=10))

        timestamp = datetime(2026, 5, 1, tzinfo=timezone.utc)
        for index in range(len(INPUT_CLOSE)):
            median_price = 0.5 * (INPUT_HIGH[index] + INPUT_LOW[index])
            bar_entity = Bar(
                time=timestamp,
                open=INPUT_OPEN[index],
                high=INPUT_HIGH[index],
                low=INPUT_LOW[index],
                close=INPUT_CLOSE[index],
                volume=1000.0,
            )
            scalar_entity = Scalar(time=timestamp, value=median_price)
            quote_entity = Quote(
                time=timestamp,
                bid_price=median_price - 0.25,
                ask_price=median_price + 0.25,
                bid_size=10.0,
                ask_size=10.0,
            )
            trade_entity = Trade(time=timestamp, price=median_price, volume=50.0)

            bar_out = via_bar.update_bar(bar_entity)[0]
            scalar_out = via_scalar.update_scalar(scalar_entity)[0]
            quote_out = via_quote.update_quote(quote_entity)[0]
            trade_out = via_trade.update_trade(trade_entity)[0]

            self.assertValueClose(bar_out.value, scalar_out.value, tolerance=0.0)
            self.assertValueClose(quote_out.value, scalar_out.value, tolerance=0.0)
            self.assertValueClose(trade_out.value, scalar_out.value, tolerance=0.0)

    def test_pearson_identities_flat_hold_and_scale_invariance(self) -> None:
        upward = CorrelationTrend(CorrelationTrendParams(length=10))
        downward = CorrelationTrend(CorrelationTrendParams(length=10))
        for step in range(25):
            up_value = upward.update(50.0 + 1.75 * step)
            down_value = downward.update(50.0 - 1.75 * step)
            if step >= 9:
                self.assertAlmostEqual(up_value, 1.0, delta=1e-12)
                self.assertAlmostEqual(down_value, -1.0, delta=1e-12)

        symmetric = CorrelationTrend(CorrelationTrendParams(length=5))
        for price in (1.0, 3.0, 6.0, 3.0):
            self.assertTrue(math.isnan(symmetric.update(price)))
        self.assertAlmostEqual(symmetric.update(1.0), 0.0, delta=1e-14)

        pearson_probe = CorrelationTrend(CorrelationTrendParams(length=3))
        pearson_probe.update(1.0)
        pearson_probe.update(2.0)
        self.assertAlmostEqual(
            pearson_probe.update(10.0), 27.0 / math.sqrt(876.0), delta=1e-14
        )

        flat_first = CorrelationTrend(CorrelationTrendParams(length=3))
        flat_first.update(10.0)
        flat_first.update(10.0)
        self.assertEqual(flat_first.update(10.0), 0.0)
        self.assertFalse(flat_first.state.variance_valid)

        tie_hold = CorrelationTrend(CorrelationTrendParams(length=2))
        self.assertTrue(math.isnan(tie_hold.update(1.0)))
        self.assertAlmostEqual(tie_hold.update(2.0), 1.0, delta=1e-14)
        self.assertAlmostEqual(tie_hold.update(2.0), 1.0, delta=1e-14)
        self.assertFalse(tie_hold.state.variance_valid)

        base_indicator = CorrelationTrend(CorrelationTrendParams(length=20))
        baseline = [base_indicator.update(price) for price in INPUT_CLOSE]
        for factor, offset in ((4.0, 12.5), (-2.0, -7.0)):
            transformed = CorrelationTrend(CorrelationTrendParams(length=20))
            actual = [
                transformed.update(factor * price + offset) for price in INPUT_CLOSE
            ]
            sign = 1.0 if factor > 0.0 else -1.0
            self.assertSeriesClose(
                actual, [sign * item for item in baseline], tolerance=1e-11
            )

    def test_nan_skip_rollback_reset_and_validation(self) -> None:
        indicator = CorrelationTrend(CorrelationTrendParams(length=10))
        for index, close_price in enumerate(INPUT_CLOSE):
            if index in (0, 3, 9, 45):
                before_state = indicator.state
                before_seen = indicator.samples_seen
                self.assertTrue(math.isnan(indicator.update(math.nan)))
                self.assertEqual(indicator.state, before_state)
                self.assertEqual(indicator.samples_seen, before_seen)
            self.assertValueClose(indicator.update(close_price), EXPECTED_L10[index])

        snapshot = indicator.state
        seen_before = indicator.samples_seen
        for bad_sample in (math.inf, -math.inf, True, "100"):
            with self.assertRaises(ValueError):
                indicator.update(bad_sample)  # type: ignore[arg-type]
            self.assertEqual(indicator.state, snapshot)
            self.assertEqual(indicator.samples_seen, seen_before)

        overflow_probe = CorrelationTrend(CorrelationTrendParams(length=3))
        overflow_probe.update(3e153)
        overflow_probe.update(-3e153)
        with self.assertRaises(ValueError):
            overflow_probe.update(3e153)
        self.assertEqual(overflow_probe.samples_seen, 2)
        self.assertFalse(overflow_probe.is_primed())

        indicator.reset()
        self.assertFalse(indicator.is_primed())
        self.assertEqual(indicator.samples_seen, 0)
        self.assertTrue(math.isnan(indicator.state.correlation))
        self.assertSeriesClose(
            [indicator.update(price) for price in INPUT_CLOSE],
            EXPECTED_L10,
        )

        for bad_length in (0, -1, True, False, 20.0, "20", None):
            with self.assertRaises(ValueError):
                CorrelationTrend(CorrelationTrendParams(length=bad_length))  # type: ignore[arg-type]

    def test_factory_creation_and_strict_validation(self) -> None:
        default_inst = create_indicator(Identifier.CORRELATION_TREND, {})
        self.assertEqual(default_inst.metadata().mnemonic, "cort(20)")
        self.assertEqual(
            default_inst.metadata().description, "Correlation trend cort(20)"
        )

        custom_inst = create_indicator(
            Identifier.CORRELATION_TREND,
            {"length": 14, "barComponent": int(BarComponent.MEDIAN)},
        )
        self.assertEqual(custom_inst.metadata().mnemonic, "cort(14, hl/2)")

        for bad_params in (
            {"unknownKey": 1},
            {"length": None},
            {"length": 0},
            {"length": -5},
            {"length": 20.5},
            {"length": True},
        ):
            with self.assertRaises(ValueError):
                create_indicator(Identifier.CORRELATION_TREND, bad_params)


if __name__ == "__main__":
    unittest.main()
