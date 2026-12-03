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

/// Output series identifiers for Ehlers' Correlation Trend (CORT) indicator.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum CorrelationTrendOutput {
    Value = 1,
}

pub type OutputKind = CorrelationTrendOutput;

impl CorrelationTrendOutput {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Value => "value",
        }
    }
}

impl std::fmt::Display for CorrelationTrendOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

/// Parameters for Ehlers' Correlation Trend (CORT) indicator (TASC May 2020).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct CorrelationTrendParams {
    pub length: i32,
    pub bar_component: Option<BarComponent>,
    pub quote_component: Option<QuoteComponent>,
    pub trade_component: Option<TradeComponent>,
}

pub type Params = CorrelationTrendParams;

impl Default for CorrelationTrendParams {
    fn default() -> Self {
        Self {
            length: 20,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Returns Ehlers' May 2020 TASC default parameters (`length = 20`).
pub fn default_params() -> CorrelationTrendParams {
    CorrelationTrendParams::default()
}

/// Diagnostic snapshot of committed internal `CorrelationTrend` state.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct CorrelationTrendState {
    pub sum_x: f64,
    pub sum_y: f64,
    pub sum_xx: f64,
    pub sum_xy: f64,
    pub sum_yy: f64,
    pub numerator: f64,
    pub price_variance_term: f64,
    pub time_variance_term: f64,
    pub correlation: f64,
    pub variance_valid: bool,
}

fn empty_state() -> CorrelationTrendState {
    CorrelationTrendState {
        sum_x: f64::NAN,
        sum_y: f64::NAN,
        sum_xx: f64::NAN,
        sum_xy: f64::NAN,
        sum_yy: f64::NAN,
        numerator: f64::NAN,
        price_variance_term: f64::NAN,
        time_variance_term: f64::NAN,
        correlation: f64::NAN,
        variance_valid: false,
    }
}

/// Validated runtime configuration for `CorrelationTrend`.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ResolvedCorrelationTrendParams {
    pub length: usize,
}

/// Builds the canonical mnemonic for `CorrelationTrend`.
pub fn mnemonic(params: &CorrelationTrendParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    format!("cort({}{suffix})", params.length)
}

/// Ehlers' Correlation Trend (`CORT`) Pearson price-versus-time correlation indicator (TASC May 2020).
pub struct CorrelationTrend {
    line: LineIndicator,
    metadata: Metadata,
    parameters: ResolvedCorrelationTrendParams,
    prices: Vec<f64>,
    price_count: usize,
    next_slot: usize,
    samples_seen: usize,
    primed: bool,
    stored_correlation: f64,
    current_value: f64,
    state_snapshot: CorrelationTrendState,
}

impl CorrelationTrend {
    /// Creates a validated `CorrelationTrend` instance from `params`.
    pub fn new(params: &CorrelationTrendParams) -> Result<Self, String> {
        if params.length < 1 {
            return Err(
                "invalid correlation trend parameters: length must be a positive integer"
                    .to_string(),
            );
        }

        let window_length = params.length as usize;

        let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);

        let bar_func = bar_component_value(bar_comp);
        let quote_func = quote_component_value(quote_comp);
        let trade_func = trade_component_value(trade_comp);

        let mnemonic_text = mnemonic(params);
        let description_text = format!("Correlation trend {mnemonic_text}");
        let metadata = build_metadata(
            Identifier::CorrelationTrend,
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
            parameters: ResolvedCorrelationTrendParams {
                length: window_length,
            },
            prices: vec![0.0; window_length],
            price_count: 0,
            next_slot: 0,
            samples_seen: 0,
            primed: false,
            stored_correlation: 0.0,
            current_value: f64::NAN,
            state_snapshot: empty_state(),
        })
    }

    /// Creates a `CorrelationTrend` instance with default parameters (`length = 20`).
    pub fn new_default() -> Result<Self, String> {
        Self::new(&default_params())
    }

    /// Alias for `new_default`.
    pub fn default_instance() -> Result<Self, String> {
        Self::new_default()
    }

    /// Clears all streaming state while preserving configuration.
    pub fn reset(&mut self) {
        self.prices.fill(0.0);
        self.price_count = 0;
        self.next_slot = 0;
        self.samples_seen = 0;
        self.primed = false;
        self.stored_correlation = 0.0;
        self.current_value = f64::NAN;
        self.state_snapshot = empty_state();
    }

    pub fn parameters(&self) -> ResolvedCorrelationTrendParams {
        self.parameters
    }

    pub fn length(&self) -> usize {
        self.parameters.length
    }

    pub fn warmup_bars(&self) -> usize {
        self.parameters.length - 1
    }

    pub fn samples_seen(&self) -> usize {
        self.samples_seen
    }

    pub fn value(&self) -> f64 {
        self.current_value
    }

    pub fn state(&self) -> CorrelationTrendState {
        self.state_snapshot
    }

    pub fn mnemonic_str(&self) -> &str {
        &self.line.mnemonic
    }

    /// Consumes one scalar sample with transactional validation and returns the Pearson correlation value.
    pub fn try_update(&mut self, sample: f64) -> Result<f64, String> {
        if sample.is_infinite() {
            return Err("sample must be finite or NaN (missing sample)".to_string());
        }
        if sample.is_nan() {
            return Ok(f64::NAN);
        }

        let window_length = self.parameters.length;
        let write_slot = self.next_slot;
        let new_count = if self.price_count < window_length {
            self.price_count + 1
        } else {
            window_length
        };
        let new_next = (write_slot + 1) % window_length;

        if new_count < window_length {
            self.prices[write_slot] = sample;
            self.price_count = new_count;
            self.next_slot = new_next;
            self.samples_seen += 1;
            self.primed = false;
            self.current_value = f64::NAN;
            return Ok(f64::NAN);
        }

        let mut sum_x = 0.0_f64;
        let mut sum_y = 0.0_f64;
        let mut sum_xx = 0.0_f64;
        let mut sum_xy = 0.0_f64;
        let mut sum_yy = 0.0_f64;
        for lag in 0..window_length {
            let sample_x = if lag == 0 {
                sample
            } else {
                self.prices[(write_slot + window_length - lag) % window_length]
            };
            let sample_y = -(lag as f64);
            sum_x = sum_x + sample_x;
            sum_y = sum_y + sample_y;
            sum_xx = sum_xx + sample_x * sample_x;
            sum_xy = sum_xy + sample_x * sample_y;
            sum_yy = sum_yy + sample_y * sample_y;
        }

        let real_length = window_length as f64;
        let price_variance = real_length * sum_xx - sum_x * sum_x;
        let time_variance = real_length * sum_yy - sum_y * sum_y;
        let numerator = real_length * sum_xy - sum_x * sum_y;
        if !sum_x.is_finite()
            || !sum_y.is_finite()
            || !sum_xx.is_finite()
            || !sum_xy.is_finite()
            || !sum_yy.is_finite()
            || !price_variance.is_finite()
            || !time_variance.is_finite()
            || !numerator.is_finite()
        {
            return Err("correlation sums and variance terms must remain finite".to_string());
        }

        let mut correlation = self.stored_correlation;
        let variance_valid = price_variance > 0.0 && time_variance > 0.0;
        if variance_valid {
            let product = price_variance * time_variance;
            if !product.is_finite() || product <= 0.0 {
                return Err("positive variance product must be finite and resolvable".to_string());
            }
            correlation = numerator / product.sqrt();
            if !correlation.is_finite() {
                return Err("normalized correlation must remain finite".to_string());
            }
        }

        self.prices[write_slot] = sample;
        self.price_count = new_count;
        self.next_slot = new_next;
        self.samples_seen += 1;
        self.primed = true;
        self.stored_correlation = correlation;
        self.current_value = correlation;
        self.state_snapshot = CorrelationTrendState {
            sum_x,
            sum_y,
            sum_xx,
            sum_xy,
            sum_yy,
            numerator,
            price_variance_term: price_variance,
            time_variance_term: time_variance,
            correlation,
            variance_valid,
        };

        Ok(correlation)
    }

    /// Consumes one scalar sample and returns the Pearson correlation value, panicking on non-NaN invalid/overflowing input.
    pub fn update(&mut self, sample: f64) -> f64 {
        self.try_update(sample)
            .unwrap_or_else(|reason| panic!("CorrelationTrend::update failed: {reason}"))
    }
}

impl Indicator for CorrelationTrend {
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
    use crate::indicators::john_ehlers::correlation_trend::testdata::testdata as fixtures;

    const FIXTURE_TOLERANCE: f64 = 5e-13;
    const EXACT_TOLERANCE: f64 = 1e-14;

    fn assert_close_or_nan(actual: f64, expected: f64, tolerance: f64, label: &str) {
        if expected.is_nan() {
            assert!(actual.is_nan(), "{label}: expected NaN, got {actual}");
            return;
        }
        assert!(
            !actual.is_nan(),
            "{label}: expected {expected}, got NaN"
        );
        let scale = actual.abs().max(expected.abs());
        let allowed = tolerance.max(tolerance * scale);
        assert!(
            (actual - expected).abs() <= allowed,
            "{label}: expected {expected}, got {actual} (diff {})",
            (actual - expected).abs()
        );
    }

    fn assert_state_equal(
        actual: CorrelationTrendState,
        expected: CorrelationTrendState,
        label: &str,
    ) {
        assert_close_or_nan(actual.sum_x, expected.sum_x, 0.0, label);
        assert_close_or_nan(actual.sum_y, expected.sum_y, 0.0, label);
        assert_close_or_nan(actual.sum_xx, expected.sum_xx, 0.0, label);
        assert_close_or_nan(actual.sum_xy, expected.sum_xy, 0.0, label);
        assert_close_or_nan(actual.sum_yy, expected.sum_yy, 0.0, label);
        assert_close_or_nan(actual.numerator, expected.numerator, 0.0, label);
        assert_close_or_nan(
            actual.price_variance_term,
            expected.price_variance_term,
            0.0,
            label,
        );
        assert_close_or_nan(
            actual.time_variance_term,
            expected.time_variance_term,
            0.0,
            label,
        );
        assert_close_or_nan(actual.correlation, expected.correlation, 0.0, label);
        assert_eq!(actual.variance_valid, expected.variance_valid, "{label}");
    }

    #[test]
    fn matches_all_12_reference_fixtures() {
        let closes = fixtures::test_input();
        assert_eq!(closes.len(), 252);

        let reference_cases: Vec<(&str, i32, Vec<f64>)> = vec![
            ("L20", 20, fixtures::expected_l20()),
            ("L1", 1, fixtures::expected_l1()),
            ("L2", 2, fixtures::expected_l2()),
            ("L3", 3, fixtures::expected_l3()),
            ("L5", 5, fixtures::expected_l5()),
            ("L10", 10, fixtures::expected_l10()),
            ("L40", 40, fixtures::expected_l40()),
            ("L60", 60, fixtures::expected_l60()),
            ("L126", 126, fixtures::expected_l126()),
            ("L251", 251, fixtures::expected_l251()),
            ("L252", 252, fixtures::expected_l252()),
            ("L253", 253, fixtures::expected_l253()),
        ];

        for (case_name, window_length, expected_series) in reference_cases {
            let mut subject = CorrelationTrend::new(&CorrelationTrendParams {
                length: window_length,
                ..Default::default()
            })
            .unwrap();
            let warmup = (window_length as usize) - 1;
            assert_eq!(subject.length(), window_length as usize);
            assert_eq!(subject.warmup_bars(), warmup);

            for (index, &close_price) in closes.iter().enumerate() {
                let computed = subject.update(close_price);
                assert_eq!(subject.is_primed(), index >= warmup, "{case_name}[{index}]");
                assert_eq!(computed.is_nan(), index < warmup, "{case_name}[{index}]");
                assert_close_or_nan(
                    subject.value(),
                    computed,
                    EXACT_TOLERANCE,
                    &format!("{case_name}[{index}] value"),
                );
                assert_close_or_nan(
                    computed,
                    expected_series[index],
                    FIXTURE_TOLERANCE,
                    &format!("{case_name}[{index}]"),
                );
            }
        }
    }

    #[test]
    fn metadata_descriptor_and_component_mnemonics() {
        assert_eq!(CorrelationTrendOutput::Value.to_string(), "value");
        let subject = CorrelationTrend::default_instance().unwrap();
        let meta = subject.metadata();
        assert_eq!(meta.identifier, Identifier::CorrelationTrend);
        assert_eq!(meta.mnemonic, "cort(20)");
        assert_eq!(meta.description, "Correlation trend cort(20)");
        assert_eq!(meta.outputs.len(), 1);
        assert_eq!(meta.outputs[0].kind, CorrelationTrendOutput::Value as i32);
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);
        assert_eq!(meta.outputs[0].mnemonic, "cort(20)");
        assert_eq!(meta.outputs[0].description, "Correlation trend cort(20)");

        let descriptor = descriptor_of(Identifier::CorrelationTrend).unwrap();
        assert_eq!(descriptor.family, "John Ehlers");
        assert_eq!(descriptor.adaptivity, Adaptivity::Static);
        assert_eq!(descriptor.input_requirement, InputRequirement::ScalarInput);
        assert_eq!(descriptor.volume_usage, VolumeUsage::NoVolume);
        assert_eq!(descriptor.outputs.len(), 1);
        assert_eq!(descriptor.outputs[0].role, Role::Correlation);
        assert_eq!(descriptor.outputs[0].pane, Pane::Own);

        let mnemonic_cases = [
            (CorrelationTrendParams::default(), "cort(20)"),
            (
                CorrelationTrendParams {
                    length: 14,
                    bar_component: Some(BarComponent::Median),
                    ..Default::default()
                },
                "cort(14, hl/2)",
            ),
            (
                CorrelationTrendParams {
                    length: 14,
                    quote_component: Some(QuoteComponent::Bid),
                    ..Default::default()
                },
                "cort(14, b)",
            ),
            (
                CorrelationTrendParams {
                    length: 14,
                    trade_component: Some(TradeComponent::Volume),
                    ..Default::default()
                },
                "cort(14, v)",
            ),
            (
                CorrelationTrendParams {
                    length: 14,
                    bar_component: Some(BarComponent::Open),
                    quote_component: Some(QuoteComponent::Bid),
                    ..Default::default()
                },
                "cort(14, o, b)",
            ),
            (
                CorrelationTrendParams {
                    length: 14,
                    bar_component: Some(BarComponent::High),
                    trade_component: Some(TradeComponent::Volume),
                    ..Default::default()
                },
                "cort(14, h, v)",
            ),
            (
                CorrelationTrendParams {
                    length: 14,
                    quote_component: Some(QuoteComponent::Ask),
                    trade_component: Some(TradeComponent::Volume),
                    ..Default::default()
                },
                "cort(14, a, v)",
            ),
        ];

        for (case_params, expected_mnemonic) in mnemonic_cases {
            assert_eq!(mnemonic(&case_params), expected_mnemonic);
            let instance = CorrelationTrend::new(&case_params).unwrap();
            assert_eq!(instance.mnemonic_str(), expected_mnemonic);
            assert_eq!(
                instance.metadata().description,
                format!("Correlation trend {expected_mnemonic}")
            );
        }
    }

    #[test]
    fn entity_routing_matches_direct_scalar_updates() {
        let opens = fixtures::test_open();
        let highs = fixtures::test_high();
        let lows = fixtures::test_low();
        let closes = fixtures::test_input();

        let mut direct_indicator = CorrelationTrend::new_default().unwrap();
        let mut scalar_indicator = CorrelationTrend::new_default().unwrap();
        let mut bar_close_indicator = CorrelationTrend::new_default().unwrap();
        let mut quote_indicator = CorrelationTrend::new_default().unwrap();
        let mut trade_indicator = CorrelationTrend::new_default().unwrap();
        let mut bar_median_indicator = CorrelationTrend::new(&CorrelationTrendParams {
            bar_component: Some(BarComponent::Median),
            ..Default::default()
        })
        .unwrap();
        let mut median_direct_indicator = CorrelationTrend::new_default().unwrap();

        for index in 0..closes.len() {
            let close_price = closes[index];
            let timestamp = index as i64;
            let direct_out = direct_indicator.update(close_price);

            let scalar_entity = Scalar::new(timestamp, close_price);
            let scalar_out = scalar_indicator.update_scalar(&scalar_entity)[0]
                .downcast_ref::<Scalar>()
                .unwrap()
                .value;

            let bar_entity = Bar::new(
                timestamp,
                opens[index],
                highs[index],
                lows[index],
                close_price,
                1000.0,
            );
            let bar_close_out = bar_close_indicator.update_bar(&bar_entity)[0]
                .downcast_ref::<Scalar>()
                .unwrap()
                .value;

            let quote_entity = Quote::new(timestamp, close_price, close_price, 10.0, 10.0);
            let quote_out = quote_indicator.update_quote(&quote_entity)[0]
                .downcast_ref::<Scalar>()
                .unwrap()
                .value;

            let trade_entity = Trade::new(timestamp, close_price, 10.0);
            let trade_out = trade_indicator.update_trade(&trade_entity)[0]
                .downcast_ref::<Scalar>()
                .unwrap()
                .value;

            assert_close_or_nan(scalar_out, direct_out, EXACT_TOLERANCE, "scalar");
            assert_close_or_nan(bar_close_out, direct_out, EXACT_TOLERANCE, "bar_close");
            assert_close_or_nan(quote_out, direct_out, EXACT_TOLERANCE, "quote");
            assert_close_or_nan(trade_out, direct_out, EXACT_TOLERANCE, "trade");

            let median_bar_out = bar_median_indicator.update_bar(&bar_entity)[0]
                .downcast_ref::<Scalar>()
                .unwrap()
                .value;
            let median_direct = median_direct_indicator.update(0.5 * (highs[index] + lows[index]));
            assert_close_or_nan(median_bar_out, median_direct, EXACT_TOLERANCE, "bar_median");
        }
    }

    #[test]
    fn invariants_nan_overflow_and_reset() {
        let mut pearson_probe = CorrelationTrend::new(&CorrelationTrendParams {
            length: 3,
            ..Default::default()
        })
        .unwrap();
        assert!(pearson_probe.update(1.0).is_nan());
        assert!(pearson_probe.update(2.0).is_nan());
        assert_close_or_nan(
            pearson_probe.update(10.0),
            27.0 / 876.0_f64.sqrt(),
            EXACT_TOLERANCE,
            "pearson_probe",
        );

        let mut tie_hold = CorrelationTrend::new(&CorrelationTrendParams {
            length: 2,
            ..Default::default()
        })
        .unwrap();
        assert!(tie_hold.update(1.0).is_nan());
        assert_close_or_nan(tie_hold.update(2.0), 1.0, EXACT_TOLERANCE, "tie_hold_1");
        assert_close_or_nan(tie_hold.update(2.0), 1.0, EXACT_TOLERANCE, "tie_hold_2");
        assert!(!tie_hold.state().variance_valid);

        let closes = fixtures::test_input();
        let expected_ten = fixtures::expected_l10();
        let mut subject = CorrelationTrend::new(&CorrelationTrendParams {
            length: 10,
            ..Default::default()
        })
        .unwrap();

        for (index, &close_price) in closes.iter().enumerate() {
            if matches!(index, 0 | 4 | 9 | 50) {
                let before_state = subject.state();
                let before_seen = subject.samples_seen();
                assert!(subject.update(f64::NAN).is_nan());
                assert_eq!(subject.samples_seen(), before_seen);
                assert_state_equal(subject.state(), before_state, "nan_state");
            }
            assert_close_or_nan(
                subject.update(close_price),
                expected_ten[index],
                FIXTURE_TOLERANCE,
                &format!("L10[{index}]"),
            );
        }

        let snapshot = subject.state();
        let seen_before = subject.samples_seen();
        assert!(subject.try_update(f64::INFINITY).is_err());
        assert!(subject.try_update(f64::NEG_INFINITY).is_err());
        assert_eq!(subject.samples_seen(), seen_before);
        assert_state_equal(subject.state(), snapshot, "inf_reject");

        let mut overflow_probe = CorrelationTrend::new(&CorrelationTrendParams {
            length: 3,
            ..Default::default()
        })
        .unwrap();
        let _ = overflow_probe.update(3e153);
        let _ = overflow_probe.update(-3e153);
        assert!(overflow_probe.try_update(3e153).is_err());
        assert_eq!(overflow_probe.samples_seen(), 2);
        assert!(!overflow_probe.is_primed());

        subject.reset();
        assert!(!subject.is_primed());
        assert_eq!(subject.samples_seen(), 0);
        assert!(subject.value().is_nan());
        for (index, &close_price) in closes.iter().enumerate() {
            assert_close_or_nan(
                subject.update(close_price),
                expected_ten[index],
                FIXTURE_TOLERANCE,
                &format!("reset L10[{index}]"),
            );
        }

        assert!(CorrelationTrend::new(&CorrelationTrendParams {
            length: 0,
            ..Default::default()
        })
        .is_err());
        assert!(CorrelationTrend::new(&CorrelationTrendParams {
            length: -4,
            ..Default::default()
        })
        .is_err());
    }
}
