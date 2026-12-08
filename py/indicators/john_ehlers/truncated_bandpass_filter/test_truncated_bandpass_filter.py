"""Unit tests for Ehlers' Truncated Bandpass Filter (TBPF) indicator."""

from __future__ import annotations

import datetime
import math
from typing import NamedTuple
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
from py.indicators.john_ehlers.truncated_bandpass_filter import (
    TruncatedBandpassFilter,
    TruncatedBandpassFilterOutput,
    TruncatedBandpassFilterParams,
    default_params,
    truncated_bandpass_filter_bandpass_mnemonic,
    truncated_bandpass_filter_mnemonic,
)
from py.indicators.john_ehlers.truncated_bandpass_filter import test_testdata as testdata

FIXTURE_TOLERANCE: float = 1e-13


class ReferenceCase(NamedTuple):
    name: str
    period: int
    bandwidth: float
    length: int
    expected_bpt: list[float]
    expected_bp: list[float]


REFERENCE_CASES: tuple[ReferenceCase, ...] = (
    ReferenceCase(
        "P20_B0_1_L10",
        20,
        0.1,
        10,
        testdata.EXPECTED_P20_B0_1_L10_BPT,
        testdata.EXPECTED_P20_B0_1_L10_BP,
    ),
    ReferenceCase(
        "P20_B0_1_L1",
        20,
        0.1,
        1,
        testdata.EXPECTED_P20_B0_1_L1_BPT,
        testdata.EXPECTED_P20_B0_1_L1_BP,
    ),
    ReferenceCase(
        "P20_B0_1_L2",
        20,
        0.1,
        2,
        testdata.EXPECTED_P20_B0_1_L2_BPT,
        testdata.EXPECTED_P20_B0_1_L2_BP,
    ),
    ReferenceCase(
        "P20_B0_1_L5",
        20,
        0.1,
        5,
        testdata.EXPECTED_P20_B0_1_L5_BPT,
        testdata.EXPECTED_P20_B0_1_L5_BP,
    ),
    ReferenceCase(
        "P20_B0_1_L20",
        20,
        0.1,
        20,
        testdata.EXPECTED_P20_B0_1_L20_BPT,
        testdata.EXPECTED_P20_B0_1_L20_BP,
    ),
    ReferenceCase(
        "P20_B0_1_L40",
        20,
        0.1,
        40,
        testdata.EXPECTED_P20_B0_1_L40_BPT,
        testdata.EXPECTED_P20_B0_1_L40_BP,
    ),
    ReferenceCase(
        "P20_B0_1_L97",
        20,
        0.1,
        97,
        testdata.EXPECTED_P20_B0_1_L97_BPT,
        testdata.EXPECTED_P20_B0_1_L97_BP,
    ),
    ReferenceCase(
        "P3_B0_1_L10",
        3,
        0.1,
        10,
        testdata.EXPECTED_P3_B0_1_L10_BPT,
        testdata.EXPECTED_P3_B0_1_L10_BP,
    ),
    ReferenceCase(
        "P5_B0_1_L10",
        5,
        0.1,
        10,
        testdata.EXPECTED_P5_B0_1_L10_BPT,
        testdata.EXPECTED_P5_B0_1_L10_BP,
    ),
    ReferenceCase(
        "P10_B0_1_L10",
        10,
        0.1,
        10,
        testdata.EXPECTED_P10_B0_1_L10_BPT,
        testdata.EXPECTED_P10_B0_1_L10_BP,
    ),
    ReferenceCase(
        "P14_B0_1_L10",
        14,
        0.1,
        10,
        testdata.EXPECTED_P14_B0_1_L10_BPT,
        testdata.EXPECTED_P14_B0_1_L10_BP,
    ),
    ReferenceCase(
        "P30_B0_1_L10",
        30,
        0.1,
        10,
        testdata.EXPECTED_P30_B0_1_L10_BPT,
        testdata.EXPECTED_P30_B0_1_L10_BP,
    ),
    ReferenceCase(
        "P48_B0_1_L10",
        48,
        0.1,
        10,
        testdata.EXPECTED_P48_B0_1_L10_BPT,
        testdata.EXPECTED_P48_B0_1_L10_BP,
    ),
    ReferenceCase(
        "P252_B0_1_L10",
        252,
        0.1,
        10,
        testdata.EXPECTED_P252_B0_1_L10_BPT,
        testdata.EXPECTED_P252_B0_1_L10_BP,
    ),
    ReferenceCase(
        "P20_B0_01_L10",
        20,
        0.01,
        10,
        testdata.EXPECTED_P20_B0_01_L10_BPT,
        testdata.EXPECTED_P20_B0_01_L10_BP,
    ),
    ReferenceCase(
        "P20_B0_25_L10",
        20,
        0.25,
        10,
        testdata.EXPECTED_P20_B0_25_L10_BPT,
        testdata.EXPECTED_P20_B0_25_L10_BP,
    ),
    ReferenceCase(
        "P20_B0_5_L10",
        20,
        0.5,
        10,
        testdata.EXPECTED_P20_B0_5_L10_BPT,
        testdata.EXPECTED_P20_B0_5_L10_BP,
    ),
    ReferenceCase(
        "P20_B1_L10",
        20,
        1.0,
        10,
        testdata.EXPECTED_P20_B1_L10_BPT,
        testdata.EXPECTED_P20_B1_L10_BP,
    ),
    ReferenceCase(
        "P10_B0_25_L5",
        10,
        0.25,
        5,
        testdata.EXPECTED_P10_B0_25_L5_BPT,
        testdata.EXPECTED_P10_B0_25_L5_BP,
    ),
    ReferenceCase(
        "P48_B0_25_L24",
        48,
        0.25,
        24,
        testdata.EXPECTED_P48_B0_25_L24_BPT,
        testdata.EXPECTED_P48_B0_25_L24_BP,
    ),
)


def _fir_weights(
    period: int,
    bandwidth: float,
    length: int,
) -> tuple[float, list[float]]:
    center = math.cos(2.0 * math.pi / period)
    gamma = math.cos(2.0 * math.pi * bandwidth / period)
    damping = 1.0 / gamma - math.sqrt(1.0 / (gamma * gamma) - 1.0)
    drive = (1.0 - damping) / 2.0
    feedback = center * (1.0 + damping)
    weights = [1.0]
    if length > 1:
        weights.append(feedback)
    while len(weights) < length:
        weights.append(feedback * weights[-1] - damping * weights[-2])
    return drive, weights


class TestTruncatedBandpassFilter(unittest.TestCase):
    def _assert_close_or_nan(
        self,
        actual: float,
        expected: float,
        label: str = "",
    ) -> None:
        if math.isnan(expected):
            self.assertTrue(
                math.isnan(actual),
                f"{label}: expected NaN, got {actual!r}",
            )
            return
        self.assertFalse(
            math.isnan(actual),
            f"{label}: expected {expected!r}, got NaN",
        )
        allowed = max(FIXTURE_TOLERANCE, FIXTURE_TOLERANCE * abs(expected))
        self.assertAlmostEqual(actual, expected, delta=allowed, msg=label)

    def test_all_twenty_reference_cases(self) -> None:
        self.assertEqual(len(REFERENCE_CASES), 20)
        for case in REFERENCE_CASES:
            with self.subTest(case=case.name):
                indicator = TruncatedBandpassFilter(
                    TruncatedBandpassFilterParams(
                        period=case.period,
                        bandwidth=case.bandwidth,
                        length=case.length,
                    )
                )
                self.assertEqual(len(case.expected_bpt), len(testdata.INPUT_CLOSE))
                self.assertEqual(len(case.expected_bp), len(testdata.INPUT_CLOSE))
                for bar_index, close_price in enumerate(testdata.INPUT_CLOSE):
                    computed = indicator.update(close_price)
                    self._assert_close_or_nan(
                        computed.truncated_bandpass,
                        case.expected_bpt[bar_index],
                        f"{case.name}[{bar_index}].bpt",
                    )
                    self._assert_close_or_nan(
                        computed.bandpass,
                        case.expected_bp[bar_index],
                        f"{case.name}[{bar_index}].bp",
                    )
                self.assertTrue(indicator.is_primed())

    def test_independent_fir_convolution_and_finite_support(self) -> None:
        for case in REFERENCE_CASES:
            with self.subTest(case=case.name):
                indicator = TruncatedBandpassFilter(
                    TruncatedBandpassFilterParams(
                        period=case.period,
                        bandwidth=case.bandwidth,
                        length=case.length,
                    )
                )
                drive, weights = _fir_weights(case.period, case.bandwidth, case.length)
                outputs = [indicator.update(price).truncated_bandpass for price in testdata.INPUT_CLOSE]
                for bar_index in range(case.length + 1, len(testdata.INPUT_CLOSE)):
                    expected = drive * sum(
                        weights[step]
                        * (
                            testdata.INPUT_CLOSE[bar_index - step]
                            - testdata.INPUT_CLOSE[bar_index - step - 2]
                        )
                        for step in range(case.length)
                    )
                    self.assertAlmostEqual(
                        outputs[bar_index],
                        expected,
                        delta=1e-12 + 1e-12 * abs(expected),
                    )

        impulse_filter = TruncatedBandpassFilter(
            TruncatedBandpassFilterParams(period=20, bandwidth=0.1, length=10)
        )
        spike_bar = 30
        impulse_outputs = [
            impulse_filter.update(1.0 if bar_index == spike_bar else 0.0)
            for bar_index in range(100)
        ]
        self.assertNotEqual(impulse_outputs[spike_bar + 11].truncated_bandpass, 0.0)
        for item in impulse_outputs[spike_bar + 12 :]:
            self.assertEqual(item.truncated_bandpass, 0.0)
        self.assertTrue(any(item.bandpass != 0.0 for item in impulse_outputs[spike_bar + 12 :]))

    def test_staged_warmups_reset_and_transactional_validation(self) -> None:
        for length in (1, 2, 10, 97):
            indicator = TruncatedBandpassFilter(
                TruncatedBandpassFilterParams(period=20, bandwidth=0.1, length=length)
            )
            self.assertEqual(indicator.bandpass_warmup_bars, 3)
            self.assertEqual(indicator.truncated_warmup_bars, length + 1)
            self.assertEqual(indicator.warmup_bars, max(3, length + 1))
            self.assertFalse(indicator.is_primed())
            for bar_index, close_price in enumerate(testdata.INPUT_CLOSE[:101]):
                computed = indicator.update(close_price)
                self.assertEqual(math.isnan(computed.bandpass), bar_index < 3)
                self.assertEqual(math.isnan(computed.truncated_bandpass), bar_index < length + 1)
                self.assertEqual(indicator.is_bandpass_primed(), bar_index >= 3)
                self.assertEqual(indicator.is_truncated_primed(), bar_index >= length + 1)
                self.assertEqual(indicator.is_primed(), bar_index >= max(3, length + 1))

        invalid_params = (
            TruncatedBandpassFilterParams(period=2),
            TruncatedBandpassFilterParams(period=20, length=0),
            TruncatedBandpassFilterParams(period=20, length=98),
            TruncatedBandpassFilterParams(period=20, bandwidth=0.0),
            TruncatedBandpassFilterParams(period=20, bandwidth=-0.1),
            TruncatedBandpassFilterParams(period=20, bandwidth=5.0),
            TruncatedBandpassFilterParams(period=20, bandwidth=math.nan),
            TruncatedBandpassFilterParams(period=20, bandwidth=math.inf),
            TruncatedBandpassFilterParams(period=20, bandwidth=1e-100),
        )
        for candidate in invalid_params:
            with self.assertRaises(ValueError):
                TruncatedBandpassFilter(candidate)

        with self.assertRaises(ValueError):
            TruncatedBandpassFilter(TruncatedBandpassFilterParams(period=True))  # type: ignore[arg-type]
        with self.assertRaises(ValueError):
            TruncatedBandpassFilter(TruncatedBandpassFilterParams(length=True))  # type: ignore[arg-type]
        with self.assertRaises(ValueError):
            TruncatedBandpassFilter(TruncatedBandpassFilterParams(bandwidth=True))  # type: ignore[arg-type]

        subject = TruncatedBandpassFilter.create_default()
        reference = TruncatedBandpassFilter.create_default()
        for close_price in testdata.INPUT_CLOSE[:25]:
            subject.update(close_price)
            reference.update(close_price)
        snapshot = subject.state()
        missing = subject.update(math.nan)
        self.assertTrue(math.isnan(missing.truncated_bandpass))
        self.assertTrue(math.isnan(missing.bandpass))
        self.assertEqual(subject.state(), snapshot)

        for bad_sample in (math.inf, -math.inf, True, "bad"):
            with self.assertRaises(ValueError):
                subject.update(bad_sample)  # type: ignore[arg-type]
            self.assertEqual(subject.state(), snapshot)

        self.assertEqual(subject.update(testdata.INPUT_CLOSE[25]), reference.update(testdata.INPUT_CLOSE[25]))

        extreme = TruncatedBandpassFilter(TruncatedBandpassFilterParams(period=20, bandwidth=0.1, length=1))
        for sample_value in (0.0, -1e308, 0.0):
            extreme.update(sample_value)
        extreme_snapshot = extreme.state()
        with self.assertRaises(ValueError):
            extreme.update(1e308)
        self.assertEqual(extreme.state(), extreme_snapshot)

        subject.reset()
        self.assertFalse(subject.is_primed())
        self.assertEqual(subject.samples_seen, 0)
        self.assertTrue(math.isnan(subject.truncated_bandpass))
        self.assertTrue(math.isnan(subject.bandpass))

    def test_mnemonics_metadata_entities_and_factory(self) -> None:
        self.assertEqual(truncated_bandpass_filter_mnemonic(default_params()), "tbpf(20, 0.1, 10)")
        self.assertEqual(
            truncated_bandpass_filter_bandpass_mnemonic(default_params()),
            "tbpf-bp(20, 0.1, 10)",
        )
        self.assertEqual(
            truncated_bandpass_filter_mnemonic(
                TruncatedBandpassFilterParams(
                    period=14,
                    bandwidth=0.25,
                    length=7,
                    bar_component=BarComponent.MEDIAN,
                )
            ),
            "tbpf(14, 0.25, 7, hl/2)",
        )
        self.assertEqual(
            truncated_bandpass_filter_mnemonic(
                TruncatedBandpassFilterParams(
                    period=14,
                    bandwidth=0.25,
                    length=7,
                    quote_component=QuoteComponent.BID,
                )
            ),
            "tbpf(14, 0.25, 7, b)",
        )
        self.assertEqual(
            truncated_bandpass_filter_mnemonic(
                TruncatedBandpassFilterParams(
                    period=14,
                    bandwidth=0.25,
                    length=7,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "tbpf(14, 0.25, 7, v)",
        )
        self.assertEqual(
            truncated_bandpass_filter_mnemonic(
                TruncatedBandpassFilterParams(
                    period=14,
                    bandwidth=0.25,
                    length=7,
                    bar_component=BarComponent.TYPICAL,
                    quote_component=QuoteComponent.ASK,
                )
            ),
            "tbpf(14, 0.25, 7, hlc/3, a)",
        )
        self.assertEqual(
            truncated_bandpass_filter_mnemonic(
                TruncatedBandpassFilterParams(
                    period=14,
                    bandwidth=0.25,
                    length=7,
                    bar_component=BarComponent.TYPICAL,
                    quote_component=QuoteComponent.ASK,
                    trade_component=TradeComponent.VOLUME,
                )
            ),
            "tbpf(14, 0.25, 7, hlc/3, a, v)",
        )

        descriptor = descriptor_of(Identifier.TRUNCATED_BANDPASS_FILTER)
        self.assertIsNotNone(descriptor)
        assert descriptor is not None
        self.assertEqual(descriptor.family, "John Ehlers")
        self.assertEqual(descriptor.adaptivity, Adaptivity.STATIC)
        self.assertEqual(descriptor.input_requirement, InputRequirement.SCALAR_INPUT)
        self.assertEqual(descriptor.volume_usage, VolumeUsage.NO_VOLUME)
        self.assertEqual(len(descriptor.outputs), 2)

        indicator = TruncatedBandpassFilter.create_default()
        meta = indicator.metadata()
        self.assertEqual(meta.identifier, Identifier.TRUNCATED_BANDPASS_FILTER)
        self.assertEqual(meta.mnemonic, "tbpf(20, 0.1, 10)")
        self.assertEqual(meta.description, "Truncated bandpass filter tbpf(20, 0.1, 10)")
        self.assertEqual(len(meta.outputs), 2)
        self.assertEqual(meta.outputs[TruncatedBandpassFilterOutput.TRUNCATED_BANDPASS].shape, Shape.SCALAR)
        self.assertEqual(
            meta.outputs[TruncatedBandpassFilterOutput.TRUNCATED_BANDPASS].mnemonic,
            "tbpf(20, 0.1, 10)",
        )
        self.assertEqual(meta.outputs[TruncatedBandpassFilterOutput.BANDPASS].shape, Shape.SCALAR)
        self.assertEqual(
            meta.outputs[TruncatedBandpassFilterOutput.BANDPASS].mnemonic,
            "tbpf-bp(20, 0.1, 10)",
        )
        self.assertEqual(descriptor.outputs[0].role, Role.OSCILLATOR)
        self.assertEqual(descriptor.outputs[0].pane, Pane.OWN)
        self.assertEqual(descriptor.outputs[1].role, Role.OSCILLATOR)
        self.assertEqual(descriptor.outputs[1].pane, Pane.OWN)

        base_time = datetime.datetime(2020, 7, 1, tzinfo=datetime.timezone.utc)
        entity_indicator = TruncatedBandpassFilter.create_default()
        for bar_index in range(20):
            bar_out = entity_indicator.update_bar(
                Bar(
                    base_time,
                    testdata.INPUT_OPEN[bar_index],
                    testdata.INPUT_HIGH[bar_index],
                    testdata.INPUT_LOW[bar_index],
                    testdata.INPUT_CLOSE[bar_index],
                    1000.0,
                )
            )
            if bar_index == 19:
                self._assert_close_or_nan(
                    bar_out[0].value,
                    testdata.EXPECTED_P20_B0_1_L10_BPT[19],
                )
                self._assert_close_or_nan(
                    bar_out[1].value,
                    testdata.EXPECTED_P20_B0_1_L10_BP[19],
                )
        scalar_out = entity_indicator.update_scalar(Scalar(base_time, testdata.INPUT_CLOSE[20]))
        self._assert_close_or_nan(scalar_out[0].value, testdata.EXPECTED_P20_B0_1_L10_BPT[20])
        quote_out = entity_indicator.update_quote(
            Quote(base_time, testdata.INPUT_CLOSE[21] - 0.5, testdata.INPUT_CLOSE[21] + 0.5, 1.0, 1.0)
        )
        self._assert_close_or_nan(quote_out[0].value, testdata.EXPECTED_P20_B0_1_L10_BPT[21])
        trade_out = entity_indicator.update_trade(Trade(base_time, testdata.INPUT_CLOSE[22], 10.0))
        self._assert_close_or_nan(trade_out[0].value, testdata.EXPECTED_P20_B0_1_L10_BPT[22])

        factory_default = create_indicator(Identifier.TRUNCATED_BANDPASS_FILTER, {})
        self.assertEqual(factory_default.metadata().mnemonic, "tbpf(20, 0.1, 10)")
        factory_custom = create_indicator(
            Identifier.TRUNCATED_BANDPASS_FILTER,
            {"period": 14, "bandwidth": 0.25, "length": 5, "barComponent": 5},
        )
        self.assertEqual(factory_custom.metadata().mnemonic, "tbpf(14, 0.25, 5, hl/2)")
        for invalid_factory_params in (
            {"unknown": 1},
            {"period": None},
            {"period": 2},
            {"length": 98},
            {"bandwidth": 0.0},
        ):
            with self.assertRaises(ValueError):
                create_indicator(Identifier.TRUNCATED_BANDPASS_FILTER, invalid_factory_params)


if __name__ == "__main__":
    unittest.main()
