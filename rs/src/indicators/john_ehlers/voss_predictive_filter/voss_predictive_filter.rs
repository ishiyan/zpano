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
use crate::indicators::core::metadata::Metadata;

const DEG_TO_RAD: f64 = PI / 180.0;
const WARMUP_BARS: usize = 5;
const MAX_PREDICT_BARS: i32 = 1_000_000;

/// Enumerates the two scalar outputs of Ehlers' Voss Predictive Filter (`VOSS`) indicator.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum VossPredictiveFilterOutput {
    /// Extrapolated forward-predicting Voss filter output.
    Voss = 1,
    /// Companion two-pole zero-mean bandpass filter output.
    Bandpass = 2,
}

impl VossPredictiveFilterOutput {
    /// Returns the camelCase output name matching Go's JSON representation.
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Voss => "voss",
            Self::Bandpass => "bandpass",
        }
    }
}

impl std::fmt::Display for VossPredictiveFilterOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

/// Parameters for Ehlers' Voss Predictive Filter (`VOSS`) indicator.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct VossPredictiveFilterParams {
    /// Bandpass center cycle period in bars (`>= 3`). Default is `20`.
    pub period: i32,
    /// Nominal forward prediction horizon in bars (`>= 0`; `order = 3 * predict`). Default is `3`.
    pub predict: i32,
    /// Fractional bandpass width satisfying `0.0 < bandwidth < period / 4.0`. Default is `0.25`.
    pub bandwidth: f64,
    /// Bar component to extract (`None` defaults to `Close` and is omitted from the mnemonic).
    pub bar_component: Option<BarComponent>,
    /// Quote component to extract (`None` defaults to `Mid` and is omitted from the mnemonic).
    pub quote_component: Option<QuoteComponent>,
    /// Trade component to extract (`None` defaults to `Price` and is omitted from the mnemonic).
    pub trade_component: Option<TradeComponent>,
}

pub type Params = VossPredictiveFilterParams;

impl Default for VossPredictiveFilterParams {
    fn default() -> Self {
        Self {
            period: 20,
            predict: 3,
            bandwidth: 0.25,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Returns Ehlers' August 2019 TASC default parameters (`period = 20, predict = 3, bandwidth = 0.25`).
pub fn default_params() -> VossPredictiveFilterParams {
    VossPredictiveFilterParams::default()
}

/// Formats a float parameter cleanly for mnemonics without `-0`.
pub fn format_number(number: f64) -> String {
    let normalized = if number == 0.0 { 0.0 } else { number };
    format!("{normalized}")
}

fn format_mnemonic(prefix: &str, params: &VossPredictiveFilterParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let comp_suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    let bandwidth_text = format_number(params.bandwidth);
    format!(
        "{prefix}({}, {}, {bandwidth_text}{comp_suffix})",
        params.period, params.predict
    )
}

/// Builds the primary Voss predictor mnemonic for `VossPredictiveFilter`.
pub fn mnemonic(params: &VossPredictiveFilterParams) -> String {
    format_mnemonic("voss", params)
}

/// Builds the companion bandpass filter mnemonic for `VossPredictiveFilter`.
pub fn bandpass_mnemonic(params: &VossPredictiveFilterParams) -> String {
    format_mnemonic("voss-bpf", params)
}

/// Two scalar outputs returned by `VossPredictiveFilter::update`.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct VossPredictiveFilterResult {
    pub voss: f64,
    pub bandpass: f64,
}

/// Immutable snapshot of committed internal `VossPredictiveFilter` state.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct VossPredictiveFilterState {
    pub accepted_samples: usize,
    pub voss: f64,
    pub bandpass: f64,
}

/// Validated numeric parameters for `VossPredictiveFilter`.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ResolvedVossPredictiveFilterParams {
    pub period: usize,
    pub predict: usize,
    pub bandwidth: f64,
}

fn unavailable_output() -> VossPredictiveFilterResult {
    VossPredictiveFilterResult {
        voss: f64::NAN,
        bandpass: f64::NAN,
    }
}

/// Ehlers' August 2019 Voss Predictive Filter (`VOSS`) streaming indicator.
pub struct VossPredictiveFilter {
    resolved: ResolvedVossPredictiveFilterParams,
    order_count: usize,
    f1: f64,
    s1: f64,
    gain: f64,
    feedback_weights: Vec<f64>,
    voss_ring: Vec<f64>,
    voss_head: usize,
    sample_count: usize,
    price_lag_one: f64,
    price_lag_two: f64,
    filter_lag_one: f64,
    filter_lag_two: f64,
    last_output: VossPredictiveFilterResult,
    bar_func: fn(&Bar) -> f64,
    quote_func: fn(&Quote) -> f64,
    trade_func: fn(&Trade) -> f64,
    metadata: Metadata,
}

impl VossPredictiveFilter {
    /// Creates an instance from validated parameters, returning an error message if invalid.
    pub fn new(params: &VossPredictiveFilterParams) -> Result<Self, String> {
        if params.period < 3 {
            return Err("period must be an integer >= 3".to_string());
        }
        if params.predict < 0 || params.predict > MAX_PREDICT_BARS {
            return Err(format!(
                "predict must be an integer in [0, {MAX_PREDICT_BARS}]"
            ));
        }

        let period_usize = params.period as usize;
        let predict_usize = params.predict as usize;
        let period_float = period_usize as f64;
        if !params.bandwidth.is_finite()
            || !(params.bandwidth > 0.0 && params.bandwidth < period_float / 4.0)
        {
            return Err("bandwidth must be finite with 0 < bandwidth < period/4".to_string());
        }

        let f1 = ((360.0 / period_float) * DEG_TO_RAD).cos();
        let g1 = (((params.bandwidth * 360.0) / period_float) * DEG_TO_RAD).cos();
        if !(g1 > 0.0 && g1 < 1.0) {
            return Err(
                "parameters must produce numerically resolvable stable coefficients".to_string(),
            );
        }
        let radicand = 1.0 / (g1 * g1) - 1.0;
        if !radicand.is_finite() || radicand < 0.0 {
            return Err(
                "parameters must produce numerically resolvable stable coefficients".to_string(),
            );
        }
        let s1 = 1.0 / g1 - radicand.sqrt();
        if !(s1 > 0.0 && s1 < 1.0) || !(f1 > -1.0 && f1 < 1.0) {
            return Err(
                "parameters must produce numerically resolvable stable coefficients".to_string(),
            );
        }

        let order_count = 3 * predict_usize;
        let order_float = order_count as f64;
        let mut feedback_weights = Vec::with_capacity(order_count);
        for count in 0..order_count {
            feedback_weights.push(((count as f64) + 1.0) / order_float);
        }
        let gain = (3.0 + order_float) / 2.0;

        let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);

        let primary_mnemonic = mnemonic(params);
        let primary_description = format!("Voss predictive filter {primary_mnemonic}");
        let companion_mnemonic = bandpass_mnemonic(params);
        let companion_description = format!("Voss predictive filter bandpass {companion_mnemonic}");

        let metadata = build_metadata(
            Identifier::VossPredictiveFilter,
            &primary_mnemonic,
            &primary_description,
            &[
                OutputText {
                    mnemonic: primary_mnemonic.clone(),
                    description: primary_description.clone(),
                },
                OutputText {
                    mnemonic: companion_mnemonic,
                    description: companion_description,
                },
            ],
        );

        Ok(Self {
            resolved: ResolvedVossPredictiveFilterParams {
                period: period_usize,
                predict: predict_usize,
                bandwidth: params.bandwidth,
            },
            order_count,
            f1,
            s1,
            gain,
            feedback_weights,
            voss_ring: vec![0.0; order_count],
            voss_head: 0,
            sample_count: 0,
            price_lag_one: 0.0,
            price_lag_two: 0.0,
            filter_lag_one: 0.0,
            filter_lag_two: 0.0,
            last_output: unavailable_output(),
            bar_func: bar_component_value(bar_comp),
            quote_func: quote_component_value(quote_comp),
            trade_func: trade_component_value(trade_comp),
            metadata,
        })
    }

    /// Creates an instance with August 2019 TASC default parameters.
    pub fn new_default() -> Result<Self, String> {
        Self::new(&default_params())
    }

    /// Creates an instance from `params`, panicking if validation fails.
    pub fn create(params: VossPredictiveFilterParams) -> Self {
        Self::new(&params)
            .unwrap_or_else(|err| panic!("VossPredictiveFilter::create failed: {err}"))
    }

    /// Clears price/filter lags, predictor ring history, and five-bar priming state.
    pub fn reset(&mut self) {
        self.voss_ring.fill(0.0);
        self.voss_head = 0;
        self.sample_count = 0;
        self.price_lag_one = 0.0;
        self.price_lag_two = 0.0;
        self.filter_lag_one = 0.0;
        self.filter_lag_two = 0.0;
        self.last_output = unavailable_output();
    }

    pub fn parameters(&self) -> ResolvedVossPredictiveFilterParams {
        self.resolved
    }

    pub fn period(&self) -> usize {
        self.resolved.period
    }

    pub fn predict(&self) -> usize {
        self.resolved.predict
    }

    pub fn bandwidth(&self) -> f64 {
        self.resolved.bandwidth
    }

    pub fn order(&self) -> usize {
        self.order_count
    }

    pub fn warmup_bars(&self) -> usize {
        WARMUP_BARS
    }

    pub fn samples_seen(&self) -> usize {
        self.sample_count
    }

    pub fn voss(&self) -> f64 {
        self.last_output.voss
    }

    pub fn bandpass(&self) -> f64 {
        self.last_output.bandpass
    }

    pub fn output(&self) -> VossPredictiveFilterResult {
        self.last_output
    }

    pub fn state(&self) -> VossPredictiveFilterState {
        VossPredictiveFilterState {
            accepted_samples: self.sample_count,
            voss: self.last_output.voss,
            bandpass: self.last_output.bandpass,
        }
    }

    /// Consumes one scalar sample and returns the two outputs or an error on invalid/overflowing arithmetic.
    pub fn try_update(&mut self, sample: f64) -> Result<VossPredictiveFilterResult, String> {
        if sample.is_infinite() {
            return Err("sample must be finite or NaN".to_string());
        }
        if sample.is_nan() {
            return Ok(unavailable_output());
        }

        let current_bar = self.sample_count + 1;
        let bandpass_value = if current_bar <= WARMUP_BARS {
            0.0
        } else {
            let difference = sample - self.price_lag_two;
            let filtered = 0.5 * (1.0 - self.s1) * difference
                + self.f1 * (1.0 + self.s1) * self.filter_lag_one
                - self.s1 * self.filter_lag_two;
            if !difference.is_finite() || !filtered.is_finite() {
                return Err("bandpass arithmetic must remain finite".to_string());
            }
            filtered
        };

        let mut sum_c = 0.0;
        let order_count = self.order_count;
        if order_count > 0 {
            let head = self.voss_head;
            for count in 0..order_count {
                sum_c += self.feedback_weights[count] * self.voss_ring[(head + count) % order_count];
            }
        }

        let voss_value = self.gain * bandpass_value - sum_c;
        if !sum_c.is_finite() || !voss_value.is_finite() {
            return Err("predictor arithmetic must remain finite".to_string());
        }

        self.price_lag_two = self.price_lag_one;
        self.price_lag_one = sample;
        self.filter_lag_two = self.filter_lag_one;
        self.filter_lag_one = bandpass_value;
        if order_count > 0 {
            self.voss_ring[self.voss_head] = voss_value;
            self.voss_head = (self.voss_head + 1) % order_count;
        }
        self.sample_count = current_bar;

        self.last_output = if current_bar > WARMUP_BARS {
            VossPredictiveFilterResult {
                voss: voss_value,
                bandpass: bandpass_value,
            }
        } else {
            unavailable_output()
        };
        Ok(self.last_output)
    }

    /// Consumes one scalar sample and returns the two outputs, panicking on `±Inf` or numerical overflow.
    pub fn update(&mut self, sample: f64) -> VossPredictiveFilterResult {
        self.try_update(sample)
            .unwrap_or_else(|err| panic!("VossPredictiveFilter::update failed: {err}"))
    }

    fn wrap_entity(time: i64, computed: VossPredictiveFilterResult) -> Output {
        vec![
            Box::new(Scalar {
                time,
                value: computed.voss,
            }),
            Box::new(Scalar {
                time,
                value: computed.bandpass,
            }),
        ]
    }
}

impl Indicator for VossPredictiveFilter {
    fn is_primed(&self) -> bool {
        self.sample_count > WARMUP_BARS
    }

    fn metadata(&self) -> Metadata {
        self.metadata.clone()
    }

    fn update_scalar(&mut self, sample: &Scalar) -> Output {
        let computed = self.update(sample.value);
        Self::wrap_entity(sample.time, computed)
    }

    fn update_bar(&mut self, sample: &Bar) -> Output {
        let extracted = (self.bar_func)(sample);
        let computed = self.update(extracted);
        Self::wrap_entity(sample.time, computed)
    }

    fn update_quote(&mut self, sample: &Quote) -> Output {
        let extracted = (self.quote_func)(sample);
        let computed = self.update(extracted);
        Self::wrap_entity(sample.time, computed)
    }

    fn update_trade(&mut self, sample: &Trade) -> Output {
        let extracted = (self.trade_func)(sample);
        let computed = self.update(extracted);
        Self::wrap_entity(sample.time, computed)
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
    use crate::indicators::john_ehlers::voss_predictive_filter::testdata::testdata as fixtures;

    const FIXTURE_TOLERANCE: f64 = 1e-13;

    fn assert_close_or_nan(actual: f64, expected: f64, bar_index: usize, label: &str) {
        if expected.is_nan() {
            assert!(
                actual.is_nan(),
                "{label} bar {bar_index}: expected NaN, got {actual}"
            );
            return;
        }
        assert!(
            !actual.is_nan(),
            "{label} bar {bar_index}: expected {expected}, got NaN"
        );
        let allowed = FIXTURE_TOLERANCE.max(FIXTURE_TOLERANCE * expected.abs());
        assert!(
            (actual - expected).abs() <= allowed,
            "{label} bar {bar_index}: expected {expected}, got {actual}, diff {}",
            (actual - expected).abs()
        );
    }

    #[test]
    fn test_voss_predictive_filter_all_twenty_reference_cases() {
        let input_close = fixtures::test_input();
        assert_eq!(input_close.len(), 252);

        let cases: Vec<(i32, i32, f64, Vec<f64>, Vec<f64>)> = vec![
            (20, 3, 0.25, fixtures::expected_p20_pr3_b0_25_voss(), fixtures::expected_p20_pr3_b0_25_bpf()),
            (20, 1, 0.25, fixtures::expected_p20_pr1_b0_25_voss(), fixtures::expected_p20_pr1_b0_25_bpf()),
            (20, 2, 0.25, fixtures::expected_p20_pr2_b0_25_voss(), fixtures::expected_p20_pr2_b0_25_bpf()),
            (10, 1, 0.25, fixtures::expected_p10_pr1_b0_25_voss(), fixtures::expected_p10_pr1_b0_25_bpf()),
            (10, 3, 0.25, fixtures::expected_p10_pr3_b0_25_voss(), fixtures::expected_p10_pr3_b0_25_bpf()),
            (14, 1, 0.25, fixtures::expected_p14_pr1_b0_25_voss(), fixtures::expected_p14_pr1_b0_25_bpf()),
            (14, 3, 0.25, fixtures::expected_p14_pr3_b0_25_voss(), fixtures::expected_p14_pr3_b0_25_bpf()),
            (30, 1, 0.25, fixtures::expected_p30_pr1_b0_25_voss(), fixtures::expected_p30_pr1_b0_25_bpf()),
            (30, 3, 0.25, fixtures::expected_p30_pr3_b0_25_voss(), fixtures::expected_p30_pr3_b0_25_bpf()),
            (48, 1, 0.25, fixtures::expected_p48_pr1_b0_25_voss(), fixtures::expected_p48_pr1_b0_25_bpf()),
            (48, 3, 0.25, fixtures::expected_p48_pr3_b0_25_voss(), fixtures::expected_p48_pr3_b0_25_bpf()),
            (3, 1, 0.25, fixtures::expected_p3_pr1_b0_25_voss(), fixtures::expected_p3_pr1_b0_25_bpf()),
            (20, 3, 0.1, fixtures::expected_p20_pr3_b0_1_voss(), fixtures::expected_p20_pr3_b0_1_bpf()),
            (20, 3, 0.5, fixtures::expected_p20_pr3_b0_5_voss(), fixtures::expected_p20_pr3_b0_5_bpf()),
            (20, 3, 0.7, fixtures::expected_p20_pr3_b0_7_voss(), fixtures::expected_p20_pr3_b0_7_bpf()),
            (20, 0, 0.25, fixtures::expected_p20_pr0_b0_25_voss(), fixtures::expected_p20_pr0_b0_25_bpf()),
            (20, 4, 0.25, fixtures::expected_p20_pr4_b0_25_voss(), fixtures::expected_p20_pr4_b0_25_bpf()),
            (20, 8, 0.25, fixtures::expected_p20_pr8_b0_25_voss(), fixtures::expected_p20_pr8_b0_25_bpf()),
            (126, 3, 0.25, fixtures::expected_p126_pr3_b0_25_voss(), fixtures::expected_p126_pr3_b0_25_bpf()),
            (252, 3, 0.25, fixtures::expected_p252_pr3_b0_25_voss(), fixtures::expected_p252_pr3_b0_25_bpf()),
        ];
        assert_eq!(cases.len(), 20);

        for (period, predict, bandwidth, expected_voss, expected_bpf) in cases {
            let mut indicator = VossPredictiveFilter::new(&VossPredictiveFilterParams {
                period,
                predict,
                bandwidth,
                ..Default::default()
            })
            .unwrap();
            assert_eq!(indicator.warmup_bars(), 5);
            assert_eq!(indicator.order(), 3 * (predict as usize));

            for (bar_index, &close_price) in input_close.iter().enumerate() {
                let computed = indicator.update(close_price);
                assert_eq!(indicator.is_primed(), bar_index >= 5);
                assert_close_or_nan(computed.voss, expected_voss[bar_index], bar_index, "voss");
                assert_close_or_nan(
                    computed.bandpass,
                    expected_bpf[bar_index],
                    bar_index,
                    "bandpass",
                );
                assert_close_or_nan(
                    indicator.voss(),
                    expected_voss[bar_index],
                    bar_index,
                    "getter.voss",
                );
                assert_close_or_nan(
                    indicator.bandpass(),
                    expected_bpf[bar_index],
                    bar_index,
                    "getter.bandpass",
                );
            }
        }
    }

    #[test]
    fn test_voss_predictive_filter_mnemonics_metadata_and_descriptor() {
        assert_eq!(format_number(-0.0), "0");
        assert_eq!(VossPredictiveFilterOutput::Voss.as_str(), "voss");
        assert_eq!(VossPredictiveFilterOutput::Bandpass.as_str(), "bandpass");
        assert_eq!(mnemonic(&default_params()), "voss(20, 3, 0.25)");
        assert_eq!(bandpass_mnemonic(&default_params()), "voss-bpf(20, 3, 0.25)");

        assert_eq!(
            mnemonic(&VossPredictiveFilterParams {
                bar_component: Some(BarComponent::Median),
                ..Default::default()
            }),
            "voss(20, 3, 0.25, hl/2)"
        );
        assert_eq!(
            mnemonic(&VossPredictiveFilterParams {
                quote_component: Some(QuoteComponent::Bid),
                ..Default::default()
            }),
            "voss(20, 3, 0.25, b)"
        );
        assert_eq!(
            mnemonic(&VossPredictiveFilterParams {
                trade_component: Some(TradeComponent::Volume),
                ..Default::default()
            }),
            "voss(20, 3, 0.25, v)"
        );
        assert_eq!(
            mnemonic(&VossPredictiveFilterParams {
                bar_component: Some(BarComponent::Median),
                quote_component: Some(QuoteComponent::Bid),
                ..Default::default()
            }),
            "voss(20, 3, 0.25, hl/2, b)"
        );
        assert_eq!(
            mnemonic(&VossPredictiveFilterParams {
                bar_component: Some(BarComponent::Median),
                trade_component: Some(TradeComponent::Volume),
                ..Default::default()
            }),
            "voss(20, 3, 0.25, hl/2, v)"
        );
        assert_eq!(
            mnemonic(&VossPredictiveFilterParams {
                period: 14,
                predict: 1,
                bandwidth: 0.5,
                quote_component: Some(QuoteComponent::Bid),
                trade_component: Some(TradeComponent::Volume),
                ..Default::default()
            }),
            "voss(14, 1, 0.5, b, v)"
        );
        assert_eq!(
            bandpass_mnemonic(&VossPredictiveFilterParams {
                period: 14,
                predict: 1,
                bandwidth: 0.5,
                bar_component: Some(BarComponent::Typical),
                quote_component: Some(QuoteComponent::Ask),
                trade_component: Some(TradeComponent::Volume),
            }),
            "voss-bpf(14, 1, 0.5, hlc/3, a, v)"
        );

        let indicator = VossPredictiveFilter::new_default().unwrap();
        let meta = indicator.metadata();
        assert_eq!(meta.identifier, Identifier::VossPredictiveFilter);
        assert_eq!(meta.mnemonic, "voss(20, 3, 0.25)");
        assert_eq!(meta.description, "Voss predictive filter voss(20, 3, 0.25)");
        assert_eq!(meta.outputs.len(), 2);
        assert_eq!(meta.outputs[0].kind, VossPredictiveFilterOutput::Voss as i32);
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);
        assert_eq!(meta.outputs[0].mnemonic, "voss(20, 3, 0.25)");
        assert_eq!(
            meta.outputs[0].description,
            "Voss predictive filter voss(20, 3, 0.25)"
        );
        assert_eq!(
            meta.outputs[1].kind,
            VossPredictiveFilterOutput::Bandpass as i32
        );
        assert_eq!(meta.outputs[1].shape, Shape::Scalar);
        assert_eq!(meta.outputs[1].mnemonic, "voss-bpf(20, 3, 0.25)");
        assert_eq!(
            meta.outputs[1].description,
            "Voss predictive filter bandpass voss-bpf(20, 3, 0.25)"
        );

        let desc = descriptor_of(Identifier::VossPredictiveFilter).unwrap();
        assert_eq!(desc.family, "John Ehlers");
        assert_eq!(desc.adaptivity, Adaptivity::Static);
        assert_eq!(desc.input_requirement, InputRequirement::ScalarInput);
        assert_eq!(desc.volume_usage, VolumeUsage::NoVolume);
        assert_eq!(desc.outputs.len(), 2);
        assert_eq!(desc.outputs[0].role, Role::Oscillator);
        assert_eq!(desc.outputs[0].pane, Pane::Own);
        assert_eq!(desc.outputs[1].role, Role::Signal);
        assert_eq!(desc.outputs[1].pane, Pane::Own);
    }

    #[test]
    fn test_voss_predictive_filter_validation_nan_reset_and_entities() {
        for bad in [
            VossPredictiveFilterParams { period: 0, ..Default::default() },
            VossPredictiveFilterParams { period: 2, ..Default::default() },
            VossPredictiveFilterParams { period: -4, ..Default::default() },
            VossPredictiveFilterParams { predict: -1, ..Default::default() },
            VossPredictiveFilterParams { predict: MAX_PREDICT_BARS + 1, ..Default::default() },
            VossPredictiveFilterParams { bandwidth: 0.0, ..Default::default() },
            VossPredictiveFilterParams { bandwidth: -0.25, ..Default::default() },
            VossPredictiveFilterParams { period: 20, bandwidth: 5.0, ..Default::default() },
            VossPredictiveFilterParams { bandwidth: f64::NAN, ..Default::default() },
            VossPredictiveFilterParams { bandwidth: f64::INFINITY, ..Default::default() },
            VossPredictiveFilterParams { bandwidth: 1e-20, ..Default::default() },
        ] {
            assert!(VossPredictiveFilter::new(&bad).is_err());
        }

        let input_close = fixtures::test_input();
        let input_open = fixtures::test_open();
        let input_high = fixtures::test_high();
        let input_low = fixtures::test_low();
        let expected_default_voss = fixtures::expected_p20_pr3_b0_25_voss();
        let expected_default_bpf = fixtures::expected_p20_pr3_b0_25_bpf();

        let mut reference = VossPredictiveFilter::new_default().unwrap();
        let mut candidate = VossPredictiveFilter::new_default().unwrap();
        for &price in &input_close[..25] {
            reference.update(price);
            candidate.update(price);
        }

        let before_state = candidate.state();
        let missing = candidate.update(f64::NAN);
        assert!(missing.voss.is_nan());
        assert!(missing.bandpass.is_nan());
        assert_eq!(candidate.state(), before_state);

        for invalid in [f64::INFINITY, f64::NEG_INFINITY] {
            assert!(candidate.try_update(invalid).is_err());
            assert_eq!(candidate.state(), before_state);
        }

        for &price in &input_close[25..] {
            assert_eq!(candidate.update(price), reference.update(price));
        }

        let mut overflow = VossPredictiveFilter::new_default().unwrap();
        for _ in 0..5 {
            overflow.update(-1e308);
        }
        assert!(overflow.try_update(1e308).is_err());
        assert_eq!(overflow.samples_seen(), 5);
        assert!(!overflow.is_primed());

        candidate.reset();
        assert!(!candidate.is_primed());
        assert_eq!(candidate.samples_seen(), 0);
        for (bar_index, &close_price) in input_close.iter().enumerate() {
            let replayed = candidate.update(close_price);
            assert_close_or_nan(
                replayed.voss,
                expected_default_voss[bar_index],
                bar_index,
                "reset.voss",
            );
            assert_close_or_nan(
                replayed.bandpass,
                expected_default_bpf[bar_index],
                bar_index,
                "reset.bandpass",
            );
        }

        let mut bar_indicator = VossPredictiveFilter::create(VossPredictiveFilterParams {
            period: 20,
            predict: 3,
            bandwidth: 0.25,
            bar_component: Some(BarComponent::Median),
            ..Default::default()
        });
        let mut direct_indicator = VossPredictiveFilter::new_default().unwrap();

        for bar_index in 0..20 {
            let bar_sample = Bar {
                time: bar_index as i64,
                open: input_open[bar_index],
                high: input_high[bar_index],
                low: input_low[bar_index],
                close: input_close[bar_index],
                volume: 1000.0,
            };
            let bar_outputs = bar_indicator.update_bar(&bar_sample);
            let direct_outputs = direct_indicator.update(bar_sample.median());
            assert_eq!(bar_outputs.len(), 2);
            let scalar_voss = bar_outputs[0].downcast_ref::<Scalar>().unwrap();
            let scalar_bpf = bar_outputs[1].downcast_ref::<Scalar>().unwrap();
            assert_close_or_nan(scalar_voss.value, direct_outputs.voss, bar_index, "bar.voss");
            assert_close_or_nan(
                scalar_bpf.value,
                direct_outputs.bandpass,
                bar_index,
                "bar.bandpass",
            );
        }

        let mut entity_indicator = VossPredictiveFilter::new_default().unwrap();
        assert_eq!(
            entity_indicator
                .update_scalar(&Scalar {
                    time: 1,
                    value: 100.0
                })
                .len(),
            2
        );
        assert_eq!(
            entity_indicator
                .update_quote(&Quote {
                    time: 2,
                    bid_price: 99.0,
                    ask_price: 101.0,
                    bid_size: 10.0,
                    ask_size: 10.0,
                })
                .len(),
            2
        );
        assert_eq!(
            entity_indicator
                .update_trade(&Trade {
                    time: 3,
                    price: 102.0,
                    volume: 5.0,
                })
                .len(),
            2
        );
    }
}
