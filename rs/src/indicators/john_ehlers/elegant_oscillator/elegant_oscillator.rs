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

const MIN_BAND_EDGE: f64 = 1.0;
const DERIVATIVE_LAG: usize = 2;
const RMS_LENGTH: usize = 50;
const WARMUP_BARS: usize = 51;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum ElegantOscillatorOutput {
    Value = 1,
}

pub type OutputKind = ElegantOscillatorOutput;

impl ElegantOscillatorOutput {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Value => "value",
        }
    }
}

impl std::fmt::Display for ElegantOscillatorOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ElegantOscillatorParams {
    pub band_edge: f64,
    pub bar_component: Option<BarComponent>,
    pub quote_component: Option<QuoteComponent>,
    pub trade_component: Option<TradeComponent>,
}

pub type Params = ElegantOscillatorParams;

impl Default for ElegantOscillatorParams {
    fn default() -> Self {
        Self {
            band_edge: 20.0,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

pub fn default_params() -> ElegantOscillatorParams {
    ElegantOscillatorParams::default()
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ElegantOscillatorState {
    pub accepted_samples: usize,
    pub price_1: f64,
    pub price_2: f64,
    pub rms_count: usize,
    pub rms_next: usize,
    pub squares: [f64; RMS_LENGTH],
    pub ifish_1: f64,
    pub ss_1: f64,
    pub ss_2: f64,
    pub derivative: f64,
    pub rms: f64,
    pub normalized_derivative: f64,
    pub inverse_fisher: f64,
    pub super_smoother: f64,
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ResolvedElegantOscillatorParams {
    pub band_edge: f64,
}

fn format_number(number: f64) -> String {
    let normalized = if number == 0.0 { 0.0 } else { number };
    format!("{normalized}")
}

pub fn mnemonic(params: &ElegantOscillatorParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    let band_edge_text = format_number(params.band_edge);
    format!("elosc({band_edge_text}{suffix})")
}

pub struct ElegantOscillator {
    line: LineIndicator,
    metadata: Metadata,
    parameters: ResolvedElegantOscillatorParams,
    c1: f64,
    c2: f64,
    c3: f64,
    samples_seen: usize,
    price_1: f64,
    price_2: f64,
    squares: [f64; RMS_LENGTH],
    rms_count: usize,
    rms_next: usize,
    ifish_1: f64,
    ss_1: f64,
    ss_2: f64,
    derivative: f64,
    rms: f64,
    normalized_derivative: f64,
    inverse_fisher: f64,
    super_smoother: f64,
    current_value: f64,
}

impl ElegantOscillator {
    pub fn new(params: &ElegantOscillatorParams) -> Result<Self, String> {
        if !params.band_edge.is_finite() || params.band_edge < MIN_BAND_EDGE {
            return Err(
                "invalid elegant oscillator parameters: bandEdge must be a finite real >= 1"
                    .to_string(),
            );
        }

        let angle = 2.0_f64.sqrt() * PI / params.band_edge;
        let a1 = (-angle).exp();
        let c2 = 2.0 * a1 * angle.cos();
        let c3 = -a1 * a1;
        let c1 = 1.0 - c2 - c3;
        if !c1.is_finite() || !c2.is_finite() || !c3.is_finite() {
            return Err(
                "invalid elegant oscillator parameters: bandEdge must yield finite smoother coefficients"
                    .to_string(),
            );
        }

        let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);

        let bar_func = bar_component_value(bar_comp);
        let quote_func = quote_component_value(quote_comp);
        let trade_func = trade_component_value(trade_comp);

        let mnemonic_text = mnemonic(params);
        let description_text = format!("Elegant Oscillator {mnemonic_text}");
        let metadata = build_metadata(
            Identifier::ElegantOscillator,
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
            parameters: ResolvedElegantOscillatorParams {
                band_edge: params.band_edge,
            },
            c1,
            c2,
            c3,
            samples_seen: 0,
            price_1: 0.0,
            price_2: 0.0,
            squares: [0.0; RMS_LENGTH],
            rms_count: 0,
            rms_next: 0,
            ifish_1: 0.0,
            ss_1: 0.0,
            ss_2: 0.0,
            derivative: f64::NAN,
            rms: f64::NAN,
            normalized_derivative: 0.0,
            inverse_fisher: 0.0,
            super_smoother: 0.0,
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
        self.squares = [0.0; RMS_LENGTH];
        self.rms_count = 0;
        self.rms_next = 0;
        self.ifish_1 = 0.0;
        self.ss_1 = 0.0;
        self.ss_2 = 0.0;
        self.derivative = f64::NAN;
        self.rms = f64::NAN;
        self.normalized_derivative = 0.0;
        self.inverse_fisher = 0.0;
        self.super_smoother = 0.0;
        self.current_value = f64::NAN;
    }

    pub fn parameters(&self) -> ResolvedElegantOscillatorParams {
        self.parameters
    }

    pub fn band_edge(&self) -> f64 {
        self.parameters.band_edge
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

    pub fn state(&self) -> ElegantOscillatorState {
        ElegantOscillatorState {
            accepted_samples: self.samples_seen,
            price_1: self.price_1,
            price_2: self.price_2,
            rms_count: self.rms_count,
            rms_next: self.rms_next,
            squares: self.squares,
            ifish_1: self.ifish_1,
            ss_1: self.ss_1,
            ss_2: self.ss_2,
            derivative: self.derivative,
            rms: self.rms,
            normalized_derivative: self.normalized_derivative,
            inverse_fisher: self.inverse_fisher,
            super_smoother: self.super_smoother,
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

        let mut derivative = f64::NAN;
        let mut rms = f64::NAN;
        let mut normalized_derivative = 0.0;
        let mut inverse_fisher = 0.0;
        let has_derivative = self.samples_seen >= DERIVATIVE_LAG;
        let mut square = 0.0;
        let write_index = self.rms_next;
        let mut updated_rms_count = self.rms_count;
        let mut updated_rms_next = self.rms_next;

        if has_derivative {
            derivative = sample - self.price_2;
            if !derivative.is_finite() {
                return Err("two-bar price difference must be finite".to_string());
            }
            square = derivative * derivative;
            if !square.is_finite() {
                return Err("squared price difference must be finite".to_string());
            }

            updated_rms_count = if self.rms_count >= RMS_LENGTH {
                RMS_LENGTH
            } else {
                self.rms_count + 1
            };
            updated_rms_next = (write_index + 1) % RMS_LENGTH;

            if updated_rms_count == RMS_LENGTH {
                let mut sum_squares = 0.0 + square;
                for lag in 1..RMS_LENGTH {
                    let ring_index = (write_index + RMS_LENGTH - lag) % RMS_LENGTH;
                    sum_squares = sum_squares + self.squares[ring_index];
                }
                if !sum_squares.is_finite() {
                    return Err("RMS squared sum must be finite".to_string());
                }

                rms = if sum_squares != 0.0 {
                    (sum_squares / (RMS_LENGTH as f64)).sqrt()
                } else {
                    0.0
                };

                if rms != 0.0 {
                    normalized_derivative = derivative / rms;
                    if !normalized_derivative.is_finite() {
                        return Err("normalized derivative must be finite".to_string());
                    }
                }

                let exponential = (2.0 * normalized_derivative).exp();
                if !exponential.is_finite() {
                    return Err("inverse Fisher exponential must be finite".to_string());
                }
                inverse_fisher = (exponential - 1.0) / (exponential + 1.0);
                if !inverse_fisher.is_finite() {
                    return Err("inverse Fisher value must be finite".to_string());
                }
            }
        }

        let mut super_smoother = 0.0;
        if self.samples_seen >= DERIVATIVE_LAG {
            let ifish_sum = inverse_fisher + self.ifish_1;
            if !ifish_sum.is_finite() {
                return Err("inverse Fisher sum must be finite".to_string());
            }
            super_smoother = self.c1 * ifish_sum / 2.0 + self.c2 * self.ss_1 + self.c3 * self.ss_2;
            if !super_smoother.is_finite() {
                return Err("SuperSmoother output must be finite".to_string());
            }
        }

        if has_derivative {
            self.squares[write_index] = square;
            self.rms_count = updated_rms_count;
            self.rms_next = updated_rms_next;
        }
        self.price_2 = self.price_1;
        self.price_1 = sample;
        self.ifish_1 = inverse_fisher;
        self.ss_2 = self.ss_1;
        self.ss_1 = super_smoother;
        self.samples_seen += 1;
        self.derivative = derivative;
        self.rms = rms;
        self.normalized_derivative = normalized_derivative;
        self.inverse_fisher = inverse_fisher;
        self.super_smoother = super_smoother;

        let published = if self.samples_seen > WARMUP_BARS {
            super_smoother
        } else {
            f64::NAN
        };
        self.current_value = published;

        Ok(published)
    }

    pub fn update(&mut self, sample: f64) -> f64 {
        self.try_update(sample)
            .unwrap_or_else(|reason| panic!("ElegantOscillator::update failed: {reason}"))
    }
}

impl Indicator for ElegantOscillator {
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
    use crate::indicators::john_ehlers::elegant_oscillator::testdata as fixtures;
    use crate::indicators::john_ehlers::elegant_oscillator::testdata::testdata as inputs;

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
        actual: &ElegantOscillatorState,
        expected: &ElegantOscillatorState,
        context: &str,
    ) {
        assert_eq!(actual.accepted_samples, expected.accepted_samples, "{context}");
        assert!(same_float_or_nan(actual.price_1, expected.price_1), "{context}");
        assert!(same_float_or_nan(actual.price_2, expected.price_2), "{context}");
        assert_eq!(actual.rms_count, expected.rms_count, "{context}");
        assert_eq!(actual.rms_next, expected.rms_next, "{context}");
        for slot in 0..RMS_LENGTH {
            assert!(
                same_float_or_nan(actual.squares[slot], expected.squares[slot]),
                "{context} slot {slot}"
            );
        }
        assert!(same_float_or_nan(actual.ifish_1, expected.ifish_1), "{context}");
        assert!(same_float_or_nan(actual.ss_1, expected.ss_1), "{context}");
        assert!(same_float_or_nan(actual.ss_2, expected.ss_2), "{context}");
        assert!(same_float_or_nan(actual.derivative, expected.derivative), "{context}");
        assert!(same_float_or_nan(actual.rms, expected.rms), "{context}");
        assert!(
            same_float_or_nan(actual.normalized_derivative, expected.normalized_derivative),
            "{context}"
        );
        assert!(
            same_float_or_nan(actual.inverse_fisher, expected.inverse_fisher),
            "{context}"
        );
        assert!(
            same_float_or_nan(actual.super_smoother, expected.super_smoother),
            "{context}"
        );
    }

    #[test]
    fn test_reference_fixtures() {
        let close = inputs::test_input();
        assert_eq!(close.len(), 252);

        let cases: &[(&str, f64, fn() -> Vec<f64>)] = &[
            ("be1", 1.0, fixtures::expected_be1),
            ("be2", 2.0, fixtures::expected_be2),
            ("be3", 3.0, fixtures::expected_be3),
            ("be5", 5.0, fixtures::expected_be5),
            ("be8", 8.0, fixtures::expected_be8),
            ("be10", 10.0, fixtures::expected_be10),
            ("be15", 15.0, fixtures::expected_be15),
            ("be20", 20.0, fixtures::expected_be20),
            ("be20.5", 20.5, fixtures::expected_be20_5),
            ("be30", 30.0, fixtures::expected_be30),
            ("be50", 50.0, fixtures::expected_be50),
            ("be252", 252.0, fixtures::expected_be252),
        ];

        for (label, band_edge_value, expected_fn) in cases {
            let expected = expected_fn();
            assert_eq!(expected.len(), 252);

            let mut indicator = ElegantOscillator::new(&ElegantOscillatorParams {
                band_edge: *band_edge_value,
                ..default_params()
            })
            .unwrap();
            assert_eq!(indicator.warmup_bars(), 51);
            assert!(!indicator.is_primed());
            assert!(indicator.value().is_nan());

            for (bar_index, &price) in close.iter().enumerate() {
                let actual = indicator.update(price);
                assert_eq!(indicator.samples_seen(), bar_index + 1);
                if bar_index < 51 {
                    assert!(!indicator.is_primed(), "{label} unprimed[{bar_index}]");
                    assert!(actual.is_nan(), "{label} startup NaN[{bar_index}]");
                } else {
                    assert!(indicator.is_primed(), "{label} primed[{bar_index}]");
                    assert!(actual.is_finite(), "{label} finite[{bar_index}]");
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
                    &format!("{label} value()[{bar_index}]"),
                );
            }
        }
    }

    #[test]
    fn test_mnemonic_metadata_and_descriptor() {
        assert_eq!(format_number(-0.0), "0");
        assert_eq!(mnemonic(&default_params()), "elosc(20)");
        assert_eq!(
            mnemonic(&ElegantOscillatorParams {
                band_edge: 20.5,
                ..default_params()
            }),
            "elosc(20.5)"
        );
        assert_eq!(
            mnemonic(&ElegantOscillatorParams {
                band_edge: 30.0,
                bar_component: Some(BarComponent::Median),
                ..default_params()
            }),
            "elosc(30, hl/2)"
        );
        assert_eq!(
            mnemonic(&ElegantOscillatorParams {
                band_edge: 30.0,
                quote_component: Some(QuoteComponent::Bid),
                ..default_params()
            }),
            "elosc(30, b)"
        );
        assert_eq!(
            mnemonic(&ElegantOscillatorParams {
                band_edge: 30.0,
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "elosc(30, v)"
        );
        assert_eq!(
            mnemonic(&ElegantOscillatorParams {
                band_edge: 30.0,
                bar_component: Some(BarComponent::Typical),
                quote_component: Some(QuoteComponent::Ask),
                ..default_params()
            }),
            "elosc(30, hlc/3, a)"
        );
        assert_eq!(
            mnemonic(&ElegantOscillatorParams {
                band_edge: 30.0,
                bar_component: Some(BarComponent::Typical),
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "elosc(30, hlc/3, v)"
        );
        assert_eq!(
            mnemonic(&ElegantOscillatorParams {
                band_edge: 30.0,
                quote_component: Some(QuoteComponent::Ask),
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "elosc(30, a, v)"
        );
        assert_eq!(
            mnemonic(&ElegantOscillatorParams {
                band_edge: 30.0,
                bar_component: Some(BarComponent::Average),
                quote_component: Some(QuoteComponent::Ask),
                trade_component: Some(TradeComponent::Volume),
            }),
            "elosc(30, ohlc/4, a, v)"
        );

        let indicator = ElegantOscillator::new_default().unwrap();
        assert_eq!(indicator.band_edge(), 20.0);
        assert_eq!(indicator.mnemonic_str(), "elosc(20)");
        let meta = indicator.metadata();
        assert_eq!(meta.identifier, Identifier::ElegantOscillator);
        assert_eq!(meta.mnemonic, "elosc(20)");
        assert_eq!(meta.description, "Elegant Oscillator elosc(20)");
        assert_eq!(meta.outputs.len(), 1);
        assert_eq!(meta.outputs[0].kind, ElegantOscillatorOutput::Value as i32);
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);
        assert_eq!(meta.outputs[0].mnemonic, "elosc(20)");
        assert_eq!(meta.outputs[0].description, "Elegant Oscillator elosc(20)");
        assert_eq!(ElegantOscillatorOutput::Value.to_string(), "value");

        let descriptor = descriptor_of(Identifier::ElegantOscillator).unwrap();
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

        let mut via_bar = ElegantOscillator::new(&ElegantOscillatorParams {
            band_edge: 20.0,
            bar_component: Some(BarComponent::Open),
            ..default_params()
        })
        .unwrap();
        let mut via_scalar = ElegantOscillator::new_default().unwrap();
        let mut via_quote = ElegantOscillator::new_default().unwrap();
        let mut via_trade = ElegantOscillator::new_default().unwrap();

        for bar_index in 0..80 {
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
    fn test_warmup_invariants_symmetries_nan_overflow_reset_and_validation() {
        let close = inputs::test_input();

        let angle = 2.0_f64.sqrt() * PI / 20.0;
        let a1 = (-angle).exp();
        let c2 = 2.0 * a1 * angle.cos();
        let c3 = -a1 * a1;
        let c1 = 1.0 - c2 - c3;

        let mut indicator = ElegantOscillator::new_default().unwrap();
        for (bar_index, &price) in close.iter().enumerate() {
            let out = indicator.update(price);
            let current = indicator.state();
            if bar_index < 2 {
                assert!(current.derivative.is_nan());
            } else {
                assert_close_or_nan(
                    current.derivative,
                    close[bar_index] - close[bar_index - 2],
                    EXACT_TOLERANCE,
                    "derivative",
                );
            }
            if bar_index < 51 {
                assert!(out.is_nan());
                assert_eq!(current.inverse_fisher, 0.0);
                assert_eq!(current.super_smoother, 0.0);
            } else {
                if bar_index == 51 {
                    assert_close_or_nan(
                        out,
                        c1 * current.inverse_fisher / 2.0,
                        EXACT_TOLERANCE,
                        "bar 51 smoother",
                    );
                }
                assert!(current.normalized_derivative.abs() <= 50.0_f64.sqrt() + 1e-14);
                assert_close_or_nan(
                    current.inverse_fisher,
                    current.normalized_derivative.tanh(),
                    1e-14,
                    "tanh identity",
                );
            }
        }

        let mut flat_ind = ElegantOscillator::new_default().unwrap();
        for step in 0..120 {
            let out = flat_ind.update(100.0);
            if step < 51 {
                assert!(out.is_nan());
            } else {
                assert_eq!(out, 0.0);
            }
        }

        let last_close = *close.last().unwrap();
        for _ in 0..52 {
            indicator.update(last_close);
        }
        assert_eq!(indicator.state().rms, 0.0);
        assert_eq!(indicator.state().normalized_derivative, 0.0);
        assert_eq!(indicator.state().inverse_fisher, 0.0);
        let prior_ss1 = indicator.state().ss_1;
        let prior_ss2 = indicator.state().ss_2;
        assert_close_or_nan(
            indicator.update(last_close),
            c2 * prior_ss1 + c3 * prior_ss2,
            EXACT_TOLERANCE,
            "flat decay",
        );

        let mut base_ind = ElegantOscillator::new_default().unwrap();
        let mut shifted_ind = ElegantOscillator::new_default().unwrap();
        let mut scaled_ind = ElegantOscillator::new_default().unwrap();
        let mut negated_ind = ElegantOscillator::new_default().unwrap();
        for (bar_index, &price) in close.iter().enumerate() {
            let base_out = base_ind.update(price);
            let shifted_out = shifted_ind.update(price + 128.0);
            let scaled_out = scaled_ind.update(8.0 * price);
            let negated_out = negated_ind.update(-price);
            assert_close_or_nan(shifted_out, base_out, 1e-11, &format!("shift[{bar_index}]"));
            assert_close_or_nan(scaled_out, base_out, 1e-11, &format!("scale[{bar_index}]"));
            assert_close_or_nan(
                negated_out,
                -base_out,
                EXACT_TOLERANCE,
                &format!("neg[{bar_index}]"),
            );
        }

        let mut subject = ElegantOscillator::new_default().unwrap();
        let mut clean = ElegantOscillator::new_default().unwrap();
        for bar_index in 0..80 {
            if matches!(bar_index, 0 | 2 | 51 | 60) {
                let before_state = subject.state();
                let nan_out = subject.update(f64::NAN);
                assert!(nan_out.is_nan());
                assert_states_equal(&subject.state(), &before_state, "nan skip");
            }
            assert_close_or_nan(
                subject.update(close[bar_index]),
                clean.update(close[bar_index]),
                EXACT_TOLERANCE,
                &format!("nan_skip[{bar_index}]"),
            );
        }

        let inf_snapshot = subject.state();
        assert!(subject.try_update(f64::INFINITY).is_err());
        assert_states_equal(&subject.state(), &inf_snapshot, "+inf rollback");
        assert!(subject.try_update(f64::NEG_INFINITY).is_err());
        assert_states_equal(&subject.state(), &inf_snapshot, "-inf rollback");

        let mut diff_overflow = ElegantOscillator::new_default().unwrap();
        diff_overflow.update(1e308);
        diff_overflow.update(0.0);
        let diff_before = diff_overflow.state();
        assert!(diff_overflow.try_update(-1e308).is_err());
        assert_states_equal(&diff_overflow.state(), &diff_before, "diff overflow rollback");

        let mut square_overflow = ElegantOscillator::new_default().unwrap();
        square_overflow.update(1e200);
        square_overflow.update(0.0);
        let square_before = square_overflow.state();
        assert!(square_overflow.try_update(0.0).is_err());
        assert_states_equal(
            &square_overflow.state(),
            &square_before,
            "square overflow rollback",
        );

        subject.reset();
        let mut fresh = ElegantOscillator::new_default().unwrap();
        assert_states_equal(&subject.state(), &fresh.state(), "reset state");
        assert!(!subject.is_primed());
        assert!(subject.value().is_nan());
        for bar_index in 0..60 {
            assert_close_or_nan(
                subject.update(close[bar_index]),
                fresh.update(close[bar_index]),
                EXACT_TOLERANCE,
                &format!("reset_replay[{bar_index}]"),
            );
        }

        for bad_band_edge in [
            0.0,
            0.999999,
            -10.0,
            f64::NAN,
            f64::INFINITY,
            f64::NEG_INFINITY,
        ] {
            assert!(ElegantOscillator::new(&ElegantOscillatorParams {
                band_edge: bad_band_edge,
                ..default_params()
            })
            .is_err());
        }
    }
}
