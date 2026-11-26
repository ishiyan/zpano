"""Tests for Ehlers' Griffiths Spectrum indicator."""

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
from py.indicators.core.outputs.heatmap import Heatmap
from py.indicators.core.outputs.shape import Shape
from py.indicators.core.pane import Pane
from py.indicators.core.role import Role
from py.indicators.core.volume_usage import VolumeUsage
from py.indicators.factory.factory import create_indicator
from py.indicators.john_ehlers.griffiths_spectrum import (
    GriffithsSpectrum,
    GriffithsSpectrumOutput,
    GriffithsSpectrumParams,
    default_params,
    griffiths_spectrum_instantaneous_period_mnemonic,
    griffiths_spectrum_mnemonic,
    test_testdata as data,
)

FIXTURE_TOLERANCE = 2e-13

REFERENCE_CASES: tuple[
    tuple[
        str,
        GriffithsSpectrumParams,
        list[list[float]],
        list[float],
        list[float],
        list[float],
    ],
    ...,
] = (
    (
        "LB10_UB40_L40",
        GriffithsSpectrumParams(lower_bound=10, upper_bound=40, length=40),
        data.EXPECTED_LB10_UB40_L40_HEATMAP,
        data.EXPECTED_LB10_UB40_L40_MIN,
        data.EXPECTED_LB10_UB40_L40_MAX,
        data.EXPECTED_LB10_UB40_L40_IP,
    ),
    (
        "LB10_UB40_L54",
        GriffithsSpectrumParams(lower_bound=10, upper_bound=40, length=54),
        data.EXPECTED_LB10_UB40_L54_HEATMAP,
        data.EXPECTED_LB10_UB40_L54_MIN,
        data.EXPECTED_LB10_UB40_L54_MAX,
        data.EXPECTED_LB10_UB40_L54_IP,
    ),
    (
        "LB18_UB40_L40",
        GriffithsSpectrumParams(lower_bound=18, upper_bound=40, length=40),
        data.EXPECTED_LB18_UB40_L40_HEATMAP,
        data.EXPECTED_LB18_UB40_L40_MIN,
        data.EXPECTED_LB18_UB40_L40_MAX,
        data.EXPECTED_LB18_UB40_L40_IP,
    ),
    (
        "LB18_UB40_L80",
        GriffithsSpectrumParams(lower_bound=18, upper_bound=40, length=80),
        data.EXPECTED_LB18_UB40_L80_HEATMAP,
        data.EXPECTED_LB18_UB40_L80_MIN,
        data.EXPECTED_LB18_UB40_L80_MAX,
        data.EXPECTED_LB18_UB40_L80_IP,
    ),
    (
        "LB12_UB24_L24",
        GriffithsSpectrumParams(lower_bound=12, upper_bound=24, length=24),
        data.EXPECTED_LB12_UB24_L24_HEATMAP,
        data.EXPECTED_LB12_UB24_L24_MIN,
        data.EXPECTED_LB12_UB24_L24_MAX,
        data.EXPECTED_LB12_UB24_L24_IP,
    ),
    (
        "LB9_UB18_L18",
        GriffithsSpectrumParams(lower_bound=9, upper_bound=18, length=18),
        data.EXPECTED_LB9_UB18_L18_HEATMAP,
        data.EXPECTED_LB9_UB18_L18_MIN,
        data.EXPECTED_LB9_UB18_L18_MAX,
        data.EXPECTED_LB9_UB18_L18_IP,
    ),
    (
        "LB9_UB99_L99",
        GriffithsSpectrumParams(lower_bound=9, upper_bound=99, length=99),
        data.EXPECTED_LB9_UB99_L99_HEATMAP,
        data.EXPECTED_LB9_UB99_L99_MIN,
        data.EXPECTED_LB9_UB99_L99_MAX,
        data.EXPECTED_LB9_UB99_L99_IP,
    ),
    (
        "LB24_UB60_L60",
        GriffithsSpectrumParams(lower_bound=24, upper_bound=60, length=60),
        data.EXPECTED_LB24_UB60_L60_HEATMAP,
        data.EXPECTED_LB24_UB60_L60_MIN,
        data.EXPECTED_LB24_UB60_L60_MAX,
        data.EXPECTED_LB24_UB60_L60_IP,
    ),
)


class TestGriffithsSpectrum(unittest.TestCase):
    """Verify GriffithsSpectrum parity, metadata, routing, and edge cases."""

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
        for (
            case_name,
            params,
            expected_heatmap,
            expected_min,
            expected_max,
            expected_ip,
        ) in REFERENCE_CASES:
            with self.subTest(case=case_name):
                indicator = GriffithsSpectrum(params)
                bins_count = params.upper_bound - params.lower_bound + 1
                prime_count = max(4, params.length)
                for bar_index, price in enumerate(data.INPUT_CLOSE):
                    result = indicator.update(price)
                    self.assertEqual(indicator.is_primed(), bar_index + 1 >= prime_count)
                    if bar_index + 1 < prime_count:
                        self.assertTrue(result.heatmap.is_empty())
                        self.assertTrue(all(math.isnan(cell) for cell in expected_heatmap[bar_index]))
                    else:
                        self.assertEqual(len(result.heatmap.values), bins_count)
                        for bin_index, expected_cell in enumerate(expected_heatmap[bar_index]):
                            self._assert_close_or_nan(
                                result.heatmap.values[bin_index],
                                expected_cell,
                                f"{case_name}[{bar_index}][{bin_index}]",
                            )
                    self._assert_close_or_nan(
                        result.heatmap.value_min,
                        expected_min[bar_index],
                        f"{case_name}[{bar_index}] min",
                    )
                    self._assert_close_or_nan(
                        result.heatmap.value_max,
                        expected_max[bar_index],
                        f"{case_name}[{bar_index}] max",
                    )
                    self._assert_close_or_nan(
                        result.instantaneous_period,
                        expected_ip[bar_index],
                        f"{case_name}[{bar_index}] ip",
                    )
                self.assertEqual(indicator.state.coefficients[0], 0.0)
                self.assertEqual(indicator.state.coefficients[-1], 0.0)

    def test_mnemonics_and_metadata(self) -> None:
        cases = (
            (default_params(), "gs(10, 40, 40)", "gs-ip(10, 40, 40)"),
            (
                GriffithsSpectrumParams(
                    lower_bound=10,
                    upper_bound=40,
                    length=40,
                    bar_component=DEFAULT_BAR_COMPONENT,
                    quote_component=DEFAULT_QUOTE_COMPONENT,
                    trade_component=DEFAULT_TRADE_COMPONENT,
                ),
                "gs(10, 40, 40)",
                "gs-ip(10, 40, 40)",
            ),
            (
                GriffithsSpectrumParams(
                    lower_bound=12,
                    upper_bound=24,
                    length=24,
                    bar_component=BarComponent.MEDIAN,
                ),
                "gs(12, 24, 24, hl/2)",
                "gs-ip(12, 24, 24, hl/2)",
            ),
            (
                GriffithsSpectrumParams(
                    lower_bound=12,
                    upper_bound=24,
                    length=24,
                    quote_component=QuoteComponent.WEIGHTED,
                ),
                "gs(12, 24, 24, (bbs+aas)/(bs+as))",
                "gs-ip(12, 24, 24, (bbs+aas)/(bs+as))",
            ),
            (
                GriffithsSpectrumParams(
                    lower_bound=12,
                    upper_bound=24,
                    length=24,
                    trade_component=TradeComponent.VOLUME,
                ),
                "gs(12, 24, 24, v)",
                "gs-ip(12, 24, 24, v)",
            ),
            (
                GriffithsSpectrumParams(
                    lower_bound=18,
                    upper_bound=40,
                    length=54,
                    bar_component=BarComponent.TYPICAL,
                    quote_component=QuoteComponent.ASK,
                ),
                "gs(18, 40, 54, hlc/3, a)",
                "gs-ip(18, 40, 54, hlc/3, a)",
            ),
            (
                GriffithsSpectrumParams(
                    lower_bound=9,
                    upper_bound=99,
                    length=99,
                    bar_component=BarComponent.OPEN,
                    quote_component=QuoteComponent.BID,
                    trade_component=TradeComponent.VOLUME,
                ),
                "gs(9, 99, 99, o, b, v)",
                "gs-ip(9, 99, 99, o, b, v)",
            ),
        )
        for params, expected_main, expected_ip in cases:
            self.assertEqual(griffiths_spectrum_mnemonic(params), expected_main)
            self.assertEqual(
                griffiths_spectrum_instantaneous_period_mnemonic(params),
                expected_ip,
            )

        indicator = GriffithsSpectrum.create_default()
        meta = indicator.metadata()
        self.assertEqual(meta.identifier, Identifier.GRIFFITHS_SPECTRUM)
        self.assertEqual(meta.mnemonic, "gs(10, 40, 40)")
        self.assertEqual(meta.description, "Griffiths spectrum gs(10, 40, 40)")
        self.assertEqual(len(meta.outputs), 2)
        self.assertEqual(meta.outputs[0].kind, int(GriffithsSpectrumOutput.VALUE))
        self.assertEqual(meta.outputs[0].shape, Shape.HEATMAP)
        self.assertEqual(meta.outputs[0].mnemonic, "gs(10, 40, 40)")
        self.assertEqual(
            meta.outputs[1].kind,
            int(GriffithsSpectrumOutput.INSTANTANEOUS_PERIOD),
        )
        self.assertEqual(meta.outputs[1].shape, Shape.SCALAR)
        self.assertEqual(meta.outputs[1].mnemonic, "gs-ip(10, 40, 40)")

        descriptor = descriptor_of(Identifier.GRIFFITHS_SPECTRUM)
        self.assertIsNotNone(descriptor)
        assert descriptor is not None
        self.assertEqual(descriptor.family, "John Ehlers")
        self.assertEqual(descriptor.adaptivity, Adaptivity.ADAPTIVE)
        self.assertEqual(descriptor.input_requirement, InputRequirement.SCALAR_INPUT)
        self.assertEqual(descriptor.volume_usage, VolumeUsage.NO_VOLUME)
        self.assertEqual(len(descriptor.outputs), 2)
        self.assertEqual(descriptor.outputs[0].role, Role.SPECTRUM)
        self.assertEqual(descriptor.outputs[0].pane, Pane.OWN)
        self.assertEqual(descriptor.outputs[1].role, Role.CYCLE_PERIOD)
        self.assertEqual(descriptor.outputs[1].pane, Pane.OWN)

    def test_entity_routing_and_snapshot_isolation(self) -> None:
        base_time = datetime.datetime(2025, 1, 1, tzinfo=datetime.timezone.utc)
        scalar_ind = GriffithsSpectrum.create_default()
        bar_close_ind = GriffithsSpectrum.create_default()
        bar_median_ind = GriffithsSpectrum(
            GriffithsSpectrumParams(bar_component=BarComponent.MEDIAN)
        )
        median_direct = GriffithsSpectrum.create_default()
        quote_ind = GriffithsSpectrum.create_default()
        trade_ind = GriffithsSpectrum.create_default()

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

            self.assertIsInstance(scalar_out[0], Heatmap)
            self.assertIsInstance(scalar_out[1], Scalar)
            self.assertEqual(scalar_out[0].values, bar_out[0].values)
            self.assertEqual(scalar_out[0].values, quote_out[0].values)
            self.assertEqual(scalar_out[0].values, trade_out[0].values)
            self._assert_close_or_nan(scalar_out[1].value, bar_out[1].value)

            bar_median_out = bar_median_ind.update_bar(bar)
            expected_median = median_direct.update((high_price + low_price) / 2.0, stamp)
            self.assertEqual(bar_median_out[0].values, expected_median.heatmap.values)
            self._assert_close_or_nan(
                bar_median_out[1].value, expected_median.instantaneous_period
            )

            if not scalar_out[0].is_empty():
                scalar_out[0].values[0] = -999.0

        clean = GriffithsSpectrum.create_default()
        for price in data.INPUT_CLOSE[:60]:
            clean_out = clean.update(price)
        self.assertEqual(scalar_ind.output.heatmap.values, clean_out.heatmap.values)

    def test_priming_ties_nan_inf_reset_and_validation(self) -> None:
        short_ind = GriffithsSpectrum(
            GriffithsSpectrumParams(lower_bound=18, upper_bound=40, length=2)
        )
        for step in range(1, 12):
            out = short_ind.update(100.0)
            self.assertEqual(short_ind.state.signal, 0.0)
            self.assertEqual(short_ind.is_primed(), step >= 4)
            if step < 4:
                self.assertTrue(out.heatmap.is_empty())
                self.assertTrue(math.isnan(out.instantaneous_period))
            else:
                self.assertEqual(out.instantaneous_period, 18.0)
                self.assertTrue(all(cell == 1.0 for cell in out.heatmap.values))

        subject = GriffithsSpectrum.create_default()
        clean = GriffithsSpectrum.create_default()
        for price in data.INPUT_CLOSE[:60]:
            before = subject.state
            missing = subject.update(math.nan)
            self.assertEqual(subject.state, before)
            self.assertTrue(missing.heatmap.is_empty())
            self.assertTrue(math.isnan(missing.instantaneous_period))
            actual = subject.update(price)
            expected = clean.update(price)
            self.assertEqual(actual.heatmap.values, expected.heatmap.values)
            self._assert_close_or_nan(
                actual.instantaneous_period, expected.instantaneous_period
            )

        saved_state = subject.state
        for bad_sample in (math.inf, -math.inf):
            with self.assertRaises(ValueError):
                subject.update(bad_sample)
            self.assertEqual(subject.state, saved_state)

        overflow_ind = GriffithsSpectrum.create_default()
        for price in (0.0, 0.0, -1e308):
            overflow_ind.update(price)
        overflow_before = overflow_ind.state
        with self.assertRaises(ValueError):
            overflow_ind.update(1e308)
        self.assertEqual(overflow_ind.state, overflow_before)

        subject.reset()
        fresh = GriffithsSpectrum.create_default()
        self.assertEqual(subject.state, fresh.state)
        for price in data.INPUT_CLOSE[:50]:
            self.assertEqual(
                subject.update(price).heatmap.values,
                fresh.update(price).heatmap.values,
            )

        for bad_params in (
            GriffithsSpectrumParams(lower_bound=2, upper_bound=40, length=40),
            GriffithsSpectrumParams(lower_bound=100, upper_bound=100, length=40),
            GriffithsSpectrumParams(lower_bound=40, upper_bound=40, length=40),
            GriffithsSpectrumParams(lower_bound=41, upper_bound=40, length=40),
            GriffithsSpectrumParams(lower_bound=10, upper_bound=100, length=40),
            GriffithsSpectrumParams(lower_bound=10, upper_bound=40, length=1),
            GriffithsSpectrumParams(lower_bound=10, upper_bound=40, length=100),
            GriffithsSpectrumParams(lower_bound=True, upper_bound=40, length=40),  # type: ignore[arg-type]
        ):
            with self.assertRaises(ValueError):
                GriffithsSpectrum(bad_params)

    def test_factory_registration(self) -> None:
        default_ind = create_indicator(Identifier.GRIFFITHS_SPECTRUM)
        self.assertEqual(default_ind.metadata().mnemonic, "gs(10, 40, 40)")

        custom_ind = create_indicator(
            Identifier.GRIFFITHS_SPECTRUM,
            {
                "lowerBound": 12,
                "upperBound": 24,
                "length": 24,
                "barComponent": int(BarComponent.MEDIAN),
            },
        )
        self.assertEqual(custom_ind.metadata().mnemonic, "gs(12, 24, 24, hl/2)")

        for bad_dict in (
            {"unknownKey": 1},
            {"lowerBound": None},
            {"lowerBound": 2},
            {"lowerBound": 10, "lower_bound": 10},
            {"length": 1.5},
            {"length": True},
        ):
            with self.assertRaises(ValueError):
                create_indicator(Identifier.GRIFFITHS_SPECTRUM, bad_dict)
