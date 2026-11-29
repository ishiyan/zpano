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
const PASSTHROUGH_COUNT: usize = 3;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum UltimateSmootherOutput {
    Value = 1,
}

pub type OutputKind = UltimateSmootherOutput;

impl UltimateSmootherOutput {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Value => "value",
        }
    }
}

impl std::fmt::Display for UltimateSmootherOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct UltimateSmootherParams {
    pub period: f64,
    pub bar_component: Option<BarComponent>,
    pub quote_component: Option<QuoteComponent>,
    pub trade_component: Option<TradeComponent>,
}

pub type Params = UltimateSmootherParams;

impl Default for UltimateSmootherParams {
    fn default() -> Self {
        Self {
            period: 20.0,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

pub fn default_params() -> UltimateSmootherParams {
    UltimateSmootherParams::default()
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct UltimateSmootherState {
    pub accepted_samples: usize,
    pub price_1: f64,
    pub price_2: f64,
    pub output_1: f64,
    pub output_2: f64,
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ResolvedUltimateSmootherParams {
    pub period: f64,
}

fn format_number(number: f64) -> String {
    let normalized = if number == 0.0 { 0.0 } else { number };
    format!("{normalized}")
}

pub fn mnemonic(params: &UltimateSmootherParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    let period_text = format_number(params.period);
    format!("ulsm({period_text}{suffix})")
}

pub struct UltimateSmoother {
    line: LineIndicator,
    metadata: Metadata,
    parameters: ResolvedUltimateSmootherParams,
    c1: f64,
    c2: f64,
    c3: f64,
    samples_seen: usize,
    price_1: f64,
    price_2: f64,
    output_1: f64,
    output_2: f64,
    current_value: f64,
}

impl UltimateSmoother {
    pub fn new(params: &UltimateSmootherParams) -> Result<Self, String> {
        if !params.period.is_finite() || params.period < MIN_PERIOD {
            return Err(
                "invalid ultimate smoother parameters: period must be a finite real >= 1"
                    .to_string(),
            );
        }

        let angle = 2.0_f64.sqrt() * PI / params.period;
        let a1 = (-angle).exp();
        let b1 = 2.0 * a1 * angle.cos();
        let c2 = b1;
        let c3 = -a1 * a1;
        let c1 = (1.0 + c2 - c3) / 4.0;

        let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);

        let bar_func = bar_component_value(bar_comp);
        let quote_func = quote_component_value(quote_comp);
        let trade_func = trade_component_value(trade_comp);

        let mnemonic_text = mnemonic(params);
        let description_text = format!("Ultimate Smoother {mnemonic_text}");
        let metadata = build_metadata(
            Identifier::UltimateSmoother,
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
            parameters: ResolvedUltimateSmootherParams {
                period: params.period,
            },
            c1,
            c2,
            c3,
            samples_seen: 0,
            price_1: 0.0,
            price_2: 0.0,
            output_1: 0.0,
            output_2: 0.0,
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
        self.current_value = f64::NAN;
    }

    pub fn parameters(&self) -> ResolvedUltimateSmootherParams {
        self.parameters
    }

    pub fn period(&self) -> f64 {
        self.parameters.period
    }

    pub fn warmup_bars(&self) -> usize {
        0
    }

    pub fn samples_seen(&self) -> usize {
        self.samples_seen
    }

    pub fn value(&self) -> f64 {
        self.current_value
    }

    pub fn state(&self) -> UltimateSmootherState {
        UltimateSmootherState {
            accepted_samples: self.samples_seen,
            price_1: self.price_1,
            price_2: self.price_2,
            output_1: self.output_1,
            output_2: self.output_2,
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

        let candidate = if self.samples_seen < PASSTHROUGH_COUNT {
            sample
        } else {
            (1.0 - self.c1) * sample
                + (2.0 * self.c1 - self.c2) * self.price_1
                - (self.c1 + self.c3) * self.price_2
                + self.c2 * self.output_1
                + self.c3 * self.output_2
        };

        if !candidate.is_finite() {
            return Err("indicator arithmetic overflowed".to_string());
        }

        self.price_2 = self.price_1;
        self.price_1 = sample;
        self.output_2 = self.output_1;
        self.output_1 = candidate;
        self.samples_seen += 1;
        self.current_value = candidate;

        Ok(candidate)
    }

    pub fn update(&mut self, sample: f64) -> f64 {
        self.try_update(sample)
            .unwrap_or_else(|reason| panic!("UltimateSmoother::update failed: {reason}"))
    }
}

impl Indicator for UltimateSmoother {
    fn is_primed(&self) -> bool {
        self.samples_seen >= 1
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
    use crate::indicators::john_ehlers::ultimate_smoother::testdata as fixtures;
    use crate::indicators::john_ehlers::ultimate_smoother::testdata::testdata as inputs;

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
            ("p1", 1.0, fixtures::expected_p1),
            ("p2", 2.0, fixtures::expected_p2),
            ("p3", 3.0, fixtures::expected_p3),
            ("p5", 5.0, fixtures::expected_p5),
            ("p8", 8.0, fixtures::expected_p8),
            ("p10.5", 10.5, fixtures::expected_p10_5),
            ("p15", 15.0, fixtures::expected_p15),
            ("p20", 20.0, fixtures::expected_p20),
            ("p30", 30.0, fixtures::expected_p30),
            ("p40", 40.0, fixtures::expected_p40),
            ("p60", 60.0, fixtures::expected_p60),
            ("p252", 252.0, fixtures::expected_p252),
        ];

        for (label, period_value, expected_fn) in cases {
            let expected = expected_fn();
            assert_eq!(expected.len(), 252);

            let mut indicator = UltimateSmoother::new(&UltimateSmootherParams {
                period: *period_value,
                ..default_params()
            })
            .unwrap();
            assert_eq!(indicator.warmup_bars(), 0);
            assert!(!indicator.is_primed());
            assert!(indicator.value().is_nan());

            for (bar_index, &price) in close.iter().enumerate() {
                let actual = indicator.update(price);
                assert!(indicator.is_primed());
                assert_eq!(indicator.samples_seen(), bar_index + 1);
                if bar_index < PASSTHROUGH_COUNT {
                    assert_close_or_nan(
                        actual,
                        price,
                        EXACT_TOLERANCE,
                        &format!("{label} passthrough[{bar_index}]"),
                    );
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
        assert_eq!(mnemonic(&default_params()), "ulsm(20)");
        assert_eq!(
            mnemonic(&UltimateSmootherParams {
                period: 10.5,
                ..default_params()
            }),
            "ulsm(10.5)"
        );
        assert_eq!(
            mnemonic(&UltimateSmootherParams {
                period: 15.0,
                bar_component: Some(BarComponent::Open),
                ..default_params()
            }),
            "ulsm(15, o)"
        );
        assert_eq!(
            mnemonic(&UltimateSmootherParams {
                period: 15.0,
                quote_component: Some(QuoteComponent::Bid),
                ..default_params()
            }),
            "ulsm(15, b)"
        );
        assert_eq!(
            mnemonic(&UltimateSmootherParams {
                period: 15.0,
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "ulsm(15, v)"
        );
        assert_eq!(
            mnemonic(&UltimateSmootherParams {
                period: 15.0,
                bar_component: Some(BarComponent::Median),
                quote_component: Some(QuoteComponent::Bid),
                ..default_params()
            }),
            "ulsm(15, hl/2, b)"
        );
        assert_eq!(
            mnemonic(&UltimateSmootherParams {
                period: 15.0,
                bar_component: Some(BarComponent::Typical),
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "ulsm(15, hlc/3, v)"
        );
        assert_eq!(
            mnemonic(&UltimateSmootherParams {
                period: 15.0,
                quote_component: Some(QuoteComponent::Ask),
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "ulsm(15, a, v)"
        );
        assert_eq!(
            mnemonic(&UltimateSmootherParams {
                period: 15.0,
                bar_component: Some(BarComponent::Average),
                quote_component: Some(QuoteComponent::Ask),
                trade_component: Some(TradeComponent::Volume),
            }),
            "ulsm(15, ohlc/4, a, v)"
        );

        let indicator = UltimateSmoother::new_default().unwrap();
        let meta = indicator.metadata();
        assert_eq!(meta.identifier, Identifier::UltimateSmoother);
        assert_eq!(meta.mnemonic, "ulsm(20)");
        assert_eq!(meta.description, "Ultimate Smoother ulsm(20)");
        assert_eq!(meta.outputs.len(), 1);
        assert_eq!(meta.outputs[0].kind, UltimateSmootherOutput::Value as i32);
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);
        assert_eq!(meta.outputs[0].mnemonic, "ulsm(20)");

        let descriptor = descriptor_of(Identifier::UltimateSmoother).unwrap();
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

        let mut via_bar = UltimateSmoother::new(&UltimateSmootherParams {
            period: 20.0,
            bar_component: Some(BarComponent::Open),
            ..default_params()
        })
        .unwrap();
        let mut via_scalar = UltimateSmoother::new(&UltimateSmootherParams {
            period: 20.0,
            ..default_params()
        })
        .unwrap();
        let mut via_quote = UltimateSmoother::new(&UltimateSmootherParams {
            period: 20.0,
            quote_component: Some(QuoteComponent::Mid),
            ..default_params()
        })
        .unwrap();
        let mut via_trade = UltimateSmoother::new(&UltimateSmootherParams {
            period: 20.0,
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

            assert_close_or_nan(bar_out, scalar_out, EXACT_TOLERANCE, "bar vs scalar");
            assert_close_or_nan(quote_out, scalar_out, EXACT_TOLERANCE, "quote vs scalar");
            assert_close_or_nan(trade_out, scalar_out, EXACT_TOLERANCE, "trade vs scalar");
        }
    }

    #[test]
    fn test_constants_ramps_nan_inf_overflow_reset_and_validation() {
        let close = inputs::test_input();

        for period_value in [1.0, 2.0, 3.0, 5.0, 8.0, 10.5, 15.0, 20.0, 30.0, 40.0, 60.0, 252.0] {
            let mut const_ind = UltimateSmoother::new(&UltimateSmootherParams {
                period: period_value,
                ..default_params()
            })
            .unwrap();
            let mut ramp_ind = UltimateSmoother::new(&UltimateSmootherParams {
                period: period_value,
                ..default_params()
            })
            .unwrap();
            for step in 0..252 {
                assert_close_or_nan(const_ind.update(25.0), 25.0, 1e-9, "constant");
                let ramp_price = 10.0 + 0.75 * (step as f64);
                assert_close_or_nan(ramp_ind.update(ramp_price), ramp_price, 1e-8, "ramp");
            }
        }

        let mut subject = UltimateSmoother::new_default().unwrap();
        let mut clean = UltimateSmoother::new_default().unwrap();
        for bar_index in 0..40 {
            if bar_index == 0 || bar_index == 2 || bar_index == 12 {
                let before_state = subject.state();
                let nan_out = subject.update(f64::NAN);
                assert!(nan_out.is_nan());
                assert_eq!(subject.state(), before_state);
            }
            assert_close_or_nan(
                subject.update(close[bar_index]),
                clean.update(close[bar_index]),
                EXACT_TOLERANCE,
                &format!("nan skip[{bar_index}]"),
            );
        }

        let snapshot = subject.state();
        assert!(subject.try_update(f64::INFINITY).is_err());
        assert_eq!(subject.state(), snapshot);
        assert!(subject.try_update(f64::NEG_INFINITY).is_err());
        assert_eq!(subject.state(), snapshot);

        let mut overflow_ind = UltimateSmoother::new_default().unwrap();
        overflow_ind.update(1e308);
        overflow_ind.update(-1e308);
        overflow_ind.update(1e308);
        let overflow_before = overflow_ind.state();
        assert!(overflow_ind.try_update(-1e308).is_err());
        assert_eq!(overflow_ind.state(), overflow_before);

        subject.reset();
        let mut fresh = UltimateSmoother::new_default().unwrap();
        assert_eq!(subject.state(), fresh.state());
        assert!(!subject.is_primed());
        assert!(subject.value().is_nan());
        for (bar_index, &price) in close.iter().take(25).enumerate() {
            assert_close_or_nan(
                subject.update(price),
                fresh.update(price),
                EXACT_TOLERANCE,
                &format!("reset[{bar_index}]"),
            );
        }

        for bad in [
            UltimateSmootherParams {
                period: 0.999999,
                ..default_params()
            },
            UltimateSmootherParams {
                period: 0.0,
                ..default_params()
            },
            UltimateSmootherParams {
                period: -5.0,
                ..default_params()
            },
            UltimateSmootherParams {
                period: f64::NAN,
                ..default_params()
            },
            UltimateSmootherParams {
                period: f64::INFINITY,
                ..default_params()
            },
            UltimateSmootherParams {
                period: f64::NEG_INFINITY,
                ..default_params()
            },
        ] {
            assert!(UltimateSmoother::new(&bad).is_err());
        }
    }
}
