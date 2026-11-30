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

/// Output series identifiers for Ehlers' Trendflex (TRFL) indicator.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum TrendflexOutput {
    Value = 1,
}

pub type OutputKind = TrendflexOutput;

impl TrendflexOutput {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Value => "value",
        }
    }
}

impl std::fmt::Display for TrendflexOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

/// Parameters for Ehlers' Trendflex (TRFL) indicator (TASC February 2020).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct TrendflexParams {
    pub length: i32,
    pub bar_component: Option<BarComponent>,
    pub quote_component: Option<QuoteComponent>,
    pub trade_component: Option<TradeComponent>,
}

pub type Params = TrendflexParams;

impl Default for TrendflexParams {
    fn default() -> Self {
        Self {
            length: 20,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Returns Ehlers' February 2020 TASC default parameters (`length = 20`).
pub fn default_params() -> TrendflexParams {
    TrendflexParams::default()
}

/// Diagnostic snapshot of committed internal Trendflex state.
#[derive(Debug, Clone, Copy)]
pub struct TrendflexState {
    pub filtered: f64,
    pub raw_average: f64,
    pub mean_square: f64,
    pub trendflex: f64,
}

fn empty_state() -> TrendflexState {
    TrendflexState {
        filtered: f64::NAN,
        raw_average: f64::NAN,
        mean_square: 0.0,
        trendflex: f64::NAN,
    }
}

/// Validated runtime configuration for Trendflex.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ResolvedTrendflexParams {
    pub length: usize,
}

fn super_smoother_coefficients(window_len: usize) -> Result<(f64, f64, f64), String> {
    let real_length = window_len as f64;
    let smoothing_period = 0.5 * real_length;
    let angle = SQRT_2 * PI / smoothing_period;
    let a1 = (-angle).exp();
    let b1 = 2.0 * a1 * angle.cos();
    let c2 = b1;
    let c3 = -a1 * a1;
    let c1 = 1.0 - c2 - c3;
    if !(a1 > 0.0
        && a1 < 1.0
        && c1 > 0.0
        && c1.is_finite()
        && c2.is_finite()
        && c3.is_finite())
    {
        return Err(
            "length must produce numerically resolvable stable smoother coefficients".to_string(),
        );
    }
    Ok((c1, c2, c3))
}

/// Formats the canonical mnemonic for Trendflex.
pub fn mnemonic(params: &TrendflexParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    format!("trfl({}{suffix})", params.length)
}

/// Ehlers' Trendflex (TRFL) trend-retaining, RMS-normalized oscillator.
pub struct Trendflex {
    line: LineIndicator,
    metadata: Metadata,
    parameters: ResolvedTrendflexParams,
    c1: f64,
    c2: f64,
    c3: f64,
    filter_ring: Vec<f64>,
    filter_head: usize,
    filter_count: usize,
    samples_seen: usize,
    previous_price: f64,
    filt1: f64,
    filt2: f64,
    mean_square: f64,
    last_output: f64,
    current_value: f64,
    primed: bool,
    state_snapshot: TrendflexState,
}

impl Trendflex {
    /// Constructs a validated Trendflex instance from `params`.
    pub fn new(params: &TrendflexParams) -> Result<Self, String> {
        if params.length < 1 {
            return Err("invalid trendflex parameters: length must be an integer >= 1".to_string());
        }

        let window_len = params.length as usize;
        let (c1, c2, c3) = super_smoother_coefficients(window_len)
            .map_err(|reason| format!("invalid trendflex parameters: {reason}"))?;

        let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);

        let bar_func = bar_component_value(bar_comp);
        let quote_func = quote_component_value(quote_comp);
        let trade_func = trade_component_value(trade_comp);

        let mnemonic_text = mnemonic(params);
        let description_text = format!("Trendflex {mnemonic_text}");
        let metadata = build_metadata(
            Identifier::Trendflex,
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
            parameters: ResolvedTrendflexParams { length: window_len },
            c1,
            c2,
            c3,
            filter_ring: vec![0.0; window_len],
            filter_head: 0,
            filter_count: 0,
            samples_seen: 0,
            previous_price: 0.0,
            filt1: 0.0,
            filt2: 0.0,
            mean_square: 0.0,
            last_output: 0.0,
            current_value: f64::NAN,
            primed: false,
            state_snapshot: empty_state(),
        })
    }

    /// Constructs a Trendflex instance with default parameters (`length = 20`).
    pub fn new_default() -> Result<Self, String> {
        Self::new(&default_params())
    }

    /// Alias for `new_default`.
    pub fn default_instance() -> Result<Self, String> {
        Self::new_default()
    }

    /// Clears streaming state while preserving configuration and filter coefficients.
    pub fn reset(&mut self) {
        self.filter_ring.fill(0.0);
        self.filter_head = 0;
        self.filter_count = 0;
        self.samples_seen = 0;
        self.previous_price = 0.0;
        self.filt1 = 0.0;
        self.filt2 = 0.0;
        self.mean_square = 0.0;
        self.last_output = 0.0;
        self.current_value = f64::NAN;
        self.primed = false;
        self.state_snapshot = empty_state();
    }

    pub fn parameters(&self) -> ResolvedTrendflexParams {
        self.parameters
    }

    pub fn length(&self) -> usize {
        self.parameters.length
    }

    pub fn smoothing_period(&self) -> f64 {
        0.5 * (self.parameters.length as f64)
    }

    pub fn warmup_bars(&self) -> usize {
        self.parameters.length + 1
    }

    pub fn samples_seen(&self) -> usize {
        self.samples_seen
    }

    pub fn value(&self) -> f64 {
        self.current_value
    }

    pub fn state(&self) -> TrendflexState {
        self.state_snapshot
    }

    pub fn mnemonic_str(&self) -> &str {
        &self.line.mnemonic
    }

    /// Consumes one scalar sample with transactional validation and returns the published value.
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
            self.current_value = f64::NAN;
            return Ok(f64::NAN);
        }

        let price_pair = sample + self.previous_price;
        let filtered = self.c1 * price_pair / 2.0 + self.c2 * self.filt1 + self.c3 * self.filt2;
        if !(price_pair.is_finite() && filtered.is_finite()) {
            return Err("SuperSmoother arithmetic must remain finite".to_string());
        }

        let window_len = self.parameters.length;
        let real_length = window_len as f64;
        let mut raw_average = f64::NAN;
        let mut mean_square = self.mean_square;
        let mut published_value = f64::NAN;
        let mut stored_output = self.last_output;
        let mut primed_now = self.primed;

        if self.filter_count == window_len {
            let mut total = 0.0;
            let mut cursor = self.filter_head;
            for _ in 1..=window_len {
                let lag_filtered = self.filter_ring[cursor];
                total = total + filtered - lag_filtered;
                cursor = if cursor == 0 {
                    window_len - 1
                } else {
                    cursor - 1
                };
            }
            raw_average = total / real_length;
            mean_square = 0.04 * raw_average * raw_average + 0.96 * self.mean_square;
            if !(raw_average.is_finite() && mean_square.is_finite()) {
                return Err("distance sum and mean square must remain finite".to_string());
            }
            if mean_square != 0.0 {
                stored_output = raw_average / mean_square.sqrt();
            }
            published_value = stored_output;
            if !published_value.is_finite() {
                return Err("normalized output must remain finite".to_string());
            }
            primed_now = true;
        }

        let next_head = if self.filter_count == 0 {
            0
        } else {
            (self.filter_head + 1) % window_len
        };
        let next_count = if self.filter_count < window_len {
            self.filter_count + 1
        } else {
            window_len
        };

        self.filter_ring[next_head] = filtered;
        self.filter_head = next_head;
        self.filter_count = next_count;
        self.primed = primed_now;
        self.previous_price = sample;
        self.samples_seen += 1;
        self.filt2 = self.filt1;
        self.filt1 = filtered;
        self.mean_square = mean_square;
        self.last_output = stored_output;
        self.current_value = published_value;
        self.state_snapshot = TrendflexState {
            filtered,
            raw_average,
            mean_square,
            trendflex: published_value,
        };

        Ok(published_value)
    }

    /// Consumes one scalar sample and returns the published Trendflex value.
    pub fn update(&mut self, sample: f64) -> f64 {
        self.try_update(sample)
            .unwrap_or_else(|reason| panic!("Trendflex::update failed: {reason}"))
    }
}

impl Indicator for Trendflex {
    fn is_primed(&self) -> bool {
        self.primed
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
    use crate::indicators::john_ehlers::trendflex::testdata::testdata as fixtures;

    const FIXTURE_TOLERANCE: f64 = 5e-13;
    const EXACT_TOLERANCE: f64 = 1e-14;

    fn assert_close_or_nan(actual: f64, expected: f64, tolerance: f64, context: &str) {
        if expected.is_nan() {
            assert!(actual.is_nan(), "{context}: expected NaN, got {actual}");
        } else {
            assert!(
                !actual.is_nan() && (actual - expected).abs() <= tolerance,
                "{context}: expected {expected}, got {actual} (diff {})",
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

    fn assert_state_eq(actual: TrendflexState, expected: TrendflexState, context: &str) {
        assert_exact_or_nan(actual.filtered, expected.filtered, context);
        assert_exact_or_nan(actual.raw_average, expected.raw_average, context);
        assert_exact_or_nan(actual.mean_square, expected.mean_square, context);
        assert_exact_or_nan(actual.trendflex, expected.trendflex, context);
    }

    #[test]
    fn test_all_twelve_reference_fixtures_and_boundary() {
        let close = fixtures::test_input();
        assert_eq!(close.len(), 252);

        let cases: [(i32, Vec<f64>); 12] = [
            (20, fixtures::expected_l20()),
            (2, fixtures::expected_l2()),
            (3, fixtures::expected_l3()),
            (5, fixtures::expected_l5()),
            (8, fixtures::expected_l8()),
            (10, fixtures::expected_l10()),
            (14, fixtures::expected_l14()),
            (30, fixtures::expected_l30()),
            (50, fixtures::expected_l50()),
            (126, fixtures::expected_l126()),
            (250, fixtures::expected_l250()),
            (251, fixtures::expected_l251()),
        ];

        for (length, expected) in cases {
            let mut subject = Trendflex::new(&TrendflexParams {
                length,
                ..default_params()
            })
            .unwrap();
            let warmup = (length as usize) + 1;
            assert_eq!(subject.warmup_bars(), warmup);

            for (bar_index, price) in close.iter().copied().enumerate() {
                let computed = subject.update(price);
                let want_primed = bar_index >= warmup;
                assert_eq!(
                    subject.is_primed(),
                    want_primed,
                    "L={length} bar {bar_index}"
                );
                if !want_primed {
                    assert!(computed.is_nan(), "L={length} bar {bar_index} expected NaN");
                    assert_eq!(subject.state().mean_square, 0.0);
                }
                assert_close_or_nan(
                    computed,
                    expected[bar_index],
                    FIXTURE_TOLERANCE,
                    &format!("L={length}[{bar_index}]"),
                );
                assert_close_or_nan(
                    subject.value(),
                    expected[bar_index],
                    FIXTURE_TOLERANCE,
                    &format!("value L={length}[{bar_index}]"),
                );
            }
        }

        let mut boundary = Trendflex::new(&TrendflexParams {
            length: 251,
            ..default_params()
        })
        .unwrap();
        for price in &close {
            assert!(boundary.update(*price).is_nan());
        }
        assert!(!boundary.is_primed());
        assert!(boundary.update(*close.last().unwrap()).is_finite());
        assert!(boundary.is_primed());
    }

    #[test]
    fn test_metadata_descriptor_and_mnemonics() {
        let default_subject = Trendflex::new_default().unwrap();
        assert_eq!(default_subject.length(), 20);
        assert_eq!(default_subject.smoothing_period(), 10.0);
        assert_eq!(default_subject.warmup_bars(), 21);
        assert_eq!(default_subject.mnemonic_str(), "trfl(20)");
        assert_eq!(TrendflexOutput::Value as u8, 1);
        assert_eq!(TrendflexOutput::Value.to_string(), "value");

        let meta = default_subject.metadata();
        assert_eq!(meta.identifier, Identifier::Trendflex);
        assert_eq!(meta.mnemonic, "trfl(20)");
        assert_eq!(meta.description, "Trendflex trfl(20)");
        assert_eq!(meta.outputs.len(), 1);
        assert_eq!(meta.outputs[0].kind, 1);
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);
        assert_eq!(meta.outputs[0].mnemonic, "trfl(20)");
        assert_eq!(meta.outputs[0].description, "Trendflex trfl(20)");

        let descriptor = descriptor_of(Identifier::Trendflex).expect("trendflex descriptor");
        assert_eq!(descriptor.family, "John Ehlers");
        assert_eq!(descriptor.adaptivity, Adaptivity::Static);
        assert_eq!(descriptor.input_requirement, InputRequirement::ScalarInput);
        assert_eq!(descriptor.volume_usage, VolumeUsage::NoVolume);
        assert_eq!(descriptor.outputs.len(), 1);
        assert_eq!(descriptor.outputs[0].role, Role::Oscillator);
        assert_eq!(descriptor.outputs[0].pane, Pane::Own);

        let cases = [
            (
                TrendflexParams {
                    length: 14,
                    ..default_params()
                },
                "trfl(14)",
                "Trendflex trfl(14)",
            ),
            (
                TrendflexParams {
                    length: 14,
                    bar_component: Some(BarComponent::Median),
                    ..default_params()
                },
                "trfl(14, hl/2)",
                "Trendflex trfl(14, hl/2)",
            ),
            (
                TrendflexParams {
                    length: 14,
                    quote_component: Some(QuoteComponent::Bid),
                    ..default_params()
                },
                "trfl(14, b)",
                "Trendflex trfl(14, b)",
            ),
            (
                TrendflexParams {
                    length: 14,
                    trade_component: Some(TradeComponent::Volume),
                    ..default_params()
                },
                "trfl(14, v)",
                "Trendflex trfl(14, v)",
            ),
            (
                TrendflexParams {
                    length: 14,
                    bar_component: Some(BarComponent::Open),
                    quote_component: Some(QuoteComponent::Bid),
                    trade_component: None,
                },
                "trfl(14, o, b)",
                "Trendflex trfl(14, o, b)",
            ),
            (
                TrendflexParams {
                    length: 14,
                    bar_component: Some(BarComponent::High),
                    quote_component: None,
                    trade_component: Some(TradeComponent::Volume),
                },
                "trfl(14, h, v)",
                "Trendflex trfl(14, h, v)",
            ),
            (
                TrendflexParams {
                    length: 14,
                    bar_component: None,
                    quote_component: Some(QuoteComponent::Ask),
                    trade_component: Some(TradeComponent::Volume),
                },
                "trfl(14, a, v)",
                "Trendflex trfl(14, a, v)",
            ),
        ];

        for (params, want_mnemonic, want_description) in cases {
            assert_eq!(mnemonic(&params), want_mnemonic);
            let subject = Trendflex::new(&params).unwrap();
            assert_eq!(subject.metadata().mnemonic, want_mnemonic);
            assert_eq!(subject.metadata().description, want_description);
        }
    }

    #[test]
    fn test_entity_update_routing_parity() {
        let open = fixtures::test_open();
        let high = fixtures::test_high();
        let low = fixtures::test_low();
        let close = fixtures::test_input();

        let mut via_bar = Trendflex::new(&TrendflexParams {
            length: 14,
            bar_component: Some(BarComponent::Open),
            ..default_params()
        })
        .unwrap();
        let mut via_scalar = Trendflex::new(&TrendflexParams {
            length: 14,
            ..default_params()
        })
        .unwrap();
        let mut via_quote = Trendflex::new(&TrendflexParams {
            length: 14,
            quote_component: Some(QuoteComponent::Mid),
            ..default_params()
        })
        .unwrap();
        let mut via_trade = Trendflex::new(&TrendflexParams {
            length: 14,
            trade_component: Some(TradeComponent::Price),
            ..default_params()
        })
        .unwrap();

        for bar_index in 0..64 {
            let sample = open[bar_index];
            let timestamp = (bar_index + 1) as i64;
            let bar_entity = Bar::new(
                timestamp,
                sample,
                high[bar_index],
                low[bar_index],
                close[bar_index],
                1000.0,
            );
            let scalar_entity = Scalar::new(timestamp, sample);
            let quote_entity = Quote::new(timestamp, sample - 0.25, sample + 0.25, 10.0, 10.0);
            let trade_entity = Trade::new(timestamp, sample, 25.0);

            let bar_out = via_bar.update_bar(&bar_entity)[0]
                .downcast_ref::<Scalar>()
                .unwrap()
                .value;
            let scalar_out = via_scalar.update_scalar(&scalar_entity)[0]
                .downcast_ref::<Scalar>()
                .unwrap()
                .value;
            let quote_out = via_quote.update_quote(&quote_entity)[0]
                .downcast_ref::<Scalar>()
                .unwrap()
                .value;
            let trade_out = via_trade.update_trade(&trade_entity)[0]
                .downcast_ref::<Scalar>()
                .unwrap()
                .value;

            assert_close_or_nan(bar_out, scalar_out, EXACT_TOLERANCE, "bar adapter");
            assert_close_or_nan(quote_out, scalar_out, EXACT_TOLERANCE, "quote adapter");
            assert_close_or_nan(trade_out, scalar_out, EXACT_TOLERANCE, "trade adapter");
        }
    }

    #[test]
    fn test_linear_trend_retention_and_scale_equivariance() {
        let close = fixtures::test_input();

        let mut ramp = Trendflex::new(&TrendflexParams {
            length: 20,
            ..default_params()
        })
        .unwrap();
        let mut settled = f64::NAN;
        for step in 0..300 {
            settled = ramp.update(100.0 + 2.0 * (step as f64));
        }
        assert_close_or_nan(ramp.state().raw_average, 21.0, 1e-11, "ramp raw_average");
        assert_close_or_nan(settled, 1.0, 1e-4, "ramp settled");

        let mut base_indicator = Trendflex::new(&TrendflexParams {
            length: 20,
            ..default_params()
        })
        .unwrap();
        let baseline: Vec<f64> = close.iter().map(|price| base_indicator.update(*price)).collect();

        for factor in [8.0, 0.5, -1.0] {
            let mut scaled = Trendflex::new(&TrendflexParams {
                length: 20,
                ..default_params()
            })
            .unwrap();
            let sign = if factor > 0.0 { 1.0 } else { -1.0 };
            for (bar_index, price) in close.iter().copied().enumerate() {
                assert_close_or_nan(
                    scaled.update(factor * price),
                    sign * baseline[bar_index],
                    EXACT_TOLERANCE,
                    &format!("scale {factor} [{bar_index}]"),
                );
            }
        }
    }

    #[test]
    fn test_invariants_nan_overflow_reset_zero_ms_and_validation() {
        let close = fixtures::test_input();
        let expected_l10 = fixtures::expected_l10();

        let mut subject = Trendflex::new(&TrendflexParams {
            length: 10,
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
                expected_l10[bar_index],
                FIXTURE_TOLERANCE,
                &format!("nan_skip[{bar_index}]"),
            );
        }

        let snapshot = subject.state();
        assert!(subject.try_update(f64::INFINITY).is_err());
        assert!(subject.try_update(f64::NEG_INFINITY).is_err());
        assert_state_eq(subject.state(), snapshot, "inf_reject");

        let mut overflow_probe = Trendflex::new(&TrendflexParams {
            length: 2,
            ..default_params()
        })
        .unwrap();
        overflow_probe.update(1e308);
        let overflow_snapshot = overflow_probe.state();
        assert!(overflow_probe.try_update(1e308).is_err());
        assert_eq!(overflow_probe.samples_seen(), 1);
        assert_state_eq(overflow_probe.state(), overflow_snapshot, "overflow_reject");

        subject.reset();
        let fresh = Trendflex::new(&TrendflexParams {
            length: 10,
            ..default_params()
        })
        .unwrap();
        assert_state_eq(subject.state(), fresh.state(), "reset_state");
        assert!(!subject.is_primed());
        assert_eq!(subject.samples_seen(), 0);
        for (bar_index, price) in close.iter().copied().enumerate() {
            assert_close_or_nan(
                subject.update(price),
                expected_l10[bar_index],
                FIXTURE_TOLERANCE,
                &format!("post_reset[{bar_index}]"),
            );
        }

        let mut zero_stream = Trendflex::new(&TrendflexParams {
            length: 2,
            ..default_params()
        })
        .unwrap();
        assert!(zero_stream.update(0.0).is_nan());
        assert!(zero_stream.update(0.0).is_nan());
        assert!(zero_stream.update(0.0).is_nan());
        assert_eq!(zero_stream.update(0.0), 0.0);
        assert_eq!(zero_stream.state().mean_square, 0.0);
        zero_stream.last_output = 1.25;
        assert_eq!(zero_stream.update(0.0), 1.25);

        let mut unit_length = Trendflex::new(&TrendflexParams {
            length: 1,
            ..default_params()
        })
        .unwrap();
        assert_eq!(unit_length.warmup_bars(), 2);
        assert!(unit_length.update(10.0).is_nan());
        assert!(unit_length.update(12.0).is_nan());
        assert_close_or_nan(unit_length.update(15.0), 5.0, 1e-13, "unit_length");

        for bad_length in [0, -1, i32::MAX] {
            assert!(Trendflex::new(&TrendflexParams {
                length: bad_length,
                ..default_params()
            })
            .is_err());
        }
    }
}
