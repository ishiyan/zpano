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

const TWO_PI: f64 = 2.0 * PI;
const SQRT_TWO: f64 = SQRT_2;
const PRIME_COUNT: usize = 3;
const MIN_PERIOD: f64 = 5.0;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum DecyclerOscillatorOutput {
    Value = 1,
}

pub type OutputKind = DecyclerOscillatorOutput;

impl DecyclerOscillatorOutput {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Value => "value",
        }
    }
}

impl std::fmt::Display for DecyclerOscillatorOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct DecyclerOscillatorParams {
    pub highpass_period1: f64,
    pub highpass_period2: f64,
    pub bar_component: Option<BarComponent>,
    pub quote_component: Option<QuoteComponent>,
    pub trade_component: Option<TradeComponent>,
}

pub type Params = DecyclerOscillatorParams;

impl Default for DecyclerOscillatorParams {
    fn default() -> Self {
        Self {
            highpass_period1: 30.0,
            highpass_period2: 60.0,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

pub fn default_params() -> DecyclerOscillatorParams {
    DecyclerOscillatorParams::default()
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct DecyclerOscillatorState {
    pub accepted_samples: usize,
    pub high_pass1: f64,
    pub high_pass2: f64,
    pub value: f64,
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ResolvedDecyclerOscillatorParams {
    pub highpass_period1: f64,
    pub highpass_period2: f64,
}

pub fn format_number(number: f64) -> String {
    let normalized = if number == 0.0 { 0.0 } else { number };
    format!("{normalized}")
}

fn high_pass_alpha(angle: f64) -> Result<f64, String> {
    let cosine = angle.cos();
    let alpha_value = (cosine + angle.sin() - 1.0) / cosine;
    if !(alpha_value > 0.0 && alpha_value < 2.0 && alpha_value.is_finite()) {
        return Err("period must yield a resolvable stable high-pass pole".to_string());
    }
    Ok(alpha_value)
}

fn two_pole_coefficients(period: f64) -> Result<(f64, f64, f64), String> {
    let alpha_value = high_pass_alpha(TWO_PI / (SQRT_TWO * period))?;
    let pole = 1.0 - alpha_value;
    if !(pole > 0.0 && pole < 1.0 && pole.is_finite()) {
        return Err("period must yield resolvable stable two-pole high-pass".to_string());
    }
    let half_complement = 1.0 - alpha_value / 2.0;
    Ok((half_complement * half_complement, 2.0 * pole, pole * pole))
}

pub fn mnemonic(params: &DecyclerOscillatorParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    let period1_text = format_number(params.highpass_period1);
    let period2_text = format_number(params.highpass_period2);
    format!("dcclosc({period1_text}, {period2_text}{suffix})")
}

pub struct DecyclerOscillator {
    line: LineIndicator,
    metadata: Metadata,
    parameters: ResolvedDecyclerOscillatorParams,
    hp1_c0: f64,
    hp1_c1: f64,
    hp1_c2: f64,
    hp2_c0: f64,
    hp2_c1: f64,
    hp2_c2: f64,
    samples_seen: usize,
    previous_close: f64,
    older_close: f64,
    hp1_lag1: f64,
    hp1_lag2: f64,
    hp2_lag1: f64,
    hp2_lag2: f64,
    internal_value: f64,
    current_value: f64,
}

impl DecyclerOscillator {
    pub fn new(params: &DecyclerOscillatorParams) -> Result<Self, String> {
        if !params.highpass_period1.is_finite() || params.highpass_period1 < MIN_PERIOD {
            return Err(
                "invalid decyclerOscillator parameters: highpass_period1 must be a finite real >= 5"
                    .to_string(),
            );
        }
        if !params.highpass_period2.is_finite() || params.highpass_period2 < MIN_PERIOD {
            return Err(
                "invalid decyclerOscillator parameters: highpass_period2 must be a finite real >= 5"
                    .to_string(),
            );
        }

        let (hp1_c0, hp1_c1, hp1_c2) = two_pole_coefficients(params.highpass_period1)
            .map_err(|reason| format!("invalid decyclerOscillator parameters: {reason}"))?;
        let (hp2_c0, hp2_c1, hp2_c2) = two_pole_coefficients(params.highpass_period2)
            .map_err(|reason| format!("invalid decyclerOscillator parameters: {reason}"))?;

        let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);

        let bar_func = bar_component_value(bar_comp);
        let quote_func = quote_component_value(quote_comp);
        let trade_func = trade_component_value(trade_comp);

        let mnemonic_text = mnemonic(params);
        let description_text = format!("Decycler Oscillator {mnemonic_text}");
        let metadata = build_metadata(
            Identifier::DecyclerOscillator,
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
            parameters: ResolvedDecyclerOscillatorParams {
                highpass_period1: params.highpass_period1,
                highpass_period2: params.highpass_period2,
            },
            hp1_c0,
            hp1_c1,
            hp1_c2,
            hp2_c0,
            hp2_c1,
            hp2_c2,
            samples_seen: 0,
            previous_close: 0.0,
            older_close: 0.0,
            hp1_lag1: 0.0,
            hp1_lag2: 0.0,
            hp2_lag1: 0.0,
            hp2_lag2: 0.0,
            internal_value: 0.0,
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
        self.previous_close = 0.0;
        self.older_close = 0.0;
        self.hp1_lag1 = 0.0;
        self.hp1_lag2 = 0.0;
        self.hp2_lag1 = 0.0;
        self.hp2_lag2 = 0.0;
        self.internal_value = 0.0;
        self.current_value = f64::NAN;
    }

    pub fn parameters(&self) -> ResolvedDecyclerOscillatorParams {
        self.parameters
    }

    pub fn highpass_period1(&self) -> f64 {
        self.parameters.highpass_period1
    }

    pub fn highpass_period2(&self) -> f64 {
        self.parameters.highpass_period2
    }

    pub fn warmup_bars(&self) -> usize {
        PRIME_COUNT - 1
    }

    pub fn samples_seen(&self) -> usize {
        self.samples_seen
    }

    pub fn value(&self) -> f64 {
        self.current_value
    }

    pub fn state(&self) -> DecyclerOscillatorState {
        DecyclerOscillatorState {
            accepted_samples: self.samples_seen,
            high_pass1: self.hp1_lag1,
            high_pass2: self.hp2_lag1,
            value: self.internal_value,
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

        let difference = sample - 2.0 * self.previous_close + self.older_close;
        let candidate_hp1 =
            self.hp1_c0 * difference + self.hp1_c1 * self.hp1_lag1 - self.hp1_c2 * self.hp1_lag2;
        let candidate_hp2 =
            self.hp2_c0 * difference + self.hp2_c1 * self.hp2_lag1 - self.hp2_c2 * self.hp2_lag2;
        let candidate_value = candidate_hp2 - candidate_hp1;
        if !(difference.is_finite()
            && candidate_hp1.is_finite()
            && candidate_hp2.is_finite()
            && candidate_value.is_finite())
        {
            return Err("indicator arithmetic overflowed".to_string());
        }

        self.older_close = self.previous_close;
        self.previous_close = sample;
        self.hp1_lag2 = self.hp1_lag1;
        self.hp1_lag1 = candidate_hp1;
        self.hp2_lag2 = self.hp2_lag1;
        self.hp2_lag1 = candidate_hp2;
        self.internal_value = candidate_value;
        self.samples_seen += 1;

        if self.samples_seen >= PRIME_COUNT {
            self.current_value = candidate_value;
            Ok(candidate_value)
        } else {
            self.current_value = f64::NAN;
            Ok(f64::NAN)
        }
    }

    pub fn update(&mut self, sample: f64) -> f64 {
        self.try_update(sample)
            .unwrap_or_else(|reason| panic!("DecyclerOscillator::update failed: {reason}"))
    }
}

impl Indicator for DecyclerOscillator {
    fn is_primed(&self) -> bool {
        self.samples_seen >= PRIME_COUNT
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
    use crate::indicators::john_ehlers::decycler_oscillator::testdata as fixtures;
    use crate::indicators::john_ehlers::decycler_oscillator::testdata::testdata as inputs;

    const FIXTURE_TOLERANCE: f64 = 5e-12;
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

    #[test]
    fn test_reference_fixtures() {
        let close = inputs::test_input();
        assert_eq!(close.len(), 252);

        let cases: &[(&str, f64, f64, fn() -> Vec<f64>)] = &[
            ("HP130_HP260", 30.0, 60.0, fixtures::expected_hp130_hp260_value),
            ("HP110_HP220", 10.0, 20.0, fixtures::expected_hp110_hp220_value),
            ("HP120_HP240", 20.0, 40.0, fixtures::expected_hp120_hp240_value),
            ("HP120_HP260", 20.0, 60.0, fixtures::expected_hp120_hp260_value),
            ("HP140_HP280", 40.0, 80.0, fixtures::expected_hp140_hp280_value),
            ("HP160_HP2120", 60.0, 120.0, fixtures::expected_hp160_hp2120_value),
            (
                "HP130_5_HP260_5",
                30.5,
                60.5,
                fixtures::expected_hp130_5_hp260_5_value,
            ),
            ("HP130_HP230", 30.0, 30.0, fixtures::expected_hp130_hp230_value),
            ("HP160_HP230", 60.0, 30.0, fixtures::expected_hp160_hp230_value),
            ("HP15_HP210", 5.0, 10.0, fixtures::expected_hp15_hp210_value),
            (
                "HP1120_HP2252",
                120.0,
                252.0,
                fixtures::expected_hp1120_hp2252_value,
            ),
            (
                "HP1252_HP2500",
                252.0,
                500.0,
                fixtures::expected_hp1252_hp2500_value,
            ),
        ];

        for (label, period1, period2, expected_fn) in cases {
            let expected = expected_fn();
            assert_eq!(expected.len(), 252);

            let mut indicator = DecyclerOscillator::new(&DecyclerOscillatorParams {
                highpass_period1: *period1,
                highpass_period2: *period2,
                ..default_params()
            })
            .unwrap();
            assert_eq!(indicator.warmup_bars(), 2);
            assert!(!indicator.is_primed());
            assert!(indicator.value().is_nan());

            for (bar_index, &price) in close.iter().enumerate() {
                let actual = indicator.update(price);
                assert_eq!(indicator.is_primed(), bar_index >= 2);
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
                    &format!("{label} value()[{bar_index}]"),
                );
            }
        }
    }

    #[test]
    fn test_mnemonic_metadata_and_descriptor() {
        assert_eq!(mnemonic(&default_params()), "dcclosc(30, 60)");
        assert_eq!(
            mnemonic(&DecyclerOscillatorParams {
                highpass_period1: 30.5,
                highpass_period2: 60.5,
                ..default_params()
            }),
            "dcclosc(30.5, 60.5)"
        );
        assert_eq!(
            mnemonic(&DecyclerOscillatorParams {
                bar_component: Some(BarComponent::Open),
                ..default_params()
            }),
            "dcclosc(30, 60, o)"
        );
        assert_eq!(
            mnemonic(&DecyclerOscillatorParams {
                quote_component: Some(QuoteComponent::Bid),
                ..default_params()
            }),
            "dcclosc(30, 60, b)"
        );
        assert_eq!(
            mnemonic(&DecyclerOscillatorParams {
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "dcclosc(30, 60, v)"
        );
        assert_eq!(
            mnemonic(&DecyclerOscillatorParams {
                bar_component: Some(BarComponent::Median),
                quote_component: Some(QuoteComponent::Bid),
                ..default_params()
            }),
            "dcclosc(30, 60, hl/2, b)"
        );
        assert_eq!(
            mnemonic(&DecyclerOscillatorParams {
                bar_component: Some(BarComponent::Typical),
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "dcclosc(30, 60, hlc/3, v)"
        );
        assert_eq!(
            mnemonic(&DecyclerOscillatorParams {
                quote_component: Some(QuoteComponent::Ask),
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "dcclosc(30, 60, a, v)"
        );
        assert_eq!(
            mnemonic(&DecyclerOscillatorParams {
                bar_component: Some(BarComponent::Average),
                quote_component: Some(QuoteComponent::Ask),
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "dcclosc(30, 60, ohlc/4, a, v)"
        );

        let indicator = DecyclerOscillator::new_default().unwrap();
        let meta = indicator.metadata();
        assert_eq!(meta.identifier, Identifier::DecyclerOscillator);
        assert_eq!(meta.mnemonic, "dcclosc(30, 60)");
        assert_eq!(meta.description, "Decycler Oscillator dcclosc(30, 60)");
        assert_eq!(meta.outputs.len(), 1);
        assert_eq!(meta.outputs[0].kind, DecyclerOscillatorOutput::Value as i32);
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);
        assert_eq!(meta.outputs[0].mnemonic, "dcclosc(30, 60)");

        let descriptor = descriptor_of(Identifier::DecyclerOscillator).unwrap();
        assert_eq!(descriptor.family, "John Ehlers");
        assert_eq!(descriptor.adaptivity, Adaptivity::Static);
        assert_eq!(descriptor.input_requirement, InputRequirement::ScalarInput);
        assert_eq!(descriptor.volume_usage, VolumeUsage::NoVolume);
        assert_eq!(descriptor.outputs.len(), 1);
        assert_eq!(descriptor.outputs[0].kind, 1);
        assert_eq!(descriptor.outputs[0].shape, Shape::Scalar);
        assert_eq!(descriptor.outputs[0].role, Role::Oscillator);
        assert_eq!(descriptor.outputs[0].pane, Pane::Own);
    }

    #[test]
    fn test_entity_adapters_match_scalar_stream() {
        let open = inputs::test_open();
        let high = inputs::test_high();
        let low = inputs::test_low();
        let close = inputs::test_input();

        let mut via_bar = DecyclerOscillator::new(&DecyclerOscillatorParams {
            bar_component: Some(BarComponent::Open),
            ..default_params()
        })
        .unwrap();
        let mut via_scalar = DecyclerOscillator::new_default().unwrap();
        let mut via_quote = DecyclerOscillator::new(&DecyclerOscillatorParams {
            quote_component: Some(QuoteComponent::Mid),
            ..default_params()
        })
        .unwrap();
        let mut via_trade = DecyclerOscillator::new(&DecyclerOscillatorParams {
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
    fn test_invariants_nan_overflow_reset_and_validation() {
        let close = inputs::test_input();

        let mut equal_ind = DecyclerOscillator::new(&DecyclerOscillatorParams {
            highpass_period1: 30.0,
            highpass_period2: 30.0,
            ..default_params()
        })
        .unwrap();
        let mut normal_ind = DecyclerOscillator::new_default().unwrap();
        let mut reverse_ind = DecyclerOscillator::new(&DecyclerOscillatorParams {
            highpass_period1: 60.0,
            highpass_period2: 30.0,
            ..default_params()
        })
        .unwrap();
        let mut scaled_ind = DecyclerOscillator::new_default().unwrap();

        for (bar_index, &price) in close.iter().enumerate() {
            let equal_out = equal_ind.update(price);
            let normal_out = normal_ind.update(price);
            let reverse_out = reverse_ind.update(price);
            let scaled_out = scaled_ind.update(8.0 * price);

            assert_eq!(equal_ind.state().value, 0.0);
            assert_eq!(normal_ind.state().value, -reverse_ind.state().value);
            assert_close_or_nan(
                scaled_ind.state().value,
                8.0 * normal_ind.state().value,
                1e-10,
                &format!("scale state[{bar_index}]"),
            );
            if normal_out.is_nan() {
                assert!(equal_out.is_nan());
                assert!(reverse_out.is_nan());
                assert!(scaled_out.is_nan());
            } else {
                assert_eq!(equal_out, 0.0);
                assert_eq!(normal_out, -reverse_out);
                assert_close_or_nan(
                    scaled_out,
                    8.0 * normal_out,
                    1e-10,
                    &format!("scale out[{bar_index}]"),
                );
            }
        }

        let mut subject = DecyclerOscillator::new_default().unwrap();
        let mut clean = DecyclerOscillator::new_default().unwrap();
        for (bar_index, &price) in close.iter().take(40).enumerate() {
            if bar_index == 0 || bar_index == 1 || bar_index == 2 || bar_index == 12 {
                let before_state = subject.state();
                let nan_out = subject.update(f64::NAN);
                assert!(nan_out.is_nan());
                assert_eq!(subject.state(), before_state);
            }
            assert_close_or_nan(
                subject.update(price),
                clean.update(price),
                EXACT_TOLERANCE,
                &format!("nan skip[{bar_index}]"),
            );
        }

        let snapshot = subject.state();
        assert!(subject.try_update(f64::INFINITY).is_err());
        assert!(subject.try_update(f64::NEG_INFINITY).is_err());
        assert_eq!(subject.state(), snapshot);

        let mut overflow_ind = DecyclerOscillator::new(&DecyclerOscillatorParams {
            highpass_period1: 5.0,
            highpass_period2: 10.0,
            ..default_params()
        })
        .unwrap();
        overflow_ind.update(1e308);
        let overflow_before = overflow_ind.state();
        assert!(overflow_ind.try_update(1e308).is_err());
        assert_eq!(overflow_ind.state(), overflow_before);

        subject.reset();
        let mut fresh = DecyclerOscillator::new_default().unwrap();
        assert_eq!(subject.state(), fresh.state());
        assert!(!subject.is_primed());
        for (bar_index, &price) in close.iter().take(25).enumerate() {
            assert_close_or_nan(
                subject.update(price),
                fresh.update(price),
                EXACT_TOLERANCE,
                &format!("reset[{bar_index}]"),
            );
        }

        for bad in [
            DecyclerOscillatorParams { highpass_period1: 4.0, ..default_params() },
            DecyclerOscillatorParams { highpass_period1: 4.999999, ..default_params() },
            DecyclerOscillatorParams { highpass_period2: 0.0, ..default_params() },
            DecyclerOscillatorParams { highpass_period2: -5.0, ..default_params() },
            DecyclerOscillatorParams { highpass_period1: f64::NAN, ..default_params() },
            DecyclerOscillatorParams { highpass_period2: f64::INFINITY, ..default_params() },
            DecyclerOscillatorParams { highpass_period1: 1e300, ..default_params() },
            DecyclerOscillatorParams { highpass_period2: 1e300, ..default_params() },
        ] {
            assert!(DecyclerOscillator::new(&bad).is_err());
        }
    }
}
