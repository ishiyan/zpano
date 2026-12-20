"""Streaming and integration tests for RSI NET."""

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
from py.indicators.core.identifier import Identifier
from py.indicators.core.outputs.shape import Shape
from py.indicators.factory.factory import create_indicator
from py.indicators.john_ehlers.rsi_net import (
    RsiNet, RsiNetOutput, RsiNetParams, default_params, rsi_net_mnemonic, test_testdata as data,
)


class TestRsiNet(unittest.TestCase):
    def compare(self, actual, expected):
        for value, want in zip(actual, expected, strict=True):
            if math.isnan(want):
                self.assertTrue(math.isnan(value))
            else:
                self.assertAlmostEqual(value, want, delta=1e-13)

    def test_reference_series(self):
        cases = (
            (14, 14, data.EXPECTED_R14_N14_MYRSI, data.EXPECTED_R14_N14_NET),
            (1, 2, data.EXPECTED_R1_N2_MYRSI, data.EXPECTED_R1_N2_NET),
            (2, 2, data.EXPECTED_R2_N2_MYRSI, data.EXPECTED_R2_N2_NET),
            (3, 3, data.EXPECTED_R3_N3_MYRSI, data.EXPECTED_R3_N3_NET),
            (5, 5, data.EXPECTED_R5_N5_MYRSI, data.EXPECTED_R5_N5_NET),
            (7, 7, data.EXPECTED_R7_N7_MYRSI, data.EXPECTED_R7_N7_NET),
            (10, 10, data.EXPECTED_R10_N10_MYRSI, data.EXPECTED_R10_N10_NET),
            (20, 20, data.EXPECTED_R20_N20_MYRSI, data.EXPECTED_R20_N20_NET),
            (30, 30, data.EXPECTED_R30_N30_MYRSI, data.EXPECTED_R30_N30_NET),
            (14, 2, data.EXPECTED_R14_N2_MYRSI, data.EXPECTED_R14_N2_NET),
            (14, 5, data.EXPECTED_R14_N5_MYRSI, data.EXPECTED_R14_N5_NET),
            (14, 30, data.EXPECTED_R14_N30_MYRSI, data.EXPECTED_R14_N30_NET),
            (14, 100, data.EXPECTED_R14_N100_MYRSI, data.EXPECTED_R14_N100_NET),
            (1, 14, data.EXPECTED_R1_N14_MYRSI, data.EXPECTED_R1_N14_NET),
            (5, 14, data.EXPECTED_R5_N14_MYRSI, data.EXPECTED_R5_N14_NET),
            (30, 14, data.EXPECTED_R30_N14_MYRSI, data.EXPECTED_R30_N14_NET),
            (100, 100, data.EXPECTED_R100_N100_MYRSI, data.EXPECTED_R100_N100_NET),
            (251, 2, data.EXPECTED_R251_N2_MYRSI, data.EXPECTED_R251_N2_NET),
            (252, 14, data.EXPECTED_R252_N14_MYRSI, data.EXPECTED_R252_N14_NET),
            (152, 100, data.EXPECTED_R152_N100_MYRSI, data.EXPECTED_R152_N100_NET),
        )
        for rsi_length, net_length, myrsi, net in cases:
            with self.subTest(rsi_length=rsi_length, net_length=net_length):
                indicator = RsiNet(RsiNetParams(rsi_length, net_length))
                self.assertEqual(indicator.rsi_warmup_bars(), rsi_length)
                self.assertEqual(indicator.net_warmup_bars(), rsi_length + net_length - 1)
                self.assertEqual(indicator.warmup_bars(), indicator.net_warmup_bars())
                for i, (sample, rsi, rank) in enumerate(zip(data.INPUT_CLOSE, myrsi, net, strict=True)):
                    self.compare(indicator.update(sample), (rsi, rank))
                    self.compare((indicator.myrsi, indicator.net), (rsi, rank))
                    self.assertEqual(indicator.is_primed(), i >= indicator.warmup_bars())

    def test_flat_windows_and_reset(self):
        indicator = RsiNet(RsiNetParams(1, 3))
        for sample in (0, 1, 0, 1, 2):
            values = indicator.update(sample)
        self.assertEqual(values, (1, 2 / 3))
        self.assertEqual(indicator.update(2), (1, 0))
        indicator.reset()
        self.assertFalse(indicator.is_primed())
        self.compare(indicator.output, (math.nan, math.nan))
        for _ in range(4):
            values = indicator.update(-1)
        self.assertEqual(values, (0, 0))
        self.assertTrue(indicator.is_primed())

        indicator = RsiNet()
        first = [indicator.update(sample) for sample in data.INPUT_CLOSE]
        indicator.reset()
        for sample, expected in zip(data.INPUT_CLOSE, first, strict=True):
            self.compare(indicator.update(sample), expected)

    def test_long_rsi_window_with_short_input(self):
        indicator = RsiNet(RsiNetParams(1 << 30, 2))
        self.assertEqual(indicator.warmup_bars(), (1 << 30) + 1)
        for sample in data.INPUT_CLOSE:
            self.compare(indicator.update(sample), (math.nan, math.nan))
        self.assertFalse(indicator.is_primed())

    def test_exact_ranks_and_arithmetic_order(self):
        indicator = RsiNet(RsiNetParams(2, 2))
        for sample in (0.0, 1.0, 0.0, 1.0 + 1e-14):
            values = indicator.update(sample)
        self.assertGreater(values.myrsi, 0.0)
        self.assertEqual(values.net, 1.0)

        indicator = RsiNet(RsiNetParams(3, 2))
        for sample in (2**53, 1, 2**53, 2**53 + 2):
            values = indicator.update(sample)
        self.assertEqual(values.myrsi, 5.551115123125783e-17)
        self.assertEqual(indicator.update(1), (0, -1))

    def test_rejected_updates_leave_state_intact(self):
        indicator = RsiNet(RsiNetParams(1, 2))
        for sample in (0, 1, -1e308):
            indicator.update(sample)
        before = indicator.output
        for sample in (math.nan, math.inf, -math.inf, 1e308):
            with self.assertRaises(ValueError):
                indicator.update(sample)
            self.assertIs(indicator.output, before)
            self.assertTrue(indicator.is_primed())
        self.assertEqual(indicator.update(-1e308), (-1, 0))

        indicator = RsiNet(RsiNetParams(3, 2))
        for sample in (8e307, 1.6e308, 9e307):
            indicator.update(sample)
        with self.assertRaises(ValueError):
            indicator.update(1.6e308)
        self.compare(indicator.output, (math.nan, math.nan))
        self.assertTrue(math.isfinite(indicator.update(9e307).myrsi))

    def test_entity_inputs_and_timestamps(self):
        indicator = RsiNet()
        start = datetime(2020, 12, 1)
        for i, (open_price, high, low, close, myrsi, net) in enumerate(zip(
            data.INPUT_OPEN, data.INPUT_HIGH, data.INPUT_LOW, data.INPUT_CLOSE,
            data.EXPECTED_R14_N14_MYRSI, data.EXPECTED_R14_N14_NET, strict=True,
        )):
            time = start + timedelta(days=i)
            output = indicator.update_bar(Bar(time, open_price, high, low, close, 0.0))
            self.assertEqual([scalar.time for scalar in output], [time, time])
            self.compare([scalar.value for scalar in output], (myrsi, net))

        indicator = RsiNet(RsiNetParams(1, 2, BarComponent.OPEN, QuoteComponent.BID, TradeComponent.VOLUME))
        for update, first, second in (
            (indicator.update_bar, Bar(start, 1, 5, 0, 4, 0), Bar(start, 2, 5, 0, 3, 0)),
            (indicator.update_quote, Quote(start, 1, 9, 0, 0), Quote(start, 2, 5, 0, 0)),
            (indicator.update_trade, Trade(start, 4, 1), Trade(start, 3, 2)),
            (indicator.update_scalar, Scalar(start, 1), Scalar(start, 2)),
        ):
            indicator.reset()
            self.compare([scalar.value for scalar in update(first)], (math.nan, math.nan))
            output = update(second)
            self.assertEqual([scalar.time for scalar in output], [start, start])
            self.compare([scalar.value for scalar in output], (1, math.nan))

    def test_metadata_mnemonics_and_factory(self):
        self.assertEqual(rsi_net_mnemonic(default_params()), "rsin(14, 14)")
        for bar, quote, trade, suffix in (
            (None, None, None, ""),
            (BarComponent.OPEN, None, None, ", o"),
            (None, QuoteComponent.BID, None, ", b"),
            (None, None, TradeComponent.VOLUME, ", v"),
            (BarComponent.OPEN, QuoteComponent.BID, None, ", o, b"),
            (BarComponent.OPEN, None, TradeComponent.VOLUME, ", o, v"),
            (None, QuoteComponent.BID, TradeComponent.VOLUME, ", b, v"),
        ):
            metadata = RsiNet(RsiNetParams(14, 14, bar, quote, trade)).metadata()
            self.assertEqual(metadata.identifier, Identifier.RSI_NET)
            self.assertEqual(metadata.mnemonic, f"rsin(14, 14{suffix})")
            self.assertIn("RSIN", metadata.description)
            myrsi, net = metadata.outputs
            self.assertEqual((myrsi.kind, net.kind), (RsiNetOutput.MYRSI, RsiNetOutput.NET))
            self.assertEqual((myrsi.shape, net.shape), (Shape.SCALAR, Shape.SCALAR))
            self.assertEqual(myrsi.mnemonic, f"{metadata.mnemonic} myrsi")
            self.assertEqual(net.mnemonic, f"{metadata.mnemonic} net")

        self.assertEqual(create_indicator(Identifier.RSI_NET, {}).metadata().mnemonic, "rsin(14, 14)")
        configured = create_indicator(Identifier.RSI_NET, {"netLength": 2, "barComponent": BarComponent.OPEN})
        self.assertEqual(configured.metadata().mnemonic, "rsin(14, 2, o)")
        for parameters in (
            {"rsiLength": 0}, {"rsiLength": -1}, {"rsiLength": True}, {"rsiLength": 14.0},
            {"netLength": 1}, {"netLength": 101}, {"netLength": None}, {"netLength": "14"},
        ):
            with self.subTest(parameters=parameters), self.assertRaises(ValueError):
                create_indicator(Identifier.RSI_NET, parameters)
