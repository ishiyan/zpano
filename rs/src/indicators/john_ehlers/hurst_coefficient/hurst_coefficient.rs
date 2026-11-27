use std::f64::consts::{LN_2, PI, SQRT_2};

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

const SQRT_TWO_PI: f64 = SQRT_2 * PI;
const LN_TWO: f64 = LN_2;
const MIN_SMOOTHING_PERIOD: f64 = 2.0;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum HurstCoefficientOutput {
    Value = 1,
}

pub type OutputKind = HurstCoefficientOutput;

impl HurstCoefficientOutput {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Value => "value",
        }
    }
}

impl std::fmt::Display for HurstCoefficientOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct HurstCoefficientParams {
    pub length: i32,
    pub smoothing_period: f64,
    pub bar_component: Option<BarComponent>,
    pub quote_component: Option<QuoteComponent>,
    pub trade_component: Option<TradeComponent>,
}

pub type Params = HurstCoefficientParams;

impl Default for HurstCoefficientParams {
    fn default() -> Self {
        Self {
            length: 30,
            smoothing_period: 20.0,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

pub fn default_params() -> HurstCoefficientParams {
    HurstCoefficientParams::default()
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct HurstCoefficientState {
    pub accepted_samples: usize,
    pub n1: f64,
    pub n2: f64,
    pub n3: f64,
    pub dimension: f64,
    pub hurst: f64,
    pub value: f64,
    pub dimension_updated: bool,
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ResolvedHurstCoefficientParams {
    pub length: usize,
    pub smoothing_period: f64,
}

pub fn format_number(number: f64) -> String {
    let normalized = if number == 0.0 { 0.0 } else { number };
    format!("{normalized}")
}

fn super_smoother_coefficients(smoothing_period: f64) -> Result<(f64, f64, f64), String> {
    let angle = SQRT_TWO_PI / smoothing_period;
    let a_factor = (-angle).exp();
    let c2 = 2.0 * a_factor * angle.cos();
    let c3 = -a_factor * a_factor;
    let c1 = 1.0 - c2 - c3;
    if !(a_factor > 0.0
        && a_factor < 1.0
        && c1 > 0.0
        && c1.is_finite()
        && c2.is_finite()
        && c3.is_finite())
    {
        return Err("smoothing period must yield resolvable stable coefficients".to_string());
    }
    Ok((c1, c2, c3))
}

pub fn mnemonic(params: &HurstCoefficientParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    let smoothing_text = format_number(params.smoothing_period);
    format!("hurst({}, {smoothing_text}{suffix})", params.length)
}

pub struct HurstCoefficient {
    line: LineIndicator,
    metadata: Metadata,
    parameters: ResolvedHurstCoefficientParams,
    half_length: usize,
    c1: f64,
    c2: f64,
    c3: f64,
    history: Vec<f64>,
    samples_seen: usize,
    n1: f64,
    n2: f64,
    n3: f64,
    dimension: f64,
    hurst: f64,
    y1: f64,
    y2: f64,
    dimension_updated: bool,
    current_value: f64,
}

impl HurstCoefficient {
    pub fn new(params: &HurstCoefficientParams) -> Result<Self, String> {
        if params.length < 2 || params.length % 2 != 0 {
            return Err(
                "invalid hurstCoefficient parameters: length must be an even integer >= 2"
                    .to_string(),
            );
        }
        if !params.smoothing_period.is_finite() || params.smoothing_period < MIN_SMOOTHING_PERIOD {
            return Err(
                "invalid hurstCoefficient parameters: smoothing_period must be a finite real >= 2"
                    .to_string(),
            );
        }

        let (c1, c2, c3) = super_smoother_coefficients(params.smoothing_period)
            .map_err(|reason| format!("invalid hurstCoefficient parameters: {reason}"))?;

        let window_length = params.length as usize;
        let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);

        let bar_func = bar_component_value(bar_comp);
        let quote_func = quote_component_value(quote_comp);
        let trade_func = trade_component_value(trade_comp);

        let mnemonic_text = mnemonic(params);
        let description_text = format!("Hurst Coefficient {mnemonic_text}");
        let metadata = build_metadata(
            Identifier::HurstCoefficient,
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
            parameters: ResolvedHurstCoefficientParams {
                length: window_length,
                smoothing_period: params.smoothing_period,
            },
            half_length: window_length / 2,
            c1,
            c2,
            c3,
            history: vec![0.0; window_length],
            samples_seen: 0,
            n1: 0.0,
            n2: 0.0,
            n3: 0.0,
            dimension: 0.0,
            hurst: 0.0,
            y1: 0.0,
            y2: 0.0,
            dimension_updated: false,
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
        self.history.fill(0.0);
        self.samples_seen = 0;
        self.n1 = 0.0;
        self.n2 = 0.0;
        self.n3 = 0.0;
        self.dimension = 0.0;
        self.hurst = 0.0;
        self.y1 = 0.0;
        self.y2 = 0.0;
        self.dimension_updated = false;
        self.current_value = f64::NAN;
    }

    pub fn parameters(&self) -> ResolvedHurstCoefficientParams {
        self.parameters
    }

    pub fn length(&self) -> usize {
        self.parameters.length
    }

    pub fn smoothing_period(&self) -> f64 {
        self.parameters.smoothing_period
    }

    pub fn warmup_bars(&self) -> usize {
        self.parameters.length
    }

    pub fn samples_seen(&self) -> usize {
        self.samples_seen
    }

    pub fn value(&self) -> f64 {
        self.current_value
    }

    pub fn state(&self) -> HurstCoefficientState {
        HurstCoefficientState {
            accepted_samples: self.samples_seen,
            n1: self.n1,
            n2: self.n2,
            n3: self.n3,
            dimension: self.dimension,
            hurst: self.hurst,
            value: self.y1,
            dimension_updated: self.dimension_updated,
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

        let window_length = self.parameters.length;
        let half = self.half_length;
        let half_float = half as f64;
        let full_float = window_length as f64;

        let mut recent_high = sample;
        let mut recent_low = sample;
        for index in 1..half {
            let entry = self.history[index - 1];
            if entry > recent_high {
                recent_high = entry;
            }
            if entry < recent_low {
                recent_low = entry;
            }
        }
        let n1 = (recent_high - recent_low) / half_float;

        let mut older_high = self.history[half - 1];
        let mut older_low = older_high;
        for index in (half + 1)..window_length {
            let entry = self.history[index - 1];
            if entry > older_high {
                older_high = entry;
            }
            if entry < older_low {
                older_low = entry;
            }
        }
        let n2 = (older_high - older_low) / half_float;

        let full_high = if older_high > recent_high {
            older_high
        } else {
            recent_high
        };
        let full_low = if older_low < recent_low {
            older_low
        } else {
            recent_low
        };
        let n3 = (full_high - full_low) / full_float;

        let mut dimension = self.dimension;
        let updated = n1 > 0.0 && n2 > 0.0 && n3 > 0.0;
        if updated {
            dimension = 0.5 * (((n1 + n2).ln() - n3.ln()) / LN_TWO + self.dimension);
        }
        let hurst = 2.0 - dimension;
        let candidate_value =
            self.c1 * (hurst + self.hurst) / 2.0 + self.c2 * self.y1 + self.c3 * self.y2;

        if !(n1.is_finite()
            && n2.is_finite()
            && n3.is_finite()
            && dimension.is_finite()
            && hurst.is_finite()
            && candidate_value.is_finite())
        {
            return Err("indicator arithmetic overflowed".to_string());
        }

        self.history.copy_within(0..(window_length - 1), 1);
        self.history[0] = sample;
        self.n1 = n1;
        self.n2 = n2;
        self.n3 = n3;
        self.dimension = dimension;
        self.hurst = hurst;
        self.dimension_updated = updated;
        self.y2 = self.y1;
        self.y1 = candidate_value;
        self.samples_seen += 1;

        if self.samples_seen > window_length {
            self.current_value = candidate_value;
            Ok(candidate_value)
        } else {
            self.current_value = f64::NAN;
            Ok(f64::NAN)
        }
    }

    pub fn update(&mut self, sample: f64) -> f64 {
        self.try_update(sample)
            .unwrap_or_else(|reason| panic!("HurstCoefficient::update failed: {reason}"))
    }
}

impl Indicator for HurstCoefficient {
    fn is_primed(&self) -> bool {
        self.samples_seen > self.parameters.length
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
    use crate::indicators::john_ehlers::hurst_coefficient::testdata as fixtures;
    use crate::indicators::john_ehlers::hurst_coefficient::testdata::testdata as inputs;

    const FIXTURE_TOLERANCE: f64 = 1e-13;
    const EXACT_TOLERANCE: f64 = 1e-14;

    fn assert_close_or_nan(actual: f64, expected: f64, tolerance: f64, context: &str) {
        if expected.is_nan() {
            assert!(actual.is_nan(), "{context}: expected NaN, got {actual}");
        } else {
            let scale = 1.0_f64.max(expected.abs());
            assert!(
                actual.is_finite() && (actual - expected).abs() <= tolerance * scale,
                "{context}: expected {expected}, got {actual} (diff {})",
                (actual - expected).abs()
            );
        }
    }

    #[test]
    fn test_reference_fixtures() {
        let close = inputs::test_input();
        assert_eq!(close.len(), 252);

        let cases: &[(&str, i32, f64, fn() -> Vec<f64>)] = &[
            ("L30_LP20", 30, 20.0, fixtures::expected_l30_lp20_value),
            ("L20_LP20", 20, 20.0, fixtures::expected_l20_lp20_value),
            ("L200_LP20", 200, 20.0, fixtures::expected_l200_lp20_value),
            ("L2_LP20", 2, 20.0, fixtures::expected_l2_lp20_value),
            ("L4_LP20", 4, 20.0, fixtures::expected_l4_lp20_value),
            ("L10_LP20", 10, 20.0, fixtures::expected_l10_lp20_value),
            ("L60_LP20", 60, 20.0, fixtures::expected_l60_lp20_value),
            ("L100_LP20", 100, 20.0, fixtures::expected_l100_lp20_value),
            ("L250_LP20", 250, 20.0, fixtures::expected_l250_lp20_value),
            ("L252_LP20", 252, 20.0, fixtures::expected_l252_lp20_value),
            ("L30_LP10", 30, 10.0, fixtures::expected_l30_lp10_value),
            ("L30_LP20_5", 30, 20.5, fixtures::expected_l30_lp20_5_value),
        ];

        for (label, length, smoothing_period, expected_fn) in cases {
            let expected = expected_fn();
            assert_eq!(expected.len(), 252);

            let mut indicator = HurstCoefficient::new(&HurstCoefficientParams {
                length: *length,
                smoothing_period: *smoothing_period,
                ..default_params()
            })
            .unwrap();
            let expected_warmup = *length as usize;
            assert_eq!(indicator.warmup_bars(), expected_warmup);
            assert!(!indicator.is_primed());
            assert!(indicator.value().is_nan());

            for (bar_index, price) in close.iter().copied().enumerate() {
                let actual = indicator.update(price);
                assert_eq!(
                    indicator.is_primed(),
                    bar_index >= expected_warmup,
                    "{label}[{bar_index}] primed"
                );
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
                    &format!("{label} value[{bar_index}]"),
                );
            }
            assert_eq!(indicator.samples_seen(), 252);
        }
    }

    #[test]
    fn test_mnemonics_metadata_and_descriptor() {
        assert_eq!(format_number(-0.0), "0");
        assert_eq!(HurstCoefficientOutput::Value.to_string(), "value");
        assert_eq!(mnemonic(&default_params()), "hurst(30, 20)");
        assert_eq!(
            mnemonic(&HurstCoefficientParams {
                length: 30,
                smoothing_period: 20.0,
                bar_component: Some(DEFAULT_BAR_COMPONENT),
                quote_component: Some(DEFAULT_QUOTE_COMPONENT),
                trade_component: Some(DEFAULT_TRADE_COMPONENT),
            }),
            "hurst(30, 20)"
        );
        assert_eq!(
            mnemonic(&HurstCoefficientParams {
                length: 30,
                smoothing_period: 20.5,
                ..default_params()
            }),
            "hurst(30, 20.5)"
        );
        assert_eq!(
            mnemonic(&HurstCoefficientParams {
                bar_component: Some(BarComponent::Median),
                ..default_params()
            }),
            "hurst(30, 20, hl/2)"
        );
        assert_eq!(
            mnemonic(&HurstCoefficientParams {
                quote_component: Some(QuoteComponent::Bid),
                ..default_params()
            }),
            "hurst(30, 20, b)"
        );
        assert_eq!(
            mnemonic(&HurstCoefficientParams {
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "hurst(30, 20, v)"
        );
        assert_eq!(
            mnemonic(&HurstCoefficientParams {
                bar_component: Some(BarComponent::Typical),
                quote_component: Some(QuoteComponent::Ask),
                ..default_params()
            }),
            "hurst(30, 20, hlc/3, a)"
        );
        assert_eq!(
            mnemonic(&HurstCoefficientParams {
                bar_component: Some(BarComponent::Open),
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "hurst(30, 20, o, v)"
        );
        assert_eq!(
            mnemonic(&HurstCoefficientParams {
                quote_component: Some(QuoteComponent::Weighted),
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "hurst(30, 20, (bbs+aas)/(bs+as), v)"
        );

        let indicator = HurstCoefficient::new_default().unwrap();
        assert_eq!(indicator.length(), 30);
        assert_eq!(indicator.smoothing_period(), 20.0);
        assert_eq!(indicator.mnemonic_str(), "hurst(30, 20)");
        let meta = indicator.metadata();
        assert_eq!(meta.identifier, Identifier::HurstCoefficient);
        assert_eq!(meta.mnemonic, "hurst(30, 20)");
        assert_eq!(meta.description, "Hurst Coefficient hurst(30, 20)");
        assert_eq!(meta.outputs.len(), 1);
        assert_eq!(meta.outputs[0].kind, HurstCoefficientOutput::Value as i32);
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);
        assert_eq!(meta.outputs[0].mnemonic, "hurst(30, 20)");

        let descriptor = descriptor_of(Identifier::HurstCoefficient).unwrap();
        assert_eq!(descriptor.family, "John Ehlers");
        assert_eq!(descriptor.adaptivity, Adaptivity::Static);
        assert_eq!(descriptor.input_requirement, InputRequirement::ScalarInput);
        assert_eq!(descriptor.volume_usage, VolumeUsage::NoVolume);
        assert_eq!(descriptor.outputs.len(), 1);
        assert_eq!(descriptor.outputs[0].role, Role::FractalDimension);
        assert_eq!(descriptor.outputs[0].pane, Pane::Own);
    }

    #[test]
    fn test_entity_adapters_match_scalar_stream() {
        let open = inputs::test_open();
        let high = inputs::test_high();
        let low = inputs::test_low();
        let close = inputs::test_input();

        let mut via_bar = HurstCoefficient::new(&HurstCoefficientParams {
            bar_component: Some(BarComponent::Open),
            ..default_params()
        })
        .unwrap();
        let mut via_scalar = HurstCoefficient::new_default().unwrap();
        let mut via_quote = HurstCoefficient::new(&HurstCoefficientParams {
            quote_component: Some(QuoteComponent::Mid),
            ..default_params()
        })
        .unwrap();
        let mut via_trade = HurstCoefficient::new(&HurstCoefficientParams {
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

        let mut normal_ind = HurstCoefficient::new_default().unwrap();
        let mut scaled_ind = HurstCoefficient::new_default().unwrap();
        let mut short_ind = HurstCoefficient::new(&HurstCoefficientParams {
            length: 2,
            smoothing_period: 20.0,
            ..default_params()
        })
        .unwrap();
        for (bar_index, price) in close.iter().copied().enumerate() {
            let normal_out = normal_ind.update(price);
            let scaled_out = scaled_ind.update(8.0 * price);
            short_ind.update(price);
            assert_close_or_nan(
                scaled_ind.state().value,
                normal_ind.state().value,
                1e-11,
                &format!("scale state {bar_index}"),
            );
            assert_close_or_nan(
                scaled_out,
                normal_out,
                1e-11,
                &format!("scale out {bar_index}"),
            );
        }
        assert_eq!(short_ind.state().dimension, 0.0);
        assert_eq!(short_ind.state().hurst, 2.0);

        let mut long_ind = HurstCoefficient::new(&HurstCoefficientParams {
            length: 252,
            smoothing_period: 20.0,
            ..default_params()
        })
        .unwrap();
        for price in close.iter().copied() {
            assert!(long_ind.update(price).is_nan());
        }
        assert!(!long_ind.is_primed());
        assert!(long_ind.update(108.0).is_finite());
        assert!(long_ind.is_primed());

        let mut subject = HurstCoefficient::new_default().unwrap();
        let mut clean = HurstCoefficient::new_default().unwrap();
        for bar_index in 0..60 {
            if matches!(bar_index, 0 | 15 | 30 | 45) {
                let before = subject.state();
                assert!(subject.update(f64::NAN).is_nan());
                assert_eq!(subject.state(), before);
            }
            assert_close_or_nan(
                subject.update(close[bar_index]),
                clean.update(close[bar_index]),
                EXACT_TOLERANCE,
                "nan skip",
            );
        }

        let snapshot = subject.state();
        assert!(subject.try_update(f64::INFINITY).is_err());
        assert_eq!(subject.state(), snapshot);

        let mut overflow_probe = HurstCoefficient::new_default().unwrap();
        let mut overflow_control = HurstCoefficient::new_default().unwrap();
        for price in close.iter().copied().take(60) {
            overflow_probe.update(price);
            overflow_control.update(price);
        }
        overflow_probe.update(1e308);
        overflow_control.update(1e308);
        let overflow_snapshot = overflow_probe.state();
        assert!(overflow_probe.try_update(-1e308).is_err());
        assert_eq!(overflow_probe.state(), overflow_snapshot);
        assert_close_or_nan(
            overflow_probe.update(close[60]),
            overflow_control.update(close[60]),
            EXACT_TOLERANCE,
            "post-overflow recovery",
        );

        subject.reset();
        let mut fresh = HurstCoefficient::new_default().unwrap();
        assert_eq!(subject.state(), fresh.state());
        assert!(!subject.is_primed());
        for price in close.iter().copied().take(45) {
            assert_close_or_nan(
                subject.update(price),
                fresh.update(price),
                EXACT_TOLERANCE,
                "post-reset",
            );
        }

        for bad in [
            HurstCoefficientParams { length: 0, ..default_params() },
            HurstCoefficientParams { length: 1, ..default_params() },
            HurstCoefficientParams { length: 3, ..default_params() },
            HurstCoefficientParams { length: -4, ..default_params() },
            HurstCoefficientParams { smoothing_period: 1.9, ..default_params() },
            HurstCoefficientParams { smoothing_period: 0.0, ..default_params() },
            HurstCoefficientParams { smoothing_period: -5.0, ..default_params() },
            HurstCoefficientParams { smoothing_period: f64::NAN, ..default_params() },
            HurstCoefficientParams { smoothing_period: f64::INFINITY, ..default_params() },
            HurstCoefficientParams { smoothing_period: 1e300, ..default_params() },
        ] {
            assert!(HurstCoefficient::new(&bad).is_err());
        }
    }
}
