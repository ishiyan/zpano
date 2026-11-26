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
use crate::indicators::core::metadata::Metadata;

const AGC_DECAY: f64 = 0.991;
const INITIAL_PEAK: f64 = 0.1;
const ARRAY_LIMIT: i32 = 200;

/// Describes the outputs of the `GriffithsPredictor` indicator.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum GriffithsPredictorOutput {
    /// Current AGC-normalized, band-limited input signal.
    Signal = 1,
    /// Multi-step adaptive LMS linear forecast `bars_forward` bars ahead.
    Prediction = 2,
}

pub type OutputKind = GriffithsPredictorOutput;

impl GriffithsPredictorOutput {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Signal => "signal",
            Self::Prediction => "prediction",
        }
    }
}

impl std::fmt::Display for GriffithsPredictorOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

/// Selects the multi-step forecast shift recurrence for `GriffithsPredictor`.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
#[repr(u8)]
pub enum GriffithsPredictorMode {
    /// TASC January 2025 article single-shift recurrence (default).
    #[default]
    Article = 0,
    /// Local MESA / TradeStation listing recurrence with extra partial shift.
    TradeStation = 1,
}

pub type PredictorMode = GriffithsPredictorMode;
pub type Mode = GriffithsPredictorMode;

impl GriffithsPredictorMode {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Article => "article",
            Self::TradeStation => "tradestation",
        }
    }

    pub fn from_str(text: &str) -> Option<Self> {
        match text {
            "article" => Some(Self::Article),
            "tradestation" => Some(Self::TradeStation),
            _ => None,
        }
    }
}

impl std::fmt::Display for GriffithsPredictorMode {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

/// Parameters to create a `GriffithsPredictor` instance.
///
/// Defaults correspond to Ehlers' January 2025 article settings.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct GriffithsPredictorParams {
    /// SuperSmoother low-pass cutoff period in `[3, 199]`, `< upper_bound`. Default is 18.
    pub lower_bound: i32,
    /// Second-order high-pass cutoff period in `[4, 200]`, `> lower_bound`. Default is 40.
    pub upper_bound: i32,
    /// Griffiths LMS adaptive filter tap count and reciprocal step size in `[2, 200]`. Default is 18.
    pub length: i32,
    /// Multi-step recursive forecast horizon in `[1, 200]`. Default is 2.
    pub bars_forward: i32,
    /// Forecast shift recurrence: `Article` (default) or `TradeStation`.
    pub predictor_mode: GriffithsPredictorMode,
    /// Bar component to extract (`None` defaults to `Close` and is omitted from the mnemonic).
    pub bar_component: Option<BarComponent>,
    /// Quote component to extract (`None` defaults to `Mid` and is omitted from the mnemonic).
    pub quote_component: Option<QuoteComponent>,
    /// Trade component to extract (`None` defaults to `Price` and is omitted from the mnemonic).
    pub trade_component: Option<TradeComponent>,
}

pub type Params = GriffithsPredictorParams;

impl Default for GriffithsPredictorParams {
    fn default() -> Self {
        Self {
            lower_bound: 18,
            upper_bound: 40,
            length: 18,
            bars_forward: 2,
            predictor_mode: GriffithsPredictorMode::Article,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Returns default Ehlers January 2025 article parameters.
pub fn default_params() -> GriffithsPredictorParams {
    GriffithsPredictorParams::default()
}

fn format_mnemonic(prefix: &str, params: &GriffithsPredictorParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let comp_suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    let mode_tag = match params.predictor_mode {
        GriffithsPredictorMode::Article => "",
        GriffithsPredictorMode::TradeStation => ", tradestation",
    };
    format!(
        "{prefix}({}, {}, {}, {}{mode_tag}{comp_suffix})",
        params.lower_bound, params.upper_bound, params.length, params.bars_forward
    )
}

/// Builds the primary signal mnemonic for `GriffithsPredictor`.
pub fn mnemonic(params: &GriffithsPredictorParams) -> String {
    format_mnemonic("gp", params)
}

/// Builds the prediction mnemonic for `GriffithsPredictor`.
pub fn prediction_mnemonic(params: &GriffithsPredictorParams) -> String {
    format_mnemonic("gp-pred", params)
}

/// Normalized band-limited signal and multi-step linear prediction per observation.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct PredictorOutput {
    pub signal: f64,
    pub prediction: f64,
}

/// Immutable snapshot of committed internal Griffiths LMS state.
#[derive(Debug, Clone, PartialEq)]
pub struct PredictorState {
    pub accepted_samples: usize,
    pub high_pass: f64,
    pub filtered: f64,
    pub peak: f64,
    pub signal: f64,
    pub fitted_value: f64,
    pub coefficients: Vec<f64>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ResolvedParams {
    pub lower_bound: usize,
    pub upper_bound: usize,
    pub length: usize,
    pub bars_forward: usize,
    pub predictor_mode: GriffithsPredictorMode,
}

/// Ehlers' Griffiths Predictor indicator (January 2025 article).
pub struct GriffithsPredictor {
    resolved: ResolvedParams,
    mu_step: f64,
    prime_count: usize,
    hp1: f64,
    hp2: f64,
    hp3: f64,
    ss1: f64,
    ss2: f64,
    ss3: f64,
    metadata: Metadata,
    sample_count: usize,
    price_previous: f64,
    price_older: f64,
    hp_previous: f64,
    hp_older: f64,
    lp_previous: f64,
    lp_older: f64,
    peak: f64,
    signal_value: f64,
    fitted_value: f64,
    history_values: Vec<f64>,
    coefficients: Vec<f64>,
    last_output: PredictorOutput,
    bar_func: fn(&Bar) -> f64,
    quote_func: fn(&Quote) -> f64,
    trade_func: fn(&Trade) -> f64,
}

impl GriffithsPredictor {
    /// Creates a new `GriffithsPredictor` with the supplied parameters.
    pub fn new(params: &GriffithsPredictorParams) -> Result<Self, String> {
        const INVALID: &str = "invalid Griffiths predictor parameters";

        if params.lower_bound < 3 || params.lower_bound > ARRAY_LIMIT {
            return Err(format!(
                "{INVALID}: lower_bound must be in [3, {ARRAY_LIMIT}]"
            ));
        }
        if params.upper_bound < 4 || params.upper_bound > ARRAY_LIMIT {
            return Err(format!(
                "{INVALID}: upper_bound must be in [4, {ARRAY_LIMIT}]"
            ));
        }
        if params.length < 2 || params.length > ARRAY_LIMIT {
            return Err(format!("{INVALID}: length must be in [2, {ARRAY_LIMIT}]"));
        }
        if params.bars_forward < 1 || params.bars_forward > ARRAY_LIMIT {
            return Err(format!(
                "{INVALID}: bars_forward must be in [1, {ARRAY_LIMIT}]"
            ));
        }
        if params.lower_bound >= params.upper_bound {
            return Err(format!(
                "{INVALID}: lower_bound must be strictly less than upper_bound"
            ));
        }

        let lower_bound = params.lower_bound as usize;
        let upper_bound = params.upper_bound as usize;
        let tap_count = params.length as usize;
        let bars_forward = params.bars_forward as usize;
        let mu_step = 1.0 / (tap_count as f64);
        let prime_count = 4_usize.max(tap_count);

        let hp_angle = SQRT_2 * PI / (upper_bound as f64);
        let hp_alpha = (-hp_angle).exp();
        let hp2 = 2.0 * hp_alpha * hp_angle.cos();
        let hp3 = -hp_alpha * hp_alpha;
        let hp1 = (1.0 + hp2 - hp3) / 4.0;

        let ss_angle = SQRT_2 * PI / (lower_bound as f64);
        let ss_alpha = (-ss_angle).exp();
        let ss2 = 2.0 * ss_alpha * ss_angle.cos();
        let ss3 = -ss_alpha * ss_alpha;
        let ss1 = 1.0 - ss2 - ss3;

        let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);

        let mnemonic_text = mnemonic(params);
        let description_text = format!("Griffiths predictor {mnemonic_text}");
        let mnemonic_pred = prediction_mnemonic(params);
        let description_pred = format!("Griffiths predictor prediction {mnemonic_pred}");

        let metadata = build_metadata(
            Identifier::GriffithsPredictor,
            &mnemonic_text,
            &description_text,
            &[
                OutputText {
                    mnemonic: mnemonic_text.clone(),
                    description: description_text.clone(),
                },
                OutputText {
                    mnemonic: mnemonic_pred,
                    description: description_pred,
                },
            ],
        );

        Ok(Self {
            resolved: ResolvedParams {
                lower_bound,
                upper_bound,
                length: tap_count,
                bars_forward,
                predictor_mode: params.predictor_mode,
            },
            mu_step,
            prime_count,
            hp1,
            hp2,
            hp3,
            ss1,
            ss2,
            ss3,
            metadata,
            sample_count: 0,
            price_previous: 0.0,
            price_older: 0.0,
            hp_previous: 0.0,
            hp_older: 0.0,
            lp_previous: 0.0,
            lp_older: 0.0,
            peak: INITIAL_PEAK,
            signal_value: 0.0,
            fitted_value: 0.0,
            history_values: vec![0.0; tap_count],
            coefficients: vec![0.0; tap_count + 1],
            last_output: PredictorOutput {
                signal: f64::NAN,
                prediction: f64::NAN,
            },
            bar_func: bar_component_value(bar_comp),
            quote_func: quote_component_value(quote_comp),
            trade_func: trade_component_value(trade_comp),
        })
    }

    /// Creates a new `GriffithsPredictor` with default Ehlers January 2025 parameters.
    pub fn new_default() -> Result<Self, String> {
        Self::new(&default_params())
    }

    /// Resets streaming filter, AGC, and LMS predictor state while preserving parameters.
    pub fn reset(&mut self) {
        self.sample_count = 0;
        self.price_previous = 0.0;
        self.price_older = 0.0;
        self.hp_previous = 0.0;
        self.hp_older = 0.0;
        self.lp_previous = 0.0;
        self.lp_older = 0.0;
        self.peak = INITIAL_PEAK;
        self.signal_value = 0.0;
        self.fitted_value = 0.0;
        self.history_values.fill(0.0);
        self.coefficients.fill(0.0);
        self.last_output = PredictorOutput {
            signal: f64::NAN,
            prediction: f64::NAN,
        };
    }

    pub fn parameters(&self) -> ResolvedParams {
        self.resolved
    }

    pub fn lower_bound(&self) -> usize {
        self.resolved.lower_bound
    }

    pub fn upper_bound(&self) -> usize {
        self.resolved.upper_bound
    }

    pub fn length(&self) -> usize {
        self.resolved.length
    }

    pub fn bars_forward(&self) -> usize {
        self.resolved.bars_forward
    }

    pub fn predictor_mode(&self) -> GriffithsPredictorMode {
        self.resolved.predictor_mode
    }

    pub fn warmup_bars(&self) -> usize {
        self.prime_count - 1
    }

    pub fn samples_seen(&self) -> usize {
        self.sample_count
    }

    pub fn signal(&self) -> f64 {
        self.last_output.signal
    }

    pub fn prediction(&self) -> f64 {
        self.last_output.prediction
    }

    pub fn output(&self) -> PredictorOutput {
        self.last_output
    }

    pub fn state(&self) -> PredictorState {
        PredictorState {
            accepted_samples: self.sample_count,
            high_pass: self.hp_previous,
            filtered: self.lp_previous,
            peak: self.peak,
            signal: self.signal_value,
            fitted_value: self.fitted_value,
            coefficients: self.coefficients.clone(),
        }
    }

    /// Feeds one scalar observation and returns `PredictorOutput` or an error on invalid/overflowing input.
    pub fn try_update(&mut self, sample: f64) -> Result<PredictorOutput, String> {
        if sample.is_infinite() {
            return Err("input must be finite or NaN (missing sample)".to_string());
        }
        if sample.is_nan() {
            return Ok(PredictorOutput {
                signal: f64::NAN,
                prediction: f64::NAN,
            });
        }

        let next_count = self.sample_count + 1;
        let (high_pass, filtered) = if next_count < 4 {
            (0.0, 0.0)
        } else {
            let hp = self.hp1 * (sample - 2.0 * self.price_previous + self.price_older)
                + self.hp2 * self.hp_previous
                + self.hp3 * self.hp_older;
            let lp = self.ss1 * ((hp + self.hp_previous) / 2.0)
                + self.ss2 * self.lp_previous
                + self.ss3 * self.lp_older;
            (hp, lp)
        };
        if !high_pass.is_finite() || !filtered.is_finite() {
            return Err(
                "filter calculation overflowed; input magnitude is too large".to_string(),
            );
        }

        let mut next_peak = AGC_DECAY * self.peak;
        if filtered.abs() > next_peak {
            next_peak = filtered.abs();
        }
        let next_signal = if next_peak != 0.0 {
            filtered / next_peak
        } else {
            self.signal_value
        };
        if !next_peak.is_finite() || !next_signal.is_finite() {
            return Err("normalized signal overflowed".to_string());
        }

        let tap_count = self.resolved.length;
        let mut next_history = vec![0.0; tap_count];
        next_history[0] = next_signal;
        if tap_count > 1 {
            next_history[1..tap_count].copy_from_slice(&self.history_values[0..tap_count - 1]);
        }

        let mut window = vec![0.0; tap_count + 1];
        for tap in 1..=tap_count {
            window[tap] = next_history[tap_count - tap];
        }

        let mut fitted = 0.0;
        for tap in 1..=tap_count {
            fitted += window[tap_count - tap] * self.coefficients[tap];
        }
        let error_term = window[tap_count] - fitted;
        let mut next_coefficients = self.coefficients.clone();
        for tap in 1..=tap_count {
            next_coefficients[tap] += self.mu_step * error_term * window[tap_count - tap];
            if !next_coefficients[tap].is_finite() {
                return Err("adaptive coefficient calculation overflowed".to_string());
            }
        }

        let mut forecast_window = window.clone();
        let mut forecast_value = 0.0;
        let is_tradestation =
            self.resolved.predictor_mode == GriffithsPredictorMode::TradeStation;
        for advance in 1..=self.resolved.bars_forward {
            forecast_value = 0.0;
            for tap in 1..=tap_count {
                forecast_value += forecast_window[tap_count + 1 - tap] * next_coefficients[tap];
            }
            if is_tradestation && advance <= tap_count && advance <= tap_count - advance {
                for index in advance..=(tap_count - advance) {
                    forecast_window[index] = forecast_window[index + 1];
                }
            }
            if tap_count > 1 {
                for index in 1..tap_count {
                    forecast_window[index] = forecast_window[index + 1];
                }
            }
            forecast_window[tap_count] = forecast_value;
        }
        if !forecast_value.is_finite() {
            return Err("forecast overflowed; shorten bars_forward".to_string());
        }

        self.sample_count = next_count;
        self.price_older = self.price_previous;
        self.price_previous = sample;
        self.hp_older = self.hp_previous;
        self.hp_previous = high_pass;
        self.lp_older = self.lp_previous;
        self.lp_previous = filtered;
        self.peak = next_peak;
        self.signal_value = next_signal;
        self.fitted_value = fitted;
        self.history_values = next_history;
        self.coefficients = next_coefficients;

        let computed = if self.sample_count >= self.prime_count {
            PredictorOutput {
                signal: next_signal,
                prediction: forecast_value,
            }
        } else {
            PredictorOutput {
                signal: f64::NAN,
                prediction: f64::NAN,
            }
        };
        self.last_output = computed;
        Ok(computed)
    }

    /// Updates the indicator with one scalar observation, panicking on non-NaN invalid input.
    pub fn update(&mut self, sample: f64) -> PredictorOutput {
        self.try_update(sample)
            .unwrap_or_else(|err| panic!("GriffithsPredictor::update failed: {err}"))
    }

    fn wrap_entity(time: i64, output_value: PredictorOutput) -> Output {
        vec![
            Box::new(Scalar::new(time, output_value.signal)),
            Box::new(Scalar::new(time, output_value.prediction)),
        ]
    }
}

impl Indicator for GriffithsPredictor {
    fn is_primed(&self) -> bool {
        self.sample_count >= self.prime_count
    }

    fn metadata(&self) -> Metadata {
        self.metadata.clone()
    }

    fn update_scalar(&mut self, sample: &Scalar) -> Output {
        let output_value = self.update(sample.value);
        Self::wrap_entity(sample.time, output_value)
    }

    fn update_bar(&mut self, sample: &Bar) -> Output {
        let price = (self.bar_func)(sample);
        let output_value = self.update(price);
        Self::wrap_entity(sample.time, output_value)
    }

    fn update_quote(&mut self, sample: &Quote) -> Output {
        let price = (self.quote_func)(sample);
        let output_value = self.update(price);
        Self::wrap_entity(sample.time, output_value)
    }

    fn update_trade(&mut self, sample: &Trade) -> Output {
        let price = (self.trade_func)(sample);
        let output_value = self.update(price);
        Self::wrap_entity(sample.time, output_value)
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
    use crate::indicators::john_ehlers::griffiths_predictor::testdata as fixtures;
    use crate::indicators::john_ehlers::griffiths_predictor::testdata::testdata as inputs;

    const FIXTURE_TOLERANCE: f64 = 2e-13;

    fn assert_close_or_nan(actual: f64, expected: f64, context: &str) {
        if expected.is_nan() {
            assert!(actual.is_nan(), "{context}: expected NaN, got {actual}");
            return;
        }
        assert!(!actual.is_nan(), "{context}: expected {expected}, got NaN");
        let difference = (actual - expected).abs();
        assert!(
            difference <= FIXTURE_TOLERANCE,
            "{context}: got {actual}, expected {expected}, diff {difference}"
        );
    }

    #[test]
    fn reference_vectors_all_32_cases() {
        let input_close = inputs::test_input();

        type VecFn = fn() -> Vec<f64>;
        let cases: &[(&str, GriffithsPredictorParams, VecFn, VecFn)] = &[
            ("LB18_UB40_L18_BF1_V0", GriffithsPredictorParams { lower_bound: 18, upper_bound: 40, length: 18, bars_forward: 1, predictor_mode: GriffithsPredictorMode::Article, ..default_params() }, fixtures::expected_lb18_ub40_l18_bf1_v0_signal, fixtures::expected_lb18_ub40_l18_bf1_v0_pred),
            ("LB18_UB40_L18_BF1_V1", GriffithsPredictorParams { lower_bound: 18, upper_bound: 40, length: 18, bars_forward: 1, predictor_mode: GriffithsPredictorMode::TradeStation, ..default_params() }, fixtures::expected_lb18_ub40_l18_bf1_v1_signal, fixtures::expected_lb18_ub40_l18_bf1_v1_pred),
            ("LB18_UB40_L18_BF2_V0", GriffithsPredictorParams { lower_bound: 18, upper_bound: 40, length: 18, bars_forward: 2, predictor_mode: GriffithsPredictorMode::Article, ..default_params() }, fixtures::expected_lb18_ub40_l18_bf2_v0_signal, fixtures::expected_lb18_ub40_l18_bf2_v0_pred),
            ("LB18_UB40_L18_BF2_V1", GriffithsPredictorParams { lower_bound: 18, upper_bound: 40, length: 18, bars_forward: 2, predictor_mode: GriffithsPredictorMode::TradeStation, ..default_params() }, fixtures::expected_lb18_ub40_l18_bf2_v1_signal, fixtures::expected_lb18_ub40_l18_bf2_v1_pred),
            ("LB18_UB40_L18_BF3_V0", GriffithsPredictorParams { lower_bound: 18, upper_bound: 40, length: 18, bars_forward: 3, predictor_mode: GriffithsPredictorMode::Article, ..default_params() }, fixtures::expected_lb18_ub40_l18_bf3_v0_signal, fixtures::expected_lb18_ub40_l18_bf3_v0_pred),
            ("LB18_UB40_L18_BF3_V1", GriffithsPredictorParams { lower_bound: 18, upper_bound: 40, length: 18, bars_forward: 3, predictor_mode: GriffithsPredictorMode::TradeStation, ..default_params() }, fixtures::expected_lb18_ub40_l18_bf3_v1_signal, fixtures::expected_lb18_ub40_l18_bf3_v1_pred),
            ("LB18_UB40_L18_BF5_V0", GriffithsPredictorParams { lower_bound: 18, upper_bound: 40, length: 18, bars_forward: 5, predictor_mode: GriffithsPredictorMode::Article, ..default_params() }, fixtures::expected_lb18_ub40_l18_bf5_v0_signal, fixtures::expected_lb18_ub40_l18_bf5_v0_pred),
            ("LB18_UB40_L18_BF5_V1", GriffithsPredictorParams { lower_bound: 18, upper_bound: 40, length: 18, bars_forward: 5, predictor_mode: GriffithsPredictorMode::TradeStation, ..default_params() }, fixtures::expected_lb18_ub40_l18_bf5_v1_signal, fixtures::expected_lb18_ub40_l18_bf5_v1_pred),
            ("LB18_UB40_L40_BF1_V0", GriffithsPredictorParams { lower_bound: 18, upper_bound: 40, length: 40, bars_forward: 1, predictor_mode: GriffithsPredictorMode::Article, ..default_params() }, fixtures::expected_lb18_ub40_l40_bf1_v0_signal, fixtures::expected_lb18_ub40_l40_bf1_v0_pred),
            ("LB18_UB40_L40_BF1_V1", GriffithsPredictorParams { lower_bound: 18, upper_bound: 40, length: 40, bars_forward: 1, predictor_mode: GriffithsPredictorMode::TradeStation, ..default_params() }, fixtures::expected_lb18_ub40_l40_bf1_v1_signal, fixtures::expected_lb18_ub40_l40_bf1_v1_pred),
            ("LB18_UB40_L40_BF2_V0", GriffithsPredictorParams { lower_bound: 18, upper_bound: 40, length: 40, bars_forward: 2, predictor_mode: GriffithsPredictorMode::Article, ..default_params() }, fixtures::expected_lb18_ub40_l40_bf2_v0_signal, fixtures::expected_lb18_ub40_l40_bf2_v0_pred),
            ("LB18_UB40_L40_BF2_V1", GriffithsPredictorParams { lower_bound: 18, upper_bound: 40, length: 40, bars_forward: 2, predictor_mode: GriffithsPredictorMode::TradeStation, ..default_params() }, fixtures::expected_lb18_ub40_l40_bf2_v1_signal, fixtures::expected_lb18_ub40_l40_bf2_v1_pred),
            ("LB18_UB40_L40_BF3_V0", GriffithsPredictorParams { lower_bound: 18, upper_bound: 40, length: 40, bars_forward: 3, predictor_mode: GriffithsPredictorMode::Article, ..default_params() }, fixtures::expected_lb18_ub40_l40_bf3_v0_signal, fixtures::expected_lb18_ub40_l40_bf3_v0_pred),
            ("LB18_UB40_L40_BF3_V1", GriffithsPredictorParams { lower_bound: 18, upper_bound: 40, length: 40, bars_forward: 3, predictor_mode: GriffithsPredictorMode::TradeStation, ..default_params() }, fixtures::expected_lb18_ub40_l40_bf3_v1_signal, fixtures::expected_lb18_ub40_l40_bf3_v1_pred),
            ("LB18_UB40_L40_BF5_V0", GriffithsPredictorParams { lower_bound: 18, upper_bound: 40, length: 40, bars_forward: 5, predictor_mode: GriffithsPredictorMode::Article, ..default_params() }, fixtures::expected_lb18_ub40_l40_bf5_v0_signal, fixtures::expected_lb18_ub40_l40_bf5_v0_pred),
            ("LB18_UB40_L40_BF5_V1", GriffithsPredictorParams { lower_bound: 18, upper_bound: 40, length: 40, bars_forward: 5, predictor_mode: GriffithsPredictorMode::TradeStation, ..default_params() }, fixtures::expected_lb18_ub40_l40_bf5_v1_signal, fixtures::expected_lb18_ub40_l40_bf5_v1_pred),
            ("LB10_UB40_L54_BF1_V0", GriffithsPredictorParams { lower_bound: 10, upper_bound: 40, length: 54, bars_forward: 1, predictor_mode: GriffithsPredictorMode::Article, ..default_params() }, fixtures::expected_lb10_ub40_l54_bf1_v0_signal, fixtures::expected_lb10_ub40_l54_bf1_v0_pred),
            ("LB10_UB40_L54_BF1_V1", GriffithsPredictorParams { lower_bound: 10, upper_bound: 40, length: 54, bars_forward: 1, predictor_mode: GriffithsPredictorMode::TradeStation, ..default_params() }, fixtures::expected_lb10_ub40_l54_bf1_v1_signal, fixtures::expected_lb10_ub40_l54_bf1_v1_pred),
            ("LB10_UB40_L54_BF2_V0", GriffithsPredictorParams { lower_bound: 10, upper_bound: 40, length: 54, bars_forward: 2, predictor_mode: GriffithsPredictorMode::Article, ..default_params() }, fixtures::expected_lb10_ub40_l54_bf2_v0_signal, fixtures::expected_lb10_ub40_l54_bf2_v0_pred),
            ("LB10_UB40_L54_BF2_V1", GriffithsPredictorParams { lower_bound: 10, upper_bound: 40, length: 54, bars_forward: 2, predictor_mode: GriffithsPredictorMode::TradeStation, ..default_params() }, fixtures::expected_lb10_ub40_l54_bf2_v1_signal, fixtures::expected_lb10_ub40_l54_bf2_v1_pred),
            ("LB10_UB40_L54_BF3_V0", GriffithsPredictorParams { lower_bound: 10, upper_bound: 40, length: 54, bars_forward: 3, predictor_mode: GriffithsPredictorMode::Article, ..default_params() }, fixtures::expected_lb10_ub40_l54_bf3_v0_signal, fixtures::expected_lb10_ub40_l54_bf3_v0_pred),
            ("LB10_UB40_L54_BF3_V1", GriffithsPredictorParams { lower_bound: 10, upper_bound: 40, length: 54, bars_forward: 3, predictor_mode: GriffithsPredictorMode::TradeStation, ..default_params() }, fixtures::expected_lb10_ub40_l54_bf3_v1_signal, fixtures::expected_lb10_ub40_l54_bf3_v1_pred),
            ("LB10_UB40_L54_BF5_V0", GriffithsPredictorParams { lower_bound: 10, upper_bound: 40, length: 54, bars_forward: 5, predictor_mode: GriffithsPredictorMode::Article, ..default_params() }, fixtures::expected_lb10_ub40_l54_bf5_v0_signal, fixtures::expected_lb10_ub40_l54_bf5_v0_pred),
            ("LB10_UB40_L54_BF5_V1", GriffithsPredictorParams { lower_bound: 10, upper_bound: 40, length: 54, bars_forward: 5, predictor_mode: GriffithsPredictorMode::TradeStation, ..default_params() }, fixtures::expected_lb10_ub40_l54_bf5_v1_signal, fixtures::expected_lb10_ub40_l54_bf5_v1_pred),
            ("LB12_UB24_L24_BF1_V0", GriffithsPredictorParams { lower_bound: 12, upper_bound: 24, length: 24, bars_forward: 1, predictor_mode: GriffithsPredictorMode::Article, ..default_params() }, fixtures::expected_lb12_ub24_l24_bf1_v0_signal, fixtures::expected_lb12_ub24_l24_bf1_v0_pred),
            ("LB12_UB24_L24_BF1_V1", GriffithsPredictorParams { lower_bound: 12, upper_bound: 24, length: 24, bars_forward: 1, predictor_mode: GriffithsPredictorMode::TradeStation, ..default_params() }, fixtures::expected_lb12_ub24_l24_bf1_v1_signal, fixtures::expected_lb12_ub24_l24_bf1_v1_pred),
            ("LB12_UB24_L24_BF2_V0", GriffithsPredictorParams { lower_bound: 12, upper_bound: 24, length: 24, bars_forward: 2, predictor_mode: GriffithsPredictorMode::Article, ..default_params() }, fixtures::expected_lb12_ub24_l24_bf2_v0_signal, fixtures::expected_lb12_ub24_l24_bf2_v0_pred),
            ("LB12_UB24_L24_BF2_V1", GriffithsPredictorParams { lower_bound: 12, upper_bound: 24, length: 24, bars_forward: 2, predictor_mode: GriffithsPredictorMode::TradeStation, ..default_params() }, fixtures::expected_lb12_ub24_l24_bf2_v1_signal, fixtures::expected_lb12_ub24_l24_bf2_v1_pred),
            ("LB12_UB24_L24_BF3_V0", GriffithsPredictorParams { lower_bound: 12, upper_bound: 24, length: 24, bars_forward: 3, predictor_mode: GriffithsPredictorMode::Article, ..default_params() }, fixtures::expected_lb12_ub24_l24_bf3_v0_signal, fixtures::expected_lb12_ub24_l24_bf3_v0_pred),
            ("LB12_UB24_L24_BF3_V1", GriffithsPredictorParams { lower_bound: 12, upper_bound: 24, length: 24, bars_forward: 3, predictor_mode: GriffithsPredictorMode::TradeStation, ..default_params() }, fixtures::expected_lb12_ub24_l24_bf3_v1_signal, fixtures::expected_lb12_ub24_l24_bf3_v1_pred),
            ("LB12_UB24_L24_BF5_V0", GriffithsPredictorParams { lower_bound: 12, upper_bound: 24, length: 24, bars_forward: 5, predictor_mode: GriffithsPredictorMode::Article, ..default_params() }, fixtures::expected_lb12_ub24_l24_bf5_v0_signal, fixtures::expected_lb12_ub24_l24_bf5_v0_pred),
            ("LB12_UB24_L24_BF5_V1", GriffithsPredictorParams { lower_bound: 12, upper_bound: 24, length: 24, bars_forward: 5, predictor_mode: GriffithsPredictorMode::TradeStation, ..default_params() }, fixtures::expected_lb12_ub24_l24_bf5_v1_signal, fixtures::expected_lb12_ub24_l24_bf5_v1_pred),
        ];

        assert_eq!(cases.len(), 32);
        for &(case_name, ref params, sig_fn, pred_fn) in cases {
            let expected_sig = sig_fn();
            let expected_pred = pred_fn();
            let mut indicator = GriffithsPredictor::new(params).unwrap();
            let prime_count = 4_usize.max(params.length as usize);

            for (bar_index, &sample) in input_close.iter().enumerate() {
                let computed = indicator.update(sample);
                assert_eq!(
                    indicator.is_primed(),
                    bar_index + 1 >= prime_count,
                    "{case_name}[{bar_index}] primed"
                );
                assert_close_or_nan(
                    computed.signal,
                    expected_sig[bar_index],
                    &format!("{case_name}[{bar_index}] signal"),
                );
                assert_close_or_nan(
                    computed.prediction,
                    expected_pred[bar_index],
                    &format!("{case_name}[{bar_index}] pred"),
                );
                assert_close_or_nan(
                    indicator.signal(),
                    expected_sig[bar_index],
                    &format!("{case_name}[{bar_index}] getter signal"),
                );
                assert_close_or_nan(
                    indicator.prediction(),
                    expected_pred[bar_index],
                    &format!("{case_name}[{bar_index}] getter pred"),
                );
            }

            let state = indicator.state();
            assert_eq!(state.coefficients.len(), (params.length as usize) + 1);
            assert_eq!(state.coefficients[0], 0.0);
            assert_eq!(state.coefficients[params.length as usize], 0.0);
        }
    }

    #[test]
    fn mnemonics_metadata_and_entity_routing() {
        assert_eq!(mnemonic(&default_params()), "gp(18, 40, 18, 2)");
        assert_eq!(prediction_mnemonic(&default_params()), "gp-pred(18, 40, 18, 2)");

        assert_eq!(
            mnemonic(&GriffithsPredictorParams {
                bar_component: Some(DEFAULT_BAR_COMPONENT),
                quote_component: Some(DEFAULT_QUOTE_COMPONENT),
                trade_component: Some(DEFAULT_TRADE_COMPONENT),
                ..default_params()
            }),
            "gp(18, 40, 18, 2)"
        );
        assert_eq!(
            mnemonic(&GriffithsPredictorParams {
                predictor_mode: GriffithsPredictorMode::TradeStation,
                ..default_params()
            }),
            "gp(18, 40, 18, 2, tradestation)"
        );
        assert_eq!(
            mnemonic(&GriffithsPredictorParams {
                lower_bound: 12,
                upper_bound: 24,
                length: 24,
                bars_forward: 3,
                bar_component: Some(BarComponent::Median),
                ..default_params()
            }),
            "gp(12, 24, 24, 3, hl/2)"
        );
        assert_eq!(
            mnemonic(&GriffithsPredictorParams {
                lower_bound: 12,
                upper_bound: 24,
                length: 24,
                bars_forward: 3,
                quote_component: Some(QuoteComponent::Bid),
                ..default_params()
            }),
            "gp(12, 24, 24, 3, b)"
        );
        assert_eq!(
            mnemonic(&GriffithsPredictorParams {
                lower_bound: 12,
                upper_bound: 24,
                length: 24,
                bars_forward: 3,
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "gp(12, 24, 24, 3, v)"
        );
        assert_eq!(
            mnemonic(&GriffithsPredictorParams {
                lower_bound: 12,
                upper_bound: 24,
                length: 24,
                bars_forward: 3,
                bar_component: Some(BarComponent::Typical),
                quote_component: Some(QuoteComponent::Ask),
                ..default_params()
            }),
            "gp(12, 24, 24, 3, hlc/3, a)"
        );
        assert_eq!(
            mnemonic(&GriffithsPredictorParams {
                lower_bound: 12,
                upper_bound: 24,
                length: 24,
                bars_forward: 3,
                predictor_mode: GriffithsPredictorMode::TradeStation,
                bar_component: Some(BarComponent::Weighted),
                quote_component: Some(QuoteComponent::WeightedMid),
                trade_component: Some(TradeComponent::Volume),
            }),
            "gp(12, 24, 24, 3, tradestation, hlcc/4, (bas+abs)/(bs+as), v)"
        );

        let indicator = GriffithsPredictor::new_default().unwrap();
        let meta = indicator.metadata();
        assert_eq!(meta.identifier, Identifier::GriffithsPredictor);
        assert_eq!(meta.mnemonic, "gp(18, 40, 18, 2)");
        assert_eq!(meta.outputs.len(), 2);
        assert_eq!(meta.outputs[0].kind, GriffithsPredictorOutput::Signal as i32);
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);
        assert_eq!(meta.outputs[0].mnemonic, "gp(18, 40, 18, 2)");
        assert_eq!(meta.outputs[1].kind, GriffithsPredictorOutput::Prediction as i32);
        assert_eq!(meta.outputs[1].shape, Shape::Scalar);
        assert_eq!(meta.outputs[1].mnemonic, "gp-pred(18, 40, 18, 2)");

        let desc = descriptor_of(Identifier::GriffithsPredictor).unwrap();
        assert_eq!(desc.family, "John Ehlers");
        assert_eq!(desc.adaptivity, Adaptivity::Adaptive);
        assert_eq!(desc.input_requirement, InputRequirement::ScalarInput);
        assert_eq!(desc.volume_usage, VolumeUsage::NoVolume);
        assert_eq!(desc.outputs.len(), 2);
        assert_eq!(desc.outputs[0].role, Role::Oscillator);
        assert_eq!(desc.outputs[0].pane, Pane::Own);
        assert_eq!(desc.outputs[1].role, Role::Signal);
        assert_eq!(desc.outputs[1].pane, Pane::Own);

        let input_open = inputs::test_open();
        let input_high = inputs::test_high();
        let input_low = inputs::test_low();
        let input_close = inputs::test_input();
        let mut bar_ind = GriffithsPredictor::new(&GriffithsPredictorParams {
            bar_component: Some(BarComponent::Open),
            ..default_params()
        })
        .unwrap();
        let mut direct_open = GriffithsPredictor::new_default().unwrap();
        for bar_index in 0..40 {
            let bar = Bar::new(
                bar_index as i64,
                input_open[bar_index],
                input_high[bar_index],
                input_low[bar_index],
                input_close[bar_index],
                1000.0,
            );
            let wrapped = bar_ind.update_bar(&bar);
            let direct = direct_open.update(input_open[bar_index]);
            assert_eq!(wrapped.len(), 2);
            let sig_scalar = wrapped[0].downcast_ref::<Scalar>().unwrap();
            let pred_scalar = wrapped[1].downcast_ref::<Scalar>().unwrap();
            assert_close_or_nan(sig_scalar.value, direct.signal, "bar sig");
            assert_close_or_nan(pred_scalar.value, direct.prediction, "bar pred");
        }
    }

    #[test]
    fn horizon_invariants_nan_overflow_reset_and_validation() {
        let input_close = inputs::test_input();

        let mut one_article = GriffithsPredictor::new(&GriffithsPredictorParams {
            bars_forward: 1,
            predictor_mode: GriffithsPredictorMode::Article,
            ..default_params()
        })
        .unwrap();
        let mut one_ts = GriffithsPredictor::new(&GriffithsPredictorParams {
            bars_forward: 1,
            predictor_mode: GriffithsPredictorMode::TradeStation,
            ..default_params()
        })
        .unwrap();
        let mut five_article = GriffithsPredictor::new(&GriffithsPredictorParams {
            bars_forward: 5,
            predictor_mode: GriffithsPredictorMode::Article,
            ..default_params()
        })
        .unwrap();
        let mut five_ts = GriffithsPredictor::new(&GriffithsPredictorParams {
            bars_forward: 5,
            predictor_mode: GriffithsPredictorMode::TradeStation,
            ..default_params()
        })
        .unwrap();

        let mut diverged = false;
        for &sample in &input_close {
            let out_one_a = one_article.update(sample);
            let out_one_t = one_ts.update(sample);
            assert_close_or_nan(out_one_a.prediction, out_one_t.prediction, "bf=1 pred");

            let out_five_a = five_article.update(sample);
            let out_five_t = five_ts.update(sample);
            assert_eq!(one_article.state(), one_ts.state());
            assert_eq!(one_article.state(), five_article.state());
            assert_eq!(five_article.state(), five_ts.state());
            if five_article.is_primed() && (out_five_a.prediction - out_five_t.prediction).abs() > 1e-8 {
                diverged = true;
            }
        }
        assert!(diverged);

        let mut subject = GriffithsPredictor::new_default().unwrap();
        let mut clean = GriffithsPredictor::new_default().unwrap();
        for (bar_index, &sample) in input_close[..50].iter().enumerate() {
            if bar_index == 0 || bar_index == 17 || bar_index == 25 {
                let before = subject.state();
                let nan_out = subject.update(f64::NAN);
                assert!(nan_out.signal.is_nan());
                assert!(nan_out.prediction.is_nan());
                assert_eq!(subject.state(), before);
            }
            let sub_out = subject.update(sample);
            let clean_out = clean.update(sample);
            assert_close_or_nan(sub_out.signal, clean_out.signal, "nan skip sig");
            assert_close_or_nan(sub_out.prediction, clean_out.prediction, "nan skip pred");
        }

        let before_inf = subject.state();
        assert!(subject.try_update(f64::INFINITY).is_err());
        assert_eq!(subject.state(), before_inf);

        let mut overflow_ind = GriffithsPredictor::new_default().unwrap();
        overflow_ind.update(0.0);
        overflow_ind.update(0.0);
        overflow_ind.update(-1e308);
        let before_overflow = overflow_ind.state();
        assert!(overflow_ind.try_update(1e308).is_err());
        assert_eq!(overflow_ind.state(), before_overflow);

        subject.reset();
        let mut fresh = GriffithsPredictor::new_default().unwrap();
        assert_eq!(subject.state(), fresh.state());
        for &sample in &input_close[..30] {
            assert_close_or_nan(
                subject.update(sample).prediction,
                fresh.update(sample).prediction,
                "post-reset",
            );
        }

        for bad in [
            GriffithsPredictorParams { lower_bound: 2, ..default_params() },
            GriffithsPredictorParams { lower_bound: 40, upper_bound: 40, ..default_params() },
            GriffithsPredictorParams { upper_bound: 201, ..default_params() },
            GriffithsPredictorParams { length: 1, ..default_params() },
            GriffithsPredictorParams { length: 201, ..default_params() },
            GriffithsPredictorParams { bars_forward: 0, ..default_params() },
            GriffithsPredictorParams { bars_forward: 201, ..default_params() },
        ] {
            assert!(GriffithsPredictor::new(&bad).is_err());
        }
    }
}
