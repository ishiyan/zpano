"""Unit tests for Ehlers' One Euro Filter (OEF) indicator."""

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
from py.indicators.john_ehlers.one_euro_filter import (
    OneEuroFilter,
    OneEuroFilterOutput,
    OneEuroFilterParams,
    Output,
    Params,
    default_params,
    format_number,
    one_euro_filter_mnemonic,
)
from py.indicators.john_ehlers.one_euro_filter.test_testdata import (
    EXPECTED_PM2_B0,
    EXPECTED_PM2_B0_2,
    EXPECTED_PM2_B2,
    EXPECTED_PM2_Bm0_2,
    EXPECTED_PM10_B0,
    EXPECTED_PM10_B0_2,
    EXPECTED_PM10_B2,
    EXPECTED_PM10_Bm0_2,
    EXPECTED_PM30_B0,
    EXPECTED_PM30_B0_2,
    EXPECTED_PM30_B2,
    EXPECTED_PM30_Bm0_2,
    INPUT_CLOSE,
    INPUT_HIGH,
    INPUT_LOW,
    INPUT_OPEN,
)

FIXTURE_TOLERANCE: float = 5e-14
EXACT_TOLERANCE: float = 1e-13

REFERENCE_FIXTURES: tuple[tuple[str, float, float, list[float]], ...] = (
    ("PM2_B0", 2.0, 0.0, EXPECTED_PM2_B0),
    ("PM2_B0_2", 2.0, 0.2, EXPECTED_PM2_B0_2),
    ("PM2_B2", 2.0, 2.0, EXPECTED_PM2_B2),
    ("PM2_Bm0_2", 2.0, -0.2, EXPECTED_PM2_Bm0_2),
    ("PM10_B0", 10.0, 0.0, EXPECTED_PM10_B0),
    ("PM10_B0_2", 10.0, 0.2, EXPECTED_PM10_B0_2),
    ("PM10_B2", 10.0, 2.0, EXPECTED_PM10_B2),
    ("PM10_Bm0_2", 10.0, -0.2, EXPECTED_PM10_Bm0_2),
    ("PM30_B0", 30.0, 0.0, EXPECTED_PM30_B0),
    ("PM30_B0_2", 30.0, 0.2, EXPECTED_PM30_B0_2),
    ("PM30_B2", 30.0, 2.0, EXPECTED_PM30_B2),
    ("PM30_Bm0_2", 30.0, -0.2, EXPECTED_PM30_Bm0_2),
)


def _chronological_oracle(
    prices: list[float], period_min: float, beta: float
) -> list[float]:
    outputs = [0.0] * len(prices)
    smoothed_dx = [0.0] * len(prices)
    alpha_dx = 2.0 * math.pi / (4.0 * math.pi + 10.0)
    outputs[0] = prices[0]
    for index in range(1, len(prices)):
        diff = prices[index] - prices[index - 1]
        smoothed_dx[index] = (
            alpha_dx * diff + (1.0 - alpha_dx) * smoothed_dx[index - 1]
        )
        cutoff = period_min + beta * abs(smoothed_dx[index])
        alpha = 2.0 * math.pi / (4.0 * math.pi + cutoff)
        outputs[index] = alpha * prices[index] + (1.0 - alpha) * outputs[index - 1]
    return outputs


class TestOneEuroFilter(unittest.TestCase):
    def assertCloseOrNaN(
        self, actual: float, expected: float, tolerance: float = FIXTURE_TOLERANCE
    ) -> None:
        if math.isnan(expected):
            self.assertTrue(math.isnan(actual))
            return
        self.assertFalse(math.isnan(actual))
        scale = max(1.0, abs(expected))
        self.assertAlmostEqual(actual, expected, delta=tolerance * scale)

    def test_reference_fixtures_and_exact_oracle(self) -> None:
        self.assertEqual(len(INPUT_CLOSE), 252)
        self.assertEqual(len(INPUT_HIGH), 252)
        self.assertEqual(len(INPUT_LOW), 252)
        self.assertEqual(len(INPUT_OPEN), 252)

        for label, period_min, beta, expected_series in REFERENCE_FIXTURES:
            with self.subTest(case=label):
                self.assertEqual(len(expected_series), 252)
                self.assertEqual(expected_series[0], INPUT_CLOSE[0])
                indicator = OneEuroFilter(
                    Params(period_min=period_min, beta=beta)
                )
                self.assertFalse(indicator.is_primed())
                self.assertEqual(indicator.warmup_bars, 0)
                self.assertTrue(math.isnan(indicator.value))

                oracle = _chronological_oracle(INPUT_CLOSE, period_min, beta)
                for bar_index, close_price in enumerate(INPUT_CLOSE):
                    computed = indicator.update(close_price)
                    self.assertTrue(indicator.is_primed())
                    self.assertCloseOrNaN(
                        computed, expected_series[bar_index], FIXTURE_TOLERANCE
                    )
                    self.assertCloseOrNaN(
                        computed, oracle[bar_index], EXACT_TOLERANCE
                    )
                    self.assertCloseOrNaN(
                        indicator.value,
                        expected_series[bar_index],
                        FIXTURE_TOLERANCE,
                    )
                    self.assertCloseOrNaN(
                        indicator.output,
                        expected_series[bar_index],
                        FIXTURE_TOLERANCE,
                    )
                self.assertEqual(indicator.samples_seen, 252)

    def test_priming_reset_and_mathematical_invariants(self) -> None:
        indicator = OneEuroFilter.create_default()
        self.assertFalse(indicator.is_primed())
        self.assertEqual(indicator.warmup_bars, 0)
        self.assertEqual(indicator.update(91.5), 91.5)
        self.assertTrue(indicator.is_primed())
        first_run = [indicator.update(price) for price in INPUT_CLOSE[1:]]

        indicator.reset()
        self.assertFalse(indicator.is_primed())
        self.assertEqual(indicator.samples_seen, 0)
        self.assertTrue(math.isnan(indicator.value))
        self.assertEqual(indicator.update(91.5), 91.5)
        self.assertEqual(
            first_run, [indicator.update(price) for price in INPUT_CLOSE[1:]]
        )

        indicator.reset()
        self.assertEqual(indicator.update(0.0), 0.0)
        self.assertTrue(indicator.is_primed())

        step_filter = OneEuroFilter(Params(period_min=10.0, beta=0.0))
        fixed_alpha = 2.0 * math.pi / (4.0 * math.pi + 10.0)
        self.assertEqual(step_filter.update(0.0), 0.0)
        for step in range(1, 101):
            expected = 1.0 - (1.0 - fixed_alpha) ** step
            self.assertAlmostEqual(
                step_filter.update(1.0), expected, delta=1e-14
            )

        for _, period_min, beta, _ in REFERENCE_FIXTURES:
            constant_filter = OneEuroFilter(
                Params(period_min=period_min, beta=beta)
            )
            for _ in range(100):
                self.assertAlmostEqual(
                    constant_filter.update(25.0), 25.0, delta=1e-12
                )

        cancel_filter = OneEuroFilter(Params(period_min=10.0, beta=2.0))
        for sample in (0.0, 1.0, 0.0):
            cancel_filter.update(sample)
        alpha_dx = 2.0 * math.pi / (4.0 * math.pi + 10.0)
        self.assertAlmostEqual(
            cancel_filter.smoothed_dx, -(alpha_dx * alpha_dx), delta=1e-15
        )

        responses: dict[float, float] = {}
        for beta_value in (-0.2, 0.0, 0.2, 2.0):
            candidate = OneEuroFilter(Params(period_min=10.0, beta=beta_value))
            candidate.update(0.0)
            responses[beta_value] = candidate.update(1.0)
        self.assertGreater(responses[-0.2], responses[0.0])
        self.assertGreater(responses[0.0], responses[0.2])
        self.assertGreater(responses[0.2], responses[2.0])

        fractional = OneEuroFilter(Params(period_min=2.5, beta=0.05))
        fractional_oracle = _chronological_oracle(INPUT_CLOSE, 2.5, 0.05)
        for bar_index, close_price in enumerate(INPUT_CLOSE):
            self.assertAlmostEqual(
                fractional.update(close_price),
                fractional_oracle[bar_index],
                delta=1e-13,
            )

    def test_mnemonics_metadata_and_descriptor(self) -> None:
        defaults = default_params()
        self.assertEqual(defaults.period_min, 10.0)
        self.assertEqual(defaults.beta, 0.2)
        self.assertIsNone(defaults.bar_component)
        self.assertIsNone(defaults.quote_component)
        self.assertIsNone(defaults.trade_component)
        self.assertEqual(format_number(-0.0), "0")

        self.assertEqual(one_euro_filter_mnemonic(), "oef(10, 0.2)")
        self.assertEqual(
            one_euro_filter_mnemonic(
                Params(
                    period_min=10.0,
                    beta=0.2,
                    bar_component=DEFAULT_BAR_COMPONENT,
                    quote_component=DEFAULT_QUOTE_COMPONENT,
                    trade_component=DEFAULT_TRADE_COMPONENT,
                )
            ),
            "oef(10, 0.2)",
        )
        self.assertEqual(
            one_euro_filter_mnemonic(
                Params(
                    period_min=10.0,
                    beta=0.2,
                    bar_component=BarComponent.MEDIAN,
                )
            ),
            "oef(10, 0.2, hl/2)",
        )
        self.assertEqual(
            one_euro_filter_mnemonic(
                Params(
                    period_min=10.0,
                    beta=0.2,
                    quote_component=QuoteComponent.BID,
                )
            ),
            "oef(10, 0.2, b)",
        )
        self.assertEqual(
            one_euro_filter_mnemonic(
                Params(
                    period_min=10.0,
                    beta=0.2,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "oef(10, 0.2, v)",
        )
        self.assertEqual(
            one_euro_filter_mnemonic(
                Params(
                    period_min=10.0,
                    beta=0.2,
                    bar_component=BarComponent.OPEN,
                    quote_component=QuoteComponent.BID,
                )
            ),
            "oef(10, 0.2, o, b)",
        )
        self.assertEqual(
            one_euro_filter_mnemonic(
                Params(
                    period_min=10.0,
                    beta=0.2,
                    bar_component=BarComponent.HIGH,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "oef(10, 0.2, h, v)",
        )
        self.assertEqual(
            one_euro_filter_mnemonic(
                Params(
                    period_min=10.0,
                    beta=-0.2,
                    quote_component=QuoteComponent.ASK,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "oef(10, -0.2, a, v)",
        )

        indicator = OneEuroFilter.create_default()
        meta = indicator.metadata()
        self.assertEqual(meta.identifier, Identifier.ONE_EURO_FILTER)
        self.assertEqual(meta.mnemonic, "oef(10, 0.2)")
        self.assertEqual(meta.description, "One Euro filter oef(10, 0.2)")
        self.assertEqual(len(meta.outputs), 1)
        self.assertEqual(meta.outputs[0].kind, int(OneEuroFilterOutput.VALUE))
        self.assertEqual(meta.outputs[0].kind, int(Output.VALUE))
        self.assertEqual(meta.outputs[0].shape, Shape.SCALAR)
        self.assertEqual(meta.outputs[0].mnemonic, "oef(10, 0.2)")
        self.assertEqual(
            meta.outputs[0].description, "One Euro filter oef(10, 0.2)"
        )

        descriptor = descriptor_of(Identifier.ONE_EURO_FILTER)
        self.assertIsNotNone(descriptor)
        assert descriptor is not None
        self.assertEqual(descriptor.family, "John Ehlers")
        self.assertEqual(descriptor.adaptivity, Adaptivity.ADAPTIVE)
        self.assertEqual(
            descriptor.input_requirement, InputRequirement.SCALAR_INPUT
        )
        self.assertEqual(descriptor.volume_usage, VolumeUsage.NO_VOLUME)
        self.assertEqual(len(descriptor.outputs), 1)
        self.assertEqual(descriptor.outputs[0].role, Role.SMOOTHER)
        self.assertEqual(descriptor.outputs[0].pane, Pane.PRICE)

    def test_entity_routing_parity(self) -> None:
        base_time = datetime(2025, 1, 1, tzinfo=timezone.utc)
        bar_close = OneEuroFilter.create_default()
        bar_median = OneEuroFilter(
            Params(period_min=10.0, beta=0.2, bar_component=BarComponent.MEDIAN)
        )
        bar_median_ref = OneEuroFilter.create_default()
        scalar_direct = OneEuroFilter.create_default()
        quote_mid = OneEuroFilter.create_default()
        trade_price = OneEuroFilter.create_default()

        for bar_index in range(len(INPUT_CLOSE)):
            stamp = base_time + timedelta(days=bar_index)
            close_price = INPUT_CLOSE[bar_index]
            high_price = INPUT_HIGH[bar_index]
            low_price = INPUT_LOW[bar_index]
            open_price = INPUT_OPEN[bar_index]

            bar = Bar(
                time=stamp,
                open=open_price,
                high=high_price,
                low=low_price,
                close=close_price,
                volume=1000.0,
            )
            scalar = Scalar(time=stamp, value=close_price)
            quote = Quote(
                time=stamp,
                bid_price=close_price,
                ask_price=close_price,
                bid_size=10.0,
                ask_size=10.0,
            )
            trade = Trade(time=stamp, price=close_price, volume=50.0)

            bar_out = bar_close.update_bar(bar)[0]
            scalar_out = scalar_direct.update_scalar(scalar)[0]
            quote_out = quote_mid.update_quote(quote)[0]
            trade_out = trade_price.update_trade(trade)[0]
            assert isinstance(bar_out, Scalar)
            assert isinstance(scalar_out, Scalar)
            assert isinstance(quote_out, Scalar)
            assert isinstance(trade_out, Scalar)

            self.assertCloseOrNaN(
                bar_out.value, EXPECTED_PM10_B0_2[bar_index], FIXTURE_TOLERANCE
            )
            self.assertCloseOrNaN(bar_out.value, scalar_out.value, EXACT_TOLERANCE)
            self.assertCloseOrNaN(
                quote_out.value, scalar_out.value, EXACT_TOLERANCE
            )
            self.assertCloseOrNaN(
                trade_out.value, scalar_out.value, EXACT_TOLERANCE
            )

            bar_med_out = bar_median.update_bar(bar)[0]
            assert isinstance(bar_med_out, Scalar)
            expected_med = bar_median_ref.update(0.5 * (high_price + low_price))
            self.assertCloseOrNaN(
                bar_med_out.value, expected_med, EXACT_TOLERANCE
            )

    def test_validation_nan_passthrough_and_state_preservation(self) -> None:
        for bad_period in (0.0, -1.0, math.nan, math.inf, -math.inf, True, "10"):
            with self.assertRaises(ValueError):
                OneEuroFilter(Params(period_min=bad_period))  # type: ignore[arg-type]
        for bad_beta in (math.nan, math.inf, -math.inf, False, "0.2"):
            with self.assertRaises(ValueError):
                OneEuroFilter(Params(beta=bad_beta))  # type: ignore[arg-type]

        subject = OneEuroFilter(Params(period_min=10.0, beta=0.2))
        for bar_index, close_price in enumerate(INPUT_CLOSE):
            if bar_index in (0, 1, 25, 120):
                snapshot_before = subject.state
                self.assertTrue(math.isnan(subject.update(math.nan)))
                self.assertEqual(subject.state, snapshot_before)
            for bad_sample in (math.inf, -math.inf, True, "100"):
                snapshot_before = subject.state
                with self.assertRaises(ValueError):
                    subject.update(bad_sample)  # type: ignore[arg-type]
                self.assertEqual(subject.state, snapshot_before)
            self.assertCloseOrNaN(
                subject.update(close_price),
                EXPECTED_PM10_B0_2[bar_index],
                FIXTURE_TOLERANCE,
            )

        sharpening = OneEuroFilter(Params(period_min=2.0, beta=-0.2))
        twin = OneEuroFilter(Params(period_min=2.0, beta=-0.2))
        for sample in (100.0, 101.0):
            self.assertEqual(sharpening.update(sample), twin.update(sample))
        snapshot_before_cutoff = sharpening.state
        with self.assertRaises(ValueError):
            sharpening.update(1000.0)
        self.assertEqual(sharpening.state, snapshot_before_cutoff)
        self.assertEqual(sharpening.update(102.0), twin.update(102.0))

    def test_factory_strict_construction(self) -> None:
        default_ind = create_indicator(Identifier.ONE_EURO_FILTER, {})
        self.assertEqual(default_ind.metadata().mnemonic, "oef(10, 0.2)")

        custom_ind = create_indicator(
            Identifier.ONE_EURO_FILTER,
            {"periodMin": 2.0, "beta": 0.0, "barComponent": 5},
        )
        self.assertEqual(custom_ind.metadata().mnemonic, "oef(2, 0, hl/2)")

        for invalid_payload in (
            {"unknown": 1},
            {"periodMin": 10.0, "period_min": 5.0},
            {"periodMin": None},
            {"periodMin": 0.0},
            {"beta": math.nan},
            {"periodMin": True},
        ):
            with self.assertRaises(ValueError):
                create_indicator(Identifier.ONE_EURO_FILTER, invalid_payload)


if __name__ == "__main__":
    unittest.main()
