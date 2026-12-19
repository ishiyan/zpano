"""Unit tests for Ehlers' Fisher Deviation-Scaled Oscillator (FDSO) indicator."""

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
from py.indicators.john_ehlers.fisher_deviation_scaled_oscillator import (
    FisherDeviationScaledOscillator,
    FisherDeviationScaledOscillatorOutput,
    FisherDeviationScaledOscillatorParams,
    Output,
    Params,
    default_params,
    fisher_deviation_scaled_oscillator_mnemonic,
)
from py.indicators.john_ehlers.fisher_deviation_scaled_oscillator.test_testdata import (
    EXPECTED_P1,
    EXPECTED_P2,
    EXPECTED_P3,
    EXPECTED_P4,
    EXPECTED_P5,
    EXPECTED_P8,
    EXPECTED_P9,
    EXPECTED_P10,
    EXPECTED_P14,
    EXPECTED_P20,
    EXPECTED_P30,
    EXPECTED_P40,
    EXPECTED_P41,
    EXPECTED_P60,
    EXPECTED_P80,
    EXPECTED_P100,
    EXPECTED_P200,
    EXPECTED_P249,
    EXPECTED_P250,
    EXPECTED_P251,
    INPUT_CLOSE,
    INPUT_HIGH,
    INPUT_LOW,
    INPUT_OPEN,
)

TOLERANCE: float = 5e-13

REFERENCE_FIXTURES: tuple[tuple[int, list[float]], ...] = (
    (40, EXPECTED_P40),
    (1, EXPECTED_P1),
    (2, EXPECTED_P2),
    (3, EXPECTED_P3),
    (4, EXPECTED_P4),
    (5, EXPECTED_P5),
    (8, EXPECTED_P8),
    (9, EXPECTED_P9),
    (10, EXPECTED_P10),
    (14, EXPECTED_P14),
    (20, EXPECTED_P20),
    (30, EXPECTED_P30),
    (41, EXPECTED_P41),
    (60, EXPECTED_P60),
    (80, EXPECTED_P80),
    (100, EXPECTED_P100),
    (200, EXPECTED_P200),
    (249, EXPECTED_P249),
    (250, EXPECTED_P250),
    (251, EXPECTED_P251),
)


class TestFisherDeviationScaledOscillator(unittest.TestCase):
    """Verifies FisherDeviationScaledOscillator against all 20 fixtures and standards."""

    def assertValueClose(
        self,
        actual: float,
        expected: float,
        tolerance: float = TOLERANCE,
        message: str = "",
    ) -> None:
        if math.isnan(expected):
            self.assertTrue(math.isnan(actual), message or f"expected NaN, got {actual}")
            return
        self.assertTrue(math.isfinite(actual), message or f"expected {expected}, got {actual}")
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

    def test_all_twenty_reference_fixtures(self) -> None:
        self.assertEqual(len(INPUT_CLOSE), 252)
        for period, expected_series in REFERENCE_FIXTURES:
            with self.subTest(period=period):
                indicator = FisherDeviationScaledOscillator(Params(period=period))
                self.assertEqual(indicator.period, period)
                self.assertEqual(indicator.smooth_period, 0.5 * period)
                self.assertEqual(indicator.warmup_bars, period + 1)
                self.assertFalse(indicator.is_primed())
                self.assertTrue(math.isnan(indicator.value))

                expected_nan_prefix = min(period + 1, len(INPUT_CLOSE))
                outputs: list[float] = []
                for index, close_price in enumerate(INPUT_CLOSE):
                    computed = indicator.update(close_price)
                    outputs.append(computed)
                    if index < expected_nan_prefix:
                        self.assertFalse(indicator.is_primed())
                        self.assertTrue(math.isnan(computed))
                        self.assertTrue(math.isnan(indicator.value))
                    else:
                        self.assertTrue(indicator.is_primed())
                        self.assertTrue(math.isfinite(computed))
                        self.assertEqual(indicator.value, computed)
                        self.assertEqual(indicator.output, computed)

                self.assertSeriesClose(outputs, expected_series)

    def test_default_constructor_matches_p40(self) -> None:
        default_indicator = FisherDeviationScaledOscillator.create_default()
        self.assertEqual(default_indicator.period, 40)
        self.assertSeriesClose(
            [default_indicator.update(price) for price in INPUT_CLOSE],
            EXPECTED_P40,
        )

    def test_mnemonics_and_component_combinations(self) -> None:
        self.assertEqual(fisher_deviation_scaled_oscillator_mnemonic(None), "fdso(40)")
        self.assertEqual(fisher_deviation_scaled_oscillator_mnemonic(default_params()), "fdso(40)")
        cases = (
            (
                FisherDeviationScaledOscillatorParams(
                    period=40,
                    bar_component=BarComponent.CLOSE,
                    quote_component=QuoteComponent.MID,
                    trade_component=TradeComponent.PRICE,
                ),
                "fdso(40)",
            ),
            (
                FisherDeviationScaledOscillatorParams(
                    period=14,
                    bar_component=BarComponent.MEDIAN,
                ),
                "fdso(14, hl/2)",
            ),
            (
                FisherDeviationScaledOscillatorParams(
                    period=14,
                    quote_component=QuoteComponent.BID,
                ),
                "fdso(14, b)",
            ),
            (
                FisherDeviationScaledOscillatorParams(
                    period=14,
                    trade_component=TradeComponent.VOLUME,
                ),
                "fdso(14, v)",
            ),
            (
                FisherDeviationScaledOscillatorParams(
                    period=14,
                    bar_component=BarComponent.OPEN,
                    quote_component=QuoteComponent.ASK,
                ),
                "fdso(14, o, a)",
            ),
            (
                FisherDeviationScaledOscillatorParams(
                    period=14,
                    bar_component=BarComponent.TYPICAL,
                    trade_component=TradeComponent.VOLUME,
                ),
                "fdso(14, hlc/3, v)",
            ),
            (
                FisherDeviationScaledOscillatorParams(
                    period=14,
                    quote_component=QuoteComponent.WEIGHTED_MID,
                    trade_component=TradeComponent.VOLUME,
                ),
                "fdso(14, (bas+abs)/(bs+as), v)",
            ),
            (
                FisherDeviationScaledOscillatorParams(
                    period=14,
                    bar_component=BarComponent.WEIGHTED,
                    quote_component=QuoteComponent.SPREAD_BP,
                    trade_component=TradeComponent.VOLUME,
                ),
                "fdso(14, hlcc/4, spread bp, v)",
            ),
        )
        for params_value, expected_mnemonic in cases:
            with self.subTest(expected=expected_mnemonic):
                self.assertEqual(
                    fisher_deviation_scaled_oscillator_mnemonic(params_value),
                    expected_mnemonic,
                )
                indicator = FisherDeviationScaledOscillator(params_value)
                self.assertEqual(indicator.mnemonic, expected_mnemonic)
                self.assertEqual(
                    indicator.description,
                    f"Fisher Deviation-Scaled Oscillator (FDSO) {expected_mnemonic}",
                )

    def test_metadata_descriptor_and_output_enum(self) -> None:
        self.assertEqual(Output.VALUE, 0)
        self.assertEqual(FisherDeviationScaledOscillatorOutput.VALUE, 0)
        indicator = FisherDeviationScaledOscillator(
            FisherDeviationScaledOscillatorParams(
                period=25,
                bar_component=BarComponent.MEDIAN,
            )
        )
        meta = indicator.metadata()
        self.assertEqual(meta.identifier, Identifier.FISHER_DEVIATION_SCALED_OSCILLATOR)
        self.assertEqual(meta.mnemonic, "fdso(25, hl/2)")
        self.assertEqual(
            meta.description,
            "Fisher Deviation-Scaled Oscillator (FDSO) fdso(25, hl/2)",
        )
        self.assertEqual(len(meta.outputs), 1)
        self.assertEqual(meta.outputs[0].kind, FisherDeviationScaledOscillatorOutput.VALUE)
        self.assertEqual(meta.outputs[0].shape, Shape.SCALAR)
        self.assertEqual(meta.outputs[0].mnemonic, "fdso(25, hl/2)")
        self.assertEqual(
            meta.outputs[0].description,
            "Fisher Deviation-Scaled Oscillator (FDSO) fdso(25, hl/2)",
        )

        desc = descriptor_of(Identifier.FISHER_DEVIATION_SCALED_OSCILLATOR)
        self.assertEqual(desc.family, "John Ehlers")
        self.assertEqual(desc.adaptivity, Adaptivity.ADAPTIVE)
        self.assertEqual(desc.input_requirement, InputRequirement.SCALAR_INPUT)
        self.assertEqual(desc.volume_usage, VolumeUsage.NO_VOLUME)
        self.assertEqual(len(desc.outputs), 1)
        self.assertEqual(desc.outputs[0].kind, 0)
        self.assertEqual(desc.outputs[0].shape, Shape.SCALAR)
        self.assertEqual(desc.outputs[0].role, Role.OSCILLATOR)
        self.assertEqual(desc.outputs[0].pane, Pane.OWN)

    def test_entity_updates_scalar_bar_quote_trade(self) -> None:
        timestamp = datetime(2026, 1, 1, tzinfo=timezone.utc)
        bar_indicator = FisherDeviationScaledOscillator(
            FisherDeviationScaledOscillatorParams(
                period=10,
                bar_component=BarComponent.MEDIAN,
                quote_component=QuoteComponent.ASK,
                trade_component=TradeComponent.VOLUME,
            )
        )
        direct_indicator = FisherDeviationScaledOscillator(
            FisherDeviationScaledOscillatorParams(period=10)
        )
        for index in range(30):
            bar = Bar(
                timestamp,
                INPUT_OPEN[index],
                INPUT_HIGH[index],
                INPUT_LOW[index],
                INPUT_CLOSE[index],
                1000.0 + index,
            )
            bar_out = bar_indicator.update_bar(bar)
            expected = direct_indicator.update(bar.median())
            self.assertEqual(len(bar_out), 1)
            self.assertEqual(bar_out[0].time, timestamp)
            self.assertValueClose(bar_out[0].value, expected)

        scalar_indicator = FisherDeviationScaledOscillator(
            FisherDeviationScaledOscillatorParams(period=5)
        )
        quote_indicator = FisherDeviationScaledOscillator(
            FisherDeviationScaledOscillatorParams(
                period=5,
                quote_component=QuoteComponent.ASK,
            )
        )
        trade_indicator = FisherDeviationScaledOscillator(
            FisherDeviationScaledOscillatorParams(
                period=5,
                trade_component=TradeComponent.VOLUME,
            )
        )
        for index in range(15):
            sample_price = INPUT_CLOSE[index]
            scalar_out = scalar_indicator.update_scalar(Scalar(timestamp, sample_price))
            quote_out = quote_indicator.update_quote(
                Quote(timestamp, sample_price - 0.5, sample_price, 10.0, 20.0)
            )
            trade_out = trade_indicator.update_trade(
                Trade(timestamp, 100.0, sample_price)
            )
            self.assertValueClose(scalar_out[0].value, EXPECTED_P5[index])
            self.assertValueClose(quote_out[0].value, EXPECTED_P5[index])
            self.assertValueClose(trade_out[0].value, EXPECTED_P5[index])

    def test_startup_invariants_zero_rms_affine_nan_and_reset(self) -> None:
        indicator = FisherDeviationScaledOscillator(FisherDeviationScaledOscillatorParams(period=5))
        for sample_price in (10.0, 12.0):
            self.assertTrue(math.isnan(indicator.update(sample_price)))
            self.assertTrue(math.isnan(indicator.state.fisher_filtered) and not indicator.state.fisher_updated)

        self.assertTrue(math.isnan(indicator.update(14.0)))
        self.assertEqual(indicator.state.zeros, 4.0)
        angle = math.sqrt(2.0) * math.pi / 2.5
        pole = math.exp(-angle)
        coeff_c1 = 1.0 - 2.0 * pole * math.cos(angle) + pole * pole
        self.assertAlmostEqual(indicator.state.filtered, coeff_c1 * 4.0 / 2.0, delta=1e-13)
        self.assertAlmostEqual(
            indicator.state.rms,
            abs(indicator.state.filtered) / math.sqrt(5.0),
            delta=1e-13,
        )
        self.assertAlmostEqual(indicator.state.scaled_filtered, math.sqrt(5.0), delta=1e-13)
        self.assertTrue(math.isnan(indicator.state.oscillator))

        # The normalized momentum is bounded by sqrt(P).
        unit_ind = FisherDeviationScaledOscillator(FisherDeviationScaledOscillatorParams(period=1))
        for sample_price in INPUT_CLOSE:
            computed = unit_ind.update(sample_price)
            if not math.isnan(computed) and unit_ind.state.rms != 0.0:
                self.assertAlmostEqual(abs(computed), 0.5 * math.log(3.0), delta=1e-13)

        bound_ind = FisherDeviationScaledOscillator(FisherDeviationScaledOscillatorParams(period=9))
        self.assertEqual(bound_ind.smooth_period, 4.5)
        for sample_price in INPUT_CLOSE:
            computed = bound_ind.update(sample_price)
            if not math.isnan(computed):
                self.assertLessEqual(abs(bound_ind.state.scaled_filtered), 3.0 + 1e-13)

        # Zero-RMS persistent ScaledFilt retention
        zero_guard = FisherDeviationScaledOscillator(FisherDeviationScaledOscillatorParams(period=2))
        for _ in range(4):
            zero_guard.update(10.0)
        zero_guard._scaled = -0.75
        self.assertEqual(zero_guard.update(10.0), 0.5 * math.log(0.625 / 1.375))
        self.assertEqual(zero_guard.state.rms, 0.0)
        self.assertEqual(zero_guard.state.scaled_filtered, -0.75)

        # Scale/offset invariance and sign negation
        baseline = FisherDeviationScaledOscillator(FisherDeviationScaledOscillatorParams(period=14))
        shifted_scaled = FisherDeviationScaledOscillator(FisherDeviationScaledOscillatorParams(period=14))
        negated = FisherDeviationScaledOscillator(FisherDeviationScaledOscillatorParams(period=14))
        base_out = [baseline.update(price) for price in INPUT_CLOSE]
        shifted_out = [shifted_scaled.update(2.5 * price + 500.0) for price in INPUT_CLOSE]
        negated_out = [negated.update(-price) for price in INPUT_CLOSE]
        self.assertSeriesClose(shifted_out, base_out)
        self.assertSeriesClose(negated_out, [-entry for entry in base_out])

        # NaN skip and reset replay
        nan_ind = FisherDeviationScaledOscillator(FisherDeviationScaledOscillatorParams(period=10))
        collected: list[float] = []
        for index, sample_price in enumerate(INPUT_CLOSE):
            if index in (0, 1, 2, 10, 11, 50):
                self.assertTrue(math.isnan(nan_ind.update(math.nan)))
            collected.append(nan_ind.update(sample_price))
        self.assertSeriesClose(collected, EXPECTED_P10)

        nan_ind.reset()
        self.assertFalse(nan_ind.is_primed())
        self.assertEqual(nan_ind.samples_seen, 0)
        self.assertTrue(math.isnan(nan_ind.value))
        self.assertTrue(math.isnan(nan_ind.state.fisher_filtered) and not nan_ind.state.fisher_updated)
        self.assertSeriesClose(
            [nan_ind.update(price) for price in INPUT_CLOSE],
            EXPECTED_P10,
        )

    def test_fisher_holds_at_both_endpoints_and_reenters(self) -> None:
        indicator = FisherDeviationScaledOscillator(Params(period=4))
        for _ in range(6):
            indicator.update(10.0)

        # An exactly zero RMS keeps the manually seeded normalized value.
        indicator._fisher = 0.75
        for scaled in (2.0, -2.0, 3.0, -3.0):
            indicator._scaled = scaled
            self.assertEqual(indicator.update(10.0), 0.75)
            self.assertFalse(indicator.state.fisher_updated)
            self.assertEqual(indicator.state.fisher_filtered, 0.75)
        indicator._scaled = 1.0
        self.assertEqual(indicator.update(10.0), 0.5 * math.log(3.0))
        self.assertTrue(indicator.state.fisher_updated)

        indicator = FisherDeviationScaledOscillator(Params(period=80))
        for price in INPUT_CLOSE[:81]:
            self.assertTrue(math.isnan(indicator.update(price)))
        previous_fisher = indicator.state.fisher_filtered
        self.assertNotEqual(previous_fisher, 0.0)
        self.assertEqual(indicator.update(INPUT_CLOSE[81]), previous_fisher)
        self.assertFalse(indicator.state.fisher_updated)

    def test_invalid_parameters_and_overflow_rejection(self) -> None:
        for bad_period in (True, False, 0, -1, 40.0, 8.5, math.nan, math.inf, 10**300):
            with self.subTest(bad_period=bad_period):
                with self.assertRaises(ValueError):
                    FisherDeviationScaledOscillator(
                        FisherDeviationScaledOscillatorParams(period=bad_period)  # type: ignore[arg-type]
                    )

        indicator = FisherDeviationScaledOscillator.create_default()
        collected = [indicator.update(price) for price in INPUT_CLOSE[:15]]
        for bad_sample in (math.inf, -math.inf, True, False, "100"):
            with self.assertRaises(ValueError):
                indicator.update(bad_sample)  # type: ignore[arg-type]
        collected.extend(indicator.update(price) for price in INPUT_CLOSE[15:])
        self.assertSeriesClose(collected, EXPECTED_P40)

        overflow_diff = FisherDeviationScaledOscillator(
            FisherDeviationScaledOscillatorParams(period=40)
        )
        overflow_diff.update(-1e308)
        overflow_diff.update(0.0)
        with self.assertRaises(ValueError):
            overflow_diff.update(1e308)
        self.assertEqual(overflow_diff.samples_seen, 2)
        overflow_diff.update(-1e308)
        self.assertEqual(overflow_diff.state.zeros, 0.0)

        overflow_rms = FisherDeviationScaledOscillator(
            FisherDeviationScaledOscillatorParams(period=40)
        )
        overflow_rms.update(0.0)
        overflow_rms.update(0.0)
        with self.assertRaises(ValueError):
            overflow_rms.update(1e200)
        self.assertEqual(overflow_rms.samples_seen, 2)
        overflow_rms.update(1.0)
        self.assertEqual(overflow_rms.state.zeros, 1.0)

    def test_factory_creation_and_strict_validation(self) -> None:
        from py.indicators.factory.factory import create_indicator

        default_created = create_indicator(
            Identifier.FISHER_DEVIATION_SCALED_OSCILLATOR, None
        )
        self.assertEqual(default_created.metadata().mnemonic, "fdso(40)")

        custom_created = create_indicator(
            Identifier.FISHER_DEVIATION_SCALED_OSCILLATOR,
            {"period": 14, "barComponent": BarComponent.MEDIAN.value},
        )
        self.assertEqual(custom_created.metadata().mnemonic, "fdso(14, hl/2)")

        for bad_payload in (
            {"unknown": 1},
            {"bar_component": 0, "barComponent": 0},
            {"period": None},
            {"period": 0},
            {"period": 20.5},
            {"period": True},
        ):
            with self.subTest(bad_payload=bad_payload):
                with self.assertRaises(ValueError):
                    create_indicator(
                        Identifier.FISHER_DEVIATION_SCALED_OSCILLATOR, bad_payload
                    )


if __name__ == "__main__":
    unittest.main()
