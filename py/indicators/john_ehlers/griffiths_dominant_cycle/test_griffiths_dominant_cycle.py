"""Tests for Ehlers' Griffiths Dominant Cycle indicator."""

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
from py.indicators.core.outputs.shape import Shape
from py.indicators.core.pane import Pane
from py.indicators.core.role import Role
from py.indicators.core.volume_usage import VolumeUsage
from py.indicators.factory.factory import create_indicator
from py.indicators.john_ehlers.griffiths_dominant_cycle import (
    GriffithsDominantCycle,
    GriffithsDominantCycleOutput,
    GriffithsDominantCycleParams,
    default_params,
    griffiths_dominant_cycle_mnemonic,
    test_testdata as data,
)

FIXTURE_TOLERANCE = 2e-13

REFERENCE_CASES: tuple[
    tuple[
        str,
        GriffithsDominantCycleParams,
        list[float],
    ],
    ...,
] = (
    (
        "LB10_UB40_L40",
        GriffithsDominantCycleParams(lower_bound=10, upper_bound=40, length=40),
        data.EXPECTED_LB10_UB40_L40_DC,
    ),
    (
        "LB10_UB40_L54",
        GriffithsDominantCycleParams(lower_bound=10, upper_bound=40, length=54),
        data.EXPECTED_LB10_UB40_L54_DC,
    ),
    (
        "LB18_UB40_L40",
        GriffithsDominantCycleParams(lower_bound=18, upper_bound=40, length=40),
        data.EXPECTED_LB18_UB40_L40_DC,
    ),
    (
        "LB18_UB40_L80",
        GriffithsDominantCycleParams(lower_bound=18, upper_bound=40, length=80),
        data.EXPECTED_LB18_UB40_L80_DC,
    ),
    (
        "LB12_UB24_L24",
        GriffithsDominantCycleParams(lower_bound=12, upper_bound=24, length=24),
        data.EXPECTED_LB12_UB24_L24_DC,
    ),
    (
        "LB9_UB18_L18",
        GriffithsDominantCycleParams(lower_bound=9, upper_bound=18, length=18),
        data.EXPECTED_LB9_UB18_L18_DC,
    ),
    (
        "LB9_UB99_L99",
        GriffithsDominantCycleParams(lower_bound=9, upper_bound=99, length=99),
        data.EXPECTED_LB9_UB99_L99_DC,
    ),
    (
        "LB24_UB60_L60",
        GriffithsDominantCycleParams(lower_bound=24, upper_bound=60, length=60),
        data.EXPECTED_LB24_UB60_L60_DC,
    ),
)


class TestGriffithsDominantCycle(unittest.TestCase):
    """Verify GriffithsDominantCycle parity, metadata, routing, and edge cases."""

    def _assert_close_or_nan(
        self, actual: float, expected: float, context: str = ""
    ) -> None:
        if math.isnan(expected):
            self.assertTrue(math.isnan(actual), f"{context}: expected NaN, got {actual}")
        else:
            self.assertAlmostEqual(
                actual, expected, delta=FIXTURE_TOLERANCE, msg=context
            )

    def test_reference_fixtures(self) -> None:
        self.assertEqual(len(data.INPUT_CLOSE), 252)
        for case_name, params, expected_dc in REFERENCE_CASES:
            with self.subTest(case=case_name):
                indicator = GriffithsDominantCycle(params)
                prime_count = max(4, params.length)
                previous_internal_cycle = 0.0
                for bar_index, price in enumerate(data.INPUT_CLOSE):
                    result = indicator.update(price)
                    self.assertEqual(
                        indicator.is_primed(), bar_index + 1 >= prime_count
                    )
                    self._assert_close_or_nan(
                        result,
                        expected_dc[bar_index],
                        f"{case_name}[{bar_index}]",
                    )
                    self._assert_close_or_nan(
                        indicator.value,
                        expected_dc[bar_index],
                        f"{case_name}[{bar_index}] stored",
                    )
                    current_internal_cycle = indicator.state.cycle
                    self.assertLessEqual(
                        abs(current_internal_cycle - previous_internal_cycle),
                        2.0 + 1e-15,
                    )
                    previous_internal_cycle = current_internal_cycle

                snapshot = indicator.state
                self.assertEqual(snapshot.accepted_samples, 252)
                self.assertEqual(len(snapshot.coefficients), params.length + 1)
                self.assertEqual(snapshot.coefficients[0], 0.0)
                self.assertEqual(snapshot.coefficients[params.length], 0.0)
                self.assertEqual(
                    len(snapshot.power),
                    params.upper_bound - params.lower_bound + 1,
                )

    def test_mnemonics_metadata_and_descriptor(self) -> None:
        self.assertEqual(default_params().lower_bound, 18)
        self.assertEqual(default_params().upper_bound, 40)
        self.assertEqual(default_params().length, 40)
        self.assertEqual(griffiths_dominant_cycle_mnemonic(), "gdc(18, 40, 40)")

        mnemonic_cases = (
            (GriffithsDominantCycleParams(), "gdc(18, 40, 40)"),
            (
                GriffithsDominantCycleParams(bar_component=BarComponent.MEDIAN),
                "gdc(18, 40, 40, hl/2)",
            ),
            (
                GriffithsDominantCycleParams(quote_component=QuoteComponent.BID),
                "gdc(18, 40, 40, b)",
            ),
            (
                GriffithsDominantCycleParams(trade_component=TradeComponent.VOLUME),
                "gdc(18, 40, 40, v)",
            ),
            (
                GriffithsDominantCycleParams(
                    bar_component=BarComponent.OPEN,
                    quote_component=QuoteComponent.BID,
                ),
                "gdc(18, 40, 40, o, b)",
            ),
            (
                GriffithsDominantCycleParams(
                    bar_component=BarComponent.HIGH,
                    trade_component=TradeComponent.VOLUME,
                ),
                "gdc(18, 40, 40, h, v)",
            ),
            (
                GriffithsDominantCycleParams(
                    quote_component=QuoteComponent.ASK,
                    trade_component=TradeComponent.VOLUME,
                ),
                "gdc(18, 40, 40, a, v)",
            ),
        )
        for params, expected_mnemonic in mnemonic_cases:
            with self.subTest(expected=expected_mnemonic):
                instance = GriffithsDominantCycle.create(params)
                self.assertEqual(instance.mnemonic, expected_mnemonic)
                self.assertEqual(
                    instance.description,
                    f"Griffiths dominant cycle {expected_mnemonic}",
                )

        default_ind = GriffithsDominantCycle.create_default()
        self.assertEqual(default_ind.lower_bound, 18)
        self.assertEqual(default_ind.upper_bound, 40)
        self.assertEqual(default_ind.length, 40)
        self.assertEqual(default_ind.warmup_bars, 39)

        meta = default_ind.metadata()
        self.assertEqual(meta.identifier, Identifier.GRIFFITHS_DOMINANT_CYCLE)
        self.assertEqual(meta.mnemonic, "gdc(18, 40, 40)")
        self.assertEqual(meta.description, "Griffiths dominant cycle gdc(18, 40, 40)")
        self.assertEqual(len(meta.outputs), 1)
        self.assertEqual(meta.outputs[0].kind, int(GriffithsDominantCycleOutput.VALUE))
        self.assertEqual(meta.outputs[0].shape, Shape.SCALAR)
        self.assertEqual(meta.outputs[0].mnemonic, "gdc(18, 40, 40)")
        self.assertEqual(
            meta.outputs[0].description,
            "Griffiths dominant cycle gdc(18, 40, 40)",
        )

        descriptor = descriptor_of(Identifier.GRIFFITHS_DOMINANT_CYCLE)
        self.assertIsNotNone(descriptor)
        assert descriptor is not None
        self.assertEqual(descriptor.family, "John Ehlers")
        self.assertEqual(descriptor.adaptivity, Adaptivity.ADAPTIVE)
        self.assertEqual(descriptor.input_requirement, InputRequirement.SCALAR_INPUT)
        self.assertEqual(descriptor.volume_usage, VolumeUsage.NO_VOLUME)
        self.assertEqual(len(descriptor.outputs), 1)
        self.assertEqual(descriptor.outputs[0].role, Role.CYCLE_PERIOD)
        self.assertEqual(descriptor.outputs[0].pane, Pane.OWN)

    def test_entity_routing(self) -> None:
        scalar_ind = GriffithsDominantCycle.create_default()
        bar_close_ind = GriffithsDominantCycle.create_default()
        bar_median_ind = GriffithsDominantCycle(
            GriffithsDominantCycleParams(bar_component=BarComponent.MEDIAN)
        )
        median_direct = GriffithsDominantCycle.create_default()
        quote_ind = GriffithsDominantCycle.create_default()
        trade_ind = GriffithsDominantCycle.create_default()

        base_time = datetime.datetime(2025, 1, 1, tzinfo=datetime.timezone.utc)
        for bar_index in range(60):
            stamp = base_time + datetime.timedelta(days=bar_index)
            close_price = data.INPUT_CLOSE[bar_index]
            open_price = data.INPUT_OPEN[bar_index]
            high_price = data.INPUT_HIGH[bar_index]
            low_price = data.INPUT_LOW[bar_index]

            bar = Bar(stamp, open_price, high_price, low_price, close_price, 1000.0)
            scalar_out = scalar_ind.update_scalar(Scalar(stamp, close_price))
            bar_out = bar_close_ind.update_bar(bar)
            quote_out = quote_ind.update_quote(
                Quote(stamp, close_price - 0.5, close_price + 0.5, 10.0, 10.0)
            )
            trade_out = trade_ind.update_trade(Trade(stamp, close_price, 50.0))

            self._assert_close_or_nan(scalar_out[0].value, bar_out[0].value)
            self._assert_close_or_nan(scalar_out[0].value, quote_out[0].value)
            self._assert_close_or_nan(scalar_out[0].value, trade_out[0].value)
            self.assertEqual(scalar_out[0].time, stamp)

            bar_median_out = bar_median_ind.update_bar(bar)
            expected_median = median_direct.update((high_price + low_price) / 2.0)
            self._assert_close_or_nan(bar_median_out[0].value, expected_median)

    def test_priming_ties_boundary_nan_inf_reset_and_validation(self) -> None:
        short_ind = GriffithsDominantCycle(
            GriffithsDominantCycleParams(lower_bound=18, upper_bound=40, length=2)
        )
        for step in range(1, 15):
            output_value = short_ind.update(100.0)
            self.assertEqual(short_ind.state.signal, 0.0)
            self.assertEqual(short_ind.is_primed(), step >= 4)
            self.assertEqual(short_ind.state.cycle, float(min(2 * step, 18)))
            if step < 4:
                self.assertTrue(math.isnan(output_value))
            else:
                self.assertEqual(output_value, float(min(2 * step, 18)))

        boundary_ind = GriffithsDominantCycle(
            GriffithsDominantCycleParams(lower_bound=9, upper_bound=200, length=200)
        )
        for step in range(210):
            synthetic = 100.0 + math.sin(2.0 * math.pi * step / 30.0)
            result = boundary_ind.update(synthetic)
            if step + 1 < 200:
                self.assertTrue(math.isnan(result))
            else:
                self.assertTrue(math.isfinite(result))

        subject = GriffithsDominantCycle.create_default()
        clean = GriffithsDominantCycle.create_default()
        for price in data.INPUT_CLOSE[:60]:
            before = subject.state
            missing = subject.update(math.nan)
            self.assertEqual(subject.state, before)
            self.assertTrue(math.isnan(missing))
            actual = subject.update(price)
            expected = clean.update(price)
            self._assert_close_or_nan(actual, expected)

        saved_state = subject.state
        for bad_sample in (math.inf, -math.inf):
            with self.assertRaises(ValueError):
                subject.update(bad_sample)
            self.assertEqual(subject.state, saved_state)

        overflow_ind = GriffithsDominantCycle.create_default()
        for price in (0.0, 0.0, -1e308):
            overflow_ind.update(price)
        overflow_before = overflow_ind.state
        with self.assertRaises(ValueError):
            overflow_ind.update(1e308)
        self.assertEqual(overflow_ind.state, overflow_before)

        subject.reset()
        fresh = GriffithsDominantCycle.create_default()
        self.assertEqual(subject.state, fresh.state)
        for price in data.INPUT_CLOSE[:50]:
            self._assert_close_or_nan(subject.update(price), fresh.update(price))

        for bad_params in (
            GriffithsDominantCycleParams(lower_bound=2, upper_bound=40, length=40),
            GriffithsDominantCycleParams(lower_bound=200, upper_bound=200, length=40),
            GriffithsDominantCycleParams(lower_bound=40, upper_bound=40, length=40),
            GriffithsDominantCycleParams(lower_bound=41, upper_bound=40, length=40),
            GriffithsDominantCycleParams(lower_bound=18, upper_bound=201, length=40),
            GriffithsDominantCycleParams(lower_bound=18, upper_bound=40, length=1),
            GriffithsDominantCycleParams(lower_bound=18, upper_bound=40, length=201),
            GriffithsDominantCycleParams(lower_bound=True, upper_bound=40, length=40),  # type: ignore[arg-type]
        ):
            with self.assertRaises(ValueError):
                GriffithsDominantCycle(bad_params)

    def test_factory_registration(self) -> None:
        default_ind = create_indicator(Identifier.GRIFFITHS_DOMINANT_CYCLE)
        self.assertEqual(default_ind.metadata().mnemonic, "gdc(18, 40, 40)")

        custom_ind = create_indicator(
            Identifier.GRIFFITHS_DOMINANT_CYCLE,
            {
                "lowerBound": 12,
                "upperBound": 24,
                "length": 24,
                "barComponent": int(BarComponent.MEDIAN),
            },
        )
        self.assertEqual(custom_ind.metadata().mnemonic, "gdc(12, 24, 24, hl/2)")

        for bad_dict in (
            {"unknownKey": 1},
            {"lowerBound": None},
            {"lowerBound": 2},
            {"upperBound": 201},
            {"lowerBound": 18, "lower_bound": 18},
            {"length": 1.5},
            {"length": True},
        ):
            with self.assertRaises(ValueError):
                create_indicator(Identifier.GRIFFITHS_DOMINANT_CYCLE, bad_dict)


if __name__ == "__main__":
    unittest.main()
