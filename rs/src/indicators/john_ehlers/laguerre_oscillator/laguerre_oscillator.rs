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

const MIN_LENGTH: f64 = 1.0;
const PASSTHROUGH_COUNT: usize = 3;
const RMS_LENGTH: usize = 100;
const WARMUP_BARS: usize = 99;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum LaguerreOscillatorOutput {
    Value = 1,
}

pub type OutputKind = LaguerreOscillatorOutput;

impl LaguerreOscillatorOutput {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Value => "value",
        }
    }
}

impl std::fmt::Display for LaguerreOscillatorOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct LaguerreOscillatorParams {
    pub length: f64,
    pub gamma: f64,
    pub bar_component: Option<BarComponent>,
    pub quote_component: Option<QuoteComponent>,
    pub trade_component: Option<TradeComponent>,
}

pub type Params = LaguerreOscillatorParams;

impl Default for LaguerreOscillatorParams {
    fn default() -> Self {
        Self {
            length: 30.0,
            gamma: 0.5,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

pub fn default_params() -> LaguerreOscillatorParams {
    LaguerreOscillatorParams::default()
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct LaguerreOscillatorState {
    pub accepted_samples: usize,
    pub price_1: f64,
    pub price_2: f64,
    pub output_1: f64,
    pub output_2: f64,
    pub l0: f64,
    pub l1: f64,
    pub signal: f64,
    pub rms_count: usize,
    pub rms_next: usize,
    pub squares: [f64; RMS_LENGTH],
    pub rms_state: f64,
    pub output_state: f64,
    pub rms: f64,
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ResolvedLaguerreOscillatorParams {
    pub length: f64,
    pub gamma: f64,
}

fn format_number(number: f64) -> String {
    let normalized = if number == 0.0 { 0.0 } else { number };
    format!("{normalized}")
}

fn smoother_coefficients(length: f64) -> Option<(f64, f64, f64)> {
    let angle = 2.0_f64.sqrt() * PI / length;
    let attenuation = (-angle).exp();
    let coeff2 = 2.0 * attenuation * angle.cos();
    let coeff3 = -attenuation * attenuation;
    let coeff1 = (1.0 + coeff2 - coeff3) / 4.0;
    if !coeff1.is_finite() || !coeff2.is_finite() || !coeff3.is_finite() {
        return None;
    }
    Some((coeff1, coeff2, coeff3))
}

pub fn mnemonic(params: &LaguerreOscillatorParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    let length_text = format_number(params.length);
    let gamma_text = format_number(params.gamma);
    format!("lgosc({length_text}, {gamma_text}{suffix})")
}

pub struct LaguerreOscillator {
    line: LineIndicator,
    metadata: Metadata,
    parameters: ResolvedLaguerreOscillatorParams,
    coeff1: f64,
    coeff2: f64,
    coeff3: f64,
    samples_seen: usize,
    price_1: f64,
    price_2: f64,
    output_1: f64,
    output_2: f64,
    l0_value: f64,
    l1_value: f64,
    signal_value: f64,
    squares: [f64; RMS_LENGTH],
    rms_count: usize,
    rms_next: usize,
    rms_state: f64,
    output_state: f64,
    rms_value: f64,
    current_value: f64,
}

impl LaguerreOscillator {
    pub fn new(params: &LaguerreOscillatorParams) -> Result<Self, String> {
        if !params.length.is_finite() || params.length < MIN_LENGTH {
            return Err(
                "invalid laguerre oscillator parameters: length must be a finite real >= 1"
                    .to_string(),
            );
        }
        if !params.gamma.is_finite() || !(0.0..1.0).contains(&params.gamma) {
            return Err(
                "invalid laguerre oscillator parameters: gamma must satisfy 0 <= gamma < 1"
                    .to_string(),
            );
        }

        let (coeff1, coeff2, coeff3) = smoother_coefficients(params.length).ok_or_else(|| {
            "invalid laguerre oscillator parameters: length must yield finite Ultimate Smoother coefficients"
                .to_string()
        })?;

        let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);

        let bar_func = bar_component_value(bar_comp);
        let quote_func = quote_component_value(quote_comp);
        let trade_func = trade_component_value(trade_comp);

        let mnemonic_text = mnemonic(params);
        let description_text = format!("Laguerre Oscillator {mnemonic_text}");
        let metadata = build_metadata(
            Identifier::LaguerreOscillator,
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
            parameters: ResolvedLaguerreOscillatorParams {
                length: params.length,
                gamma: params.gamma,
            },
            coeff1,
            coeff2,
            coeff3,
            samples_seen: 0,
            price_1: 0.0,
            price_2: 0.0,
            output_1: 0.0,
            output_2: 0.0,
            l0_value: 0.0,
            l1_value: 0.0,
            signal_value: 0.0,
            squares: [0.0; RMS_LENGTH],
            rms_count: 0,
            rms_next: 0,
            rms_state: 0.0,
            output_state: 0.0,
            rms_value: f64::NAN,
            current_value: f64::NAN,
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
        self.price_1 = 0.0;
        self.price_2 = 0.0;
        self.output_1 = 0.0;
        self.output_2 = 0.0;
        self.l0_value = 0.0;
        self.l1_value = 0.0;
        self.signal_value = 0.0;
        self.squares = [0.0; RMS_LENGTH];
        self.rms_count = 0;
        self.rms_next = 0;
        self.rms_state = 0.0;
        self.output_state = 0.0;
        self.rms_value = f64::NAN;
        self.current_value = f64::NAN;
    }

    pub fn parameters(&self) -> ResolvedLaguerreOscillatorParams {
        self.parameters
    }

    pub fn length(&self) -> f64 {
        self.parameters.length
    }

    pub fn gamma(&self) -> f64 {
        self.parameters.gamma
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

    pub fn l0(&self) -> f64 {
        self.l0_value
    }

    pub fn l1(&self) -> f64 {
        self.l1_value
    }

    pub fn signal(&self) -> f64 {
        self.signal_value
    }

    pub fn rms(&self) -> f64 {
        self.rms_value
    }

    pub fn state(&self) -> LaguerreOscillatorState {
        LaguerreOscillatorState {
            accepted_samples: self.samples_seen,
            price_1: self.price_1,
            price_2: self.price_2,
            output_1: self.output_1,
            output_2: self.output_2,
            l0: self.l0_value,
            l1: self.l1_value,
            signal: self.signal_value,
            rms_count: self.rms_count,
            rms_next: self.rms_next,
            squares: self.squares,
            rms_state: self.rms_state,
            output_state: self.output_state,
            rms: self.rms_value,
        }
    }

    pub fn mnemonic_str(&self) -> &str {
        &self.line.mnemonic
    }

    pub fn try_update(&mut self, sample: f64) -> Result<f64, String> {
        if sample.is_infinite() {
            return Err("sample must be finite or NaN (missing sample)".to_string());
        }
        if sample.is_nan() {
            return Ok(f64::NAN);
        }

        let next_l0 = if self.samples_seen < PASSTHROUGH_COUNT {
            sample
        } else {
            let smoother_out = (1.0 - self.coeff1) * sample
                + (2.0 * self.coeff1 - self.coeff2) * self.price_1
                - (self.coeff1 + self.coeff3) * self.price_2
                + self.coeff2 * self.output_1
                + self.coeff3 * self.output_2;
            if !smoother_out.is_finite() {
                return Err("Ultimate Smoother output must be finite".to_string());
            }
            smoother_out
        };

        let gamma = self.parameters.gamma;
        let next_l1 = -gamma * next_l0 + self.l0_value + gamma * self.l1_value;
        if !next_l1.is_finite() {
            return Err("Laguerre allpass stage output must be finite".to_string());
        }

        let next_signal = next_l0 - next_l1;
        if !next_signal.is_finite() {
            return Err("Laguerre oscillator difference must be finite".to_string());
        }

        let square = next_signal * next_signal;
        if !square.is_finite() {
            return Err("squared Laguerre oscillator difference must be finite".to_string());
        }

        let write_index = self.rms_next;
        let updated_rms_count = if self.rms_count >= RMS_LENGTH {
            RMS_LENGTH
        } else {
            self.rms_count + 1
        };
        let updated_rms_next = (write_index + 1) % RMS_LENGTH;

        let mut next_rms_state = self.rms_state;
        let mut next_output_state = self.output_state;
        let mut rms_output = f64::NAN;
        let mut published = f64::NAN;

        if updated_rms_count == RMS_LENGTH {
            let mut sum_squares = 0.0 + square;
            for lag in 1..RMS_LENGTH {
                let ring_index = (write_index + RMS_LENGTH - lag) % RMS_LENGTH;
                sum_squares = sum_squares + self.squares[ring_index];
            }
            if !sum_squares.is_finite() {
                return Err("RMS squared sum must be finite".to_string());
            }

            if sum_squares != 0.0 {
                next_rms_state = (sum_squares / (RMS_LENGTH as f64)).sqrt();
            }
            rms_output = next_rms_state;

            if next_rms_state != 0.0 {
                let candidate_output = next_signal / next_rms_state;
                if !candidate_output.is_finite() {
                    return Err(
                        "normalized Laguerre Oscillator output must be finite".to_string(),
                    );
                }
                next_output_state = candidate_output;
            }
            published = next_output_state;
        }

        self.squares[write_index] = square;
        self.rms_count = updated_rms_count;
        self.rms_next = updated_rms_next;
        self.rms_state = next_rms_state;
        self.output_state = next_output_state;
        self.price_2 = self.price_1;
        self.price_1 = sample;
        self.output_2 = self.output_1;
        self.output_1 = next_l0;
        self.l0_value = next_l0;
        self.l1_value = next_l1;
        self.signal_value = next_signal;
        self.rms_value = rms_output;
        self.samples_seen += 1;
        self.current_value = published;

        Ok(published)
    }

    pub fn update(&mut self, sample: f64) -> f64 {
        self.try_update(sample)
            .unwrap_or_else(|reason| panic!("LaguerreOscillator::update failed: {reason}"))
    }
}

impl Indicator for LaguerreOscillator {
    fn is_primed(&self) -> bool {
        self.samples_seen > WARMUP_BARS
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
    use crate::indicators::john_ehlers::laguerre_oscillator::testdata as fixtures;
    use crate::indicators::john_ehlers::laguerre_oscillator::testdata::testdata as inputs;

    const FIXTURE_TOLERANCE: f64 = 5e-13;
    const EXACT_TOLERANCE: f64 = 1e-13;

    fn assert_close_or_nan(actual: f64, expected: f64, tolerance: f64, context: &str) {
        if expected.is_nan() {
            assert!(actual.is_nan(), "{context}: expected NaN, got {actual}");
        } else {
            assert!(
                actual.is_finite() && (actual - expected).abs() <= tolerance,
                "{context}: expected {expected}, got {actual} (diff {})",
                (actual - expected).abs()
            );
        }
    }

    fn same_float_or_nan(left: f64, right: f64) -> bool {
        (left.is_nan() && right.is_nan()) || left == right
    }

    fn assert_states_equal(
        actual: &LaguerreOscillatorState,
        expected: &LaguerreOscillatorState,
        context: &str,
    ) {
        assert_eq!(actual.accepted_samples, expected.accepted_samples, "{context}");
        assert!(same_float_or_nan(actual.price_1, expected.price_1), "{context}");
        assert!(same_float_or_nan(actual.price_2, expected.price_2), "{context}");
        assert!(same_float_or_nan(actual.output_1, expected.output_1), "{context}");
        assert!(same_float_or_nan(actual.output_2, expected.output_2), "{context}");
        assert!(same_float_or_nan(actual.l0, expected.l0), "{context}");
        assert!(same_float_or_nan(actual.l1, expected.l1), "{context}");
        assert!(same_float_or_nan(actual.signal, expected.signal), "{context}");
        assert_eq!(actual.rms_count, expected.rms_count, "{context}");
        assert_eq!(actual.rms_next, expected.rms_next, "{context}");
        for slot in 0..RMS_LENGTH {
            assert!(
                same_float_or_nan(actual.squares[slot], expected.squares[slot]),
                "{context} slot {slot}"
            );
        }
        assert!(same_float_or_nan(actual.rms_state, expected.rms_state), "{context}");
        assert!(same_float_or_nan(actual.output_state, expected.output_state), "{context}");
        assert!(same_float_or_nan(actual.rms, expected.rms), "{context}");
    }

    #[test]
    fn test_reference_fixtures() {
        let close = inputs::test_input();
        assert_eq!(close.len(), 252);
        assert_eq!(inputs::test_high().len(), 252);
        assert_eq!(inputs::test_low().len(), 252);
        assert_eq!(inputs::test_open().len(), 252);

        let cases: &[(&str, f64, f64, fn() -> Vec<f64>)] = &[
            ("l40_g0_8", 40.0, 0.8, fixtures::expected_l40_g0_8),
            ("l30_g0_5", 30.0, 0.5, fixtures::expected_l30_g0_5),
            ("l30_g0_8", 30.0, 0.8, fixtures::expected_l30_g0_8),
            ("l60_g0_2", 60.0, 0.2, fixtures::expected_l60_g0_2),
            ("l20_g0_8", 20.0, 0.8, fixtures::expected_l20_g0_8),
            ("l1_g0", 1.0, 0.0, fixtures::expected_l1_g0),
            ("l2_g0_2", 2.0, 0.2, fixtures::expected_l2_g0_2),
            ("l5_g0_5", 5.0, 0.5, fixtures::expected_l5_g0_5),
            ("l10_g0_8", 10.0, 0.8, fixtures::expected_l10_g0_8),
            ("l20_g0", 20.0, 0.0, fixtures::expected_l20_g0),
            ("l20_g0_2", 20.0, 0.2, fixtures::expected_l20_g0_2),
            ("l20_g0_5", 20.0, 0.5, fixtures::expected_l20_g0_5),
            ("l20_g0_95", 20.0, 0.95, fixtures::expected_l20_g0_95),
            ("l20_g0_99", 20.0, 0.99, fixtures::expected_l20_g0_99),
            ("l20_5_g0_8", 20.5, 0.8, fixtures::expected_l20_5_g0_8),
            ("l252_g0_8", 252.0, 0.8, fixtures::expected_l252_g0_8),
        ];

        for (label, length, gamma, expected_fn) in cases {
            let expected = expected_fn();
            assert_eq!(expected.len(), 252);

            let mut indicator = LaguerreOscillator::new(&LaguerreOscillatorParams {
                length: *length,
                gamma: *gamma,
                ..default_params()
            })
            .unwrap();
            assert_eq!(indicator.warmup_bars(), 99);
            assert!(!indicator.is_primed());
            assert!(indicator.value().is_nan());
            assert!(indicator.rms().is_nan());

            for (bar_index, &price) in close.iter().enumerate() {
                let actual = indicator.update(price);
                assert_eq!(indicator.samples_seen(), bar_index + 1);
                if bar_index < 3 {
                    assert_eq!(indicator.l0(), price);
                }
                if bar_index < 99 {
                    assert!(!indicator.is_primed(), "{label} bar {bar_index}");
                    assert!(actual.is_nan(), "{label} bar {bar_index}");
                    assert!(indicator.rms().is_nan(), "{label} bar {bar_index}");
                } else {
                    assert!(indicator.is_primed(), "{label} bar {bar_index}");
                    assert!(actual.is_finite(), "{label} bar {bar_index}");
                    assert!(indicator.rms().is_finite(), "{label} bar {bar_index}");
                }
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

        let mut default_indicator = LaguerreOscillator::new_default().unwrap();
        let expected_default = fixtures::expected_l30_g0_5();
        for (bar_index, &price) in close.iter().enumerate() {
            assert_close_or_nan(
                default_indicator.update(price),
                expected_default[bar_index],
                FIXTURE_TOLERANCE,
                &format!("default[{bar_index}]"),
            );
        }
    }

    #[test]
    fn test_mnemonics_metadata_and_descriptor() {
        assert_eq!(format_number(-0.0), "0");
        assert_eq!(mnemonic(&default_params()), "lgosc(30, 0.5)");
        assert_eq!(
            mnemonic(&LaguerreOscillatorParams {
                length: 30.0,
                gamma: 0.5,
                bar_component: Some(DEFAULT_BAR_COMPONENT),
                quote_component: Some(DEFAULT_QUOTE_COMPONENT),
                trade_component: Some(DEFAULT_TRADE_COMPONENT),
            }),
            "lgosc(30, 0.5)"
        );
        assert_eq!(
            mnemonic(&LaguerreOscillatorParams {
                length: 20.5,
                gamma: 0.0,
                ..default_params()
            }),
            "lgosc(20.5, 0)"
        );
        assert_eq!(
            mnemonic(&LaguerreOscillatorParams {
                bar_component: Some(BarComponent::Open),
                ..default_params()
            }),
            "lgosc(30, 0.5, o)"
        );
        assert_eq!(
            mnemonic(&LaguerreOscillatorParams {
                quote_component: Some(QuoteComponent::Bid),
                ..default_params()
            }),
            "lgosc(30, 0.5, b)"
        );
        assert_eq!(
            mnemonic(&LaguerreOscillatorParams {
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "lgosc(30, 0.5, v)"
        );
        assert_eq!(
            mnemonic(&LaguerreOscillatorParams {
                length: 40.0,
                gamma: 0.8,
                bar_component: Some(BarComponent::Median),
                quote_component: Some(QuoteComponent::Bid),
                ..default_params()
            }),
            "lgosc(40, 0.8, hl/2, b)"
        );
        assert_eq!(
            mnemonic(&LaguerreOscillatorParams {
                length: 40.0,
                gamma: 0.8,
                bar_component: Some(BarComponent::Typical),
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "lgosc(40, 0.8, hlc/3, v)"
        );
        assert_eq!(
            mnemonic(&LaguerreOscillatorParams {
                length: 40.0,
                gamma: 0.8,
                quote_component: Some(QuoteComponent::Ask),
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "lgosc(40, 0.8, a, v)"
        );
        assert_eq!(
            mnemonic(&LaguerreOscillatorParams {
                length: 40.0,
                gamma: 0.8,
                bar_component: Some(BarComponent::Average),
                quote_component: Some(QuoteComponent::Ask),
                trade_component: Some(TradeComponent::Volume),
            }),
            "lgosc(40, 0.8, ohlc/4, a, v)"
        );

        let indicator = LaguerreOscillator::new_default().unwrap();
        assert_eq!(indicator.length(), 30.0);
        assert_eq!(indicator.gamma(), 0.5);
        let meta = indicator.metadata();
        assert_eq!(meta.identifier, Identifier::LaguerreOscillator);
        assert_eq!(meta.mnemonic, "lgosc(30, 0.5)");
        assert_eq!(meta.description, "Laguerre Oscillator lgosc(30, 0.5)");
        assert_eq!(meta.outputs.len(), 1);
        assert_eq!(meta.outputs[0].kind, LaguerreOscillatorOutput::Value as i32);
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);
        assert_eq!(meta.outputs[0].mnemonic, "lgosc(30, 0.5)");
        assert_eq!(
            meta.outputs[0].description,
            "Laguerre Oscillator lgosc(30, 0.5)"
        );
        assert_eq!(LaguerreOscillatorOutput::Value.to_string(), "value");

        let descriptor = descriptor_of(Identifier::LaguerreOscillator).unwrap();
        assert_eq!(descriptor.family, "John Ehlers");
        assert_eq!(descriptor.adaptivity, Adaptivity::Static);
        assert_eq!(descriptor.input_requirement, InputRequirement::ScalarInput);
        assert_eq!(descriptor.volume_usage, VolumeUsage::NoVolume);
        assert_eq!(descriptor.outputs.len(), 1);
        assert_eq!(descriptor.outputs[0].role, Role::Oscillator);
        assert_eq!(descriptor.outputs[0].pane, Pane::Own);
        assert_eq!(descriptor.outputs[0].shape, Shape::Scalar);
    }

    #[test]
    fn test_entity_routing() {
        let open = inputs::test_open();
        let high = inputs::test_high();
        let low = inputs::test_low();
        let close = inputs::test_input();

        let mut via_bar = LaguerreOscillator::new(&LaguerreOscillatorParams {
            bar_component: Some(BarComponent::Open),
            ..default_params()
        })
        .unwrap();
        let mut via_scalar = LaguerreOscillator::new_default().unwrap();
        let mut via_quote = LaguerreOscillator::new_default().unwrap();
        let mut via_trade = LaguerreOscillator::new_default().unwrap();

        for bar_index in 0..140 {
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

            assert_close_or_nan(bar_out, scalar_out, EXACT_TOLERANCE, "bar vs scalar");
            assert_close_or_nan(quote_out, scalar_out, EXACT_TOLERANCE, "quote vs scalar");
            assert_close_or_nan(trade_out, scalar_out, EXACT_TOLERANCE, "trade vs scalar");
        }
    }

    #[test]
    fn test_invariants_zero_rms_nan_overflow_reset_and_validation() {
        let close = inputs::test_input();

        let mut zero_gamma = LaguerreOscillator::new(&LaguerreOscillatorParams {
            length: 20.0,
            gamma: 0.0,
            ..default_params()
        })
        .unwrap();
        let mut prior_l0 = 0.0;
        for &price in close.iter().take(30) {
            zero_gamma.update(price);
            assert_close_or_nan(zero_gamma.l1(), prior_l0, EXACT_TOLERANCE, "zero_gamma.l1");
            assert_close_or_nan(
                zero_gamma.signal(),
                zero_gamma.l0() - prior_l0,
                EXACT_TOLERANCE,
                "zero_gamma.signal",
            );
            prior_l0 = zero_gamma.l0();
        }

        let mut zero_stream = LaguerreOscillator::new_default().unwrap();
        for step in 0..105 {
            let zero_out = zero_stream.update(0.0);
            if step < 99 {
                assert!(zero_out.is_nan());
            } else {
                assert_eq!(zero_out, 0.0);
                assert_eq!(zero_stream.rms(), 0.0);
            }
        }

        let mut retained_rms = LaguerreOscillator::new(&LaguerreOscillatorParams {
            length: 10.0,
            gamma: 0.0,
            ..default_params()
        })
        .unwrap();
        for _ in 0..100 {
            retained_rms.update(50.0);
        }
        let prior_nonzero_rms = retained_rms.rms();
        assert_close_or_nan(prior_nonzero_rms, 5.0, EXACT_TOLERANCE, "retained_rms initial");
        for _ in 0..25 {
            retained_rms.update(50.0);
        }
        assert_eq!(retained_rms.rms(), prior_nonzero_rms);
        assert_eq!(retained_rms.value(), 0.0);

        let mut base_ind = LaguerreOscillator::new_default().unwrap();
        let mut scaled_ind = LaguerreOscillator::new_default().unwrap();
        let mut negated_ind = LaguerreOscillator::new_default().unwrap();
        for &price in &close {
            let base_out = base_ind.update(price);
            let scaled_out = scaled_ind.update(8.0 * price);
            let negated_out = negated_ind.update(-price);
            assert_close_or_nan(scaled_out, base_out, 1e-12, "scale");
            assert_close_or_nan(negated_out, -base_out, EXACT_TOLERANCE, "negated");
        }

        let mut subject = LaguerreOscillator::new_default().unwrap();
        let mut clean = LaguerreOscillator::new_default().unwrap();
        for (bar_index, &price) in close.iter().take(120).enumerate() {
            if matches!(bar_index, 0 | 2 | 50 | 99 | 105) {
                let before_state = subject.state();
                let nan_out = subject.update(f64::NAN);
                assert!(nan_out.is_nan());
                assert_states_equal(&subject.state(), &before_state, "NaN skip");
            }
            assert_close_or_nan(
                subject.update(price),
                clean.update(price),
                EXACT_TOLERANCE,
                "NaN skip replay",
            );
        }

        let snapshot = subject.state();
        assert!(subject.try_update(f64::INFINITY).is_err());
        assert_states_equal(&subject.state(), &snapshot, "+inf rollback");
        assert!(subject.try_update(f64::NEG_INFINITY).is_err());
        assert_states_equal(&subject.state(), &snapshot, "-inf rollback");

        let mut square_overflow = LaguerreOscillator::new_default().unwrap();
        let square_before = square_overflow.state();
        assert!(square_overflow.try_update(1e200).is_err());
        assert_states_equal(&square_overflow.state(), &square_before, "square overflow rollback");

        subject.reset();
        let mut fresh = LaguerreOscillator::new_default().unwrap();
        assert_states_equal(&subject.state(), &fresh.state(), "reset state");
        assert!(!subject.is_primed());
        assert!(subject.value().is_nan());
        for &price in close.iter().take(110) {
            assert_close_or_nan(
                subject.update(price),
                fresh.update(price),
                EXACT_TOLERANCE,
                "reset replay",
            );
        }

        for bad_params in [
            LaguerreOscillatorParams { length: 0.0, ..default_params() },
            LaguerreOscillatorParams { length: 0.999999, ..default_params() },
            LaguerreOscillatorParams { length: -10.0, ..default_params() },
            LaguerreOscillatorParams { length: f64::NAN, ..default_params() },
            LaguerreOscillatorParams { length: f64::INFINITY, ..default_params() },
            LaguerreOscillatorParams { gamma: -0.001, ..default_params() },
            LaguerreOscillatorParams { gamma: 1.0, ..default_params() },
            LaguerreOscillatorParams { gamma: 1.5, ..default_params() },
            LaguerreOscillatorParams { gamma: f64::NAN, ..default_params() },
            LaguerreOscillatorParams { gamma: f64::NEG_INFINITY, ..default_params() },
        ] {
            assert!(LaguerreOscillator::new(&bad_params).is_err());
        }
    }
}
