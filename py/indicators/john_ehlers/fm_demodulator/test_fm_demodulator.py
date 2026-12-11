"""FMD reference, startup, entity, and transactional checks."""

import math
import unittest
from datetime import datetime, timezone

from py.entities.bar import Bar
from py.entities.quote import Quote
from py.entities.scalar import Scalar
from py.entities.trade import Trade
from py.indicators.core.identifier import Identifier
from py.indicators.core.outputs.shape import Shape
from py.indicators.factory.factory import create_indicator
from py.indicators.john_ehlers.fm_demodulator import (
    FmDemodulator, FmDemodulatorParams, FmDemodulatorOutput,
    default_params, fm_demodulator_mnemonic,
)
from py.indicators.john_ehlers.fm_demodulator import test_testdata as data


CASES = [
    (30, data.EXPECTED_P30), (1, data.EXPECTED_P1), (2, data.EXPECTED_P2),
    (3, data.EXPECTED_P3), (5, data.EXPECTED_P5), (8, data.EXPECTED_P8),
    (10, data.EXPECTED_P10), (14, data.EXPECTED_P14), (20, data.EXPECTED_P20),
    (48, data.EXPECTED_P48), (60, data.EXPECTED_P60), (100, data.EXPECTED_P100),
    (126, data.EXPECTED_P126), (252, data.EXPECTED_P252),
]


class TestFmDemodulator(unittest.TestCase):
    def check_value(self, actual, expected):
        if math.isnan(expected):
            self.assertTrue(math.isnan(actual))
        else:
            self.assertTrue(math.isfinite(actual))
            self.assertAlmostEqual(actual, expected, delta=1e-13)

    def test_all_reference_cases_and_replay(self):
        time = datetime(2020, 1, 2, tzinfo=timezone.utc)
        self.assertEqual(len(data.INPUT_CLOSE), 252)
        for period, expected in CASES:
            with self.subTest(period=period):
                detector = FmDemodulator(FmDemodulatorParams(period))
                self.assertEqual(len(expected), 252)
                self.assertEqual(detector.warmup_bars, 0)
                self.assertFalse(detector.is_primed())
                for replay in range(2):
                    for i, close in enumerate(data.INPUT_CLOSE):
                        if replay == 0:
                            result = detector.update(close, data.INPUT_OPEN[i])
                        else:
                            bar = Bar(time, data.INPUT_OPEN[i], data.INPUT_HIGH[i],
                                      data.INPUT_LOW[i], close, 1.0)
                            output = detector.update_bar(bar)
                            self.assertEqual(len(output), 1)
                            self.assertEqual(output[0].time, time)
                            result = output[0].value
                        self.check_value(result, expected[i])
                        self.assertEqual(detector.value, result)
                        self.assertEqual(detector.output, result)
                        self.assertTrue(detector.is_primed())
                        self.assertEqual(detector.samples_seen, i + 1)
                    detector.reset()
                    self.assertFalse(detector.is_primed())
                    self.assertTrue(math.isnan(detector.value))
                    self.assertEqual(detector.samples_seen, 0)

    def test_close_difference_equivalence(self):
        for period, _ in CASES:
            paired = FmDemodulator(FmDemodulatorParams(period))
            alternate = FmDemodulator(FmDemodulatorParams(period, 'close_difference'))
            self.check_value(alternate.update(data.INPUT_CLOSE[0]), math.nan)
            self.assertFalse(alternate.is_primed())
            self.assertEqual(alternate.warmup_bars, 1)
            for i in range(1, 252):
                self.assertEqual(alternate.update(data.INPUT_CLOSE[i]),
                                 paired.update(data.INPUT_CLOSE[i], data.INPUT_CLOSE[i - 1]))
                self.assertTrue(alternate.is_primed())

    def test_raw_startup_and_separate_feedback(self):
        detector = FmDemodulator()
        self.assertEqual(detector.update(10.0, 0.0), 10.0)
        self.assertEqual(detector.update(-20.0, 0.0), -20.0)
        angle = math.sqrt(2.0) * math.pi / 30
        radius = math.exp(-angle)
        feedback1 = 2.0 * radius * math.cos(angle)
        feedback2 = -radius * radius
        gain = 1.0 - feedback1 - feedback2
        expected = gain * (-1.0) / 2.0 + feedback1 * (-20.0) + feedback2 * 10.0
        self.check_value(detector.update(0.0, 0.0), expected)

    def test_limiter_and_saturated_sequence(self):
        detector = FmDemodulator()
        detector.update(0.0, 0.0)
        detector.update(0.0, 0.0)
        for difference, limited in [(0.05, 0.5), (-0.05, -0.5), (0.1, 1.0),
                                    (-0.1, -1.0), (10.0, 1.0), (-10.0, -1.0), (0.0, 0.0)]:
            expected = detector._c1 * (limited + detector._limited1) / 2.0 \
                + detector._c2 * detector._output1 + detector._c3 * detector._output2
            self.check_value(detector.update(difference, 0.0), expected)
        small, large = FmDemodulator(), FmDemodulator()
        for _ in range(2):
            small.update(0.0, 0.0)
            large.update(0.0, 0.0)
        for i in range(60):
            sign = 1.0 if i % 3 else -1.0
            self.assertEqual(small.update(sign * 0.2, 0.0), large.update(sign * 100.0, 0.0))

    def test_steady_state_and_gap_exclusion(self):
        for difference, target in [(0.0, 0.0), (0.05, 0.5), (2.0, 1.0), (-2.0, -1.0)]:
            detector = FmDemodulator(FmDemodulatorParams(10))
            for _ in range(300):
                value = detector.update(difference, 0.0)
            self.check_value(value, target)
        paired = FmDemodulator()
        alternate = FmDemodulator(FmDemodulatorParams(input_mode='close_difference'))
        paired.update(100.0, 100.0)
        alternate.update(100.0)
        self.assertEqual(paired.update(150.0, 150.0), 0.0)
        self.assertEqual(alternate.update(150.0), 50.0)

    def test_validation_and_transactional_rejection(self):
        for period in (0, -1, 30.0, True, 10**20):
            with self.assertRaises(ValueError):
                FmDemodulator(FmDemodulatorParams(period))
        with self.assertRaises(ValueError):
            FmDemodulator(FmDemodulatorParams(input_mode='bad'))
        detector, control = FmDemodulator(), FmDemodulator()
        for i in range(20):
            detector.update(data.INPUT_CLOSE[i], data.INPUT_OPEN[i])
            control.update(data.INPUT_CLOSE[i], data.INPUT_OPEN[i])
        for args in [(math.nan, 1.0), (1.0, math.inf), (1.0,), (1e308, -1e308), (1e308, 0.0)]:
            before = detector.__dict__.copy()
            with self.assertRaises(ValueError):
                detector.update(*args)
            self.assertEqual(detector.__dict__, before)
        self.assertEqual(detector.update(data.INPUT_CLOSE[20], data.INPUT_OPEN[20]),
                         control.update(data.INPUT_CLOSE[20], data.INPUT_OPEN[20]))
        alternate = FmDemodulator(FmDemodulatorParams(input_mode='close_difference'))
        with self.assertRaises(ValueError):
            alternate.update(1.0, 0.0)
        self.assertEqual(alternate.samples_seen, 0)
        overflow = FmDemodulator(FmDemodulatorParams(252))
        overflow.update(-1e307, 0.0)
        overflow.update(1e307, 0.0)
        for _ in range(252):
            before = overflow.__dict__.copy()
            try:
                overflow.update(0.0, 0.0)
            except ValueError:
                self.assertEqual(overflow.__dict__, before)
                break
        else:
            self.fail('expected recurrence overflow')

    def test_metadata_entities_and_factory(self):
        self.assertEqual(default_params(), FmDemodulatorParams())
        self.assertEqual(fm_demodulator_mnemonic(default_params()), 'fmd(30)')
        detector = create_indicator(Identifier.FM_DEMODULATOR, {})
        metadata = detector.metadata()
        self.assertEqual(metadata.identifier, Identifier.FM_DEMODULATOR)
        self.assertEqual(metadata.mnemonic, 'fmd(30)')
        self.assertEqual(metadata.description, 'FM Demodulator (FMD) fmd(30)')
        self.assertEqual(len(metadata.outputs), 1)
        self.assertEqual(metadata.outputs[0].shape, Shape.SCALAR)
        self.assertEqual(metadata.outputs[0].kind, FmDemodulatorOutput.VALUE)
        self.assertEqual(metadata.outputs[0].mnemonic, metadata.mnemonic)
        alternate = create_indicator(Identifier.FM_DEMODULATOR, {'inputMode': 'close_difference'})
        self.assertEqual(alternate.metadata().mnemonic, 'fmd(30,close_difference)')
        self.assertEqual(create_indicator(Identifier.FM_DEMODULATOR, {'period': 1}).period, 1)
        for params in [{'period': 0}, {'period': 1.5}, {'period': True},
                       {'inputMode': 'bad'}, {'unknown': 1}]:
            with self.assertRaises(ValueError):
                create_indicator(Identifier.FM_DEMODULATOR, params)
        time = datetime(2020, 1, 2, tzinfo=timezone.utc)
        for method, sample, expected in [
                ('update_scalar', Scalar(time, 10.0), 0.0),
                ('update_trade', Trade(time, 10.0, 1.0), 0.0),
                ('update_quote', Quote(time, 9.0, 11.0, 1.0, 1.0), 2.0)]:
            output = getattr(FmDemodulator(), method)(sample)
            self.assertEqual(len(output), 1)
            self.assertEqual(output[0].time, time)
            self.assertEqual(output[0].value, expected)
            detector = FmDemodulator(FmDemodulatorParams(input_mode='close_difference'))
            self.check_value(getattr(detector, method)(sample)[0].value, math.nan)
            self.assertEqual(getattr(detector, method)(sample)[0].value, 0.0)


if __name__ == '__main__':
    unittest.main()
