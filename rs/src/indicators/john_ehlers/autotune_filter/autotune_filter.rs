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

const BANDPASS_WARMUP_BARS: usize = 3;
const HIGHPASS_WARMUP_BARS: usize = 4;
const MAX_DC_STEP: f64 = 2.0;
const MIN_WINDOW: i32 = 2;
const MAX_WINDOW: i32 = 100_000;

/// Enumerates the five scalar outputs of Ehlers' AutoTune Filter (`AUTF`) indicator.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum AutoTuneFilterOutput {
    /// Bandpass filter dynamically tuned bar-by-bar to the dominant cycle.
    Bandpass = 1,
    /// Two-bar rate of change of the bandpass filter (`BP - BP[2]`).
    Roc = 2,
    /// Rate-limited dominant cycle period (`2 * argmin_lag(corr)`).
    DominantCycle = 3,
    /// Minimum rolling Pearson autocorrelation across lags `1..=window`.
    MinCorr = 4,
    /// Two-pole highpass filtered input series (`Filt`).
    Filt = 5,
}

pub type OutputKind = AutoTuneFilterOutput;

impl AutoTuneFilterOutput {
    /// Returns the camelCase output name matching Go's JSON representation.
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Bandpass => "bandpass",
            Self::Roc => "roc",
            Self::DominantCycle => "dominantCycle",
            Self::MinCorr => "minCorr",
            Self::Filt => "filt",
        }
    }
}

impl std::fmt::Display for AutoTuneFilterOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

/// Parameters for Ehlers' AutoTune Filter (`AUTF`) indicator.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct AutoTuneFilterParams {
    /// Rolling autocorrelation window and highpass cutoff period (`[2, 100_000]`). Default is `20`.
    pub window: i32,
    /// Fractional bandpass width satisfying `0.0 < bandwidth < 0.5`. Default is `0.25`.
    pub bandwidth: f64,
    /// Bar component to extract (`None` defaults to `Close` and is omitted from the mnemonic).
    pub bar_component: Option<BarComponent>,
    /// Quote component to extract (`None` defaults to `Mid` and is omitted from the mnemonic).
    pub quote_component: Option<QuoteComponent>,
    /// Trade component to extract (`None` defaults to `Price` and is omitted from the mnemonic).
    pub trade_component: Option<TradeComponent>,
}

pub type Params = AutoTuneFilterParams;

impl Default for AutoTuneFilterParams {
    fn default() -> Self {
        Self {
            window: 20,
            bandwidth: 0.25,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Returns Ehlers' May 2026 TASC default parameters (`window = 20, bandwidth = 0.25`).
pub fn default_params() -> AutoTuneFilterParams {
    AutoTuneFilterParams::default()
}

/// Formats a float parameter cleanly for mnemonics without `-0`.
pub fn format_number(number: f64) -> String {
    let normalized = if number == 0.0 { 0.0 } else { number };
    format!("{normalized}")
}

fn format_mnemonic(prefix: &str, params: &AutoTuneFilterParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let comp_suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    let bandwidth_text = format_number(params.bandwidth);
    format!("{prefix}({}, {bandwidth_text}{comp_suffix})", params.window)
}

/// Builds the primary bandpass mnemonic for `AutoTuneFilter`.
pub fn mnemonic(params: &AutoTuneFilterParams) -> String {
    format_mnemonic("autf", params)
}

/// Builds the two-bar bandpass ROC mnemonic for `AutoTuneFilter`.
pub fn roc_mnemonic(params: &AutoTuneFilterParams) -> String {
    format_mnemonic("autf-roc", params)
}

/// Builds the dominant cycle mnemonic for `AutoTuneFilter`.
pub fn dominant_cycle_mnemonic(params: &AutoTuneFilterParams) -> String {
    format_mnemonic("autf-dc", params)
}

/// Builds the minimum correlation mnemonic for `AutoTuneFilter`.
pub fn min_corr_mnemonic(params: &AutoTuneFilterParams) -> String {
    format_mnemonic("autf-mincorr", params)
}

/// Builds the two-pole highpass filter mnemonic for `AutoTuneFilter`.
pub fn filt_mnemonic(params: &AutoTuneFilterParams) -> String {
    format_mnemonic("autf-filt", params)
}

/// Five scalar outputs returned by `AutoTuneFilter::update`.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct AutoTuneFilterResult {
    pub bandpass: f64,
    pub roc: f64,
    pub dominant_cycle: f64,
    pub min_corr: f64,
    pub filt: f64,
}

/// Immutable snapshot of committed internal `AutoTuneFilter` state.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct AutoTuneFilterState {
    pub accepted_samples: usize,
    pub bandpass: f64,
    pub roc: f64,
    pub dominant_cycle: f64,
    pub min_corr: f64,
    pub filt: f64,
}

/// Validated numeric parameters for `AutoTuneFilter`.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ResolvedAutoTuneFilterParams {
    pub window: usize,
    pub bandwidth: f64,
}

fn unavailable_output() -> AutoTuneFilterResult {
    AutoTuneFilterResult {
        bandpass: f64::NAN,
        roc: f64::NAN,
        dominant_cycle: f64::NAN,
        min_corr: f64::NAN,
        filt: f64::NAN,
    }
}

/// Ehlers' May 2026 AutoTune Filter (`AUTF`) streaming indicator.
pub struct AutoTuneFilter {
    resolved: ResolvedAutoTuneFilterParams,
    hp_a0: f64,
    hp_c1: f64,
    hp_c2: f64,
    ring_size: usize,
    prime_count: usize,
    filt_ring: Vec<f64>,
    correlations: Vec<f64>,
    filt_head: usize,
    sample_count: usize,
    price_lag_one: f64,
    price_lag_two: f64,
    filt_lag_one: f64,
    filt_lag_two: f64,
    bp_lag_one: f64,
    bp_lag_two: f64,
    dc_previous: f64,
    last_output: AutoTuneFilterResult,
    bar_func: fn(&Bar) -> f64,
    quote_func: fn(&Quote) -> f64,
    trade_func: fn(&Trade) -> f64,
    metadata: Metadata,
}

impl AutoTuneFilter {
    /// Creates an instance from validated parameters, returning an error message if invalid.
    pub fn new(params: &AutoTuneFilterParams) -> Result<Self, String> {
        if params.window < MIN_WINDOW || params.window > MAX_WINDOW {
            return Err(format!(
                "window must be an integer in [{MIN_WINDOW}, {MAX_WINDOW}]"
            ));
        }
        if !params.bandwidth.is_finite()
            || !(params.bandwidth > 0.0 && params.bandwidth < 0.5)
            || !((params.bandwidth * PI).cos() > 0.0)
        {
            return Err("bandwidth must be finite with 0 < bandwidth < 0.5".to_string());
        }

        let window_usize = params.window as usize;
        let window_float = window_usize as f64;
        let pole_q = ((-1.414 * PI) / window_float).exp();
        let hp_c1 = 2.0 * pole_q * ((1.414 * PI) / window_float).cos();
        let hp_c2 = pole_q * pole_q;
        let hp_a0 = (1.0 + hp_c1 + hp_c2) / 4.0;
        if !hp_a0.is_finite() || !hp_c1.is_finite() || !hp_c2.is_finite() {
            return Err("parameters must produce finite highpass coefficients".to_string());
        }

        let ring_size = 2 * window_usize;
        let prime_count = ring_size.max(5);

        let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);

        let primary_mnemonic = mnemonic(params);
        let primary_description = format!("AutoTune filter {primary_mnemonic}");
        let roc_mnemonic_text = roc_mnemonic(params);
        let roc_description = format!("AutoTune filter ROC {roc_mnemonic_text}");
        let dc_mnemonic_text = dominant_cycle_mnemonic(params);
        let dc_description = format!("AutoTune filter dominant cycle {dc_mnemonic_text}");
        let min_corr_mnemonic_text = min_corr_mnemonic(params);
        let min_corr_description =
            format!("AutoTune filter minimum correlation {min_corr_mnemonic_text}");
        let filt_mnemonic_text = filt_mnemonic(params);
        let filt_description = format!("AutoTune filter highpass {filt_mnemonic_text}");

        let metadata = build_metadata(
            Identifier::AutoTuneFilter,
            &primary_mnemonic,
            &primary_description,
            &[
                OutputText {
                    mnemonic: primary_mnemonic.clone(),
                    description: primary_description.clone(),
                },
                OutputText {
                    mnemonic: roc_mnemonic_text,
                    description: roc_description,
                },
                OutputText {
                    mnemonic: dc_mnemonic_text,
                    description: dc_description,
                },
                OutputText {
                    mnemonic: min_corr_mnemonic_text,
                    description: min_corr_description,
                },
                OutputText {
                    mnemonic: filt_mnemonic_text,
                    description: filt_description,
                },
            ],
        );

        Ok(Self {
            resolved: ResolvedAutoTuneFilterParams {
                window: window_usize,
                bandwidth: params.bandwidth,
            },
            hp_a0,
            hp_c1,
            hp_c2,
            ring_size,
            prime_count,
            filt_ring: vec![0.0; ring_size],
            correlations: vec![0.0; window_usize + 1],
            filt_head: 0,
            sample_count: 0,
            price_lag_one: 0.0,
            price_lag_two: 0.0,
            filt_lag_one: 0.0,
            filt_lag_two: 0.0,
            bp_lag_one: 0.0,
            bp_lag_two: 0.0,
            dc_previous: 0.0,
            last_output: unavailable_output(),
            bar_func: bar_component_value(bar_comp),
            quote_func: quote_component_value(quote_comp),
            trade_func: trade_component_value(trade_comp),
            metadata,
        })
    }

    /// Creates an instance with May 2026 TASC default parameters.
    pub fn new_default() -> Result<Self, String> {
        Self::new(&default_params())
    }

    /// Creates an instance from `params`, panicking if validation fails.
    pub fn create(params: AutoTuneFilterParams) -> Self {
        Self::new(&params)
            .unwrap_or_else(|err| panic!("AutoTuneFilter::create failed: {err}"))
    }

    /// Clears price/filter lags, autocorrelation ring history, and priming state.
    pub fn reset(&mut self) {
        self.filt_ring.fill(0.0);
        self.correlations.fill(0.0);
        self.filt_head = 0;
        self.sample_count = 0;
        self.price_lag_one = 0.0;
        self.price_lag_two = 0.0;
        self.filt_lag_one = 0.0;
        self.filt_lag_two = 0.0;
        self.bp_lag_one = 0.0;
        self.bp_lag_two = 0.0;
        self.dc_previous = 0.0;
        self.last_output = unavailable_output();
    }

    pub fn parameters(&self) -> ResolvedAutoTuneFilterParams {
        self.resolved
    }

    pub fn window(&self) -> usize {
        self.resolved.window
    }

    pub fn bandwidth(&self) -> f64 {
        self.resolved.bandwidth
    }

    pub fn warmup_bars(&self) -> usize {
        self.prime_count - 1
    }

    pub fn samples_seen(&self) -> usize {
        self.sample_count
    }

    pub fn bandpass(&self) -> f64 {
        self.last_output.bandpass
    }

    pub fn roc(&self) -> f64 {
        self.last_output.roc
    }

    pub fn dominant_cycle(&self) -> f64 {
        self.last_output.dominant_cycle
    }

    pub fn min_corr(&self) -> f64 {
        self.last_output.min_corr
    }

    pub fn filt(&self) -> f64 {
        self.last_output.filt
    }

    pub fn output(&self) -> AutoTuneFilterResult {
        self.last_output
    }

    pub fn state(&self) -> AutoTuneFilterState {
        AutoTuneFilterState {
            accepted_samples: self.sample_count,
            bandpass: self.last_output.bandpass,
            roc: self.last_output.roc,
            dominant_cycle: self.last_output.dominant_cycle,
            min_corr: self.last_output.min_corr,
            filt: self.last_output.filt,
        }
    }

    /// Consumes one scalar sample and returns the five outputs or an error on invalid/overflowing arithmetic.
    pub fn try_update(&mut self, sample: f64) -> Result<AutoTuneFilterResult, String> {
        if sample.is_infinite() {
            return Err("sample must be finite or NaN".to_string());
        }
        if sample.is_nan() {
            return Ok(unavailable_output());
        }

        let bar_index = self.sample_count;
        let mut filt_internal = 0.0;
        let mut filt_out = f64::NAN;
        if bar_index >= HIGHPASS_WARMUP_BARS {
            filt_internal = self.hp_a0 * (sample - 2.0 * self.price_lag_one + self.price_lag_two)
                + self.hp_c1 * self.filt_lag_one
                - self.hp_c2 * self.filt_lag_two;
            if !filt_internal.is_finite() {
                return Err("highpass arithmetic must remain finite".to_string());
            }
            filt_out = filt_internal;
        }

        let mut min_corr_out = f64::NAN;
        let mut dc_out = f64::NAN;
        let mut dc_next = self.dc_previous;

        let window_size = self.resolved.window;
        let ring_size = self.ring_size;
        let filt_head = self.filt_head;

        if bar_index >= 2 * window_size - 1 {
            let window_float = window_size as f64;
            for lag in 1..=window_size {
                let mut sum_x = 0.0;
                let mut sum_y = 0.0;
                let mut sum_xx = 0.0;
                let mut sum_xy = 0.0;
                let mut sum_yy = 0.0;
                for sample_offset in 0..window_size {
                    let current_filt = if sample_offset == 0 {
                        filt_internal
                    } else {
                        self.filt_ring[(filt_head + ring_size - sample_offset) % ring_size]
                    };
                    let lagged_offset = lag + sample_offset;
                    let lagged_filt =
                        self.filt_ring[(filt_head + ring_size - lagged_offset) % ring_size];
                    sum_x += current_filt;
                    sum_y += lagged_filt;
                    sum_xx += current_filt * current_filt;
                    sum_xy += current_filt * lagged_filt;
                    sum_yy += lagged_filt * lagged_filt;
                }
                let denom_x = window_float * sum_xx - sum_x * sum_x;
                let denom_y = window_float * sum_yy - sum_y * sum_y;
                if denom_x > 0.0 && denom_y > 0.0 {
                    let correlation =
                        (window_float * sum_xy - sum_x * sum_y) / (denom_x * denom_y).sqrt();
                    if !correlation.is_finite() {
                        return Err("autocorrelation arithmetic must remain finite".to_string());
                    }
                    self.correlations[lag] = correlation;
                } else {
                    self.correlations[lag] = 0.0;
                }
            }

            let mut min_corr_value = 1.0;
            let mut dc_raw = self.dc_previous;
            for lag in 1..=window_size {
                if self.correlations[lag] < min_corr_value {
                    min_corr_value = self.correlations[lag];
                    dc_raw = 2.0 * (lag as f64);
                }
            }

            let previous_dc = self.dc_previous;
            if dc_raw > previous_dc + MAX_DC_STEP {
                dc_raw = previous_dc + MAX_DC_STEP;
            }
            if dc_raw < previous_dc - MAX_DC_STEP {
                dc_raw = previous_dc - MAX_DC_STEP;
            }
            dc_next = dc_raw;
            dc_out = dc_raw;
            min_corr_out = min_corr_value;
        }

        let mut bp_out = f64::NAN;
        if bar_index >= BANDPASS_WARMUP_BARS && !dc_out.is_nan() {
            if dc_out <= 0.0 {
                bp_out = 0.0;
            } else {
                let bp_l1 = (2.0 * PI / dc_out).cos();
                let bp_g1 = (self.resolved.bandwidth * 2.0 * PI / dc_out).cos();
                if bp_g1 > 0.0 {
                    let radicand = (1.0 / (bp_g1 * bp_g1) - 1.0).max(0.0);
                    let bp_s1 = 1.0 / bp_g1 - radicand.sqrt();
                    let bp_a0 = 0.5 * (1.0 - bp_s1);
                    let bp_a1 = bp_l1 * (1.0 + bp_s1);
                    let bp_a2 = -bp_s1;
                    let filtered = bp_a0 * (sample - self.price_lag_two)
                        + bp_a1 * self.bp_lag_one
                        + bp_a2 * self.bp_lag_two;
                    if !filtered.is_finite() {
                        return Err("bandpass arithmetic must remain finite".to_string());
                    }
                    bp_out = filtered;
                }
            }
        }

        let bp_internal = if bp_out.is_nan() { 0.0 } else { bp_out };
        let roc_out = if bar_index >= 2 && !bp_out.is_nan() {
            let delta = bp_internal - self.bp_lag_two;
            if !delta.is_finite() {
                return Err("roc arithmetic must remain finite".to_string());
            }
            delta
        } else {
            f64::NAN
        };

        self.filt_ring[filt_head] = filt_internal;
        self.filt_head = (filt_head + 1) % ring_size;
        self.price_lag_two = self.price_lag_one;
        self.price_lag_one = sample;
        self.filt_lag_two = self.filt_lag_one;
        self.filt_lag_one = filt_internal;
        self.bp_lag_two = self.bp_lag_one;
        self.bp_lag_one = bp_internal;
        self.dc_previous = dc_next;
        self.sample_count = bar_index + 1;

        self.last_output = AutoTuneFilterResult {
            bandpass: bp_out,
            roc: roc_out,
            dominant_cycle: dc_out,
            min_corr: min_corr_out,
            filt: filt_out,
        };
        Ok(self.last_output)
    }

    /// Consumes one scalar sample and returns the five outputs, panicking on `±Inf` or numerical overflow.
    pub fn update(&mut self, sample: f64) -> AutoTuneFilterResult {
        self.try_update(sample)
            .unwrap_or_else(|err| panic!("AutoTuneFilter::update failed: {err}"))
    }

    fn wrap_entity(time: i64, computed: AutoTuneFilterResult) -> Output {
        vec![
            Box::new(Scalar {
                time,
                value: computed.bandpass,
            }),
            Box::new(Scalar {
                time,
                value: computed.roc,
            }),
            Box::new(Scalar {
                time,
                value: computed.dominant_cycle,
            }),
            Box::new(Scalar {
                time,
                value: computed.min_corr,
            }),
            Box::new(Scalar {
                time,
                value: computed.filt,
            }),
        ]
    }
}

impl Indicator for AutoTuneFilter {
    fn is_primed(&self) -> bool {
        self.sample_count >= self.prime_count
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
    use crate::indicators::john_ehlers::autotune_filter::testdata::testdata as fixtures;

    const FIXTURE_TOLERANCE: f64 = 1e-13;

    fn assert_close_or_nan(actual: f64, expected: f64, bar_index: usize, label: &str) {
        if expected.is_nan() {
            assert!(
                actual.is_nan(),
                "bar {bar_index} ({label}): expected NaN, got {actual}"
            );
        } else {
            assert!(
                !actual.is_nan(),
                "bar {bar_index} ({label}): expected {expected}, got NaN"
            );
            let difference = (actual - expected).abs();
            assert!(
                difference <= FIXTURE_TOLERANCE,
                "bar {bar_index} ({label}): expected {expected}, got {actual} (diff={difference})"
            );
        }
    }

    fn verify_grid_case(
        window: i32,
        bandwidth: f64,
        expected_filt: &[f64],
        expected_mincorr: &[f64],
        expected_dc: &[f64],
        expected_bp: &[f64],
        expected_roc: &[f64],
    ) {
        let input_close = fixtures::test_input();
        assert_eq!(input_close.len(), 252);
        let mut indicator = AutoTuneFilter::new(&AutoTuneFilterParams {
            window,
            bandwidth,
            ..Default::default()
        })
        .unwrap();

        let expected_warmup = (2 * (window as usize)).max(5) - 1;
        assert_eq!(indicator.warmup_bars(), expected_warmup);

        for (bar_index, &close_price) in input_close.iter().enumerate() {
            let computed = indicator.update(close_price);
            assert_eq!(indicator.is_primed(), bar_index >= expected_warmup);
            assert_close_or_nan(computed.bandpass, expected_bp[bar_index], bar_index, "bp");
            assert_close_or_nan(computed.roc, expected_roc[bar_index], bar_index, "roc");
            assert_close_or_nan(
                computed.dominant_cycle,
                expected_dc[bar_index],
                bar_index,
                "dc",
            );
            assert_close_or_nan(
                computed.min_corr,
                expected_mincorr[bar_index],
                bar_index,
                "mincorr",
            );
            assert_close_or_nan(computed.filt, expected_filt[bar_index], bar_index, "filt");
        }
    }

    #[test]
    fn test_autotune_filter_reference_grid() {
        verify_grid_case(
            10,
            0.20,
            &fixtures::expected_w10_b0_20_filt(),
            &fixtures::expected_w10_b0_20_mincorr(),
            &fixtures::expected_w10_b0_20_dc(),
            &fixtures::expected_w10_b0_20_bp(),
            &fixtures::expected_w10_b0_20_roc(),
        );
        verify_grid_case(
            10,
            0.22,
            &fixtures::expected_w10_b0_22_filt(),
            &fixtures::expected_w10_b0_22_mincorr(),
            &fixtures::expected_w10_b0_22_dc(),
            &fixtures::expected_w10_b0_22_bp(),
            &fixtures::expected_w10_b0_22_roc(),
        );
        verify_grid_case(
            10,
            0.25,
            &fixtures::expected_w10_b0_25_filt(),
            &fixtures::expected_w10_b0_25_mincorr(),
            &fixtures::expected_w10_b0_25_dc(),
            &fixtures::expected_w10_b0_25_bp(),
            &fixtures::expected_w10_b0_25_roc(),
        );
        verify_grid_case(
            19,
            0.20,
            &fixtures::expected_w19_b0_20_filt(),
            &fixtures::expected_w19_b0_20_mincorr(),
            &fixtures::expected_w19_b0_20_dc(),
            &fixtures::expected_w19_b0_20_bp(),
            &fixtures::expected_w19_b0_20_roc(),
        );
        verify_grid_case(
            19,
            0.22,
            &fixtures::expected_w19_b0_22_filt(),
            &fixtures::expected_w19_b0_22_mincorr(),
            &fixtures::expected_w19_b0_22_dc(),
            &fixtures::expected_w19_b0_22_bp(),
            &fixtures::expected_w19_b0_22_roc(),
        );
        verify_grid_case(
            19,
            0.25,
            &fixtures::expected_w19_b0_25_filt(),
            &fixtures::expected_w19_b0_25_mincorr(),
            &fixtures::expected_w19_b0_25_dc(),
            &fixtures::expected_w19_b0_25_bp(),
            &fixtures::expected_w19_b0_25_roc(),
        );
        verify_grid_case(
            20,
            0.20,
            &fixtures::expected_w20_b0_20_filt(),
            &fixtures::expected_w20_b0_20_mincorr(),
            &fixtures::expected_w20_b0_20_dc(),
            &fixtures::expected_w20_b0_20_bp(),
            &fixtures::expected_w20_b0_20_roc(),
        );
        verify_grid_case(
            20,
            0.22,
            &fixtures::expected_w20_b0_22_filt(),
            &fixtures::expected_w20_b0_22_mincorr(),
            &fixtures::expected_w20_b0_22_dc(),
            &fixtures::expected_w20_b0_22_bp(),
            &fixtures::expected_w20_b0_22_roc(),
        );
        verify_grid_case(
            20,
            0.25,
            &fixtures::expected_w20_b0_25_filt(),
            &fixtures::expected_w20_b0_25_mincorr(),
            &fixtures::expected_w20_b0_25_dc(),
            &fixtures::expected_w20_b0_25_bp(),
            &fixtures::expected_w20_b0_25_roc(),
        );
        verify_grid_case(
            26,
            0.20,
            &fixtures::expected_w26_b0_20_filt(),
            &fixtures::expected_w26_b0_20_mincorr(),
            &fixtures::expected_w26_b0_20_dc(),
            &fixtures::expected_w26_b0_20_bp(),
            &fixtures::expected_w26_b0_20_roc(),
        );
        verify_grid_case(
            26,
            0.22,
            &fixtures::expected_w26_b0_22_filt(),
            &fixtures::expected_w26_b0_22_mincorr(),
            &fixtures::expected_w26_b0_22_dc(),
            &fixtures::expected_w26_b0_22_bp(),
            &fixtures::expected_w26_b0_22_roc(),
        );
        verify_grid_case(
            26,
            0.25,
            &fixtures::expected_w26_b0_25_filt(),
            &fixtures::expected_w26_b0_25_mincorr(),
            &fixtures::expected_w26_b0_25_dc(),
            &fixtures::expected_w26_b0_25_bp(),
            &fixtures::expected_w26_b0_25_roc(),
        );
    }

    #[test]
    fn test_autotune_filter_mnemonics_metadata_and_descriptor() {
        assert_eq!(AutoTuneFilterOutput::Bandpass as u8, 1);
        assert_eq!(AutoTuneFilterOutput::Roc as u8, 2);
        assert_eq!(AutoTuneFilterOutput::DominantCycle as u8, 3);
        assert_eq!(AutoTuneFilterOutput::MinCorr as u8, 4);
        assert_eq!(AutoTuneFilterOutput::Filt as u8, 5);
        assert_eq!(AutoTuneFilterOutput::Bandpass.as_str(), "bandpass");
        assert_eq!(AutoTuneFilterOutput::Roc.as_str(), "roc");
        assert_eq!(
            AutoTuneFilterOutput::DominantCycle.as_str(),
            "dominantCycle"
        );
        assert_eq!(AutoTuneFilterOutput::MinCorr.as_str(), "minCorr");
        assert_eq!(AutoTuneFilterOutput::Filt.as_str(), "filt");
        assert_eq!(format!("{}", AutoTuneFilterOutput::DominantCycle), "dominantCycle");
        assert_eq!(format_number(-0.0), "0");

        let defaults = default_params();
        assert_eq!(mnemonic(&defaults), "autf(20, 0.25)");
        assert_eq!(roc_mnemonic(&defaults), "autf-roc(20, 0.25)");
        assert_eq!(dominant_cycle_mnemonic(&defaults), "autf-dc(20, 0.25)");
        assert_eq!(min_corr_mnemonic(&defaults), "autf-mincorr(20, 0.25)");
        assert_eq!(filt_mnemonic(&defaults), "autf-filt(20, 0.25)");

        assert_eq!(
            mnemonic(&AutoTuneFilterParams {
                window: 19,
                bandwidth: 0.2,
                bar_component: Some(BarComponent::Median),
                ..Default::default()
            }),
            "autf(19, 0.2, hl/2)"
        );
        assert_eq!(
            mnemonic(&AutoTuneFilterParams {
                window: 19,
                bandwidth: 0.2,
                quote_component: Some(QuoteComponent::Bid),
                ..Default::default()
            }),
            "autf(19, 0.2, b)"
        );
        assert_eq!(
            mnemonic(&AutoTuneFilterParams {
                window: 19,
                bandwidth: 0.2,
                trade_component: Some(TradeComponent::Volume),
                ..Default::default()
            }),
            "autf(19, 0.2, v)"
        );
        assert_eq!(
            mnemonic(&AutoTuneFilterParams {
                window: 19,
                bandwidth: 0.2,
                bar_component: Some(BarComponent::Typical),
                quote_component: Some(QuoteComponent::Ask),
                trade_component: Some(TradeComponent::Volume),
            }),
            "autf(19, 0.2, hlc/3, a, v)"
        );

        let indicator = AutoTuneFilter::new_default().unwrap();
        let meta = indicator.metadata();
        assert_eq!(meta.identifier, Identifier::AutoTuneFilter);
        assert_eq!(meta.mnemonic, "autf(20, 0.25)");
        assert_eq!(meta.description, "AutoTune filter autf(20, 0.25)");
        assert_eq!(meta.outputs.len(), 5);
        assert_eq!(meta.outputs[0].kind, AutoTuneFilterOutput::Bandpass as i32);
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);
        assert_eq!(meta.outputs[0].mnemonic, "autf(20, 0.25)");
        assert_eq!(meta.outputs[1].kind, AutoTuneFilterOutput::Roc as i32);
        assert_eq!(meta.outputs[1].mnemonic, "autf-roc(20, 0.25)");
        assert_eq!(
            meta.outputs[2].kind,
            AutoTuneFilterOutput::DominantCycle as i32
        );
        assert_eq!(meta.outputs[2].mnemonic, "autf-dc(20, 0.25)");
        assert_eq!(meta.outputs[3].kind, AutoTuneFilterOutput::MinCorr as i32);
        assert_eq!(meta.outputs[3].mnemonic, "autf-mincorr(20, 0.25)");
        assert_eq!(meta.outputs[4].kind, AutoTuneFilterOutput::Filt as i32);
        assert_eq!(meta.outputs[4].mnemonic, "autf-filt(20, 0.25)");

        let descriptor = descriptor_of(Identifier::AutoTuneFilter).unwrap();
        assert_eq!(descriptor.family, "John Ehlers");
        assert_eq!(descriptor.adaptivity, Adaptivity::Adaptive);
        assert_eq!(descriptor.input_requirement, InputRequirement::ScalarInput);
        assert_eq!(descriptor.volume_usage, VolumeUsage::NoVolume);
        assert_eq!(descriptor.outputs.len(), 5);
        assert_eq!(descriptor.outputs[0].role, Role::Oscillator);
        assert_eq!(descriptor.outputs[1].role, Role::Signal);
        assert_eq!(descriptor.outputs[2].role, Role::CyclePeriod);
        assert_eq!(descriptor.outputs[3].role, Role::Correlation);
        assert_eq!(descriptor.outputs[4].role, Role::Oscillator);
        for output_descriptor in descriptor.outputs {
            assert_eq!(output_descriptor.pane, Pane::Own);
            assert_eq!(output_descriptor.shape, Shape::Scalar);
        }
    }

    #[test]
    fn test_autotune_filter_validation_state_and_entities() {
        for bad in [
            AutoTuneFilterParams {
                window: 1,
                ..Default::default()
            },
            AutoTuneFilterParams {
                window: 0,
                ..Default::default()
            },
            AutoTuneFilterParams {
                window: -10,
                ..Default::default()
            },
            AutoTuneFilterParams {
                window: MAX_WINDOW + 1,
                ..Default::default()
            },
            AutoTuneFilterParams {
                bandwidth: 0.0,
                ..Default::default()
            },
            AutoTuneFilterParams {
                bandwidth: -0.25,
                ..Default::default()
            },
            AutoTuneFilterParams {
                bandwidth: 0.5,
                ..Default::default()
            },
            AutoTuneFilterParams {
                bandwidth: 1.0,
                ..Default::default()
            },
            AutoTuneFilterParams {
                bandwidth: f64::NAN,
                ..Default::default()
            },
            AutoTuneFilterParams {
                bandwidth: f64::INFINITY,
                ..Default::default()
            },
        ] {
            assert!(AutoTuneFilter::new(&bad).is_err());
        }

        let input_close = fixtures::test_input();
        let mut small_window = AutoTuneFilter::new(&AutoTuneFilterParams {
            window: 2,
            bandwidth: 0.25,
            ..Default::default()
        })
        .unwrap();
        assert_eq!(small_window.window(), 2);
        assert_eq!(small_window.bandwidth(), 0.25);
        assert_eq!(small_window.warmup_bars(), 4);
        for bar_index in 0..4 {
            let computed = small_window.update(input_close[bar_index]);
            assert!(!small_window.is_primed());
            assert!(computed.filt.is_nan());
        }
        let fifth = small_window.update(input_close[4]);
        assert!(small_window.is_primed());
        assert!(!fifth.filt.is_nan());
        assert!(!fifth.bandpass.is_nan());

        let mut reference = AutoTuneFilter::new_default().unwrap();
        let mut candidate = AutoTuneFilter::new_default().unwrap();
        for &price in &input_close[..45] {
            reference.update(price);
            candidate.update(price);
        }

        let before_state = candidate.state();
        let missing = candidate.update(f64::NAN);
        assert!(missing.bandpass.is_nan());
        assert!(missing.roc.is_nan());
        assert!(missing.dominant_cycle.is_nan());
        assert!(missing.min_corr.is_nan());
        assert!(missing.filt.is_nan());
        assert_eq!(candidate.state(), before_state);

        for invalid in [f64::INFINITY, f64::NEG_INFINITY] {
            assert!(candidate.try_update(invalid).is_err());
            assert_eq!(candidate.state(), before_state);
        }

        for &price in &input_close[45..] {
            assert_eq!(candidate.update(price), reference.update(price));
        }

        let mut overflow = AutoTuneFilter::new_default().unwrap();
        overflow.update(1e308);
        overflow.update(1e308);
        overflow.update(1e308);
        overflow.update(-1e308);
        assert!(overflow.try_update(1e308).is_err());
        assert_eq!(overflow.samples_seen(), 4);
        assert!(!overflow.is_primed());

        let expected_default_bp = fixtures::expected_w20_b0_25_bp();
        let expected_default_filt = fixtures::expected_w20_b0_25_filt();
        candidate.reset();
        assert!(!candidate.is_primed());
        assert_eq!(candidate.samples_seen(), 0);
        for (bar_index, &close_price) in input_close.iter().enumerate() {
            let replayed = candidate.update(close_price);
            assert_close_or_nan(
                replayed.bandpass,
                expected_default_bp[bar_index],
                bar_index,
                "reset.bp",
            );
            assert_close_or_nan(
                replayed.filt,
                expected_default_filt[bar_index],
                bar_index,
                "reset.filt",
            );
        }

        let mut bar_indicator = AutoTuneFilter::create(AutoTuneFilterParams {
            window: 10,
            bandwidth: 0.25,
            bar_component: Some(BarComponent::Median),
            ..Default::default()
        });
        let mut direct_indicator = AutoTuneFilter::new(&AutoTuneFilterParams {
            window: 10,
            bandwidth: 0.25,
            ..Default::default()
        })
        .unwrap();

        for bar_index in 0..25 {
            let close_value = input_close[bar_index];
            let bar_sample = Bar {
                time: bar_index as i64,
                open: close_value,
                high: close_value + 2.0,
                low: close_value - 1.0,
                close: close_value,
                volume: 1000.0,
            };
            let bar_outputs = bar_indicator.update_bar(&bar_sample);
            let direct_outputs = direct_indicator.update(bar_sample.median());
            assert_eq!(bar_outputs.len(), 5);
            let scalar_bp = bar_outputs[0].downcast_ref::<Scalar>().unwrap();
            let scalar_roc = bar_outputs[1].downcast_ref::<Scalar>().unwrap();
            let scalar_dc = bar_outputs[2].downcast_ref::<Scalar>().unwrap();
            let scalar_mincorr = bar_outputs[3].downcast_ref::<Scalar>().unwrap();
            let scalar_filt = bar_outputs[4].downcast_ref::<Scalar>().unwrap();
            assert_close_or_nan(scalar_bp.value, direct_outputs.bandpass, bar_index, "bar.bp");
            assert_close_or_nan(scalar_roc.value, direct_outputs.roc, bar_index, "bar.roc");
            assert_close_or_nan(
                scalar_dc.value,
                direct_outputs.dominant_cycle,
                bar_index,
                "bar.dc",
            );
            assert_close_or_nan(
                scalar_mincorr.value,
                direct_outputs.min_corr,
                bar_index,
                "bar.mincorr",
            );
            assert_close_or_nan(
                scalar_filt.value,
                direct_outputs.filt,
                bar_index,
                "bar.filt",
            );
        }

        let mut entity_indicator = AutoTuneFilter::new(&AutoTuneFilterParams {
            window: 10,
            bandwidth: 0.25,
            ..Default::default()
        })
        .unwrap();
        let expected_w10_bp = fixtures::expected_w10_b0_25_bp();
        for bar_index in 0..19 {
            let close_value = input_close[bar_index];
            let bar_sample = Bar {
                time: bar_index as i64,
                open: close_value,
                high: close_value + 1.0,
                low: close_value - 1.0,
                close: close_value,
                volume: 100.0,
            };
            assert_eq!(entity_indicator.update_bar(&bar_sample).len(), 5);
        }
        let scalar_outputs = entity_indicator.update_scalar(&Scalar {
            time: 19,
            value: input_close[19],
        });
        assert_eq!(scalar_outputs.len(), 5);
        assert_close_or_nan(
            scalar_outputs[0].downcast_ref::<Scalar>().unwrap().value,
            expected_w10_bp[19],
            19,
            "scalar.bp",
        );

        let quote_outputs = entity_indicator.update_quote(&Quote {
            time: 20,
            bid_price: input_close[20] - 0.5,
            ask_price: input_close[20] + 0.5,
            bid_size: 10.0,
            ask_size: 10.0,
        });
        assert_eq!(quote_outputs.len(), 5);
        assert_close_or_nan(
            quote_outputs[0].downcast_ref::<Scalar>().unwrap().value,
            expected_w10_bp[20],
            20,
            "quote.bp",
        );

        let trade_outputs = entity_indicator.update_trade(&Trade {
            time: 21,
            price: input_close[21],
            volume: 5.0,
        });
        assert_eq!(trade_outputs.len(), 5);
        assert_close_or_nan(
            trade_outputs[0].downcast_ref::<Scalar>().unwrap().value,
            expected_w10_bp[21],
            21,
            "trade.bp",
        );
    }
}
