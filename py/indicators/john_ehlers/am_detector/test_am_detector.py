"""AMD reference, availability, entity, and transactional tests."""

import math
import unittest
from datetime import datetime, timezone

from py.indicators.john_ehlers.am_detector import AmDetector, AmDetectorParams
from py.indicators.john_ehlers.am_detector import test_testdata as data
from py.indicators.core.identifier import Identifier
from py.indicators.core.outputs.shape import Shape
from py.entities.bar import Bar
from py.entities.quote import Quote
from py.entities.trade import Trade
from py.entities.scalar import Scalar


CASES = [
    (4, 8, data.EXPECTED_E4_A8), (1, 1, data.EXPECTED_E1_A1),
    (1, 8, data.EXPECTED_E1_A8), (4, 1, data.EXPECTED_E4_A1),
    (2, 4, data.EXPECTED_E2_A4), (4, 4, data.EXPECTED_E4_A4),
    (4, 16, data.EXPECTED_E4_A16), (4, 32, data.EXPECTED_E4_A32),
    (8, 8, data.EXPECTED_E8_A8), (8, 16, data.EXPECTED_E8_A16),
    (16, 8, data.EXPECTED_E16_A8), (16, 16, data.EXPECTED_E16_A16),
    (32, 32, data.EXPECTED_E32_A32), (4, 249, data.EXPECTED_E4_A249),
    (4, 250, data.EXPECTED_E4_A250), (252, 1, data.EXPECTED_E252_A1),
]


class TestAmDetector(unittest.TestCase):
    def check_value(self, actual, expected):
        if math.isnan(expected):
            self.assertTrue(math.isnan(actual))
        else:
            self.assertTrue(math.isfinite(actual))
            self.assertAlmostEqual(actual, expected, delta=1e-13)

    def test_all_reference_cases_and_replay(self):
        time = datetime(2020, 1, 2, tzinfo=timezone.utc)
        for envelope_length, average_length, expected in CASES:
            with self.subTest(envelope_length=envelope_length, average_length=average_length):
                detector = AmDetector(AmDetectorParams(envelope_length, average_length))
                self.assertEqual(len(expected), 252)
                for replay in range(2):
                    for i, (close, opening) in enumerate(zip(data.INPUT_CLOSE, data.INPUT_OPEN)):
                        if replay == 0:
                            result = detector.update(close, opening)
                        else:
                            bar = Bar(time, opening, data.INPUT_HIGH[i], data.INPUT_LOW[i], close, 1.0)
                            output = detector.update_bar(bar)
                            self.assertEqual(len(output), 1)
                            self.assertEqual(output[0].time, time)
                            result = output[0].value
                        self.check_value(result, expected[i])
                        self.assertEqual(detector.is_primed(), i >= envelope_length + average_length - 2)
                    detector.reset()
                    self.assertFalse(detector.is_primed())
                    self.assertTrue(math.isnan(detector.value))

    def test_close_difference_equivalence(self):
        for envelope_length, average_length, _ in CASES:
            paired = AmDetector(AmDetectorParams(envelope_length, average_length))
            alternate = AmDetector(AmDetectorParams(envelope_length, average_length, 'close_difference'))
            self.assertTrue(math.isnan(alternate.update(data.INPUT_CLOSE[0])))
            for i in range(1, 252):
                self.check_value(alternate.update(data.INPUT_CLOSE[i]),
                                 paired.update(data.INPUT_CLOSE[i], data.INPUT_CLOSE[i - 1]))
            self.assertEqual(alternate.warmup_bars, paired.warmup_bars + 1)

    def test_constant_sign_spike_and_gap(self):
        for difference in (0.0, 2.0, -2.0):
            detector = AmDetector()
            for i in range(20):
                result = detector.update(100.0 + difference, 100.0)
                if i >= 10:
                    self.assertEqual(result, abs(difference))
        detector = AmDetector()
        values = [detector.update(8.0 if i == 20 else 0.0, 0.0) for i in range(45)]
        self.assertEqual(values[20:31], [1, 2, 3, 4, 4, 4, 4, 4, 3, 2, 1])
        self.assertEqual(values[31], 0.0)
        paired = AmDetector(AmDetectorParams(1, 1))
        alternate = AmDetector(AmDetectorParams(1, 1, 'close_difference'))
        paired.update(100.0, 100.0)
        alternate.update(100.0)
        self.assertEqual(paired.update(150.0, 150.0), 0.0)
        self.assertEqual(alternate.update(150.0), 50.0)

    def test_validation_and_transactional_rejection(self):
        for params in (AmDetectorParams(0, 8), AmDetectorParams(4, 0),
                       AmDetectorParams(True, 8), AmDetectorParams(4, 8.0),
                       AmDetectorParams(4, 8, 'invalid')):
            with self.assertRaises(ValueError):
                AmDetector(params)
        detector, control = AmDetector(), AmDetector()
        for close, opening in zip(data.INPUT_CLOSE[:20], data.INPUT_OPEN[:20]):
            detector.update(close, opening)
            control.update(close, opening)
        for args in ((math.nan, 1.0), (1.0, math.inf), (1.0,), (1e308, -1e308)):
            before = (detector.value, detector.samples_seen)
            with self.assertRaises(ValueError):
                detector.update(*args)
            self.assertEqual((detector.value, detector.samples_seen), before)
        self.assertEqual(detector.update(data.INPUT_CLOSE[20], data.INPUT_OPEN[20]),
                         control.update(data.INPUT_CLOSE[20], data.INPUT_OPEN[20]))
        detector = AmDetector(AmDetectorParams(1, 2))
        detector.update(1e308, 0.0)
        with self.assertRaises(ValueError):
            detector.update(1e308, 0.0)
        self.assertEqual(detector.samples_seen, 1)
        self.assertEqual(detector.update(0.0, 0.0), 5e307)
        alternate = AmDetector(AmDetectorParams(1, 1, 'close_difference'))
        with self.assertRaises(ValueError):
            alternate.update(1.0, 0.0)
        self.assertEqual(alternate.samples_seen, 0)

    def test_metadata_entities_and_factory(self):
        from py.indicators.factory.factory import create_indicator
        detector = create_indicator(Identifier.AM_DETECTOR, {})
        metadata = detector.metadata()
        self.assertEqual(metadata.mnemonic, 'amd(4,8)')
        self.assertEqual(metadata.identifier, Identifier.AM_DETECTOR)
        self.assertEqual(len(metadata.outputs), 1)
        self.assertEqual(metadata.outputs[0].shape, Shape.SCALAR)
        self.assertEqual(metadata.outputs[0].kind, 0)
        self.assertEqual(metadata.outputs[0].mnemonic, metadata.mnemonic)
        self.assertEqual(AmDetector(AmDetectorParams(1, 1, 'close_difference')).metadata().mnemonic,
                         'amd(1,1,close_difference)')
        time = datetime(2020, 1, 2, tzinfo=timezone.utc)
        entities = [Scalar(time, 10.0), Trade(time, 10.0, 1.0), Quote(time, 9.0, 11.0, 1.0, 1.0)]
        for sample, method, want in zip(entities, ('update_scalar', 'update_trade', 'update_quote'), (0.0, 0.0, 2.0)):
            detector = AmDetector(AmDetectorParams(1, 1))
            result = getattr(detector, method)(sample)[0]
            self.assertEqual(result.time, time)
            self.assertEqual(result.value, want)
            alternate = AmDetector(AmDetectorParams(1, 1, 'close_difference'))
            self.assertTrue(math.isnan(getattr(alternate, method)(sample)[0].value))
            self.assertEqual(getattr(alternate, method)(sample)[0].value, 0.0)


if __name__ == '__main__':
    unittest.main()
