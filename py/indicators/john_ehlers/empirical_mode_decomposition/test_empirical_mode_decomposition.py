"""Tests for Ehlers' Empirical Mode Decomposition."""

from __future__ import annotations

import datetime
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
from py.indicators.john_ehlers.empirical_mode_decomposition import (
    EmpiricalModeDecomposition,
    EmpiricalModeDecompositionOutput,
    EmpiricalModeDecompositionParams,
    default_params,
    empirical_mode_decomposition_average_peak_mnemonic,
    empirical_mode_decomposition_average_valley_mnemonic,
    empirical_mode_decomposition_fraction_average_peak_mnemonic,
    empirical_mode_decomposition_fraction_average_valley_mnemonic,
    empirical_mode_decomposition_mnemonic,
    format_number,
    test_testdata as data,
)

FIXTURE_TOLERANCE = 5e-13

REFERENCE_CASES: tuple[
    tuple[
        str,
        EmpiricalModeDecompositionParams,
        list[float],
        list[float],
        list[float],
        list[float],
        list[float],
    ],
    ...,
] = (
    (
        "P20_D0_5_F0_1",
        EmpiricalModeDecompositionParams(20, 0.5, 0.1),
        data.EXPECTED_P20_D0_5_F0_1_TREND,
        data.EXPECTED_P20_D0_5_F0_1_AVGPEAK,
        data.EXPECTED_P20_D0_5_F0_1_FRACTALABGPEAK,
        data.EXPECTED_P20_D0_5_F0_1_AVGVALLEY,
        data.EXPECTED_P20_D0_5_F0_1_FRACTALAVHVALLEY,
    ),
    (
        "P20_D0_5_F0_25",
        EmpiricalModeDecompositionParams(20, 0.5, 0.25),
        data.EXPECTED_P20_D0_5_F0_25_TREND,
        data.EXPECTED_P20_D0_5_F0_25_AVGPEAK,
        data.EXPECTED_P20_D0_5_F0_25_FRACTALABGPEAK,
        data.EXPECTED_P20_D0_5_F0_25_AVGVALLEY,
        data.EXPECTED_P20_D0_5_F0_25_FRACTALAVHVALLEY,
    ),
    (
        "P20_D0_1_F0_1",
        EmpiricalModeDecompositionParams(20, 0.1, 0.1),
        data.EXPECTED_P20_D0_1_F0_1_TREND,
        data.EXPECTED_P20_D0_1_F0_1_AVGPEAK,
        data.EXPECTED_P20_D0_1_F0_1_FRACTALABGPEAK,
        data.EXPECTED_P20_D0_1_F0_1_AVGVALLEY,
        data.EXPECTED_P20_D0_1_F0_1_FRACTALAVHVALLEY,
    ),
    (
        "P20_D0_25_F0_1",
        EmpiricalModeDecompositionParams(20, 0.25, 0.1),
        data.EXPECTED_P20_D0_25_F0_1_TREND,
        data.EXPECTED_P20_D0_25_F0_1_AVGPEAK,
        data.EXPECTED_P20_D0_25_F0_1_FRACTALABGPEAK,
        data.EXPECTED_P20_D0_25_F0_1_AVGVALLEY,
        data.EXPECTED_P20_D0_25_F0_1_FRACTALAVHVALLEY,
    ),
    (
        "P20_D1_F0_1",
        EmpiricalModeDecompositionParams(20, 1.0, 0.1),
        data.EXPECTED_P20_D1_F0_1_TREND,
        data.EXPECTED_P20_D1_F0_1_AVGPEAK,
        data.EXPECTED_P20_D1_F0_1_FRACTALABGPEAK,
        data.EXPECTED_P20_D1_F0_1_AVGVALLEY,
        data.EXPECTED_P20_D1_F0_1_FRACTALAVHVALLEY,
    ),
    (
        "P3_D0_25_F0_1",
        EmpiricalModeDecompositionParams(3, 0.25, 0.1),
        data.EXPECTED_P3_D0_25_F0_1_TREND,
        data.EXPECTED_P3_D0_25_F0_1_AVGPEAK,
        data.EXPECTED_P3_D0_25_F0_1_FRACTALABGPEAK,
        data.EXPECTED_P3_D0_25_F0_1_AVGVALLEY,
        data.EXPECTED_P3_D0_25_F0_1_FRACTALAVHVALLEY,
    ),
    (
        "P10_D0_5_F0_1",
        EmpiricalModeDecompositionParams(10, 0.5, 0.1),
        data.EXPECTED_P10_D0_5_F0_1_TREND,
        data.EXPECTED_P10_D0_5_F0_1_AVGPEAK,
        data.EXPECTED_P10_D0_5_F0_1_FRACTALABGPEAK,
        data.EXPECTED_P10_D0_5_F0_1_AVGVALLEY,
        data.EXPECTED_P10_D0_5_F0_1_FRACTALAVHVALLEY,
    ),
    (
        "P21_D0_5_F0_1",
        EmpiricalModeDecompositionParams(21, 0.5, 0.1),
        data.EXPECTED_P21_D0_5_F0_1_TREND,
        data.EXPECTED_P21_D0_5_F0_1_AVGPEAK,
        data.EXPECTED_P21_D0_5_F0_1_FRACTALABGPEAK,
        data.EXPECTED_P21_D0_5_F0_1_AVGVALLEY,
        data.EXPECTED_P21_D0_5_F0_1_FRACTALAVHVALLEY,
    ),
    (
        "P25_D0_5_F0_1",
        EmpiricalModeDecompositionParams(25, 0.5, 0.1),
        data.EXPECTED_P25_D0_5_F0_1_TREND,
        data.EXPECTED_P25_D0_5_F0_1_AVGPEAK,
        data.EXPECTED_P25_D0_5_F0_1_FRACTALABGPEAK,
        data.EXPECTED_P25_D0_5_F0_1_AVGVALLEY,
        data.EXPECTED_P25_D0_5_F0_1_FRACTALAVHVALLEY,
    ),
    (
        "P40_D0_5_F0_1",
        EmpiricalModeDecompositionParams(40, 0.5, 0.1),
        data.EXPECTED_P40_D0_5_F0_1_TREND,
        data.EXPECTED_P40_D0_5_F0_1_AVGPEAK,
        data.EXPECTED_P40_D0_5_F0_1_FRACTALABGPEAK,
        data.EXPECTED_P40_D0_5_F0_1_AVGVALLEY,
        data.EXPECTED_P40_D0_5_F0_1_FRACTALAVHVALLEY,
    ),
    (
        "P126_D0_5_F0_1",
        EmpiricalModeDecompositionParams(126, 0.5, 0.1),
        data.EXPECTED_P126_D0_5_F0_1_TREND,
        data.EXPECTED_P126_D0_5_F0_1_AVGPEAK,
        data.EXPECTED_P126_D0_5_F0_1_FRACTALABGPEAK,
        data.EXPECTED_P126_D0_5_F0_1_AVGVALLEY,
        data.EXPECTED_P126_D0_5_F0_1_FRACTALAVHVALLEY,
    ),
    (
        "P127_D0_5_F0_1",
        EmpiricalModeDecompositionParams(127, 0.5, 0.1),
        data.EXPECTED_P127_D0_5_F0_1_TREND,
        data.EXPECTED_P127_D0_5_F0_1_AVGPEAK,
        data.EXPECTED_P127_D0_5_F0_1_FRACTALABGPEAK,
        data.EXPECTED_P127_D0_5_F0_1_AVGVALLEY,
        data.EXPECTED_P127_D0_5_F0_1_FRACTALAVHVALLEY,
    ),
    (
        "P20_D0_5_F0",
        EmpiricalModeDecompositionParams(20, 0.5, 0.0),
        data.EXPECTED_P20_D0_5_F0_TREND,
        data.EXPECTED_P20_D0_5_F0_AVGPEAK,
        data.EXPECTED_P20_D0_5_F0_FRACTALABGPEAK,
        data.EXPECTED_P20_D0_5_F0_AVGVALLEY,
        data.EXPECTED_P20_D0_5_F0_FRACTALAVHVALLEY,
    ),
    (
        "P20_D0_5_F1",
        EmpiricalModeDecompositionParams(20, 0.5, 1.0),
        data.EXPECTED_P20_D0_5_F1_TREND,
        data.EXPECTED_P20_D0_5_F1_AVGPEAK,
        data.EXPECTED_P20_D0_5_F1_FRACTALABGPEAK,
        data.EXPECTED_P20_D0_5_F1_AVGVALLEY,
        data.EXPECTED_P20_D0_5_F1_FRACTALAVHVALLEY,
    ),
    (
        "P20_D0_01_F0_1",
        EmpiricalModeDecompositionParams(20, 0.01, 0.1),
        data.EXPECTED_P20_D0_01_F0_1_TREND,
        data.EXPECTED_P20_D0_01_F0_1_AVGPEAK,
        data.EXPECTED_P20_D0_01_F0_1_FRACTALABGPEAK,
        data.EXPECTED_P20_D0_01_F0_1_AVGVALLEY,
        data.EXPECTED_P20_D0_01_F0_1_FRACTALAVHVALLEY,
    ),
    (
        "P4_D0_49_F0_1",
        EmpiricalModeDecompositionParams(4, 0.49, 0.1),
        data.EXPECTED_P4_D0_49_F0_1_TREND,
        data.EXPECTED_P4_D0_49_F0_1_AVGPEAK,
        data.EXPECTED_P4_D0_49_F0_1_FRACTALABGPEAK,
        data.EXPECTED_P4_D0_49_F0_1_AVGVALLEY,
        data.EXPECTED_P4_D0_49_F0_1_FRACTALAVHVALLEY,
    ),
)


class TestEmpiricalModeDecomposition(unittest.TestCase):
    """Tests for EmpiricalModeDecomposition."""

    def _assert_output_equal(
        self,
        actual: object,
        expected: object,
    ) -> None:
        assert isinstance(actual, tuple) and isinstance(expected, tuple)
        self.assertEqual(len(actual), len(expected))
        for actual_item, expected_item in zip(actual, expected):
            if math.isnan(expected_item):
                self.assertTrue(math.isnan(actual_item))
            else:
                self.assertEqual(actual_item, expected_item)

    def _assert_series_element(
        self,
        actual: float,
        expected: float,
        case_name: str,
        field_name: str,
        index: int,
    ) -> None:
        if math.isnan(expected):
            self.assertTrue(
                math.isnan(actual),
                f"{case_name} {field_name}[{index}]: expected NaN, got {actual}",
            )
        else:
            self.assertAlmostEqual(
                actual,
                expected,
                delta=FIXTURE_TOLERANCE,
                msg=f"{case_name} {field_name}[{index}]",
            )

    def test_reference_fixtures(self) -> None:
        self.assertEqual(len(data.INPUT_CLOSE), 252)
        for (
            case_name,
            params,
            expected_trend,
            expected_avg_peak,
            expected_fraction_peak,
            expected_avg_valley,
            expected_fraction_valley,
        ) in REFERENCE_CASES:
            with self.subTest(case=case_name):
                indicator = EmpiricalModeDecomposition(params)
                self.assertFalse(indicator.is_primed())
                expected_warmup = max(2 * params.period, 50) - 1
                self.assertEqual(indicator.warmup_bars, expected_warmup)
                for index, close in enumerate(data.INPUT_CLOSE):
                    computed = indicator.update(close)
                    self._assert_series_element(
                        computed.trend,
                        expected_trend[index],
                        case_name,
                        "trend",
                        index,
                    )
                    self._assert_series_element(
                        computed.average_peak,
                        expected_avg_peak[index],
                        case_name,
                        "average_peak",
                        index,
                    )
                    self._assert_series_element(
                        computed.fraction_average_peak,
                        expected_fraction_peak[index],
                        case_name,
                        "fraction_average_peak",
                        index,
                    )
                    self._assert_series_element(
                        computed.average_valley,
                        expected_avg_valley[index],
                        case_name,
                        "average_valley",
                        index,
                    )
                    self._assert_series_element(
                        computed.fraction_average_valley,
                        expected_fraction_valley[index],
                        case_name,
                        "fraction_average_valley",
                        index,
                    )
                    self.assertEqual(
                        indicator.is_primed(),
                        index >= expected_warmup,
                    )

    def test_parameter_validation(self) -> None:
        invalid_cases = [
            EmpiricalModeDecompositionParams(period=2),
            EmpiricalModeDecompositionParams(period=0),
            EmpiricalModeDecompositionParams(period=-5),
            EmpiricalModeDecompositionParams(period=True),  # type: ignore[arg-type]
            EmpiricalModeDecompositionParams(period=20.0),  # type: ignore[arg-type]
            EmpiricalModeDecompositionParams(period=20, delta=0.0),
            EmpiricalModeDecompositionParams(period=20, delta=-0.1),
            EmpiricalModeDecompositionParams(period=20, delta=2.5),
            EmpiricalModeDecompositionParams(period=20, delta=3.0),
            EmpiricalModeDecompositionParams(period=20, delta=1e-30),
            EmpiricalModeDecompositionParams(period=20, delta=math.nan),
            EmpiricalModeDecompositionParams(period=20, delta=math.inf),
            EmpiricalModeDecompositionParams(period=20, delta=True),  # type: ignore[arg-type]
            EmpiricalModeDecompositionParams(period=20, fraction=-0.01),
            EmpiricalModeDecompositionParams(period=20, fraction=1.01),
            EmpiricalModeDecompositionParams(period=20, fraction=math.nan),
            EmpiricalModeDecompositionParams(period=20, fraction=math.inf),
            EmpiricalModeDecompositionParams(period=20, fraction=False),  # type: ignore[arg-type]
        ]
        for params in invalid_cases:
            with self.assertRaises(ValueError):
                EmpiricalModeDecomposition(params)

    def test_nan_skipping_and_invalid_sample_guards(self) -> None:
        baseline = EmpiricalModeDecomposition.create_default()
        tested = EmpiricalModeDecomposition.create_default()

        for index, close in enumerate(data.INPUT_CLOSE[:60]):
            expected = baseline.update(close)
            actual = tested.update(close)
            self._assert_output_equal(actual, expected)
            if index in (0, 1, 15, 39, 49):
                previous_output = tested.output
                previous_state = tested.state
                skipped = tested.update(math.nan)
                self.assertTrue(all(math.isnan(component) for component in skipped))
                self._assert_output_equal(tested.output, previous_output)
                self.assertEqual(tested.state, previous_state)
                with self.assertRaises(ValueError):
                    tested.update(math.inf)
                with self.assertRaises(ValueError):
                    tested.update(-math.inf)
                with self.assertRaises(ValueError):
                    tested.update(True)  # type: ignore[arg-type]
                self._assert_output_equal(tested.output, previous_output)
                self.assertEqual(tested.state, previous_state)

    def test_reset_restores_initial_state(self) -> None:
        indicator = EmpiricalModeDecomposition.create_default()
        first_run = [indicator.update(close) for close in data.INPUT_CLOSE[:80]]
        self.assertTrue(indicator.is_primed())
        indicator.reset()
        self.assertFalse(indicator.is_primed())
        self.assertEqual(indicator.samples_seen, 0)
        self.assertTrue(all(math.isnan(component) for component in indicator.output))
        second_run = [indicator.update(close) for close in data.INPUT_CLOSE[:80]]
        for actual_item, expected_item in zip(first_run, second_run):
            self._assert_output_equal(actual_item, expected_item)

    def test_mnemonics_metadata_and_descriptor(self) -> None:
        self.assertEqual(format_number(-0.0), "0")
        self.assertEqual(
            empirical_mode_decomposition_mnemonic(),
            "emd(20, 0.5, 0.1)",
        )
        self.assertEqual(
            empirical_mode_decomposition_average_peak_mnemonic(),
            "emd-avgpeak(20, 0.5, 0.1)",
        )
        self.assertEqual(
            empirical_mode_decomposition_fraction_average_peak_mnemonic(),
            "emd-fpeak(20, 0.5, 0.1)",
        )
        self.assertEqual(
            empirical_mode_decomposition_average_valley_mnemonic(),
            "emd-avgvalley(20, 0.5, 0.1)",
        )
        self.assertEqual(
            empirical_mode_decomposition_fraction_average_valley_mnemonic(),
            "emd-fvalley(20, 0.5, 0.1)",
        )

        component_cases = [
            (EmpiricalModeDecompositionParams(), "emd(20, 0.5, 0.1)"),
            (
                EmpiricalModeDecompositionParams(
                    bar_component=DEFAULT_BAR_COMPONENT,
                    quote_component=DEFAULT_QUOTE_COMPONENT,
                    trade_component=DEFAULT_TRADE_COMPONENT,
                ),
                "emd(20, 0.5, 0.1)",
            ),
            (
                EmpiricalModeDecompositionParams(bar_component=BarComponent.MEDIAN),
                "emd(20, 0.5, 0.1, hl/2)",
            ),
            (
                EmpiricalModeDecompositionParams(quote_component=QuoteComponent.BID),
                "emd(20, 0.5, 0.1, b)",
            ),
            (
                EmpiricalModeDecompositionParams(trade_component=TradeComponent.VOLUME),
                "emd(20, 0.5, 0.1, v)",
            ),
            (
                EmpiricalModeDecompositionParams(
                    bar_component=BarComponent.OPEN,
                    quote_component=QuoteComponent.ASK,
                ),
                "emd(20, 0.5, 0.1, o, a)",
            ),
            (
                EmpiricalModeDecompositionParams(
                    bar_component=BarComponent.HIGH,
                    quote_component=QuoteComponent.WEIGHTED,
                    trade_component=TradeComponent.VOLUME,
                ),
                "emd(20, 0.5, 0.1, h, (bbs+aas)/(bs+as), v)",
            ),
        ]
        for params, expected in component_cases:
            with self.subTest(expected=expected):
                self.assertEqual(
                    empirical_mode_decomposition_mnemonic(params),
                    expected,
                )

        indicator = EmpiricalModeDecomposition.create_default()
        meta = indicator.metadata()
        self.assertEqual(meta.identifier, Identifier.EMPIRICAL_MODE_DECOMPOSITION)
        self.assertEqual(meta.mnemonic, "emd(20, 0.5, 0.1)")
        self.assertEqual(
            meta.description,
            "Empirical Mode Decomposition emd(20, 0.5, 0.1)",
        )
        self.assertEqual(len(meta.outputs), 5)
        self.assertEqual(meta.outputs[EmpiricalModeDecompositionOutput.TREND].shape, Shape.SCALAR)
        self.assertEqual(
            meta.outputs[EmpiricalModeDecompositionOutput.TREND].mnemonic,
            "emd(20, 0.5, 0.1)",
        )
        self.assertEqual(
            meta.outputs[EmpiricalModeDecompositionOutput.AVERAGE_PEAK].mnemonic,
            "emd-avgpeak(20, 0.5, 0.1)",
        )
        self.assertEqual(
            meta.outputs[EmpiricalModeDecompositionOutput.FRACTION_AVERAGE_PEAK].mnemonic,
            "emd-fpeak(20, 0.5, 0.1)",
        )
        self.assertEqual(
            meta.outputs[EmpiricalModeDecompositionOutput.AVERAGE_VALLEY].mnemonic,
            "emd-avgvalley(20, 0.5, 0.1)",
        )
        self.assertEqual(
            meta.outputs[EmpiricalModeDecompositionOutput.FRACTION_AVERAGE_VALLEY].mnemonic,
            "emd-fvalley(20, 0.5, 0.1)",
        )

        descriptor = descriptor_of(Identifier.EMPIRICAL_MODE_DECOMPOSITION)
        self.assertIsNotNone(descriptor)
        assert descriptor is not None
        self.assertEqual(descriptor.family, "John Ehlers")
        self.assertEqual(descriptor.adaptivity, Adaptivity.STATIC)
        self.assertEqual(descriptor.input_requirement, InputRequirement.SCALAR_INPUT)
        self.assertEqual(descriptor.volume_usage, VolumeUsage.NO_VOLUME)
        self.assertEqual(len(descriptor.outputs), 5)
        self.assertEqual(descriptor.outputs[0].role, Role.OSCILLATOR)
        self.assertEqual(descriptor.outputs[0].pane, Pane.OWN)
        for output_index in range(1, 5):
            self.assertEqual(descriptor.outputs[output_index].role, Role.ENVELOPE)
            self.assertEqual(descriptor.outputs[output_index].pane, Pane.OWN)

    def test_entity_routing_and_factory(self) -> None:
        timestamp = datetime.datetime(2026, 1, 1, tzinfo=datetime.timezone.utc)
        indicator = create_indicator(
            Identifier.EMPIRICAL_MODE_DECOMPOSITION,
            {
                "period": 10,
                "delta": 0.5,
                "fraction": 0.25,
                "barComponent": int(BarComponent.MEDIAN),
                "quoteComponent": int(QuoteComponent.MID),
                "tradeComponent": int(TradeComponent.PRICE),
            },
        )
        self.assertEqual(indicator.metadata().mnemonic, "emd(10, 0.5, 0.25, hl/2)")

        bar_sample = Bar(timestamp, 100.0, 110.0, 90.0, 105.0, 1000.0)
        bar_outputs = indicator.update_bar(bar_sample)
        self.assertEqual(len(bar_outputs), 5)
        self.assertEqual(bar_outputs[0].time, timestamp)

        quote_sample = Quote(timestamp, 99.0, 101.0, 10.0, 10.0)
        quote_outputs = indicator.update_quote(quote_sample)
        self.assertEqual(len(quote_outputs), 5)

        trade_sample = Trade(timestamp, 102.0, 50.0)
        trade_outputs = indicator.update_trade(trade_sample)
        self.assertEqual(len(trade_outputs), 5)

        scalar_sample = Scalar(timestamp, 103.0)
        scalar_outputs = indicator.update_scalar(scalar_sample)
        self.assertEqual(len(scalar_outputs), 5)

        default_created = create_indicator(Identifier.EMPIRICAL_MODE_DECOMPOSITION, None)
        self.assertEqual(default_created.metadata().mnemonic, "emd(20, 0.5, 0.1)")
        self.assertEqual(default_params(), EmpiricalModeDecompositionParams())

        with self.assertRaises(ValueError):
            create_indicator(Identifier.EMPIRICAL_MODE_DECOMPOSITION, {"unknown": 1})
        with self.assertRaises(ValueError):
            create_indicator(
                Identifier.EMPIRICAL_MODE_DECOMPOSITION,
                {"bar_component": 0, "barComponent": 0},
            )
        with self.assertRaises(ValueError):
            create_indicator(Identifier.EMPIRICAL_MODE_DECOMPOSITION, {"period": None})


        bar_indicator = EmpiricalModeDecomposition(
            EmpiricalModeDecompositionParams(bar_component=BarComponent.MEDIAN)
        )
        scalar_indicator = EmpiricalModeDecomposition.create_default()
        for index in range(len(data.INPUT_CLOSE)):
            bar_item = Bar(
                timestamp,
                data.INPUT_OPEN[index],
                data.INPUT_HIGH[index],
                data.INPUT_LOW[index],
                data.INPUT_CLOSE[index],
                1000.0,
            )
            bar_out = bar_indicator.update_bar(bar_item)
            median_price = 0.5 * (data.INPUT_HIGH[index] + data.INPUT_LOW[index])
            scalar_out = scalar_indicator.update(median_price)
            self._assert_series_element(
                bar_out[0].value, scalar_out.trend, "median_bar", "trend", index
            )


if __name__ == "__main__":
    unittest.main()
