"""Tests for Ehlers' Hurst Coefficient indicator."""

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
from py.indicators.john_ehlers.hurst_coefficient import (
    HurstCoefficient,
    HurstCoefficientOutput,
    HurstCoefficientParams,
    default_params,
    format_number,
    hurst_coefficient_mnemonic,
    test_testdata as data,
)

FIXTURE_TOLERANCE = 5e-12
EXACT_TOLERANCE = 1e-12

REFERENCE_CASES: tuple[tuple[str, HurstCoefficientParams, list[float]], ...] = (
    (
        "L30_LP20",
        HurstCoefficientParams(length=30, smoothing_period=20.0),
        data.EXPECTED_L30_LP20_VALUE,
    ),
    (
        "L20_LP20",
        HurstCoefficientParams(length=20, smoothing_period=20.0),
        data.EXPECTED_L20_LP20_VALUE,
    ),
    (
        "L200_LP20",
        HurstCoefficientParams(length=200, smoothing_period=20.0),
        data.EXPECTED_L200_LP20_VALUE,
    ),
    (
        "L2_LP20",
        HurstCoefficientParams(length=2, smoothing_period=20.0),
        data.EXPECTED_L2_LP20_VALUE,
    ),
    (
        "L4_LP20",
        HurstCoefficientParams(length=4, smoothing_period=20.0),
        data.EXPECTED_L4_LP20_VALUE,
    ),
    (
        "L10_LP20",
        HurstCoefficientParams(length=10, smoothing_period=20.0),
        data.EXPECTED_L10_LP20_VALUE,
    ),
    (
        "L60_LP20",
        HurstCoefficientParams(length=60, smoothing_period=20.0),
        data.EXPECTED_L60_LP20_VALUE,
    ),
    (
        "L100_LP20",
        HurstCoefficientParams(length=100, smoothing_period=20.0),
        data.EXPECTED_L100_LP20_VALUE,
    ),
    (
        "L250_LP20",
        HurstCoefficientParams(length=250, smoothing_period=20.0),
        data.EXPECTED_L250_LP20_VALUE,
    ),
    (
        "L252_LP20",
        HurstCoefficientParams(length=252, smoothing_period=20.0),
        data.EXPECTED_L252_LP20_VALUE,
    ),
    (
        "L30_LP10",
        HurstCoefficientParams(length=30, smoothing_period=10.0),
        data.EXPECTED_L30_LP10_VALUE,
    ),
    (
        "L30_LP20_5",
        HurstCoefficientParams(length=30, smoothing_period=20.5),
        data.EXPECTED_L30_LP20_5_VALUE,
    ),
)


class TestHurstCoefficient(unittest.TestCase):
    def _assert_close_or_nan(
        self,
        actual: float,
        expected: float,
        tolerance: float = FIXTURE_TOLERANCE,
        message: str = "",
    ) -> None:
        if math.isnan(expected):
            self.assertTrue(math.isnan(actual), message)
        else:
            self.assertTrue(math.isfinite(actual), message)
            self.assertAlmostEqual(actual, expected, delta=tolerance, msg=message)

    def test_all_twelve_reference_cases(self) -> None:
        self.assertEqual(len(data.INPUT_CLOSE), 252)
        for case_name, params, expected_values in REFERENCE_CASES:
            with self.subTest(case=case_name):
                self.assertEqual(len(expected_values), 252)
                indicator = HurstCoefficient(params)
                self.assertEqual(indicator.warmup_bars, params.length)
                self.assertFalse(indicator.is_primed())
                for bar_index, price in enumerate(data.INPUT_CLOSE):
                    actual = indicator.update(price)
                    self.assertEqual(indicator.is_primed(), bar_index >= params.length)
                    if bar_index < params.length:
                        self.assertTrue(math.isnan(expected_values[bar_index]))
                        self.assertTrue(math.isnan(actual))
                    else:
                        self.assertTrue(math.isfinite(expected_values[bar_index]))
                        self._assert_close_or_nan(
                            actual,
                            expected_values[bar_index],
                            FIXTURE_TOLERANCE,
                            f"{case_name} bar {bar_index}",
                        )
                self.assertEqual(indicator.samples_seen, 252)

    def test_mnemonics_metadata_and_descriptor(self) -> None:
        self.assertEqual(format_number(-0.0), "0")
        self.assertEqual(hurst_coefficient_mnemonic(), "hurst(30, 20)")
        self.assertEqual(
            hurst_coefficient_mnemonic(
                HurstCoefficientParams(
                    length=30,
                    smoothing_period=20.0,
                    bar_component=DEFAULT_BAR_COMPONENT,
                    quote_component=DEFAULT_QUOTE_COMPONENT,
                    trade_component=DEFAULT_TRADE_COMPONENT,
                )
            ),
            "hurst(30, 20)",
        )
        self.assertEqual(
            hurst_coefficient_mnemonic(
                HurstCoefficientParams(length=30, smoothing_period=20.5)
            ),
            "hurst(30, 20.5)",
        )
        self.assertEqual(
            hurst_coefficient_mnemonic(
                HurstCoefficientParams(
                    length=30,
                    smoothing_period=20.0,
                    bar_component=BarComponent.MEDIAN,
                )
            ),
            "hurst(30, 20, hl/2)",
        )
        self.assertEqual(
            hurst_coefficient_mnemonic(
                HurstCoefficientParams(
                    length=30,
                    smoothing_period=20.0,
                    quote_component=QuoteComponent.BID,
                )
            ),
            "hurst(30, 20, b)",
        )
        self.assertEqual(
            hurst_coefficient_mnemonic(
                HurstCoefficientParams(
                    length=30,
                    smoothing_period=20.0,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "hurst(30, 20, v)",
        )
        self.assertEqual(
            hurst_coefficient_mnemonic(
                HurstCoefficientParams(
                    length=30,
                    smoothing_period=20.0,
                    bar_component=BarComponent.TYPICAL,
                    quote_component=QuoteComponent.ASK,
                )
            ),
            "hurst(30, 20, hlc/3, a)",
        )
        self.assertEqual(
            hurst_coefficient_mnemonic(
                HurstCoefficientParams(
                    length=30,
                    smoothing_period=20.0,
                    bar_component=BarComponent.OPEN,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "hurst(30, 20, o, v)",
        )
        self.assertEqual(
            hurst_coefficient_mnemonic(
                HurstCoefficientParams(
                    length=30,
                    smoothing_period=20.0,
                    quote_component=QuoteComponent.WEIGHTED,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "hurst(30, 20, (bbs+aas)/(bs+as), v)",
        )

        indicator = HurstCoefficient.create_default()
        meta = indicator.metadata()
        self.assertEqual(meta.identifier, Identifier.HURST_COEFFICIENT)
        self.assertEqual(meta.mnemonic, "hurst(30, 20)")
        self.assertEqual(meta.description, "Hurst Coefficient hurst(30, 20)")
        self.assertEqual(len(meta.outputs), 1)
        self.assertEqual(meta.outputs[0].kind, int(HurstCoefficientOutput.VALUE))
        self.assertEqual(meta.outputs[0].shape, Shape.SCALAR)
        self.assertEqual(meta.outputs[0].mnemonic, "hurst(30, 20)")
        self.assertEqual(meta.outputs[0].description, "Hurst Coefficient hurst(30, 20)")

        desc = descriptor_of(Identifier.HURST_COEFFICIENT)
        self.assertIsNotNone(desc)
        assert desc is not None
        self.assertEqual(desc.family, "John Ehlers")
        self.assertEqual(desc.adaptivity, Adaptivity.STATIC)
        self.assertEqual(desc.input_requirement, InputRequirement.SCALAR_INPUT)
        self.assertEqual(desc.volume_usage, VolumeUsage.NO_VOLUME)
        self.assertEqual(len(desc.outputs), 1)
        self.assertEqual(desc.outputs[0].role, Role.FRACTAL_DIMENSION)
        self.assertEqual(desc.outputs[0].pane, Pane.OWN)

    def test_entity_routing(self) -> None:
        stamp = datetime.datetime(2026, 1, 1, tzinfo=datetime.timezone.utc)
        scalar_ind = HurstCoefficient(HurstCoefficientParams(length=4, smoothing_period=10.0))
        bar_ind = HurstCoefficient(HurstCoefficientParams(length=4, smoothing_period=10.0))
        quote_ind = HurstCoefficient(HurstCoefficientParams(length=4, smoothing_period=10.0))
        trade_ind = HurstCoefficient(HurstCoefficientParams(length=4, smoothing_period=10.0))
        median_ind = HurstCoefficient(
            HurstCoefficientParams(
                length=4,
                smoothing_period=10.0,
                bar_component=BarComponent.MEDIAN,
            )
        )
        direct_median = HurstCoefficient(HurstCoefficientParams(length=4, smoothing_period=10.0))

        for index in range(20):
            close_price = data.INPUT_CLOSE[index]
            high_price = data.INPUT_HIGH[index]
            low_price = data.INPUT_LOW[index]
            open_price = data.INPUT_OPEN[index]

            out_scalar = scalar_ind.update_scalar(Scalar(stamp, close_price))
            out_bar = bar_ind.update_bar(
                Bar(stamp, open_price, high_price, low_price, close_price, 1000.0)
            )
            out_quote = quote_ind.update_quote(
                Quote(stamp, close_price - 0.5, close_price + 0.5, 10.0, 10.0)
            )
            out_trade = trade_ind.update_trade(Trade(stamp, close_price, 25.0))

            self._assert_close_or_nan(
                out_scalar[0].value, out_bar[0].value, EXACT_TOLERANCE
            )
            self._assert_close_or_nan(
                out_scalar[0].value, out_quote[0].value, EXACT_TOLERANCE
            )
            self._assert_close_or_nan(
                out_scalar[0].value, out_trade[0].value, EXACT_TOLERANCE
            )

            out_median = median_ind.update_bar(
                Bar(stamp, open_price, high_price, low_price, close_price, 1000.0)
            )
            expected_median = direct_median.update((high_price + low_price) / 2.0)
            self._assert_close_or_nan(
                out_median[0].value, expected_median, EXACT_TOLERANCE
            )

    def test_nan_overflow_reset_scale_and_guards(self) -> None:
        reference = HurstCoefficient.create_default()
        with_missing = HurstCoefficient.create_default()

        for bar_index, price in enumerate(data.INPUT_CLOSE[:60]):
            expected = reference.update(price)
            if bar_index in (0, 15, 30, 45):
                self.assertTrue(math.isnan(with_missing.update(math.nan)))
            actual = with_missing.update(price)
            self._assert_close_or_nan(actual, expected, EXACT_TOLERANCE)
        self.assertEqual(reference.samples_seen, with_missing.samples_seen)

        snapshot = reference.state
        for invalid in (math.inf, -math.inf, True, "bad"):
            with self.assertRaises(ValueError):
                reference.update(invalid)  # type: ignore[arg-type]
            self.assertEqual(reference.state, snapshot)

        overflow_probe = HurstCoefficient.create_default()
        overflow_control = HurstCoefficient.create_default()
        for price in data.INPUT_CLOSE[:60]:
            overflow_probe.update(price)
            overflow_control.update(price)
        overflow_probe.update(1e308)
        overflow_control.update(1e308)
        overflow_snapshot = overflow_probe.state
        with self.assertRaises(ValueError):
            overflow_probe.update(-1e308)
        self.assertEqual(overflow_probe.state, overflow_snapshot)
        self.assertEqual(
            overflow_probe.update(data.INPUT_CLOSE[60]),
            overflow_control.update(data.INPUT_CLOSE[60]),
        )

        with_missing.reset()
        self.assertEqual(with_missing.samples_seen, 0)
        self.assertFalse(with_missing.is_primed())
        self.assertTrue(math.isnan(with_missing.value))
        for price in data.INPUT_CLOSE[:60]:
            with_missing.update(price)
        self._assert_close_or_nan(with_missing.value, reference.value, EXACT_TOLERANCE)

        # Positive scale invariance and length=2 guard.
        base = HurstCoefficient.create_default()
        scaled = HurstCoefficient.create_default()
        short = HurstCoefficient(HurstCoefficientParams(length=2, smoothing_period=20.0))
        for price in data.INPUT_CLOSE:
            base.update(price)
            scaled.update(price * 8.0)
            short.update(price)
            self.assertAlmostEqual(base.state.value, scaled.state.value, delta=1e-11)
        self.assertEqual(short.state.dimension, 0.0)
        self.assertEqual(short.state.hurst, 2.0)

        # Length=252 produces 252 NaNs and primes on bar 253.
        long_window = HurstCoefficient(
            HurstCoefficientParams(length=252, smoothing_period=20.0)
        )
        for price in data.INPUT_CLOSE:
            self.assertTrue(math.isnan(long_window.update(price)))
        self.assertFalse(long_window.is_primed())
        self.assertTrue(math.isfinite(long_window.update(108.0)))
        self.assertTrue(long_window.is_primed())

    def test_invalid_parameters_and_factory(self) -> None:
        bad_params = [
            dict(length=0),
            dict(length=1),
            dict(length=3),
            dict(length=-4),
            dict(length=30.0),  # type: ignore[arg-type]
            dict(length=True),
            dict(smoothing_period=1.9),
            dict(smoothing_period=math.nan),
            dict(smoothing_period=math.inf),
            dict(smoothing_period=True),
            dict(smoothing_period=1e300),
        ]
        for kwargs in bad_params:
            with self.subTest(kwargs=kwargs), self.assertRaises(ValueError):
                HurstCoefficient(HurstCoefficientParams(**kwargs))  # type: ignore[arg-type]

        default_inst = create_indicator(Identifier.HURST_COEFFICIENT, {})
        self.assertEqual(default_inst.metadata().mnemonic, "hurst(30, 20)")

        custom_inst = create_indicator(
            Identifier.HURST_COEFFICIENT,
            {"length": 20, "smoothingPeriod": 20.5, "barComponent": 5},
        )
        self.assertEqual(custom_inst.metadata().mnemonic, "hurst(20, 20.5, hl/2)")

        for bad_dict in (
            {"unknownKey": 1},
            {"length": None},
            {"length": 3},
            {"length": True},
            {"length": 20.0},
            {"smoothingPeriod": 1.0},
            {"smoothingPeriod": True},
            {"smoothingPeriod": 10.0, "smoothing_period": 10.0},
        ):
            with self.subTest(bad_dict=bad_dict), self.assertRaises(ValueError):
                create_indicator(Identifier.HURST_COEFFICIENT, bad_dict)


if __name__ == "__main__":
    unittest.main()
