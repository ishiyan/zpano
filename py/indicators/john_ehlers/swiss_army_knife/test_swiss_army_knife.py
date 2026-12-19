"""Swiss Army Knife streaming, metadata, and factory tests."""

from datetime import datetime
import math
import unittest

from py.entities.bar import Bar
from py.entities.bar_component import BarComponent
from py.entities.quote import Quote
from py.entities.quote_component import QuoteComponent
from py.entities.scalar import Scalar
from py.entities.trade import Trade
from py.entities.trade_component import TradeComponent
from py.indicators.core.identifier import Identifier
from py.indicators.core.outputs.shape import Shape
from py.indicators.factory.factory import create_indicator
from py.indicators.john_ehlers.swiss_army_knife import (
    SwissArmyKnife, SwissArmyKnifeOutput, SwissArmyKnifeParams, default_params,
    swiss_army_knife_mnemonic, test_testdata as data,
)


REFERENCE_CASES = (
    ("EMA", 0, 20, 0.1, data.EXPECTED_TEMA_N0_P20_D0_1),
    ("SMA", 20, 20, 0.1, data.EXPECTED_TSMA_N20_P20_D0_1),
    ("Gauss", 0, 20, 0.1, data.EXPECTED_TGAUSS_N0_P20_D0_1),
    ("Butter", 0, 20, 0.1, data.EXPECTED_TBUTTER_N0_P20_D0_1),
    ("Smooth", 0, 20, 0.1, data.EXPECTED_TSMOOTH_N0_P20_D0_1),
    ("HP", 0, 20, 0.1, data.EXPECTED_THP_N0_P20_D0_1),
    ("2PHP", 0, 20, 0.1, data.EXPECTED_T2PHP_N0_P20_D0_1),
    ("BP", 0, 20, 0.1, data.EXPECTED_TBP_N0_P20_D0_1),
    ("BS", 0, 20, 0.1, data.EXPECTED_TBS_N0_P20_D0_1),
    ("EMA", 0, 5, 0.1, data.EXPECTED_TEMA_N0_P5_D0_1),
    ("Gauss", 0, 5, 0.1, data.EXPECTED_TGAUSS_N0_P5_D0_1),
    ("Butter", 0, 5, 0.1, data.EXPECTED_TBUTTER_N0_P5_D0_1),
    ("HP", 0, 5, 0.1, data.EXPECTED_THP_N0_P5_D0_1),
    ("2PHP", 0, 5, 0.1, data.EXPECTED_T2PHP_N0_P5_D0_1),
    ("BP", 0, 5, 0.1, data.EXPECTED_TBP_N0_P5_D0_1),
    ("BS", 0, 5, 0.1, data.EXPECTED_TBS_N0_P5_D0_1),
    ("EMA", 0, 50, 0.1, data.EXPECTED_TEMA_N0_P50_D0_1),
    ("Gauss", 0, 50, 0.1, data.EXPECTED_TGAUSS_N0_P50_D0_1),
    ("Butter", 0, 50, 0.1, data.EXPECTED_TBUTTER_N0_P50_D0_1),
    ("HP", 0, 50, 0.1, data.EXPECTED_THP_N0_P50_D0_1),
    ("2PHP", 0, 50, 0.1, data.EXPECTED_T2PHP_N0_P50_D0_1),
    ("BP", 0, 50, 0.1, data.EXPECTED_TBP_N0_P50_D0_1),
    ("BS", 0, 50, 0.1, data.EXPECTED_TBS_N0_P50_D0_1),
    ("BP", 0, 20, 0.05, data.EXPECTED_TBP_N0_P20_D0_05),
    ("BS", 0, 20, 0.05, data.EXPECTED_TBS_N0_P20_D0_05),
    ("BP", 0, 20, 0.5, data.EXPECTED_TBP_N0_P20_D0_5),
    ("BS", 0, 20, 0.5, data.EXPECTED_TBS_N0_P20_D0_5),
    ("SMA", 1, 20, 0.1, data.EXPECTED_TSMA_N1_P20_D0_1),
    ("SMA", 5, 20, 0.1, data.EXPECTED_TSMA_N5_P20_D0_1),
    ("SMA", 251, 20, 0.1, data.EXPECTED_TSMA_N251_P20_D0_1),
    ("SMA", 252, 20, 0.1, data.EXPECTED_TSMA_N252_P20_D0_1),
    ("Gauss", 5, 20, 0.1, data.EXPECTED_TGAUSS_N5_P20_D0_1),
    ("HP", 5, 20, 0.1, data.EXPECTED_THP_N5_P20_D0_1),
    ("BP", 5, 20, 0.1, data.EXPECTED_TBP_N5_P20_D0_1),
    ("Smooth", 5, 20, 0.1, data.EXPECTED_TSMOOTH_N5_P20_D0_1),
    ("BP", 0, 20.5, 0.1, data.EXPECTED_TBP_N0_P20_5_D0_1),
)


class TestSwissArmyKnife(unittest.TestCase):
    def assert_value(self, actual: float, expected: float) -> None:
        if math.isnan(expected):
            self.assertTrue(math.isnan(actual))
        else:
            self.assertAlmostEqual(actual, expected, delta=3e-11 * max(1, abs(expected)))

    def test_reference_cases(self) -> None:
        self.assertEqual(default_params(), SwissArmyKnifeParams("BP", 0, 20, 0.1))
        self.assertEqual(len(REFERENCE_CASES), 36)
        for mode, n, period, delta, expected in REFERENCE_CASES:
            with self.subTest(mode=mode, n=n, period=period, delta=delta):
                indicator = SwissArmyKnife(SwissArmyKnifeParams(mode, n, period, delta))
                self.assertEqual(indicator.warmup_bars(), n)
                self.assertFalse(indicator.is_primed())
                self.assertTrue(math.isnan(indicator.value()))
                for i, (sample, wanted) in enumerate(zip(data.INPUT_CLOSE, expected, strict=True)):
                    actual = indicator.update(sample)
                    self.assert_value(actual, wanted)
                    self.assert_value(indicator.value(), actual)
                    self.assertEqual(indicator.is_primed(), i >= n)

    def test_missing_invalid_and_reset(self) -> None:
        indicator = SwissArmyKnife(SwissArmyKnifeParams("SMA", 5))
        for _ in range(2):
            self.assertFalse(indicator.is_primed())
            self.assertTrue(math.isnan(indicator.value()))
            for sample, expected in zip(data.INPUT_CLOSE, data.EXPECTED_TSMA_N5_P20_D0_1):
                before, primed = indicator.value(), indicator.is_primed()
                self.assertTrue(math.isnan(indicator.update(math.nan)))
                for invalid in (math.inf, -math.inf, True, "1", 10 ** 400):
                    with self.assertRaises(ValueError):
                        indicator.update(invalid)
                self.assert_value(indicator.value(), before)
                self.assertEqual(indicator.is_primed(), primed)
                self.assert_value(indicator.update(sample), expected)
            indicator.reset()

        smooth = SwissArmyKnife(SwissArmyKnifeParams("Smooth"))
        last = smooth.update(1e308)
        for _ in range(2):
            with self.assertRaisesRegex(ValueError, "non-finite filter arithmetic"):
                smooth.update(0.0)
            self.assertEqual(smooth.value(), last)

    def test_metadata_and_mnemonics(self) -> None:
        cases = (
            ({}, ""),
            ({"bar_component": BarComponent.OPEN}, ", o"),
            ({"quote_component": QuoteComponent.BID}, ", b"),
            ({"trade_component": TradeComponent.VOLUME}, ", v"),
            ({"bar_component": BarComponent.OPEN, "quote_component": QuoteComponent.BID}, ", o, b"),
            ({"bar_component": BarComponent.OPEN, "trade_component": TradeComponent.VOLUME}, ", o, v"),
            ({"quote_component": QuoteComponent.BID, "trade_component": TradeComponent.VOLUME}, ", b, v"),
        )
        for components, suffix in cases:
            params = SwissArmyKnifeParams("2PHP", 5, 20.5, 0.1, **components)
            expected = f"sakn(2PHP, 5, 20.5, 0.1{suffix})"
            metadata = SwissArmyKnife(params).metadata()
            self.assertEqual(swiss_army_knife_mnemonic(params), expected)
            self.assertEqual(metadata.identifier, Identifier.SWISS_ARMY_KNIFE)
            self.assertEqual(metadata.mnemonic, expected)
            self.assertEqual(metadata.description, f"Swiss Army Knife (SAKN) {expected}")
            output, = metadata.outputs
            self.assertEqual(output.kind, SwissArmyKnifeOutput.VALUE)
            self.assertEqual(output.shape, Shape.SCALAR)
            self.assertEqual(output.mnemonic, expected)

    def test_entities_and_factory(self) -> None:
        identifier = Identifier.SWISS_ARMY_KNIFE
        self.assertEqual(create_indicator(identifier).metadata().mnemonic, "sakn(BP, 0, 20, 0.1)")
        for invalid in ({"filterType": "bp"}, {"filterType": "DFT"}, {"filterType": "SMA"},
                        {"n": -1}, {"n": True}, {"n": 1.5}, {"period": 4}, {"period": math.inf},
                        {"delta": 0.049}, {"delta": 0.501}, {"period": None}, {"barComponent": 100}):
            with self.subTest(invalid=invalid), self.assertRaises(ValueError):
                create_indicator(identifier, invalid)

        options = {"filterType": "Gauss", "n": 5, "period": 20.5, "delta": 0.05}
        reference = create_indicator(identifier, options)
        configured = {**options, "barComponent": BarComponent.OPEN,
                      "quoteComponent": QuoteComponent.BID, "tradeComponent": TradeComponent.VOLUME}
        bar, quote, trade = [create_indicator(identifier, configured) for _ in range(3)]
        self.assertEqual(bar.metadata().mnemonic, "sakn(Gauss, 5, 20.5, 0.05, o, b, v)")
        timestamp = datetime(2024, 1, 2)
        for opening, high, low, close in zip(data.INPUT_OPEN, data.INPUT_HIGH, data.INPUT_LOW, data.INPUT_CLOSE):
            expected, = reference.update_scalar(Scalar(timestamp, opening))
            for (actual,) in (
                bar.update_bar(Bar(timestamp, opening, high, low, close, 1000.0)),
                quote.update_quote(Quote(timestamp, opening, high, 1.0, 1.0)),
                trade.update_trade(Trade(timestamp, close, opening)),
            ):
                self.assertEqual(actual.time, timestamp)
                self.assert_value(actual.value, expected.value)
