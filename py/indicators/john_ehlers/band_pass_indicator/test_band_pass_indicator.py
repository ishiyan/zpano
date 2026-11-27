"""Tests for Ehlers' Band-Pass Indicator."""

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
from py.indicators.john_ehlers.band_pass_indicator import (
    BandPassIndicator,
    BandPassIndicatorOutput,
    BandPassIndicatorParams,
    band_pass_indicator_mnemonic,
    band_pass_indicator_trigger_mnemonic,
    default_params,
    format_number,
    test_testdata as data,
)

FIXTURE_TOLERANCE = 2e-13

REFERENCE_CASES: tuple[
    tuple[
        str,
        BandPassIndicatorParams,
        list[float],
        list[float],
    ],
    ...,
] = (
    (
        "P20_B0_3",
        BandPassIndicatorParams(20.0, 0.3),
        data.EXPECTED_P20_B0_3_SIGNAL,
        data.EXPECTED_P20_B0_3_TRIGGER,
    ),
    (
        "P10_B0_3",
        BandPassIndicatorParams(10.0, 0.3),
        data.EXPECTED_P10_B0_3_SIGNAL,
        data.EXPECTED_P10_B0_3_TRIGGER,
    ),
    (
        "P40_B0_3",
        BandPassIndicatorParams(40.0, 0.3),
        data.EXPECTED_P40_B0_3_SIGNAL,
        data.EXPECTED_P40_B0_3_TRIGGER,
    ),
    (
        "P60_B0_3",
        BandPassIndicatorParams(60.0, 0.3),
        data.EXPECTED_P60_B0_3_SIGNAL,
        data.EXPECTED_P60_B0_3_TRIGGER,
    ),
    (
        "P20_B0_1",
        BandPassIndicatorParams(20.0, 0.1),
        data.EXPECTED_P20_B0_1_SIGNAL,
        data.EXPECTED_P20_B0_1_TRIGGER,
    ),
    (
        "P20_B0_7",
        BandPassIndicatorParams(20.0, 0.7),
        data.EXPECTED_P20_B0_7_SIGNAL,
        data.EXPECTED_P20_B0_7_TRIGGER,
    ),
    (
        "P20_5_B0_3",
        BandPassIndicatorParams(20.5, 0.3),
        data.EXPECTED_P20_5_B0_3_SIGNAL,
        data.EXPECTED_P20_5_B0_3_TRIGGER,
    ),
    (
        "P10_B0_7",
        BandPassIndicatorParams(10.0, 0.7),
        data.EXPECTED_P10_B0_7_SIGNAL,
        data.EXPECTED_P10_B0_7_TRIGGER,
    ),
    (
        "P6_B0_3",
        BandPassIndicatorParams(6.0, 0.3),
        data.EXPECTED_P6_B0_3_SIGNAL,
        data.EXPECTED_P6_B0_3_TRIGGER,
    ),
    (
        "P6_B0_7",
        BandPassIndicatorParams(6.0, 0.7),
        data.EXPECTED_P6_B0_7_SIGNAL,
        data.EXPECTED_P6_B0_7_TRIGGER,
    ),
    (
        "P100_B0_3",
        BandPassIndicatorParams(100.0, 0.3),
        data.EXPECTED_P100_B0_3_SIGNAL,
        data.EXPECTED_P100_B0_3_TRIGGER,
    ),
    (
        "P252_B0_3",
        BandPassIndicatorParams(252.0, 0.3),
        data.EXPECTED_P252_B0_3_SIGNAL,
        data.EXPECTED_P252_B0_3_TRIGGER,
    ),
)


class TestBandPassIndicator(unittest.TestCase):
    def _assert_close_or_nan(
        self, actual: float, expected: float, context: str
    ) -> None:
        if math.isnan(expected):
            self.assertTrue(
                math.isnan(actual), f"{context}: expected NaN, got {actual}"
            )
        else:
            self.assertAlmostEqual(
                actual, expected, delta=FIXTURE_TOLERANCE, msg=context
            )

    def test_reference_fixtures(self) -> None:
        self.assertEqual(len(data.INPUT_CLOSE), 252)
        for name, params, expected_signal, expected_trigger in REFERENCE_CASES:
            with self.subTest(case=name):
                self.assertEqual(len(expected_signal), 252)
                self.assertEqual(len(expected_trigger), 252)
                indicator = BandPassIndicator(params)
                self.assertEqual(indicator.warmup_bars, 3)
                for bar_index, price in enumerate(data.INPUT_CLOSE):
                    computed = indicator.update(price)
                    self._assert_close_or_nan(
                        computed.signal,
                        expected_signal[bar_index],
                        f"{name} signal[{bar_index}]",
                    )
                    self._assert_close_or_nan(
                        computed.trigger,
                        expected_trigger[bar_index],
                        f"{name} trigger[{bar_index}]",
                    )
                    self._assert_close_or_nan(
                        indicator.signal,
                        expected_signal[bar_index],
                        f"{name} property signal[{bar_index}]",
                    )
                    self._assert_close_or_nan(
                        indicator.trigger,
                        expected_trigger[bar_index],
                        f"{name} property trigger[{bar_index}]",
                    )

    def test_mnemonics_metadata_and_descriptor(self) -> None:
        self.assertEqual(format_number(-0.0), "0")
        cases = (
            (None, "bpi(20, 0.3)", "bpi-trig(20, 0.3)"),
            (default_params(), "bpi(20, 0.3)", "bpi-trig(20, 0.3)"),
            (
                BandPassIndicatorParams(
                    bar_component=DEFAULT_BAR_COMPONENT,
                    quote_component=DEFAULT_QUOTE_COMPONENT,
                    trade_component=DEFAULT_TRADE_COMPONENT,
                ),
                "bpi(20, 0.3)",
                "bpi-trig(20, 0.3)",
            ),
            (
                BandPassIndicatorParams(period=20.5, bandwidth=0.7),
                "bpi(20.5, 0.7)",
                "bpi-trig(20.5, 0.7)",
            ),
            (
                BandPassIndicatorParams(
                    period=10.0,
                    bandwidth=0.3,
                    bar_component=BarComponent.MEDIAN,
                ),
                "bpi(10, 0.3, hl/2)",
                "bpi-trig(10, 0.3, hl/2)",
            ),
            (
                BandPassIndicatorParams(
                    period=10.0,
                    bandwidth=0.3,
                    quote_component=QuoteComponent.BID,
                ),
                "bpi(10, 0.3, b)",
                "bpi-trig(10, 0.3, b)",
            ),
            (
                BandPassIndicatorParams(
                    period=10.0,
                    bandwidth=0.3,
                    trade_component=TradeComponent.VOLUME,
                ),
                "bpi(10, 0.3, v)",
                "bpi-trig(10, 0.3, v)",
            ),
            (
                BandPassIndicatorParams(
                    period=10.0,
                    bandwidth=0.3,
                    bar_component=BarComponent.TYPICAL,
                    quote_component=QuoteComponent.ASK,
                ),
                "bpi(10, 0.3, hlc/3, a)",
                "bpi-trig(10, 0.3, hlc/3, a)",
            ),
            (
                BandPassIndicatorParams(
                    period=10.0,
                    bandwidth=0.3,
                    bar_component=BarComponent.OPEN,
                    trade_component=TradeComponent.VOLUME,
                ),
                "bpi(10, 0.3, o, v)",
                "bpi-trig(10, 0.3, o, v)",
            ),
            (
                BandPassIndicatorParams(
                    period=10.0,
                    bandwidth=0.3,
                    quote_component=QuoteComponent.SPREAD_BP,
                    trade_component=TradeComponent.VOLUME,
                ),
                "bpi(10, 0.3, spread bp, v)",
                "bpi-trig(10, 0.3, spread bp, v)",
            ),
            (
                BandPassIndicatorParams(
                    period=20.5,
                    bandwidth=0.3,
                    bar_component=BarComponent.WEIGHTED,
                    quote_component=QuoteComponent.WEIGHTED_MID,
                    trade_component=TradeComponent.VOLUME,
                ),
                "bpi(20.5, 0.3, hlcc/4, (bas+abs)/(bs+as), v)",
                "bpi-trig(20.5, 0.3, hlcc/4, (bas+abs)/(bs+as), v)",
            ),
        )
        for params, expected_primary, expected_trigger in cases:
            with self.subTest(expected_primary=expected_primary):
                self.assertEqual(
                    band_pass_indicator_mnemonic(params), expected_primary
                )
                self.assertEqual(
                    band_pass_indicator_trigger_mnemonic(params),
                    expected_trigger,
                )

        indicator = BandPassIndicator.create_default()
        meta = indicator.metadata()
        self.assertEqual(meta.identifier, Identifier.BAND_PASS_INDICATOR)
        self.assertEqual(meta.mnemonic, "bpi(20, 0.3)")
        self.assertEqual(meta.description, "Band-pass indicator bpi(20, 0.3)")
        self.assertEqual(len(meta.outputs), 2)
        self.assertEqual(meta.outputs[0].kind, int(BandPassIndicatorOutput.SIGNAL))
        self.assertEqual(meta.outputs[0].shape, Shape.SCALAR)
        self.assertEqual(meta.outputs[0].mnemonic, "bpi(20, 0.3)")
        self.assertEqual(
            meta.outputs[0].description, "Band-pass indicator bpi(20, 0.3)"
        )
        self.assertEqual(
            meta.outputs[1].kind, int(BandPassIndicatorOutput.TRIGGER)
        )
        self.assertEqual(meta.outputs[1].shape, Shape.SCALAR)
        self.assertEqual(meta.outputs[1].mnemonic, "bpi-trig(20, 0.3)")
        self.assertEqual(
            meta.outputs[1].description,
            "Band-pass indicator trigger bpi-trig(20, 0.3)",
        )

        descriptor = descriptor_of(Identifier.BAND_PASS_INDICATOR)
        self.assertIsNotNone(descriptor)
        assert descriptor is not None
        self.assertEqual(descriptor.family, "John Ehlers")
        self.assertEqual(descriptor.adaptivity, Adaptivity.STATIC)
        self.assertEqual(
            descriptor.input_requirement, InputRequirement.SCALAR_INPUT
        )
        self.assertEqual(descriptor.volume_usage, VolumeUsage.NO_VOLUME)
        self.assertEqual(len(descriptor.outputs), 2)
        self.assertEqual(descriptor.outputs[0].role, Role.OSCILLATOR)
        self.assertEqual(descriptor.outputs[0].pane, Pane.OWN)
        self.assertEqual(descriptor.outputs[1].role, Role.SIGNAL)
        self.assertEqual(descriptor.outputs[1].pane, Pane.OWN)

    def test_entity_routing(self) -> None:
        base_time = datetime.datetime(2026, 1, 1, tzinfo=datetime.timezone.utc)
        bar_open = BandPassIndicator(
            BandPassIndicatorParams(bar_component=BarComponent.OPEN)
        )
        bar_median = BandPassIndicator(
            BandPassIndicatorParams(bar_component=BarComponent.MEDIAN)
        )
        direct_open = BandPassIndicator.create_default()
        direct_median = BandPassIndicator.create_default()
        for bar_index in range(40):
            stamp = base_time + datetime.timedelta(days=bar_index)
            bar = Bar(
                stamp,
                data.INPUT_OPEN[bar_index],
                data.INPUT_HIGH[bar_index],
                data.INPUT_LOW[bar_index],
                data.INPUT_CLOSE[bar_index],
                1000.0,
            )
            wrapped_open = bar_open.update_bar(bar)
            expected_open = direct_open.update(data.INPUT_OPEN[bar_index])
            self.assertEqual(len(wrapped_open), 2)
            open_signal = wrapped_open[BandPassIndicatorOutput.SIGNAL]
            open_trigger = wrapped_open[BandPassIndicatorOutput.TRIGGER]
            assert isinstance(open_signal, Scalar)
            assert isinstance(open_trigger, Scalar)
            self.assertEqual(open_signal.time, stamp)
            self.assertEqual(open_trigger.time, stamp)
            self._assert_close_or_nan(
                open_signal.value, expected_open.signal, f"open[{bar_index}] signal"
            )
            self._assert_close_or_nan(
                open_trigger.value,
                expected_open.trigger,
                f"open[{bar_index}] trigger",
            )

            wrapped_median = bar_median.update_bar(bar)
            expected_median = direct_median.update(
                0.5 * (data.INPUT_HIGH[bar_index] + data.INPUT_LOW[bar_index])
            )
            median_signal = wrapped_median[BandPassIndicatorOutput.SIGNAL]
            median_trigger = wrapped_median[BandPassIndicatorOutput.TRIGGER]
            assert isinstance(median_signal, Scalar)
            assert isinstance(median_trigger, Scalar)
            self._assert_close_or_nan(
                median_signal.value,
                expected_median.signal,
                f"median[{bar_index}] signal",
            )
            self._assert_close_or_nan(
                median_trigger.value,
                expected_median.trigger,
                f"median[{bar_index}] trigger",
            )

        scalar_ind = BandPassIndicator.create_default()
        quote_ind = BandPassIndicator(
            BandPassIndicatorParams(quote_component=QuoteComponent.WEIGHTED)
        )
        trade_ind = BandPassIndicator(
            BandPassIndicatorParams(trade_component=TradeComponent.VOLUME)
        )
        direct_scalar = BandPassIndicator.create_default()
        direct_quote = BandPassIndicator.create_default()
        direct_trade = BandPassIndicator.create_default()
        for bar_index, price in enumerate(data.INPUT_CLOSE[:30]):
            stamp = base_time + datetime.timedelta(minutes=bar_index)
            scalar_out = scalar_ind.update_scalar(Scalar(stamp, price))
            scalar_ref = direct_scalar.update(price)
            assert isinstance(scalar_out[0], Scalar)
            assert isinstance(scalar_out[1], Scalar)
            self._assert_close_or_nan(
                scalar_out[0].value, scalar_ref.signal, "scalar signal"
            )
            self._assert_close_or_nan(
                scalar_out[1].value, scalar_ref.trigger, "scalar trigger"
            )

            quote = Quote(stamp, price - 0.5, price + 0.5, 100.0, 300.0)
            quote_out = quote_ind.update_quote(quote)
            quote_ref = direct_quote.update(quote.weighted())
            assert isinstance(quote_out[0], Scalar)
            assert isinstance(quote_out[1], Scalar)
            self._assert_close_or_nan(
                quote_out[0].value, quote_ref.signal, "quote signal"
            )
            self._assert_close_or_nan(
                quote_out[1].value, quote_ref.trigger, "quote trigger"
            )

            trade = Trade(stamp, price, price * 10.0)
            trade_out = trade_ind.update_trade(trade)
            trade_ref = direct_trade.update(trade.volume)
            assert isinstance(trade_out[0], Scalar)
            assert isinstance(trade_out[1], Scalar)
            self._assert_close_or_nan(
                trade_out[0].value, trade_ref.signal, "trade signal"
            )
            self._assert_close_or_nan(
                trade_out[1].value, trade_ref.trigger, "trade trigger"
            )

    def test_analytic_scale_and_recurrence_properties(self) -> None:
        base_ind = BandPassIndicator.create_default()
        scaled_ind = BandPassIndicator.create_default()
        angle = 1.5 * 0.3 * 2.0 * math.pi / 20.0
        alpha = (math.cos(angle) + math.sin(angle) - 1.0) / math.cos(angle)
        previous_signal = 0.0
        previous_trigger = 0.0
        max_difference = 0.0

        for bar_index, price in enumerate(data.INPUT_CLOSE):
            base_ind.update(price)
            scaled_ind.update(price * 8.0)
            state = base_ind.state
            scaled_state = scaled_ind.state
            if bar_index < 2:
                self.assertEqual(state.band_pass, 0.0)
            self.assertLessEqual(abs(state.signal), 1.0)
            expected_trigger = (
                (1.0 + alpha / 2.0) * (state.signal - previous_signal)
                + (1.0 - alpha) * previous_trigger
            )
            self._assert_close_or_nan(
                state.trigger, expected_trigger, f"trigger[{bar_index}]"
            )
            self._assert_close_or_nan(
                state.signal, scaled_state.signal, f"scale signal[{bar_index}]"
            )
            self._assert_close_or_nan(
                state.trigger, scaled_state.trigger, f"scale trigger[{bar_index}]"
            )
            max_difference = max(
                max_difference, abs(state.trigger - 0.9 * previous_signal)
            )
            previous_signal = state.signal
            previous_trigger = state.trigger
        self.assertGreater(max_difference, 0.2)

    def test_priming_nan_reset_and_validation(self) -> None:
        zero_ind = BandPassIndicator.create_default()
        self.assertEqual(zero_ind.warmup_bars, 3)
        for step in range(1, 10):
            computed = zero_ind.update(0.0)
            self.assertEqual(zero_ind.is_primed(), step >= 4)
            self.assertEqual(zero_ind.samples_seen, step)
            if step < 4:
                self.assertTrue(math.isnan(computed.signal))
                self.assertTrue(math.isnan(computed.trigger))
            else:
                self.assertEqual(computed.signal, 0.0)
                self.assertEqual(computed.trigger, 0.0)

        boundary_ind = BandPassIndicator.create_default()
        for _ in range(boundary_ind.warmup_bars):
            boundary_out = boundary_ind.update(100.0)
            self.assertTrue(math.isnan(boundary_out.signal))
            self.assertTrue(math.isnan(boundary_out.trigger))
        primed_out = boundary_ind.update(101.0)
        self.assertTrue(math.isfinite(primed_out.signal))
        self.assertTrue(math.isfinite(primed_out.trigger))

        subject = BandPassIndicator.create_default()
        reference = BandPassIndicator.create_default()
        for bar_index, price in enumerate(data.INPUT_CLOSE[:60]):
            if bar_index in (0, 2, 3, 15, 42):
                before_state = subject.state
                before_output = subject.output
                nan_result = subject.update(math.nan)
                self.assertTrue(math.isnan(nan_result.signal))
                self.assertTrue(math.isnan(nan_result.trigger))
                self.assertEqual(subject.state, before_state)
                if math.isnan(before_output.signal):
                    self.assertTrue(math.isnan(subject.output.signal))
                else:
                    self.assertEqual(subject.output, before_output)
            sub_out = subject.update(price)
            ref_out = reference.update(price)
            self._assert_close_or_nan(
                sub_out.signal, ref_out.signal, "nan skip signal"
            )
            self._assert_close_or_nan(
                sub_out.trigger, ref_out.trigger, "nan skip trigger"
            )

        snapshot = subject.state
        for invalid_sample in (math.inf, -math.inf, True, "100.0"):  # type: ignore[list-item]
            with self.assertRaises(ValueError):
                subject.update(invalid_sample)  # type: ignore[arg-type]
            self.assertEqual(subject.state, snapshot)

        overflow_ind = BandPassIndicator.create_default()
        overflow_ind.update(-1e308)
        overflow_before = overflow_ind.state
        with self.assertRaises(ValueError):
            overflow_ind.update(1e308)
        self.assertEqual(overflow_ind.state, overflow_before)

        subject.reset()
        fresh = BandPassIndicator.create_default()
        self.assertEqual(subject.state, fresh.state)
        self.assertFalse(subject.is_primed())
        for price in data.INPUT_CLOSE[:40]:
            self._assert_close_or_nan(
                subject.update(price).trigger,
                fresh.update(price).trigger,
                "post-reset",
            )

        for bad_params in (
            BandPassIndicatorParams(period=5.0),
            BandPassIndicatorParams(period=5.999999),
            BandPassIndicatorParams(period=0.0),
            BandPassIndicatorParams(period=math.nan),
            BandPassIndicatorParams(period=math.inf),
            BandPassIndicatorParams(bandwidth=0.0),
            BandPassIndicatorParams(bandwidth=-0.1),
            BandPassIndicatorParams(bandwidth=math.nan),
            BandPassIndicatorParams(bandwidth=math.inf),
            BandPassIndicatorParams(period=6.0, bandwidth=1.0),
            BandPassIndicatorParams(period=20.0, bandwidth=20.0 / 6.0),
            BandPassIndicatorParams(bandwidth=1e-300),
            BandPassIndicatorParams(period=1e300),
            BandPassIndicatorParams(period=True),  # type: ignore[arg-type]
            BandPassIndicatorParams(bandwidth=True),  # type: ignore[arg-type]
            BandPassIndicatorParams(bandwidth=False),  # type: ignore[arg-type]
        ):
            with self.subTest(bad_params=bad_params), self.assertRaises(ValueError):
                BandPassIndicator(bad_params)

    def test_factory_registration(self) -> None:
        default_ind = create_indicator(Identifier.BAND_PASS_INDICATOR)
        self.assertEqual(default_ind.metadata().mnemonic, "bpi(20, 0.3)")

        custom_ind = create_indicator(
            Identifier.BAND_PASS_INDICATOR,
            {
                "period": 20.5,
                "bandwidth": 0.7,
                "barComponent": int(BarComponent.MEDIAN),
            },
        )
        self.assertEqual(custom_ind.metadata().mnemonic, "bpi(20.5, 0.7, hl/2)")

        for bad_dict in (
            {"unknownKey": 1},
            {"period": None},
            {"bandwidth": None},
            {"period": 5},
            {"bandwidth": 0},
            {"period": 6, "bandwidth": 1},
            {"period": True},
            {"bandwidth": False},
            {"barComponent": int(BarComponent.MEDIAN), "bar_component": BarComponent.MEDIAN},
            {"barComponent": True},
        ):
            with self.subTest(bad_dict=bad_dict), self.assertRaises(ValueError):
                create_indicator(Identifier.BAND_PASS_INDICATOR, bad_dict)


if __name__ == "__main__":
    unittest.main()
