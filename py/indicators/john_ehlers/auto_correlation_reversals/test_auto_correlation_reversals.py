"""Unit tests for Ehlers' Autocorrelation Reversals (ACR)."""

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
from py.indicators.core.descriptors import descriptor_of
from py.indicators.core.identifier import Identifier
from py.indicators.core.outputs.shape import Shape
from py.indicators.core.pane import Pane
from py.indicators.core.role import Role
from py.indicators.factory.factory import create_indicator
from py.indicators.john_ehlers.auto_correlation_reversals import (
    AutoCorrelationReversals,
    AutoCorrelationReversalsOutput,
    AutoCorrelationReversalsParams,
    AutoCorrelationReversalsSource,
    auto_correlation_reversals_mnemonic,
    auto_correlation_reversals_sign_changes_mnemonic,
    default_params,
)
from py.indicators.john_ehlers.auto_correlation_reversals import (
    test_testdata as testdata,
)

TOLERANCE: float = 1e-12

REFERENCE_CASES: tuple[
    tuple[
        str,
        AutoCorrelationReversalsParams,
        int,
        list[float],
        list[float],
    ],
    ...,
] = (
    (
        "L03_L148_A3_HP48_LP10_T24_SRCbook",
        AutoCorrelationReversalsParams(
            min_lag=3,
            max_lag=48,
            averaging_length=3,
            highpass_period=48.0,
            smoothing_period=10.0,
            sign_change_threshold=24,
            source="book",
        ),
        51,
        testdata.EXPECTED_L03_L148_A3_HP48_LP10_T24_SRCbook_REVERSAL,
        testdata.EXPECTED_L03_L148_A3_HP48_LP10_T24_SRCbook_SIGN_CHANGES,
    ),
    (
        "L03_L148_A0_HP48_LP10_T24_SRCbook",
        AutoCorrelationReversalsParams(
            min_lag=3,
            max_lag=48,
            averaging_length=0,
            highpass_period=48.0,
            smoothing_period=10.0,
            sign_change_threshold=24,
            source="book",
        ),
        96,
        testdata.EXPECTED_L03_L148_A0_HP48_LP10_T24_SRCbook_REVERSAL,
        testdata.EXPECTED_L03_L148_A0_HP48_LP10_T24_SRCbook_SIGN_CHANGES,
    ),
    (
        "L03_L148_A1_HP48_LP10_T24_SRCbook",
        AutoCorrelationReversalsParams(
            min_lag=3,
            max_lag=48,
            averaging_length=1,
            highpass_period=48.0,
            smoothing_period=10.0,
            sign_change_threshold=24,
            source="book",
        ),
        49,
        testdata.EXPECTED_L03_L148_A1_HP48_LP10_T24_SRCbook_REVERSAL,
        testdata.EXPECTED_L03_L148_A1_HP48_LP10_T24_SRCbook_SIGN_CHANGES,
    ),
    (
        "L03_L148_A2_HP48_LP10_T24_SRCbook",
        AutoCorrelationReversalsParams(
            min_lag=3,
            max_lag=48,
            averaging_length=2,
            highpass_period=48.0,
            smoothing_period=10.0,
            sign_change_threshold=24,
            source="book",
        ),
        50,
        testdata.EXPECTED_L03_L148_A2_HP48_LP10_T24_SRCbook_REVERSAL,
        testdata.EXPECTED_L03_L148_A2_HP48_LP10_T24_SRCbook_SIGN_CHANGES,
    ),
    (
        "L03_L148_A5_HP48_LP10_T24_SRCbook",
        AutoCorrelationReversalsParams(
            min_lag=3,
            max_lag=48,
            averaging_length=5,
            highpass_period=48.0,
            smoothing_period=10.0,
            sign_change_threshold=24,
            source="book",
        ),
        53,
        testdata.EXPECTED_L03_L148_A5_HP48_LP10_T24_SRCbook_REVERSAL,
        testdata.EXPECTED_L03_L148_A5_HP48_LP10_T24_SRCbook_SIGN_CHANGES,
    ),
    (
        "L03_L148_A100_HP48_LP10_T24_SRCbook",
        AutoCorrelationReversalsParams(
            min_lag=3,
            max_lag=48,
            averaging_length=100,
            highpass_period=48.0,
            smoothing_period=10.0,
            sign_change_threshold=24,
            source="book",
        ),
        148,
        testdata.EXPECTED_L03_L148_A100_HP48_LP10_T24_SRCbook_REVERSAL,
        testdata.EXPECTED_L03_L148_A100_HP48_LP10_T24_SRCbook_SIGN_CHANGES,
    ),
    (
        "L03_L148_A3_HP48_LP10_5_T24_SRCbook",
        AutoCorrelationReversalsParams(
            min_lag=3,
            max_lag=48,
            averaging_length=3,
            highpass_period=48.0,
            smoothing_period=10.5,
            sign_change_threshold=24,
            source="book",
        ),
        51,
        testdata.EXPECTED_L03_L148_A3_HP48_LP10_5_T24_SRCbook_REVERSAL,
        testdata.EXPECTED_L03_L148_A3_HP48_LP10_5_T24_SRCbook_SIGN_CHANGES,
    ),
    (
        "L03_L148_A3_HP48_LP20_T24_SRCbook",
        AutoCorrelationReversalsParams(
            min_lag=3,
            max_lag=48,
            averaging_length=3,
            highpass_period=48.0,
            smoothing_period=20.0,
            sign_change_threshold=24,
            source="book",
        ),
        51,
        testdata.EXPECTED_L03_L148_A3_HP48_LP20_T24_SRCbook_REVERSAL,
        testdata.EXPECTED_L03_L148_A3_HP48_LP20_T24_SRCbook_SIGN_CHANGES,
    ),
    (
        "L03_L148_A3_HP80_LP10_T24_SRCbook",
        AutoCorrelationReversalsParams(
            min_lag=3,
            max_lag=48,
            averaging_length=3,
            highpass_period=80.0,
            smoothing_period=10.0,
            sign_change_threshold=24,
            source="book",
        ),
        51,
        testdata.EXPECTED_L03_L148_A3_HP80_LP10_T24_SRCbook_REVERSAL,
        testdata.EXPECTED_L03_L148_A3_HP80_LP10_T24_SRCbook_SIGN_CHANGES,
    ),
    (
        "L03_L148_A3_HP80_LP10_T24_SRCconfigured_highpass",
        AutoCorrelationReversalsParams(
            min_lag=3,
            max_lag=48,
            averaging_length=3,
            highpass_period=80.0,
            smoothing_period=10.0,
            sign_change_threshold=24,
            source="configured-highpass",
        ),
        51,
        testdata.EXPECTED_L03_L148_A3_HP80_LP10_T24_SRCconfigured_highpass_REVERSAL,
        testdata.EXPECTED_L03_L148_A3_HP80_LP10_T24_SRCconfigured_highpass_SIGN_CHANGES,
    ),
    (
        "L03_L124_A3_HP48_LP10_T12_SRCbook",
        AutoCorrelationReversalsParams(
            min_lag=3,
            max_lag=24,
            averaging_length=3,
            highpass_period=48.0,
            smoothing_period=10.0,
            sign_change_threshold=12,
            source="book",
        ),
        27,
        testdata.EXPECTED_L03_L124_A3_HP48_LP10_T12_SRCbook_REVERSAL,
        testdata.EXPECTED_L03_L124_A3_HP48_LP10_T12_SRCbook_SIGN_CHANGES,
    ),
    (
        "L03_L148_A203_HP48_LP10_T24_SRCbook",
        AutoCorrelationReversalsParams(
            min_lag=3,
            max_lag=48,
            averaging_length=203,
            highpass_period=48.0,
            smoothing_period=10.0,
            sign_change_threshold=24,
            source="book",
        ),
        251,
        testdata.EXPECTED_L03_L148_A203_HP48_LP10_T24_SRCbook_REVERSAL,
        testdata.EXPECTED_L03_L148_A203_HP48_LP10_T24_SRCbook_SIGN_CHANGES,
    ),
)


class TestAutoCorrelationReversals(unittest.TestCase):
    """Verify Ehlers' Autocorrelation Reversals against reference fixtures and contracts."""

    def test_reference_cases(self) -> None:
        self.assertEqual(len(testdata.INPUT_CLOSE), 252)
        for (
            case_name,
            params,
            expected_warmup,
            expected_reversal,
            expected_sign_changes,
        ) in REFERENCE_CASES:
            with self.subTest(case=case_name):
                indicator = AutoCorrelationReversals(params)
                self.assertEqual(indicator.warmup_bars, expected_warmup)
                self.assertFalse(indicator.is_primed())
                for index, close in enumerate(testdata.INPUT_CLOSE):
                    computed = indicator.update(close)
                    self.assertEqual(indicator.samples_seen, index + 1)
                    self.assertEqual(indicator.is_primed(), index >= expected_warmup)
                    if math.isnan(expected_reversal[index]):
                        self.assertTrue(
                            math.isnan(computed.reversal),
                            f"{case_name}[{index}] reversal expected NaN, got {computed.reversal}",
                        )
                        self.assertTrue(
                            math.isnan(computed.sign_changes),
                            f"{case_name}[{index}] sign_changes expected NaN, got {computed.sign_changes}",
                        )
                    else:
                        self.assertAlmostEqual(
                            computed.reversal,
                            expected_reversal[index],
                            delta=TOLERANCE,
                            msg=f"{case_name}[{index}] reversal mismatch",
                        )
                        self.assertAlmostEqual(
                            computed.sign_changes,
                            expected_sign_changes[index],
                            delta=TOLERANCE,
                            msg=f"{case_name}[{index}] sign_changes mismatch",
                        )

    def test_mnemonics_and_metadata(self) -> None:
        cases = (
            (default_params(), "acr(3, 48, 3, 48, 10, 24)", "acr-sc(3, 48, 3, 48, 10, 24)"),
            (
                AutoCorrelationReversalsParams(
                    highpass_period=80.0,
                    smoothing_period=10.5,
                    source=AutoCorrelationReversalsSource.CONFIGURED_HIGHPASS,
                ),
                "acr(3, 48, 3, 80, 10.5, 24, configured-highpass)",
                "acr-sc(3, 48, 3, 80, 10.5, 24, configured-highpass)",
            ),
            (
                AutoCorrelationReversalsParams(
                    bar_component=DEFAULT_BAR_COMPONENT,
                    quote_component=DEFAULT_QUOTE_COMPONENT,
                    trade_component=DEFAULT_TRADE_COMPONENT,
                ),
                "acr(3, 48, 3, 48, 10, 24)",
                "acr-sc(3, 48, 3, 48, 10, 24)",
            ),
            (
                AutoCorrelationReversalsParams(bar_component=BarComponent.MEDIAN),
                "acr(3, 48, 3, 48, 10, 24, hl/2)",
                "acr-sc(3, 48, 3, 48, 10, 24, hl/2)",
            ),
            (
                AutoCorrelationReversalsParams(quote_component=QuoteComponent.BID),
                "acr(3, 48, 3, 48, 10, 24, b)",
                "acr-sc(3, 48, 3, 48, 10, 24, b)",
            ),
            (
                AutoCorrelationReversalsParams(trade_component=TradeComponent.VOLUME),
                "acr(3, 48, 3, 48, 10, 24, v)",
                "acr-sc(3, 48, 3, 48, 10, 24, v)",
            ),
            (
                AutoCorrelationReversalsParams(
                    bar_component=BarComponent.HIGH,
                    quote_component=QuoteComponent.ASK,
                ),
                "acr(3, 48, 3, 48, 10, 24, h, a)",
                "acr-sc(3, 48, 3, 48, 10, 24, h, a)",
            ),
        )
        for params, expected_primary, expected_secondary in cases:
            self.assertEqual(
                auto_correlation_reversals_mnemonic(params),
                expected_primary,
            )
            self.assertEqual(
                auto_correlation_reversals_sign_changes_mnemonic(params),
                expected_secondary,
            )

        indicator = AutoCorrelationReversals.create_default()
        meta = indicator.metadata()
        self.assertEqual(meta.identifier, Identifier.AUTO_CORRELATION_REVERSALS)
        self.assertEqual(meta.mnemonic, "acr(3, 48, 3, 48, 10, 24)")
        self.assertEqual(
            meta.description,
            "Autocorrelation reversals acr(3, 48, 3, 48, 10, 24)",
        )
        self.assertEqual(len(meta.outputs), 2)
        self.assertEqual(
            meta.outputs[AutoCorrelationReversalsOutput.REVERSAL].shape,
            Shape.SCALAR,
        )
        self.assertEqual(
            meta.outputs[AutoCorrelationReversalsOutput.REVERSAL].mnemonic,
            "acr(3, 48, 3, 48, 10, 24)",
        )
        self.assertEqual(
            meta.outputs[AutoCorrelationReversalsOutput.SIGN_CHANGES].shape,
            Shape.SCALAR,
        )
        self.assertEqual(
            meta.outputs[AutoCorrelationReversalsOutput.SIGN_CHANGES].mnemonic,
            "acr-sc(3, 48, 3, 48, 10, 24)",
        )

        descriptor = descriptor_of(Identifier.AUTO_CORRELATION_REVERSALS)
        self.assertIsNotNone(descriptor)
        assert descriptor is not None
        self.assertEqual(descriptor.family, "John Ehlers")
        self.assertEqual(len(descriptor.outputs), 2)
        self.assertEqual(descriptor.outputs[0].role, Role.REVERSAL)
        self.assertEqual(descriptor.outputs[0].pane, Pane.OWN)
        self.assertEqual(descriptor.outputs[1].role, Role.BOUNDED_OSCILLATOR)
        self.assertEqual(descriptor.outputs[1].pane, Pane.OWN)

    def test_entity_parity_reset_and_missing_samples(self) -> None:
        direct = AutoCorrelationReversals.create_default()
        scalar_ind = AutoCorrelationReversals.create_default()
        bar_ind = AutoCorrelationReversals.create_default()
        quote_ind = AutoCorrelationReversals.create_default()
        trade_ind = AutoCorrelationReversals.create_default()
        median_bar_ind = AutoCorrelationReversals(
            AutoCorrelationReversalsParams(bar_component=BarComponent.MEDIAN)
        )
        median_direct = AutoCorrelationReversals.create_default()

        base_time = datetime.datetime(2026, 1, 1, tzinfo=datetime.timezone.utc)
        for index, close in enumerate(testdata.INPUT_CLOSE):
            timestamp = base_time + datetime.timedelta(days=index)
            open_price = testdata.INPUT_OPEN[index]
            high_price = testdata.INPUT_HIGH[index]
            low_price = testdata.INPUT_LOW[index]

            expected = direct.update(close)
            scalar_out = scalar_ind.update_scalar(Scalar(timestamp, close))
            bar_out = bar_ind.update_bar(
                Bar(timestamp, open_price, high_price, low_price, close, 1000.0)
            )
            quote_out = quote_ind.update_quote(
                Quote(timestamp, close - 0.5, close + 0.5, 100.0, 100.0)
            )
            trade_out = trade_ind.update_trade(Trade(timestamp, close, 50.0))

            for entity_out in (scalar_out, bar_out, quote_out, trade_out):
                self.assertEqual(len(entity_out), 2)
                rev_scalar = entity_out[0]
                sc_scalar = entity_out[1]
                assert isinstance(rev_scalar, Scalar)
                assert isinstance(sc_scalar, Scalar)
                if math.isnan(expected.reversal):
                    self.assertTrue(math.isnan(rev_scalar.value))
                    self.assertTrue(math.isnan(sc_scalar.value))
                else:
                    self.assertAlmostEqual(
                        rev_scalar.value, expected.reversal, delta=TOLERANCE
                    )
                    self.assertAlmostEqual(
                        sc_scalar.value, expected.sign_changes, delta=TOLERANCE
                    )

            median_expected = median_direct.update((high_price + low_price) / 2.0)
            median_out = median_bar_ind.update_bar(
                Bar(timestamp, open_price, high_price, low_price, close, 1000.0)
            )
            median_rev = median_out[0]
            assert isinstance(median_rev, Scalar)
            if math.isnan(median_expected.reversal):
                self.assertTrue(math.isnan(median_rev.value))
            else:
                self.assertAlmostEqual(
                    median_rev.value, median_expected.reversal, delta=TOLERANCE
                )

        direct.reset()
        self.assertEqual(direct.samples_seen, 0)
        self.assertFalse(direct.is_primed())
        for index, close in enumerate(testdata.INPUT_CLOSE):
            if index == 60:
                snapshot_before = direct.state
                count_before = direct.samples_seen
                nan_out = direct.update(math.nan)
                self.assertTrue(math.isnan(nan_out.reversal))
                self.assertTrue(math.isnan(nan_out.sign_changes))
                self.assertEqual(direct.samples_seen, count_before)
                self.assertEqual(direct.state, snapshot_before)
            replayed = direct.update(close)
            expected_rev = testdata.EXPECTED_L03_L148_A3_HP48_LP10_T24_SRCbook_REVERSAL[
                index
            ]
            if math.isnan(expected_rev):
                self.assertTrue(math.isnan(replayed.reversal))
            else:
                self.assertAlmostEqual(replayed.reversal, expected_rev, delta=TOLERANCE)

    def test_source_mode_scale_invariance_and_validation(self) -> None:
        default_book = AutoCorrelationReversals.create_default()
        unused_hp = AutoCorrelationReversals(
            AutoCorrelationReversalsParams(highpass_period=80.0, source="book")
        )
        configured_hp = AutoCorrelationReversals(
            AutoCorrelationReversalsParams(
                highpass_period=80.0,
                source="configured-highpass",
            )
        )
        scaled = AutoCorrelationReversals.create_default()
        self.assertEqual(unused_hp.effective_highpass_period, 48.0)
        self.assertEqual(configured_hp.effective_highpass_period, 80.0)

        differences = 0
        for close in testdata.INPUT_CLOSE:
            default_book.update(close)
            unused_hp.update(close)
            configured_hp.update(close)
            scaled.update(8.0 * close)
            self.assertEqual(default_book.state, unused_hp.state)
            self.assertEqual(default_book.state.sign_changes, scaled.state.sign_changes)
            if default_book.state.reversal != configured_hp.state.reversal:
                differences += 1
        self.assertGreater(differences, 0)

        invalid_params = (
            AutoCorrelationReversalsParams(min_lag=2),
            AutoCorrelationReversalsParams(min_lag=10, max_lag=9),
            AutoCorrelationReversalsParams(averaging_length=-1),
            AutoCorrelationReversalsParams(sign_change_threshold=-1),
            AutoCorrelationReversalsParams(highpass_period=4.9),
            AutoCorrelationReversalsParams(smoothing_period=1.9),
            AutoCorrelationReversalsParams(smoothing_period=math.nan),
            AutoCorrelationReversalsParams(source="invalid"),
        )
        for bad in invalid_params:
            with self.assertRaises(ValueError):
                AutoCorrelationReversals(bad)

        with self.assertRaises(ValueError):
            default_book.update(math.inf)

    def test_factory_strict(self) -> None:
        default_created = create_indicator(Identifier.AUTO_CORRELATION_REVERSALS, {})
        self.assertEqual(
            default_created.metadata().mnemonic,
            "acr(3, 48, 3, 48, 10, 24)",
        )
        custom_created = create_indicator(
            Identifier.AUTO_CORRELATION_REVERSALS,
            {
                "minLag": 3,
                "maxLag": 24,
                "averagingLength": 3,
                "highpassPeriod": 80.0,
                "smoothingPeriod": 10.5,
                "signChangeThreshold": 12,
                "source": "configured-highpass",
                "barComponent": int(BarComponent.MEDIAN),
            },
        )
        self.assertEqual(
            custom_created.metadata().mnemonic,
            "acr(3, 24, 3, 80, 10.5, 12, configured-highpass, hl/2)",
        )
        for bad_dict in (
            {"unknown": 1},
            {"minLag": None},
            {"minLag": 2},
            {"minLag": True},
            {"source": "wrong"},
        ):
            with self.assertRaises(ValueError):
                create_indicator(Identifier.AUTO_CORRELATION_REVERSALS, bad_dict)


if __name__ == "__main__":
    unittest.main()
