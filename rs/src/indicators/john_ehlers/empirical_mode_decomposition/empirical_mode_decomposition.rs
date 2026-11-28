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

pub const PEAK_AVERAGE_LENGTH: usize = 50;

/// Describes the outputs of Ehlers' `EmpiricalModeDecomposition`.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum EmpiricalModeDecompositionOutput {
    /// The `2 * period` simple moving average of the band-pass component.
    Trend = 1,
    /// The 50-bar simple moving average of confirmed held band-pass peaks.
    AveragePeak = 2,
    /// The upper mode threshold (`fraction * average_peak`).
    FractionAveragePeak = 3,
    /// The 50-bar simple moving average of confirmed held band-pass valleys.
    AverageValley = 4,
    /// The lower mode threshold (`fraction * average_valley`).
    FractionAverageValley = 5,
}

pub type OutputKind = EmpiricalModeDecompositionOutput;

impl EmpiricalModeDecompositionOutput {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Trend => "trend",
            Self::AveragePeak => "averagePeak",
            Self::FractionAveragePeak => "fractionAveragePeak",
            Self::AverageValley => "averageValley",
            Self::FractionAverageValley => "fractionAverageValley",
        }
    }
}

impl std::fmt::Display for EmpiricalModeDecompositionOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

/// Parameters to create an `EmpiricalModeDecomposition` instance.
///
/// Defaults correspond to Ehlers and Way's March 2010 complete EMD settings.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct EmpiricalModeDecompositionParams {
    /// Nominal center cycle period in bars (`>= 3`). Default is `20`.
    pub period: i32,
    /// Fractional half-bandwidth satisfying `0.0 < delta < period / 8.0`. Default is `0.5`.
    pub delta: f64,
    /// Mode-threshold scaling factor satisfying `0.0 <= fraction <= 1.0`. Default is `0.1`.
    pub fraction: f64,
    /// Bar component to extract (`None` defaults to `Close` and is omitted from the mnemonic).
    pub bar_component: Option<BarComponent>,
    /// Quote component to extract (`None` defaults to `Mid` and is omitted from the mnemonic).
    pub quote_component: Option<QuoteComponent>,
    /// Trade component to extract (`None` defaults to `Price` and is omitted from the mnemonic).
    pub trade_component: Option<TradeComponent>,
}

pub type Params = EmpiricalModeDecompositionParams;

impl Default for EmpiricalModeDecompositionParams {
    fn default() -> Self {
        Self {
            period: 20,
            delta: 0.5,
            fraction: 0.1,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Returns default Ehlers and Way March 2010 complete EMD parameters.
pub fn default_params() -> EmpiricalModeDecompositionParams {
    EmpiricalModeDecompositionParams::default()
}

/// Formats a float parameter cleanly for mnemonics without `-0`.
pub fn format_number(value: f64) -> String {
    let normalized = if value == 0.0 { 0.0 } else { value };
    format!("{normalized}")
}

fn format_mnemonic(prefix: &str, params: &EmpiricalModeDecompositionParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let comp_suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    let delta_text = format_number(params.delta);
    let fraction_text = format_number(params.fraction);
    format!(
        "{prefix}({}, {delta_text}, {fraction_text}{comp_suffix})",
        params.period
    )
}

/// Builds the primary trend mnemonic for `EmpiricalModeDecomposition`.
pub fn mnemonic(params: &EmpiricalModeDecompositionParams) -> String {
    format_mnemonic("emd", params)
}

/// Builds the average-peak mnemonic for `EmpiricalModeDecomposition`.
pub fn average_peak_mnemonic(params: &EmpiricalModeDecompositionParams) -> String {
    format_mnemonic("emd-avgpeak", params)
}

/// Builds the fraction-average-peak mnemonic for `EmpiricalModeDecomposition`.
pub fn fraction_average_peak_mnemonic(params: &EmpiricalModeDecompositionParams) -> String {
    format_mnemonic("emd-fpeak", params)
}

/// Builds the average-valley mnemonic for `EmpiricalModeDecomposition`.
pub fn average_valley_mnemonic(params: &EmpiricalModeDecompositionParams) -> String {
    format_mnemonic("emd-avgvalley", params)
}

/// Builds the fraction-average-valley mnemonic for `EmpiricalModeDecomposition`.
pub fn fraction_average_valley_mnemonic(params: &EmpiricalModeDecompositionParams) -> String {
    format_mnemonic("emd-fvalley", params)
}

/// Five scalar outputs emitted per sample by `EmpiricalModeDecomposition`.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct DecompositionOutput {
    pub trend: f64,
    pub average_peak: f64,
    pub fraction_average_peak: f64,
    pub average_valley: f64,
    pub fraction_average_valley: f64,
}

/// Immutable snapshot of committed internal EMD state.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct DecompositionState {
    pub accepted_samples: usize,
    pub band_pass: f64,
    pub peak: f64,
    pub valley: f64,
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ResolvedParams {
    pub period: usize,
    pub delta: f64,
    pub fraction: f64,
}

fn unavailable_output() -> DecompositionOutput {
    DecompositionOutput {
        trend: f64::NAN,
        average_peak: f64::NAN,
        fraction_average_peak: f64::NAN,
        average_valley: f64::NAN,
        fraction_average_valley: f64::NAN,
    }
}

fn window_average(
    newest_value: f64,
    ring: &[f64],
    head: usize,
    length: usize,
    prospective_count: usize,
) -> Result<f64, String> {
    if prospective_count < length {
        return Ok(f64::NAN);
    }
    let mut total = 0.0;
    total += newest_value;
    let mut cursor = head;
    for _ in 1..length {
        cursor = if cursor == 0 { length - 1 } else { cursor - 1 };
        total += ring[cursor];
    }
    if !total.is_finite() {
        return Err("moving-average arithmetic overflowed".to_string());
    }
    Ok(total / (length as f64))
}

/// Ehlers and Way's Empirical Mode Decomposition (TASC March 2010).
pub struct EmpiricalModeDecomposition {
    resolved: ResolvedParams,
    trend_length: usize,
    prime_count: usize,
    alpha: f64,
    gain: f64,
    feedback: f64,
    metadata: Metadata,
    sample_count: usize,
    price_previous: f64,
    price_older: f64,
    bp_previous: f64,
    bp_older: f64,
    peak: f64,
    valley: f64,
    bp_ring: Vec<f64>,
    bp_head: usize,
    peak_ring: [f64; PEAK_AVERAGE_LENGTH],
    peak_head: usize,
    valley_ring: [f64; PEAK_AVERAGE_LENGTH],
    valley_head: usize,
    last_output: DecompositionOutput,
    bar_func: fn(&Bar) -> f64,
    quote_func: fn(&Quote) -> f64,
    trade_func: fn(&Trade) -> f64,
}

impl EmpiricalModeDecomposition {
    /// Creates a new `EmpiricalModeDecomposition` with the supplied parameters.
    pub fn new(params: &EmpiricalModeDecompositionParams) -> Result<Self, String> {
        const INVALID: &str = "invalid empirical mode decomposition parameters";

        if params.period < 3 {
            return Err(format!("{INVALID}: period must be an integer >= 3"));
        }
        let period_usize = params.period as usize;
        let period_float = params.period as f64;
        if !params.delta.is_finite()
            || !(params.delta > 0.0 && params.delta < period_float / 8.0)
        {
            return Err(format!(
                "{INVALID}: delta must satisfy 0 < delta < period/8"
            ));
        }
        if !params.fraction.is_finite()
            || !(params.fraction >= 0.0 && params.fraction <= 1.0)
        {
            return Err(format!(
                "{INVALID}: fraction must satisfy 0 <= fraction <= 1"
            ));
        }

        let beta = (2.0 * PI / period_float).cos();
        let gamma = 1.0 / (4.0 * PI * params.delta / period_float).cos();
        let alpha = gamma - (gamma * gamma - 1.0).sqrt();
        if !(alpha > 0.0 && alpha < 1.0) {
            return Err(format!(
                "{INVALID}: delta must yield a representably stable coefficient"
            ));
        }

        let trend_length = 2 * period_usize;
        let prime_count = trend_length.max(PEAK_AVERAGE_LENGTH);

        let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);

        let mnemonic_trend = mnemonic(params);
        let description_trend = format!("Empirical Mode Decomposition {mnemonic_trend}");
        let mnemonic_avg_peak = average_peak_mnemonic(params);
        let description_avg_peak =
            format!("Empirical Mode Decomposition average peak {mnemonic_avg_peak}");
        let mnemonic_frac_peak = fraction_average_peak_mnemonic(params);
        let description_frac_peak =
            format!("Empirical Mode Decomposition fraction average peak {mnemonic_frac_peak}");
        let mnemonic_avg_valley = average_valley_mnemonic(params);
        let description_avg_valley =
            format!("Empirical Mode Decomposition average valley {mnemonic_avg_valley}");
        let mnemonic_frac_valley = fraction_average_valley_mnemonic(params);
        let description_frac_valley =
            format!("Empirical Mode Decomposition fraction average valley {mnemonic_frac_valley}");

        let metadata = build_metadata(
            Identifier::EmpiricalModeDecomposition,
            &mnemonic_trend,
            &description_trend,
            &[
                OutputText {
                    mnemonic: mnemonic_trend.clone(),
                    description: description_trend.clone(),
                },
                OutputText {
                    mnemonic: mnemonic_avg_peak,
                    description: description_avg_peak,
                },
                OutputText {
                    mnemonic: mnemonic_frac_peak,
                    description: description_frac_peak,
                },
                OutputText {
                    mnemonic: mnemonic_avg_valley,
                    description: description_avg_valley,
                },
                OutputText {
                    mnemonic: mnemonic_frac_valley,
                    description: description_frac_valley,
                },
            ],
        );

        Ok(Self {
            resolved: ResolvedParams {
                period: period_usize,
                delta: params.delta,
                fraction: params.fraction,
            },
            trend_length,
            prime_count,
            alpha,
            gain: 0.5 * (1.0 - alpha),
            feedback: beta * (1.0 + alpha),
            metadata,
            sample_count: 0,
            price_previous: 0.0,
            price_older: 0.0,
            bp_previous: 0.0,
            bp_older: 0.0,
            peak: 0.0,
            valley: 0.0,
            bp_ring: vec![0.0; trend_length],
            bp_head: 0,
            peak_ring: [0.0; PEAK_AVERAGE_LENGTH],
            peak_head: 0,
            valley_ring: [0.0; PEAK_AVERAGE_LENGTH],
            valley_head: 0,
            last_output: unavailable_output(),
            bar_func: bar_component_value(bar_comp),
            quote_func: quote_component_value(quote_comp),
            trade_func: trade_component_value(trade_comp),
        })
    }

    /// Creates a new `EmpiricalModeDecomposition` with default parameters.
    pub fn new_default() -> Result<Self, String> {
        Self::new(&default_params())
    }

    /// Resets streaming bandpass, extremum, and moving-average window state.
    pub fn reset(&mut self) {
        self.sample_count = 0;
        self.price_previous = 0.0;
        self.price_older = 0.0;
        self.bp_previous = 0.0;
        self.bp_older = 0.0;
        self.peak = 0.0;
        self.valley = 0.0;
        self.bp_ring.fill(0.0);
        self.bp_head = 0;
        self.peak_ring.fill(0.0);
        self.peak_head = 0;
        self.valley_ring.fill(0.0);
        self.valley_head = 0;
        self.last_output = unavailable_output();
    }

    pub fn parameters(&self) -> ResolvedParams {
        self.resolved
    }

    pub fn period(&self) -> usize {
        self.resolved.period
    }

    pub fn delta(&self) -> f64 {
        self.resolved.delta
    }

    pub fn fraction(&self) -> f64 {
        self.resolved.fraction
    }

    pub fn warmup_bars(&self) -> usize {
        self.prime_count - 1
    }

    pub fn samples_seen(&self) -> usize {
        self.sample_count
    }

    pub fn trend(&self) -> f64 {
        self.last_output.trend
    }

    pub fn average_peak(&self) -> f64 {
        self.last_output.average_peak
    }

    pub fn fraction_average_peak(&self) -> f64 {
        self.last_output.fraction_average_peak
    }

    pub fn average_valley(&self) -> f64 {
        self.last_output.average_valley
    }

    pub fn fraction_average_valley(&self) -> f64 {
        self.last_output.fraction_average_valley
    }

    pub fn output(&self) -> DecompositionOutput {
        self.last_output
    }

    pub fn state(&self) -> DecompositionState {
        DecompositionState {
            accepted_samples: self.sample_count,
            band_pass: self.bp_previous,
            peak: self.peak,
            valley: self.valley,
        }
    }

    /// Feeds one scalar observation, returning `Err` on infinite or overflowing values.
    pub fn try_update(&mut self, sample: f64) -> Result<DecompositionOutput, String> {
        if sample.is_infinite() {
            return Err("input must be finite or NaN (missing sample)".to_string());
        }
        if sample.is_nan() {
            return Ok(unavailable_output());
        }

        let mut next_peak = self.peak;
        let mut next_valley = self.valley;
        let band_pass = if self.sample_count < 2 {
            0.0
        } else {
            let candidate = self.gain * (sample - self.price_older)
                + self.feedback * self.bp_previous
                - self.alpha * self.bp_older;
            if !candidate.is_finite() {
                return Err("bandpass arithmetic overflowed".to_string());
            }
            if self.bp_previous > candidate && self.bp_previous > self.bp_older {
                next_peak = self.bp_previous;
            }
            if self.bp_previous < candidate && self.bp_previous < self.bp_older {
                next_valley = self.bp_previous;
            }
            candidate
        };

        let prospective_count = self.sample_count + 1;
        let trend_value = window_average(
            band_pass,
            &self.bp_ring,
            self.bp_head,
            self.trend_length,
            prospective_count,
        )?;
        let average_peak_value = window_average(
            next_peak,
            &self.peak_ring,
            self.peak_head,
            PEAK_AVERAGE_LENGTH,
            prospective_count,
        )?;
        let average_valley_value = window_average(
            next_valley,
            &self.valley_ring,
            self.valley_head,
            PEAK_AVERAGE_LENGTH,
            prospective_count,
        )?;

        let computed = DecompositionOutput {
            trend: trend_value,
            average_peak: average_peak_value,
            fraction_average_peak: self.resolved.fraction * average_peak_value,
            average_valley: average_valley_value,
            fraction_average_valley: self.resolved.fraction * average_valley_value,
        };

        self.price_older = self.price_previous;
        self.price_previous = sample;
        self.bp_older = self.bp_previous;
        self.bp_previous = band_pass;
        self.peak = next_peak;
        self.valley = next_valley;
        self.bp_ring[self.bp_head] = band_pass;
        self.bp_head = if self.bp_head + 1 == self.trend_length {
            0
        } else {
            self.bp_head + 1
        };
        self.peak_ring[self.peak_head] = next_peak;
        self.peak_head = if self.peak_head + 1 == PEAK_AVERAGE_LENGTH {
            0
        } else {
            self.peak_head + 1
        };
        self.valley_ring[self.valley_head] = next_valley;
        self.valley_head = if self.valley_head + 1 == PEAK_AVERAGE_LENGTH {
            0
        } else {
            self.valley_head + 1
        };
        self.sample_count = prospective_count;
        self.last_output = computed;
        Ok(computed)
    }

    /// Updates the indicator with one scalar observation, panicking on non-NaN invalid input.
    pub fn update(&mut self, sample: f64) -> DecompositionOutput {
        self.try_update(sample).unwrap_or_else(|err| {
            panic!("EmpiricalModeDecomposition::update failed: {err}")
        })
    }

    fn wrap_entity(time: i64, output_value: DecompositionOutput) -> Output {
        vec![
            Box::new(Scalar::new(time, output_value.trend)),
            Box::new(Scalar::new(time, output_value.average_peak)),
            Box::new(Scalar::new(time, output_value.fraction_average_peak)),
            Box::new(Scalar::new(time, output_value.average_valley)),
            Box::new(Scalar::new(time, output_value.fraction_average_valley)),
        ]
    }
}

impl Indicator for EmpiricalModeDecomposition {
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
    use crate::indicators::john_ehlers::empirical_mode_decomposition::testdata::testdata as fixtures;

    const FIXTURE_TOLERANCE: f64 = 5e-13;

    fn assert_close_or_nan(actual: f64, expected: f64, tolerance: f64, context: &str) {
        if expected.is_nan() {
            assert!(actual.is_nan(), "{context}: expected NaN, got {actual}");
        } else {
            assert!(
                actual.is_finite() && (actual - expected).abs() <= tolerance,
                "{context}: expected {expected}, got {actual} (diff {:.3e})",
                (actual - expected).abs()
            );
        }
    }

    #[allow(clippy::too_many_arguments)]
    fn verify_case(
        case_name: &str,
        params: EmpiricalModeDecompositionParams,
        inputs: &[f64],
        expected_trend: &[f64],
        expected_avg_peak: &[f64],
        expected_frac_peak: &[f64],
        expected_avg_valley: &[f64],
        expected_frac_valley: &[f64],
    ) {
        let mut indicator = EmpiricalModeDecomposition::new(&params).unwrap();
        let expected_prime = ((2 * params.period) as usize).max(PEAK_AVERAGE_LENGTH);
        assert_eq!(indicator.warmup_bars(), expected_prime - 1);
        for (index, &close_price) in inputs.iter().enumerate() {
            let computed = indicator.update(close_price);
            assert_close_or_nan(
                computed.trend,
                expected_trend[index],
                FIXTURE_TOLERANCE,
                &format!("{case_name} trend[{index}]"),
            );
            assert_close_or_nan(
                computed.average_peak,
                expected_avg_peak[index],
                FIXTURE_TOLERANCE,
                &format!("{case_name} average_peak[{index}]"),
            );
            assert_close_or_nan(
                computed.fraction_average_peak,
                expected_frac_peak[index],
                FIXTURE_TOLERANCE,
                &format!("{case_name} fraction_peak[{index}]"),
            );
            assert_close_or_nan(
                computed.average_valley,
                expected_avg_valley[index],
                FIXTURE_TOLERANCE,
                &format!("{case_name} average_valley[{index}]"),
            );
            assert_close_or_nan(
                computed.fraction_average_valley,
                expected_frac_valley[index],
                FIXTURE_TOLERANCE,
                &format!("{case_name} fraction_valley[{index}]"),
            );
            assert_eq!(indicator.is_primed(), index + 1 >= expected_prime);
        }
    }

    #[test]
    fn test_reference_fixtures() {
        let inputs = fixtures::test_input();
        let cases = [
            (
                "P20_D0_5_F0_1",
                EmpiricalModeDecompositionParams { period: 20, delta: 0.5, fraction: 0.1, ..Default::default() },
                fixtures::expected_p20_d0_5_f0_1_trend(),
                fixtures::expected_p20_d0_5_f0_1_avgpeak(),
                fixtures::expected_p20_d0_5_f0_1_fractalabgpeak(),
                fixtures::expected_p20_d0_5_f0_1_avgvalley(),
                fixtures::expected_p20_d0_5_f0_1_fractalavhvalley(),
            ),
            (
                "P20_D0_5_F0_25",
                EmpiricalModeDecompositionParams { period: 20, delta: 0.5, fraction: 0.25, ..Default::default() },
                fixtures::expected_p20_d0_5_f0_25_trend(),
                fixtures::expected_p20_d0_5_f0_25_avgpeak(),
                fixtures::expected_p20_d0_5_f0_25_fractalabgpeak(),
                fixtures::expected_p20_d0_5_f0_25_avgvalley(),
                fixtures::expected_p20_d0_5_f0_25_fractalavhvalley(),
            ),
            (
                "P20_D0_1_F0_1",
                EmpiricalModeDecompositionParams { period: 20, delta: 0.1, fraction: 0.1, ..Default::default() },
                fixtures::expected_p20_d0_1_f0_1_trend(),
                fixtures::expected_p20_d0_1_f0_1_avgpeak(),
                fixtures::expected_p20_d0_1_f0_1_fractalabgpeak(),
                fixtures::expected_p20_d0_1_f0_1_avgvalley(),
                fixtures::expected_p20_d0_1_f0_1_fractalavhvalley(),
            ),
            (
                "P20_D0_25_F0_1",
                EmpiricalModeDecompositionParams { period: 20, delta: 0.25, fraction: 0.1, ..Default::default() },
                fixtures::expected_p20_d0_25_f0_1_trend(),
                fixtures::expected_p20_d0_25_f0_1_avgpeak(),
                fixtures::expected_p20_d0_25_f0_1_fractalabgpeak(),
                fixtures::expected_p20_d0_25_f0_1_avgvalley(),
                fixtures::expected_p20_d0_25_f0_1_fractalavhvalley(),
            ),
            (
                "P20_D1_F0_1",
                EmpiricalModeDecompositionParams { period: 20, delta: 1.0, fraction: 0.1, ..Default::default() },
                fixtures::expected_p20_d1_f0_1_trend(),
                fixtures::expected_p20_d1_f0_1_avgpeak(),
                fixtures::expected_p20_d1_f0_1_fractalabgpeak(),
                fixtures::expected_p20_d1_f0_1_avgvalley(),
                fixtures::expected_p20_d1_f0_1_fractalavhvalley(),
            ),
            (
                "P3_D0_25_F0_1",
                EmpiricalModeDecompositionParams { period: 3, delta: 0.25, fraction: 0.1, ..Default::default() },
                fixtures::expected_p3_d0_25_f0_1_trend(),
                fixtures::expected_p3_d0_25_f0_1_avgpeak(),
                fixtures::expected_p3_d0_25_f0_1_fractalabgpeak(),
                fixtures::expected_p3_d0_25_f0_1_avgvalley(),
                fixtures::expected_p3_d0_25_f0_1_fractalavhvalley(),
            ),
            (
                "P10_D0_5_F0_1",
                EmpiricalModeDecompositionParams { period: 10, delta: 0.5, fraction: 0.1, ..Default::default() },
                fixtures::expected_p10_d0_5_f0_1_trend(),
                fixtures::expected_p10_d0_5_f0_1_avgpeak(),
                fixtures::expected_p10_d0_5_f0_1_fractalabgpeak(),
                fixtures::expected_p10_d0_5_f0_1_avgvalley(),
                fixtures::expected_p10_d0_5_f0_1_fractalavhvalley(),
            ),
            (
                "P21_D0_5_F0_1",
                EmpiricalModeDecompositionParams { period: 21, delta: 0.5, fraction: 0.1, ..Default::default() },
                fixtures::expected_p21_d0_5_f0_1_trend(),
                fixtures::expected_p21_d0_5_f0_1_avgpeak(),
                fixtures::expected_p21_d0_5_f0_1_fractalabgpeak(),
                fixtures::expected_p21_d0_5_f0_1_avgvalley(),
                fixtures::expected_p21_d0_5_f0_1_fractalavhvalley(),
            ),
            (
                "P25_D0_5_F0_1",
                EmpiricalModeDecompositionParams { period: 25, delta: 0.5, fraction: 0.1, ..Default::default() },
                fixtures::expected_p25_d0_5_f0_1_trend(),
                fixtures::expected_p25_d0_5_f0_1_avgpeak(),
                fixtures::expected_p25_d0_5_f0_1_fractalabgpeak(),
                fixtures::expected_p25_d0_5_f0_1_avgvalley(),
                fixtures::expected_p25_d0_5_f0_1_fractalavhvalley(),
            ),
            (
                "P40_D0_5_F0_1",
                EmpiricalModeDecompositionParams { period: 40, delta: 0.5, fraction: 0.1, ..Default::default() },
                fixtures::expected_p40_d0_5_f0_1_trend(),
                fixtures::expected_p40_d0_5_f0_1_avgpeak(),
                fixtures::expected_p40_d0_5_f0_1_fractalabgpeak(),
                fixtures::expected_p40_d0_5_f0_1_avgvalley(),
                fixtures::expected_p40_d0_5_f0_1_fractalavhvalley(),
            ),
            (
                "P126_D0_5_F0_1",
                EmpiricalModeDecompositionParams { period: 126, delta: 0.5, fraction: 0.1, ..Default::default() },
                fixtures::expected_p126_d0_5_f0_1_trend(),
                fixtures::expected_p126_d0_5_f0_1_avgpeak(),
                fixtures::expected_p126_d0_5_f0_1_fractalabgpeak(),
                fixtures::expected_p126_d0_5_f0_1_avgvalley(),
                fixtures::expected_p126_d0_5_f0_1_fractalavhvalley(),
            ),
            (
                "P127_D0_5_F0_1",
                EmpiricalModeDecompositionParams { period: 127, delta: 0.5, fraction: 0.1, ..Default::default() },
                fixtures::expected_p127_d0_5_f0_1_trend(),
                fixtures::expected_p127_d0_5_f0_1_avgpeak(),
                fixtures::expected_p127_d0_5_f0_1_fractalabgpeak(),
                fixtures::expected_p127_d0_5_f0_1_avgvalley(),
                fixtures::expected_p127_d0_5_f0_1_fractalavhvalley(),
            ),
            (
                "P20_D0_5_F0",
                EmpiricalModeDecompositionParams { period: 20, delta: 0.5, fraction: 0.0, ..Default::default() },
                fixtures::expected_p20_d0_5_f0_trend(),
                fixtures::expected_p20_d0_5_f0_avgpeak(),
                fixtures::expected_p20_d0_5_f0_fractalabgpeak(),
                fixtures::expected_p20_d0_5_f0_avgvalley(),
                fixtures::expected_p20_d0_5_f0_fractalavhvalley(),
            ),
            (
                "P20_D0_5_F1",
                EmpiricalModeDecompositionParams { period: 20, delta: 0.5, fraction: 1.0, ..Default::default() },
                fixtures::expected_p20_d0_5_f1_trend(),
                fixtures::expected_p20_d0_5_f1_avgpeak(),
                fixtures::expected_p20_d0_5_f1_fractalabgpeak(),
                fixtures::expected_p20_d0_5_f1_avgvalley(),
                fixtures::expected_p20_d0_5_f1_fractalavhvalley(),
            ),
            (
                "P20_D0_01_F0_1",
                EmpiricalModeDecompositionParams { period: 20, delta: 0.01, fraction: 0.1, ..Default::default() },
                fixtures::expected_p20_d0_01_f0_1_trend(),
                fixtures::expected_p20_d0_01_f0_1_avgpeak(),
                fixtures::expected_p20_d0_01_f0_1_fractalabgpeak(),
                fixtures::expected_p20_d0_01_f0_1_avgvalley(),
                fixtures::expected_p20_d0_01_f0_1_fractalavhvalley(),
            ),
            (
                "P4_D0_49_F0_1",
                EmpiricalModeDecompositionParams { period: 4, delta: 0.49, fraction: 0.1, ..Default::default() },
                fixtures::expected_p4_d0_49_f0_1_trend(),
                fixtures::expected_p4_d0_49_f0_1_avgpeak(),
                fixtures::expected_p4_d0_49_f0_1_fractalabgpeak(),
                fixtures::expected_p4_d0_49_f0_1_avgvalley(),
                fixtures::expected_p4_d0_49_f0_1_fractalavhvalley(),
            ),
        ];

        for (name, params, trend, avg_peak, frac_peak, avg_valley, frac_valley) in cases {
            verify_case(
                name,
                params,
                &inputs,
                &trend,
                &avg_peak,
                &frac_peak,
                &avg_valley,
                &frac_valley,
            );
        }
    }

    #[test]
    fn test_validation_nan_skipping_reset_mnemonics_metadata_and_entities() {
        let invalid_cases = [
            EmpiricalModeDecompositionParams { period: 2, ..Default::default() },
            EmpiricalModeDecompositionParams { period: 0, ..Default::default() },
            EmpiricalModeDecompositionParams { period: 20, delta: 0.0, ..Default::default() },
            EmpiricalModeDecompositionParams { period: 20, delta: 2.5, ..Default::default() },
            EmpiricalModeDecompositionParams { period: 20, delta: 1e-30, ..Default::default() },
            EmpiricalModeDecompositionParams { period: 20, delta: f64::NAN, ..Default::default() },
            EmpiricalModeDecompositionParams { period: 20, fraction: -0.01, ..Default::default() },
            EmpiricalModeDecompositionParams { period: 20, fraction: 1.01, ..Default::default() },
            EmpiricalModeDecompositionParams { period: 20, fraction: f64::INFINITY, ..Default::default() },
        ];
        for params in invalid_cases {
            assert!(EmpiricalModeDecomposition::new(&params).is_err());
        }

        let inputs = fixtures::test_input();
        let mut indicator = EmpiricalModeDecomposition::new_default().unwrap();
        for (index, &close_price) in inputs[..60].iter().enumerate() {
            indicator.update(close_price);
            if index == 0 || index == 15 || index == 49 {
                let snapshot = indicator.state();
                let skipped = indicator.update(f64::NAN);
                assert!(skipped.trend.is_nan());
                assert_eq!(indicator.state(), snapshot);
                assert!(indicator.try_update(f64::INFINITY).is_err());
                assert_eq!(indicator.state(), snapshot);
            }
        }
        assert!(indicator.is_primed());
        indicator.reset();
        assert!(!indicator.is_primed());
        assert_eq!(indicator.samples_seen(), 0);

        assert_eq!(format_number(-0.0), "0");
        assert_eq!(mnemonic(&default_params()), "emd(20, 0.5, 0.1)");
        assert_eq!(average_peak_mnemonic(&default_params()), "emd-avgpeak(20, 0.5, 0.1)");
        assert_eq!(fraction_average_peak_mnemonic(&default_params()), "emd-fpeak(20, 0.5, 0.1)");
        assert_eq!(average_valley_mnemonic(&default_params()), "emd-avgvalley(20, 0.5, 0.1)");
        assert_eq!(fraction_average_valley_mnemonic(&default_params()), "emd-fvalley(20, 0.5, 0.1)");
        assert_eq!(
            mnemonic(&EmpiricalModeDecompositionParams {
                bar_component: Some(BarComponent::Median),
                ..Default::default()
            }),
            "emd(20, 0.5, 0.1, hl/2)"
        );
        assert_eq!(
            mnemonic(&EmpiricalModeDecompositionParams {
                quote_component: Some(QuoteComponent::Bid),
                ..Default::default()
            }),
            "emd(20, 0.5, 0.1, b)"
        );
        assert_eq!(
            mnemonic(&EmpiricalModeDecompositionParams {
                trade_component: Some(TradeComponent::Volume),
                ..Default::default()
            }),
            "emd(20, 0.5, 0.1, v)"
        );
        assert_eq!(
            mnemonic(&EmpiricalModeDecompositionParams {
                bar_component: Some(BarComponent::Open),
                quote_component: Some(QuoteComponent::Ask),
                ..Default::default()
            }),
            "emd(20, 0.5, 0.1, o, a)"
        );
        assert_eq!(
            mnemonic(&EmpiricalModeDecompositionParams {
                bar_component: Some(BarComponent::High),
                quote_component: Some(QuoteComponent::Weighted),
                trade_component: Some(TradeComponent::Volume),
                ..Default::default()
            }),
            "emd(20, 0.5, 0.1, h, (bbs+aas)/(bs+as), v)"
        );

        let meta = indicator.metadata();
        assert_eq!(meta.identifier, Identifier::EmpiricalModeDecomposition);
        assert_eq!(meta.outputs.len(), 5);
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);
        assert_eq!(meta.outputs[0].mnemonic, "emd(20, 0.5, 0.1)");
        assert_eq!(meta.outputs[1].mnemonic, "emd-avgpeak(20, 0.5, 0.1)");
        assert_eq!(meta.outputs[2].mnemonic, "emd-fpeak(20, 0.5, 0.1)");
        assert_eq!(meta.outputs[3].mnemonic, "emd-avgvalley(20, 0.5, 0.1)");
        assert_eq!(meta.outputs[4].mnemonic, "emd-fvalley(20, 0.5, 0.1)");

        let desc = descriptor_of(Identifier::EmpiricalModeDecomposition).unwrap();
        assert_eq!(desc.family, "John Ehlers");
        assert_eq!(desc.adaptivity, Adaptivity::Static);
        assert_eq!(desc.input_requirement, InputRequirement::ScalarInput);
        assert_eq!(desc.volume_usage, VolumeUsage::NoVolume);
        assert_eq!(desc.outputs[0].role, Role::Oscillator);
        assert_eq!(desc.outputs[1].role, Role::Envelope);
        assert_eq!(desc.outputs[1].pane, Pane::Own);

        assert_eq!(indicator.update_bar(&Bar::new(1, 100.0, 105.0, 95.0, 102.0, 10.0)).len(), 5);
        assert_eq!(indicator.update_quote(&Quote::new(1, 100.0, 102.0, 1.0, 1.0)).len(), 5);
        assert_eq!(indicator.update_trade(&Trade::new(1, 101.0, 5.0)).len(), 5);
        assert_eq!(indicator.update_scalar(&Scalar::new(1, 101.0)).len(), 5);
 
        let opens = fixtures::test_open();
        let highs = fixtures::test_high();
        let lows = fixtures::test_low();
        let mut bar_indicator = EmpiricalModeDecomposition::new(&EmpiricalModeDecompositionParams {
            bar_component: Some(BarComponent::Median),
            ..Default::default()
        })
        .unwrap();
        let mut scalar_indicator = EmpiricalModeDecomposition::new_default().unwrap();
        for index in 0..inputs.len() {
            let bar_outputs = bar_indicator.update_bar(&Bar::new(
                1,
                opens[index],
                highs[index],
                lows[index],
                inputs[index],
                1000.0,
            ));
            let bar_trend = bar_outputs[0].downcast_ref::<Scalar>().unwrap().value;
            let median_outputs = scalar_indicator.update(0.5 * (highs[index] + lows[index]));
            assert_close_or_nan(bar_trend, median_outputs.trend, 1e-14, &format!("median_bar[{index}]"));
        }
    }
}
