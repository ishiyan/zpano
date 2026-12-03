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

const TWO_PI: f64 = 2.0 * PI;
const MAX_PERIOD_LENGTH: usize = 1_000_000;

/// Enumerates the four scalar outputs of Ehlers' Correlation Angle (`CORA`) indicator.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum CorrelationAngleOutput {
    /// Cycle phase angle in degrees `[-180, 180]` with 270-degree wrap guard.
    Angle = 1,
    /// Market state flag (`-1.0` downtrend, `0.0` cycle, `+1.0` uptrend).
    State = 2,
    /// Pearson correlation of the price window with a cosine reference.
    Real = 3,
    /// Pearson correlation of the price window with a negative-sine reference.
    Imag = 4,
}

impl CorrelationAngleOutput {
    /// Returns the camelCase output name matching Go's JSON representation.
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Angle => "angle",
            Self::State => "state",
            Self::Real => "real",
            Self::Imag => "imag",
        }
    }
}

impl std::fmt::Display for CorrelationAngleOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

/// Parameters for Ehlers' Correlation Angle (`CORA`) indicator.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct CorrelationAngleParams {
    /// Window length and assumed cycle period in bars (`>= 1`). Default is `20`.
    pub period: i32,
    /// Synthetic sinusoid period (`>= 0.0`; `0.0` uses actual input prices). Default is `20.0`.
    pub input_period: f64,
    /// Bar component to extract (`None` defaults to `Close` and is omitted from the mnemonic).
    pub bar_component: Option<BarComponent>,
    /// Quote component to extract (`None` defaults to `Mid` and is omitted from the mnemonic).
    pub quote_component: Option<QuoteComponent>,
    /// Trade component to extract (`None` defaults to `Price` and is omitted from the mnemonic).
    pub trade_component: Option<TradeComponent>,
}

pub type Params = CorrelationAngleParams;

impl Default for CorrelationAngleParams {
    fn default() -> Self {
        Self {
            period: 20,
            input_period: 20.0,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Returns Ehlers' June 2020 TASC default parameters (`period = 20, input_period = 20.0`).
pub fn default_params() -> CorrelationAngleParams {
    CorrelationAngleParams::default()
}

/// Formats a float parameter cleanly for mnemonics without `-0`.
pub fn format_number(number: f64) -> String {
    let normalized = if number == 0.0 { 0.0 } else { number };
    format!("{normalized}")
}

fn format_mnemonic(prefix: &str, params: &CorrelationAngleParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let comp_suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    let input_period_text = format_number(params.input_period);
    format!("{prefix}({}, {input_period_text}{comp_suffix})", params.period)
}

/// Builds the primary phase-angle mnemonic for `CorrelationAngle`.
pub fn mnemonic(params: &CorrelationAngleParams) -> String {
    format_mnemonic("cora", params)
}

/// Builds the market-state mnemonic for `CorrelationAngle`.
pub fn state_mnemonic(params: &CorrelationAngleParams) -> String {
    format_mnemonic("cora-state", params)
}

/// Builds the cosine-correlation (real) mnemonic for `CorrelationAngle`.
pub fn real_mnemonic(params: &CorrelationAngleParams) -> String {
    format_mnemonic("cora-real", params)
}

/// Builds the negative-sine-correlation (imaginary) mnemonic for `CorrelationAngle`.
pub fn imag_mnemonic(params: &CorrelationAngleParams) -> String {
    format_mnemonic("cora-imag", params)
}

/// Four scalar outputs returned by `CorrelationAngle::update`.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct CorrelationAngleResult {
    pub angle: f64,
    pub state: f64,
    pub real: f64,
    pub imag: f64,
}

/// Immutable snapshot of committed internal `CorrelationAngle` state.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct CorrelationAngleState {
    pub accepted_samples: usize,
    pub angle: f64,
    pub state: f64,
    pub real: f64,
    pub imag: f64,
}

/// Validated numeric parameters for `CorrelationAngle`.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ResolvedCorrelationAngleParams {
    pub period: usize,
    pub input_period: f64,
}

fn unavailable_output() -> CorrelationAngleResult {
    CorrelationAngleResult {
        angle: f64::NAN,
        state: f64::NAN,
        real: f64::NAN,
        imag: f64::NAN,
    }
}

fn phase_step(real_value: f64, imag_value: f64, previous_angle: f64) -> (f64, f64) {
    let mut angle_value = previous_angle;
    if imag_value != 0.0 {
        angle_value = 90.0 + (180.0 / PI) * (real_value / imag_value).atan();
    }
    if imag_value > 0.0 {
        angle_value -= 180.0;
    }
    if previous_angle - angle_value < 270.0 && angle_value < previous_angle {
        angle_value = previous_angle;
    }

    let mut state_value = 0.0;
    if (angle_value - previous_angle).abs() < 9.0 && angle_value < 0.0 {
        state_value = -1.0;
    }
    if (angle_value - previous_angle).abs() < 9.0 && angle_value >= 0.0 {
        state_value = 1.0;
    }
    (angle_value, state_value)
}

/// Ehlers' June 2020 Correlation Angle (`CORA`) streaming indicator.
pub struct CorrelationAngle {
    resolved: ResolvedCorrelationAngleParams,
    cosine: Vec<f64>,
    negative_sine: Vec<f64>,
    price_ring: Vec<f64>,
    next_slot: usize,
    sample_count: usize,
    real_state: f64,
    imag_state: f64,
    angle_state: f64,
    last_output: CorrelationAngleResult,
    bar_func: fn(&Bar) -> f64,
    quote_func: fn(&Quote) -> f64,
    trade_func: fn(&Trade) -> f64,
    metadata: Metadata,
}

impl CorrelationAngle {
    /// Creates an instance from validated parameters, returning an error message if invalid.
    pub fn new(params: &CorrelationAngleParams) -> Result<Self, String> {
        if params.period < 1 || (params.period as usize) > MAX_PERIOD_LENGTH {
            return Err("period must be a positive integer".to_string());
        }
        if !params.input_period.is_finite() || params.input_period < 0.0 {
            return Err("input_period must be finite and nonnegative".to_string());
        }

        let period_usize = params.period as usize;
        let period_float = period_usize as f64;
        let mut cosine = Vec::with_capacity(period_usize);
        let mut negative_sine = Vec::with_capacity(period_usize);
        for lag in 0..period_usize {
            let argument = (TWO_PI * (lag as f64)) / period_float;
            cosine.push(argument.cos());
            negative_sine.push(-argument.sin());
        }

        let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);

        let primary_mnemonic = mnemonic(params);
        let primary_description = format!("Correlation angle {primary_mnemonic}");
        let state_mnem = state_mnemonic(params);
        let state_desc = format!("Correlation angle state {state_mnem}");
        let real_mnem = real_mnemonic(params);
        let real_desc = format!("Correlation angle real {real_mnem}");
        let imag_mnem = imag_mnemonic(params);
        let imag_desc = format!("Correlation angle imaginary {imag_mnem}");

        let metadata = build_metadata(
            Identifier::CorrelationAngle,
            &primary_mnemonic,
            &primary_description,
            &[
                OutputText {
                    mnemonic: primary_mnemonic.clone(),
                    description: primary_description.clone(),
                },
                OutputText {
                    mnemonic: state_mnem,
                    description: state_desc,
                },
                OutputText {
                    mnemonic: real_mnem,
                    description: real_desc,
                },
                OutputText {
                    mnemonic: imag_mnem,
                    description: imag_desc,
                },
            ],
        );

        Ok(Self {
            resolved: ResolvedCorrelationAngleParams {
                period: period_usize,
                input_period: params.input_period,
            },
            cosine,
            negative_sine,
            price_ring: vec![0.0; period_usize],
            next_slot: 0,
            sample_count: 0,
            real_state: 0.0,
            imag_state: 0.0,
            angle_state: 0.0,
            last_output: unavailable_output(),
            bar_func: bar_component_value(bar_comp),
            quote_func: quote_component_value(quote_comp),
            trade_func: trade_component_value(trade_comp),
            metadata,
        })
    }

    /// Creates an instance with June 2020 TASC default parameters.
    pub fn new_default() -> Result<Self, String> {
        Self::new(&default_params())
    }

    /// Creates an instance from `params`, panicking if validation fails.
    pub fn create(params: CorrelationAngleParams) -> Self {
        Self::new(&params)
            .unwrap_or_else(|err| panic!("CorrelationAngle::create failed: {err}"))
    }

    /// Clears the price ring, recursive correlation/angle state, and priming state.
    pub fn reset(&mut self) {
        self.price_ring.fill(0.0);
        self.next_slot = 0;
        self.sample_count = 0;
        self.real_state = 0.0;
        self.imag_state = 0.0;
        self.angle_state = 0.0;
        self.last_output = unavailable_output();
    }

    pub fn parameters(&self) -> ResolvedCorrelationAngleParams {
        self.resolved
    }

    pub fn period(&self) -> usize {
        self.resolved.period
    }

    pub fn input_period(&self) -> f64 {
        self.resolved.input_period
    }

    pub fn warmup_bars(&self) -> usize {
        self.resolved.period - 1
    }

    pub fn samples_seen(&self) -> usize {
        self.sample_count
    }

    pub fn angle(&self) -> f64 {
        self.last_output.angle
    }

    pub fn market_state(&self) -> f64 {
        self.last_output.state
    }

    pub fn real(&self) -> f64 {
        self.last_output.real
    }

    pub fn imag(&self) -> f64 {
        self.last_output.imag
    }

    pub fn output(&self) -> CorrelationAngleResult {
        self.last_output
    }

    pub fn state(&self) -> CorrelationAngleState {
        CorrelationAngleState {
            accepted_samples: self.sample_count,
            angle: self.last_output.angle,
            state: self.last_output.state,
            real: self.last_output.real,
            imag: self.last_output.imag,
        }
    }

    fn correlate_window(
        &self,
        latest_price: f64,
        template: &[f64],
        previous_component: f64,
    ) -> Result<f64, String> {
        let period = self.resolved.period;
        let period_float = period as f64;
        let next_slot = self.next_slot;

        let mut sum_x = 0.0;
        let mut sum_y = 0.0;
        let mut sum_xx = 0.0;
        let mut sum_xy = 0.0;
        let mut sum_yy = 0.0;
        for (lag, &sample_y) in template.iter().enumerate() {
            let sample_x = if lag == 0 {
                latest_price
            } else {
                self.price_ring[(next_slot + period - lag) % period]
            };
            sum_x += sample_x;
            sum_y += sample_y;
            sum_xx += sample_x * sample_x;
            sum_xy += sample_x * sample_y;
            sum_yy += sample_y * sample_y;
        }

        let price_variance = period_float * sum_xx - sum_x * sum_x;
        let template_variance = period_float * sum_yy - sum_y * sum_y;
        let numerator = period_float * sum_xy - sum_x * sum_y;
        if !sum_x.is_finite()
            || !sum_y.is_finite()
            || !sum_xx.is_finite()
            || !sum_xy.is_finite()
            || !sum_yy.is_finite()
            || !numerator.is_finite()
            || !price_variance.is_finite()
            || !template_variance.is_finite()
        {
            return Err("correlation sums must remain finite".to_string());
        }

        let mut correlation_value = previous_component;
        if price_variance > 0.0 && template_variance > 0.0 {
            let product = price_variance * template_variance;
            if !product.is_finite() || product <= 0.0 {
                return Err(
                    "positive correlation variance product must be finite and resolvable"
                        .to_string(),
                );
            }
            correlation_value = numerator / product.sqrt();
            if !correlation_value.is_finite() {
                return Err("correlation must remain finite".to_string());
            }
        }
        Ok(correlation_value)
    }

    /// Consumes one scalar sample and returns the four outputs or an error on invalid/overflowing arithmetic.
    pub fn try_update(&mut self, sample: f64) -> Result<CorrelationAngleResult, String> {
        if sample.is_infinite() {
            return Err("sample must be finite or NaN".to_string());
        }
        if sample.is_nan() {
            return Ok(unavailable_output());
        }

        let prospective_count = self.sample_count + 1;
        let mut effective_price = sample;
        if self.resolved.input_period != 0.0 {
            let argument = (TWO_PI * (prospective_count as f64)) / self.resolved.input_period;
            if !argument.is_finite() {
                return Err("synthetic sinusoid argument must remain finite".to_string());
            }
            effective_price = argument.sin();
        }

        let period = self.resolved.period;
        if prospective_count < period {
            self.price_ring[self.next_slot] = effective_price;
            self.next_slot = (self.next_slot + 1) % period;
            self.sample_count = prospective_count;
            self.last_output = unavailable_output();
            return Ok(self.last_output);
        }

        let real_value = self.correlate_window(effective_price, &self.cosine, self.real_state)?;
        let imag_value =
            self.correlate_window(effective_price, &self.negative_sine, self.imag_state)?;
        let (angle_value, state_value) = phase_step(real_value, imag_value, self.angle_state);
        if !angle_value.is_finite() {
            return Err("phase angle must remain finite".to_string());
        }

        self.price_ring[self.next_slot] = effective_price;
        self.next_slot = (self.next_slot + 1) % period;
        self.sample_count = prospective_count;
        self.real_state = real_value;
        self.imag_state = imag_value;
        self.angle_state = angle_value;
        self.last_output = CorrelationAngleResult {
            angle: angle_value,
            state: state_value,
            real: real_value,
            imag: imag_value,
        };
        Ok(self.last_output)
    }

    /// Consumes one scalar sample and returns the four outputs, panicking on `±Inf` or numerical overflow.
    pub fn update(&mut self, sample: f64) -> CorrelationAngleResult {
        self.try_update(sample)
            .unwrap_or_else(|err| panic!("CorrelationAngle::update failed: {err}"))
    }

    fn wrap_entity(time: i64, computed: CorrelationAngleResult) -> Output {
        vec![
            Box::new(Scalar {
                time,
                value: computed.angle,
            }),
            Box::new(Scalar {
                time,
                value: computed.state,
            }),
            Box::new(Scalar {
                time,
                value: computed.real,
            }),
            Box::new(Scalar {
                time,
                value: computed.imag,
            }),
        ]
    }
}

impl Indicator for CorrelationAngle {
    fn is_primed(&self) -> bool {
        self.sample_count >= self.resolved.period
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
    use crate::indicators::john_ehlers::correlation_angle::testdata::testdata as fixtures;

    const FIXTURE_TOLERANCE: f64 = 5e-13;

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
    fn test_correlation_angle_all_sixteen_reference_cases() {
        let input_close = fixtures::test_input();
        assert_eq!(input_close.len(), 252);

        let cases: Vec<(i32, f64, Vec<f64>, Vec<f64>, Vec<f64>, Vec<f64>)> = vec![
            (20, 20.0, fixtures::expected_p20_ip20_angle(), fixtures::expected_p20_ip20_state(), fixtures::expected_p20_ip20_real(), fixtures::expected_p20_ip20_imag()),
            (14, 0.0, fixtures::expected_p14_ip0_angle(), fixtures::expected_p14_ip0_state(), fixtures::expected_p14_ip0_real(), fixtures::expected_p14_ip0_imag()),
            (20, 0.0, fixtures::expected_p20_ip0_angle(), fixtures::expected_p20_ip0_state(), fixtures::expected_p20_ip0_real(), fixtures::expected_p20_ip0_imag()),
            (10, 0.0, fixtures::expected_p10_ip0_angle(), fixtures::expected_p10_ip0_state(), fixtures::expected_p10_ip0_real(), fixtures::expected_p10_ip0_imag()),
            (40, 0.0, fixtures::expected_p40_ip0_angle(), fixtures::expected_p40_ip0_state(), fixtures::expected_p40_ip0_real(), fixtures::expected_p40_ip0_imag()),
            (60, 0.0, fixtures::expected_p60_ip0_angle(), fixtures::expected_p60_ip0_state(), fixtures::expected_p60_ip0_real(), fixtures::expected_p60_ip0_imag()),
            (3, 0.0, fixtures::expected_p3_ip0_angle(), fixtures::expected_p3_ip0_state(), fixtures::expected_p3_ip0_real(), fixtures::expected_p3_ip0_imag()),
            (4, 0.0, fixtures::expected_p4_ip0_angle(), fixtures::expected_p4_ip0_state(), fixtures::expected_p4_ip0_real(), fixtures::expected_p4_ip0_imag()),
            (5, 0.0, fixtures::expected_p5_ip0_angle(), fixtures::expected_p5_ip0_state(), fixtures::expected_p5_ip0_real(), fixtures::expected_p5_ip0_imag()),
            (252, 0.0, fixtures::expected_p252_ip0_angle(), fixtures::expected_p252_ip0_state(), fixtures::expected_p252_ip0_real(), fixtures::expected_p252_ip0_imag()),
            (253, 0.0, fixtures::expected_p253_ip0_angle(), fixtures::expected_p253_ip0_state(), fixtures::expected_p253_ip0_real(), fixtures::expected_p253_ip0_imag()),
            (20, 21.0, fixtures::expected_p20_ip21_angle(), fixtures::expected_p20_ip21_state(), fixtures::expected_p20_ip21_real(), fixtures::expected_p20_ip21_imag()),
            (20, 30.0, fixtures::expected_p20_ip30_angle(), fixtures::expected_p20_ip30_state(), fixtures::expected_p20_ip30_real(), fixtures::expected_p20_ip30_imag()),
            (20, 15.0, fixtures::expected_p20_ip15_angle(), fixtures::expected_p20_ip15_state(), fixtures::expected_p20_ip15_real(), fixtures::expected_p20_ip15_imag()),
            (20, 40.0, fixtures::expected_p20_ip40_angle(), fixtures::expected_p20_ip40_state(), fixtures::expected_p20_ip40_real(), fixtures::expected_p20_ip40_imag()),
            (20, 20.5, fixtures::expected_p20_ip20_5_angle(), fixtures::expected_p20_ip20_5_state(), fixtures::expected_p20_ip20_5_real(), fixtures::expected_p20_ip20_5_imag()),
        ];

        for (period, input_period, expected_angle, expected_state, expected_real, expected_imag) in cases {
            let mut indicator = CorrelationAngle::new(&CorrelationAngleParams {
                period,
                input_period,
                ..Default::default()
            })
            .unwrap();
            let period_usize = period as usize;
            assert_eq!(indicator.warmup_bars(), period_usize - 1);

            for (bar_index, &close_price) in input_close.iter().enumerate() {
                let computed = indicator.update(close_price);
                assert_eq!(indicator.is_primed(), bar_index >= period_usize - 1);
                assert_close_or_nan(computed.angle, expected_angle[bar_index], bar_index, "angle");
                if expected_state[bar_index].is_nan() {
                    assert!(computed.state.is_nan());
                } else {
                    assert_eq!(computed.state, expected_state[bar_index]);
                }
                assert_close_or_nan(computed.real, expected_real[bar_index], bar_index, "real");
                assert_close_or_nan(computed.imag, expected_imag[bar_index], bar_index, "imag");
            }
        }
    }

    #[test]
    fn test_correlation_angle_mnemonics_metadata_and_descriptor() {
        assert_eq!(format_number(-0.0), "0");
        assert_eq!(mnemonic(&default_params()), "cora(20, 20)");
        assert_eq!(state_mnemonic(&default_params()), "cora-state(20, 20)");
        assert_eq!(real_mnemonic(&default_params()), "cora-real(20, 20)");
        assert_eq!(imag_mnemonic(&default_params()), "cora-imag(20, 20)");

        assert_eq!(
            mnemonic(&CorrelationAngleParams {
                period: 20,
                input_period: 20.5,
                bar_component: Some(BarComponent::Median),
                ..Default::default()
            }),
            "cora(20, 20.5, hl/2)"
        );
        assert_eq!(
            mnemonic(&CorrelationAngleParams {
                period: 14,
                input_period: -0.0,
                quote_component: Some(QuoteComponent::Bid),
                trade_component: Some(TradeComponent::Volume),
                ..Default::default()
            }),
            "cora(14, 0, b, v)"
        );

        let indicator = CorrelationAngle::new_default().unwrap();
        let meta = indicator.metadata();
        assert_eq!(meta.identifier, Identifier::CorrelationAngle);
        assert_eq!(meta.mnemonic, "cora(20, 20)");
        assert_eq!(meta.description, "Correlation angle cora(20, 20)");
        assert_eq!(meta.outputs.len(), 4);
        assert_eq!(meta.outputs[0].kind, CorrelationAngleOutput::Angle as i32);
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);
        assert_eq!(meta.outputs[0].mnemonic, "cora(20, 20)");
        assert_eq!(meta.outputs[0].description, "Correlation angle cora(20, 20)");
        assert_eq!(meta.outputs[1].kind, CorrelationAngleOutput::State as i32);
        assert_eq!(meta.outputs[1].mnemonic, "cora-state(20, 20)");
        assert_eq!(meta.outputs[1].description, "Correlation angle state cora-state(20, 20)");
        assert_eq!(meta.outputs[2].kind, CorrelationAngleOutput::Real as i32);
        assert_eq!(meta.outputs[2].mnemonic, "cora-real(20, 20)");
        assert_eq!(meta.outputs[2].description, "Correlation angle real cora-real(20, 20)");
        assert_eq!(meta.outputs[3].kind, CorrelationAngleOutput::Imag as i32);
        assert_eq!(meta.outputs[3].mnemonic, "cora-imag(20, 20)");
        assert_eq!(meta.outputs[3].description, "Correlation angle imaginary cora-imag(20, 20)");

        let desc = descriptor_of(Identifier::CorrelationAngle).unwrap();
        assert_eq!(desc.family, "John Ehlers");
        assert_eq!(desc.adaptivity, Adaptivity::Static);
        assert_eq!(desc.input_requirement, InputRequirement::ScalarInput);
        assert_eq!(desc.volume_usage, VolumeUsage::NoVolume);
        assert_eq!(desc.outputs.len(), 4);
        assert_eq!(desc.outputs[0].role, Role::CyclePhase);
        assert_eq!(desc.outputs[1].role, Role::RegimeFlag);
        assert_eq!(desc.outputs[2].role, Role::Correlation);
        assert_eq!(desc.outputs[3].role, Role::Correlation);
        for output_desc in desc.outputs {
            assert_eq!(output_desc.pane, Pane::Own);
        }
    }

    #[test]
    fn test_correlation_angle_validation_nan_reset_and_entities() {
        for bad in [
            CorrelationAngleParams { period: 0, ..Default::default() },
            CorrelationAngleParams { period: -5, ..Default::default() },
            CorrelationAngleParams { input_period: -0.1, ..Default::default() },
            CorrelationAngleParams { input_period: f64::NAN, ..Default::default() },
            CorrelationAngleParams { input_period: f64::INFINITY, ..Default::default() },
        ] {
            assert!(CorrelationAngle::new(&bad).is_err());
        }

        let input_close = fixtures::test_input();
        let input_open = fixtures::test_open();
        let input_high = fixtures::test_high();
        let input_low = fixtures::test_low();
        let expected_default_angle = fixtures::expected_p20_ip20_angle();

        let mut reference = CorrelationAngle::new_default().unwrap();
        let mut candidate = CorrelationAngle::new_default().unwrap();
        for &price in &input_close[..30] {
            reference.update(price);
            candidate.update(price);
        }

        let before_state = candidate.state();
        let missing = candidate.update(f64::NAN);
        assert!(missing.angle.is_nan());
        assert!(missing.state.is_nan());
        assert!(missing.real.is_nan());
        assert!(missing.imag.is_nan());
        assert_eq!(candidate.state(), before_state);

        for invalid in [f64::INFINITY, f64::NEG_INFINITY] {
            assert!(candidate.try_update(invalid).is_err());
            assert_eq!(candidate.state(), before_state);
        }

        for &price in &input_close[30..] {
            assert_eq!(candidate.update(price), reference.update(price));
        }

        let mut overflow = CorrelationAngle::new(&CorrelationAngleParams {
            period: 3,
            input_period: 0.0,
            ..Default::default()
        })
        .unwrap();
        overflow.update(3e153);
        overflow.update(-3e153);
        assert!(overflow.try_update(3e153).is_err());
        assert_eq!(overflow.samples_seen(), 2);

        let mut tiny_input = CorrelationAngle::new(&CorrelationAngleParams {
            period: 20,
            input_period: f64::from_bits(1),
            ..Default::default()
        })
        .unwrap();
        assert!(tiny_input.try_update(1.0).is_err());
        assert_eq!(tiny_input.samples_seen(), 0);

        candidate.reset();
        assert!(!candidate.is_primed());
        assert_eq!(candidate.samples_seen(), 0);
        for (bar_index, &close_price) in input_close.iter().enumerate() {
            let replayed = candidate.update(close_price);
            assert_close_or_nan(replayed.angle, expected_default_angle[bar_index], bar_index, "reset");
        }

        let mut bar_indicator = CorrelationAngle::create(CorrelationAngleParams {
            period: 10,
            input_period: 0.0,
            bar_component: Some(BarComponent::Median),
            ..Default::default()
        });
        let mut direct_indicator = CorrelationAngle::create(CorrelationAngleParams {
            period: 10,
            input_period: 0.0,
            ..Default::default()
        });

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
            assert_eq!(bar_outputs.len(), 4);
            let scalar_angle = bar_outputs[0].downcast_ref::<Scalar>().unwrap();
            assert_close_or_nan(scalar_angle.value, direct_outputs.angle, bar_index, "bar.angle");
        }

        let mut entity_indicator = CorrelationAngle::create(CorrelationAngleParams {
            period: 2,
            input_period: 0.0,
            ..Default::default()
        });
        assert_eq!(
            entity_indicator.update_scalar(&Scalar { time: 1, value: 100.0 }).len(),
            4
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
            4
        );
        assert_eq!(
            entity_indicator
                .update_trade(&Trade {
                    time: 3,
                    price: 102.0,
                    volume: 5.0,
                })
                .len(),
            4
        );
    }
}
