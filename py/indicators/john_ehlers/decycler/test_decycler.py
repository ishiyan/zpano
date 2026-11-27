"""Tests for Ehlers' Decycler indicator."""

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
from py.indicators.john_ehlers.decycler import (
    Decycler,
    DecyclerOutput,
    DecyclerParams,
    decycler_mnemonic,
    default_params,
    format_number,
    test_testdata as data,
)

FIXTURE_TOLERANCE = 5e-12
EXACT_TOLERANCE = 1e-12

REFERENCE_CASES: tuple[tuple[str, DecyclerParams, list[float]], ...] = (
    ("C60", DecyclerParams(cutoff=60.0), data.EXPECTED_C60_VALUE),
    ("C30", DecyclerParams(cutoff=30.0), data.EXPECTED_C30_VALUE),
    ("C5", DecyclerParams(cutoff=5.0), data.EXPECTED_C5_VALUE),
    ("C6", DecyclerParams(cutoff=6.0), data.EXPECTED_C6_VALUE),
    ("C10", DecyclerParams(cutoff=10.0), data.EXPECTED_C10_VALUE),
    ("C20", DecyclerParams(cutoff=20.0), data.EXPECTED_C20_VALUE),
    ("C40", DecyclerParams(cutoff=40.0), data.EXPECTED_C40_VALUE),
    ("C60_5", DecyclerParams(cutoff=60.5), data.EXPECTED_C60_5_VALUE),
    ("C80", DecyclerParams(cutoff=80.0), data.EXPECTED_C80_VALUE),
    ("C120", DecyclerParams(cutoff=120.0), data.EXPECTED_C120_VALUE),
    ("C252", DecyclerParams(cutoff=252.0), data.EXPECTED_C252_VALUE),
    ("C500", DecyclerParams(cutoff=500.0), data.EXPECTED_C500_VALUE),
)


class TestDecycler(unittest.TestCase):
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
                indicator = Decycler(params)
                self.assertEqual(indicator.warmup_bars, 1)
                self.assertFalse(indicator.is_primed())
                for index, price in enumerate(data.INPUT_CLOSE):
                    actual = indicator.update(price)
                    self.assertEqual(indicator.is_primed(), index >= 1)
                    if index == 0:
                        self.assertTrue(math.isnan(expected_values[index]))
                        self.assertTrue(math.isnan(actual))
                    else:
                        self.assertTrue(math.isfinite(expected_values[index]))
                        self._assert_close_or_nan(
                            actual,
                            expected_values[index],
                            FIXTURE_TOLERANCE,
                            f"{case_name} bar {index}",
                        )
                self.assertEqual(indicator.samples_seen, 252)

    def test_mnemonics_metadata_and_descriptor(self) -> None:
        self.assertEqual(format_number(-0.0), "0")
        self.assertEqual(decycler_mnemonic(), "dccl(60)")
        self.assertEqual(
            decycler_mnemonic(
                DecyclerParams(
                    cutoff=60.0,
                    bar_component=DEFAULT_BAR_COMPONENT,
                    quote_component=DEFAULT_QUOTE_COMPONENT,
                    trade_component=DEFAULT_TRADE_COMPONENT,
                )
            ),
            "dccl(60)",
        )
        self.assertEqual(
            decycler_mnemonic(DecyclerParams(cutoff=60.5)),
            "dccl(60.5)",
        )
        self.assertEqual(
            decycler_mnemonic(
                DecyclerParams(cutoff=30.0, bar_component=BarComponent.MEDIAN)
            ),
            "dccl(30, hl/2)",
        )
        self.assertEqual(
            decycler_mnemonic(
                DecyclerParams(cutoff=30.0, quote_component=QuoteComponent.BID)
            ),
            "dccl(30, b)",
        )
        self.assertEqual(
            decycler_mnemonic(
                DecyclerParams(cutoff=30.0, trade_component=TradeComponent.VOLUME)
            ),
            "dccl(30, v)",
        )
        self.assertEqual(
            decycler_mnemonic(
                DecyclerParams(
                    cutoff=30.0,
                    bar_component=BarComponent.TYPICAL,
                    quote_component=QuoteComponent.ASK,
                )
            ),
            "dccl(30, hlc/3, a)",
        )
        self.assertEqual(
            decycler_mnemonic(
                DecyclerParams(
                    cutoff=30.0,
                    bar_component=BarComponent.OPEN,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "dccl(30, o, v)",
        )
        self.assertEqual(
            decycler_mnemonic(
                DecyclerParams(
                    cutoff=30.0,
                    quote_component=QuoteComponent.WEIGHTED,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "dccl(30, (bbs+aas)/(bs+as), v)",
        )

        indicator = Decycler.create_default()
        meta = indicator.metadata()
        self.assertEqual(meta.identifier, Identifier.DECYCLER)
        self.assertEqual(meta.mnemonic, "dccl(60)")
        self.assertEqual(meta.description, "Decycler dccl(60)")
        self.assertEqual(len(meta.outputs), 1)
        self.assertEqual(meta.outputs[0].kind, int(DecyclerOutput.VALUE))
        self.assertEqual(meta.outputs[0].shape, Shape.SCALAR)
        self.assertEqual(meta.outputs[0].mnemonic, "dccl(60)")
        self.assertEqual(meta.outputs[0].description, "Decycler dccl(60)")

        descriptor = descriptor_of(Identifier.DECYCLER)
        self.assertIsNotNone(descriptor)
        assert descriptor is not None
        self.assertEqual(descriptor.family, "John Ehlers")
        self.assertEqual(descriptor.adaptivity, Adaptivity.STATIC)
        self.assertEqual(descriptor.input_requirement, InputRequirement.SCALAR_INPUT)
        self.assertEqual(descriptor.volume_usage, VolumeUsage.NO_VOLUME)
        self.assertEqual(len(descriptor.outputs), 1)
        self.assertEqual(descriptor.outputs[0].role, Role.SMOOTHER)
        self.assertEqual(descriptor.outputs[0].pane, Pane.PRICE)
        self.assertEqual(descriptor.outputs[0].shape, Shape.SCALAR)

    def test_entity_routing(self) -> None:
        base_time = datetime.datetime(2026, 1, 1, tzinfo=datetime.timezone.utc)
        bar_open = Decycler(DecyclerParams(bar_component=BarComponent.OPEN))
        scalar_direct = Decycler.create_default()
        quote_mid = Decycler.create_default()
        trade_price = Decycler.create_default()

        for index in range(30):
            timestamp = base_time + datetime.timedelta(days=index)
            open_price = data.INPUT_OPEN[index]
            bar = Bar(
                timestamp,
                open_price,
                data.INPUT_HIGH[index],
                data.INPUT_LOW[index],
                data.INPUT_CLOSE[index],
                1000.0,
            )
            scalar = Scalar(timestamp, open_price)
            quote = Quote(timestamp, open_price - 1.0, open_price + 1.0, 10.0, 10.0)
            trade = Trade(timestamp, open_price, 25.0)

            bar_out = bar_open.update_bar(bar)
            scalar_out = scalar_direct.update_scalar(scalar)
            quote_out = quote_mid.update_quote(quote)
            trade_out = trade_price.update_trade(trade)

            self.assertEqual(len(bar_out), 1)
            self._assert_close_or_nan(
                bar_out[0].value, scalar_out[0].value, EXACT_TOLERANCE
            )
            self._assert_close_or_nan(
                quote_out[0].value, scalar_out[0].value, EXACT_TOLERANCE
            )
            self._assert_close_or_nan(
                trade_out[0].value, scalar_out[0].value, EXACT_TOLERANCE
            )

    def test_analytic_impulse_dc_gain_and_scale_equivariance(self) -> None:
        impulse_ind = Decycler(DecyclerParams(cutoff=30.0))
        angle = 2.0 * math.pi / 30.0
        alpha_value = (math.cos(angle) + math.sin(angle) - 1.0) / math.cos(angle)
        pole = 1.0 - alpha_value
        for index in range(100):
            impulse_ind.update(1.0 if index == 0 else 0.0)
            expected = (
                alpha_value / 2.0
                if index == 0
                else (alpha_value / 2.0) * (1.0 + pole) * (pole ** (index - 1))
            )
            self._assert_close_or_nan(
                impulse_ind.state.value, expected, EXACT_TOLERANCE
            )
        last_out = math.nan
        for _ in range(1000):
            last_out = impulse_ind.update(120.0)
        self._assert_close_or_nan(last_out, 120.0, 1e-9)

        base_ind = Decycler.create_default()
        scaled_ind = Decycler.create_default()
        for price in data.INPUT_CLOSE:
            base_out = base_ind.update(price)
            scaled_out = scaled_ind.update(8.0 * price)
            self._assert_close_or_nan(
                8.0 * base_ind.state.value, scaled_ind.state.value, 1e-10
            )
            if math.isnan(base_out):
                self.assertTrue(math.isnan(scaled_out))
            else:
                self._assert_close_or_nan(8.0 * base_out, scaled_out, 1e-10)

    def test_nan_invalid_overflow_reset_and_factory(self) -> None:
        subject = Decycler.create_default()
        clean = Decycler.create_default()
        for index, price in enumerate(data.INPUT_CLOSE[:40]):
            if index in (0, 1, 12):
                before_state = subject.state
                nan_out = subject.update(math.nan)
                self.assertTrue(math.isnan(nan_out))
                self.assertEqual(subject.state, before_state)
            self._assert_close_or_nan(
                subject.update(price), clean.update(price), EXACT_TOLERANCE
            )

        snapshot = subject.state
        for invalid_sample in (math.inf, -math.inf, True, "100"):
            with self.assertRaises(ValueError):
                subject.update(invalid_sample)  # type: ignore[arg-type]
            self.assertEqual(subject.state, snapshot)

        overflow_ind = Decycler(DecyclerParams(cutoff=5.0))
        overflow_ind.update(1e308)
        overflow_before = overflow_ind.state
        with self.assertRaises(ValueError):
            overflow_ind.update(1e308)
        self.assertEqual(overflow_ind.state, overflow_before)

        subject.reset()
        fresh = Decycler.create_default()
        self.assertEqual(subject.state, fresh.state)
        self.assertFalse(subject.is_primed())
        for price in data.INPUT_CLOSE[:25]:
            self._assert_close_or_nan(
                subject.update(price), fresh.update(price), EXACT_TOLERANCE
            )

        for bad_params in (
            DecyclerParams(cutoff=4.0),
            DecyclerParams(cutoff=4.999999),
            DecyclerParams(cutoff=0.0),
            DecyclerParams(cutoff=-10.0),
            DecyclerParams(cutoff=math.nan),
            DecyclerParams(cutoff=math.inf),
            DecyclerParams(cutoff=1e300),
            DecyclerParams(cutoff=True),  # type: ignore[arg-type]
            DecyclerParams(cutoff=False),  # type: ignore[arg-type]
        ):
            with self.subTest(bad_params=bad_params), self.assertRaises(ValueError):
                Decycler(bad_params)

        default_ind = create_indicator(Identifier.DECYCLER)
        self.assertEqual(default_ind.metadata().mnemonic, "dccl(60)")
        custom_ind = create_indicator(
            Identifier.DECYCLER,
            {"cutoff": 30.5, "barComponent": int(BarComponent.MEDIAN)},
        )
        self.assertEqual(custom_ind.metadata().mnemonic, "dccl(30.5, hl/2)")
        for bad_dict in (
            {"unknownKey": 1},
            {"cutoff": None},
            {"cutoff": True},
            {"cutoff": 4},
            {"cutoff": "60"},
        ):
            with self.subTest(bad_dict=bad_dict), self.assertRaises(ValueError):
                create_indicator(Identifier.DECYCLER, bad_dict)


if __name__ == "__main__":
    unittest.main()
