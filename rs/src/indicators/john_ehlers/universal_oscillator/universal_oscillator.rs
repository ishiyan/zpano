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

const MIN_BAND_EDGE: f64 = 2.0;
const WARMUP_BARS: usize = 3;
const PEAK_DECAY: f64 = 0.991;
const INITIAL_PEAK: f64 = 0.0000001;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum UniversalOscillatorOutput {
    Value = 1,
}

pub type OutputKind = UniversalOscillatorOutput;

impl UniversalOscillatorOutput {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Value => "value",
        }
    }
}

impl std::fmt::Display for UniversalOscillatorOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct UniversalOscillatorParams {
    pub band_edge: f64,
    pub bar_component: Option<BarComponent>,
    pub quote_component: Option<QuoteComponent>,
    pub trade_component: Option<TradeComponent>,
}

pub type Params = UniversalOscillatorParams;

impl Default for UniversalOscillatorParams {
    fn default() -> Self {
        Self {
            band_edge: 20.0,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

pub fn default_params() -> UniversalOscillatorParams {
    UniversalOscillatorParams::default()
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct UniversalOscillatorState {
    pub accepted_samples: usize,
    pub price_1: f64,
    pub price_2: f64,
    pub white_1: f64,
    pub filt_1: f64,
    pub filt_2: f64,
    pub peak: f64,
    pub universal: f64,
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ResolvedUniversalOscillatorParams {
    pub band_edge: f64,
}

fn format_number(number: f64) -> String {
    let normalized = if number == 0.0 { 0.0 } else { number };
    format!("{normalized}")
}

pub fn mnemonic(params: &UniversalOscillatorParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    let band_edge_text = format_number(params.band_edge);
    format!("unosc({band_edge_text}{suffix})")
}

pub struct UniversalOscillator {
    line: LineIndicator,
    metadata: Metadata,
    parameters: ResolvedUniversalOscillatorParams,
    c1: f64,
    c2: f64,
    c3: f64,
    samples_seen: usize,
    price_1: f64,
    price_2: f64,
    white_1: f64,
    filt_1: f64,
    filt_2: f64,
    peak: f64,
    universal: f64,
    current_value: f64,
}

impl UniversalOscillator {
    pub fn new(params: &UniversalOscillatorParams) -> Result<Self, String> {
        if !params.band_edge.is_finite() || params.band_edge < MIN_BAND_EDGE {
            return Err(
                "invalid universal oscillator parameters: bandEdge must be a finite real >= 2"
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
                "invalid universal oscillator parameters: bandEdge must yield finite smoother coefficients"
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
        let description_text = format!("Universal Oscillator {mnemonic_text}");
        let metadata = build_metadata(
            Identifier::UniversalOscillator,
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
            parameters: ResolvedUniversalOscillatorParams {
                band_edge: params.band_edge,
            },
            c1,
            c2,
            c3,
            samples_seen: 0,
            price_1: 0.0,
            price_2: 0.0,
            white_1: 0.0,
            filt_1: 0.0,
            filt_2: 0.0,
            peak: 0.0,
            universal: 0.0,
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
        self.white_1 = 0.0;
        self.filt_1 = 0.0;
        self.filt_2 = 0.0;
        self.peak = 0.0;
        self.universal = 0.0;
        self.current_value = f64::NAN;
    }

    pub fn parameters(&self) -> ResolvedUniversalOscillatorParams {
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

    pub fn state(&self) -> UniversalOscillatorState {
        UniversalOscillatorState {
            accepted_samples: self.samples_seen,
            price_1: self.price_1,
            price_2: self.price_2,
            white_1: self.white_1,
            filt_1: self.filt_1,
            filt_2: self.filt_2,
            peak: self.peak,
            universal: self.universal,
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

        let mut white = 0.0;
        if self.samples_seen >= 2 {
            let difference = sample - self.price_2;
            if !difference.is_finite() {
                return Err("two-bar price difference must be finite".to_string());
            }
            white = difference / 2.0;
        }

        let mut filtered = 0.0;
        if self.samples_seen >= WARMUP_BARS {
            let white_sum = white + self.white_1;
            if !white_sum.is_finite() {
                return Err("whitened input sum must be finite".to_string());
            }
            filtered = self.c1 * white_sum / 2.0 + self.c2 * self.filt_1 + self.c3 * self.filt_2;
            if !filtered.is_finite() {
                return Err("indicator arithmetic overflowed".to_string());
            }
        }

        let mut next_peak = if self.samples_seen == 0 {
            INITIAL_PEAK
        } else {
            PEAK_DECAY * self.peak
        };
        if filtered.abs() > next_peak {
            next_peak = filtered.abs();
        }
        if !next_peak.is_finite() {
            return Err("indicator arithmetic overflowed".to_string());
        }

        let mut next_universal = self.universal;
        if next_peak != 0.0 {
            next_universal = filtered / next_peak;
            if !next_universal.is_finite() {
                return Err("indicator arithmetic overflowed".to_string());
            }
        }

        self.price_2 = self.price_1;
        self.price_1 = sample;
        self.white_1 = white;
        self.filt_2 = self.filt_1;
        self.filt_1 = filtered;
        self.peak = next_peak;
        self.universal = next_universal;
        self.samples_seen += 1;

        let published = if self.samples_seen > WARMUP_BARS {
            next_universal
        } else {
            f64::NAN
        };
        self.current_value = published;

        Ok(published)
    }

    pub fn update(&mut self, sample: f64) -> f64 {
        self.try_update(sample)
            .unwrap_or_else(|reason| panic!("UniversalOscillator::update failed: {reason}"))
    }
}

impl Indicator for UniversalOscillator {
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
    use crate::indicators::john_ehlers::universal_oscillator::testdata as fixtures;
    use crate::indicators::john_ehlers::universal_oscillator::testdata::testdata as inputs;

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

    #[test]
    fn test_reference_fixtures() {
        let close = inputs::test_input();
        assert_eq!(close.len(), 252);

        let cases: &[(&str, f64, fn() -> Vec<f64>)] = &[
            ("be2", 2.0, fixtures::expected_be2),
            ("be4", 4.0, fixtures::expected_be4),
            ("be5", 5.0, fixtures::expected_be5),
            ("be10", 10.0, fixtures::expected_be10),
            ("be20", 20.0, fixtures::expected_be20),
            ("be20.5", 20.5, fixtures::expected_be20_5),
            ("be30", 30.0, fixtures::expected_be30),
            ("be50", 50.0, fixtures::expected_be50),
            ("be100", 100.0, fixtures::expected_be100),
            ("be150", 150.0, fixtures::expected_be150),
            ("be200", 200.0, fixtures::expected_be200),
            ("be252", 252.0, fixtures::expected_be252),
        ];

        for (label, band_edge_value, expected_fn) in cases {
            let expected = expected_fn();
            assert_eq!(expected.len(), 252);

            let mut indicator = UniversalOscillator::new(&UniversalOscillatorParams {
                band_edge: *band_edge_value,
                ..default_params()
            })
            .unwrap();
            assert_eq!(indicator.warmup_bars(), 3);
            assert!(!indicator.is_primed());
            assert!(indicator.value().is_nan());

            for (bar_index, &price) in close.iter().enumerate() {
                let actual = indicator.update(price);
                assert_eq!(indicator.samples_seen(), bar_index + 1);
                if bar_index < 3 {
                    assert!(!indicator.is_primed(), "{label} unprimed[{bar_index}]");
                    assert!(actual.is_nan(), "{label} startup NaN[{bar_index}]");
                } else {
                    assert!(indicator.is_primed(), "{label} primed[{bar_index}]");
                    assert!((-1.0..=1.0).contains(&actual), "{label} bounds[{bar_index}]");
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
        assert_eq!(mnemonic(&default_params()), "unosc(20)");
        assert_eq!(
            mnemonic(&UniversalOscillatorParams {
                band_edge: 20.5,
                ..default_params()
            }),
            "unosc(20.5)"
        );
        assert_eq!(
            mnemonic(&UniversalOscillatorParams {
                band_edge: 30.0,
                bar_component: Some(BarComponent::Median),
                ..default_params()
            }),
            "unosc(30, hl/2)"
        );
        assert_eq!(
            mnemonic(&UniversalOscillatorParams {
                band_edge: 30.0,
                quote_component: Some(QuoteComponent::Bid),
                ..default_params()
            }),
            "unosc(30, b)"
        );
        assert_eq!(
            mnemonic(&UniversalOscillatorParams {
                band_edge: 30.0,
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "unosc(30, v)"
        );
        assert_eq!(
            mnemonic(&UniversalOscillatorParams {
                band_edge: 30.0,
                bar_component: Some(BarComponent::Typical),
                quote_component: Some(QuoteComponent::Ask),
                ..default_params()
            }),
            "unosc(30, hlc/3, a)"
        );
        assert_eq!(
            mnemonic(&UniversalOscillatorParams {
                band_edge: 30.0,
                bar_component: Some(BarComponent::Typical),
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "unosc(30, hlc/3, v)"
        );
        assert_eq!(
            mnemonic(&UniversalOscillatorParams {
                band_edge: 30.0,
                quote_component: Some(QuoteComponent::Ask),
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "unosc(30, a, v)"
        );
        assert_eq!(
            mnemonic(&UniversalOscillatorParams {
                band_edge: 30.0,
                bar_component: Some(BarComponent::Average),
                quote_component: Some(QuoteComponent::Ask),
                trade_component: Some(TradeComponent::Volume),
            }),
            "unosc(30, ohlc/4, a, v)"
        );

        let indicator = UniversalOscillator::new_default().unwrap();
        assert_eq!(indicator.band_edge(), 20.0);
        assert_eq!(indicator.mnemonic_str(), "unosc(20)");
        let meta = indicator.metadata();
        assert_eq!(meta.identifier, Identifier::UniversalOscillator);
        assert_eq!(meta.mnemonic, "unosc(20)");
        assert_eq!(meta.description, "Universal Oscillator unosc(20)");
        assert_eq!(meta.outputs.len(), 1);
        assert_eq!(meta.outputs[0].kind, UniversalOscillatorOutput::Value as i32);
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);
        assert_eq!(meta.outputs[0].mnemonic, "unosc(20)");
        assert_eq!(meta.outputs[0].description, "Universal Oscillator unosc(20)");
        assert_eq!(UniversalOscillatorOutput::Value.to_string(), "value");

        let descriptor = descriptor_of(Identifier::UniversalOscillator).unwrap();
        assert_eq!(descriptor.family, "John Ehlers");
        assert_eq!(descriptor.adaptivity, Adaptivity::Static);
        assert_eq!(descriptor.input_requirement, InputRequirement::ScalarInput);
        assert_eq!(descriptor.volume_usage, VolumeUsage::NoVolume);
        assert_eq!(descriptor.outputs.len(), 1);
        assert_eq!(descriptor.outputs[0].role, Role::BoundedOscillator);
        assert_eq!(descriptor.outputs[0].pane, Pane::Own);
        assert_eq!(descriptor.outputs[0].shape, Shape::Scalar);
    }

    #[test]
    fn test_entity_routing() {
        let open = inputs::test_open();
        let high = inputs::test_high();
        let low = inputs::test_low();
        let close = inputs::test_input();

        let mut via_bar = UniversalOscillator::new(&UniversalOscillatorParams {
            band_edge: 20.0,
            bar_component: Some(BarComponent::Open),
            ..default_params()
        })
        .unwrap();
        let mut via_scalar = UniversalOscillator::new_default().unwrap();
        let mut via_quote = UniversalOscillator::new_default().unwrap();
        let mut via_trade = UniversalOscillator::new_default().unwrap();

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
    fn test_startup_invariants_nan_overflow_reset_and_validation() {
        let close = inputs::test_input();

        let mut startup_ind = UniversalOscillator::new_default().unwrap();
        for bar_index in 0..3 {
            let out = startup_ind.update(close[bar_index]);
            assert!(out.is_nan());
            assert_eq!(startup_ind.state().filt_1, 0.0);
            let expected_peak = 1e-7 * 0.991_f64.powi(bar_index as i32);
            assert!((startup_ind.state().peak - expected_peak).abs() <= 1e-22);
        }
        let expected_white_bar_three = (close[2] - close[0]) / 2.0;
        assert_close_or_nan(
            startup_ind.state().white_1,
            expected_white_bar_three,
            EXACT_TOLERANCE,
            "bar 3 white",
        );
        assert!(startup_ind.update(close[3]).is_finite());
        assert!(startup_ind.is_primed());

        for band_edge_value in [2.0, 4.0, 5.0, 10.0, 20.0, 20.5, 30.0, 50.0, 100.0, 150.0, 200.0, 252.0] {
            let mut const_ind = UniversalOscillator::new(&UniversalOscillatorParams {
                band_edge: band_edge_value,
                ..default_params()
            })
            .unwrap();
            for step in 0..60 {
                let out = const_ind.update(100.0);
                if step < 3 {
                    assert!(out.is_nan());
                } else {
                    assert_eq!(out, 0.0);
                }
            }
        }

        let mut underflow_guard_ind = UniversalOscillator::new_default().unwrap();
        for step in 0..82_000 {
            let out = underflow_guard_ind.update(100.0);
            if step >= 3 {
                assert_eq!(out, 0.0);
            }
        }

        let mut base_ind = UniversalOscillator::new_default().unwrap();
        let mut shifted_ind = UniversalOscillator::new_default().unwrap();
        let mut negated_ind = UniversalOscillator::new_default().unwrap();
        for (bar_index, &price) in close.iter().enumerate() {
            let base_out = base_ind.update(price);
            let shifted_out = shifted_ind.update(price + 500.0);
            let negated_out = negated_ind.update(-price);
            assert_close_or_nan(shifted_out, base_out, 1e-11, &format!("shift[{bar_index}]"));
            assert_close_or_nan(
                negated_out,
                -base_out,
                EXACT_TOLERANCE,
                &format!("negated[{bar_index}]"),
            );
        }

        let mut subject = UniversalOscillator::new_default().unwrap();
        let mut clean = UniversalOscillator::new_default().unwrap();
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

        let mut diff_overflow = UniversalOscillator::new_default().unwrap();
        diff_overflow.update(1e308);
        diff_overflow.update(0.0);
        let diff_before = diff_overflow.state();
        assert!(diff_overflow.try_update(-1e308).is_err());
        assert_eq!(diff_overflow.state(), diff_before);

        subject.reset();
        let mut fresh = UniversalOscillator::new_default().unwrap();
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
            UniversalOscillatorParams {
                band_edge: 1.999999,
                ..default_params()
            },
            UniversalOscillatorParams {
                band_edge: 1.0,
                ..default_params()
            },
            UniversalOscillatorParams {
                band_edge: 0.0,
                ..default_params()
            },
            UniversalOscillatorParams {
                band_edge: -10.0,
                ..default_params()
            },
            UniversalOscillatorParams {
                band_edge: f64::NAN,
                ..default_params()
            },
            UniversalOscillatorParams {
                band_edge: f64::INFINITY,
                ..default_params()
            },
            UniversalOscillatorParams {
                band_edge: f64::NEG_INFINITY,
                ..default_params()
            },
        ] {
            assert!(UniversalOscillator::new(&bad).is_err());
        }
    }
}
