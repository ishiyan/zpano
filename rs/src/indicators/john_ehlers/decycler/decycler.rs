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

const TWO_PI: f64 = 2.0 * PI;
const PRIME_COUNT: usize = 2;
const MIN_CUTOFF: f64 = 5.0;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum DecyclerOutput {
    Value = 1,
}

pub type OutputKind = DecyclerOutput;

impl DecyclerOutput {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Value => "value",
        }
    }
}

impl std::fmt::Display for DecyclerOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct DecyclerParams {
    pub cutoff: f64,
    pub bar_component: Option<BarComponent>,
    pub quote_component: Option<QuoteComponent>,
    pub trade_component: Option<TradeComponent>,
}

pub type Params = DecyclerParams;

impl Default for DecyclerParams {
    fn default() -> Self {
        Self {
            cutoff: 60.0,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

pub fn default_params() -> DecyclerParams {
    DecyclerParams::default()
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct DecyclerState {
    pub accepted_samples: usize,
    pub previous_close: f64,
    pub value: f64,
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ResolvedDecyclerParams {
    pub cutoff: f64,
}

fn format_number(number: f64) -> String {
    let normalized = if number == 0.0 { 0.0 } else { number };
    format!("{normalized}")
}

fn high_pass_alpha(angle: f64) -> Result<f64, String> {
    let cosine = angle.cos();
    let alpha_value = (cosine + angle.sin() - 1.0) / cosine;
    if !(alpha_value > 0.0 && alpha_value < 2.0 && alpha_value.is_finite()) {
        return Err("cutoff must yield a resolvable stable high-pass pole".to_string());
    }
    Ok(alpha_value)
}

pub fn mnemonic(params: &DecyclerParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    let cutoff_text = format_number(params.cutoff);
    format!("dccl({cutoff_text}{suffix})")
}

pub struct Decycler {
    line: LineIndicator,
    metadata: Metadata,
    parameters: ResolvedDecyclerParams,
    gain: f64,
    pole: f64,
    samples_seen: usize,
    previous_close: f64,
    previous_value: f64,
    current_value: f64,
}

impl Decycler {
    pub fn new(params: &DecyclerParams) -> Result<Self, String> {
        if !params.cutoff.is_finite() || params.cutoff < MIN_CUTOFF {
            return Err(
                "invalid decycler parameters: cutoff must be a finite real >= 5".to_string(),
            );
        }

        let alpha_value = high_pass_alpha(TWO_PI / params.cutoff)
            .map_err(|reason| format!("invalid decycler parameters: {reason}"))?;
        let gain = alpha_value / 2.0;
        let pole = 1.0 - alpha_value;
        if !(pole > 0.0 && pole < 1.0 && pole.is_finite()) {
            return Err(
                "invalid decycler parameters: cutoff must yield a resolvable stable low-pass pole"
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
        let description_text = format!("Decycler {mnemonic_text}");
        let metadata = build_metadata(
            Identifier::Decycler,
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
            parameters: ResolvedDecyclerParams {
                cutoff: params.cutoff,
            },
            gain,
            pole,
            samples_seen: 0,
            previous_close: 0.0,
            previous_value: 0.0,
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
        self.previous_value = 0.0;
        self.current_value = f64::NAN;
    }

    pub fn parameters(&self) -> ResolvedDecyclerParams {
        self.parameters
    }

    pub fn cutoff(&self) -> f64 {
        self.parameters.cutoff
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

    pub fn state(&self) -> DecyclerState {
        DecyclerState {
            accepted_samples: self.samples_seen,
            previous_close: self.previous_close,
            value: self.previous_value,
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

        let candidate = self.gain * (sample + self.previous_close) + self.pole * self.previous_value;
        if !candidate.is_finite() {
            return Err("indicator arithmetic overflowed".to_string());
        }

        self.previous_close = sample;
        self.previous_value = candidate;
        self.samples_seen += 1;

        if self.samples_seen >= PRIME_COUNT {
            self.current_value = candidate;
            Ok(candidate)
        } else {
            self.current_value = f64::NAN;
            Ok(f64::NAN)
        }
    }

    pub fn update(&mut self, sample: f64) -> f64 {
        self.try_update(sample)
            .unwrap_or_else(|reason| panic!("Decycler::update failed: {reason}"))
    }
}

impl Indicator for Decycler {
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
    use crate::indicators::john_ehlers::decycler::testdata as fixtures;
    use crate::indicators::john_ehlers::decycler::testdata::testdata as inputs;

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

        let cases: &[(&str, f64, fn() -> Vec<f64>)] = &[
            ("C60", 60.0, fixtures::expected_c60_value),
            ("C30", 30.0, fixtures::expected_c30_value),
            ("C5", 5.0, fixtures::expected_c5_value),
            ("C6", 6.0, fixtures::expected_c6_value),
            ("C10", 10.0, fixtures::expected_c10_value),
            ("C20", 20.0, fixtures::expected_c20_value),
            ("C40", 40.0, fixtures::expected_c40_value),
            ("C60_5", 60.5, fixtures::expected_c60_5_value),
            ("C80", 80.0, fixtures::expected_c80_value),
            ("C120", 120.0, fixtures::expected_c120_value),
            ("C252", 252.0, fixtures::expected_c252_value),
            ("C500", 500.0, fixtures::expected_c500_value),
        ];

        for (label, cutoff_value, expected_fn) in cases {
            let expected = expected_fn();
            assert_eq!(expected.len(), 252);

            let mut indicator = Decycler::new(&DecyclerParams {
                cutoff: *cutoff_value,
                ..default_params()
            })
            .unwrap();
            assert_eq!(indicator.warmup_bars(), 1);
            assert!(!indicator.is_primed());
            assert!(indicator.value().is_nan());

            for (bar_index, &price) in close.iter().enumerate() {
                let actual = indicator.update(price);
                assert_eq!(indicator.is_primed(), bar_index >= 1);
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
        assert_eq!(mnemonic(&default_params()), "dccl(60)");
        assert_eq!(
            mnemonic(&DecyclerParams {
                cutoff: 60.5,
                ..default_params()
            }),
            "dccl(60.5)"
        );
        assert_eq!(
            mnemonic(&DecyclerParams {
                cutoff: 30.0,
                bar_component: Some(BarComponent::Open),
                ..default_params()
            }),
            "dccl(30, o)"
        );
        assert_eq!(
            mnemonic(&DecyclerParams {
                cutoff: 30.0,
                quote_component: Some(QuoteComponent::Bid),
                ..default_params()
            }),
            "dccl(30, b)"
        );
        assert_eq!(
            mnemonic(&DecyclerParams {
                cutoff: 30.0,
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "dccl(30, v)"
        );
        assert_eq!(
            mnemonic(&DecyclerParams {
                cutoff: 30.0,
                bar_component: Some(BarComponent::Median),
                quote_component: Some(QuoteComponent::Bid),
                ..default_params()
            }),
            "dccl(30, hl/2, b)"
        );
        assert_eq!(
            mnemonic(&DecyclerParams {
                cutoff: 30.0,
                bar_component: Some(BarComponent::Typical),
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "dccl(30, hlc/3, v)"
        );
        assert_eq!(
            mnemonic(&DecyclerParams {
                cutoff: 30.0,
                quote_component: Some(QuoteComponent::Ask),
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "dccl(30, a, v)"
        );
        assert_eq!(
            mnemonic(&DecyclerParams {
                cutoff: 30.0,
                bar_component: Some(BarComponent::Average),
                quote_component: Some(QuoteComponent::Ask),
                trade_component: Some(TradeComponent::Volume),
            }),
            "dccl(30, ohlc/4, a, v)"
        );

        let indicator = Decycler::new_default().unwrap();
        let meta = indicator.metadata();
        assert_eq!(meta.identifier, Identifier::Decycler);
        assert_eq!(meta.mnemonic, "dccl(60)");
        assert_eq!(meta.description, "Decycler dccl(60)");
        assert_eq!(meta.outputs.len(), 1);
        assert_eq!(meta.outputs[0].kind, DecyclerOutput::Value as i32);
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);
        assert_eq!(meta.outputs[0].mnemonic, "dccl(60)");

        let descriptor = descriptor_of(Identifier::Decycler).unwrap();
        assert_eq!(descriptor.family, "John Ehlers");
        assert_eq!(descriptor.adaptivity, Adaptivity::Static);
        assert_eq!(descriptor.input_requirement, InputRequirement::ScalarInput);
        assert_eq!(descriptor.volume_usage, VolumeUsage::NoVolume);
        assert_eq!(descriptor.outputs.len(), 1);
        assert_eq!(descriptor.outputs[0].kind, 1);
        assert_eq!(descriptor.outputs[0].shape, Shape::Scalar);
        assert_eq!(descriptor.outputs[0].role, Role::Smoother);
        assert_eq!(descriptor.outputs[0].pane, Pane::Price);
    }

    #[test]
    fn test_entity_adapters_match_scalar_stream() {
        let open = inputs::test_open();
        let high = inputs::test_high();
        let low = inputs::test_low();
        let close = inputs::test_input();

        let mut via_bar = Decycler::new(&DecyclerParams {
            cutoff: 30.0,
            bar_component: Some(BarComponent::Open),
            ..default_params()
        })
        .unwrap();
        let mut via_scalar = Decycler::new(&DecyclerParams {
            cutoff: 30.0,
            ..default_params()
        })
        .unwrap();
        let mut via_quote = Decycler::new(&DecyclerParams {
            cutoff: 30.0,
            quote_component: Some(QuoteComponent::Mid),
            ..default_params()
        })
        .unwrap();
        let mut via_trade = Decycler::new(&DecyclerParams {
            cutoff: 30.0,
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

        let mut impulse_ind = Decycler::new(&DecyclerParams {
            cutoff: 30.0,
            ..default_params()
        })
        .unwrap();
        let angle = TWO_PI / 30.0;
        let alpha_value = (angle.cos() + angle.sin() - 1.0) / angle.cos();
        let pole = 1.0 - alpha_value;
        for bar_index in 0..100usize {
            impulse_ind.update(if bar_index == 0 { 1.0 } else { 0.0 });
            let expected = if bar_index == 0 {
                alpha_value / 2.0
            } else {
                (alpha_value / 2.0) * (1.0 + pole) * pole.powi((bar_index - 1) as i32)
            };
            assert_close_or_nan(
                impulse_ind.state().value,
                expected,
                EXACT_TOLERANCE,
                "impulse state",
            );
        }
        let mut steady_value = f64::NAN;
        for _ in 0..1000 {
            steady_value = impulse_ind.update(120.0);
        }
        assert_close_or_nan(steady_value, 120.0, 1e-9, "dc gain");

        let mut base_ind = Decycler::new_default().unwrap();
        let mut scaled_ind = Decycler::new_default().unwrap();
        for (bar_index, &price) in close.iter().enumerate() {
            let base_out = base_ind.update(price);
            let scaled_out = scaled_ind.update(8.0 * price);
            assert_close_or_nan(
                scaled_ind.state().value,
                8.0 * base_ind.state().value,
                1e-10,
                &format!("scale state[{bar_index}]"),
            );
            if base_out.is_nan() {
                assert!(scaled_out.is_nan());
            } else {
                assert_close_or_nan(
                    scaled_out,
                    8.0 * base_out,
                    1e-10,
                    &format!("scale out[{bar_index}]"),
                );
            }
        }

        let mut subject = Decycler::new_default().unwrap();
        let mut clean = Decycler::new_default().unwrap();
        for (bar_index, &price) in close.iter().take(40).enumerate() {
            if bar_index == 0 || bar_index == 1 || bar_index == 12 {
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
        assert_eq!(subject.state(), snapshot);

        let mut overflow_ind = Decycler::new(&DecyclerParams {
            cutoff: 5.0,
            ..default_params()
        })
        .unwrap();
        overflow_ind.update(1e308);
        let overflow_before = overflow_ind.state();
        assert!(overflow_ind.try_update(1e308).is_err());
        assert_eq!(overflow_ind.state(), overflow_before);

        subject.reset();
        let mut fresh = Decycler::new_default().unwrap();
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
            DecyclerParams { cutoff: 4.0, ..default_params() },
            DecyclerParams { cutoff: 4.999999, ..default_params() },
            DecyclerParams { cutoff: 0.0, ..default_params() },
            DecyclerParams { cutoff: -5.0, ..default_params() },
            DecyclerParams { cutoff: f64::NAN, ..default_params() },
            DecyclerParams { cutoff: f64::INFINITY, ..default_params() },
            DecyclerParams { cutoff: 1e300, ..default_params() },
        ] {
            assert!(Decycler::new(&bad).is_err());
        }
    }
}
