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
use crate::indicators::core::outputs::heatmap::Heatmap;

const TWO_PI: f64 = 2.0 * PI;
const AGC_DECAY: f64 = 0.991;
const INITIAL_PEAK: f64 = 0.1;
const POWER_SCALE: f64 = 0.1;
const POWER_MEMORY: f64 = 0.9;
const ARRAY_LIMIT: i32 = 99;

/// Output indices for Ehlers' Griffiths Spectrum indicator.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum GriffithsSpectrumOutput {
    /// Normalized Griffiths all-pole spectrum heatmap column in `[0, 1]`.
    Value = 1,
    /// Instantaneous cycle period at the peak of the smoothed spectrum in bars.
    InstantaneousPeriod = 2,
}

impl GriffithsSpectrumOutput {
    pub fn as_str(&self) -> &'static str {
        match self {
            Self::Value => "value",
            Self::InstantaneousPeriod => "instantaneousPeriod",
        }
    }

    pub fn is_known(&self) -> bool {
        matches!(self, Self::Value | Self::InstantaneousPeriod)
    }
}

impl std::fmt::Display for GriffithsSpectrumOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

/// Parameters to create a `GriffithsSpectrum` instance.
///
/// Defaults correspond to Ehlers' January 2025 article settings.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct GriffithsSpectrumParams {
    /// Shortest evaluated integer cycle period and SuperSmoother cutoff in `[3, 99]`. Default is 10.
    pub lower_bound: i32,
    /// Longest evaluated integer cycle period and high-pass cutoff in `[4, 99]`, `> lower_bound`. Default is 40.
    pub upper_bound: i32,
    /// Griffiths LMS adaptive filter tap count and reciprocal step size in `[2, 99]`. Default is 40.
    pub length: i32,
    /// Bar component to extract (`None` defaults to `Close` and is omitted from the mnemonic).
    pub bar_component: Option<BarComponent>,
    /// Quote component to extract (`None` defaults to `Mid` and is omitted from the mnemonic).
    pub quote_component: Option<QuoteComponent>,
    /// Trade component to extract (`None` defaults to `Price` and is omitted from the mnemonic).
    pub trade_component: Option<TradeComponent>,
}

pub type Params = GriffithsSpectrumParams;

impl Default for GriffithsSpectrumParams {
    fn default() -> Self {
        Self {
            lower_bound: 10,
            upper_bound: 40,
            length: 40,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Returns default Ehlers January 2025 article parameters.
pub fn default_params() -> GriffithsSpectrumParams {
    GriffithsSpectrumParams::default()
}

fn format_mnemonic(prefix: &str, params: &GriffithsSpectrumParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let comp_suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    format!(
        "{prefix}({}, {}, {}{comp_suffix})",
        params.lower_bound, params.upper_bound, params.length
    )
}

/// Builds the primary heatmap mnemonic for `GriffithsSpectrum`.
pub fn mnemonic(params: &GriffithsSpectrumParams) -> String {
    format_mnemonic("gs", params)
}

/// Builds the instantaneous-period mnemonic for `GriffithsSpectrum`.
pub fn instantaneous_period_mnemonic(params: &GriffithsSpectrumParams) -> String {
    format_mnemonic("gs-ip", params)
}

/// Normalized spectrum heatmap column and instantaneous peak period per observation.
#[derive(Debug, Clone)]
pub struct SpectrumOutput {
    pub heatmap: Heatmap,
    pub instantaneous_period: f64,
}

/// Immutable snapshot of committed internal Griffiths LMS state.
#[derive(Debug, Clone, PartialEq)]
pub struct SpectrumState {
    pub accepted_samples: usize,
    pub high_pass: f64,
    pub filtered: f64,
    pub peak: f64,
    pub signal: f64,
    pub fitted_value: f64,
    pub coefficients: Vec<f64>,
    pub power: Vec<f64>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ResolvedParams {
    pub lower_bound: usize,
    pub upper_bound: usize,
    pub length: usize,
}

/// Ehlers' Griffiths Spectrum indicator (January 2025 article).
pub struct GriffithsSpectrum {
    resolved: ResolvedParams,
    bins_count: usize,
    mu_step: f64,
    prime_count: usize,
    hp1: f64,
    hp2: f64,
    hp3: f64,
    ss1: f64,
    ss2: f64,
    ss3: f64,
    cosines: Vec<Vec<f64>>,
    sines: Vec<Vec<f64>>,
    metadata: Metadata,
    sample_count: usize,
    price_previous: f64,
    price_older: f64,
    hp_previous: f64,
    hp_older: f64,
    lp_previous: f64,
    lp_older: f64,
    peak: f64,
    signal: f64,
    fitted_value: f64,
    history: Vec<f64>,
    coefficients: Vec<f64>,
    power: Vec<f64>,
    last_output: SpectrumOutput,
    bar_func: fn(&Bar) -> f64,
    quote_func: fn(&Quote) -> f64,
    trade_func: fn(&Trade) -> f64,
}

impl GriffithsSpectrum {
    /// Creates a new `GriffithsSpectrum` with the supplied parameters.
    pub fn new(params: &GriffithsSpectrumParams) -> Result<Self, String> {
        const INVALID: &str = "invalid Griffiths spectrum parameters";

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
        if params.lower_bound >= params.upper_bound {
            return Err(format!(
                "{INVALID}: lower_bound must be strictly less than upper_bound"
            ));
        }

        let lower_bound = params.lower_bound as usize;
        let upper_bound = params.upper_bound as usize;
        let tap_count = params.length as usize;
        let bins_count = upper_bound - lower_bound + 1;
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

        let mut cosines = Vec::with_capacity(bins_count);
        let mut sines = Vec::with_capacity(bins_count);
        for bin_index in 0..bins_count {
            let period = (lower_bound + bin_index) as f64;
            let mut cosine_row = vec![0.0; tap_count + 1];
            let mut sine_row = vec![0.0; tap_count + 1];
            for tap in 1..=tap_count {
                let angle = (TWO_PI * (tap as f64)) / period;
                cosine_row[tap] = angle.cos();
                sine_row[tap] = angle.sin();
            }
            cosines.push(cosine_row);
            sines.push(sine_row);
        }

        let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);

        let mnemonic_text = mnemonic(params);
        let description_text = format!("Griffiths spectrum {mnemonic_text}");
        let mnemonic_ip = instantaneous_period_mnemonic(params);
        let description_ip = format!("Griffiths spectrum instantaneous period {mnemonic_ip}");

        let metadata = build_metadata(
            Identifier::GriffithsSpectrum,
            &mnemonic_text,
            &description_text,
            &[
                OutputText {
                    mnemonic: mnemonic_text.clone(),
                    description: description_text.clone(),
                },
                OutputText {
                    mnemonic: mnemonic_ip,
                    description: description_ip,
                },
            ],
        );

        let initial_output = SpectrumOutput {
            heatmap: Heatmap::empty(0, lower_bound as f64, upper_bound as f64, 1.0),
            instantaneous_period: f64::NAN,
        };

        Ok(Self {
            resolved: ResolvedParams {
                lower_bound,
                upper_bound,
                length: tap_count,
            },
            bins_count,
            mu_step,
            prime_count,
            hp1,
            hp2,
            hp3,
            ss1,
            ss2,
            ss3,
            cosines,
            sines,
            metadata,
            sample_count: 0,
            price_previous: 0.0,
            price_older: 0.0,
            hp_previous: 0.0,
            hp_older: 0.0,
            lp_previous: 0.0,
            lp_older: 0.0,
            peak: INITIAL_PEAK,
            signal: 0.0,
            fitted_value: 0.0,
            history: vec![0.0; tap_count],
            coefficients: vec![0.0; tap_count + 2],
            power: vec![0.0; bins_count],
            last_output: initial_output,
            bar_func: bar_component_value(bar_comp),
            quote_func: quote_component_value(quote_comp),
            trade_func: trade_component_value(trade_comp),
        })
    }

    /// Creates a new `GriffithsSpectrum` with default Ehlers January 2025 article parameters.
    pub fn new_default() -> Result<Self, String> {
        Self::new(&default_params())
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

    pub fn warmup_bars(&self) -> usize {
        self.prime_count - 1
    }

    pub fn samples_seen(&self) -> usize {
        self.sample_count
    }

    pub fn state(&self) -> SpectrumState {
        SpectrumState {
            accepted_samples: self.sample_count,
            high_pass: self.hp_previous,
            filtered: self.lp_previous,
            peak: self.peak,
            signal: self.signal,
            fitted_value: self.fitted_value,
            coefficients: self.coefficients.clone(),
            power: self.power.clone(),
        }
    }

    pub fn output(&self) -> SpectrumOutput {
        self.last_output.clone()
    }

    fn unavailable_output(&self, time: i64) -> SpectrumOutput {
        SpectrumOutput {
            heatmap: Heatmap::empty(
                time,
                self.resolved.lower_bound as f64,
                self.resolved.upper_bound as f64,
                1.0,
            ),
            instantaneous_period: f64::NAN,
        }
    }

    /// Resets all streaming filter, AGC, LMS coefficient, and spectrum state.
    pub fn reset(&mut self) {
        self.sample_count = 0;
        self.price_previous = 0.0;
        self.price_older = 0.0;
        self.hp_previous = 0.0;
        self.hp_older = 0.0;
        self.lp_previous = 0.0;
        self.lp_older = 0.0;
        self.peak = INITIAL_PEAK;
        self.signal = 0.0;
        self.fitted_value = 0.0;
        self.history.fill(0.0);
        self.coefficients.fill(0.0);
        self.power.fill(0.0);
        self.last_output = self.unavailable_output(0);
    }

    /// Processes one price observation at `time`, returning `Err` on infinite or overflowing input.
    pub fn try_update(&mut self, sample: f64, time: i64) -> Result<SpectrumOutput, String> {
        if sample.is_infinite() {
            return Err("input must not be infinite".to_string());
        }
        if sample.is_nan() {
            return Ok(self.unavailable_output(time));
        }

        let next_count = self.sample_count + 1;
        let mut high_pass = 0.0;
        let mut filtered = 0.0;
        if next_count >= 4 {
            high_pass = self.hp1 * (sample - 2.0 * self.price_previous + self.price_older)
                + self.hp2 * self.hp_previous
                + self.hp3 * self.hp_older;
            filtered = self.ss1 * ((high_pass + self.hp_previous) / 2.0)
                + self.ss2 * self.lp_previous
                + self.ss3 * self.lp_older;
            if !high_pass.is_finite() || !filtered.is_finite() {
                return Err(
                    "input causes non-finite filter arithmetic; state was not changed".to_string(),
                );
            }
        }

        let mut next_peak = AGC_DECAY * self.peak;
        if filtered.abs() > next_peak {
            next_peak = filtered.abs();
        }
        let mut next_signal = self.signal;
        if next_peak != 0.0 {
            next_signal = filtered / next_peak;
        }
        if !next_peak.is_finite() || !next_signal.is_finite() {
            return Err("input causes non-finite AGC arithmetic; state was not changed".to_string());
        }

        let tap_count = self.resolved.length;
        let mut next_history = vec![0.0; tap_count];
        next_history[0] = next_signal;
        if tap_count > 1 {
            next_history[1..tap_count].copy_from_slice(&self.history[0..tap_count - 1]);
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
                return Err(
                    "input causes non-finite adaptive coefficient arithmetic; state was not changed"
                        .to_string(),
                );
            }
        }

        let mut raw_power = vec![0.0; self.bins_count];
        for bin_index in 0..self.bins_count {
            let cosine_row = &self.cosines[bin_index];
            let sine_row = &self.sines[bin_index];
            let mut real_part = 0.0;
            let mut imaginary_part = 0.0;
            for tap in 1..=tap_count {
                let coefficient = next_coefficients[tap];
                real_part += coefficient * cosine_row[tap];
                imaginary_part += coefficient * sine_row[tap];
            }
            let denominator = (1.0 - real_part) * (1.0 - real_part) + imaginary_part * imaginary_part;
            if denominator <= 0.0 || !denominator.is_finite() {
                return Err("all-pole spectrum denominator is not finite and positive".to_string());
            }
            let power_bin = POWER_SCALE / denominator;
            if !power_bin.is_finite() {
                return Err("all-pole spectrum power overflowed".to_string());
            }
            raw_power[bin_index] = power_bin;
        }

        let mut smoothed_power = vec![0.0; self.bins_count];
        let mut maximum_power = 0.0;
        for bin_index in 0..self.bins_count {
            let power_bin = raw_power[bin_index] + POWER_MEMORY * self.power[bin_index];
            smoothed_power[bin_index] = power_bin;
            if bin_index == 0 || power_bin > maximum_power {
                maximum_power = power_bin;
            }
        }
        if maximum_power != 0.0 {
            for power_bin in &mut smoothed_power {
                *power_bin /= maximum_power;
                if !power_bin.is_finite() {
                    return Err("normalized spectrum power overflowed".to_string());
                }
            }
        }

        let mut peak_maximum = 0.0;
        let mut peak_period = self.resolved.lower_bound as f64;
        for (bin_index, &power_bin) in smoothed_power.iter().enumerate() {
            if power_bin > peak_maximum {
                peak_maximum = power_bin;
                peak_period = (self.resolved.lower_bound + bin_index) as f64;
            }
        }

        self.sample_count = next_count;
        self.price_older = self.price_previous;
        self.price_previous = sample;
        self.hp_older = self.hp_previous;
        self.hp_previous = high_pass;
        self.lp_older = self.lp_previous;
        self.lp_previous = filtered;
        self.peak = next_peak;
        self.signal = next_signal;
        self.fitted_value = fitted;
        self.history = next_history;
        self.coefficients = next_coefficients;
        self.power = smoothed_power.clone();

        if self.sample_count >= self.prime_count {
            let mut value_min = smoothed_power[0];
            let mut value_max = smoothed_power[0];
            for &cell in &smoothed_power[1..] {
                if cell < value_min {
                    value_min = cell;
                }
                if cell > value_max {
                    value_max = cell;
                }
            }
            self.last_output = SpectrumOutput {
                heatmap: Heatmap::new(
                    time,
                    self.resolved.lower_bound as f64,
                    self.resolved.upper_bound as f64,
                    1.0,
                    value_min,
                    value_max,
                    smoothed_power,
                ),
                instantaneous_period: peak_period,
            };
        } else {
            self.last_output = self.unavailable_output(time);
        }

        Ok(self.last_output.clone())
    }

    /// Updates the indicator with one scalar observation, panicking on non-NaN invalid input.
    pub fn update(&mut self, sample: f64, time: i64) -> SpectrumOutput {
        self.try_update(sample, time)
            .unwrap_or_else(|err| panic!("GriffithsSpectrum::update failed: {err}"))
    }

    fn wrap_entity(time: i64, output_value: SpectrumOutput) -> Output {
        vec![
            Box::new(output_value.heatmap),
            Box::new(Scalar::new(time, output_value.instantaneous_period)),
        ]
    }
}

impl Indicator for GriffithsSpectrum {
    fn is_primed(&self) -> bool {
        self.sample_count >= self.prime_count
    }

    fn metadata(&self) -> Metadata {
        self.metadata.clone()
    }

    fn update_scalar(&mut self, sample: &Scalar) -> Output {
        let output_value = self.update(sample.value, sample.time);
        Self::wrap_entity(sample.time, output_value)
    }

    fn update_bar(&mut self, sample: &Bar) -> Output {
        let price = (self.bar_func)(sample);
        let output_value = self.update(price, sample.time);
        Self::wrap_entity(sample.time, output_value)
    }

    fn update_quote(&mut self, sample: &Quote) -> Output {
        let price = (self.quote_func)(sample);
        let output_value = self.update(price, sample.time);
        Self::wrap_entity(sample.time, output_value)
    }

    fn update_trade(&mut self, sample: &Trade) -> Output {
        let price = (self.trade_func)(sample);
        let output_value = self.update(price, sample.time);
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
    use crate::indicators::john_ehlers::griffiths_spectrum::testdata as fixtures;
    use crate::indicators::john_ehlers::griffiths_spectrum::testdata::testdata as inputs;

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
            "{context}: expected {expected}, got {actual} (diff {difference:e})"
        );
    }

    fn verify_reference_case(
        name: &str,
        params: GriffithsSpectrumParams,
        expected_heatmap: &[Vec<f64>],
        expected_min: &[f64],
        expected_max: &[f64],
        expected_ip: &[f64],
    ) {
        let close_prices = inputs::test_input();
        let mut indicator = GriffithsSpectrum::new(&params).unwrap();
        let bins_count = (params.upper_bound - params.lower_bound + 1) as usize;
        let prime_count = 4_usize.max(params.length as usize);

        for (bar_index, &price) in close_prices.iter().enumerate() {
            let timestamp = (bar_index + 1) as i64;
            let current_output = indicator.update(price, timestamp);
            assert_eq!(
                indicator.is_primed(),
                bar_index + 1 >= prime_count,
                "{name}[{bar_index}] is_primed"
            );
            assert_close_or_nan(
                current_output.heatmap.value_min,
                expected_min[bar_index],
                &format!("{name}[{bar_index}].min"),
            );
            assert_close_or_nan(
                current_output.heatmap.value_max,
                expected_max[bar_index],
                &format!("{name}[{bar_index}].max"),
            );
            assert_close_or_nan(
                current_output.instantaneous_period,
                expected_ip[bar_index],
                &format!("{name}[{bar_index}].ip"),
            );
            if bar_index + 1 < prime_count {
                assert!(current_output.heatmap.is_empty());
            } else {
                assert_eq!(current_output.heatmap.values.len(), bins_count);
                for bin_index in 0..bins_count {
                    assert_close_or_nan(
                        current_output.heatmap.values[bin_index],
                        expected_heatmap[bar_index][bin_index],
                        &format!("{name}[{bar_index}][{bin_index}]"),
                    );
                }
            }
        }

        let snapshot = indicator.state();
        assert_eq!(snapshot.coefficients[0], 0.0);
        assert_eq!(snapshot.coefficients[snapshot.coefficients.len() - 1], 0.0);
    }

    #[test]
    fn test_griffiths_spectrum_reference_fixtures() {
        verify_reference_case(
            "LB10_UB40_L40",
            GriffithsSpectrumParams {
                lower_bound: 10,
                upper_bound: 40,
                length: 40,
                ..Default::default()
            },
            &fixtures::expected_lb10_ub40_l40_heatmap(),
            &fixtures::expected_lb10_ub40_l40_min(),
            &fixtures::expected_lb10_ub40_l40_max(),
            &fixtures::expected_lb10_ub40_l40_ip(),
        );
        verify_reference_case(
            "LB10_UB40_L54",
            GriffithsSpectrumParams {
                lower_bound: 10,
                upper_bound: 40,
                length: 54,
                ..Default::default()
            },
            &fixtures::expected_lb10_ub40_l54_heatmap(),
            &fixtures::expected_lb10_ub40_l54_min(),
            &fixtures::expected_lb10_ub40_l54_max(),
            &fixtures::expected_lb10_ub40_l54_ip(),
        );
        verify_reference_case(
            "LB18_UB40_L40",
            GriffithsSpectrumParams {
                lower_bound: 18,
                upper_bound: 40,
                length: 40,
                ..Default::default()
            },
            &fixtures::expected_lb18_ub40_l40_heatmap(),
            &fixtures::expected_lb18_ub40_l40_min(),
            &fixtures::expected_lb18_ub40_l40_max(),
            &fixtures::expected_lb18_ub40_l40_ip(),
        );
        verify_reference_case(
            "LB18_UB40_L80",
            GriffithsSpectrumParams {
                lower_bound: 18,
                upper_bound: 40,
                length: 80,
                ..Default::default()
            },
            &fixtures::expected_lb18_ub40_l80_heatmap(),
            &fixtures::expected_lb18_ub40_l80_min(),
            &fixtures::expected_lb18_ub40_l80_max(),
            &fixtures::expected_lb18_ub40_l80_ip(),
        );
        verify_reference_case(
            "LB12_UB24_L24",
            GriffithsSpectrumParams {
                lower_bound: 12,
                upper_bound: 24,
                length: 24,
                ..Default::default()
            },
            &fixtures::expected_lb12_ub24_l24_heatmap(),
            &fixtures::expected_lb12_ub24_l24_min(),
            &fixtures::expected_lb12_ub24_l24_max(),
            &fixtures::expected_lb12_ub24_l24_ip(),
        );
        verify_reference_case(
            "LB9_UB18_L18",
            GriffithsSpectrumParams {
                lower_bound: 9,
                upper_bound: 18,
                length: 18,
                ..Default::default()
            },
            &fixtures::expected_lb9_ub18_l18_heatmap(),
            &fixtures::expected_lb9_ub18_l18_min(),
            &fixtures::expected_lb9_ub18_l18_max(),
            &fixtures::expected_lb9_ub18_l18_ip(),
        );
        verify_reference_case(
            "LB9_UB99_L99",
            GriffithsSpectrumParams {
                lower_bound: 9,
                upper_bound: 99,
                length: 99,
                ..Default::default()
            },
            &fixtures::expected_lb9_ub99_l99_heatmap(),
            &fixtures::expected_lb9_ub99_l99_min(),
            &fixtures::expected_lb9_ub99_l99_max(),
            &fixtures::expected_lb9_ub99_l99_ip(),
        );
        verify_reference_case(
            "LB24_UB60_L60",
            GriffithsSpectrumParams {
                lower_bound: 24,
                upper_bound: 60,
                length: 60,
                ..Default::default()
            },
            &fixtures::expected_lb24_ub60_l60_heatmap(),
            &fixtures::expected_lb24_ub60_l60_min(),
            &fixtures::expected_lb24_ub60_l60_max(),
            &fixtures::expected_lb24_ub60_l60_ip(),
        );
    }

    #[test]
    fn test_griffiths_spectrum_metadata_entities_and_edge_cases() {
        let mnemonic_cases = [
            (default_params(), "gs(10, 40, 40)", "gs-ip(10, 40, 40)"),
            (
                GriffithsSpectrumParams {
                    bar_component: Some(BarComponent::Median),
                    ..Default::default()
                },
                "gs(10, 40, 40, hl/2)",
                "gs-ip(10, 40, 40, hl/2)",
            ),
            (
                GriffithsSpectrumParams {
                    quote_component: Some(QuoteComponent::Bid),
                    ..Default::default()
                },
                "gs(10, 40, 40, b)",
                "gs-ip(10, 40, 40, b)",
            ),
            (
                GriffithsSpectrumParams {
                    trade_component: Some(TradeComponent::Volume),
                    ..Default::default()
                },
                "gs(10, 40, 40, v)",
                "gs-ip(10, 40, 40, v)",
            ),
            (
                GriffithsSpectrumParams {
                    bar_component: Some(BarComponent::Open),
                    quote_component: Some(QuoteComponent::Ask),
                    ..Default::default()
                },
                "gs(10, 40, 40, o, a)",
                "gs-ip(10, 40, 40, o, a)",
            ),
            (
                GriffithsSpectrumParams {
                    bar_component: Some(BarComponent::Open),
                    trade_component: Some(TradeComponent::Volume),
                    ..Default::default()
                },
                "gs(10, 40, 40, o, v)",
                "gs-ip(10, 40, 40, o, v)",
            ),
            (
                GriffithsSpectrumParams {
                    quote_component: Some(QuoteComponent::Bid),
                    trade_component: Some(TradeComponent::Volume),
                    ..Default::default()
                },
                "gs(10, 40, 40, b, v)",
                "gs-ip(10, 40, 40, b, v)",
            ),
            (
                GriffithsSpectrumParams {
                    lower_bound: 12,
                    upper_bound: 24,
                    length: 24,
                    bar_component: Some(BarComponent::Typical),
                    quote_component: Some(QuoteComponent::Ask),
                    trade_component: Some(TradeComponent::Volume),
                },
                "gs(12, 24, 24, hlc/3, a, v)",
                "gs-ip(12, 24, 24, hlc/3, a, v)",
            ),
        ];

        for (case_params, want_main, want_ip) in mnemonic_cases {
            assert_eq!(mnemonic(&case_params), want_main);
            assert_eq!(instantaneous_period_mnemonic(&case_params), want_ip);
            let indicator = GriffithsSpectrum::new(&case_params).unwrap();
            let meta = indicator.metadata();
            assert_eq!(meta.identifier, Identifier::GriffithsSpectrum);
            assert_eq!(meta.mnemonic, want_main);
            assert_eq!(meta.outputs.len(), 2);
            assert_eq!(meta.outputs[0].shape, Shape::Heatmap);
            assert_eq!(meta.outputs[0].mnemonic, want_main);
            assert_eq!(meta.outputs[1].shape, Shape::Scalar);
            assert_eq!(meta.outputs[1].mnemonic, want_ip);
        }

        let descriptor = descriptor_of(Identifier::GriffithsSpectrum).unwrap();
        assert_eq!(descriptor.family, "John Ehlers");
        assert_eq!(descriptor.adaptivity, Adaptivity::Adaptive);
        assert_eq!(descriptor.input_requirement, InputRequirement::ScalarInput);
        assert_eq!(descriptor.volume_usage, VolumeUsage::NoVolume);
        assert_eq!(descriptor.outputs.len(), 2);
        assert_eq!(descriptor.outputs[0].role, Role::Spectrum);
        assert_eq!(descriptor.outputs[0].pane, Pane::Own);
        assert_eq!(descriptor.outputs[1].role, Role::CyclePeriod);
        assert_eq!(descriptor.outputs[1].pane, Pane::Own);

        let close_prices = inputs::test_input();
        let open_prices = inputs::test_open();
        let high_prices = inputs::test_high();
        let low_prices = inputs::test_low();

        let mut scalar_ind = GriffithsSpectrum::new_default().unwrap();
        let mut bar_ind = GriffithsSpectrum::new_default().unwrap();
        let mut quote_ind = GriffithsSpectrum::new_default().unwrap();
        let mut trade_ind = GriffithsSpectrum::new_default().unwrap();
        let mut open_ind = GriffithsSpectrum::new(&GriffithsSpectrumParams {
            bar_component: Some(BarComponent::Open),
            ..Default::default()
        })
        .unwrap();
        let mut open_ref = GriffithsSpectrum::new_default().unwrap();

        for bar_index in 0..60 {
            let stamp = (bar_index + 1) as i64;
            let close_price = close_prices[bar_index];
            let bar = Bar::new(
                stamp,
                open_prices[bar_index],
                high_prices[bar_index],
                low_prices[bar_index],
                close_price,
                1000.0,
            );
            let scalar = Scalar::new(stamp, close_price);
            let quote = Quote::new(stamp, close_price - 0.5, close_price + 0.5, 10.0, 10.0);
            let trade = Trade::new(stamp, close_price, 10.0);

            let s_out = scalar_ind.update_scalar(&scalar);
            let b_out = bar_ind.update_bar(&bar);
            let q_out = quote_ind.update_quote(&quote);
            let t_out = trade_ind.update_trade(&trade);

            let s_ip = s_out[1].downcast_ref::<Scalar>().unwrap().value;
            let b_ip = b_out[1].downcast_ref::<Scalar>().unwrap().value;
            let q_ip = q_out[1].downcast_ref::<Scalar>().unwrap().value;
            let t_ip = t_out[1].downcast_ref::<Scalar>().unwrap().value;
            assert_close_or_nan(b_ip, s_ip, "bar ip");
            assert_close_or_nan(q_ip, s_ip, "quote ip");
            assert_close_or_nan(t_ip, s_ip, "trade ip");

            let open_bar_out = open_ind.update_bar(&bar);
            let open_ref_out = open_ref.update_scalar(&Scalar::new(stamp, open_prices[bar_index]));
            assert_close_or_nan(
                open_bar_out[1].downcast_ref::<Scalar>().unwrap().value,
                open_ref_out[1].downcast_ref::<Scalar>().unwrap().value,
                "open ip",
            );
        }

        let mut short_ind = GriffithsSpectrum::new(&GriffithsSpectrumParams {
            lower_bound: 18,
            upper_bound: 40,
            length: 2,
            ..Default::default()
        })
        .unwrap();
        for step in 1..=10 {
            let out = short_ind.update(100.0, step);
            if step < 4 {
                assert!(out.heatmap.is_empty());
                assert!(out.instantaneous_period.is_nan());
            } else {
                assert_eq!(out.instantaneous_period, 18.0);
            }
        }

        let mut mutated = scalar_ind.output();
        mutated.heatmap.values[0] = -999.0;
        assert_ne!(scalar_ind.output().heatmap.values[0], -999.0);

        let before_count = scalar_ind.samples_seen();
        let nan_out = scalar_ind.update(f64::NAN, 999);
        assert!(nan_out.heatmap.is_empty());
        assert!(nan_out.instantaneous_period.is_nan());
        assert!(scalar_ind.try_update(f64::INFINITY, 999).is_err());
        assert_eq!(scalar_ind.samples_seen(), before_count);

        scalar_ind.reset();
        assert_eq!(scalar_ind.samples_seen(), 0);
        assert!(!scalar_ind.is_primed());

        for bad_params in [
            GriffithsSpectrumParams {
                lower_bound: 2,
                ..Default::default()
            },
            GriffithsSpectrumParams {
                lower_bound: 100,
                ..Default::default()
            },
            GriffithsSpectrumParams {
                upper_bound: 3,
                ..Default::default()
            },
            GriffithsSpectrumParams {
                upper_bound: 100,
                ..Default::default()
            },
            GriffithsSpectrumParams {
                lower_bound: 40,
                upper_bound: 40,
                ..Default::default()
            },
            GriffithsSpectrumParams {
                lower_bound: 41,
                upper_bound: 40,
                ..Default::default()
            },
            GriffithsSpectrumParams {
                length: 1,
                ..Default::default()
            },
            GriffithsSpectrumParams {
                length: 100,
                ..Default::default()
            },
        ] {
            assert!(GriffithsSpectrum::new(&bad_params).is_err());
        }
    }
}
