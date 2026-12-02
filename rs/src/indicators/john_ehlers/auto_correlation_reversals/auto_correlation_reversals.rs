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

const TWO_PI: f64 = 2.0 * PI;
const BOOK_HIGHPASS_PERIOD: f64 = 48.0;
const MAX_HISTORY_LENGTH: usize = 1_000_000;

/// Enumerates the outputs of Ehlers' Autocorrelation Reversals (ACR) indicator.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum AutoCorrelationReversalsOutput {
    /// Binary reversal pulse (`1.0` when sign changes exceed threshold, else `0.0`).
    Reversal = 1,
    /// Count of active lags whose mapped correlation strictly crossed `0.5`.
    SignChanges = 2,
}

impl AutoCorrelationReversalsOutput {
    /// Returns the camelCase output name matching Go's JSON representation.
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Reversal => "reversal",
            Self::SignChanges => "signChanges",
        }
    }
}

impl std::fmt::Display for AutoCorrelationReversalsOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

/// Selects the high-pass cutoff source mode for `AutoCorrelationReversals`.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum AutoCorrelationReversalsSource {
    /// Cycle Analytics for Traders (2013), Listing 8-4 literal 48-bar high-pass cutoff (default).
    Book = 0,
    /// Research correction honoring the configured `highpass_period` parameter.
    ConfiguredHighpass = 1,
}

impl AutoCorrelationReversalsSource {
    /// Returns the canonical string identifier for this source mode.
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Book => "book",
            Self::ConfiguredHighpass => "configured-highpass",
        }
    }

    /// Parses a source mode from its canonical string representation.
    pub fn from_str(text: &str) -> Option<Self> {
        match text {
            "book" => Some(Self::Book),
            "configured-highpass" => Some(Self::ConfiguredHighpass),
            _ => None,
        }
    }
}

impl std::fmt::Display for AutoCorrelationReversalsSource {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

pub type Source = AutoCorrelationReversalsSource;

/// Parameters for Ehlers' Autocorrelation Reversals (`ACR`) indicator.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct AutoCorrelationReversalsParams {
    /// First active correlation lag (`>= 3`). Default is `3`.
    pub min_lag: i32,
    /// Last active correlation lag (`>= min_lag`). Default is `48`.
    pub max_lag: i32,
    /// Pearson window length (`>= 0`; `0` selects lag-dependent `M = lag`). Default is `3`.
    pub averaging_length: i32,
    /// Two-pole roofing high-pass cutoff period in bars (`>= 5.0`). Default is `48.0`.
    pub highpass_period: f64,
    /// Two-pole SuperSmoother cutoff period in bars (`>= 2.0`). Default is `10.0`.
    pub smoothing_period: f64,
    /// Strict crossing count threshold (`>= 0`; reversal triggers when `count > threshold`). Default is `24`.
    pub sign_change_threshold: i32,
    /// Source mode: `Book` (default) or `ConfiguredHighpass`.
    pub source: AutoCorrelationReversalsSource,
    /// Bar component to extract (`None` defaults to `Close` and is omitted from the mnemonic).
    pub bar_component: Option<BarComponent>,
    /// Quote component to extract (`None` defaults to `Mid` and is omitted from the mnemonic).
    pub quote_component: Option<QuoteComponent>,
    /// Trade component to extract (`None` defaults to `Price` and is omitted from the mnemonic).
    pub trade_component: Option<TradeComponent>,
}

pub type Params = AutoCorrelationReversalsParams;

impl Default for AutoCorrelationReversalsParams {
    fn default() -> Self {
        Self {
            min_lag: 3,
            max_lag: 48,
            averaging_length: 3,
            highpass_period: 48.0,
            smoothing_period: 10.0,
            sign_change_threshold: 24,
            source: AutoCorrelationReversalsSource::Book,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Returns Ehlers' 2013 Book Listing 8-4 default parameters.
pub fn default_params() -> AutoCorrelationReversalsParams {
    AutoCorrelationReversalsParams::default()
}

/// Formats a float parameter cleanly for mnemonics without `-0`.
pub fn format_number(number: f64) -> String {
    let normalized = if number == 0.0 { 0.0 } else { number };
    format!("{normalized}")
}

fn format_mnemonic(prefix: &str, params: &AutoCorrelationReversalsParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let comp_suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    let source_tag = if params.source == AutoCorrelationReversalsSource::ConfiguredHighpass {
        ", configured-highpass"
    } else {
        ""
    };
    let highpass_text = format_number(params.highpass_period);
    let smoothing_text = format_number(params.smoothing_period);
    format!(
        "{prefix}({}, {}, {}, {highpass_text}, {smoothing_text}, {}{source_tag}{comp_suffix})",
        params.min_lag,
        params.max_lag,
        params.averaging_length,
        params.sign_change_threshold
    )
}

/// Builds the primary reversal mnemonic for `AutoCorrelationReversals`.
pub fn mnemonic(params: &AutoCorrelationReversalsParams) -> String {
    format_mnemonic("acr", params)
}

/// Builds the secondary sign-changes mnemonic for `AutoCorrelationReversals`.
pub fn sign_changes_mnemonic(params: &AutoCorrelationReversalsParams) -> String {
    format_mnemonic("acr-sc", params)
}

/// Paired output returned by `AutoCorrelationReversals::update`.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct AutoCorrelationReversalsResult {
    pub reversal: f64,
    pub sign_changes: f64,
}

/// Immutable diagnostic snapshot of committed internal state.
#[derive(Debug, Clone, PartialEq)]
pub struct AutoCorrelationReversalsState {
    pub high_pass: f64,
    pub filtered: f64,
    pub correlations: Vec<f64>,
    pub previous_correlations: Vec<f64>,
    pub sign_changes: usize,
    pub reversal: f64,
}

/// Validated numeric parameters for `AutoCorrelationReversals`.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ResolvedAutoCorrelationReversalsParams {
    pub min_lag: usize,
    pub max_lag: usize,
    pub averaging_length: usize,
    pub highpass_period: f64,
    pub smoothing_period: f64,
    pub sign_change_threshold: usize,
    pub source: AutoCorrelationReversalsSource,
}

#[derive(Debug, Clone, Copy)]
struct RoofCoefficients {
    hp0: f64,
    hp1: f64,
    hp2: f64,
    ss1: f64,
    ss2: f64,
    ss3: f64,
}

fn unavailable_output() -> AutoCorrelationReversalsResult {
    AutoCorrelationReversalsResult {
        reversal: f64::NAN,
        sign_changes: f64::NAN,
    }
}

fn compute_roof_coefficients(
    highpass_period: f64,
    smoothing_period: f64,
) -> Result<RoofCoefficients, String> {
    let angle = TWO_PI / (SQRT_2 * highpass_period);
    let cosine = angle.cos();
    let alpha = (cosine + angle.sin() - 1.0) / cosine;
    let pole = 1.0 - alpha;
    let attenuation = (-SQRT_2 * PI / smoothing_period).exp();
    let hp0 = (1.0 - alpha / 2.0) * (1.0 - alpha / 2.0);
    let hp1 = 2.0 * pole;
    let hp2 = pole * pole;
    let ss2 = 2.0 * attenuation * (SQRT_2 * PI / smoothing_period).cos();
    let ss3 = -attenuation * attenuation;
    let ss1 = 1.0 - ss2 - ss3;

    if !(pole > 0.0 && pole < 1.0 && attenuation > 0.0 && attenuation < 1.0 && ss1 > 0.0)
        || !hp0.is_finite()
        || !hp1.is_finite()
        || !hp2.is_finite()
        || !ss1.is_finite()
        || !ss2.is_finite()
        || !ss3.is_finite()
    {
        return Err("periods must produce finite resolvable stable coefficients".to_string());
    }

    Ok(RoofCoefficients {
        hp0,
        hp1,
        hp2,
        ss1,
        ss2,
        ss3,
    })
}

/// Ehlers' 2013 Autocorrelation Reversals (`ACR`) indicator.
pub struct AutoCorrelationReversals {
    resolved: ResolvedAutoCorrelationReversalsParams,
    effective_highpass: f64,
    history_length: usize,
    active_lag_count: usize,
    coefficients: RoofCoefficients,
    x1: f64,
    x2: f64,
    h1: f64,
    h2: f64,
    f1: f64,
    f2: f64,
    history: Vec<f64>,
    correlations: Vec<f64>,
    previous_correlations: Vec<f64>,
    latest_sign_changes: usize,
    latest_reversal: f64,
    sample_count: usize,
    last_output: AutoCorrelationReversalsResult,
    metadata: Metadata,
    bar_func: fn(&Bar) -> f64,
    quote_func: fn(&Quote) -> f64,
    trade_func: fn(&Trade) -> f64,
}

impl AutoCorrelationReversals {
    /// Creates a new `AutoCorrelationReversals` from validated parameters.
    pub fn new(params: &AutoCorrelationReversalsParams) -> Result<Self, String> {
        if params.min_lag < 3 || params.min_lag as usize > MAX_HISTORY_LENGTH {
            return Err("min_lag must be an integer >= 3".to_string());
        }
        if params.max_lag < params.min_lag || params.max_lag as usize > MAX_HISTORY_LENGTH {
            return Err("max_lag must be an integer >= min_lag".to_string());
        }
        if params.averaging_length < 0 || params.averaging_length as usize > MAX_HISTORY_LENGTH {
            return Err("averaging_length must be an integer >= 0".to_string());
        }
        if !params.highpass_period.is_finite() || params.highpass_period < 5.0 {
            return Err("highpass_period must be a finite real >= 5.0".to_string());
        }
        if !params.smoothing_period.is_finite() || params.smoothing_period < 2.0 {
            return Err("smoothing_period must be a finite real >= 2.0".to_string());
        }
        if params.sign_change_threshold < 0 {
            return Err("sign_change_threshold must be an integer >= 0".to_string());
        }

        let min_lag = params.min_lag as usize;
        let max_lag = params.max_lag as usize;
        let averaging_length = params.averaging_length as usize;
        let sign_change_threshold = params.sign_change_threshold as usize;

        let window_tail = if averaging_length > 0 {
            averaging_length
        } else {
            max_lag
        };
        let history_length = max_lag
            .checked_add(window_tail)
            .filter(|&length| length > 0 && length <= MAX_HISTORY_LENGTH)
            .ok_or_else(|| "history length exceeds maximum supported limit".to_string())?;
        let active_lag_count = max_lag - min_lag + 1;

        let effective_highpass = if params.source == AutoCorrelationReversalsSource::Book {
            BOOK_HIGHPASS_PERIOD
        } else {
            params.highpass_period
        };
        let coefficients =
            compute_roof_coefficients(effective_highpass, params.smoothing_period)?;

        let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);

        let primary_mnemonic = mnemonic(params);
        let primary_description = format!("Autocorrelation reversals {primary_mnemonic}");
        let secondary_mnemonic = sign_changes_mnemonic(params);
        let secondary_description =
            format!("Autocorrelation reversals sign changes {secondary_mnemonic}");

        let metadata = build_metadata(
            Identifier::AutoCorrelationReversals,
            &primary_mnemonic,
            &primary_description,
            &[
                OutputText {
                    mnemonic: primary_mnemonic.clone(),
                    description: primary_description.clone(),
                },
                OutputText {
                    mnemonic: secondary_mnemonic,
                    description: secondary_description,
                },
            ],
        );

        Ok(Self {
            resolved: ResolvedAutoCorrelationReversalsParams {
                min_lag,
                max_lag,
                averaging_length,
                highpass_period: params.highpass_period,
                smoothing_period: params.smoothing_period,
                sign_change_threshold,
                source: params.source,
            },
            effective_highpass,
            history_length,
            active_lag_count,
            coefficients,
            x1: 0.0,
            x2: 0.0,
            h1: 0.0,
            h2: 0.0,
            f1: 0.0,
            f2: 0.0,
            history: vec![0.0; history_length],
            correlations: vec![0.0; active_lag_count],
            previous_correlations: vec![0.0; active_lag_count],
            latest_sign_changes: 0,
            latest_reversal: 0.0,
            sample_count: 0,
            last_output: unavailable_output(),
            metadata,
            bar_func: bar_component_value(bar_comp),
            quote_func: quote_component_value(quote_comp),
            trade_func: trade_component_value(trade_comp),
        })
    }

    /// Creates a new `AutoCorrelationReversals` with Listing 8-4 defaults.
    pub fn new_default() -> Result<Self, String> {
        Self::new(&default_params())
    }

    /// Creates a new `AutoCorrelationReversals`, panicking if parameters are invalid.
    pub fn create(params: AutoCorrelationReversalsParams) -> Self {
        Self::new(&params)
            .unwrap_or_else(|err| panic!("invalid AutoCorrelationReversalsParams: {err}"))
    }

    /// Resets streaming state while preserving configuration and coefficients.
    pub fn reset(&mut self) {
        self.x1 = 0.0;
        self.x2 = 0.0;
        self.h1 = 0.0;
        self.h2 = 0.0;
        self.f1 = 0.0;
        self.f2 = 0.0;
        self.history.fill(0.0);
        self.correlations.fill(0.0);
        self.previous_correlations.fill(0.0);
        self.latest_sign_changes = 0;
        self.latest_reversal = 0.0;
        self.sample_count = 0;
        self.last_output = unavailable_output();
    }

    pub fn parameters(&self) -> ResolvedAutoCorrelationReversalsParams {
        self.resolved
    }

    pub fn min_lag(&self) -> usize {
        self.resolved.min_lag
    }

    pub fn max_lag(&self) -> usize {
        self.resolved.max_lag
    }

    pub fn averaging_length(&self) -> usize {
        self.resolved.averaging_length
    }

    pub fn highpass_period(&self) -> f64 {
        self.resolved.highpass_period
    }

    pub fn effective_highpass_period(&self) -> f64 {
        self.effective_highpass
    }

    pub fn smoothing_period(&self) -> f64 {
        self.resolved.smoothing_period
    }

    pub fn sign_change_threshold(&self) -> usize {
        self.resolved.sign_change_threshold
    }

    pub fn source(&self) -> AutoCorrelationReversalsSource {
        self.resolved.source
    }

    pub fn warmup_bars(&self) -> usize {
        self.history_length
    }

    pub fn samples_seen(&self) -> usize {
        self.sample_count
    }

    pub fn reversal(&self) -> f64 {
        self.last_output.reversal
    }

    pub fn sign_changes(&self) -> f64 {
        self.last_output.sign_changes
    }

    pub fn output(&self) -> AutoCorrelationReversalsResult {
        self.last_output
    }

    pub fn state(&self) -> AutoCorrelationReversalsState {
        AutoCorrelationReversalsState {
            high_pass: self.h1,
            filtered: self.f1,
            correlations: self.correlations.clone(),
            previous_correlations: self.previous_correlations.clone(),
            sign_changes: self.latest_sign_changes,
            reversal: self.latest_reversal,
        }
    }

    /// Consumes one scalar sample and returns the reversal output pair or an error on invalid/overflowing input.
    pub fn try_update(&mut self, sample: f64) -> Result<AutoCorrelationReversalsResult, String> {
        if sample.is_infinite() {
            return Err("sample must be finite or NaN (missing sample)".to_string());
        }
        if sample.is_nan() {
            return Ok(unavailable_output());
        }

        let coeff = self.coefficients;
        let high = coeff.hp0 * (sample - 2.0 * self.x1 + self.x2)
            + coeff.hp1 * self.h1
            - coeff.hp2 * self.h2;
        let filtered = (coeff.ss1 * (high + self.h1)) / 2.0
            + coeff.ss2 * self.f1
            + coeff.ss3 * self.f2;
        if !high.is_finite() || !filtered.is_finite() {
            return Err("roofing arithmetic overflowed".to_string());
        }

        let mut next_history = Vec::with_capacity(self.history_length);
        next_history.push(filtered);
        next_history.extend_from_slice(&self.history[..self.history_length - 1]);

        let previous = self.correlations.clone();
        let mut correlations = previous.clone();
        let configured_window = self.resolved.averaging_length;
        let min_lag = self.resolved.min_lag;

        for index in 0..self.active_lag_count {
            let lag = min_lag + index;
            let window = if configured_window > 0 {
                configured_window
            } else {
                lag
            };
            let window_float = window as f64;

            let mut sum_x = 0.0;
            let mut sum_y = 0.0;
            let mut sum_xx = 0.0;
            let mut sum_xy = 0.0;
            let mut sum_yy = 0.0;
            for offset in 0..window {
                let sample_x = next_history[offset];
                let sample_y = next_history[lag + offset];
                sum_x += sample_x;
                sum_y += sample_y;
                sum_xx += sample_x * sample_x;
                sum_xy += sample_x * sample_y;
                sum_yy += sample_y * sample_y;
            }

            let var_x = window_float * sum_xx - sum_x * sum_x;
            let var_y = window_float * sum_yy - sum_y * sum_y;
            let denominator = var_x * var_y;
            if !sum_x.is_finite()
                || !sum_y.is_finite()
                || !sum_xx.is_finite()
                || !sum_xy.is_finite()
                || !sum_yy.is_finite()
                || !denominator.is_finite()
            {
                return Err("Pearson arithmetic overflowed".to_string());
            }
            if denominator > 0.0 {
                let numerator = window_float * sum_xy - sum_x * sum_y;
                correlations[index] = numerator / denominator.sqrt();
            }
            correlations[index] = 0.5 * (correlations[index] + 1.0);
            if !correlations[index].is_finite() {
                return Err("correlation arithmetic overflowed".to_string());
            }
        }

        let mut crossing_count = 0usize;
        for index in 0..self.active_lag_count {
            let current_value = correlations[index];
            let previous_value = previous[index];
            if (current_value > 0.5 && previous_value < 0.5)
                || (current_value < 0.5 && previous_value > 0.5)
            {
                crossing_count += 1;
            }
        }

        let reversal_value = if crossing_count > self.resolved.sign_change_threshold {
            1.0
        } else {
            0.0
        };

        self.x2 = self.x1;
        self.x1 = sample;
        self.h2 = self.h1;
        self.h1 = high;
        self.f2 = self.f1;
        self.f1 = filtered;
        self.history = next_history;
        self.correlations = correlations;
        self.previous_correlations = previous;
        self.latest_sign_changes = crossing_count;
        self.latest_reversal = reversal_value;
        self.sample_count += 1;

        let computed = if self.sample_count > self.history_length {
            AutoCorrelationReversalsResult {
                reversal: reversal_value,
                sign_changes: crossing_count as f64,
            }
        } else {
            unavailable_output()
        };
        self.last_output = computed;
        Ok(computed)
    }

    /// Consumes one scalar sample and returns the reversal output pair, panicking on non-NaN invalid/overflowing input.
    pub fn update(&mut self, sample: f64) -> AutoCorrelationReversalsResult {
        self.try_update(sample)
            .unwrap_or_else(|err| panic!("AutoCorrelationReversals::update failed: {err}"))
    }

    fn wrap_entity(time: i64, computed: AutoCorrelationReversalsResult) -> Output {
        vec![
            Box::new(Scalar {
                time,
                value: computed.reversal,
            }),
            Box::new(Scalar {
                time,
                value: computed.sign_changes,
            }),
        ]
    }
}

impl Indicator for AutoCorrelationReversals {
    fn is_primed(&self) -> bool {
        self.sample_count > self.history_length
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
    use crate::indicators::john_ehlers::auto_correlation_reversals::testdata as fixtures;
    use crate::indicators::john_ehlers::auto_correlation_reversals::testdata::testdata as inputs;

    const FIXTURE_TOLERANCE: f64 = 5e-13;
    const EXACT_TOLERANCE: f64 = 1e-14;

    fn assert_close_or_nan(actual_value: f64, expected_value: f64, tolerance: f64, label: &str) {
        if expected_value.is_nan() {
            assert!(
                actual_value.is_nan(),
                "{label}: expected NaN, got {actual_value}"
            );
            return;
        }
        let scale = 1.0_f64.max(expected_value.abs());
        assert!(
            !actual_value.is_nan() && (actual_value - expected_value).abs() <= tolerance * scale,
            "{label}: expected {expected_value:.17e}, got {actual_value:.17e}"
        );
    }

    fn run_reference_case(
        name: &str,
        params: AutoCorrelationReversalsParams,
        expected_reversal: Vec<f64>,
        expected_sign_changes: Vec<f64>,
    ) {
        let close_prices = inputs::test_input();
        assert_eq!(close_prices.len(), 252);
        let mut indicator = AutoCorrelationReversals::new(&params).unwrap();

        let expected_tail = if params.averaging_length > 0 {
            params.averaging_length as usize
        } else {
            params.max_lag as usize
        };
        let expected_warmup = params.max_lag as usize + expected_tail;
        assert_eq!(indicator.warmup_bars(), expected_warmup, "{name}: warmup_bars");
        assert!(!indicator.is_primed(), "{name}: premature priming");

        for (bar_index, &sample) in close_prices.iter().enumerate() {
            let computed = indicator.update(sample);
            assert_eq!(
                indicator.is_primed(),
                bar_index >= expected_warmup,
                "{name} bar {bar_index}: is_primed"
            );
            assert_close_or_nan(
                computed.reversal,
                expected_reversal[bar_index],
                FIXTURE_TOLERANCE,
                &format!("{name}[{bar_index}].reversal"),
            );
            assert_close_or_nan(
                computed.sign_changes,
                expected_sign_changes[bar_index],
                FIXTURE_TOLERANCE,
                &format!("{name}[{bar_index}].sign_changes"),
            );
            assert_close_or_nan(
                indicator.reversal(),
                expected_reversal[bar_index],
                FIXTURE_TOLERANCE,
                &format!("{name}[{bar_index}].reversal()"),
            );
            assert_close_or_nan(
                indicator.sign_changes(),
                expected_sign_changes[bar_index],
                FIXTURE_TOLERANCE,
                &format!("{name}[{bar_index}].sign_changes()"),
            );
        }
    }

    #[test]
    fn test_reference_fixtures() {
        let cases: Vec<(
            &str,
            AutoCorrelationReversalsParams,
            Vec<f64>,
            Vec<f64>,
        )> = vec![
            (
                "L03_L148_A3_HP48_LP10_T24_SRCbook",
                AutoCorrelationReversalsParams {
                    min_lag: 3,
                    max_lag: 48,
                    averaging_length: 3,
                    highpass_period: 48.0,
                    smoothing_period: 10.0,
                    sign_change_threshold: 24,
                    source: AutoCorrelationReversalsSource::Book,
                    ..Default::default()
                },
                fixtures::expected_l03_l148_a3_hp48_lp10_t24_srcbook_reversal(),
                fixtures::expected_l03_l148_a3_hp48_lp10_t24_srcbook_sign_changes(),
            ),
            (
                "L03_L148_A0_HP48_LP10_T24_SRCbook",
                AutoCorrelationReversalsParams {
                    averaging_length: 0,
                    ..Default::default()
                },
                fixtures::expected_l03_l148_a0_hp48_lp10_t24_srcbook_reversal(),
                fixtures::expected_l03_l148_a0_hp48_lp10_t24_srcbook_sign_changes(),
            ),
            (
                "L03_L148_A1_HP48_LP10_T24_SRCbook",
                AutoCorrelationReversalsParams {
                    averaging_length: 1,
                    ..Default::default()
                },
                fixtures::expected_l03_l148_a1_hp48_lp10_t24_srcbook_reversal(),
                fixtures::expected_l03_l148_a1_hp48_lp10_t24_srcbook_sign_changes(),
            ),
            (
                "L03_L148_A2_HP48_LP10_T24_SRCbook",
                AutoCorrelationReversalsParams {
                    averaging_length: 2,
                    ..Default::default()
                },
                fixtures::expected_l03_l148_a2_hp48_lp10_t24_srcbook_reversal(),
                fixtures::expected_l03_l148_a2_hp48_lp10_t24_srcbook_sign_changes(),
            ),
            (
                "L03_L148_A5_HP48_LP10_T24_SRCbook",
                AutoCorrelationReversalsParams {
                    averaging_length: 5,
                    ..Default::default()
                },
                fixtures::expected_l03_l148_a5_hp48_lp10_t24_srcbook_reversal(),
                fixtures::expected_l03_l148_a5_hp48_lp10_t24_srcbook_sign_changes(),
            ),
            (
                "L03_L148_A100_HP48_LP10_T24_SRCbook",
                AutoCorrelationReversalsParams {
                    averaging_length: 100,
                    ..Default::default()
                },
                fixtures::expected_l03_l148_a100_hp48_lp10_t24_srcbook_reversal(),
                fixtures::expected_l03_l148_a100_hp48_lp10_t24_srcbook_sign_changes(),
            ),
            (
                "L03_L148_A3_HP48_LP10_5_T24_SRCbook",
                AutoCorrelationReversalsParams {
                    smoothing_period: 10.5,
                    ..Default::default()
                },
                fixtures::expected_l03_l148_a3_hp48_lp10_5_t24_srcbook_reversal(),
                fixtures::expected_l03_l148_a3_hp48_lp10_5_t24_srcbook_sign_changes(),
            ),
            (
                "L03_L148_A3_HP48_LP20_T24_SRCbook",
                AutoCorrelationReversalsParams {
                    smoothing_period: 20.0,
                    ..Default::default()
                },
                fixtures::expected_l03_l148_a3_hp48_lp20_t24_srcbook_reversal(),
                fixtures::expected_l03_l148_a3_hp48_lp20_t24_srcbook_sign_changes(),
            ),
            (
                "L03_L148_A3_HP80_LP10_T24_SRCbook",
                AutoCorrelationReversalsParams {
                    highpass_period: 80.0,
                    source: AutoCorrelationReversalsSource::Book,
                    ..Default::default()
                },
                fixtures::expected_l03_l148_a3_hp80_lp10_t24_srcbook_reversal(),
                fixtures::expected_l03_l148_a3_hp80_lp10_t24_srcbook_sign_changes(),
            ),
            (
                "L03_L148_A3_HP80_LP10_T24_SRCconfigured_highpass",
                AutoCorrelationReversalsParams {
                    highpass_period: 80.0,
                    source: AutoCorrelationReversalsSource::ConfiguredHighpass,
                    ..Default::default()
                },
                fixtures::expected_l03_l148_a3_hp80_lp10_t24_srcconfigured_highpass_reversal(),
                fixtures::expected_l03_l148_a3_hp80_lp10_t24_srcconfigured_highpass_sign_changes(),
            ),
            (
                "L03_L124_A3_HP48_LP10_T12_SRCbook",
                AutoCorrelationReversalsParams {
                    max_lag: 24,
                    sign_change_threshold: 12,
                    ..Default::default()
                },
                fixtures::expected_l03_l124_a3_hp48_lp10_t12_srcbook_reversal(),
                fixtures::expected_l03_l124_a3_hp48_lp10_t12_srcbook_sign_changes(),
            ),
            (
                "L03_L148_A203_HP48_LP10_T24_SRCbook",
                AutoCorrelationReversalsParams {
                    averaging_length: 203,
                    ..Default::default()
                },
                fixtures::expected_l03_l148_a203_hp48_lp10_t24_srcbook_reversal(),
                fixtures::expected_l03_l148_a203_hp48_lp10_t24_srcbook_sign_changes(),
            ),
        ];

        for (name, params, expected_rev, expected_sc) in cases {
            run_reference_case(name, params, expected_rev, expected_sc);
        }
    }

    #[test]
    fn test_mnemonics_metadata_validation_reset_and_entities() {
        assert_eq!(format_number(-0.0), "0");
        assert_eq!(mnemonic(&default_params()), "acr(3, 48, 3, 48, 10, 24)");
        assert_eq!(
            sign_changes_mnemonic(&default_params()),
            "acr-sc(3, 48, 3, 48, 10, 24)"
        );
        assert_eq!(
            mnemonic(&AutoCorrelationReversalsParams {
                bar_component: Some(DEFAULT_BAR_COMPONENT),
                quote_component: Some(DEFAULT_QUOTE_COMPONENT),
                trade_component: Some(DEFAULT_TRADE_COMPONENT),
                ..Default::default()
            }),
            "acr(3, 48, 3, 48, 10, 24)"
        );
        assert_eq!(
            mnemonic(&AutoCorrelationReversalsParams {
                highpass_period: 80.0,
                smoothing_period: 10.5,
                source: AutoCorrelationReversalsSource::ConfiguredHighpass,
                ..Default::default()
            }),
            "acr(3, 48, 3, 80, 10.5, 24, configured-highpass)"
        );
        assert_eq!(
            mnemonic(&AutoCorrelationReversalsParams {
                bar_component: Some(BarComponent::Median),
                ..Default::default()
            }),
            "acr(3, 48, 3, 48, 10, 24, hl/2)"
        );
        assert_eq!(
            mnemonic(&AutoCorrelationReversalsParams {
                quote_component: Some(QuoteComponent::Bid),
                ..Default::default()
            }),
            "acr(3, 48, 3, 48, 10, 24, b)"
        );
        assert_eq!(
            mnemonic(&AutoCorrelationReversalsParams {
                trade_component: Some(TradeComponent::Volume),
                ..Default::default()
            }),
            "acr(3, 48, 3, 48, 10, 24, v)"
        );
        assert_eq!(
            mnemonic(&AutoCorrelationReversalsParams {
                source: AutoCorrelationReversalsSource::ConfiguredHighpass,
                bar_component: Some(BarComponent::Weighted),
                quote_component: Some(QuoteComponent::WeightedMid),
                trade_component: Some(TradeComponent::Volume),
                ..Default::default()
            }),
            "acr(3, 48, 3, 48, 10, 24, configured-highpass, hlcc/4, (bas+abs)/(bs+as), v)"
        );

        let mut indicator = AutoCorrelationReversals::new_default().unwrap();
        let meta = indicator.metadata();
        assert_eq!(meta.identifier, Identifier::AutoCorrelationReversals);
        assert_eq!(meta.mnemonic, "acr(3, 48, 3, 48, 10, 24)");
        assert_eq!(
            meta.description,
            "Autocorrelation reversals acr(3, 48, 3, 48, 10, 24)"
        );
        assert_eq!(meta.outputs.len(), 2);
        assert_eq!(
            meta.outputs[0].kind,
            AutoCorrelationReversalsOutput::Reversal as i32
        );
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);
        assert_eq!(meta.outputs[0].mnemonic, "acr(3, 48, 3, 48, 10, 24)");
        assert_eq!(
            meta.outputs[1].kind,
            AutoCorrelationReversalsOutput::SignChanges as i32
        );
        assert_eq!(meta.outputs[1].shape, Shape::Scalar);
        assert_eq!(meta.outputs[1].mnemonic, "acr-sc(3, 48, 3, 48, 10, 24)");

        let desc = descriptor_of(Identifier::AutoCorrelationReversals).unwrap();
        assert_eq!(desc.family, "John Ehlers");
        assert_eq!(desc.adaptivity, Adaptivity::Static);
        assert_eq!(desc.input_requirement, InputRequirement::ScalarInput);
        assert_eq!(desc.volume_usage, VolumeUsage::NoVolume);
        assert_eq!(desc.outputs[0].role, Role::Reversal);
        assert_eq!(desc.outputs[0].pane, Pane::Own);
        assert_eq!(desc.outputs[1].role, Role::BoundedOscillator);
        assert_eq!(desc.outputs[1].pane, Pane::Own);

        assert!(AutoCorrelationReversals::new(&AutoCorrelationReversalsParams {
            min_lag: 2,
            ..Default::default()
        })
        .is_err());
        assert!(AutoCorrelationReversals::new(&AutoCorrelationReversalsParams {
            min_lag: 10,
            max_lag: 9,
            ..Default::default()
        })
        .is_err());
        assert!(AutoCorrelationReversals::new(&AutoCorrelationReversalsParams {
            averaging_length: -1,
            ..Default::default()
        })
        .is_err());
        assert!(AutoCorrelationReversals::new(&AutoCorrelationReversalsParams {
            highpass_period: 4.9,
            ..Default::default()
        })
        .is_err());
        assert!(AutoCorrelationReversals::new(&AutoCorrelationReversalsParams {
            smoothing_period: 1.9,
            ..Default::default()
        })
        .is_err());
        assert!(AutoCorrelationReversals::new(&AutoCorrelationReversalsParams {
            sign_change_threshold: -1,
            ..Default::default()
        })
        .is_err());

        let close_prices = inputs::test_input();
        for &sample in &close_prices[..60] {
            indicator.update(sample);
        }
        let before_samples = indicator.samples_seen();
        let before_state = indicator.state();
        let nan_out = indicator.update(f64::NAN);
        assert!(nan_out.reversal.is_nan() && nan_out.sign_changes.is_nan());
        assert_eq!(indicator.samples_seen(), before_samples);
        assert!(indicator.try_update(f64::INFINITY).is_err());
        assert_eq!(indicator.state().high_pass, before_state.high_pass);

        indicator.reset();
        assert_eq!(indicator.samples_seen(), 0);
        assert!(!indicator.is_primed());

        let mut scalar_stream = AutoCorrelationReversals::new_default().unwrap();
        let mut bar_stream = AutoCorrelationReversals::new_default().unwrap();
        let mut quote_stream = AutoCorrelationReversals::new_default().unwrap();
        let mut trade_stream = AutoCorrelationReversals::new_default().unwrap();

        let opens = inputs::test_open();
        let highs = inputs::test_high();
        let lows = inputs::test_low();
        for index in 0..70 {
            let close_price = close_prices[index];
            let timestamp = index as i64;
            let scalar_out = scalar_stream.update_scalar(&Scalar {
                time: timestamp,
                value: close_price,
            });
            let bar_out = bar_stream.update_bar(&Bar {
                time: timestamp,
                open: opens[index],
                high: highs[index],
                low: lows[index],
                close: close_price,
                volume: 100.0,
            });
            let quote_out = quote_stream.update_quote(&Quote {
                time: timestamp,
                bid_price: close_price - 0.5,
                ask_price: close_price + 0.5,
                bid_size: 10.0,
                ask_size: 10.0,
            });
            let trade_out = trade_stream.update_trade(&Trade {
                time: timestamp,
                price: close_price,
                volume: 25.0,
            });
            for stream_index in 0..2 {
                let scalar_value = scalar_out[stream_index].downcast_ref::<Scalar>().unwrap().value;
                let bar_value = bar_out[stream_index].downcast_ref::<Scalar>().unwrap().value;
                let quote_value = quote_out[stream_index].downcast_ref::<Scalar>().unwrap().value;
                let trade_value = trade_out[stream_index].downcast_ref::<Scalar>().unwrap().value;
                assert_close_or_nan(bar_value, scalar_value, EXACT_TOLERANCE, "bar parity");
                assert_close_or_nan(quote_value, scalar_value, EXACT_TOLERANCE, "quote parity");
                assert_close_or_nan(trade_value, scalar_value, EXACT_TOLERANCE, "trade parity");
            }
        }
    }
}
