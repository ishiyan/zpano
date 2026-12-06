use std::f64::consts::PI;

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

const PERIOD_DX: f64 = 10.0;
const WARMUP_BARS: usize = 0;
const DEFAULT_PERIOD_MIN: f64 = 10.0;
const DEFAULT_BETA: f64 = 0.2;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum OneEuroFilterOutput {
    Value = 1,
}

pub type OutputKind = OneEuroFilterOutput;

impl OneEuroFilterOutput {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Value => "value",
        }
    }
}

impl std::fmt::Display for OneEuroFilterOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct OneEuroFilterParams {
    pub period_min: f64,
    pub beta: f64,
    pub bar_component: Option<BarComponent>,
    pub quote_component: Option<QuoteComponent>,
    pub trade_component: Option<TradeComponent>,
}

pub type Params = OneEuroFilterParams;

impl Default for OneEuroFilterParams {
    fn default() -> Self {
        Self {
            period_min: DEFAULT_PERIOD_MIN,
            beta: DEFAULT_BETA,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

pub fn default_params() -> OneEuroFilterParams {
    OneEuroFilterParams::default()
}

#[derive(Debug, Clone, Copy)]
pub struct OneEuroFilterState {
    pub samples_seen: usize,
    pub previous_price: Option<f64>,
    pub smoothed_dx: f64,
    pub smoothed: f64,
    pub cutoff: Option<f64>,
    pub alpha: Option<f64>,
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ResolvedOneEuroFilterParams {
    pub period_min: f64,
    pub beta: f64,
}

fn format_number(number: f64) -> String {
    let normalized = if number == 0.0 { 0.0 } else { number };
    format!("{normalized}")
}

pub fn mnemonic(params: &OneEuroFilterParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    let period_min_text = format_number(params.period_min);
    let beta_text = format_number(params.beta);
    format!("oef({period_min_text}, {beta_text}{suffix})")
}

pub struct OneEuroFilter {
    line: LineIndicator,
    metadata: Metadata,
    parameters: ResolvedOneEuroFilterParams,
    alpha_dx: f64,
    samples_seen: usize,
    previous_price: Option<f64>,
    smoothed_dx: f64,
    smoothed: f64,
    current_value: f64,
    cutoff: Option<f64>,
    alpha: Option<f64>,
    primed: bool,
}

impl OneEuroFilter {
    pub fn new(params: &OneEuroFilterParams) -> Result<Self, String> {
        if !params.period_min.is_finite() || params.period_min <= 0.0 {
            return Err(
                "invalid one euro filter parameters: period_min must be finite and greater than zero"
                    .to_string(),
            );
        }
        if !params.beta.is_finite() {
            return Err("invalid one euro filter parameters: beta must be finite".to_string());
        }

        let normalized_period_min = if params.period_min == 0.0 {
            0.0
        } else {
            params.period_min
        };
        let normalized_beta = if params.beta == 0.0 {
            0.0
        } else {
            params.beta
        };

        let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);

        let bar_func = bar_component_value(bar_comp);
        let quote_func = quote_component_value(quote_comp);
        let trade_func = trade_component_value(trade_comp);

        let mnemonic_text = mnemonic(params);
        let description_text = format!("One Euro filter {mnemonic_text}");
        let metadata = build_metadata(
            Identifier::OneEuroFilter,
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
            parameters: ResolvedOneEuroFilterParams {
                period_min: normalized_period_min,
                beta: normalized_beta,
            },
            alpha_dx: 2.0 * PI / (4.0 * PI + PERIOD_DX),
            samples_seen: 0,
            previous_price: None,
            smoothed_dx: 0.0,
            smoothed: f64::NAN,
            current_value: f64::NAN,
            cutoff: None,
            alpha: None,
            primed: false,
        })
    }

    pub fn new_default() -> Result<Self, String> {
        Self::new(&default_params())
    }

    pub fn default_instance() -> Result<Self, String> {
        Self::new_default()
    }

    pub fn reset(&mut self) {
        self.samples_seen = 0;
        self.previous_price = None;
        self.smoothed_dx = 0.0;
        self.smoothed = f64::NAN;
        self.current_value = f64::NAN;
        self.cutoff = None;
        self.alpha = None;
        self.primed = false;
    }

    pub fn parameters(&self) -> ResolvedOneEuroFilterParams {
        self.parameters
    }

    pub fn period_min(&self) -> f64 {
        self.parameters.period_min
    }

    pub fn beta(&self) -> f64 {
        self.parameters.beta
    }

    pub fn alpha_dx(&self) -> f64 {
        self.alpha_dx
    }

    pub fn warmup_bars(&self) -> usize {
        WARMUP_BARS
    }

    pub fn samples_seen(&self) -> usize {
        self.samples_seen
    }

    pub fn value(&self) -> f64 {
        self.current_value
    }

    pub fn smoothed_dx(&self) -> f64 {
        self.smoothed_dx
    }

    pub fn cutoff(&self) -> Option<f64> {
        self.cutoff
    }

    pub fn alpha(&self) -> Option<f64> {
        self.alpha
    }

    pub fn state(&self) -> OneEuroFilterState {
        OneEuroFilterState {
            samples_seen: self.samples_seen,
            previous_price: self.previous_price,
            smoothed_dx: self.smoothed_dx,
            smoothed: self.smoothed,
            cutoff: self.cutoff,
            alpha: self.alpha,
        }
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

        let Some(prior_price) = self.previous_price else {
            self.previous_price = Some(sample);
            self.smoothed_dx = 0.0;
            self.smoothed = sample;
            self.current_value = sample;
            self.cutoff = None;
            self.alpha = None;
            self.samples_seen = 1;
            self.primed = true;
            return Ok(sample);
        };

        let diff = sample - prior_price;
        let smoothed_dx = self.alpha_dx * diff + (1.0 - self.alpha_dx) * self.smoothed_dx;
        let cutoff = self.parameters.period_min + self.parameters.beta * smoothed_dx.abs();
        if !smoothed_dx.is_finite() || !cutoff.is_finite() || cutoff <= 0.0 {
            return Err("adaptive cutoff must be finite and greater than zero".to_string());
        }

        let alpha = 2.0 * PI / (4.0 * PI + cutoff);
        let smoothed = alpha * sample + (1.0 - alpha) * self.smoothed;
        if !smoothed.is_finite() {
            return Err("filtered output must be finite".to_string());
        }

        self.previous_price = Some(sample);
        self.smoothed_dx = smoothed_dx;
        self.smoothed = smoothed;
        self.current_value = smoothed;
        self.cutoff = Some(cutoff);
        self.alpha = Some(alpha);
        self.samples_seen += 1;
        self.primed = true;

        Ok(smoothed)
    }

    pub fn update(&mut self, sample: f64) -> f64 {
        self.try_update(sample)
            .unwrap_or_else(|reason| panic!("OneEuroFilter::update failed: {reason}"))
    }
}

impl Indicator for OneEuroFilter {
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
    use crate::indicators::john_ehlers::one_euro_filter::testdata;
    use crate::indicators::john_ehlers::one_euro_filter::testdata::testdata as inputs;

    const FIXTURE_TOLERANCE: f64 = 1e-13;
    const EXACT_TOLERANCE: f64 = 1e-14;

    fn chronological_oracle(prices: &[f64], period_min: f64, beta: f64) -> Vec<f64> {
        if prices.is_empty() {
            return Vec::new();
        }
        let alpha_dx = 2.0 * PI / (4.0 * PI + 10.0);
        let mut smoothed_dx = 0.0;
        let mut outputs = vec![0.0; prices.len()];
        outputs[0] = prices[0];

        for bar_index in 1..prices.len() {
            let diff = prices[bar_index] - prices[bar_index - 1];
            smoothed_dx = alpha_dx * diff + (1.0 - alpha_dx) * smoothed_dx;
            let cutoff = period_min + beta * smoothed_dx.abs();
            let alpha = 2.0 * PI / (4.0 * PI + cutoff);
            outputs[bar_index] = alpha * prices[bar_index] + (1.0 - alpha) * outputs[bar_index - 1];
        }
        outputs
    }

    fn assert_close_or_nan(actual: f64, expected: f64, tolerance: f64, context: &str) {
        if expected.is_nan() {
            assert!(actual.is_nan(), "{context}: expected NaN, got {actual}");
        } else {
            let scale = 1.0_f64.max(expected.abs());
            assert!(
                actual.is_finite() && (actual - expected).abs() <= tolerance * scale,
                "{context}: expected {expected:.17e}, got {actual:.17e}"
            );
        }
    }

    fn floats_identical_or_nan(left: f64, right: f64) -> bool {
        (left.is_nan() && right.is_nan()) || left == right
    }

    fn assert_states_equal(left: OneEuroFilterState, right: OneEuroFilterState) {
        assert_eq!(left.samples_seen, right.samples_seen);
        assert_eq!(left.previous_price, right.previous_price);
        assert!(floats_identical_or_nan(left.smoothed_dx, right.smoothed_dx));
        assert!(floats_identical_or_nan(left.smoothed, right.smoothed));
        assert_eq!(left.cutoff, right.cutoff);
        assert_eq!(left.alpha, right.alpha);
    }

    #[test]
    fn test_reference_fixtures_and_chronological_oracle() {
        let close = inputs::test_input();
        assert_eq!(close.len(), 252);

        let cases: Vec<(&str, f64, f64, Vec<f64>)> = vec![
            ("PM2_B0", 2.0, 0.0, testdata::expected_pm2_b0()),
            ("PM2_B0_2", 2.0, 0.2, testdata::expected_pm2_b0_2()),
            ("PM2_B2", 2.0, 2.0, testdata::expected_pm2_b2()),
            ("PM2_Bm0_2", 2.0, -0.2, testdata::expected_pm2_bm0_2()),
            ("PM10_B0", 10.0, 0.0, testdata::expected_pm10_b0()),
            ("PM10_B0_2", 10.0, 0.2, testdata::expected_pm10_b0_2()),
            ("PM10_B2", 10.0, 2.0, testdata::expected_pm10_b2()),
            ("PM10_Bm0_2", 10.0, -0.2, testdata::expected_pm10_bm0_2()),
            ("PM30_B0", 30.0, 0.0, testdata::expected_pm30_b0()),
            ("PM30_B0_2", 30.0, 0.2, testdata::expected_pm30_b0_2()),
            ("PM30_B2", 30.0, 2.0, testdata::expected_pm30_b2()),
            ("PM30_Bm0_2", 30.0, -0.2, testdata::expected_pm30_bm0_2()),
        ];

        for (name, period_min, beta, expected) in cases {
            assert_eq!(expected.len(), 252);
            let mut subject = OneEuroFilter::new(&OneEuroFilterParams {
                period_min,
                beta,
                ..default_params()
            })
            .unwrap();
            assert_eq!(subject.warmup_bars(), 0);
            assert!(!subject.is_primed());
            assert!(subject.value().is_nan());

            let exact_expected = chronological_oracle(&close, period_min, beta);
            for (bar_index, &price) in close.iter().enumerate() {
                let actual = subject.update(price);
                assert!(subject.is_primed());
                if bar_index == 0 {
                    assert_eq!(actual, price);
                }
                assert_close_or_nan(
                    actual,
                    expected[bar_index],
                    FIXTURE_TOLERANCE,
                    &format!("{name}[{bar_index}]"),
                );
                assert_close_or_nan(
                    actual,
                    exact_expected[bar_index],
                    EXACT_TOLERANCE,
                    &format!("{name} exact[{bar_index}]"),
                );
                assert_close_or_nan(
                    subject.value(),
                    expected[bar_index],
                    FIXTURE_TOLERANCE,
                    &format!("{name} value[{bar_index}]"),
                );
            }
            assert_eq!(subject.samples_seen(), 252);
        }
    }

    #[test]
    fn test_mnemonics_metadata_and_descriptor() {
        assert_eq!(format_number(-0.0), "0");
        assert_eq!(OneEuroFilterOutput::Value.to_string(), "value");

        let cases: Vec<(OneEuroFilterParams, &str)> = vec![
            (default_params(), "oef(10, 0.2)"),
            (
                OneEuroFilterParams {
                    period_min: 2.0,
                    beta: 0.0,
                    ..default_params()
                },
                "oef(2, 0)",
            ),
            (
                OneEuroFilterParams {
                    period_min: 10.0,
                    beta: -0.0,
                    ..default_params()
                },
                "oef(10, 0)",
            ),
            (
                OneEuroFilterParams {
                    period_min: 10.0,
                    beta: -0.2,
                    ..default_params()
                },
                "oef(10, -0.2)",
            ),
            (
                OneEuroFilterParams {
                    period_min: 2.5,
                    beta: 0.2,
                    ..default_params()
                },
                "oef(2.5, 0.2)",
            ),
            (
                OneEuroFilterParams {
                    period_min: 10.0,
                    beta: 0.2,
                    bar_component: Some(DEFAULT_BAR_COMPONENT),
                    quote_component: Some(DEFAULT_QUOTE_COMPONENT),
                    trade_component: Some(DEFAULT_TRADE_COMPONENT),
                },
                "oef(10, 0.2)",
            ),
            (
                OneEuroFilterParams {
                    period_min: 10.0,
                    beta: 0.2,
                    bar_component: Some(BarComponent::Median),
                    ..default_params()
                },
                "oef(10, 0.2, hl/2)",
            ),
            (
                OneEuroFilterParams {
                    period_min: 10.0,
                    beta: 0.2,
                    quote_component: Some(QuoteComponent::Bid),
                    ..default_params()
                },
                "oef(10, 0.2, b)",
            ),
            (
                OneEuroFilterParams {
                    period_min: 10.0,
                    beta: 0.2,
                    trade_component: Some(TradeComponent::Volume),
                    ..default_params()
                },
                "oef(10, 0.2, v)",
            ),
            (
                OneEuroFilterParams {
                    period_min: 10.0,
                    beta: 0.2,
                    bar_component: Some(BarComponent::Open),
                    quote_component: Some(QuoteComponent::Bid),
                    trade_component: None,
                },
                "oef(10, 0.2, o, b)",
            ),
            (
                OneEuroFilterParams {
                    period_min: 10.0,
                    beta: 0.2,
                    bar_component: Some(BarComponent::High),
                    quote_component: None,
                    trade_component: Some(TradeComponent::Volume),
                },
                "oef(10, 0.2, h, v)",
            ),
            (
                OneEuroFilterParams {
                    period_min: 10.0,
                    beta: 0.2,
                    bar_component: None,
                    quote_component: Some(QuoteComponent::Ask),
                    trade_component: Some(TradeComponent::Volume),
                },
                "oef(10, 0.2, a, v)",
            ),
            (
                OneEuroFilterParams {
                    period_min: 30.0,
                    beta: -0.2,
                    bar_component: Some(BarComponent::Average),
                    quote_component: Some(QuoteComponent::Ask),
                    trade_component: Some(TradeComponent::Volume),
                },
                "oef(30, -0.2, ohlc/4, a, v)",
            ),
        ];

        for (params, want) in cases {
            assert_eq!(mnemonic(&params), want);
            let ind = OneEuroFilter::new(&params).unwrap();
            assert_eq!(ind.metadata().mnemonic, want);
        }

        let default_ind = OneEuroFilter::new_default().unwrap();
        let meta = default_ind.metadata();
        assert_eq!(meta.identifier, Identifier::OneEuroFilter);
        assert_eq!(meta.mnemonic, "oef(10, 0.2)");
        assert_eq!(meta.description, "One Euro filter oef(10, 0.2)");
        assert_eq!(meta.outputs.len(), 1);
        assert_eq!(meta.outputs[0].kind, 1);
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);
        assert_eq!(meta.outputs[0].mnemonic, "oef(10, 0.2)");
        assert_eq!(meta.outputs[0].description, "One Euro filter oef(10, 0.2)");

        let descriptor = descriptor_of(Identifier::OneEuroFilter).unwrap();
        assert_eq!(descriptor.family, "John Ehlers");
        assert_eq!(descriptor.adaptivity, Adaptivity::Adaptive);
        assert_eq!(descriptor.input_requirement, InputRequirement::ScalarInput);
        assert_eq!(descriptor.volume_usage, VolumeUsage::NoVolume);
        assert_eq!(descriptor.outputs.len(), 1);
        assert_eq!(descriptor.outputs[0].role, Role::Smoother);
        assert_eq!(descriptor.outputs[0].pane, Pane::Price);
    }

    #[test]
    fn test_entity_routing_parity() {
        let close = inputs::test_input();
        let high = inputs::test_high();
        let low = inputs::test_low();
        let open = inputs::test_open();
        let expected_default = testdata::expected_pm10_b0_2();

        let mut via_bar_close = OneEuroFilter::new_default().unwrap();
        let mut via_bar_median = OneEuroFilter::new(&OneEuroFilterParams {
            bar_component: Some(BarComponent::Median),
            ..default_params()
        })
        .unwrap();
        let mut via_bar_median_ref = OneEuroFilter::new_default().unwrap();
        let mut via_scalar = OneEuroFilter::new_default().unwrap();
        let mut via_quote = OneEuroFilter::new_default().unwrap();
        let mut via_trade = OneEuroFilter::new_default().unwrap();

        for bar_index in 0..close.len() {
            let close_price = close[bar_index];
            let high_price = high[bar_index];
            let low_price = low[bar_index];
            let open_price = open[bar_index];
            let timestamp = (bar_index + 1) as i64;

            let bar = Bar::new(
                timestamp,
                open_price,
                high_price,
                low_price,
                close_price,
                1000.0,
            );
            let scalar = Scalar::new(timestamp, close_price);
            let quote = Quote::new(timestamp, close_price, close_price, 10.0, 10.0);
            let trade = Trade::new(timestamp, close_price, 50.0);

            let bar_out = via_bar_close.update_bar(&bar)[0]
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

            assert_close_or_nan(
                bar_out,
                expected_default[bar_index],
                FIXTURE_TOLERANCE,
                "bar close",
            );
            assert_close_or_nan(bar_out, scalar_out, EXACT_TOLERANCE, "bar vs scalar");
            assert_close_or_nan(quote_out, scalar_out, EXACT_TOLERANCE, "quote vs scalar");
            assert_close_or_nan(trade_out, scalar_out, EXACT_TOLERANCE, "trade vs scalar");

            let bar_med_out = via_bar_median.update_bar(&bar)[0]
                .downcast_ref::<Scalar>()
                .unwrap()
                .value;
            let expected_med = via_bar_median_ref.update(0.5 * (high_price + low_price));
            assert_close_or_nan(bar_med_out, expected_med, EXACT_TOLERANCE, "bar median");
        }
    }

    #[test]
    fn test_edge_branches_atomicity_reset_and_validation() {
        for bad_period_min in [0.0, -0.001, -10.0, f64::NAN, f64::INFINITY, f64::NEG_INFINITY] {
            assert!(
                OneEuroFilter::new(&OneEuroFilterParams {
                    period_min: bad_period_min,
                    ..default_params()
                })
                .is_err(),
                "expected error for period_min {bad_period_min}"
            );
        }
        for bad_beta in [f64::NAN, f64::INFINITY, f64::NEG_INFINITY] {
            assert!(
                OneEuroFilter::new(&OneEuroFilterParams {
                    beta: bad_beta,
                    ..default_params()
                })
                .is_err(),
                "expected error for beta {bad_beta}"
            );
        }

        let mut zero_stream = OneEuroFilter::new_default().unwrap();
        assert_eq!(zero_stream.update(0.0), 0.0);
        assert!(zero_stream.is_primed());
        let step_response = zero_stream.update(10.0);
        assert!(step_response > 0.0 && step_response < 10.0);

        let mut constant_stream = OneEuroFilter::new_default().unwrap();
        for _ in 0..30 {
            assert_eq!(constant_stream.update(42.5), 42.5);
        }

        let mut sharpening = OneEuroFilter::new(&OneEuroFilterParams {
            period_min: 1.0,
            beta: -2.0,
            ..default_params()
        })
        .unwrap();
        let _ = sharpening.update(100.0);
        let snapshot_before_cutoff_fail = sharpening.state();
        assert!(sharpening.try_update(110.0).is_err());
        assert_states_equal(sharpening.state(), snapshot_before_cutoff_fail);
        let recovered = sharpening.update(100.5);
        assert!(recovered > 100.0 && recovered < 100.5);

        let close = inputs::test_input();
        let expected_default = testdata::expected_pm10_b0_2();
        let mut subject = OneEuroFilter::new_default().unwrap();

        for (bar_index, &close_price) in close.iter().enumerate() {
            if matches!(bar_index, 0 | 1 | 50 | 150) {
                let before_state = subject.state();
                let nan_out = subject.update(f64::NAN);
                assert!(nan_out.is_nan());
                assert_states_equal(subject.state(), before_state);
            }
            let snapshot = subject.state();
            assert!(subject.try_update(f64::INFINITY).is_err());
            assert!(subject.try_update(f64::NEG_INFINITY).is_err());
            assert_states_equal(subject.state(), snapshot);

            assert_close_or_nan(
                subject.update(close_price),
                expected_default[bar_index],
                FIXTURE_TOLERANCE,
                &format!("nan skip[{bar_index}]"),
            );
        }

        subject.reset();
        let fresh = OneEuroFilter::new_default().unwrap();
        assert_states_equal(subject.state(), fresh.state());
        assert!(!subject.is_primed());
        assert!(subject.value().is_nan());
        for (bar_index, &close_price) in close.iter().enumerate() {
            assert_close_or_nan(
                subject.update(close_price),
                expected_default[bar_index],
                FIXTURE_TOLERANCE,
                &format!("reset[{bar_index}]"),
            );
        }
    }
}
