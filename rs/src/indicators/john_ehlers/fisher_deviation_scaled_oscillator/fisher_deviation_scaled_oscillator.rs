//! Ehlers’ Fisher Deviation-Scaled Oscillator (FDSO), TASC October 2018.

use std::f64::consts::{PI, SQRT_2};

use crate::entities::bar::Bar;
use crate::entities::bar_component::{
    component_value as bar_component_value, BarComponent, DEFAULT_BAR_COMPONENT,
};
use crate::entities::quote::Quote;
use crate::entities::quote_component::{
    component_value as quote_component_value, QuoteComponent, DEFAULT_QUOTE_COMPONENT,
};
use crate::entities::scalar::Scalar;
use crate::entities::trade::Trade;
use crate::entities::trade_component::{
    component_value as trade_component_value, TradeComponent, DEFAULT_TRADE_COMPONENT,
};
use crate::indicators::core::build_metadata::{build_metadata, OutputText};
use crate::indicators::core::component_triple_mnemonic::component_triple_mnemonic;
use crate::indicators::core::identifier::Identifier;
use crate::indicators::core::indicator::{Indicator, Output};
use crate::indicators::core::line_indicator::LineIndicator;
use crate::indicators::core::metadata::Metadata;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum FisherDeviationScaledOscillatorOutput {
    Value = 1,
}

impl FisherDeviationScaledOscillatorOutput {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Value => "value",
        }
    }
}

impl std::fmt::Display for FisherDeviationScaledOscillatorOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct FisherDeviationScaledOscillatorParams {
    pub period: i32,
    pub bar_component: Option<BarComponent>,
    pub quote_component: Option<QuoteComponent>,
    pub trade_component: Option<TradeComponent>,
}

impl Default for FisherDeviationScaledOscillatorParams {
    fn default() -> Self {
        Self {
            period: 40,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

pub fn default_params() -> FisherDeviationScaledOscillatorParams {
    FisherDeviationScaledOscillatorParams::default()
}

#[derive(Debug, Clone, Copy)]
pub struct FisherDeviationScaledOscillatorState {
    pub zeros: f64,
    pub filtered: f64,
    pub rms: f64,
    pub scaled_filtered: f64,
    pub fisher_filtered: f64,
    pub fisher_updated: bool,
    pub oscillator: f64,
}

fn empty_state() -> FisherDeviationScaledOscillatorState {
    FisherDeviationScaledOscillatorState {
        zeros: f64::NAN,
        filtered: f64::NAN,
        rms: f64::NAN,
        scaled_filtered: f64::NAN,
        fisher_filtered: f64::NAN,
        fisher_updated: false,
        oscillator: f64::NAN,
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ResolvedFisherDeviationScaledOscillatorParams {
    pub period: usize,
}

fn super_smoother_coefficients(period: usize) -> Result<(f64, f64, f64), String> {
    let real_period = period as f64;
    let angle = SQRT_2 * PI / (0.5 * real_period);
    let a1 = (-angle).exp();
    let c2 = 2.0 * a1 * angle.cos();
    let c3 = -a1 * a1;
    let c1 = 1.0 - c2 - c3;
    if !(a1 > 0.0 && a1 < 1.0 && c1 > 0.0 && c1.is_finite() && c2.is_finite() && c3.is_finite()) {
        return Err("period must yield representable stable coefficients".to_string());
    }
    Ok((c1, c2, c3))
}

pub fn mnemonic(params: &FisherDeviationScaledOscillatorParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    format!("fdso({}{suffix})", params.period)
}

pub struct FisherDeviationScaledOscillator {
    line: LineIndicator,
    metadata: Metadata,
    parameters: ResolvedFisherDeviationScaledOscillatorParams,
    c1: f64,
    c2: f64,
    c3: f64,
    filter_ring: Vec<f64>,
    filter_head: usize,
    filter_count: usize,
    samples_seen: usize,
    previous_price: f64,
    two_bars_ago_price: f64,
    zeros1: f64,
    filt1: f64,
    filt2: f64,
    scaled: f64,
    fisher: f64,
    state_snapshot: FisherDeviationScaledOscillatorState,
}

impl FisherDeviationScaledOscillator {
    pub fn new(params: &FisherDeviationScaledOscillatorParams) -> Result<Self, String> {
        if params.period < 1 {
            return Err(
                "invalid fisherDeviationScaledOscillator parameters: period must be an integer >= 1"
                    .to_string(),
            );
        }

        let period_len = params.period as usize;
        let (c1, c2, c3) = super_smoother_coefficients(period_len).map_err(|reason| {
            format!("invalid fisherDeviationScaledOscillator parameters: {reason}")
        })?;

        let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);

        let bar_func = bar_component_value(bar_comp);
        let quote_func = quote_component_value(quote_comp);
        let trade_func = trade_component_value(trade_comp);

        let mnemonic_text = mnemonic(params);
        let description_text = format!("Fisher Deviation-Scaled Oscillator (FDSO) {mnemonic_text}");
        let metadata = build_metadata(
            Identifier::FisherDeviationScaledOscillator,
            &mnemonic_text,
            &description_text,
            &[OutputText {
                mnemonic: mnemonic_text.clone(),
                description: description_text.clone(),
            }],
        );
        let line = LineIndicator::new(
            mnemonic_text,
            description_text,
            bar_func,
            quote_func,
            trade_func,
        );

        Ok(Self {
            line,
            metadata,
            parameters: ResolvedFisherDeviationScaledOscillatorParams { period: period_len },
            c1,
            c2,
            c3,
            filter_ring: vec![0.0; period_len],
            filter_head: 0,
            filter_count: 0,
            samples_seen: 0,
            previous_price: 0.0,
            two_bars_ago_price: 0.0,
            zeros1: 0.0,
            filt1: 0.0,
            filt2: 0.0,
            scaled: 0.0,
            fisher: 0.0,
            state_snapshot: empty_state(),
        })
    }

    pub fn new_default() -> Result<Self, String> {
        Self::new(&default_params())
    }

    pub fn reset(&mut self) {
        self.filter_ring.fill(0.0);
        self.filter_head = 0;
        self.filter_count = 0;
        self.samples_seen = 0;
        self.previous_price = 0.0;
        self.two_bars_ago_price = 0.0;
        self.zeros1 = 0.0;
        self.filt1 = 0.0;
        self.filt2 = 0.0;
        self.scaled = 0.0;
        self.fisher = 0.0;
        self.state_snapshot = empty_state();
    }

    pub fn parameters(&self) -> ResolvedFisherDeviationScaledOscillatorParams {
        self.parameters
    }

    pub fn period(&self) -> usize {
        self.parameters.period
    }

    pub fn smooth_period(&self) -> f64 {
        0.5 * (self.parameters.period as f64)
    }

    pub fn warmup_bars(&self) -> usize {
        self.parameters.period + 1
    }

    pub fn samples_seen(&self) -> usize {
        self.samples_seen
    }

    pub fn value(&self) -> f64 {
        self.state_snapshot.oscillator
    }

    pub fn state(&self) -> FisherDeviationScaledOscillatorState {
        self.state_snapshot
    }

    pub fn mnemonic_str(&self) -> &str {
        &self.line.mnemonic
    }

    pub fn try_update(&mut self, sample: f64) -> Result<f64, String> {
        if sample.is_infinite() {
            return Err("sample must be finite or NaN".to_string());
        }
        if sample.is_nan() {
            return Ok(f64::NAN);
        }

        if self.samples_seen == 0 {
            self.previous_price = sample;
            self.samples_seen = 1;
            return Ok(f64::NAN);
        }
        if self.samples_seen == 1 {
            self.two_bars_ago_price = self.previous_price;
            self.previous_price = sample;
            self.samples_seen = 2;
            return Ok(f64::NAN);
        }

        let zeros = sample - self.two_bars_ago_price;
        let pair = zeros + self.zeros1;
        if !(zeros.is_finite() && pair.is_finite()) {
            return Err("two-bar difference arithmetic must remain finite".to_string());
        }

        let filtered = self.c1 * pair / 2.0 + self.c2 * self.filt1 + self.c3 * self.filt2;
        if !filtered.is_finite() {
            return Err("SuperSmoother arithmetic must remain finite".to_string());
        }

        let period_len = self.parameters.period;
        let real_period = period_len as f64;
        let mut sum = 0.0 + filtered * filtered;
        if !sum.is_finite() {
            return Err("RMS square accumulation must remain finite".to_string());
        }

        let prior_count = self.filter_count.min(period_len - 1);
        let mut cursor = self.filter_head;
        for _ in 0..prior_count {
            let entry = self.filter_ring[cursor];
            sum = sum + entry * entry;
            if !sum.is_finite() {
                return Err("RMS square accumulation must remain finite".to_string());
            }
            cursor = if cursor == 0 {
                period_len - 1
            } else {
                cursor - 1
            };
        }

        let rms = (sum / real_period).sqrt();
        let mut scaled = self.scaled;
        if rms != 0.0 {
            scaled = filtered / rms;
        }
        if !scaled.is_finite() {
            return Err("normalized oscillator arithmetic must remain finite".to_string());
        }

        // The source holds the prior Fisher value at and beyond either endpoint.
        let mut fisher = self.fisher;
        let fisher_updated = scaled.abs() < 2.0;
        if fisher_updated {
            let half_scaled = scaled / 2.0;
            fisher = 0.5 * ((1.0 + half_scaled) / (1.0 - half_scaled)).ln();
            if !fisher.is_finite() {
                return Err("Fisher transform arithmetic must remain finite".to_string());
            }
        }

        let next_head = if self.filter_count == 0 {
            0
        } else {
            (self.filter_head + 1) % period_len
        };
        let next_count = if self.filter_count < period_len {
            self.filter_count + 1
        } else {
            period_len
        };
        let published_value = if next_count == period_len {
            fisher
        } else {
            f64::NAN
        };

        self.filter_ring[next_head] = filtered;
        self.filter_head = next_head;
        self.filter_count = next_count;
        self.two_bars_ago_price = self.previous_price;
        self.previous_price = sample;
        self.samples_seen += 1;
        self.zeros1 = zeros;
        self.filt2 = self.filt1;
        self.filt1 = filtered;
        self.scaled = scaled;
        self.fisher = fisher;
        self.state_snapshot = FisherDeviationScaledOscillatorState {
            zeros,
            filtered,
            rms,
            scaled_filtered: scaled,
            fisher_filtered: fisher,
            fisher_updated,
            oscillator: published_value,
        };

        Ok(published_value)
    }

    pub fn update(&mut self, sample: f64) -> f64 {
        self.try_update(sample).unwrap_or_else(|reason| {
            panic!("FisherDeviationScaledOscillator::update failed: {reason}")
        })
    }
}

impl Indicator for FisherDeviationScaledOscillator {
    fn is_primed(&self) -> bool {
        self.filter_count == self.parameters.period
    }

    fn metadata(&self) -> Metadata {
        self.metadata.clone()
    }

    fn update_scalar(&mut self, sample: &Scalar) -> Output {
        let computed = self.update(sample.value);
        vec![Box::new(Scalar::new(sample.time, computed))]
    }

    fn update_bar(&mut self, sample: &Bar) -> Output {
        let price = (self.line.bar_func)(sample);
        let computed = self.update(price);
        vec![Box::new(Scalar::new(sample.time, computed))]
    }

    fn update_quote(&mut self, sample: &Quote) -> Output {
        let price = (self.line.quote_func)(sample);
        let computed = self.update(price);
        vec![Box::new(Scalar::new(sample.time, computed))]
    }

    fn update_trade(&mut self, sample: &Trade) -> Output {
        let price = (self.line.trade_func)(sample);
        let computed = self.update(price);
        vec![Box::new(Scalar::new(sample.time, computed))]
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::indicators::core::adaptivity::Adaptivity;
    use crate::indicators::core::descriptor::descriptor_of;
    use crate::indicators::core::input_requirement::InputRequirement;
    use crate::indicators::core::outputs::shape::Shape;
    use crate::indicators::core::pane::Pane;
    use crate::indicators::core::role::Role;
    use crate::indicators::core::volume_usage::VolumeUsage;
    use crate::indicators::john_ehlers::fisher_deviation_scaled_oscillator::testdata as fixtures;
    use crate::indicators::john_ehlers::fisher_deviation_scaled_oscillator::testdata::testdata as inputs;

    const FIXTURE_TOLERANCE: f64 = 5e-13;
    const EXACT_TOLERANCE: f64 = 1e-14;

    fn assert_close_or_nan(actual: f64, expected: f64, tolerance: f64, context: &str) {
        if expected.is_nan() {
            assert!(actual.is_nan(), "{context}: expected NaN, got {actual}");
        } else {
            let scale = actual.abs().max(expected.abs());
            let allowed = tolerance.max(tolerance * scale);
            assert!(
                actual.is_finite() && (actual - expected).abs() <= allowed,
                "{context}: expected {expected}, got {actual} (diff {} > {allowed})",
                (actual - expected).abs()
            );
        }
    }

    fn assert_exact_or_nan(actual: f64, expected: f64, context: &str) {
        if expected.is_nan() {
            assert!(actual.is_nan(), "{context}: expected NaN, got {actual}");
        } else {
            assert_eq!(actual, expected, "{context}");
        }
    }

    fn assert_state_eq(
        actual: FisherDeviationScaledOscillatorState,
        expected: FisherDeviationScaledOscillatorState,
        context: &str,
    ) {
        assert_exact_or_nan(actual.zeros, expected.zeros, &format!("{context}.zeros"));
        assert_exact_or_nan(
            actual.filtered,
            expected.filtered,
            &format!("{context}.filtered"),
        );
        assert_exact_or_nan(actual.rms, expected.rms, &format!("{context}.rms"));
        assert_exact_or_nan(
            actual.scaled_filtered,
            expected.scaled_filtered,
            &format!("{context}.scaled_filtered"),
        );
        assert_exact_or_nan(
            actual.fisher_filtered,
            expected.fisher_filtered,
            &format!("{context}.fisher_filtered"),
        );
        assert_eq!(
            actual.fisher_updated, expected.fisher_updated,
            "{context}.fisher_updated"
        );
        assert_exact_or_nan(
            actual.oscillator,
            expected.oscillator,
            &format!("{context}.oscillator"),
        );
    }

    #[test]
    fn test_reference_fixtures() {
        let close = inputs::test_input();
        assert_eq!(close.len(), 252);

        let cases: &[(&str, i32, fn() -> Vec<f64>)] = &[
            ("P40", 40, fixtures::expected_p40),
            ("P1", 1, fixtures::expected_p1),
            ("P2", 2, fixtures::expected_p2),
            ("P3", 3, fixtures::expected_p3),
            ("P4", 4, fixtures::expected_p4),
            ("P5", 5, fixtures::expected_p5),
            ("P8", 8, fixtures::expected_p8),
            ("P9", 9, fixtures::expected_p9),
            ("P10", 10, fixtures::expected_p10),
            ("P14", 14, fixtures::expected_p14),
            ("P20", 20, fixtures::expected_p20),
            ("P30", 30, fixtures::expected_p30),
            ("P41", 41, fixtures::expected_p41),
            ("P60", 60, fixtures::expected_p60),
            ("P80", 80, fixtures::expected_p80),
            ("P100", 100, fixtures::expected_p100),
            ("P200", 200, fixtures::expected_p200),
            ("P249", 249, fixtures::expected_p249),
            ("P250", 250, fixtures::expected_p250),
            ("P251", 251, fixtures::expected_p251),
        ];

        for (label, period, expected_fn) in cases {
            let expected = expected_fn();
            assert_eq!(expected.len(), 252);

            let mut indicator =
                FisherDeviationScaledOscillator::new(&FisherDeviationScaledOscillatorParams {
                    period: *period,
                    ..default_params()
                })
                .unwrap();

            let period_len = *period as usize;
            let expected_warmup = period_len + 1;
            assert_eq!(indicator.period(), period_len);
            assert_eq!(indicator.smooth_period(), 0.5 * (period_len as f64));
            assert_eq!(indicator.warmup_bars(), expected_warmup);
            assert!(!indicator.is_primed());
            assert!(indicator.value().is_nan());

            for (bar_index, price) in close.iter().copied().enumerate() {
                let actual = indicator.update(price);
                assert_eq!(
                    indicator.is_primed(),
                    bar_index >= expected_warmup,
                    "{label}[{bar_index}] primed"
                );
                assert_eq!(indicator.samples_seen(), bar_index + 1);
                assert_close_or_nan(
                    actual,
                    expected[bar_index],
                    FIXTURE_TOLERANCE,
                    &format!("{label}[{bar_index}]"),
                );
                assert_close_or_nan(
                    indicator.value(),
                    expected[bar_index],
                    FIXTURE_TOLERANCE,
                    &format!("{label}.value[{bar_index}]"),
                );
            }
        }
    }

    #[test]
    fn test_mnemonics_metadata_and_descriptor() {
        let mnemonic_cases: &[(FisherDeviationScaledOscillatorParams, &str)] = &[
            (default_params(), "fdso(40)"),
            (
                FisherDeviationScaledOscillatorParams {
                    period: 40,
                    bar_component: Some(DEFAULT_BAR_COMPONENT),
                    quote_component: Some(DEFAULT_QUOTE_COMPONENT),
                    trade_component: Some(DEFAULT_TRADE_COMPONENT),
                },
                "fdso(40)",
            ),
            (
                FisherDeviationScaledOscillatorParams {
                    period: 14,
                    bar_component: Some(BarComponent::Median),
                    ..default_params()
                },
                "fdso(14, hl/2)",
            ),
            (
                FisherDeviationScaledOscillatorParams {
                    period: 14,
                    quote_component: Some(QuoteComponent::Bid),
                    ..default_params()
                },
                "fdso(14, b)",
            ),
            (
                FisherDeviationScaledOscillatorParams {
                    period: 14,
                    trade_component: Some(TradeComponent::Volume),
                    ..default_params()
                },
                "fdso(14, v)",
            ),
            (
                FisherDeviationScaledOscillatorParams {
                    period: 14,
                    bar_component: Some(BarComponent::Open),
                    quote_component: Some(QuoteComponent::Ask),
                    trade_component: None,
                },
                "fdso(14, o, a)",
            ),
            (
                FisherDeviationScaledOscillatorParams {
                    period: 14,
                    bar_component: Some(BarComponent::Typical),
                    quote_component: None,
                    trade_component: Some(TradeComponent::Volume),
                },
                "fdso(14, hlc/3, v)",
            ),
            (
                FisherDeviationScaledOscillatorParams {
                    period: 14,
                    bar_component: None,
                    quote_component: Some(QuoteComponent::WeightedMid),
                    trade_component: Some(TradeComponent::Volume),
                },
                "fdso(14, (bas+abs)/(bs+as), v)",
            ),
            (
                FisherDeviationScaledOscillatorParams {
                    period: 14,
                    bar_component: Some(BarComponent::Weighted),
                    quote_component: Some(QuoteComponent::SpreadBp),
                    trade_component: Some(TradeComponent::Volume),
                },
                "fdso(14, hlcc/4, spread bp, v)",
            ),
        ];

        for (case_params, want) in mnemonic_cases {
            assert_eq!(mnemonic(case_params), *want);
            let instance = FisherDeviationScaledOscillator::new(case_params).unwrap();
            assert_eq!(instance.mnemonic_str(), *want);
            let meta = instance.metadata();
            assert_eq!(meta.identifier, Identifier::FisherDeviationScaledOscillator);
            assert_eq!(meta.mnemonic, *want);
            assert_eq!(
                meta.description,
                format!("Fisher Deviation-Scaled Oscillator (FDSO) {want}")
            );
            assert_eq!(meta.outputs.len(), 1);
            assert_eq!(
                meta.outputs[0].kind,
                FisherDeviationScaledOscillatorOutput::Value as i32
            );
            assert_eq!(meta.outputs[0].shape, Shape::Scalar);
            assert_eq!(meta.outputs[0].mnemonic, *want);
            assert_eq!(
                meta.outputs[0].description,
                format!("Fisher Deviation-Scaled Oscillator (FDSO) {want}")
            );
        }

        let descriptor = descriptor_of(Identifier::FisherDeviationScaledOscillator).unwrap();
        assert_eq!(descriptor.family, "John Ehlers");
        assert_eq!(descriptor.adaptivity, Adaptivity::Adaptive);
        assert_eq!(descriptor.input_requirement, InputRequirement::ScalarInput);
        assert_eq!(descriptor.volume_usage, VolumeUsage::NoVolume);
        assert_eq!(descriptor.outputs.len(), 1);
        assert_eq!(descriptor.outputs[0].role, Role::Oscillator);
        assert_eq!(descriptor.outputs[0].pane, Pane::Own);
    }

    #[test]
    fn test_entity_adapters_match_scalar_stream() {
        let open = inputs::test_open();
        let high = inputs::test_high();
        let low = inputs::test_low();
        let close = inputs::test_input();

        let mut via_bar =
            FisherDeviationScaledOscillator::new(&FisherDeviationScaledOscillatorParams {
                bar_component: Some(BarComponent::Open),
                ..default_params()
            })
            .unwrap();
        let mut via_scalar = FisherDeviationScaledOscillator::new_default().unwrap();
        let mut via_quote =
            FisherDeviationScaledOscillator::new(&FisherDeviationScaledOscillatorParams {
                quote_component: Some(QuoteComponent::Mid),
                ..default_params()
            })
            .unwrap();
        let mut via_trade =
            FisherDeviationScaledOscillator::new(&FisherDeviationScaledOscillatorParams {
                trade_component: Some(TradeComponent::Price),
                ..default_params()
            })
            .unwrap();

        for bar_index in 0..64 {
            let sample = open[bar_index];
            let timestamp = (bar_index + 1) as i64;
            let bar = Bar::new(
                timestamp,
                sample,
                high[bar_index],
                low[bar_index],
                close[bar_index],
                1000.0,
            );
            let scalar = Scalar::new(timestamp, sample);
            let quote = Quote::new(timestamp, sample - 0.25, sample + 0.25, 10.0, 10.0);
            let trade = Trade::new(timestamp, sample, 25.0);

            let bar_out = via_bar.update_bar(&bar)[0]
                .downcast_ref::<Scalar>()
                .unwrap()
                .value;
            let scalar_out = via_scalar.update_scalar(&scalar)[0]
                .downcast_ref::<Scalar>()
                .unwrap()
                .value;
            let quote_out = via_quote.update_quote(&quote)[0]
                .downcast_ref::<Scalar>()
                .unwrap()
                .value;
            let trade_out = via_trade.update_trade(&trade)[0]
                .downcast_ref::<Scalar>()
                .unwrap()
                .value;

            assert_close_or_nan(bar_out, scalar_out, EXACT_TOLERANCE, "bar adapter");
            assert_close_or_nan(quote_out, scalar_out, EXACT_TOLERANCE, "quote adapter");
            assert_close_or_nan(trade_out, scalar_out, EXACT_TOLERANCE, "trade adapter");
        }
    }

    #[test]
    fn test_invariants_nan_overflow_reset_zero_rms_and_validation() {
        let close = inputs::test_input();
        let expected_p10 = fixtures::expected_p10();

        let mut subject =
            FisherDeviationScaledOscillator::new(&FisherDeviationScaledOscillatorParams {
                period: 10,
                ..default_params()
            })
            .unwrap();

        for (bar_index, price) in close.iter().copied().enumerate() {
            if bar_index == 0 || bar_index == 2 || bar_index == 11 || bar_index == 50 {
                let before = subject.state();
                let seen_before = subject.samples_seen();
                assert!(subject.update(f64::NAN).is_nan());
                assert_state_eq(subject.state(), before, "nan_skip");
                assert_eq!(subject.samples_seen(), seen_before);
            }
            assert_close_or_nan(
                subject.update(price),
                expected_p10[bar_index],
                FIXTURE_TOLERANCE,
                &format!("nan_skip[{bar_index}]"),
            );
        }

        let snapshot = subject.state();
        assert!(subject.try_update(f64::INFINITY).is_err());
        assert!(subject.try_update(f64::NEG_INFINITY).is_err());
        assert_state_eq(subject.state(), snapshot, "inf_reject");

        let mut overflow_probe = FisherDeviationScaledOscillator::new_default().unwrap();
        overflow_probe.update(-1e308);
        overflow_probe.update(0.0);
        let overflow_snapshot = overflow_probe.state();
        assert!(overflow_probe.try_update(1e308).is_err());
        assert_eq!(overflow_probe.samples_seen(), 2);
        assert_state_eq(overflow_probe.state(), overflow_snapshot, "overflow_reject");

        subject.reset();
        let fresh = FisherDeviationScaledOscillator::new(&FisherDeviationScaledOscillatorParams {
            period: 10,
            ..default_params()
        })
        .unwrap();
        assert_state_eq(subject.state(), fresh.state(), "reset_state");
        assert!(!subject.is_primed());
        assert_eq!(subject.samples_seen(), 0);
        for (bar_index, price) in close.iter().copied().enumerate() {
            assert_close_or_nan(
                subject.update(price),
                expected_p10[bar_index],
                FIXTURE_TOLERANCE,
                &format!("post_reset[{bar_index}]"),
            );
        }

        // Zero-RMS persistent ScaledFilt guard
        let mut zero_guard =
            FisherDeviationScaledOscillator::new(&FisherDeviationScaledOscillatorParams {
                period: 2,
                ..default_params()
            })
            .unwrap();
        for _ in 0..4 {
            zero_guard.update(10.0);
        }
        zero_guard.scaled = -0.75;
        assert_eq!(zero_guard.update(10.0), 0.5 * (0.625_f64 / 1.375).ln());
        assert_eq!(zero_guard.state().rms, 0.0);
        assert_eq!(zero_guard.state().scaled_filtered, -0.75);
        assert!(zero_guard.state().fisher_updated);

        assert!(
            FisherDeviationScaledOscillator::new(&FisherDeviationScaledOscillatorParams {
                period: 0,
                ..default_params()
            })
            .is_err()
        );
        assert!(
            FisherDeviationScaledOscillator::new(&FisherDeviationScaledOscillatorParams {
                period: -1,
                ..default_params()
            })
            .is_err()
        );
        assert!(
            FisherDeviationScaledOscillator::new(&FisherDeviationScaledOscillatorParams {
                period: i32::MAX,
                ..default_params()
            })
            .is_err()
        );
    }

    #[test]
    fn test_strict_fisher_gate_and_warmup_hold() {
        let mut indicator =
            FisherDeviationScaledOscillator::new(&FisherDeviationScaledOscillatorParams {
                period: 4,
                ..default_params()
            })
            .unwrap();
        for _ in 0..6 {
            indicator.update(10.0);
        }

        // An exactly zero RMS keeps the manually seeded normalized value.
        indicator.fisher = 0.75;
        for scaled in [2.0, -2.0, 3.0, -3.0] {
            indicator.scaled = scaled;
            assert_eq!(indicator.update(10.0), 0.75);
            assert_eq!(indicator.state().fisher_filtered, 0.75);
            assert!(!indicator.state().fisher_updated);
        }
        indicator.scaled = 1.0;
        assert_eq!(indicator.update(10.0), 0.5 * 3.0_f64.ln());
        assert!(indicator.state().fisher_updated);

        let mut indicator =
            FisherDeviationScaledOscillator::new(&FisherDeviationScaledOscillatorParams {
                period: 80,
                ..default_params()
            })
            .unwrap();
        let prices = inputs::test_input();
        for &price in &prices[..81] {
            assert!(indicator.update(price).is_nan());
        }
        let previous_fisher = indicator.state().fisher_filtered;
        assert_ne!(previous_fisher, 0.0);
        assert_eq!(indicator.update(prices[81]), previous_fisher);
        assert!(!indicator.state().fisher_updated);
    }
}
