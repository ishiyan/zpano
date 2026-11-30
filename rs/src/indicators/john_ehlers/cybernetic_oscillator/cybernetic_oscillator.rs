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

const MIN_PERIOD: f64 = 1.0;
const STARTUP_BARS: usize = 3;
const RMS_LENGTH: usize = 100;
const WARMUP_BARS: usize = 99;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum CyberneticOscillatorOutput {
    Value = 1,
}

pub type OutputKind = CyberneticOscillatorOutput;

impl CyberneticOscillatorOutput {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Value => "value",
        }
    }
}

impl std::fmt::Display for CyberneticOscillatorOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct CyberneticOscillatorParams {
    pub highpass_length: f64,
    pub lowpass_length: f64,
    pub bar_component: Option<BarComponent>,
    pub quote_component: Option<QuoteComponent>,
    pub trade_component: Option<TradeComponent>,
}

pub type Params = CyberneticOscillatorParams;

impl Default for CyberneticOscillatorParams {
    fn default() -> Self {
        Self {
            highpass_length: 30.0,
            lowpass_length: 20.0,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

pub fn default_params() -> CyberneticOscillatorParams {
    CyberneticOscillatorParams::default()
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct CyberneticOscillatorState {
    pub accepted_samples: usize,
    pub price_1: f64,
    pub price_2: f64,
    pub hp_1: f64,
    pub hp_2: f64,
    pub lp_1: f64,
    pub lp_2: f64,
    pub rms_count: usize,
    pub rms_next: usize,
    pub squares: [f64; RMS_LENGTH],
    pub rms_state: f64,
    pub output_state: f64,
    pub highpass: f64,
    pub smoothed: f64,
    pub rms: f64,
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ResolvedCyberneticOscillatorParams {
    pub highpass_length: f64,
    pub lowpass_length: f64,
}

fn format_number(number: f64) -> String {
    let normalized = if number == 0.0 { 0.0 } else { number };
    format!("{normalized}")
}

fn filter_coefficients(period: f64, is_highpass: bool) -> Option<(f64, f64, f64)> {
    let angle = 2.0_f64.sqrt() * PI / period;
    let attenuation = (-angle).exp();
    let coeff2 = 2.0 * attenuation * angle.cos();
    let coeff3 = -attenuation * attenuation;
    let coeff1 = if is_highpass {
        (1.0 + coeff2 - coeff3) / 4.0
    } else {
        1.0 - coeff2 - coeff3
    };
    if !coeff1.is_finite() || !coeff2.is_finite() || !coeff3.is_finite() {
        return None;
    }
    Some((coeff1, coeff2, coeff3))
}

pub fn mnemonic(params: &CyberneticOscillatorParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    let highpass_text = format_number(params.highpass_length);
    let lowpass_text = format_number(params.lowpass_length);
    format!("cyosc({highpass_text}, {lowpass_text}{suffix})")
}

pub struct CyberneticOscillator {
    line: LineIndicator,
    metadata: Metadata,
    parameters: ResolvedCyberneticOscillatorParams,
    hp_coeff1: f64,
    hp_coeff2: f64,
    hp_coeff3: f64,
    lp_coeff1: f64,
    lp_coeff2: f64,
    lp_coeff3: f64,
    samples_seen: usize,
    price_1: f64,
    price_2: f64,
    hp_1: f64,
    hp_2: f64,
    lp_1: f64,
    lp_2: f64,
    squares: [f64; RMS_LENGTH],
    rms_count: usize,
    rms_next: usize,
    rms_state: f64,
    output_state: f64,
    highpass: f64,
    smoothed: f64,
    rms: f64,
    current_value: f64,
}

impl CyberneticOscillator {
    pub fn new(params: &CyberneticOscillatorParams) -> Result<Self, String> {
        if !params.highpass_length.is_finite() || params.highpass_length < MIN_PERIOD {
            return Err(
                "invalid cybernetic oscillator parameters: highpassLength must be a finite real >= 1"
                    .to_string(),
            );
        }
        if !params.lowpass_length.is_finite() || params.lowpass_length < MIN_PERIOD {
            return Err(
                "invalid cybernetic oscillator parameters: lowpassLength must be a finite real >= 1"
                    .to_string(),
            );
        }

        let (hp_coeff1, hp_coeff2, hp_coeff3) =
            filter_coefficients(params.highpass_length, true).ok_or_else(|| {
                "invalid cybernetic oscillator parameters: highpassLength must yield finite filter coefficients"
                    .to_string()
            })?;
        let (lp_coeff1, lp_coeff2, lp_coeff3) =
            filter_coefficients(params.lowpass_length, false).ok_or_else(|| {
                "invalid cybernetic oscillator parameters: lowpassLength must yield finite filter coefficients"
                    .to_string()
            })?;

        let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);

        let bar_func = bar_component_value(bar_comp);
        let quote_func = quote_component_value(quote_comp);
        let trade_func = trade_component_value(trade_comp);

        let mnemonic_text = mnemonic(params);
        let description_text = format!("Cybernetic Oscillator {mnemonic_text}");
        let metadata = build_metadata(
            Identifier::CyberneticOscillator,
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
            parameters: ResolvedCyberneticOscillatorParams {
                highpass_length: params.highpass_length,
                lowpass_length: params.lowpass_length,
            },
            hp_coeff1,
            hp_coeff2,
            hp_coeff3,
            lp_coeff1,
            lp_coeff2,
            lp_coeff3,
            samples_seen: 0,
            price_1: 0.0,
            price_2: 0.0,
            hp_1: 0.0,
            hp_2: 0.0,
            lp_1: 0.0,
            lp_2: 0.0,
            squares: [0.0; RMS_LENGTH],
            rms_count: 0,
            rms_next: 0,
            rms_state: 0.0,
            output_state: 0.0,
            highpass: 0.0,
            smoothed: 0.0,
            rms: f64::NAN,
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
        self.hp_1 = 0.0;
        self.hp_2 = 0.0;
        self.lp_1 = 0.0;
        self.lp_2 = 0.0;
        self.squares = [0.0; RMS_LENGTH];
        self.rms_count = 0;
        self.rms_next = 0;
        self.rms_state = 0.0;
        self.output_state = 0.0;
        self.highpass = 0.0;
        self.smoothed = 0.0;
        self.rms = f64::NAN;
        self.current_value = f64::NAN;
    }

    pub fn parameters(&self) -> ResolvedCyberneticOscillatorParams {
        self.parameters
    }

    pub fn highpass_length(&self) -> f64 {
        self.parameters.highpass_length
    }

    pub fn lowpass_length(&self) -> f64 {
        self.parameters.lowpass_length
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

    pub fn highpass(&self) -> f64 {
        self.highpass
    }

    pub fn smoothed(&self) -> f64 {
        self.smoothed
    }

    pub fn rms(&self) -> f64 {
        self.rms
    }

    pub fn state(&self) -> CyberneticOscillatorState {
        CyberneticOscillatorState {
            accepted_samples: self.samples_seen,
            price_1: self.price_1,
            price_2: self.price_2,
            hp_1: self.hp_1,
            hp_2: self.hp_2,
            lp_1: self.lp_1,
            lp_2: self.lp_2,
            rms_count: self.rms_count,
            rms_next: self.rms_next,
            squares: self.squares,
            rms_state: self.rms_state,
            output_state: self.output_state,
            highpass: self.highpass,
            smoothed: self.smoothed,
            rms: self.rms,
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

        let highpass_output = if self.samples_seen < STARTUP_BARS {
            0.0
        } else {
            let second_difference = sample - 2.0 * self.price_1 + self.price_2;
            if !second_difference.is_finite() {
                return Err("highpass price difference must be finite".to_string());
            }
            let output = self.hp_coeff1 * second_difference
                + self.hp_coeff2 * self.hp_1
                + self.hp_coeff3 * self.hp_2;
            if !output.is_finite() {
                return Err("highpass output must be finite".to_string());
            }
            output
        };

        let lowpass_output = if self.samples_seen < STARTUP_BARS {
            highpass_output
        } else {
            let highpass_sum = highpass_output + self.hp_1;
            if !highpass_sum.is_finite() {
                return Err("SuperSmoother input sum must be finite".to_string());
            }
            let output = self.lp_coeff1 * highpass_sum / 2.0
                + self.lp_coeff2 * self.lp_1
                + self.lp_coeff3 * self.lp_2;
            if !output.is_finite() {
                return Err("SuperSmoother output must be finite".to_string());
            }
            output
        };

        let square = lowpass_output * lowpass_output;
        if !square.is_finite() {
            return Err("squared SuperSmoother output must be finite".to_string());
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
                next_output_state = lowpass_output / next_rms_state;
                if !next_output_state.is_finite() {
                    return Err(
                        "normalized Cybernetic Oscillator output must be finite".to_string(),
                    );
                }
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
        self.hp_2 = self.hp_1;
        self.hp_1 = highpass_output;
        self.lp_2 = self.lp_1;
        self.lp_1 = lowpass_output;
        self.samples_seen += 1;
        self.highpass = highpass_output;
        self.smoothed = lowpass_output;
        self.rms = rms_output;
        self.current_value = published;

        Ok(published)
    }

    pub fn update(&mut self, sample: f64) -> f64 {
        self.try_update(sample)
            .unwrap_or_else(|reason| panic!("CyberneticOscillator::update failed: {reason}"))
    }
}

impl Indicator for CyberneticOscillator {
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
    use crate::indicators::john_ehlers::cybernetic_oscillator::testdata as fixtures;
    use crate::indicators::john_ehlers::cybernetic_oscillator::testdata::testdata as inputs;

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
        actual: &CyberneticOscillatorState,
        expected: &CyberneticOscillatorState,
        context: &str,
    ) {
        assert_eq!(actual.accepted_samples, expected.accepted_samples, "{context}");
        assert!(same_float_or_nan(actual.price_1, expected.price_1), "{context}");
        assert!(same_float_or_nan(actual.price_2, expected.price_2), "{context}");
        assert!(same_float_or_nan(actual.hp_1, expected.hp_1), "{context}");
        assert!(same_float_or_nan(actual.hp_2, expected.hp_2), "{context}");
        assert!(same_float_or_nan(actual.lp_1, expected.lp_1), "{context}");
        assert!(same_float_or_nan(actual.lp_2, expected.lp_2), "{context}");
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
        assert!(same_float_or_nan(actual.highpass, expected.highpass), "{context}");
        assert!(same_float_or_nan(actual.smoothed, expected.smoothed), "{context}");
        assert!(same_float_or_nan(actual.rms, expected.rms), "{context}");
    }

    #[test]
    fn test_reference_fixtures() {
        let close = inputs::test_input();
        assert_eq!(close.len(), 252);

        let cases: &[(&str, f64, f64, fn() -> Vec<f64>)] = &[
            ("hp30_lp20", 30.0, 20.0, fixtures::expected_hp30_lp20),
            ("hp250_lp20", 250.0, 20.0, fixtures::expected_hp250_lp20),
            ("hp55_lp20", 55.0, 20.0, fixtures::expected_hp55_lp20),
            ("hp156_lp20", 156.0, 20.0, fixtures::expected_hp156_lp20),
            ("hp1_lp1", 1.0, 1.0, fixtures::expected_hp1_lp1),
            ("hp3_lp2", 3.0, 2.0, fixtures::expected_hp3_lp2),
            ("hp12_lp8", 12.0, 8.0, fixtures::expected_hp12_lp8),
            ("hp15_lp10", 15.0, 10.0, fixtures::expected_hp15_lp10),
            ("hp20_lp14", 20.0, 14.0, fixtures::expected_hp20_lp14),
            ("hp28_lp20", 28.0, 20.0, fixtures::expected_hp28_lp20),
            ("hp30.5_lp20", 30.5, 20.0, fixtures::expected_hp30_5_lp20),
            ("hp30_lp20.5", 30.0, 20.5, fixtures::expected_hp30_lp20_5),
            ("hp60_lp40", 60.0, 40.0, fixtures::expected_hp60_lp40),
            ("hp150_lp100", 150.0, 100.0, fixtures::expected_hp150_lp100),
            ("hp252_lp180", 252.0, 180.0, fixtures::expected_hp252_lp180),
            ("hp500_lp20", 500.0, 20.0, fixtures::expected_hp500_lp20),
        ];

        for (label, highpass_length, lowpass_length, expected_fn) in cases {
            let expected = expected_fn();
            assert_eq!(expected.len(), 252);

            let mut indicator = CyberneticOscillator::new(&CyberneticOscillatorParams {
                highpass_length: *highpass_length,
                lowpass_length: *lowpass_length,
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
                    assert_eq!(indicator.highpass(), 0.0);
                    assert_eq!(indicator.smoothed(), 0.0);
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
    }

    #[test]
    fn test_mnemonics_metadata_and_descriptor() {
        assert_eq!(format_number(-0.0), "0");
        assert_eq!(mnemonic(&default_params()), "cyosc(30, 20)");
        assert_eq!(
            mnemonic(&CyberneticOscillatorParams {
                highpass_length: 30.0,
                lowpass_length: 20.0,
                bar_component: Some(DEFAULT_BAR_COMPONENT),
                quote_component: Some(DEFAULT_QUOTE_COMPONENT),
                trade_component: Some(DEFAULT_TRADE_COMPONENT),
            }),
            "cyosc(30, 20)"
        );
        assert_eq!(
            mnemonic(&CyberneticOscillatorParams {
                highpass_length: 30.5,
                lowpass_length: 20.5,
                ..default_params()
            }),
            "cyosc(30.5, 20.5)"
        );
        assert_eq!(
            mnemonic(&CyberneticOscillatorParams {
                bar_component: Some(BarComponent::Open),
                ..default_params()
            }),
            "cyosc(30, 20, o)"
        );
        assert_eq!(
            mnemonic(&CyberneticOscillatorParams {
                quote_component: Some(QuoteComponent::Bid),
                ..default_params()
            }),
            "cyosc(30, 20, b)"
        );
        assert_eq!(
            mnemonic(&CyberneticOscillatorParams {
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "cyosc(30, 20, v)"
        );
        assert_eq!(
            mnemonic(&CyberneticOscillatorParams {
                highpass_length: 55.0,
                lowpass_length: 20.0,
                bar_component: Some(BarComponent::Median),
                quote_component: Some(QuoteComponent::Bid),
                ..default_params()
            }),
            "cyosc(55, 20, hl/2, b)"
        );
        assert_eq!(
            mnemonic(&CyberneticOscillatorParams {
                highpass_length: 55.0,
                lowpass_length: 20.0,
                bar_component: Some(BarComponent::Typical),
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "cyosc(55, 20, hlc/3, v)"
        );
        assert_eq!(
            mnemonic(&CyberneticOscillatorParams {
                highpass_length: 55.0,
                lowpass_length: 20.0,
                quote_component: Some(QuoteComponent::Ask),
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "cyosc(55, 20, a, v)"
        );
        assert_eq!(
            mnemonic(&CyberneticOscillatorParams {
                highpass_length: 55.0,
                lowpass_length: 20.0,
                bar_component: Some(BarComponent::Average),
                quote_component: Some(QuoteComponent::Ask),
                trade_component: Some(TradeComponent::Volume),
            }),
            "cyosc(55, 20, ohlc/4, a, v)"
        );

        let indicator = CyberneticOscillator::new_default().unwrap();
        assert_eq!(indicator.highpass_length(), 30.0);
        assert_eq!(indicator.lowpass_length(), 20.0);
        assert_eq!(indicator.mnemonic_str(), "cyosc(30, 20)");
        let meta = indicator.metadata();
        assert_eq!(meta.identifier, Identifier::CyberneticOscillator);
        assert_eq!(meta.mnemonic, "cyosc(30, 20)");
        assert_eq!(meta.description, "Cybernetic Oscillator cyosc(30, 20)");
        assert_eq!(meta.outputs.len(), 1);
        assert_eq!(meta.outputs[0].kind, CyberneticOscillatorOutput::Value as i32);
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);
        assert_eq!(meta.outputs[0].mnemonic, "cyosc(30, 20)");
        assert_eq!(meta.outputs[0].description, "Cybernetic Oscillator cyosc(30, 20)");
        assert_eq!(CyberneticOscillatorOutput::Value.to_string(), "value");

        let descriptor = descriptor_of(Identifier::CyberneticOscillator).unwrap();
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

        let mut via_bar = CyberneticOscillator::new(&CyberneticOscillatorParams {
            bar_component: Some(BarComponent::Open),
            ..default_params()
        })
        .unwrap();
        let mut via_scalar = CyberneticOscillator::new_default().unwrap();
        let mut via_quote = CyberneticOscillator::new_default().unwrap();
        let mut via_trade = CyberneticOscillator::new_default().unwrap();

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
    fn test_invariants_symmetries_nan_overflow_reset_and_validation() {
        let close = inputs::test_input();

        let mut flat_ind = CyberneticOscillator::new_default().unwrap();
        for step in 0..120 {
            let flat_out = flat_ind.update(100.0);
            if step < 99 {
                assert!(flat_out.is_nan());
            } else {
                assert_eq!(flat_out, 0.0);
                assert_eq!(flat_ind.rms(), 0.0);
            }
        }

        let mut base_ind = CyberneticOscillator::new_default().unwrap();
        let mut shifted_ind = CyberneticOscillator::new_default().unwrap();
        let mut scaled_ind = CyberneticOscillator::new_default().unwrap();
        let mut negated_ind = CyberneticOscillator::new_default().unwrap();
        for &price in &close {
            let base_out = base_ind.update(price);
            let shifted_out = shifted_ind.update(price + 128.0);
            let scaled_out = scaled_ind.update(8.0 * price);
            let negated_out = negated_ind.update(-price);
            assert_close_or_nan(shifted_out, base_out, 1e-10, "shift");
            assert_close_or_nan(scaled_out, base_out, 1e-11, "scale");
            assert_close_or_nan(negated_out, -base_out, EXACT_TOLERANCE, "negated");
        }

        let mut subject = CyberneticOscillator::new_default().unwrap();
        let mut clean = CyberneticOscillator::new_default().unwrap();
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

        let mut hp_overflow = CyberneticOscillator::new_default().unwrap();
        hp_overflow.update(0.0);
        hp_overflow.update(0.0);
        hp_overflow.update(-1e308);
        let hp_before = hp_overflow.state();
        assert!(hp_overflow.try_update(1e308).is_err());
        assert_states_equal(&hp_overflow.state(), &hp_before, "hp overflow rollback");

        let mut square_overflow = CyberneticOscillator::new_default().unwrap();
        square_overflow.update(0.0);
        square_overflow.update(0.0);
        square_overflow.update(0.0);
        let square_before = square_overflow.state();
        assert!(square_overflow.try_update(1e200).is_err());
        assert_states_equal(&square_overflow.state(), &square_before, "square overflow rollback");

        subject.reset();
        let mut fresh = CyberneticOscillator::new_default().unwrap();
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
            CyberneticOscillatorParams { highpass_length: 0.0, ..default_params() },
            CyberneticOscillatorParams { highpass_length: 0.999999, ..default_params() },
            CyberneticOscillatorParams { highpass_length: -10.0, ..default_params() },
            CyberneticOscillatorParams { highpass_length: f64::NAN, ..default_params() },
            CyberneticOscillatorParams { highpass_length: f64::INFINITY, ..default_params() },
            CyberneticOscillatorParams { lowpass_length: 0.0, ..default_params() },
            CyberneticOscillatorParams { lowpass_length: 0.5, ..default_params() },
            CyberneticOscillatorParams { lowpass_length: f64::NAN, ..default_params() },
            CyberneticOscillatorParams { lowpass_length: f64::NEG_INFINITY, ..default_params() },
        ] {
            assert!(CyberneticOscillator::new(&bad_params).is_err());
        }
    }
}
