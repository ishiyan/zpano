"""Unit tests for Ehlers' Quotient Transform (QUOTR) indicator."""

from __future__ import annotations

from datetime import datetime, timedelta, timezone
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
from py.indicators.john_ehlers.quotient_transform import (
    DEFAULT_K,
    DEFAULT_LOWPASS_PERIOD,
    Output,
    Params,
    QuotientTransform,
    QuotientTransformOutput,
    QuotientTransformParams,
    apply_quotient_transform,
    default_params,
    format_number,
    quotient_transform_mnemonic,
)
from py.indicators.john_ehlers.quotient_transform.quotient_transform import (
    quotient_transform,
)
from py.indicators.john_ehlers.quotient_transform.test_testdata import (
    EXPECTED_LP2_K0_4,
    EXPECTED_LP2_K0_85,
    EXPECTED_LP5_K0_4,
    EXPECTED_LP5_K0_85,
    EXPECTED_LP10_K0_4,
    EXPECTED_LP10_K0_85,
    EXPECTED_LP20_K0_4,
    EXPECTED_LP20_K0_85,
    EXPECTED_LP30_5_K0_4,
    EXPECTED_LP30_5_K0_85,
    EXPECTED_LP30_K0,
    EXPECTED_LP30_K0_4,
    EXPECTED_LP30_K0_8,
    EXPECTED_LP30_K0_85,
    EXPECTED_LP30_K0_9,
    EXPECTED_LP30_K0_999,
    EXPECTED_LP30_Km0_4,
    EXPECTED_LP30_Km0_85,
    EXPECTED_LP30_Km0_999,
    EXPECTED_LP60_K0_4,
    EXPECTED_LP60_K0_85,
    EXPECTED_LP100_K0_4,
    EXPECTED_LP100_K0_85,
    EXPECTED_LP252_K0_85,
    INPUT_CLOSE,
    INPUT_HIGH,
    INPUT_LOW,
    INPUT_OPEN,
)

FIXTURE_TOLERANCE: float = 5e-14
EXACT_TOLERANCE: float = 1e-14

REFERENCE_FIXTURES: tuple[tuple[str, float, float, list[float]], ...] = (
    ("LP30_Km0_999", 30.0, -0.999, EXPECTED_LP30_Km0_999),
    ("LP30_Km0_85", 30.0, -0.85, EXPECTED_LP30_Km0_85),
    ("LP30_Km0_4", 30.0, -0.4, EXPECTED_LP30_Km0_4),
    ("LP30_K0", 30.0, 0.0, EXPECTED_LP30_K0),
    ("LP30_K0_4", 30.0, 0.4, EXPECTED_LP30_K0_4),
    ("LP30_K0_8", 30.0, 0.8, EXPECTED_LP30_K0_8),
    ("LP30_K0_85", 30.0, 0.85, EXPECTED_LP30_K0_85),
    ("LP30_K0_9", 30.0, 0.9, EXPECTED_LP30_K0_9),
    ("LP30_K0_999", 30.0, 0.999, EXPECTED_LP30_K0_999),
    ("LP2_K0_85", 2.0, 0.85, EXPECTED_LP2_K0_85),
    ("LP2_K0_4", 2.0, 0.4, EXPECTED_LP2_K0_4),
    ("LP5_K0_85", 5.0, 0.85, EXPECTED_LP5_K0_85),
    ("LP5_K0_4", 5.0, 0.4, EXPECTED_LP5_K0_4),
    ("LP10_K0_85", 10.0, 0.85, EXPECTED_LP10_K0_85),
    ("LP10_K0_4", 10.0, 0.4, EXPECTED_LP10_K0_4),
    ("LP20_K0_85", 20.0, 0.85, EXPECTED_LP20_K0_85),
    ("LP20_K0_4", 20.0, 0.4, EXPECTED_LP20_K0_4),
    ("LP30_5_K0_85", 30.5, 0.85, EXPECTED_LP30_5_K0_85),
    ("LP30_5_K0_4", 30.5, 0.4, EXPECTED_LP30_5_K0_4),
    ("LP60_K0_85", 60.0, 0.85, EXPECTED_LP60_K0_85),
    ("LP60_K0_4", 60.0, 0.4, EXPECTED_LP60_K0_4),
    ("LP100_K0_85", 100.0, 0.85, EXPECTED_LP100_K0_85),
    ("LP100_K0_4", 100.0, 0.4, EXPECTED_LP100_K0_4),
    ("LP252_K0_85", 252.0, 0.85, EXPECTED_LP252_K0_85),
)


def _chronological_oracle(
    prices: list[float], lowpass_period: float, k_value: float
) -> list[float]:
    hp_angle = math.sqrt(2.0) * math.pi / 100.0
    alpha1 = (math.cos(hp_angle) + math.sin(hp_angle) - 1.0) / math.cos(hp_angle)
    hp_gain = 1.0 - alpha1 / 2.0
    hp_decay = 1.0 - alpha1

    ss_angle = math.sqrt(2.0) * math.pi / lowpass_period
    a1 = math.exp(-ss_angle)
    c2 = 2.0 * a1 * math.cos(ss_angle)
    c3 = -a1 * a1
    c1 = 1.0 - c2 - c3

    hp_series = [0.0] * len(prices)
    filt_series = [0.0] * len(prices)
    peak_series = [0.0] * len(prices)
    norm_series = [0.0] * len(prices)
    outputs = [math.nan] * len(prices)

    for index, price in enumerate(prices):
        if index >= 2:
            hp_series[index] = (
                hp_gain * hp_gain * (price - 2.0 * prices[index - 1] + prices[index - 2])
                + 2.0 * hp_decay * hp_series[index - 1]
                - hp_decay * hp_decay * hp_series[index - 2]
            )
            filt_series[index] = (
                c1 * (hp_series[index] + hp_series[index - 1]) / 2.0
                + c2 * filt_series[index - 1]
                + c3 * filt_series[index - 2]
            )
            decayed = 0.991 * peak_series[index - 1]
            peak_series[index] = max(decayed, abs(filt_series[index]))
            norm_series[index] = (
                filt_series[index] / peak_series[index]
                if peak_series[index] != 0.0
                else norm_series[index - 1]
            )
        if index >= 4:
            outputs[index] = (norm_series[index] + k_value) / (
                k_value * norm_series[index] + 1.0
            )
    return outputs


class TestQuotientTransform(unittest.TestCase):
    def assertCloseOrNaN(
        self, actual: float, expected: float, tolerance: float = FIXTURE_TOLERANCE
    ) -> None:
        if math.isnan(expected):
            self.assertTrue(math.isnan(actual))
            return
        self.assertFalse(math.isnan(actual))
        scale = max(1.0, abs(expected))
        self.assertAlmostEqual(actual, expected, delta=tolerance * scale)

    def test_all_24_reference_fixtures_and_oracle(self) -> None:
        self.assertEqual(len(INPUT_CLOSE), 252)
        self.assertEqual(len(INPUT_HIGH), 252)
        self.assertEqual(len(INPUT_LOW), 252)
        self.assertEqual(len(INPUT_OPEN), 252)
        self.assertEqual(len(REFERENCE_FIXTURES), 24)
        self.assertEqual(QuotientTransformOutput.VALUE, 0)
        self.assertIs(Output, QuotientTransformOutput)

        for label, lowpass_period, k_value, expected_series in REFERENCE_FIXTURES:
            with self.subTest(case=label):
                self.assertEqual(len(expected_series), 252)
                indicator = QuotientTransform(
                    Params(lowpass_period=lowpass_period, k=k_value)
                )
                self.assertFalse(indicator.is_primed())
                self.assertEqual(indicator.warmup_bars, 4)
                self.assertTrue(math.isnan(indicator.value))

                oracle = _chronological_oracle(
                    INPUT_CLOSE, lowpass_period, k_value
                )
                for bar_index, close_price in enumerate(INPUT_CLOSE):
                    actual = indicator.update(close_price)
                    self.assertEqual(indicator.is_primed(), bar_index >= 4)
                    self.assertCloseOrNaN(
                        actual, expected_series[bar_index], FIXTURE_TOLERANCE
                    )
                    self.assertCloseOrNaN(
                        actual, oracle[bar_index], 1e-11
                    )
                    self.assertCloseOrNaN(
                        indicator.value, expected_series[bar_index], FIXTURE_TOLERANCE
                    )

    def test_mnemonic_metadata_and_descriptor(self) -> None:
        defaults = default_params()
        self.assertEqual(defaults.lowpass_period, DEFAULT_LOWPASS_PERIOD)
        self.assertEqual(defaults.k, DEFAULT_K)
        self.assertEqual(format_number(-0.0), "0")

        cases = (
            (Params(), "quotr(30, 0.85)"),
            (
                Params(
                    bar_component=DEFAULT_BAR_COMPONENT,
                    quote_component=DEFAULT_QUOTE_COMPONENT,
                    trade_component=DEFAULT_TRADE_COMPONENT,
                ),
                "quotr(30, 0.85)",
            ),
            (
                Params(bar_component=BarComponent.MEDIAN),
                "quotr(30, 0.85, hl/2)",
            ),
            (
                Params(quote_component=QuoteComponent.BID),
                "quotr(30, 0.85, b)",
            ),
            (
                Params(trade_component=TradeComponent.VOLUME),
                "quotr(30, 0.85, v)",
            ),
            (
                Params(
                    bar_component=BarComponent.OPEN,
                    quote_component=QuoteComponent.BID,
                ),
                "quotr(30, 0.85, o, b)",
            ),
            (
                Params(
                    bar_component=BarComponent.HIGH,
                    trade_component=TradeComponent.VOLUME,
                ),
                "quotr(30, 0.85, h, v)",
            ),
            (
                Params(
                    quote_component=QuoteComponent.ASK,
                    trade_component=TradeComponent.VOLUME,
                ),
                "quotr(30, 0.85, a, v)",
            ),
            (
                Params(lowpass_period=30.5, k=-0.4),
                "quotr(30.5, -0.4)",
            ),
            (
                Params(lowpass_period=30.0, k=0.0),
                "quotr(30, 0)",
            ),
        )
        for params, expected_mnemonic in cases:
            with self.subTest(mnemonic=expected_mnemonic):
                self.assertEqual(
                    quotient_transform_mnemonic(params), expected_mnemonic
                )
                instance = QuotientTransform(params)
                metadata = instance.metadata()
                self.assertEqual(
                    metadata.identifier, Identifier.QUOTIENT_TRANSFORM
                )
                self.assertEqual(metadata.mnemonic, expected_mnemonic)
                self.assertEqual(
                    metadata.description,
                    f"Quotient Transform {expected_mnemonic}",
                )
                self.assertEqual(len(metadata.outputs), 1)
                self.assertEqual(metadata.outputs[0].kind, 0)
                self.assertEqual(metadata.outputs[0].shape, Shape.SCALAR)
                self.assertEqual(metadata.outputs[0].mnemonic, expected_mnemonic)
                self.assertEqual(
                    metadata.outputs[0].description,
                    f"Quotient Transform {expected_mnemonic}",
                )

        descriptor = descriptor_of(Identifier.QUOTIENT_TRANSFORM)
        self.assertIsNotNone(descriptor)
        assert descriptor is not None
        self.assertEqual(descriptor.family, "John Ehlers")
        self.assertEqual(descriptor.adaptivity, Adaptivity.STATIC)
        self.assertEqual(
            descriptor.input_requirement, InputRequirement.SCALAR_INPUT
        )
        self.assertEqual(descriptor.volume_usage, VolumeUsage.NO_VOLUME)
        self.assertEqual(len(descriptor.outputs), 1)
        self.assertEqual(descriptor.outputs[0].role, Role.BOUNDED_OSCILLATOR)
        self.assertEqual(descriptor.outputs[0].pane, Pane.OWN)

    def test_entity_routing_and_component_extraction(self) -> None:
        via_scalar = QuotientTransform.create_default()
        via_bar = QuotientTransform.create_default()
        via_quote = QuotientTransform.create_default()
        via_trade = QuotientTransform.create_default()
        via_bar_median = QuotientTransform(
            QuotientTransformParams(bar_component=BarComponent.MEDIAN)
        )
        via_bar_median_ref = QuotientTransform.create_default()

        start = datetime(2020, 1, 2, tzinfo=timezone.utc)
        for bar_index, close_price in enumerate(INPUT_CLOSE):
            timestamp = start + timedelta(days=bar_index)
            open_price = INPUT_OPEN[bar_index]
            high_price = INPUT_HIGH[bar_index]
            low_price = INPUT_LOW[bar_index]

            scalar_out = via_scalar.update_scalar(Scalar(timestamp, close_price))[0]
            bar_out = via_bar.update_bar(
                Bar(timestamp, open_price, high_price, low_price, close_price, 1000.0)
            )[0]
            quote_out = via_quote.update_quote(
                Quote(timestamp, close_price, close_price, 100.0, 100.0)
            )[0]
            trade_out = via_trade.update_trade(
                Trade(timestamp, close_price, 100.0)
            )[0]

            assert isinstance(scalar_out, Scalar)
            assert isinstance(bar_out, Scalar)
            assert isinstance(quote_out, Scalar)
            assert isinstance(trade_out, Scalar)
            self.assertEqual(scalar_out.time, timestamp)
            self.assertCloseOrNaN(
                scalar_out.value, EXPECTED_LP30_K0_85[bar_index], FIXTURE_TOLERANCE
            )
            self.assertCloseOrNaN(bar_out.value, scalar_out.value, EXACT_TOLERANCE)
            self.assertCloseOrNaN(quote_out.value, scalar_out.value, EXACT_TOLERANCE)
            self.assertCloseOrNaN(trade_out.value, scalar_out.value, EXACT_TOLERANCE)

            median_out = via_bar_median.update_bar(
                Bar(timestamp, open_price, high_price, low_price, close_price, 1000.0)
            )[0]
            assert isinstance(median_out, Scalar)
            median_expected = via_bar_median_ref.update(
                0.5 * (high_price + low_price)
            )
            self.assertCloseOrNaN(median_out.value, median_expected, EXACT_TOLERANCE)

    def test_stateless_helper_invariants_and_errors(self) -> None:
        self.assertIs(quotient_transform, apply_quotient_transform)
        for k_value in (-0.999, -0.85, -0.4, 0.0, 0.4, 0.85, 0.999):
            self.assertEqual(apply_quotient_transform(-1.0, k_value), -1.0)
            self.assertEqual(apply_quotient_transform(1.0, k_value), 1.0)
            self.assertEqual(apply_quotient_transform(0.0, k_value), k_value)
            previous = -math.inf
            for step in range(101):
                sample = -1.0 + step / 50.0
                mapped = apply_quotient_transform(sample, k_value)
                self.assertGreater(mapped, previous)
                self.assertTrue(-1.0 <= mapped <= 1.0)
                self.assertAlmostEqual(
                    apply_quotient_transform(mapped, -k_value),
                    sample,
                    delta=5e-12,
                )
                self.assertEqual(
                    apply_quotient_transform(-sample, -k_value), -mapped
                )
                previous = mapped
        self.assertEqual(apply_quotient_transform(-0.85, 0.85), 0.0)
        self.assertTrue(math.isnan(apply_quotient_transform(math.nan)))

        for bad_k in (-1.0, 1.0, 2.0, -2.0, math.inf, -math.inf, math.nan, True):
            with self.assertRaises(ValueError):
                apply_quotient_transform(0.0, bad_k)  # type: ignore[arg-type]
        for bad_x in (-1.01, 1.01, math.inf, -math.inf, True):
            with self.assertRaises(ValueError):
                apply_quotient_transform(bad_x)  # type: ignore[arg-type]

    def test_edge_behaviors_nan_skip_reset_scale_and_factory(self) -> None:
        for price_level in (0.0, 7.0, -7.0):
            for k_value in (-0.85, 0.0, 0.85):
                constant_ind = QuotientTransform(Params(k=k_value))
                for bar_index in range(16):
                    out = constant_ind.update(price_level)
                    if bar_index < 4:
                        self.assertTrue(math.isnan(out))
                    else:
                        self.assertEqual(out, k_value)

        for period in (2.0, 30.0, 30.5, 252.0):
            base_ind = QuotientTransform(Params(lowpass_period=period, k=0.4))
            scaled_ind = QuotientTransform(Params(lowpass_period=period, k=0.4))
            for close_price in INPUT_CLOSE:
                self.assertCloseOrNaN(
                    base_ind.update(close_price),
                    scaled_ind.update(2.0 * close_price),
                    EXACT_TOLERANCE,
                )

        subject = QuotientTransform.create_default()
        for bar_index, close_price in enumerate(INPUT_CLOSE):
            before_state = subject.state
            self.assertTrue(math.isnan(subject.update(math.nan)))
            self.assertEqual(subject.state, before_state)
            with self.assertRaises(ValueError):
                subject.update(math.inf)
            self.assertEqual(subject.state, before_state)
            self.assertCloseOrNaN(
                subject.update(close_price),
                EXPECTED_LP30_K0_85[bar_index],
                FIXTURE_TOLERANCE,
            )

        subject.reset()
        self.assertFalse(subject.is_primed())
        self.assertEqual(subject.samples_seen, 0)
        self.assertTrue(math.isnan(subject.value))
        for bar_index, close_price in enumerate(INPUT_CLOSE):
            self.assertCloseOrNaN(
                subject.update(close_price),
                EXPECTED_LP30_K0_85[bar_index],
                FIXTURE_TOLERANCE,
            )

        for bad_period in (0.0, 1.999, -5.0, math.nan, math.inf, -math.inf, True):
            with self.assertRaises(ValueError):
                QuotientTransform(Params(lowpass_period=bad_period))  # type: ignore[arg-type]
        for bad_k in (-1.0, 1.0, 1.5, -1.5, math.nan, math.inf, -math.inf, False):
            with self.assertRaises(ValueError):
                QuotientTransform(Params(k=bad_k))  # type: ignore[arg-type]

        default_created = create_indicator(Identifier.QUOTIENT_TRANSFORM, {})
        self.assertEqual(default_created.metadata().mnemonic, "quotr(30, 0.85)")
        zero_k_created = create_indicator(
            Identifier.QUOTIENT_TRANSFORM, {"k": 0}
        )
        self.assertEqual(zero_k_created.metadata().mnemonic, "quotr(30, 0)")
        custom_created = create_indicator(
            Identifier.QUOTIENT_TRANSFORM,
            {"lowpassPeriod": 20.5, "k": -0.4, "barComponent": 5},
        )
        self.assertEqual(
            custom_created.metadata().mnemonic, "quotr(20.5, -0.4, hl/2)"
        )
        for bad_factory_params in (
            {"unknown": 1},
            {"lowpassPeriod": None},
            {"k": None},
            {"lowpassPeriod": 30, "lowpass_period": 30},
            {"lowpassPeriod": 1},
            {"k": 1.0},
            {"lowpassPeriod": True},
            {"k": False},
        ):
            with self.assertRaises(ValueError):
                create_indicator(
                    Identifier.QUOTIENT_TRANSFORM, bad_factory_params
                )


if __name__ == "__main__":
    unittest.main()
