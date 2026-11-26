use std::f64::consts::{LN_10, PI};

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
const FOUR_PI: f64 = 4.0 * PI;
const LOG_TEN: f64 = LN_10;
const DB_CAP: f64 = 20.0;
const CENTROID_DB_LIMIT: f64 = 3.0;
const DOMINANT_CYCLE_FLOOR: f64 = 8.0;
const DOMINANT_CYCLE_FALLBACK: f64 = 20.0;
const INITIAL_DELTA: f64 = 0.1;

/// Output indices for Ehlers' Filter Bank Spectrum indicator.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum FilterBankSpectrumOutput {
    /// Filter bank spectrum heatmap column in dB across `[min_period, max_period]`.
    Value = 1,
    /// Median-smoothed centroid dominant cycle period estimate in bars.
    DominantCycle = 2,
    /// Tuned bandpass sine oscillator output in price units.
    Sine = 3,
    /// Tuned bandpass cosine signal output in price units.
    Cosine = 4,
}

impl FilterBankSpectrumOutput {
    pub fn as_str(&self) -> &'static str {
        match self {
            Self::Value => "value",
            Self::DominantCycle => "dominantCycle",
            Self::Sine => "sine",
            Self::Cosine => "cosine",
        }
    }

    pub fn is_known(&self) -> bool {
        matches!(
            self,
            Self::Value | Self::DominantCycle | Self::Sine | Self::Cosine
        )
    }
}

impl std::fmt::Display for FilterBankSpectrumOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

/// Parameters to create a `FilterBankSpectrum` instance.
///
/// Defaults correspond to Ehlers' March 2008 article settings.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct FilterBankSpectrumParams {
    /// Shortest evaluated integer cycle period in bars (>= 8). Default is 8.
    pub min_period: i32,
    /// Longest evaluated integer cycle period in bars (>= min_period). Default is 50.
    pub max_period: i32,
    /// Shortest integer cycle period included in the 3 dB centroid ([min_period, max_period]). Default is 10.
    pub centroid_min_period: i32,
    /// Single-pole high-pass cutoff period in bars (> 4.0). Default is 40.0.
    pub highpass_period: f64,
    /// Rolling median window length applied to raw centroid periods (>= 1). Default is 10.
    pub median_length: i32,
    /// Steady-state fractional bandpass filter bandwidth in `(0.0, 0.5]`. Default is 0.15.
    pub bandwidth: f64,
    /// Bar component to extract (`None` defaults to `Close` and is omitted from the mnemonic).
    pub bar_component: Option<BarComponent>,
    /// Quote component to extract (`None` defaults to `Mid` and is omitted from the mnemonic).
    pub quote_component: Option<QuoteComponent>,
    /// Trade component to extract (`None` defaults to `Price` and is omitted from the mnemonic).
    pub trade_component: Option<TradeComponent>,
}

pub type Params = FilterBankSpectrumParams;

impl Default for FilterBankSpectrumParams {
    fn default() -> Self {
        Self {
            min_period: 8,
            max_period: 50,
            centroid_min_period: 10,
            highpass_period: 40.0,
            median_length: 10,
            bandwidth: 0.15,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Returns default Ehlers March 2008 article parameters.
pub fn default_params() -> FilterBankSpectrumParams {
    FilterBankSpectrumParams::default()
}

/// Formats a float parameter cleanly for mnemonics without `-0`.
pub fn format_number(value: f64) -> String {
    let normalized = if value == 0.0 { 0.0 } else { value };
    format!("{normalized}")
}

fn format_mnemonic(prefix: &str, params: &FilterBankSpectrumParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let comp_suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    let highpass_text = format_number(params.highpass_period);
    let bandwidth_text = format_number(params.bandwidth);
    format!(
        "{prefix}({}, {}, {}, {highpass_text}, {}, {bandwidth_text}{comp_suffix})",
        params.min_period, params.max_period, params.centroid_min_period, params.median_length
    )
}

/// Builds the primary heatmap mnemonic for `FilterBankSpectrum`.
pub fn mnemonic(params: &FilterBankSpectrumParams) -> String {
    format_mnemonic("fbs", params)
}

/// Builds the dominant-cycle mnemonic for `FilterBankSpectrum`.
pub fn dominant_cycle_mnemonic(params: &FilterBankSpectrumParams) -> String {
    format_mnemonic("fbs-dc", params)
}

/// Builds the tuned sine mnemonic for `FilterBankSpectrum`.
pub fn sine_mnemonic(params: &FilterBankSpectrumParams) -> String {
    format_mnemonic("fbs-sine", params)
}

/// Builds the tuned cosine mnemonic for `FilterBankSpectrum`.
pub fn cosine_mnemonic(params: &FilterBankSpectrumParams) -> String {
    format_mnemonic("fbs-cosine", params)
}

/// Spectrum heatmap column, dominant cycle period, and tuned sine/cosine per observation.
#[derive(Debug, Clone)]
pub struct SpectrumOutput {
    pub heatmap: Heatmap,
    pub dominant_cycle: f64,
    pub sine: f64,
    pub cosine: f64,
}

/// Snapshot of committed internal filter-bank state.
#[derive(Debug, Clone, PartialEq)]
pub struct SpectrumState {
    pub high_pass: f64,
    pub smoothed_high_pass: f64,
    pub delta: f64,
    pub centroid: f64,
    pub tuned_period: f64,
    pub sine: f64,
    pub cosine: f64,
    pub amplitudes: Vec<f64>,
    pub decibels: Vec<f64>,
}

/// Validated numeric parameters resolved at construction time.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ResolvedParams {
    pub min_period: usize,
    pub max_period: usize,
    pub centroid_min_period: usize,
    pub highpass_period: f64,
    pub median_length: usize,
    pub bandwidth: f64,
}

fn channel_alpha(period: f64, delta: f64) -> f64 {
    let cosine_term = (FOUR_PI * delta / period).cos();
    if cosine_term == 0.0 {
        return f64::NAN;
    }
    let gamma = 1.0 / cosine_term;
    let radicand = gamma * gamma - 1.0;
    if radicand < 0.0 {
        return f64::NAN;
    }
    gamma - radicand.sqrt()
}

/// Ehlers' March 2008 Filter Bank Spectrum (`FBS`) indicator.
pub struct FilterBankSpectrum {
    resolved: ResolvedParams,
    highpass_alpha: f64,
    warmup_bars: usize,
    metadata: Metadata,
    periods: Vec<usize>,
    betas: Vec<f64>,
    sample_count: usize,
    previous_price: f64,
    highpass_history: [f64; 6],
    smoothed_high_pass: f64,
    old_inphase: Vec<f64>,
    older_inphase: Vec<f64>,
    old_quadrature: Vec<f64>,
    older_quadrature: Vec<f64>,
    old_real: Vec<f64>,
    older_real: Vec<f64>,
    old_imag: Vec<f64>,
    older_imag: Vec<f64>,
    amplitudes: Vec<f64>,
    decibels: Vec<f64>,
    centroid: f64,
    centroid_history: Vec<f64>,
    tuned_period: f64,
    delta: f64,
    sine: f64,
    older_sine: f64,
    cosine: f64,
    last_output: SpectrumOutput,
    bar_func: fn(&Bar) -> f64,
    quote_func: fn(&Quote) -> f64,
    trade_func: fn(&Trade) -> f64,
}

impl FilterBankSpectrum {
    /// Creates a new `FilterBankSpectrum` with the supplied parameters.
    pub fn new(params: &FilterBankSpectrumParams) -> Result<Self, String> {
        const INVALID: &str = "invalid filter bank spectrum parameters";

        if params.min_period < 8 {
            return Err(format!("{INVALID}: min_period must be an integer >= 8"));
        }
        if params.max_period < params.min_period {
            return Err(format!(
                "{INVALID}: max_period must be an integer >= min_period"
            ));
        }
        if params.centroid_min_period < params.min_period
            || params.centroid_min_period > params.max_period
        {
            return Err(format!(
                "{INVALID}: centroid_min_period must be in [min_period, max_period]"
            ));
        }
        if params.median_length < 1 {
            return Err(format!("{INVALID}: median_length must be an integer >= 1"));
        }
        if !params.highpass_period.is_finite() || params.highpass_period <= 4.0 {
            return Err(format!(
                "{INVALID}: highpass_period must be a finite real number > 4.0"
            ));
        }
        if !params.bandwidth.is_finite() || params.bandwidth <= 0.0 || params.bandwidth > 0.5 {
            return Err(format!(
                "{INVALID}: bandwidth must be a finite real number in (0.0, 0.5]"
            ));
        }

        let omega = TWO_PI / params.highpass_period;
        let cosine_omega = omega.cos();
        if cosine_omega == 0.0 {
            return Err(format!(
                "{INVALID}: highpass_period produces a singular high-pass pole"
            ));
        }
        let highpass_alpha = (1.0 - omega.sin()) / cosine_omega;
        if !highpass_alpha.is_finite() {
            return Err(format!(
                "{INVALID}: highpass_period must produce a finite high-pass pole"
            ));
        }

        let min_period = params.min_period as usize;
        let max_period = params.max_period as usize;
        let centroid_min_period = params.centroid_min_period as usize;
        let median_length = params.median_length as usize;
        let warmup_bars = 6_usize.max(median_length - 1);

        let resolved = ResolvedParams {
            min_period,
            max_period,
            centroid_min_period,
            highpass_period: params.highpass_period,
            median_length,
            bandwidth: params.bandwidth,
        };

        let periods: Vec<usize> = (min_period..=max_period).collect();
        let channel_count = periods.len();
        let mut betas = Vec::with_capacity(channel_count);
        for &period in &periods {
            betas.push((TWO_PI / (period as f64)).cos());
        }

        let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);

        let mnemonic_text = mnemonic(params);
        let description_text = format!("Filter bank spectrum {mnemonic_text}");
        let mnemonic_dc = dominant_cycle_mnemonic(params);
        let description_dc = format!("Filter bank spectrum dominant cycle {mnemonic_dc}");
        let mnemonic_sine = sine_mnemonic(params);
        let description_sine = format!("Filter bank spectrum sine {mnemonic_sine}");
        let mnemonic_cosine = cosine_mnemonic(params);
        let description_cosine = format!("Filter bank spectrum cosine {mnemonic_cosine}");

        let metadata = build_metadata(
            Identifier::FilterBankSpectrum,
            &mnemonic_text,
            &description_text,
            &[
                OutputText {
                    mnemonic: mnemonic_text.clone(),
                    description: description_text.clone(),
                },
                OutputText {
                    mnemonic: mnemonic_dc,
                    description: description_dc,
                },
                OutputText {
                    mnemonic: mnemonic_sine,
                    description: description_sine,
                },
                OutputText {
                    mnemonic: mnemonic_cosine,
                    description: description_cosine,
                },
            ],
        );

        let initial_output = SpectrumOutput {
            heatmap: Heatmap::empty(0, min_period as f64, max_period as f64, 1.0),
            dominant_cycle: f64::NAN,
            sine: f64::NAN,
            cosine: f64::NAN,
        };

        Ok(Self {
            resolved,
            highpass_alpha,
            warmup_bars,
            metadata,
            periods,
            betas,
            sample_count: 0,
            previous_price: 0.0,
            highpass_history: [0.0; 6],
            smoothed_high_pass: 0.0,
            old_inphase: vec![0.0; channel_count],
            older_inphase: vec![0.0; channel_count],
            old_quadrature: vec![0.0; channel_count],
            older_quadrature: vec![0.0; channel_count],
            old_real: vec![0.0; channel_count],
            older_real: vec![0.0; channel_count],
            old_imag: vec![0.0; channel_count],
            older_imag: vec![0.0; channel_count],
            amplitudes: vec![0.0; channel_count],
            decibels: vec![0.0; channel_count],
            centroid: 0.0,
            centroid_history: vec![0.0; median_length],
            tuned_period: 0.0,
            delta: INITIAL_DELTA,
            sine: 0.0,
            older_sine: 0.0,
            cosine: 0.0,
            last_output: initial_output,
            bar_func: bar_component_value(bar_comp),
            quote_func: quote_component_value(quote_comp),
            trade_func: trade_component_value(trade_comp),
        })
    }

    /// Creates a new `FilterBankSpectrum` with default article parameters.
    pub fn new_default() -> Result<Self, String> {
        Self::new(&FilterBankSpectrumParams::default())
    }

    /// Returns the validated resolved parameters.
    pub fn parameters(&self) -> ResolvedParams {
        self.resolved
    }

    /// Returns the shortest evaluated cycle period.
    pub fn min_period(&self) -> usize {
        self.resolved.min_period
    }

    /// Returns the longest evaluated cycle period.
    pub fn max_period(&self) -> usize {
        self.resolved.max_period
    }

    /// Returns the number of warmup observations (`max(6, median_length - 1)`).
    pub fn warmup_bars(&self) -> usize {
        self.warmup_bars
    }

    /// Returns the number of accepted finite observations seen since construction or reset.
    pub fn samples_seen(&self) -> usize {
        self.sample_count
    }

    /// Returns an owned snapshot of committed internal state.
    pub fn state(&self) -> SpectrumState {
        SpectrumState {
            high_pass: self.highpass_history[0],
            smoothed_high_pass: self.smoothed_high_pass,
            delta: self.delta,
            centroid: self.centroid,
            tuned_period: self.tuned_period,
            sine: self.sine,
            cosine: self.cosine,
            amplitudes: self.amplitudes.clone(),
            decibels: self.decibels.clone(),
        }
    }

    /// Returns an owned copy of the most recent accepted output.
    pub fn output(&self) -> SpectrumOutput {
        self.last_output.clone()
    }

    fn unavailable_output(&self, time: i64) -> SpectrumOutput {
        SpectrumOutput {
            heatmap: Heatmap::empty(
                time,
                self.resolved.min_period as f64,
                self.resolved.max_period as f64,
                1.0,
            ),
            dominant_cycle: f64::NAN,
            sine: f64::NAN,
            cosine: f64::NAN,
        }
    }

    /// Resets all streaming filter-bank, centroid, and oscillator state.
    pub fn reset(&mut self) {
        self.sample_count = 0;
        self.previous_price = 0.0;
        self.highpass_history = [0.0; 6];
        self.smoothed_high_pass = 0.0;
        self.old_inphase.fill(0.0);
        self.older_inphase.fill(0.0);
        self.old_quadrature.fill(0.0);
        self.older_quadrature.fill(0.0);
        self.old_real.fill(0.0);
        self.older_real.fill(0.0);
        self.old_imag.fill(0.0);
        self.older_imag.fill(0.0);
        self.amplitudes.fill(0.0);
        self.decibels.fill(0.0);
        self.centroid = 0.0;
        self.centroid_history.fill(0.0);
        self.tuned_period = 0.0;
        self.delta = INITIAL_DELTA;
        self.sine = 0.0;
        self.older_sine = 0.0;
        self.cosine = 0.0;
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

        let bar_number = self.sample_count + 1;
        let high_pass = 0.5 * (1.0 + self.highpass_alpha) * (sample - self.previous_price)
            + self.highpass_alpha * self.highpass_history[0];
        let mut smooth = (high_pass
            + 2.0 * self.highpass_history[0]
            + 3.0 * self.highpass_history[1]
            + 3.0 * self.highpass_history[2]
            + 2.0 * self.highpass_history[3]
            + self.highpass_history[4])
            / 12.0;
        if bar_number < 7 {
            smooth = sample - self.previous_price;
        }
        if bar_number == 1 {
            smooth = 0.0;
        }
        if !high_pass.is_finite() || !smooth.is_finite() {
            return Err("input causes non-finite filter arithmetic; state was not changed".to_string());
        }

        let delta = self
            .resolved
            .bandwidth
            .max(-0.015 * (bar_number as f64) + 0.5);
        let channel_count = self.periods.len();
        let mut current_inphase = vec![0.0; channel_count];
        let mut current_quadrature = vec![0.0; channel_count];
        let mut real_parts = vec![0.0; channel_count];
        let mut imag_parts = vec![0.0; channel_count];
        let mut powers = vec![0.0; channel_count];
        let mut maximum = 0.0;

        if bar_number > 6 {
            for (channel_index, &period) in self.periods.iter().enumerate() {
                let period_float = period as f64;
                let alpha = channel_alpha(period_float, delta);
                let beta = self.betas[channel_index];
                let inphase_value = smooth;
                let quadrature_value = (period_float / TWO_PI) * (smooth - self.smoothed_high_pass);
                let real_value =
                    0.5 * (1.0 - alpha) * (inphase_value - self.older_inphase[channel_index])
                        + beta * (1.0 + alpha) * self.old_real[channel_index]
                        - alpha * self.older_real[channel_index];
                let imag_value =
                    0.5 * (1.0 - alpha) * (quadrature_value - self.older_quadrature[channel_index])
                        + beta * (1.0 + alpha) * self.old_imag[channel_index]
                        - alpha * self.older_imag[channel_index];
                let power_value = real_value * real_value + imag_value * imag_value;
                if !quadrature_value.is_finite()
                    || !real_value.is_finite()
                    || !imag_value.is_finite()
                    || !power_value.is_finite()
                {
                    return Err(
                        "input causes non-finite filter arithmetic; state was not changed"
                            .to_string(),
                    );
                }
                current_inphase[channel_index] = inphase_value;
                current_quadrature[channel_index] = quadrature_value;
                real_parts[channel_index] = real_value;
                imag_parts[channel_index] = imag_value;
                powers[channel_index] = power_value;
                if channel_index == 0 || power_value > maximum {
                    maximum = power_value;
                }
            }
        }

        let mut next_decibels = self.decibels.clone();
        for (channel_index, &power_value) in powers.iter().enumerate() {
            if maximum != 0.0 && power_value / maximum > 0.0 {
                next_decibels[channel_index] =
                    -10.0 * (0.01 / (1.0 - 0.99 * power_value / maximum)).ln() / LOG_TEN;
            }
            if next_decibels[channel_index] > DB_CAP {
                next_decibels[channel_index] = DB_CAP;
            }
            if !next_decibels[channel_index].is_finite() {
                return Err(
                    "input causes non-finite filter arithmetic; state was not changed".to_string(),
                );
            }
        }

        let mut numerator = 0.0;
        let mut denominator = 0.0;
        let mut next_centroid = self.centroid;
        for (channel_index, &period) in self.periods.iter().enumerate() {
            if period >= self.resolved.centroid_min_period {
                if next_decibels[channel_index] <= CENTROID_DB_LIMIT {
                    let weight = DB_CAP - next_decibels[channel_index];
                    numerator += (period as f64) * weight;
                    denominator += weight;
                }
                if denominator != 0.0 {
                    next_centroid = numerator / denominator;
                }
            }
        }

        let median_length = self.resolved.median_length;
        let mut next_centroid_history = Vec::with_capacity(median_length);
        next_centroid_history.push(next_centroid);
        next_centroid_history.extend_from_slice(&self.centroid_history[..median_length - 1]);

        let mut ordered = next_centroid_history.clone();
        ordered.sort_by(|left, right| left.total_cmp(right));
        let middle = median_length / 2;
        let mut dominant = if median_length % 2 != 0 {
            ordered[middle]
        } else {
            (ordered[middle - 1] + ordered[middle]) / 2.0
        };
        if dominant < DOMINANT_CYCLE_FLOOR {
            dominant = DOMINANT_CYCLE_FALLBACK;
        }

        let tuned_alpha = channel_alpha(dominant, delta);
        let tuned_beta = (TWO_PI / dominant).cos();
        let next_sine = 0.5 * (1.0 - tuned_alpha) * (smooth - self.smoothed_high_pass)
            + tuned_beta * (1.0 + tuned_alpha) * self.sine
            - tuned_alpha * self.older_sine;
        let next_cosine = (dominant / TWO_PI) * (next_sine - self.sine);

        if !next_centroid.is_finite()
            || !dominant.is_finite()
            || !next_sine.is_finite()
            || !next_cosine.is_finite()
        {
            return Err(
                "input causes non-finite filter arithmetic; state was not changed".to_string(),
            );
        }

        self.older_inphase = std::mem::replace(&mut self.old_inphase, current_inphase);
        self.older_quadrature = std::mem::replace(&mut self.old_quadrature, current_quadrature);
        self.older_real = std::mem::replace(&mut self.old_real, real_parts);
        self.older_imag = std::mem::replace(&mut self.old_imag, imag_parts);
        self.amplitudes = powers;
        self.decibels = next_decibels.clone();
        for lag in (1..=5).rev() {
            self.highpass_history[lag] = self.highpass_history[lag - 1];
        }
        self.highpass_history[0] = high_pass;
        self.smoothed_high_pass = smooth;
        self.previous_price = sample;
        self.centroid = next_centroid;
        self.centroid_history = next_centroid_history;
        self.tuned_period = dominant;
        self.delta = delta;
        self.older_sine = self.sine;
        self.sine = next_sine;
        self.cosine = next_cosine;
        self.sample_count = bar_number;

        if self.sample_count > self.warmup_bars {
            let mut value_min = next_decibels[0];
            let mut value_max = next_decibels[0];
            for &channel_value in &next_decibels[1..] {
                if channel_value < value_min {
                    value_min = channel_value;
                }
                if channel_value > value_max {
                    value_max = channel_value;
                }
            }
            self.last_output = SpectrumOutput {
                heatmap: Heatmap::new(
                    time,
                    self.resolved.min_period as f64,
                    self.resolved.max_period as f64,
                    1.0,
                    value_min,
                    value_max,
                    next_decibels,
                ),
                dominant_cycle: dominant,
                sine: next_sine,
                cosine: next_cosine,
            };
        } else {
            self.last_output = self.unavailable_output(time);
        }

        Ok(self.last_output.clone())
    }

    /// Updates the indicator with one scalar observation, panicking on non-NaN invalid input.
    pub fn update(&mut self, sample: f64, time: i64) -> SpectrumOutput {
        self.try_update(sample, time)
            .unwrap_or_else(|err| panic!("FilterBankSpectrum::update failed: {err}"))
    }

    fn wrap_entity(time: i64, output_value: SpectrumOutput) -> Output {
        vec![
            Box::new(output_value.heatmap),
            Box::new(Scalar::new(time, output_value.dominant_cycle)),
            Box::new(Scalar::new(time, output_value.sine)),
            Box::new(Scalar::new(time, output_value.cosine)),
        ]
    }
}

impl Indicator for FilterBankSpectrum {
    fn is_primed(&self) -> bool {
        self.sample_count > self.warmup_bars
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
    use crate::indicators::john_ehlers::filter_bank_spectrum::testdata::testdata as data;

    const HEATMAP_TOLERANCE: f64 = 3e-10;
    const EXTENDED_BANK_HEATMAP_TOLERANCE: f64 = 1e-9;
    const SCALAR_TOLERANCE: f64 = 3e-11;
    const EXACT_TOLERANCE: f64 = 1e-13;

    fn assert_close_tol(actual: f64, expected: f64, tolerance: f64, context: &str) {
        if expected.is_nan() {
            assert!(actual.is_nan(), "{context}: expected NaN, got {actual}");
            return;
        }
        assert!(
            !actual.is_nan(),
            "{context}: expected {expected}, got NaN"
        );
        let bound = tolerance.max(expected.abs() * tolerance);
        let difference = (actual - expected).abs();
        assert!(
            difference <= bound,
            "{context}: expected {expected}, got {actual} (diff {difference:e} > {bound:e})"
        );
    }

    fn assert_same_output(actual: &SpectrumOutput, expected: &SpectrumOutput) {
        assert_eq!(actual.heatmap.time, expected.heatmap.time);
        assert_eq!(actual.heatmap.parameter_first, expected.heatmap.parameter_first);
        assert_eq!(actual.heatmap.parameter_last, expected.heatmap.parameter_last);
        assert_eq!(
            actual.heatmap.parameter_resolution,
            expected.heatmap.parameter_resolution
        );
        assert_eq!(actual.heatmap.is_empty(), expected.heatmap.is_empty());
        assert_close_tol(actual.heatmap.value_min, expected.heatmap.value_min, EXACT_TOLERANCE, "value_min");
        assert_close_tol(actual.heatmap.value_max, expected.heatmap.value_max, EXACT_TOLERANCE, "value_max");
        assert_close_tol(actual.dominant_cycle, expected.dominant_cycle, EXACT_TOLERANCE, "dominant_cycle");
        assert_close_tol(actual.sine, expected.sine, EXACT_TOLERANCE, "sine");
        assert_close_tol(actual.cosine, expected.cosine, EXACT_TOLERANCE, "cosine");
        assert_eq!(actual.heatmap.values.len(), expected.heatmap.values.len());
        for channel_index in 0..actual.heatmap.values.len() {
            assert_close_tol(
                actual.heatmap.values[channel_index],
                expected.heatmap.values[channel_index],
                EXACT_TOLERANCE,
                "heatmap_cell",
            );
        }
    }

    struct ReferenceCase {
        name: &'static str,
        params: FilterBankSpectrumParams,
        expected_heatmap: Vec<Vec<f64>>,
        expected_min: Vec<f64>,
        expected_max: Vec<f64>,
        expected_dc: Vec<f64>,
        expected_sine: Vec<f64>,
        expected_cosine: Vec<f64>,
    }

    #[test]
    fn test_all_12_reference_cases() {
        let prices = data::test_input();
        let cases = vec![
            ReferenceCase {
                name: "P8_Q50_C10_HP40_M10_B0_15",
                params: FilterBankSpectrumParams::default(),
                expected_heatmap: data::expected_p8_q50_c10_hp40_m10_b0_15_heatmap(),
                expected_min: data::expected_p8_q50_c10_hp40_m10_b0_15_min(),
                expected_max: data::expected_p8_q50_c10_hp40_m10_b0_15_max(),
                expected_dc: data::expected_p8_q50_c10_hp40_m10_b0_15_dominant_cycle(),
                expected_sine: data::expected_p8_q50_c10_hp40_m10_b0_15_sine(),
                expected_cosine: data::expected_p8_q50_c10_hp40_m10_b0_15_cosine(),
            },
            ReferenceCase {
                name: "P8_Q50_C8_HP40_M10_B0_15",
                params: FilterBankSpectrumParams {
                    centroid_min_period: 8,
                    ..Default::default()
                },
                expected_heatmap: data::expected_p8_q50_c8_hp40_m10_b0_15_heatmap(),
                expected_min: data::expected_p8_q50_c8_hp40_m10_b0_15_min(),
                expected_max: data::expected_p8_q50_c8_hp40_m10_b0_15_max(),
                expected_dc: data::expected_p8_q50_c8_hp40_m10_b0_15_dominant_cycle(),
                expected_sine: data::expected_p8_q50_c8_hp40_m10_b0_15_sine(),
                expected_cosine: data::expected_p8_q50_c8_hp40_m10_b0_15_cosine(),
            },
            ReferenceCase {
                name: "P8_Q50_C10_HP40_M1_B0_15",
                params: FilterBankSpectrumParams {
                    median_length: 1,
                    ..Default::default()
                },
                expected_heatmap: data::expected_p8_q50_c10_hp40_m1_b0_15_heatmap(),
                expected_min: data::expected_p8_q50_c10_hp40_m1_b0_15_min(),
                expected_max: data::expected_p8_q50_c10_hp40_m1_b0_15_max(),
                expected_dc: data::expected_p8_q50_c10_hp40_m1_b0_15_dominant_cycle(),
                expected_sine: data::expected_p8_q50_c10_hp40_m1_b0_15_sine(),
                expected_cosine: data::expected_p8_q50_c10_hp40_m1_b0_15_cosine(),
            },
            ReferenceCase {
                name: "P8_Q50_C10_HP40_M5_B0_15",
                params: FilterBankSpectrumParams {
                    median_length: 5,
                    ..Default::default()
                },
                expected_heatmap: data::expected_p8_q50_c10_hp40_m5_b0_15_heatmap(),
                expected_min: data::expected_p8_q50_c10_hp40_m5_b0_15_min(),
                expected_max: data::expected_p8_q50_c10_hp40_m5_b0_15_max(),
                expected_dc: data::expected_p8_q50_c10_hp40_m5_b0_15_dominant_cycle(),
                expected_sine: data::expected_p8_q50_c10_hp40_m5_b0_15_sine(),
                expected_cosine: data::expected_p8_q50_c10_hp40_m5_b0_15_cosine(),
            },
            ReferenceCase {
                name: "P8_Q50_C10_HP40_M20_B0_15",
                params: FilterBankSpectrumParams {
                    median_length: 20,
                    ..Default::default()
                },
                expected_heatmap: data::expected_p8_q50_c10_hp40_m20_b0_15_heatmap(),
                expected_min: data::expected_p8_q50_c10_hp40_m20_b0_15_min(),
                expected_max: data::expected_p8_q50_c10_hp40_m20_b0_15_max(),
                expected_dc: data::expected_p8_q50_c10_hp40_m20_b0_15_dominant_cycle(),
                expected_sine: data::expected_p8_q50_c10_hp40_m20_b0_15_sine(),
                expected_cosine: data::expected_p8_q50_c10_hp40_m20_b0_15_cosine(),
            },
            ReferenceCase {
                name: "P8_Q50_C10_HP40_M10_B0_1",
                params: FilterBankSpectrumParams {
                    bandwidth: 0.1,
                    ..Default::default()
                },
                expected_heatmap: data::expected_p8_q50_c10_hp40_m10_b0_1_heatmap(),
                expected_min: data::expected_p8_q50_c10_hp40_m10_b0_1_min(),
                expected_max: data::expected_p8_q50_c10_hp40_m10_b0_1_max(),
                expected_dc: data::expected_p8_q50_c10_hp40_m10_b0_1_dominant_cycle(),
                expected_sine: data::expected_p8_q50_c10_hp40_m10_b0_1_sine(),
                expected_cosine: data::expected_p8_q50_c10_hp40_m10_b0_1_cosine(),
            },
            ReferenceCase {
                name: "P8_Q50_C10_HP40_M10_B0_25",
                params: FilterBankSpectrumParams {
                    bandwidth: 0.25,
                    ..Default::default()
                },
                expected_heatmap: data::expected_p8_q50_c10_hp40_m10_b0_25_heatmap(),
                expected_min: data::expected_p8_q50_c10_hp40_m10_b0_25_min(),
                expected_max: data::expected_p8_q50_c10_hp40_m10_b0_25_max(),
                expected_dc: data::expected_p8_q50_c10_hp40_m10_b0_25_dominant_cycle(),
                expected_sine: data::expected_p8_q50_c10_hp40_m10_b0_25_sine(),
                expected_cosine: data::expected_p8_q50_c10_hp40_m10_b0_25_cosine(),
            },
            ReferenceCase {
                name: "P8_Q50_C10_HP20_M10_B0_15",
                params: FilterBankSpectrumParams {
                    highpass_period: 20.0,
                    ..Default::default()
                },
                expected_heatmap: data::expected_p8_q50_c10_hp20_m10_b0_15_heatmap(),
                expected_min: data::expected_p8_q50_c10_hp20_m10_b0_15_min(),
                expected_max: data::expected_p8_q50_c10_hp20_m10_b0_15_max(),
                expected_dc: data::expected_p8_q50_c10_hp20_m10_b0_15_dominant_cycle(),
                expected_sine: data::expected_p8_q50_c10_hp20_m10_b0_15_sine(),
                expected_cosine: data::expected_p8_q50_c10_hp20_m10_b0_15_cosine(),
            },
            ReferenceCase {
                name: "P8_Q50_C10_HP80_M10_B0_15",
                params: FilterBankSpectrumParams {
                    highpass_period: 80.0,
                    ..Default::default()
                },
                expected_heatmap: data::expected_p8_q50_c10_hp80_m10_b0_15_heatmap(),
                expected_min: data::expected_p8_q50_c10_hp80_m10_b0_15_min(),
                expected_max: data::expected_p8_q50_c10_hp80_m10_b0_15_max(),
                expected_dc: data::expected_p8_q50_c10_hp80_m10_b0_15_dominant_cycle(),
                expected_sine: data::expected_p8_q50_c10_hp80_m10_b0_15_sine(),
                expected_cosine: data::expected_p8_q50_c10_hp80_m10_b0_15_cosine(),
            },
            ReferenceCase {
                name: "P10_Q30_C10_HP40_M10_B0_15",
                params: FilterBankSpectrumParams {
                    min_period: 10,
                    max_period: 30,
                    centroid_min_period: 10,
                    ..Default::default()
                },
                expected_heatmap: data::expected_p10_q30_c10_hp40_m10_b0_15_heatmap(),
                expected_min: data::expected_p10_q30_c10_hp40_m10_b0_15_min(),
                expected_max: data::expected_p10_q30_c10_hp40_m10_b0_15_max(),
                expected_dc: data::expected_p10_q30_c10_hp40_m10_b0_15_dominant_cycle(),
                expected_sine: data::expected_p10_q30_c10_hp40_m10_b0_15_sine(),
                expected_cosine: data::expected_p10_q30_c10_hp40_m10_b0_15_cosine(),
            },
            ReferenceCase {
                name: "P8_Q80_C10_HP40_M10_B0_15",
                params: FilterBankSpectrumParams {
                    max_period: 80,
                    ..Default::default()
                },
                expected_heatmap: data::expected_p8_q80_c10_hp40_m10_b0_15_heatmap(),
                expected_min: data::expected_p8_q80_c10_hp40_m10_b0_15_min(),
                expected_max: data::expected_p8_q80_c10_hp40_m10_b0_15_max(),
                expected_dc: data::expected_p8_q80_c10_hp40_m10_b0_15_dominant_cycle(),
                expected_sine: data::expected_p8_q80_c10_hp40_m10_b0_15_sine(),
                expected_cosine: data::expected_p8_q80_c10_hp40_m10_b0_15_cosine(),
            },
            ReferenceCase {
                name: "P20_Q20_C20_HP40_M10_B0_15",
                params: FilterBankSpectrumParams {
                    min_period: 20,
                    max_period: 20,
                    centroid_min_period: 20,
                    ..Default::default()
                },
                expected_heatmap: data::expected_p20_q20_c20_hp40_m10_b0_15_heatmap(),
                expected_min: data::expected_p20_q20_c20_hp40_m10_b0_15_min(),
                expected_max: data::expected_p20_q20_c20_hp40_m10_b0_15_max(),
                expected_dc: data::expected_p20_q20_c20_hp40_m10_b0_15_dominant_cycle(),
                expected_sine: data::expected_p20_q20_c20_hp40_m10_b0_15_sine(),
                expected_cosine: data::expected_p20_q20_c20_hp40_m10_b0_15_cosine(),
            },
        ];

        for case_item in &cases {
            let mut indicator = FilterBankSpectrum::new(&case_item.params).unwrap();
            let channel_count =
                (case_item.params.max_period - case_item.params.min_period + 1) as usize;
            let case_heatmap_tolerance = if case_item.params.max_period > 50 {
                EXTENDED_BANK_HEATMAP_TOLERANCE
            } else {
                HEATMAP_TOLERANCE
            };

            for (sample_index, &price) in prices.iter().enumerate() {
                let timestamp = sample_index as i64;
                let current_output = indicator.update(price, timestamp);
                assert_eq!(current_output.heatmap.time, timestamp);
                assert_eq!(
                    current_output.heatmap.parameter_first,
                    case_item.params.min_period as f64
                );
                assert_eq!(
                    current_output.heatmap.parameter_last,
                    case_item.params.max_period as f64
                );
                assert_eq!(current_output.heatmap.parameter_resolution, 1.0);

                let expected_row = &case_item.expected_heatmap[sample_index];
                if sample_index < indicator.warmup_bars() {
                    assert!(!indicator.is_primed());
                    assert!(current_output.heatmap.is_empty());
                    assert!(current_output.heatmap.value_min.is_nan());
                    assert!(current_output.heatmap.value_max.is_nan());
                    assert!(case_item.expected_dc[sample_index].is_nan());
                    assert!(case_item.expected_sine[sample_index].is_nan());
                    assert!(case_item.expected_cosine[sample_index].is_nan());
                    assert!(current_output.dominant_cycle.is_nan());
                    assert!(current_output.sine.is_nan());
                    assert!(current_output.cosine.is_nan());
                    for cell in expected_row {
                        assert!(cell.is_nan());
                    }
                } else {
                    assert!(indicator.is_primed());
                    assert!(!current_output.heatmap.is_empty());
                    assert_eq!(current_output.heatmap.values.len(), channel_count);
                    assert_close_tol(
                        current_output.heatmap.value_min,
                        case_item.expected_min[sample_index],
                        case_heatmap_tolerance,
                        case_item.name,
                    );
                    assert_close_tol(
                        current_output.heatmap.value_max,
                        case_item.expected_max[sample_index],
                        case_heatmap_tolerance,
                        case_item.name,
                    );
                    assert_close_tol(
                        current_output.dominant_cycle,
                        case_item.expected_dc[sample_index],
                        SCALAR_TOLERANCE,
                        case_item.name,
                    );
                    assert_close_tol(
                        current_output.sine,
                        case_item.expected_sine[sample_index],
                        SCALAR_TOLERANCE,
                        case_item.name,
                    );
                    assert_close_tol(
                        current_output.cosine,
                        case_item.expected_cosine[sample_index],
                        SCALAR_TOLERANCE,
                        case_item.name,
                    );
                    for channel_index in 0..channel_count {
                        assert_close_tol(
                            current_output.heatmap.values[channel_index],
                            expected_row[channel_index],
                            case_heatmap_tolerance,
                            case_item.name,
                        );
                    }
                }
            }
        }
    }

    #[test]
    fn test_mnemonics_metadata_descriptor_entities_atomicity_and_reset() {
        let mnemonic_cases = vec![
            (
                default_params(),
                "fbs(8, 50, 10, 40, 10, 0.15)",
                "fbs-dc(8, 50, 10, 40, 10, 0.15)",
                "fbs-sine(8, 50, 10, 40, 10, 0.15)",
                "fbs-cosine(8, 50, 10, 40, 10, 0.15)",
            ),
            (
                FilterBankSpectrumParams {
                    bar_component: Some(BarComponent::Median),
                    ..Default::default()
                },
                "fbs(8, 50, 10, 40, 10, 0.15, hl/2)",
                "fbs-dc(8, 50, 10, 40, 10, 0.15, hl/2)",
                "fbs-sine(8, 50, 10, 40, 10, 0.15, hl/2)",
                "fbs-cosine(8, 50, 10, 40, 10, 0.15, hl/2)",
            ),
            (
                FilterBankSpectrumParams {
                    quote_component: Some(QuoteComponent::Bid),
                    ..Default::default()
                },
                "fbs(8, 50, 10, 40, 10, 0.15, b)",
                "fbs-dc(8, 50, 10, 40, 10, 0.15, b)",
                "fbs-sine(8, 50, 10, 40, 10, 0.15, b)",
                "fbs-cosine(8, 50, 10, 40, 10, 0.15, b)",
            ),
            (
                FilterBankSpectrumParams {
                    trade_component: Some(TradeComponent::Volume),
                    ..Default::default()
                },
                "fbs(8, 50, 10, 40, 10, 0.15, v)",
                "fbs-dc(8, 50, 10, 40, 10, 0.15, v)",
                "fbs-sine(8, 50, 10, 40, 10, 0.15, v)",
                "fbs-cosine(8, 50, 10, 40, 10, 0.15, v)",
            ),
            (
                FilterBankSpectrumParams {
                    bar_component: Some(BarComponent::Open),
                    quote_component: Some(QuoteComponent::Ask),
                    ..Default::default()
                },
                "fbs(8, 50, 10, 40, 10, 0.15, o, a)",
                "fbs-dc(8, 50, 10, 40, 10, 0.15, o, a)",
                "fbs-sine(8, 50, 10, 40, 10, 0.15, o, a)",
                "fbs-cosine(8, 50, 10, 40, 10, 0.15, o, a)",
            ),
            (
                FilterBankSpectrumParams {
                    quote_component: Some(QuoteComponent::Bid),
                    trade_component: Some(TradeComponent::Volume),
                    ..Default::default()
                },
                "fbs(8, 50, 10, 40, 10, 0.15, b, v)",
                "fbs-dc(8, 50, 10, 40, 10, 0.15, b, v)",
                "fbs-sine(8, 50, 10, 40, 10, 0.15, b, v)",
                "fbs-cosine(8, 50, 10, 40, 10, 0.15, b, v)",
            ),
            (
                FilterBankSpectrumParams {
                    min_period: 10,
                    max_period: 30,
                    centroid_min_period: 12,
                    highpass_period: 40.5,
                    median_length: 5,
                    bandwidth: 0.1,
                    bar_component: Some(BarComponent::Typical),
                    quote_component: Some(QuoteComponent::Ask),
                    trade_component: Some(TradeComponent::Volume),
                },
                "fbs(10, 30, 12, 40.5, 5, 0.1, hlc/3, a, v)",
                "fbs-dc(10, 30, 12, 40.5, 5, 0.1, hlc/3, a, v)",
                "fbs-sine(10, 30, 12, 40.5, 5, 0.1, hlc/3, a, v)",
                "fbs-cosine(10, 30, 12, 40.5, 5, 0.1, hlc/3, a, v)",
            ),
        ];

        for (case_params, expected_main, expected_dc, expected_sine, expected_cosine) in
            &mnemonic_cases
        {
            assert_eq!(&mnemonic(case_params), expected_main);
            assert_eq!(&dominant_cycle_mnemonic(case_params), expected_dc);
            assert_eq!(&sine_mnemonic(case_params), expected_sine);
            assert_eq!(&cosine_mnemonic(case_params), expected_cosine);

            let instance = FilterBankSpectrum::new(case_params).unwrap();
            let meta = instance.metadata();
            assert_eq!(meta.identifier, Identifier::FilterBankSpectrum);
            assert_eq!(&meta.mnemonic, expected_main);
            assert_eq!(meta.outputs.len(), 4);
            assert_eq!(meta.outputs[0].kind, FilterBankSpectrumOutput::Value as i32);
            assert_eq!(meta.outputs[0].shape, Shape::Heatmap);
            assert_eq!(&meta.outputs[0].mnemonic, expected_main);
            assert_eq!(
                meta.outputs[1].kind,
                FilterBankSpectrumOutput::DominantCycle as i32
            );
            assert_eq!(meta.outputs[1].shape, Shape::Scalar);
            assert_eq!(&meta.outputs[1].mnemonic, expected_dc);
            assert_eq!(meta.outputs[2].kind, FilterBankSpectrumOutput::Sine as i32);
            assert_eq!(meta.outputs[2].shape, Shape::Scalar);
            assert_eq!(&meta.outputs[2].mnemonic, expected_sine);
            assert_eq!(
                meta.outputs[3].kind,
                FilterBankSpectrumOutput::Cosine as i32
            );
            assert_eq!(meta.outputs[3].shape, Shape::Scalar);
            assert_eq!(&meta.outputs[3].mnemonic, expected_cosine);
        }

        let desc =
            descriptor_of(Identifier::FilterBankSpectrum).expect("descriptor registered");
        assert_eq!(desc.family, "John Ehlers");
        assert_eq!(desc.adaptivity, Adaptivity::Adaptive);
        assert_eq!(desc.input_requirement, InputRequirement::ScalarInput);
        assert_eq!(desc.volume_usage, VolumeUsage::NoVolume);
        assert_eq!(desc.outputs.len(), 4);
        assert_eq!(desc.outputs[0].role, Role::Spectrum);
        assert_eq!(desc.outputs[0].pane, Pane::Own);
        assert_eq!(desc.outputs[1].role, Role::CyclePeriod);
        assert_eq!(desc.outputs[1].pane, Pane::Own);
        assert_eq!(desc.outputs[2].role, Role::Oscillator);
        assert_eq!(desc.outputs[2].pane, Pane::Own);
        assert_eq!(desc.outputs[3].role, Role::Signal);
        assert_eq!(desc.outputs[3].pane, Pane::Own);

        assert_eq!(FilterBankSpectrumOutput::Value.as_str(), "value");
        assert_eq!(
            FilterBankSpectrumOutput::DominantCycle.as_str(),
            "dominantCycle"
        );
        assert_eq!(FilterBankSpectrumOutput::Sine.as_str(), "sine");
        assert_eq!(FilterBankSpectrumOutput::Cosine.as_str(), "cosine");
        assert!(FilterBankSpectrumOutput::Value.is_known());
        assert!(FilterBankSpectrumOutput::DominantCycle.is_known());
        assert!(FilterBankSpectrumOutput::Sine.is_known());
        assert!(FilterBankSpectrumOutput::Cosine.is_known());

        for bad_params in [
            FilterBankSpectrumParams {
                min_period: 7,
                ..Default::default()
            },
            FilterBankSpectrumParams {
                min_period: 20,
                max_period: 19,
                centroid_min_period: 20,
                ..Default::default()
            },
            FilterBankSpectrumParams {
                min_period: 10,
                max_period: 30,
                centroid_min_period: 9,
                ..Default::default()
            },
            FilterBankSpectrumParams {
                min_period: 10,
                max_period: 30,
                centroid_min_period: 31,
                ..Default::default()
            },
            FilterBankSpectrumParams {
                median_length: 0,
                ..Default::default()
            },
            FilterBankSpectrumParams {
                highpass_period: 4.0,
                ..Default::default()
            },
            FilterBankSpectrumParams {
                highpass_period: f64::NAN,
                ..Default::default()
            },
            FilterBankSpectrumParams {
                bandwidth: 0.0,
                ..Default::default()
            },
            FilterBankSpectrumParams {
                bandwidth: 0.51,
                ..Default::default()
            },
        ] {
            assert!(FilterBankSpectrum::new(&bad_params).is_err());
        }

        let prices = data::test_input();
        let highs = data::test_high();
        let lows = data::test_low();
        let opens = data::test_open();

        let mut atomic_ind = FilterBankSpectrum::new_default().unwrap();
        let mut control_ind = FilterBankSpectrum::new_default().unwrap();
        for sample_index in 0..80 {
            atomic_ind.update(prices[sample_index], sample_index as i64);
            control_ind.update(prices[sample_index], sample_index as i64);
        }
        let before_count = atomic_ind.samples_seen();
        let before_state = atomic_ind.state();
        let nan_output = atomic_ind.update(f64::NAN, 999);
        assert!(nan_output.heatmap.is_empty());
        assert_eq!(nan_output.heatmap.time, 999);
        for bad_sample in [f64::INFINITY, f64::NEG_INFINITY, 1e308] {
            assert!(atomic_ind.try_update(bad_sample, 999).is_err());
        }
        assert_eq!(atomic_ind.samples_seen(), before_count);
        assert_eq!(atomic_ind.state(), before_state);

        let out_80_a = atomic_ind.update(prices[80], 80);
        let out_80_b = control_ind.update(prices[80], 80);
        assert_same_output(&out_80_a, &out_80_b);

        let mut mutated_snapshot = atomic_ind.output();
        mutated_snapshot.heatmap.values[0] = -999.0;
        let out_81_a = atomic_ind.update(prices[81], 81);
        let out_81_b = control_ind.update(prices[81], 81);
        assert_same_output(&out_81_a, &out_81_b);

        atomic_ind.reset();
        let mut fresh_ind = FilterBankSpectrum::new_default().unwrap();
        for (sample_index, &price) in prices.iter().enumerate() {
            let out_reset = atomic_ind.update(price, sample_index as i64);
            let out_fresh = fresh_ind.update(price, sample_index as i64);
            assert_same_output(&out_reset, &out_fresh);
        }

        let mut scalar_ind = FilterBankSpectrum::new_default().unwrap();
        let mut bar_ind = FilterBankSpectrum::new_default().unwrap();
        let mut quote_ind = FilterBankSpectrum::new_default().unwrap();
        let mut trade_ind = FilterBankSpectrum::new_default().unwrap();
        let mut open_ind = FilterBankSpectrum::new(&FilterBankSpectrumParams {
            bar_component: Some(BarComponent::Open),
            ..Default::default()
        })
        .unwrap();
        let mut open_ref = FilterBankSpectrum::new_default().unwrap();

        for sample_index in 0..prices.len() {
            let timestamp = sample_index as i64;
            let close_price = prices[sample_index];
            let open_price = opens[sample_index];
            let bar = Bar {
                time: timestamp,
                open: open_price,
                high: highs[sample_index],
                low: lows[sample_index],
                close: close_price,
                volume: 1000.0,
            };
            let scalar = Scalar::new(timestamp, close_price);
            let quote = Quote {
                time: timestamp,
                bid_price: close_price,
                ask_price: close_price,
                bid_size: 10.0,
                ask_size: 10.0,
            };
            let trade = Trade {
                time: timestamp,
                price: close_price,
                volume: 10.0,
            };

            let out_scalar = scalar_ind.update_scalar(&scalar);
            let out_bar = bar_ind.update_bar(&bar);
            let out_quote = quote_ind.update_quote(&quote);
            let out_trade = trade_ind.update_trade(&trade);

            let want_wrapped = SpectrumOutput {
                heatmap: out_scalar[0].downcast_ref::<Heatmap>().unwrap().clone(),
                dominant_cycle: out_scalar[1].downcast_ref::<Scalar>().unwrap().value,
                sine: out_scalar[2].downcast_ref::<Scalar>().unwrap().value,
                cosine: out_scalar[3].downcast_ref::<Scalar>().unwrap().value,
            };
            for candidate in [&out_bar, &out_quote, &out_trade] {
                let got_wrapped = SpectrumOutput {
                    heatmap: candidate[0].downcast_ref::<Heatmap>().unwrap().clone(),
                    dominant_cycle: candidate[1].downcast_ref::<Scalar>().unwrap().value,
                    sine: candidate[2].downcast_ref::<Scalar>().unwrap().value,
                    cosine: candidate[3].downcast_ref::<Scalar>().unwrap().value,
                };
                assert_same_output(&got_wrapped, &want_wrapped);
            }

            let open_scalar = Scalar::new(timestamp, open_price);
            let out_open_bar = open_ind.update_bar(&bar);
            let out_open_ref = open_ref.update_scalar(&open_scalar);
            let got_open = SpectrumOutput {
                heatmap: out_open_bar[0].downcast_ref::<Heatmap>().unwrap().clone(),
                dominant_cycle: out_open_bar[1].downcast_ref::<Scalar>().unwrap().value,
                sine: out_open_bar[2].downcast_ref::<Scalar>().unwrap().value,
                cosine: out_open_bar[3].downcast_ref::<Scalar>().unwrap().value,
            };
            let want_open = SpectrumOutput {
                heatmap: out_open_ref[0].downcast_ref::<Heatmap>().unwrap().clone(),
                dominant_cycle: out_open_ref[1].downcast_ref::<Scalar>().unwrap().value,
                sine: out_open_ref[2].downcast_ref::<Scalar>().unwrap().value,
                cosine: out_open_ref[3].downcast_ref::<Scalar>().unwrap().value,
            };
            assert_same_output(&got_open, &want_open);
        }
    }
}
