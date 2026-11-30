"""Unit tests for Ehlers' Synthetic Oscillator indicator."""

from __future__ import annotations

from datetime import datetime, timedelta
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
from py.indicators.john_ehlers.synthetic_oscillator import test_testdata as data
from py.indicators.john_ehlers.synthetic_oscillator.output import (
    SyntheticOscillatorOutput,
)
from py.indicators.john_ehlers.synthetic_oscillator.params import (
    SyntheticOscillatorParams,
    default_params,
    synthetic_oscillator_mnemonic,
)
from py.indicators.john_ehlers.synthetic_oscillator.synthetic_oscillator import (
    SyntheticOscillator,
)

FIXTURE_TOLERANCE = 5e-13
EXACT_TOLERANCE = 1e-13

REFERENCE_CASES: tuple[tuple[str, float, float, int, list[float]], ...] = (
    ("LB15_UB25_L4", 15.0, 25.0, 4, data.EXPECTED_LB15_UB25_L4),
    ("LB15_UB25_L8", 15.0, 25.0, 8, data.EXPECTED_LB15_UB25_L8),
    ("LB17_UB23_L8", 17.0, 23.0, 8, data.EXPECTED_LB17_UB23_L8),
    ("LB1_UB2_L4", 1.0, 2.0, 4, data.EXPECTED_LB1_UB2_L4),
    ("LB8_UB16_L4", 8.0, 16.0, 4, data.EXPECTED_LB8_UB16_L4),
    ("LB10_UB20_L4", 10.0, 20.0, 4, data.EXPECTED_LB10_UB20_L4),
    ("LB12_UB24_L4", 12.0, 24.0, 4, data.EXPECTED_LB12_UB24_L4),
    ("LB20_UB20_L4", 20.0, 20.0, 4, data.EXPECTED_LB20_UB20_L4),
    ("LB20_UB40_L4", 20.0, 40.0, 4, data.EXPECTED_LB20_UB40_L4),
    ("LB30_UB60_L4", 30.0, 60.0, 4, data.EXPECTED_LB30_UB60_L4),
    ("LB60_UB120_L4", 60.0, 120.0, 4, data.EXPECTED_LB60_UB120_L4),
    ("LB100_UB200_L4", 100.0, 200.0, 4, data.EXPECTED_LB100_UB200_L4),
    ("LB126_UB252_L4", 126.0, 252.0, 4, data.EXPECTED_LB126_UB252_L4),
    ("LB15_5_UB25_5_L4", 15.5, 25.5, 4, data.EXPECTED_LB15_5_UB25_5_L4),
    ("LB15_UB25_L1", 15.0, 25.0, 1, data.EXPECTED_LB15_UB25_L1),
    ("LB15_UB25_L12", 15.0, 25.0, 12, data.EXPECTED_LB15_UB25_L12),
)


class TestSyntheticOscillator(unittest.TestCase):
    def _assert_close_or_nan(
        self, actual: float, expected: float, tolerance: float, label: str
    ) -> None:
        if math.isnan(expected):
            self.assertTrue(math.isnan(actual), f"{label}: expected NaN, got {actual}")
        else:
            self.assertFalse(math.isnan(actual), f"{label}: expected {expected}, got NaN")
            self.assertAlmostEqual(actual, expected, delta=tolerance, msg=label)

    def test_reference_fixtures(self) -> None:
        self.assertEqual(len(data.INPUT_CLOSE), 252)
        for name, lower_bound, upper_bound, length, expected in REFERENCE_CASES:
            with self.subTest(case=name):
                self.assertEqual(len(expected), 252)
                indicator = SyntheticOscillator(
                    SyntheticOscillatorParams(
                        lower_bound=lower_bound,
                        upper_bound=upper_bound,
                        length=length,
                    )
                )
                self.assertEqual(indicator.warmup_bars, 110)
                self.assertFalse(indicator.is_primed())
                self.assertTrue(math.isnan(indicator.value))
                self.assertAlmostEqual(
                    indicator.midpoint,
                    math.sqrt(lower_bound * upper_bound),
                    delta=EXACT_TOLERANCE,
                )

                for bar_index, price in enumerate(data.INPUT_CLOSE):
                    actual = indicator.update(price)
                    self.assertEqual(indicator.samples_seen, bar_index + 1)
                    if bar_index < 110:
                        self.assertFalse(indicator.is_primed())
                        self.assertTrue(math.isnan(actual))
                    else:
                        self.assertTrue(indicator.is_primed())
                        self.assertGreaterEqual(actual, -1.0)
                        self.assertLessEqual(actual, 1.0)
                    self._assert_close_or_nan(
                        actual,
                        expected[bar_index],
                        FIXTURE_TOLERANCE,
                        f"{name}[{bar_index}]",
                    )
                    self._assert_close_or_nan(
                        indicator.value,
                        expected[bar_index],
                        FIXTURE_TOLERANCE,
                        f"{name}.value[{bar_index}]",
                    )

    def test_mnemonics_metadata_and_descriptor(self) -> None:
        self.assertEqual(synthetic_oscillator_mnemonic(), "syosc(15, 25, 4)")
        self.assertEqual(
            synthetic_oscillator_mnemonic(default_params()), "syosc(15, 25, 4)"
        )
        self.assertEqual(
            synthetic_oscillator_mnemonic(
                SyntheticOscillatorParams(
                    lower_bound=15.5,
                    upper_bound=25.5,
                    length=8,
                    bar_component=BarComponent.MEDIAN,
                )
            ),
            "syosc(15.5, 25.5, 8, hl/2)",
        )
        self.assertEqual(
            synthetic_oscillator_mnemonic(
                SyntheticOscillatorParams(quote_component=QuoteComponent.BID)
            ),
            "syosc(15, 25, 4, b)",
        )
        self.assertEqual(
            synthetic_oscillator_mnemonic(
                SyntheticOscillatorParams(trade_component=TradeComponent.VOLUME)
            ),
            "syosc(15, 25, 4, v)",
        )
        self.assertEqual(
            synthetic_oscillator_mnemonic(
                SyntheticOscillatorParams(
                    bar_component=BarComponent.OPEN,
                    quote_component=QuoteComponent.BID,
                )
            ),
            "syosc(15, 25, 4, o, b)",
        )
        self.assertEqual(
            synthetic_oscillator_mnemonic(
                SyntheticOscillatorParams(
                    bar_component=BarComponent.HIGH,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "syosc(15, 25, 4, h, v)",
        )
        self.assertEqual(
            synthetic_oscillator_mnemonic(
                SyntheticOscillatorParams(
                    quote_component=QuoteComponent.ASK,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "syosc(15, 25, 4, a, v)",
        )

        indicator = SyntheticOscillator.create_default()
        meta = indicator.metadata()
        self.assertEqual(meta.identifier, Identifier.SYNTHETIC_OSCILLATOR)
        self.assertEqual(meta.mnemonic, "syosc(15, 25, 4)")
        self.assertEqual(meta.description, "Synthetic Oscillator syosc(15, 25, 4)")
        self.assertEqual(len(meta.outputs), 1)
        self.assertEqual(meta.outputs[0].kind, int(SyntheticOscillatorOutput.VALUE))
        self.assertEqual(meta.outputs[0].shape, Shape.SCALAR)
        self.assertEqual(meta.outputs[0].mnemonic, "syosc(15, 25, 4)")

        descriptor = descriptor_of(Identifier.SYNTHETIC_OSCILLATOR)
        assert descriptor is not None
        self.assertEqual(descriptor.family, "John Ehlers")
        self.assertEqual(descriptor.adaptivity, Adaptivity.ADAPTIVE)
        self.assertEqual(descriptor.input_requirement, InputRequirement.SCALAR_INPUT)
        self.assertEqual(descriptor.volume_usage, VolumeUsage.NO_VOLUME)
        self.assertEqual(len(descriptor.outputs), 1)
        self.assertEqual(descriptor.outputs[0].role, Role.BOUNDED_OSCILLATOR)
        self.assertEqual(descriptor.outputs[0].pane, Pane.OWN)

    def test_entity_routing(self) -> None:
        bar_open = SyntheticOscillator(
            SyntheticOscillatorParams(bar_component=BarComponent.OPEN)
        )
        scalar_direct = SyntheticOscillator.create_default()
        quote_mid = SyntheticOscillator.create_default()
        trade_price = SyntheticOscillator.create_default()
        start = datetime(2026, 1, 1)

        for step in range(150):
            timestamp = start + timedelta(days=step)
            open_price = data.INPUT_OPEN[step]
            bar = Bar(
                timestamp,
                open_price,
                data.INPUT_HIGH[step],
                data.INPUT_LOW[step],
                data.INPUT_CLOSE[step],
                1000.0,
            )
            scalar = Scalar(timestamp, open_price)
            quote = Quote(timestamp, open_price - 0.5, open_price + 0.5, 10.0, 10.0)
            trade = Trade(timestamp, open_price, 50.0)

            bar_out = bar_open.update_bar(bar)[0]
            scalar_out = scalar_direct.update_scalar(scalar)[0]
            quote_out = quote_mid.update_quote(quote)[0]
            trade_out = trade_price.update_trade(trade)[0]

            assert isinstance(bar_out, Scalar)
            assert isinstance(scalar_out, Scalar)
            assert isinstance(quote_out, Scalar)
            assert isinstance(trade_out, Scalar)

            self._assert_close_or_nan(
                bar_out.value, scalar_out.value, EXACT_TOLERANCE, "bar vs scalar"
            )
            self._assert_close_or_nan(
                quote_out.value, scalar_out.value, EXACT_TOLERANCE, "quote vs scalar"
            )
            self._assert_close_or_nan(
                trade_out.value, scalar_out.value, EXACT_TOLERANCE, "trade vs scalar"
            )

    def test_scale_nan_inf_overflow_reset_and_factory_validation(self) -> None:
        baseline = SyntheticOscillator.create_default()
        scaled = SyntheticOscillator.create_default()
        for bar_index, price in enumerate(data.INPUT_CLOSE):
            base_out = baseline.update(price)
            scaled_out = scaled.update(8.0 * price)
            self._assert_close_or_nan(
                scaled_out, base_out, 1e-11, f"scale[{bar_index}]"
            )

        # NaN inputs skip without mutating state
        subject = SyntheticOscillator.create_default()
        clean = SyntheticOscillator.create_default()
        for bar_index in range(140):
            if bar_index in (0, 5, 11, 50, 109, 115):
                before_state = subject.state
                before_seen = subject.samples_seen
                nan_out = subject.update(math.nan)
                self.assertTrue(math.isnan(nan_out))
                self.assertEqual(subject.state, before_state)
                self.assertEqual(subject.samples_seen, before_seen)
            self._assert_close_or_nan(
                subject.update(data.INPUT_CLOSE[bar_index]),
                clean.update(data.INPUT_CLOSE[bar_index]),
                EXACT_TOLERANCE,
                f"nan_skip[{bar_index}]",
            )

        # Inf and invalid samples fail without mutating state
        snapshot_state = subject.state
        snapshot_seen = subject.samples_seen
        for bad_sample in (math.inf, -math.inf, True, "100"):
            with self.assertRaises(ValueError):
                subject.update(bad_sample)  # type: ignore[arg-type]
            self.assertEqual(subject.state, snapshot_state)
            self.assertEqual(subject.samples_seen, snapshot_seen)

        # Overflow fails without mutating state
        overflow_indicator = SyntheticOscillator.create_default()
        overflow_indicator.update(1e308)
        overflow_indicator.update(-1e308)
        overflow_indicator.update(1e308)
        before_overflow = overflow_indicator.state
        with self.assertRaises(ValueError):
            overflow_indicator.update(-1e308)
        self.assertEqual(overflow_indicator.state, before_overflow)

        # Reset reproduces fresh stream
        subject.reset()
        fresh = SyntheticOscillator.create_default()
        self.assertEqual(subject.state, fresh.state)
        self.assertFalse(subject.is_primed())
        self.assertTrue(math.isnan(subject.value))
        for bar_index in range(130):
            self._assert_close_or_nan(
                subject.update(data.INPUT_CLOSE[bar_index]),
                fresh.update(data.INPUT_CLOSE[bar_index]),
                EXACT_TOLERANCE,
                f"reset[{bar_index}]",
            )

        # Parameter validation
        for bad_params in (
            SyntheticOscillatorParams(lower_bound=0.0, upper_bound=25.0),
            SyntheticOscillatorParams(lower_bound=15.0, upper_bound=0.0),
            SyntheticOscillatorParams(lower_bound=25.0, upper_bound=15.0),
            SyntheticOscillatorParams(lower_bound=True, upper_bound=25.0),  # type: ignore[arg-type]
            SyntheticOscillatorParams(lower_bound=math.nan, upper_bound=25.0),
            SyntheticOscillatorParams(lower_bound=15.0, upper_bound=math.inf),
            SyntheticOscillatorParams(lower_bound=1e308, upper_bound=1e308),
            SyntheticOscillatorParams(length=0),
            SyntheticOscillatorParams(length=True),  # type: ignore[arg-type]
            SyntheticOscillatorParams(length=4.0),  # type: ignore[arg-type]
        ):
            with self.assertRaises(ValueError):
                SyntheticOscillator(bad_params)

        # Factory validation
        factory_default = create_indicator(Identifier.SYNTHETIC_OSCILLATOR, {})
        self.assertEqual(factory_default.metadata().mnemonic, "syosc(15, 25, 4)")

        factory_custom = create_indicator(
            Identifier.SYNTHETIC_OSCILLATOR,
            {
                "lowerBound": 15.5,
                "upperBound": 25.5,
                "length": 8,
                "barComponent": int(BarComponent.MEDIAN),
            },
        )
        self.assertEqual(
            factory_custom.metadata().mnemonic, "syosc(15.5, 25.5, 8, hl/2)"
        )

        for bad_dict in (
            {"unknown": 1},
            {"lowerBound": None},
            {"lowerBound": 15, "lower_bound": 15},
            {"lowerBound": 25, "upperBound": 15},
            {"length": 0},
            {"length": True},
            {"length": 4.5},
        ):
            with self.assertRaises(ValueError):
                create_indicator(Identifier.SYNTHETIC_OSCILLATOR, bad_dict)


if __name__ == "__main__":
    unittest.main()
