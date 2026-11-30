"""Unit tests for Ehlers' Reflex (REFL) indicator."""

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
from py.indicators.john_ehlers.reflex import (
    Output,
    Params,
    Reflex,
    ReflexOutput,
    ReflexParams,
    default_params,
    reflex_mnemonic,
)
from py.indicators.john_ehlers.reflex.test_testdata import (
    EXPECTED_L2,
    EXPECTED_L3,
    EXPECTED_L5,
    EXPECTED_L8,
    EXPECTED_L10,
    EXPECTED_L14,
    EXPECTED_L20,
    EXPECTED_L30,
    EXPECTED_L50,
    EXPECTED_L126,
    EXPECTED_L250,
    EXPECTED_L251,
    INPUT_CLOSE,
    INPUT_HIGH,
    INPUT_LOW,
    INPUT_OPEN,
)

TOLERANCE: float = 5e-13

REFERENCE_FIXTURES: tuple[tuple[int, list[float]], ...] = (
    (20, EXPECTED_L20),
    (2, EXPECTED_L2),
    (3, EXPECTED_L3),
    (5, EXPECTED_L5),
    (8, EXPECTED_L8),
    (10, EXPECTED_L10),
    (14, EXPECTED_L14),
    (30, EXPECTED_L30),
    (50, EXPECTED_L50),
    (126, EXPECTED_L126),
    (250, EXPECTED_L250),
    (251, EXPECTED_L251),
)


class TestReflex(unittest.TestCase):
    """Verifies Reflex against all 12 reference fixtures and architecture rules."""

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
        self.assertFalse(math.isnan(actual), message or f"expected {expected}, got NaN")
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
                indicator = Reflex(ReflexParams(length=length))
                self.assertEqual(indicator.warmup_bars, length + 1)
                outputs: list[float] = []
                for index, close_price in enumerate(INPUT_CLOSE):
                    computed = indicator.update(close_price)
                    outputs.append(computed)
                    self.assertEqual(indicator.is_primed(), index > length)
                    if index <= length:
                        self.assertTrue(math.isnan(computed))
                        self.assertEqual(indicator.state.mean_square, 0.0)
                self.assertSeriesClose(outputs, expected)

        boundary = Reflex(ReflexParams(length=251))
        for close_price in INPUT_CLOSE:
            self.assertTrue(math.isnan(boundary.update(close_price)))
        self.assertFalse(boundary.is_primed())
        self.assertTrue(math.isfinite(boundary.update(INPUT_CLOSE[-1])))
        self.assertTrue(boundary.is_primed())

    def test_metadata_and_descriptor(self) -> None:
        indicator = Reflex.create_default()
        self.assertEqual(indicator.mnemonic, "refl(20)")
        self.assertEqual(indicator.description, "Reflex refl(20)")
        self.assertIs(Output, ReflexOutput)
        self.assertIs(Params, ReflexParams)
        self.assertEqual(ReflexOutput.VALUE, 0)

        meta = indicator.metadata()
        self.assertEqual(meta.identifier, Identifier.REFLEX)
        self.assertEqual(meta.mnemonic, "refl(20)")
        self.assertEqual(meta.description, "Reflex refl(20)")
        self.assertEqual(len(meta.outputs), 1)
        self.assertEqual(meta.outputs[0].kind, int(ReflexOutput.VALUE))
        self.assertEqual(meta.outputs[0].shape, Shape.SCALAR)
        self.assertEqual(meta.outputs[0].mnemonic, "refl(20)")
        self.assertEqual(meta.outputs[0].description, "Reflex refl(20)")

        desc = descriptor_of(Identifier.REFLEX)
        self.assertEqual(desc.family, "John Ehlers")
        self.assertEqual(desc.adaptivity, Adaptivity.STATIC)
        self.assertEqual(desc.input_requirement, InputRequirement.SCALAR_INPUT)
        self.assertEqual(desc.volume_usage, VolumeUsage.NO_VOLUME)
        self.assertEqual(len(desc.outputs), 1)
        self.assertEqual(desc.outputs[0].role, Role.OSCILLATOR)
        self.assertEqual(desc.outputs[0].pane, Pane.OWN)

    def test_mnemonics_for_component_combinations(self) -> None:
        cases = [
            (default_params(), "refl(20)", "Reflex refl(20)"),
            (
                ReflexParams(length=14, bar_component=BarComponent.MEDIAN),
                "refl(14, hl/2)",
                "Reflex refl(14, hl/2)",
            ),
            (
                ReflexParams(length=14, quote_component=QuoteComponent.BID),
                "refl(14, b)",
                "Reflex refl(14, b)",
            ),
            (
                ReflexParams(length=14, trade_component=TradeComponent.VOLUME),
                "refl(14, v)",
                "Reflex refl(14, v)",
            ),
            (
                ReflexParams(
                    length=14,
                    bar_component=BarComponent.OPEN,
                    quote_component=QuoteComponent.BID,
                ),
                "refl(14, o, b)",
                "Reflex refl(14, o, b)",
            ),
            (
                ReflexParams(
                    length=14,
                    bar_component=BarComponent.HIGH,
                    trade_component=TradeComponent.VOLUME,
                ),
                "refl(14, h, v)",
                "Reflex refl(14, h, v)",
            ),
            (
                ReflexParams(
                    length=14,
                    quote_component=QuoteComponent.ASK,
                    trade_component=TradeComponent.VOLUME,
                ),
                "refl(14, a, v)",
                "Reflex refl(14, a, v)",
            ),
        ]
        for params, want_mnemonic, want_desc in cases:
            with self.subTest(want_mnemonic=want_mnemonic):
                self.assertEqual(reflex_mnemonic(params), want_mnemonic)
                indicator = Reflex(params)
                self.assertEqual(indicator.mnemonic, want_mnemonic)
                self.assertEqual(indicator.description, want_desc)

    def test_entity_update_routing_parity(self) -> None:
        via_bar = Reflex(ReflexParams(length=14, bar_component=BarComponent.OPEN))
        via_scalar = Reflex(ReflexParams(length=14))
        via_quote = Reflex(ReflexParams(length=14, quote_component=QuoteComponent.MID))
        via_trade = Reflex(ReflexParams(length=14, trade_component=TradeComponent.PRICE))

        timestamp = datetime(2026, 1, 1, tzinfo=timezone.utc)
        for index in range(64):
            sample = INPUT_OPEN[index]
            bar_entity = Bar(
                time=timestamp,
                open=sample,
                high=INPUT_HIGH[index],
                low=INPUT_LOW[index],
                close=INPUT_CLOSE[index],
                volume=1000.0,
            )
            scalar_entity = Scalar(time=timestamp, value=sample)
            quote_entity = Quote(
                time=timestamp,
                bid_price=sample - 0.25,
                ask_price=sample + 0.25,
                bid_size=10.0,
                ask_size=10.0,
            )
            trade_entity = Trade(time=timestamp, price=sample, volume=50.0)

            bar_out = via_bar.update_bar(bar_entity)[0]
            scalar_out = via_scalar.update_scalar(scalar_entity)[0]
            quote_out = via_quote.update_quote(quote_entity)[0]
            trade_out = via_trade.update_trade(trade_entity)[0]

            self.assertValueClose(bar_out.value, scalar_out.value, tolerance=0.0)
            self.assertValueClose(quote_out.value, scalar_out.value, tolerance=0.0)
            self.assertValueClose(trade_out.value, scalar_out.value, tolerance=0.0)

    def test_reset_nan_skip_overflow_zero_ms_and_validation(self) -> None:
        indicator = Reflex(ReflexParams(length=10))
        for index, close_price in enumerate(INPUT_CLOSE):
            if index in (0, 2, 11, 50):
                before_state = indicator.state
                before_seen = indicator.samples_seen
                self.assertTrue(math.isnan(indicator.update(math.nan)))
                self.assertEqual(indicator.state, before_state)
                self.assertEqual(indicator.samples_seen, before_seen)
            self.assertValueClose(indicator.update(close_price), EXPECTED_L10[index])

        snapshot = indicator.state
        for bad_sample in (math.inf, -math.inf, True, '100'):
            with self.assertRaises(ValueError):
                indicator.update(bad_sample)  # type: ignore[arg-type]
            self.assertEqual(indicator.state, snapshot)

        overflow_probe = Reflex(ReflexParams(length=2))
        overflow_probe.update(1e308)
        with self.assertRaises(ValueError):
            overflow_probe.update(1e308)
        self.assertEqual(overflow_probe.samples_seen, 1)

        indicator.reset()
        self.assertFalse(indicator.is_primed())
        self.assertEqual(indicator.samples_seen, 0)
        self.assertSeriesClose(
            [indicator.update(price) for price in INPUT_CLOSE],
            EXPECTED_L10,
        )

        zero_stream = Reflex(ReflexParams(length=2))
        self.assertTrue(math.isnan(zero_stream.update(0.0)))
        self.assertTrue(math.isnan(zero_stream.update(0.0)))
        self.assertTrue(math.isnan(zero_stream.update(0.0)))
        self.assertEqual(zero_stream.update(0.0), 0.0)
        self.assertEqual(zero_stream.state.mean_square, 0.0)

        degenerate = Reflex(ReflexParams(length=1))
        self.assertEqual(degenerate.warmup_bars, 2)
        self.assertTrue(math.isnan(degenerate.update(10.0)))
        self.assertTrue(math.isnan(degenerate.update(12.0)))
        self.assertEqual(degenerate.update(15.0), 0.0)

        for bad_length in (0, -1, True, False, 20.0, '20', None, 10**18):
            with self.assertRaises(ValueError):
                Reflex(ReflexParams(length=bad_length))  # type: ignore[arg-type]

    def test_factory_creation_and_strict_validation(self) -> None:
        default_inst = create_indicator(Identifier.REFLEX, {})
        self.assertEqual(default_inst.metadata().mnemonic, "refl(20)")

        custom_inst = create_indicator(
            Identifier.REFLEX,
            {"length": 14, "barComponent": int(BarComponent.MEDIAN)},
        )
        self.assertEqual(custom_inst.metadata().mnemonic, "refl(14, hl/2)")

        for bad_params in (
            {"unknownKey": 1},
            {"length": None},
            {"length": 0},
            {"length": -5},
            {"length": 20.5},
            {"length": True},
        ):
            with self.assertRaises(ValueError):
                create_indicator(Identifier.REFLEX, bad_params)


if __name__ == "__main__":
    unittest.main()
