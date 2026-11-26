"""Tests for Ehlers' Griffiths Predictor indicator."""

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
from py.indicators.john_ehlers.griffiths_predictor import (
    GriffithsPredictor,
    GriffithsPredictorMode,
    GriffithsPredictorOutput,
    GriffithsPredictorParams,
    default_params,
    griffiths_predictor_mnemonic,
    griffiths_predictor_prediction_mnemonic,
    test_testdata as data,
)

FIXTURE_TOLERANCE = 2e-13

REFERENCE_CASES: tuple[
    tuple[
        str,
        GriffithsPredictorParams,
        list[float],
        list[float],
    ],
    ...,
] = (
    (
        "LB18_UB40_L18_BF1_V0",
        GriffithsPredictorParams(18, 40, 18, 1, GriffithsPredictorMode.ARTICLE),
        data.EXPECTED_LB18_UB40_L18_BF1_V0_SIGNAL,
        data.EXPECTED_LB18_UB40_L18_BF1_V0_PRED,
    ),
    (
        "LB18_UB40_L18_BF1_V1",
        GriffithsPredictorParams(18, 40, 18, 1, GriffithsPredictorMode.TRADESTATION),
        data.EXPECTED_LB18_UB40_L18_BF1_V1_SIGNAL,
        data.EXPECTED_LB18_UB40_L18_BF1_V1_PRED,
    ),
    (
        "LB18_UB40_L18_BF2_V0",
        GriffithsPredictorParams(18, 40, 18, 2, GriffithsPredictorMode.ARTICLE),
        data.EXPECTED_LB18_UB40_L18_BF2_V0_SIGNAL,
        data.EXPECTED_LB18_UB40_L18_BF2_V0_PRED,
    ),
    (
        "LB18_UB40_L18_BF2_V1",
        GriffithsPredictorParams(18, 40, 18, 2, GriffithsPredictorMode.TRADESTATION),
        data.EXPECTED_LB18_UB40_L18_BF2_V1_SIGNAL,
        data.EXPECTED_LB18_UB40_L18_BF2_V1_PRED,
    ),
    (
        "LB18_UB40_L18_BF3_V0",
        GriffithsPredictorParams(18, 40, 18, 3, GriffithsPredictorMode.ARTICLE),
        data.EXPECTED_LB18_UB40_L18_BF3_V0_SIGNAL,
        data.EXPECTED_LB18_UB40_L18_BF3_V0_PRED,
    ),
    (
        "LB18_UB40_L18_BF3_V1",
        GriffithsPredictorParams(18, 40, 18, 3, GriffithsPredictorMode.TRADESTATION),
        data.EXPECTED_LB18_UB40_L18_BF3_V1_SIGNAL,
        data.EXPECTED_LB18_UB40_L18_BF3_V1_PRED,
    ),
    (
        "LB18_UB40_L18_BF5_V0",
        GriffithsPredictorParams(18, 40, 18, 5, GriffithsPredictorMode.ARTICLE),
        data.EXPECTED_LB18_UB40_L18_BF5_V0_SIGNAL,
        data.EXPECTED_LB18_UB40_L18_BF5_V0_PRED,
    ),
    (
        "LB18_UB40_L18_BF5_V1",
        GriffithsPredictorParams(18, 40, 18, 5, GriffithsPredictorMode.TRADESTATION),
        data.EXPECTED_LB18_UB40_L18_BF5_V1_SIGNAL,
        data.EXPECTED_LB18_UB40_L18_BF5_V1_PRED,
    ),
    (
        "LB18_UB40_L40_BF1_V0",
        GriffithsPredictorParams(18, 40, 40, 1, GriffithsPredictorMode.ARTICLE),
        data.EXPECTED_LB18_UB40_L40_BF1_V0_SIGNAL,
        data.EXPECTED_LB18_UB40_L40_BF1_V0_PRED,
    ),
    (
        "LB18_UB40_L40_BF1_V1",
        GriffithsPredictorParams(18, 40, 40, 1, GriffithsPredictorMode.TRADESTATION),
        data.EXPECTED_LB18_UB40_L40_BF1_V1_SIGNAL,
        data.EXPECTED_LB18_UB40_L40_BF1_V1_PRED,
    ),
    (
        "LB18_UB40_L40_BF2_V0",
        GriffithsPredictorParams(18, 40, 40, 2, GriffithsPredictorMode.ARTICLE),
        data.EXPECTED_LB18_UB40_L40_BF2_V0_SIGNAL,
        data.EXPECTED_LB18_UB40_L40_BF2_V0_PRED,
    ),
    (
        "LB18_UB40_L40_BF2_V1",
        GriffithsPredictorParams(18, 40, 40, 2, GriffithsPredictorMode.TRADESTATION),
        data.EXPECTED_LB18_UB40_L40_BF2_V1_SIGNAL,
        data.EXPECTED_LB18_UB40_L40_BF2_V1_PRED,
    ),
    (
        "LB18_UB40_L40_BF3_V0",
        GriffithsPredictorParams(18, 40, 40, 3, GriffithsPredictorMode.ARTICLE),
        data.EXPECTED_LB18_UB40_L40_BF3_V0_SIGNAL,
        data.EXPECTED_LB18_UB40_L40_BF3_V0_PRED,
    ),
    (
        "LB18_UB40_L40_BF3_V1",
        GriffithsPredictorParams(18, 40, 40, 3, GriffithsPredictorMode.TRADESTATION),
        data.EXPECTED_LB18_UB40_L40_BF3_V1_SIGNAL,
        data.EXPECTED_LB18_UB40_L40_BF3_V1_PRED,
    ),
    (
        "LB18_UB40_L40_BF5_V0",
        GriffithsPredictorParams(18, 40, 40, 5, GriffithsPredictorMode.ARTICLE),
        data.EXPECTED_LB18_UB40_L40_BF5_V0_SIGNAL,
        data.EXPECTED_LB18_UB40_L40_BF5_V0_PRED,
    ),
    (
        "LB18_UB40_L40_BF5_V1",
        GriffithsPredictorParams(18, 40, 40, 5, GriffithsPredictorMode.TRADESTATION),
        data.EXPECTED_LB18_UB40_L40_BF5_V1_SIGNAL,
        data.EXPECTED_LB18_UB40_L40_BF5_V1_PRED,
    ),
    (
        "LB10_UB40_L54_BF1_V0",
        GriffithsPredictorParams(10, 40, 54, 1, GriffithsPredictorMode.ARTICLE),
        data.EXPECTED_LB10_UB40_L54_BF1_V0_SIGNAL,
        data.EXPECTED_LB10_UB40_L54_BF1_V0_PRED,
    ),
    (
        "LB10_UB40_L54_BF1_V1",
        GriffithsPredictorParams(10, 40, 54, 1, GriffithsPredictorMode.TRADESTATION),
        data.EXPECTED_LB10_UB40_L54_BF1_V1_SIGNAL,
        data.EXPECTED_LB10_UB40_L54_BF1_V1_PRED,
    ),
    (
        "LB10_UB40_L54_BF2_V0",
        GriffithsPredictorParams(10, 40, 54, 2, GriffithsPredictorMode.ARTICLE),
        data.EXPECTED_LB10_UB40_L54_BF2_V0_SIGNAL,
        data.EXPECTED_LB10_UB40_L54_BF2_V0_PRED,
    ),
    (
        "LB10_UB40_L54_BF2_V1",
        GriffithsPredictorParams(10, 40, 54, 2, GriffithsPredictorMode.TRADESTATION),
        data.EXPECTED_LB10_UB40_L54_BF2_V1_SIGNAL,
        data.EXPECTED_LB10_UB40_L54_BF2_V1_PRED,
    ),
    (
        "LB10_UB40_L54_BF3_V0",
        GriffithsPredictorParams(10, 40, 54, 3, GriffithsPredictorMode.ARTICLE),
        data.EXPECTED_LB10_UB40_L54_BF3_V0_SIGNAL,
        data.EXPECTED_LB10_UB40_L54_BF3_V0_PRED,
    ),
    (
        "LB10_UB40_L54_BF3_V1",
        GriffithsPredictorParams(10, 40, 54, 3, GriffithsPredictorMode.TRADESTATION),
        data.EXPECTED_LB10_UB40_L54_BF3_V1_SIGNAL,
        data.EXPECTED_LB10_UB40_L54_BF3_V1_PRED,
    ),
    (
        "LB10_UB40_L54_BF5_V0",
        GriffithsPredictorParams(10, 40, 54, 5, GriffithsPredictorMode.ARTICLE),
        data.EXPECTED_LB10_UB40_L54_BF5_V0_SIGNAL,
        data.EXPECTED_LB10_UB40_L54_BF5_V0_PRED,
    ),
    (
        "LB10_UB40_L54_BF5_V1",
        GriffithsPredictorParams(10, 40, 54, 5, GriffithsPredictorMode.TRADESTATION),
        data.EXPECTED_LB10_UB40_L54_BF5_V1_SIGNAL,
        data.EXPECTED_LB10_UB40_L54_BF5_V1_PRED,
    ),
    (
        "LB12_UB24_L24_BF1_V0",
        GriffithsPredictorParams(12, 24, 24, 1, GriffithsPredictorMode.ARTICLE),
        data.EXPECTED_LB12_UB24_L24_BF1_V0_SIGNAL,
        data.EXPECTED_LB12_UB24_L24_BF1_V0_PRED,
    ),
    (
        "LB12_UB24_L24_BF1_V1",
        GriffithsPredictorParams(12, 24, 24, 1, GriffithsPredictorMode.TRADESTATION),
        data.EXPECTED_LB12_UB24_L24_BF1_V1_SIGNAL,
        data.EXPECTED_LB12_UB24_L24_BF1_V1_PRED,
    ),
    (
        "LB12_UB24_L24_BF2_V0",
        GriffithsPredictorParams(12, 24, 24, 2, GriffithsPredictorMode.ARTICLE),
        data.EXPECTED_LB12_UB24_L24_BF2_V0_SIGNAL,
        data.EXPECTED_LB12_UB24_L24_BF2_V0_PRED,
    ),
    (
        "LB12_UB24_L24_BF2_V1",
        GriffithsPredictorParams(12, 24, 24, 2, GriffithsPredictorMode.TRADESTATION),
        data.EXPECTED_LB12_UB24_L24_BF2_V1_SIGNAL,
        data.EXPECTED_LB12_UB24_L24_BF2_V1_PRED,
    ),
    (
        "LB12_UB24_L24_BF3_V0",
        GriffithsPredictorParams(12, 24, 24, 3, GriffithsPredictorMode.ARTICLE),
        data.EXPECTED_LB12_UB24_L24_BF3_V0_SIGNAL,
        data.EXPECTED_LB12_UB24_L24_BF3_V0_PRED,
    ),
    (
        "LB12_UB24_L24_BF3_V1",
        GriffithsPredictorParams(12, 24, 24, 3, GriffithsPredictorMode.TRADESTATION),
        data.EXPECTED_LB12_UB24_L24_BF3_V1_SIGNAL,
        data.EXPECTED_LB12_UB24_L24_BF3_V1_PRED,
    ),
    (
        "LB12_UB24_L24_BF5_V0",
        GriffithsPredictorParams(12, 24, 24, 5, GriffithsPredictorMode.ARTICLE),
        data.EXPECTED_LB12_UB24_L24_BF5_V0_SIGNAL,
        data.EXPECTED_LB12_UB24_L24_BF5_V0_PRED,
    ),
    (
        "LB12_UB24_L24_BF5_V1",
        GriffithsPredictorParams(12, 24, 24, 5, GriffithsPredictorMode.TRADESTATION),
        data.EXPECTED_LB12_UB24_L24_BF5_V1_SIGNAL,
        data.EXPECTED_LB12_UB24_L24_BF5_V1_PRED,
    ),
)


class TestGriffithsPredictor(unittest.TestCase):
    def _assert_close_or_nan(
        self, actual: float, expected: float, context: str
    ) -> None:
        if math.isnan(expected):
            self.assertTrue(
                math.isnan(actual), f"{context}: expected NaN, got {actual}"
            )
        else:
            self.assertFalse(
                math.isnan(actual), f"{context}: got NaN, expected {expected}"
            )
            self.assertAlmostEqual(
                actual, expected, delta=FIXTURE_TOLERANCE, msg=context
            )

    def test_reference_vectors(self) -> None:
        self.assertEqual(len(REFERENCE_CASES), 32)
        for case_name, params, expected_signal, expected_pred in REFERENCE_CASES:
            with self.subTest(case=case_name):
                indicator = GriffithsPredictor(params)
                prime_count = max(4, params.length)
                for bar_index, price in enumerate(data.INPUT_CLOSE):
                    computed = indicator.update(price)
                    self.assertEqual(
                        indicator.is_primed(), bar_index + 1 >= prime_count
                    )
                    self._assert_close_or_nan(
                        computed.signal,
                        expected_signal[bar_index],
                        f"{case_name}[{bar_index}] signal",
                    )
                    self._assert_close_or_nan(
                        computed.prediction,
                        expected_pred[bar_index],
                        f"{case_name}[{bar_index}] prediction",
                    )
                    self._assert_close_or_nan(
                        indicator.signal,
                        expected_signal[bar_index],
                        f"{case_name}[{bar_index}] getter signal",
                    )
                    self._assert_close_or_nan(
                        indicator.prediction,
                        expected_pred[bar_index],
                        f"{case_name}[{bar_index}] getter prediction",
                    )
                self.assertEqual(indicator.state.coefficients[0], 0.0)
                self.assertEqual(indicator.state.coefficients[-1], 0.0)
                self.assertEqual(
                    len(indicator.state.coefficients), params.length + 1
                )

    def test_mnemonics_and_metadata(self) -> None:
        cases = (
            (
                default_params(),
                "gp(18, 40, 18, 2)",
                "gp-pred(18, 40, 18, 2)",
            ),
            (
                GriffithsPredictorParams(
                    lower_bound=18,
                    upper_bound=40,
                    length=18,
                    bars_forward=2,
                    predictor_mode=GriffithsPredictorMode.ARTICLE,
                    bar_component=DEFAULT_BAR_COMPONENT,
                    quote_component=DEFAULT_QUOTE_COMPONENT,
                    trade_component=DEFAULT_TRADE_COMPONENT,
                ),
                "gp(18, 40, 18, 2)",
                "gp-pred(18, 40, 18, 2)",
            ),
            (
                GriffithsPredictorParams(
                    lower_bound=18,
                    upper_bound=40,
                    length=18,
                    bars_forward=2,
                    predictor_mode=GriffithsPredictorMode.TRADESTATION,
                ),
                "gp(18, 40, 18, 2, tradestation)",
                "gp-pred(18, 40, 18, 2, tradestation)",
            ),
            (
                GriffithsPredictorParams(
                    lower_bound=12,
                    upper_bound=24,
                    length=24,
                    bars_forward=3,
                    bar_component=BarComponent.MEDIAN,
                ),
                "gp(12, 24, 24, 3, hl/2)",
                "gp-pred(12, 24, 24, 3, hl/2)",
            ),
            (
                GriffithsPredictorParams(
                    lower_bound=12,
                    upper_bound=24,
                    length=24,
                    bars_forward=3,
                    quote_component=QuoteComponent.BID,
                ),
                "gp(12, 24, 24, 3, b)",
                "gp-pred(12, 24, 24, 3, b)",
            ),
            (
                GriffithsPredictorParams(
                    lower_bound=12,
                    upper_bound=24,
                    length=24,
                    bars_forward=3,
                    trade_component=TradeComponent.VOLUME,
                ),
                "gp(12, 24, 24, 3, v)",
                "gp-pred(12, 24, 24, 3, v)",
            ),
            (
                GriffithsPredictorParams(
                    lower_bound=12,
                    upper_bound=24,
                    length=24,
                    bars_forward=3,
                    bar_component=BarComponent.TYPICAL,
                    quote_component=QuoteComponent.ASK,
                ),
                "gp(12, 24, 24, 3, hlc/3, a)",
                "gp-pred(12, 24, 24, 3, hlc/3, a)",
            ),
            (
                GriffithsPredictorParams(
                    lower_bound=12,
                    upper_bound=24,
                    length=24,
                    bars_forward=3,
                    predictor_mode=GriffithsPredictorMode.TRADESTATION,
                    bar_component=BarComponent.WEIGHTED,
                    quote_component=QuoteComponent.WEIGHTED_MID,
                    trade_component=TradeComponent.VOLUME,
                ),
                "gp(12, 24, 24, 3, tradestation, hlcc/4, (bas+abs)/(bs+as), v)",
                "gp-pred(12, 24, 24, 3, tradestation, hlcc/4, (bas+abs)/(bs+as), v)",
            ),
        )
        for params, expected_primary, expected_pred in cases:
            with self.subTest(expected_primary=expected_primary):
                self.assertEqual(
                    griffiths_predictor_mnemonic(params), expected_primary
                )
                self.assertEqual(
                    griffiths_predictor_prediction_mnemonic(params),
                    expected_pred,
                )

        indicator = GriffithsPredictor.create_default()
        meta = indicator.metadata()
        self.assertEqual(meta.identifier, Identifier.GRIFFITHS_PREDICTOR)
        self.assertEqual(meta.mnemonic, "gp(18, 40, 18, 2)")
        self.assertEqual(meta.description, "Griffiths predictor gp(18, 40, 18, 2)")
        self.assertEqual(len(meta.outputs), 2)
        self.assertEqual(meta.outputs[0].kind, int(GriffithsPredictorOutput.SIGNAL))
        self.assertEqual(meta.outputs[0].shape, Shape.SCALAR)
        self.assertEqual(meta.outputs[0].mnemonic, "gp(18, 40, 18, 2)")
        self.assertEqual(
            meta.outputs[1].kind, int(GriffithsPredictorOutput.PREDICTION)
        )
        self.assertEqual(meta.outputs[1].shape, Shape.SCALAR)
        self.assertEqual(meta.outputs[1].mnemonic, "gp-pred(18, 40, 18, 2)")
        self.assertEqual(
            meta.outputs[1].description,
            "Griffiths predictor prediction gp-pred(18, 40, 18, 2)",
        )

        descriptor = descriptor_of(Identifier.GRIFFITHS_PREDICTOR)
        self.assertIsNotNone(descriptor)
        assert descriptor is not None
        self.assertEqual(descriptor.family, "John Ehlers")
        self.assertEqual(descriptor.adaptivity, Adaptivity.ADAPTIVE)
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
        bar_ind = GriffithsPredictor(
            GriffithsPredictorParams(bar_component=BarComponent.OPEN)
        )
        direct_open = GriffithsPredictor.create_default()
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
            wrapped = bar_ind.update_bar(bar)
            direct = direct_open.update(data.INPUT_OPEN[bar_index])
            self.assertEqual(len(wrapped), 2)
            signal_scalar = wrapped[GriffithsPredictorOutput.SIGNAL]
            pred_scalar = wrapped[GriffithsPredictorOutput.PREDICTION]
            assert isinstance(signal_scalar, Scalar)
            assert isinstance(pred_scalar, Scalar)
            self.assertEqual(signal_scalar.time, stamp)
            self.assertEqual(pred_scalar.time, stamp)
            self._assert_close_or_nan(
                signal_scalar.value, direct.signal, f"bar[{bar_index}] signal"
            )
            self._assert_close_or_nan(
                pred_scalar.value, direct.prediction, f"bar[{bar_index}] pred"
            )

        scalar_ind = GriffithsPredictor.create_default()
        quote_ind = GriffithsPredictor(
            GriffithsPredictorParams(quote_component=QuoteComponent.WEIGHTED)
        )
        trade_ind = GriffithsPredictor(
            GriffithsPredictorParams(trade_component=TradeComponent.VOLUME)
        )
        direct_scalar = GriffithsPredictor.create_default()
        direct_quote = GriffithsPredictor.create_default()
        direct_trade = GriffithsPredictor.create_default()
        for bar_index, price in enumerate(data.INPUT_CLOSE[:30]):
            stamp = base_time + datetime.timedelta(minutes=bar_index)
            scalar_out = scalar_ind.update_scalar(Scalar(stamp, price))
            scalar_ref = direct_scalar.update(price)
            assert isinstance(scalar_out[0], Scalar)
            assert isinstance(scalar_out[1], Scalar)
            self._assert_close_or_nan(scalar_out[0].value, scalar_ref.signal, "scalar sig")
            self._assert_close_or_nan(scalar_out[1].value, scalar_ref.prediction, "scalar pred")

            quote = Quote(stamp, price - 0.5, price + 0.5, 200.0, 600.0)
            quote_out = quote_ind.update_quote(quote)
            quote_ref = direct_quote.update(quote.weighted())
            assert isinstance(quote_out[0], Scalar)
            assert isinstance(quote_out[1], Scalar)
            self._assert_close_or_nan(quote_out[0].value, quote_ref.signal, "quote sig")
            self._assert_close_or_nan(quote_out[1].value, quote_ref.prediction, "quote pred")

            trade = Trade(stamp, price, price * 10.0)
            trade_out = trade_ind.update_trade(trade)
            trade_ref = direct_trade.update(trade.volume)
            assert isinstance(trade_out[0], Scalar)
            assert isinstance(trade_out[1], Scalar)
            self._assert_close_or_nan(trade_out[0].value, trade_ref.signal, "trade sig")
            self._assert_close_or_nan(trade_out[1].value, trade_ref.prediction, "trade pred")

    def test_forecast_horizon_and_mode_invariants(self) -> None:
        one_article = GriffithsPredictor(GriffithsPredictorParams(bars_forward=1))
        one_ts = GriffithsPredictor(
            GriffithsPredictorParams(
                bars_forward=1,
                predictor_mode=GriffithsPredictorMode.TRADESTATION,
            )
        )
        five_article = GriffithsPredictor(GriffithsPredictorParams(bars_forward=5))
        five_ts = GriffithsPredictor(
            GriffithsPredictorParams(
                bars_forward=5,
                predictor_mode=GriffithsPredictorMode.TRADESTATION,
            )
        )
        diverged = False
        for bar_index, price in enumerate(data.INPUT_CLOSE):
            out_one_article = one_article.update(price)
            out_one_ts = one_ts.update(price)
            self._assert_close_or_nan(
                out_one_article.signal,
                out_one_ts.signal,
                f"bf=1[{bar_index}] signal",
            )
            self._assert_close_or_nan(
                out_one_article.prediction,
                out_one_ts.prediction,
                f"bf=1[{bar_index}] pred",
            )
            out_five_article = five_article.update(price)
            out_five_ts = five_ts.update(price)
            self.assertEqual(one_article.state, one_ts.state)
            self.assertEqual(one_article.state, five_article.state)
            self.assertEqual(five_article.state, five_ts.state)
            if five_article.is_primed():
                diverged = diverged or (
                    abs(out_five_article.prediction - out_five_ts.prediction)
                    > 1e-8
                )
        self.assertTrue(diverged)

    def test_priming_nan_reset_and_validation(self) -> None:
        short_len = GriffithsPredictor(
            GriffithsPredictorParams(
                lower_bound=18, upper_bound=40, length=2, bars_forward=2
            )
        )
        self.assertEqual(short_len.warmup_bars, 3)
        for step in range(1, 10):
            computed = short_len.update(100.0)
            self.assertEqual(short_len.is_primed(), step >= 4)
            if step < 4:
                self.assertTrue(math.isnan(computed.signal))
                self.assertTrue(math.isnan(computed.prediction))
            else:
                self.assertEqual(computed.signal, 0.0)
                self.assertEqual(computed.prediction, 0.0)

        subject = GriffithsPredictor.create_default()
        reference = GriffithsPredictor.create_default()
        for bar_index, price in enumerate(data.INPUT_CLOSE[:60]):
            if bar_index in (0, 5, 17, 18, 42):
                before_state = subject.state
                before_output = subject.output
                nan_result = subject.update(math.nan)
                self.assertTrue(math.isnan(nan_result.signal))
                self.assertTrue(math.isnan(nan_result.prediction))
                self.assertEqual(subject.state, before_state)
                if math.isnan(before_output.signal):
                    self.assertTrue(math.isnan(subject.output.signal))
                else:
                    self.assertEqual(subject.output, before_output)
            sub_out = subject.update(price)
            ref_out = reference.update(price)
            self._assert_close_or_nan(sub_out.signal, ref_out.signal, "nan skip sig")
            self._assert_close_or_nan(sub_out.prediction, ref_out.prediction, "nan skip pred")

        snapshot = subject.state
        for invalid_sample in (math.inf, -math.inf, True, "100.0"):  # type: ignore[list-item]
            with self.assertRaises(ValueError):
                subject.update(invalid_sample)  # type: ignore[arg-type]
            self.assertEqual(subject.state, snapshot)

        overflow_ind = GriffithsPredictor.create_default()
        for price in (0.0, 0.0, -1e308):
            overflow_ind.update(price)
        overflow_before = overflow_ind.state
        with self.assertRaises(ValueError):
            overflow_ind.update(1e308)
        self.assertEqual(overflow_ind.state, overflow_before)

        subject.reset()
        fresh = GriffithsPredictor.create_default()
        self.assertEqual(subject.state, fresh.state)
        self.assertFalse(subject.is_primed())
        for price in data.INPUT_CLOSE[:40]:
            self._assert_close_or_nan(
                subject.update(price).prediction,
                fresh.update(price).prediction,
                "post-reset",
            )

        for bad_params in (
            GriffithsPredictorParams(lower_bound=2, upper_bound=40, length=18),
            GriffithsPredictorParams(lower_bound=200, upper_bound=200, length=18),
            GriffithsPredictorParams(lower_bound=40, upper_bound=40, length=18),
            GriffithsPredictorParams(lower_bound=41, upper_bound=40, length=18),
            GriffithsPredictorParams(lower_bound=18, upper_bound=201, length=18),
            GriffithsPredictorParams(lower_bound=18, upper_bound=40, length=1),
            GriffithsPredictorParams(lower_bound=18, upper_bound=40, length=201),
            GriffithsPredictorParams(lower_bound=18, upper_bound=40, length=18, bars_forward=0),
            GriffithsPredictorParams(lower_bound=18, upper_bound=40, length=18, bars_forward=201),
            GriffithsPredictorParams(predictor_mode="unknown"),
            GriffithsPredictorParams(lower_bound=True),  # type: ignore[arg-type]
            GriffithsPredictorParams(bars_forward=False),  # type: ignore[arg-type]
            GriffithsPredictorParams(predictor_mode=True),  # type: ignore[arg-type]
        ):
            with self.assertRaises(ValueError):
                GriffithsPredictor(bad_params)

    def test_factory_registration(self) -> None:
        default_ind = create_indicator(Identifier.GRIFFITHS_PREDICTOR)
        self.assertEqual(default_ind.metadata().mnemonic, "gp(18, 40, 18, 2)")

        custom_ind = create_indicator(
            Identifier.GRIFFITHS_PREDICTOR,
            {
                "lowerBound": 12,
                "upperBound": 24,
                "length": 24,
                "barsForward": 3,
                "predictorMode": "tradestation",
                "barComponent": int(BarComponent.MEDIAN),
            },
        )
        self.assertEqual(
            custom_ind.metadata().mnemonic,
            "gp(12, 24, 24, 3, tradestation, hl/2)",
        )

        for bad_dict in (
            {"unknownKey": 1},
            {"lowerBound": None},
            {"lowerBound": 2},
            {"lowerBound": 18, "lower_bound": 18},
            {"barsForward": 0},
            {"barsForward": True},
            {"predictorMode": "invalid"},
            {"length": 1.5},
        ):
            with self.assertRaises(ValueError):
                create_indicator(Identifier.GRIFFITHS_PREDICTOR, bad_dict)


if __name__ == "__main__":
    unittest.main()
