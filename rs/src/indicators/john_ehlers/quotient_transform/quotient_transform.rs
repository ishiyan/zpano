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

const HIGHPASS_PERIOD: f64 = 100.0;
const PEAK_DECAY: f64 = 0.991;
const MIN_LOWPASS_PERIOD: f64 = 2.0;
const WARMUP_BARS: usize = 4;
pub const DEFAULT_LOWPASS_PERIOD: f64 = 30.0;
pub const DEFAULT_K: f64 = 0.85;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum QuotientTransformOutput {
    Value = 1,
}

pub type OutputKind = QuotientTransformOutput;

impl QuotientTransformOutput {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Value => "value",
        }
    }
}

impl std::fmt::Display for QuotientTransformOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct QuotientTransformParams {
    pub lowpass_period: f64,
    pub k: f64,
    pub bar_component: Option<BarComponent>,
    pub quote_component: Option<QuoteComponent>,
    pub trade_component: Option<TradeComponent>,
}

pub type Params = QuotientTransformParams;

impl Default for QuotientTransformParams {
    fn default() -> Self {
        Self {
            lowpass_period: DEFAULT_LOWPASS_PERIOD,
            k: DEFAULT_K,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

pub fn default_params() -> QuotientTransformParams {
    QuotientTransformParams::default()
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct QuotientTransformState {
    pub samples_seen: usize,
    pub price1: f64,
    pub price2: f64,
    pub hp1: f64,
    pub hp2: f64,
    pub filt1: f64,
    pub filt2: f64,
    pub peak: f64,
    pub normalized: f64,
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ResolvedQuotientTransformParams {
    pub lowpass_period: f64,
    pub k: f64,
}

fn format_number(number: f64) -> String {
    let normalized = if number == 0.0 { 0.0 } else { number };
    format!("{normalized}")
}

pub fn quotient_transform(normalized_input: f64, k: f64) -> Result<f64, String> {
    if !k.is_finite() || k <= -1.0 || k >= 1.0 {
        return Err("k must be finite and strictly between -1 and 1".to_string());
    }
    let validated_k = if k == 0.0 { 0.0 } else { k };
    if normalized_input.is_nan() {
        return Ok(f64::NAN);
    }
    if !normalized_input.is_finite() || !(-1.0..=1.0).contains(&normalized_input) {
        return Err("normalized_input must be in [-1, 1] or NaN".to_string());
    }
    Ok((normalized_input + validated_k) / (validated_k * normalized_input + 1.0))
}

pub fn apply_quotient_transform(normalized_input: f64, k: f64) -> Result<f64, String> {
    quotient_transform(normalized_input, k)
}

pub fn mnemonic(params: &QuotientTransformParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    let lowpass_text = format_number(params.lowpass_period);
    let k_text = format_number(params.k);
    format!("quotr({lowpass_text}, {k_text}{suffix})")
}

pub struct QuotientTransform {
    line: LineIndicator,
    metadata: Metadata,
    parameters: ResolvedQuotientTransformParams,
    hp_gain: f64,
    hp_decay: f64,
    c1: f64,
    c2: f64,
    c3: f64,
    samples_seen: usize,
    price1: f64,
    price2: f64,
    hp1: f64,
    hp2: f64,
    filt1: f64,
    filt2: f64,
    peak: f64,
    normalized: f64,
    current_value: f64,
}

impl QuotientTransform {
    pub fn new(params: &QuotientTransformParams) -> Result<Self, String> {
        if !params.lowpass_period.is_finite() || params.lowpass_period < MIN_LOWPASS_PERIOD {
            return Err(
                "invalid quotient transform parameters: lowpass_period must be finite and at least 2 bars"
                    .to_string(),
            );
        }
        if !params.k.is_finite() || params.k <= -1.0 || params.k >= 1.0 {
            return Err(
                "invalid quotient transform parameters: k must be finite and strictly between -1 and 1"
                    .to_string(),
            );
        }

        let normalized_lowpass = if params.lowpass_period == 0.0 {
            0.0
        } else {
            params.lowpass_period
        };
        let normalized_k = if params.k == 0.0 { 0.0 } else { params.k };

        let hp_angle = 2.0_f64.sqrt() * PI / HIGHPASS_PERIOD;
        let tangent = (hp_angle / 2.0).tan();
        let alpha1 = 2.0 * tangent / (1.0 + tangent);
        let hp_gain = 1.0 - alpha1 / 2.0;
        let hp_decay = 1.0 - alpha1;

        let angle = 2.0_f64.sqrt() * PI / normalized_lowpass;
        let a1 = (-angle).exp();
        let c2 = 2.0 * a1 * angle.cos();
        let c3 = -a1 * a1;
        let c1 = 1.0 - c2 - c3;
        if !hp_gain.is_finite()
            || !hp_decay.is_finite()
            || !c1.is_finite()
            || !c2.is_finite()
            || !c3.is_finite()
        {
            return Err(
                "invalid quotient transform parameters: parameters must yield finite filter coefficients"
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
        let description_text = format!("Quotient Transform {mnemonic_text}");
        let metadata = build_metadata(
            Identifier::QuotientTransform,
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
            parameters: ResolvedQuotientTransformParams {
                lowpass_period: normalized_lowpass,
                k: normalized_k,
            },
            hp_gain,
            hp_decay,
            c1,
            c2,
            c3,
            samples_seen: 0,
            price1: 0.0,
            price2: 0.0,
            hp1: 0.0,
            hp2: 0.0,
            filt1: 0.0,
            filt2: 0.0,
            peak: 0.0,
            normalized: 0.0,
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
        self.price1 = 0.0;
        self.price2 = 0.0;
        self.hp1 = 0.0;
        self.hp2 = 0.0;
        self.filt1 = 0.0;
        self.filt2 = 0.0;
        self.peak = 0.0;
        self.normalized = 0.0;
        self.current_value = f64::NAN;
    }

    pub fn parameters(&self) -> ResolvedQuotientTransformParams {
        self.parameters
    }

    pub fn lowpass_period(&self) -> f64 {
        self.parameters.lowpass_period
    }

    pub fn k(&self) -> f64 {
        self.parameters.k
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

    pub fn state(&self) -> QuotientTransformState {
        QuotientTransformState {
            samples_seen: self.samples_seen,
            price1: self.price1,
            price2: self.price2,
            hp1: self.hp1,
            hp2: self.hp2,
            filt1: self.filt1,
            filt2: self.filt2,
            peak: self.peak,
            normalized: self.normalized,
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

        let mut hp = 0.0;
        let mut filt = 0.0;
        let mut peak = 0.0;
        let mut normalized = self.normalized;

        if self.samples_seen >= 2 {
            let second_difference = sample - 2.0 * self.price1 + self.price2;
            if !second_difference.is_finite() {
                return Err("second difference must be finite".to_string());
            }
            hp = self.hp_gain * self.hp_gain * second_difference
                + 2.0 * self.hp_decay * self.hp1
                - self.hp_decay * self.hp_decay * self.hp2;
            if !hp.is_finite() {
                return Err("highpass output must be finite".to_string());
            }

            let hp_sum = hp + self.hp1;
            if !hp_sum.is_finite() {
                return Err("highpass input sum must be finite".to_string());
            }
            filt = self.c1 * hp_sum / 2.0 + self.c2 * self.filt1 + self.c3 * self.filt2;
            if !filt.is_finite() {
                return Err("supersmoother output must be finite".to_string());
            }

            peak = (PEAK_DECAY * self.peak).max(filt.abs());
            if peak != 0.0 {
                normalized = filt / peak;
            }
        }

        let quotient = (normalized + self.parameters.k) / (self.parameters.k * normalized + 1.0);
        if !quotient.is_finite() {
            return Err("quotient output must be finite".to_string());
        }

        self.price2 = self.price1;
        self.price1 = sample;
        self.hp2 = self.hp1;
        self.hp1 = hp;
        self.filt2 = self.filt1;
        self.filt1 = filt;
        self.peak = peak;
        self.normalized = normalized;
        self.samples_seen += 1;

        if self.samples_seen > WARMUP_BARS {
            self.current_value = quotient;
            Ok(quotient)
        } else {
            self.current_value = f64::NAN;
            Ok(f64::NAN)
        }
    }

    pub fn update(&mut self, sample: f64) -> f64 {
        self.try_update(sample)
            .unwrap_or_else(|reason| panic!("QuotientTransform::update failed: {reason}"))
    }
}

impl Indicator for QuotientTransform {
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
    use crate::indicators::john_ehlers::quotient_transform::testdata;
    use crate::indicators::john_ehlers::quotient_transform::testdata::testdata as inputs;

    const FIXTURE_TOLERANCE: f64 = 5e-14;
    const EXACT_TOLERANCE: f64 = 1e-14;

    fn chronological_oracle(prices: &[f64], lowpass_period: f64, k_value: f64) -> Vec<f64> {
        let hp_angle = 2.0_f64.sqrt() * PI / 100.0;
        let alpha1 = (hp_angle.cos() + hp_angle.sin() - 1.0) / hp_angle.cos();
        let hp_gain = 1.0 - alpha1 / 2.0;
        let hp_decay = 1.0 - alpha1;

        let ss_angle = 2.0_f64.sqrt() * PI / lowpass_period;
        let a1 = (-ss_angle).exp();
        let c2 = 2.0 * a1 * ss_angle.cos();
        let c3 = -a1 * a1;
        let c1 = 1.0 - c2 - c3;

        let mut hp_series: Vec<f64> = vec![0.0; prices.len()];
        let mut filt_series: Vec<f64> = vec![0.0; prices.len()];
        let mut peak_series: Vec<f64> = vec![0.0; prices.len()];
        let mut norm_series: Vec<f64> = vec![0.0; prices.len()];
        let mut outputs: Vec<f64> = vec![f64::NAN; prices.len()];

        for bar_index in 0..prices.len() {
            if bar_index >= 2 {
                let second_difference =
                    prices[bar_index] - 2.0 * prices[bar_index - 1] + prices[bar_index - 2];
                hp_series[bar_index] = hp_gain * hp_gain * second_difference
                    + 2.0 * hp_decay * hp_series[bar_index - 1]
                    - hp_decay * hp_decay * hp_series[bar_index - 2];
                filt_series[bar_index] = c1 * (hp_series[bar_index] + hp_series[bar_index - 1])
                    / 2.0
                    + c2 * filt_series[bar_index - 1]
                    + c3 * filt_series[bar_index - 2];
                peak_series[bar_index] =
                    (0.991 * peak_series[bar_index - 1]).max(filt_series[bar_index].abs());
                norm_series[bar_index] = if peak_series[bar_index] != 0.0 {
                    filt_series[bar_index] / peak_series[bar_index]
                } else {
                    norm_series[bar_index - 1]
                };
            }
            if bar_index >= 4 {
                let x_value = norm_series[bar_index];
                outputs[bar_index] = (x_value + k_value) / (k_value * x_value + 1.0);
            }
        }
        outputs
    }

    fn assert_close_or_nan(actual: f64, expected: f64, tolerance: f64, label: &str) {
        if expected.is_nan() {
            assert!(actual.is_nan(), "{label}: expected NaN, got {actual}");
            return;
        }
        let scale = 1.0_f64.max(expected.abs());
        assert!(
            actual.is_finite() && (actual - expected).abs() <= tolerance * scale,
            "{label}: expected {expected:.17e}, got {actual:.17e} (diff {:.3e})",
            (actual - expected).abs()
        );
    }

    #[test]
    fn test_all_24_reference_fixtures_and_oracle() {
        let close = inputs::test_input();
        assert_eq!(close.len(), 252);

        let cases: [(&str, f64, f64, Vec<f64>); 24] = [
            ("LP30_Km0_999", 30.0, -0.999, testdata::expected_lp30_km0_999()),
            ("LP30_Km0_85", 30.0, -0.85, testdata::expected_lp30_km0_85()),
            ("LP30_Km0_4", 30.0, -0.4, testdata::expected_lp30_km0_4()),
            ("LP30_K0", 30.0, 0.0, testdata::expected_lp30_k0()),
            ("LP30_K0_4", 30.0, 0.4, testdata::expected_lp30_k0_4()),
            ("LP30_K0_8", 30.0, 0.8, testdata::expected_lp30_k0_8()),
            ("LP30_K0_85", 30.0, 0.85, testdata::expected_lp30_k0_85()),
            ("LP30_K0_9", 30.0, 0.9, testdata::expected_lp30_k0_9()),
            ("LP30_K0_999", 30.0, 0.999, testdata::expected_lp30_k0_999()),
            ("LP2_K0_85", 2.0, 0.85, testdata::expected_lp2_k0_85()),
            ("LP2_K0_4", 2.0, 0.4, testdata::expected_lp2_k0_4()),
            ("LP5_K0_85", 5.0, 0.85, testdata::expected_lp5_k0_85()),
            ("LP5_K0_4", 5.0, 0.4, testdata::expected_lp5_k0_4()),
            ("LP10_K0_85", 10.0, 0.85, testdata::expected_lp10_k0_85()),
            ("LP10_K0_4", 10.0, 0.4, testdata::expected_lp10_k0_4()),
            ("LP20_K0_85", 20.0, 0.85, testdata::expected_lp20_k0_85()),
            ("LP20_K0_4", 20.0, 0.4, testdata::expected_lp20_k0_4()),
            ("LP30_5_K0_85", 30.5, 0.85, testdata::expected_lp30_5_k0_85()),
            ("LP30_5_K0_4", 30.5, 0.4, testdata::expected_lp30_5_k0_4()),
            ("LP60_K0_85", 60.0, 0.85, testdata::expected_lp60_k0_85()),
            ("LP60_K0_4", 60.0, 0.4, testdata::expected_lp60_k0_4()),
            ("LP100_K0_85", 100.0, 0.85, testdata::expected_lp100_k0_85()),
            ("LP100_K0_4", 100.0, 0.4, testdata::expected_lp100_k0_4()),
            ("LP252_K0_85", 252.0, 0.85, testdata::expected_lp252_k0_85()),
        ];

        for (name, lowpass_period, k_value, expected) in cases {
            assert_eq!(expected.len(), 252);
            let mut ind = QuotientTransform::new(&QuotientTransformParams {
                lowpass_period,
                k: k_value,
                ..default_params()
            })
            .unwrap();
            assert_eq!(ind.warmup_bars(), 4);
            assert!(!ind.is_primed());
            assert!(ind.value().is_nan());

            let oracle = chronological_oracle(&close, lowpass_period, k_value);
            for (bar_index, price) in close.iter().copied().enumerate() {
                let actual = ind.update(price);
                assert_eq!(ind.is_primed(), bar_index >= 4);
                if bar_index >= 4 {
                    assert!((-1.0..=1.0).contains(&actual));
                }
                assert_close_or_nan(
                    actual,
                    expected[bar_index],
                    FIXTURE_TOLERANCE,
                    &format!("{name}[{bar_index}] fixture"),
                );
                assert_close_or_nan(
                    actual,
                    oracle[bar_index],
                    1e-11,
                    &format!("{name}[{bar_index}] oracle"),
                );
            }
        }
    }

    #[test]
    fn test_mnemonics_metadata_and_descriptor() {
        let cases = [
            (default_params(), "quotr(30, 0.85)"),
            (
                QuotientTransformParams {
                    lowpass_period: 30.0,
                    k: -0.0,
                    ..default_params()
                },
                "quotr(30, 0)",
            ),
            (
                QuotientTransformParams {
                    lowpass_period: 30.5,
                    k: -0.4,
                    ..default_params()
                },
                "quotr(30.5, -0.4)",
            ),
            (
                QuotientTransformParams {
                    bar_component: Some(DEFAULT_BAR_COMPONENT),
                    quote_component: Some(DEFAULT_QUOTE_COMPONENT),
                    trade_component: Some(DEFAULT_TRADE_COMPONENT),
                    ..default_params()
                },
                "quotr(30, 0.85)",
            ),
            (
                QuotientTransformParams {
                    bar_component: Some(BarComponent::Median),
                    ..default_params()
                },
                "quotr(30, 0.85, hl/2)",
            ),
            (
                QuotientTransformParams {
                    quote_component: Some(QuoteComponent::Bid),
                    ..default_params()
                },
                "quotr(30, 0.85, b)",
            ),
            (
                QuotientTransformParams {
                    trade_component: Some(TradeComponent::Volume),
                    ..default_params()
                },
                "quotr(30, 0.85, v)",
            ),
            (
                QuotientTransformParams {
                    bar_component: Some(BarComponent::Open),
                    quote_component: Some(QuoteComponent::Ask),
                    ..default_params()
                },
                "quotr(30, 0.85, o, a)",
            ),
            (
                QuotientTransformParams {
                    bar_component: Some(BarComponent::Typical),
                    trade_component: Some(TradeComponent::Volume),
                    ..default_params()
                },
                "quotr(30, 0.85, hlc/3, v)",
            ),
            (
                QuotientTransformParams {
                    quote_component: Some(QuoteComponent::Ask),
                    trade_component: Some(TradeComponent::Volume),
                    ..default_params()
                },
                "quotr(30, 0.85, a, v)",
            ),
            (
                QuotientTransformParams {
                    lowpass_period: 10.0,
                    k: -0.85,
                    bar_component: Some(BarComponent::Average),
                    quote_component: Some(QuoteComponent::Ask),
                    trade_component: Some(TradeComponent::Volume),
                },
                "quotr(10, -0.85, ohlc/4, a, v)",
            ),
        ];

        for (params, want) in cases {
            assert_eq!(mnemonic(&params), want);
            let ind = QuotientTransform::new(&params).unwrap();
            assert_eq!(ind.metadata().mnemonic, want);
        }

        let default_ind = QuotientTransform::new_default().unwrap();
        let meta = default_ind.metadata();
        assert_eq!(meta.identifier, Identifier::QuotientTransform);
        assert_eq!(meta.mnemonic, "quotr(30, 0.85)");
        assert_eq!(meta.description, "Quotient Transform quotr(30, 0.85)");
        assert_eq!(meta.outputs.len(), 1);
        assert_eq!(meta.outputs[0].kind, QuotientTransformOutput::Value as i32);
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);
        assert_eq!(meta.outputs[0].mnemonic, "quotr(30, 0.85)");
        assert_eq!(meta.outputs[0].description, "Quotient Transform quotr(30, 0.85)");

        let descriptor = descriptor_of(Identifier::QuotientTransform).unwrap();
        assert_eq!(descriptor.family, "John Ehlers");
        assert_eq!(descriptor.adaptivity, Adaptivity::Static);
        assert_eq!(descriptor.input_requirement, InputRequirement::ScalarInput);
        assert_eq!(descriptor.volume_usage, VolumeUsage::NoVolume);
        assert_eq!(descriptor.outputs.len(), 1);
        assert_eq!(descriptor.outputs[0].role, Role::BoundedOscillator);
        assert_eq!(descriptor.outputs[0].pane, Pane::Own);
    }

    #[test]
    fn test_entity_routing_parity() {
        let close = inputs::test_input();
        let high = inputs::test_high();
        let low = inputs::test_low();
        let open = inputs::test_open();
        let expected_default = testdata::expected_lp30_k0_85();

        let mut via_bar_close = QuotientTransform::new_default().unwrap();
        let mut via_bar_median = QuotientTransform::new(&QuotientTransformParams {
            bar_component: Some(BarComponent::Median),
            ..default_params()
        })
        .unwrap();
        let mut via_bar_median_ref = QuotientTransform::new_default().unwrap();
        let mut via_scalar = QuotientTransform::new_default().unwrap();
        let mut via_quote = QuotientTransform::new_default().unwrap();
        let mut via_trade = QuotientTransform::new_default().unwrap();

        for bar_index in 0..60 {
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
            let quote = Quote::new(timestamp, close_price - 0.5, close_price + 0.5, 10.0, 10.0);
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
                scalar_out,
                expected_default[bar_index],
                FIXTURE_TOLERANCE,
                "scalar",
            );
            assert_close_or_nan(bar_out, scalar_out, EXACT_TOLERANCE, "bar");
            assert_close_or_nan(quote_out, scalar_out, EXACT_TOLERANCE, "quote");
            assert_close_or_nan(trade_out, scalar_out, EXACT_TOLERANCE, "trade");

            let bar_med_out = via_bar_median.update_bar(&bar)[0]
                .downcast_ref::<Scalar>()
                .unwrap()
                .value;
            let direct_med = via_bar_median_ref.update(0.5 * (high_price + low_price));
            assert_close_or_nan(bar_med_out, direct_med, EXACT_TOLERANCE, "bar_median");
        }
    }

    #[test]
    fn test_helper_validation_nan_inf_reset_and_scale_invariance() {
        let close = inputs::test_input();
        let expected_default = testdata::expected_lp30_k0_85();

        let zero_k = QuotientTransform::new(&QuotientTransformParams {
            k: 0.0,
            ..default_params()
        })
        .unwrap();
        assert_eq!(zero_k.k(), 0.0);

        for bad_params in [
            QuotientTransformParams {
                lowpass_period: 0.0,
                ..default_params()
            },
            QuotientTransformParams {
                lowpass_period: 1.999999,
                ..default_params()
            },
            QuotientTransformParams {
                lowpass_period: -30.0,
                ..default_params()
            },
            QuotientTransformParams {
                lowpass_period: f64::NAN,
                ..default_params()
            },
            QuotientTransformParams {
                lowpass_period: f64::INFINITY,
                ..default_params()
            },
            QuotientTransformParams {
                k: -1.0,
                ..default_params()
            },
            QuotientTransformParams {
                k: 1.0,
                ..default_params()
            },
            QuotientTransformParams {
                k: 1.2,
                ..default_params()
            },
            QuotientTransformParams {
                k: f64::NAN,
                ..default_params()
            },
            QuotientTransformParams {
                k: f64::NEG_INFINITY,
                ..default_params()
            },
        ] {
            assert!(QuotientTransform::new(&bad_params).is_err());
        }

        for k_value in [-0.999, -0.85, -0.4, 0.0, 0.4, 0.85, 0.999] {
            assert_close_or_nan(
                quotient_transform(-1.0, k_value).unwrap(),
                -1.0,
                EXACT_TOLERANCE,
                "helper(-1)",
            );
            assert_close_or_nan(
                quotient_transform(0.0, k_value).unwrap(),
                k_value,
                EXACT_TOLERANCE,
                "helper(0)",
            );
            assert_close_or_nan(
                quotient_transform(1.0, k_value).unwrap(),
                1.0,
                EXACT_TOLERANCE,
                "helper(1)",
            );
        }
        assert!(quotient_transform(f64::NAN, 0.85).unwrap().is_nan());
        assert_close_or_nan(
            quotient_transform(-0.41, -0.85).unwrap(),
            -quotient_transform(0.41, 0.85).unwrap(),
            EXACT_TOLERANCE,
            "symmetry",
        );
        assert!(quotient_transform(-1.001, 0.85).is_err());
        assert!(quotient_transform(1.001, 0.85).is_err());
        assert!(quotient_transform(0.5, 1.0).is_err());
        assert!(quotient_transform(0.5, -1.0).is_err());

        let mut clean_ind = QuotientTransform::new_default().unwrap();
        let mut noisy_ind = QuotientTransform::new_default().unwrap();
        let mut scaled_ind = QuotientTransform::new_default().unwrap();

        for (bar_index, price) in close[0..80].iter().copied().enumerate() {
            if matches!(bar_index, 2 | 4 | 17 | 45) {
                let before_state = noisy_ind.state();
                assert!(noisy_ind.update(f64::NAN).is_nan());
                assert_eq!(noisy_ind.state(), before_state);
            }
            let snapshot = clean_ind.state();
            assert!(clean_ind.try_update(f64::INFINITY).is_err());
            assert!(clean_ind.try_update(f64::NEG_INFINITY).is_err());
            assert_eq!(clean_ind.state(), snapshot);

            let clean_value = clean_ind.update(price);
            let noisy_value = noisy_ind.update(price);
            let scaled_value = scaled_ind.update(price * 57.25);
            assert_close_or_nan(noisy_value, clean_value, EXACT_TOLERANCE, "nan_skip");
            assert_close_or_nan(scaled_value, clean_value, 1e-12, "scale");
        }

        clean_ind.reset();
        assert!(!clean_ind.is_primed());
        assert_eq!(clean_ind.samples_seen(), 0);
        assert!(clean_ind.value().is_nan());
        for (bar_index, price) in close[0..30].iter().copied().enumerate() {
            assert_close_or_nan(
                clean_ind.update(price),
                expected_default[bar_index],
                FIXTURE_TOLERANCE,
                "reset",
            );
        }
    }
}
