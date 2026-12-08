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

pub const DEFAULT_PERIOD: i32 = 20;
pub const DEFAULT_BANDWIDTH: f64 = 0.1;
pub const DEFAULT_LENGTH: i32 = 10;

const MIN_PERIOD: i32 = 3;
const MIN_LENGTH: i32 = 1;
const MAX_LENGTH: i32 = 97;
const MAX_STORED_PRICES: usize = 99;
const MAX_TRUNC_WORKSPACE: usize = 100;
const BANDPASS_WARMUP_BARS: usize = 3;
const DEG_TO_RAD: f64 = PI / 180.0;

/// Enumerates the two scalar outputs of Ehlers' Truncated Bandpass Filter (`TBPF`) indicator.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum TruncatedBandpassFilterOutput {
    /// Primary finite-memory truncated bandpass filter output (`BPT`).
    TruncatedBandpass = 1,
    /// Companion standard two-pole recursive bandpass filter output (`BP`).
    Bandpass = 2,
}

impl TruncatedBandpassFilterOutput {
    /// Returns the camelCase output name matching Go's JSON representation.
    pub fn as_str(self) -> &'static str {
        match self {
            Self::TruncatedBandpass => "truncatedBandpass",
            Self::Bandpass => "bandpass",
        }
    }
}

impl std::fmt::Display for TruncatedBandpassFilterOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

/// Parameters for Ehlers' Truncated Bandpass Filter (`TBPF`) indicator.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct TruncatedBandpassFilterParams {
    /// Bandpass center cycle period in bars (`>= 3`). Default is `20`.
    pub period: i32,
    /// Fractional passband width satisfying `0.0 < bandwidth < period / 4.0`. Default is `0.1`.
    pub bandwidth: f64,
    /// Number of historical recurrence steps in the truncated replay (`1..=97`). Default is `10`.
    pub length: i32,
    /// Bar component to extract (`None` defaults to `Close` and is omitted from the mnemonic).
    pub bar_component: Option<BarComponent>,
    /// Quote component to extract (`None` defaults to `Mid` and is omitted from the mnemonic).
    pub quote_component: Option<QuoteComponent>,
    /// Trade component to extract (`None` defaults to `Price` and is omitted from the mnemonic).
    pub trade_component: Option<TradeComponent>,
}

pub type Params = TruncatedBandpassFilterParams;

impl Default for TruncatedBandpassFilterParams {
    fn default() -> Self {
        Self {
            period: DEFAULT_PERIOD,
            bandwidth: DEFAULT_BANDWIDTH,
            length: DEFAULT_LENGTH,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Returns Ehlers' July 2020 TASC default parameters (`period = 20, bandwidth = 0.1, length = 10`).
pub fn default_params() -> TruncatedBandpassFilterParams {
    TruncatedBandpassFilterParams::default()
}

/// Formats a float parameter cleanly for mnemonics without `-0`.
pub fn format_number(number: f64) -> String {
    let normalized = if number == 0.0 { 0.0 } else { number };
    if normalized == 0.0 {
        return "0".to_string();
    }
    let magnitude = normalized.abs();
    if (1e-4..1e6).contains(&magnitude) {
        format!("{normalized}")
    } else {
        format!("{normalized:e}")
    }
}

fn format_mnemonic(prefix: &str, params: &TruncatedBandpassFilterParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let comp_suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    let bandwidth_text = format_number(params.bandwidth);
    format!(
        "{prefix}({}, {bandwidth_text}, {}{comp_suffix})",
        params.period, params.length
    )
}

/// Builds the primary truncated bandpass mnemonic for `TruncatedBandpassFilter`.
pub fn mnemonic(params: &TruncatedBandpassFilterParams) -> String {
    format_mnemonic("tbpf", params)
}

/// Builds the companion standard bandpass mnemonic for `TruncatedBandpassFilter`.
pub fn bandpass_mnemonic(params: &TruncatedBandpassFilterParams) -> String {
    format_mnemonic("tbpf-bp", params)
}

/// Two scalar outputs returned by `TruncatedBandpassFilter::update`.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct TruncatedBandpassFilterResult {
    pub truncated_bandpass: f64,
    pub bandpass: f64,
}

/// Immutable snapshot of committed internal `TruncatedBandpassFilter` state.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct TruncatedBandpassFilterState {
    pub accepted_samples: usize,
    pub price_count: usize,
    pub bp_lag_one: f64,
    pub bp_lag_two: f64,
}

/// Validated numeric parameters for `TruncatedBandpassFilter`.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ResolvedTruncatedBandpassFilterParams {
    pub period: usize,
    pub bandwidth: f64,
    pub length: usize,
}

fn unavailable_output() -> TruncatedBandpassFilterResult {
    TruncatedBandpassFilterResult {
        truncated_bandpass: f64::NAN,
        bandpass: f64::NAN,
    }
}

/// John F. Ehlers' July 2020 Truncated Bandpass Filter (`TBPF`) streaming indicator.
pub struct TruncatedBandpassFilter {
    resolved: ResolvedTruncatedBandpassFilterParams,
    l1: f64,
    s1: f64,
    prices: [f64; MAX_STORED_PRICES],
    price_count: usize,
    samples_seen: usize,
    bp_lag_one: f64,
    bp_lag_two: f64,
    last_output: TruncatedBandpassFilterResult,
    bar_func: fn(&Bar) -> f64,
    quote_func: fn(&Quote) -> f64,
    trade_func: fn(&Trade) -> f64,
    metadata: Metadata,
}

impl TruncatedBandpassFilter {
    /// Creates an instance from validated parameters, returning an error message if invalid.
    pub fn new(params: &TruncatedBandpassFilterParams) -> Result<Self, String> {
        if params.period < MIN_PERIOD {
            return Err(format!("period must be an integer >= {MIN_PERIOD}"));
        }
        if params.length < MIN_LENGTH || params.length > MAX_LENGTH {
            return Err(format!(
                "length must be an integer in [{MIN_LENGTH}, {MAX_LENGTH}]"
            ));
        }

        let period_usize = params.period as usize;
        let length_usize = params.length as usize;
        let period_float = period_usize as f64;
        if !params.bandwidth.is_finite()
            || !(params.bandwidth > 0.0 && params.bandwidth < period_float / 4.0)
        {
            return Err("bandwidth must be finite with 0 < bandwidth < period/4".to_string());
        }

        let l1 = ((360.0 / period_float) * DEG_TO_RAD).cos();
        let g1 = (((params.bandwidth * 360.0) / period_float) * DEG_TO_RAD).cos();
        if !(g1 > 0.0 && g1 < 1.0) {
            return Err(
                "parameters must yield numerically resolvable stable coefficients".to_string(),
            );
        }
        let radicand = 1.0 / (g1 * g1) - 1.0;
        if !radicand.is_finite() || radicand < 0.0 {
            return Err(
                "parameters must yield numerically resolvable stable coefficients".to_string(),
            );
        }
        let s1 = 1.0 / g1 - radicand.sqrt();
        if !(l1 > -1.0 && l1 < 1.0) || !(s1 > 0.0 && s1 < 1.0) {
            return Err(
                "parameters must yield numerically resolvable stable coefficients".to_string(),
            );
        }

        let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);

        let primary_mnemonic = mnemonic(params);
        let primary_description = format!("Truncated bandpass filter {primary_mnemonic}");
        let companion_mnemonic = bandpass_mnemonic(params);
        let companion_description =
            format!("Truncated bandpass filter standard bandpass {companion_mnemonic}");

        let metadata = build_metadata(
            Identifier::TruncatedBandpassFilter,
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
            resolved: ResolvedTruncatedBandpassFilterParams {
                period: period_usize,
                bandwidth: params.bandwidth,
                length: length_usize,
            },
            l1,
            s1,
            prices: [0.0; MAX_STORED_PRICES],
            price_count: 0,
            samples_seen: 0,
            bp_lag_one: 0.0,
            bp_lag_two: 0.0,
            last_output: unavailable_output(),
            bar_func: bar_component_value(bar_comp),
            quote_func: quote_component_value(quote_comp),
            trade_func: trade_component_value(trade_comp),
            metadata,
        })
    }

    /// Creates an instance with July 2020 TASC default parameters.
    pub fn new_default() -> Result<Self, String> {
        Self::new(&default_params())
    }

    /// Creates an instance from `params`, panicking if validation fails.
    pub fn create(params: TruncatedBandpassFilterParams) -> Self {
        Self::new(&params)
            .unwrap_or_else(|err| panic!("TruncatedBandpassFilter::create failed: {err}"))
    }

    /// Restores source zero recursive seeds and discards stored price history.
    pub fn reset(&mut self) {
        self.prices = [0.0; MAX_STORED_PRICES];
        self.price_count = 0;
        self.samples_seen = 0;
        self.bp_lag_one = 0.0;
        self.bp_lag_two = 0.0;
        self.last_output = unavailable_output();
    }

    pub fn parameters(&self) -> ResolvedTruncatedBandpassFilterParams {
        self.resolved
    }

    pub fn period(&self) -> usize {
        self.resolved.period
    }

    pub fn bandwidth(&self) -> f64 {
        self.resolved.bandwidth
    }

    pub fn length(&self) -> usize {
        self.resolved.length
    }

    pub fn bandpass_warmup_bars(&self) -> usize {
        BANDPASS_WARMUP_BARS
    }

    pub fn truncated_warmup_bars(&self) -> usize {
        self.resolved.length + 1
    }

    pub fn warmup_bars(&self) -> usize {
        BANDPASS_WARMUP_BARS.max(self.resolved.length + 1)
    }

    pub fn samples_seen(&self) -> usize {
        self.samples_seen
    }

    pub fn truncated_bandpass(&self) -> f64 {
        self.last_output.truncated_bandpass
    }

    pub fn bandpass(&self) -> f64 {
        self.last_output.bandpass
    }

    pub fn output(&self) -> TruncatedBandpassFilterResult {
        self.last_output
    }

    pub fn state(&self) -> TruncatedBandpassFilterState {
        TruncatedBandpassFilterState {
            accepted_samples: self.samples_seen,
            price_count: self.price_count,
            bp_lag_one: self.bp_lag_one,
            bp_lag_two: self.bp_lag_two,
        }
    }

    /// Consumes one scalar sample and returns the two outputs or an error on `±Inf` or overflow.
    pub fn try_update(&mut self, sample: f64) -> Result<TruncatedBandpassFilterResult, String> {
        if sample.is_infinite() {
            return Err("sample must be finite or NaN".to_string());
        }
        if sample.is_nan() {
            return Ok(unavailable_output());
        }

        let current_bar = self.samples_seen + 1;
        let bp_internal = if current_bar <= BANDPASS_WARMUP_BARS {
            0.0
        } else {
            let difference = sample - self.prices[1];
            let filtered = 0.5 * (1.0 - self.s1) * difference
                + self.l1 * (1.0 + self.s1) * self.bp_lag_one
                - self.s1 * self.bp_lag_two;
            if !difference.is_finite() || !filtered.is_finite() {
                return Err("bandpass arithmetic must remain finite".to_string());
            }
            filtered
        };

        let max_retained = self.resolved.length + 2;
        let retained_previous = self.price_count.min(self.resolved.length + 1);
        let new_price_count = (retained_previous + 1).min(max_retained);

        let mut candidate_prices = [0.0; MAX_STORED_PRICES];
        candidate_prices[0] = sample;
        candidate_prices[1..(retained_previous + 1)]
            .copy_from_slice(&self.prices[..retained_previous]);

        let mut truncated_value = f64::NAN;
        if new_price_count == max_retained {
            let mut trunc = [0.0; MAX_TRUNC_WORKSPACE];
            for step in (1..=self.resolved.length).rev() {
                let difference = candidate_prices[step - 1] - candidate_prices[step + 1];
                let computed = 0.5 * (1.0 - self.s1) * difference
                    + self.l1 * (1.0 + self.s1) * trunc[step + 1]
                    - self.s1 * trunc[step + 2];
                if !difference.is_finite() || !computed.is_finite() {
                    return Err("truncated bandpass arithmetic must remain finite".to_string());
                }
                trunc[step] = computed;
            }
            truncated_value = trunc[1];
        }

        self.prices = candidate_prices;
        self.price_count = new_price_count;
        self.bp_lag_two = self.bp_lag_one;
        self.bp_lag_one = bp_internal;
        self.samples_seen = current_bar;

        let bandpass_value = if current_bar > BANDPASS_WARMUP_BARS {
            bp_internal
        } else {
            f64::NAN
        };
        self.last_output = TruncatedBandpassFilterResult {
            truncated_bandpass: truncated_value,
            bandpass: bandpass_value,
        };
        Ok(self.last_output)
    }

    /// Consumes one scalar sample and returns the two outputs, panicking on `±Inf` or numerical overflow.
    pub fn update(&mut self, sample: f64) -> TruncatedBandpassFilterResult {
        self.try_update(sample)
            .unwrap_or_else(|err| panic!("TruncatedBandpassFilter::update failed: {err}"))
    }

    fn wrap_entity(time: i64, output_pair: TruncatedBandpassFilterResult) -> Output {
        vec![
            Box::new(Scalar {
                time,
                value: output_pair.truncated_bandpass,
            }),
            Box::new(Scalar {
                time,
                value: output_pair.bandpass,
            }),
        ]
    }
}

impl Indicator for TruncatedBandpassFilter {
    fn is_primed(&self) -> bool {
        self.samples_seen > self.warmup_bars()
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
    use crate::indicators::john_ehlers::truncated_bandpass_filter::testdata::testdata as fixture;

    const FIXTURE_TOLERANCE: f64 = 1e-13;

    fn assert_close_or_nan(actual: f64, expected: f64, label: &str, bar_index: usize) {
        if expected.is_nan() {
            assert!(
                actual.is_nan(),
                "{label}[{bar_index}]: expected NaN, got {actual}"
            );
        } else {
            assert!(
                !actual.is_nan(),
                "{label}[{bar_index}]: expected {expected}, got NaN"
            );
            let allowed = FIXTURE_TOLERANCE.max(FIXTURE_TOLERANCE * expected.abs());
            let diff = (actual - expected).abs();
            assert!(
                diff <= allowed,
                "{label}[{bar_index}]: expected {expected}, got {actual} (diff={diff})"
            );
        }
    }

    #[test]
    fn test_all_twenty_reference_cases() {
        let closes = fixture::test_input();
        assert_eq!(closes.len(), 252);

        let cases: Vec<(&str, i32, f64, i32, Vec<f64>, Vec<f64>)> = vec![
            (
                "P20_B0_1_L10",
                20,
                0.1,
                10,
                fixture::expected_p20_b0_1_l10_bpt(),
                fixture::expected_p20_b0_1_l10_bp(),
            ),
            (
                "P20_B0_1_L1",
                20,
                0.1,
                1,
                fixture::expected_p20_b0_1_l1_bpt(),
                fixture::expected_p20_b0_1_l1_bp(),
            ),
            (
                "P20_B0_1_L2",
                20,
                0.1,
                2,
                fixture::expected_p20_b0_1_l2_bpt(),
                fixture::expected_p20_b0_1_l2_bp(),
            ),
            (
                "P20_B0_1_L5",
                20,
                0.1,
                5,
                fixture::expected_p20_b0_1_l5_bpt(),
                fixture::expected_p20_b0_1_l5_bp(),
            ),
            (
                "P20_B0_1_L20",
                20,
                0.1,
                20,
                fixture::expected_p20_b0_1_l20_bpt(),
                fixture::expected_p20_b0_1_l20_bp(),
            ),
            (
                "P20_B0_1_L40",
                20,
                0.1,
                40,
                fixture::expected_p20_b0_1_l40_bpt(),
                fixture::expected_p20_b0_1_l40_bp(),
            ),
            (
                "P20_B0_1_L97",
                20,
                0.1,
                97,
                fixture::expected_p20_b0_1_l97_bpt(),
                fixture::expected_p20_b0_1_l97_bp(),
            ),
            (
                "P3_B0_1_L10",
                3,
                0.1,
                10,
                fixture::expected_p3_b0_1_l10_bpt(),
                fixture::expected_p3_b0_1_l10_bp(),
            ),
            (
                "P5_B0_1_L10",
                5,
                0.1,
                10,
                fixture::expected_p5_b0_1_l10_bpt(),
                fixture::expected_p5_b0_1_l10_bp(),
            ),
            (
                "P10_B0_1_L10",
                10,
                0.1,
                10,
                fixture::expected_p10_b0_1_l10_bpt(),
                fixture::expected_p10_b0_1_l10_bp(),
            ),
            (
                "P14_B0_1_L10",
                14,
                0.1,
                10,
                fixture::expected_p14_b0_1_l10_bpt(),
                fixture::expected_p14_b0_1_l10_bp(),
            ),
            (
                "P30_B0_1_L10",
                30,
                0.1,
                10,
                fixture::expected_p30_b0_1_l10_bpt(),
                fixture::expected_p30_b0_1_l10_bp(),
            ),
            (
                "P48_B0_1_L10",
                48,
                0.1,
                10,
                fixture::expected_p48_b0_1_l10_bpt(),
                fixture::expected_p48_b0_1_l10_bp(),
            ),
            (
                "P252_B0_1_L10",
                252,
                0.1,
                10,
                fixture::expected_p252_b0_1_l10_bpt(),
                fixture::expected_p252_b0_1_l10_bp(),
            ),
            (
                "P20_B0_01_L10",
                20,
                0.01,
                10,
                fixture::expected_p20_b0_01_l10_bpt(),
                fixture::expected_p20_b0_01_l10_bp(),
            ),
            (
                "P20_B0_25_L10",
                20,
                0.25,
                10,
                fixture::expected_p20_b0_25_l10_bpt(),
                fixture::expected_p20_b0_25_l10_bp(),
            ),
            (
                "P20_B0_5_L10",
                20,
                0.5,
                10,
                fixture::expected_p20_b0_5_l10_bpt(),
                fixture::expected_p20_b0_5_l10_bp(),
            ),
            (
                "P20_B1_L10",
                20,
                1.0,
                10,
                fixture::expected_p20_b1_l10_bpt(),
                fixture::expected_p20_b1_l10_bp(),
            ),
            (
                "P10_B0_25_L5",
                10,
                0.25,
                5,
                fixture::expected_p10_b0_25_l5_bpt(),
                fixture::expected_p10_b0_25_l5_bp(),
            ),
            (
                "P48_B0_25_L24",
                48,
                0.25,
                24,
                fixture::expected_p48_b0_25_l24_bpt(),
                fixture::expected_p48_b0_25_l24_bp(),
            ),
        ];
        assert_eq!(cases.len(), 20);

        for (name, period_arg, bandwidth_arg, length_arg, expected_bpt, expected_bp) in cases {
            let mut instance = TruncatedBandpassFilter::new(&TruncatedBandpassFilterParams {
                period: period_arg,
                bandwidth: bandwidth_arg,
                length: length_arg,
                ..Default::default()
            })
            .unwrap();
            let warmup_limit = instance.warmup_bars();
            for (bar_index, &close_price) in closes.iter().enumerate() {
                let pair = instance.update(close_price);
                assert_close_or_nan(
                    pair.truncated_bandpass,
                    expected_bpt[bar_index],
                    &format!("{name}:bpt"),
                    bar_index,
                );
                assert_close_or_nan(
                    pair.bandpass,
                    expected_bp[bar_index],
                    &format!("{name}:bp"),
                    bar_index,
                );
                assert_eq!(
                    instance.is_primed(),
                    bar_index >= warmup_limit,
                    "{name}[{bar_index}]: unexpected primed state"
                );
            }
        }
    }

    #[test]
    fn test_warmups_impulse_reset_and_error_handling() {
        let mut short_length = TruncatedBandpassFilter::create(TruncatedBandpassFilterParams {
            period: 20,
            bandwidth: 0.1,
            length: 1,
            ..Default::default()
        });
        assert_eq!(short_length.bandpass_warmup_bars(), 3);
        assert_eq!(short_length.truncated_warmup_bars(), 2);
        assert_eq!(short_length.warmup_bars(), 3);

        let first_pair = short_length.update(100.0);
        assert!(first_pair.truncated_bandpass.is_nan());
        assert!(first_pair.bandpass.is_nan());
        assert!(!short_length.is_primed());

        let second_pair = short_length.update(101.0);
        assert!(second_pair.truncated_bandpass.is_nan());
        assert!(second_pair.bandpass.is_nan());
        assert!(!short_length.is_primed());

        let third_pair = short_length.update(103.0);
        assert!(third_pair.truncated_bandpass.is_finite());
        assert!(third_pair.bandpass.is_nan());
        assert!(!short_length.is_primed());

        let fourth_pair = short_length.update(106.0);
        assert!(fourth_pair.truncated_bandpass.is_finite());
        assert!(fourth_pair.bandpass.is_finite());
        assert!(short_length.is_primed());

        let mut impulse_filter = TruncatedBandpassFilter::create(TruncatedBandpassFilterParams {
            period: 20,
            bandwidth: 0.1,
            length: 5,
            ..Default::default()
        });
        for _ in 0..6 {
            impulse_filter.update(0.0);
        }
        let impulse_hit = impulse_filter.update(1.0);
        assert!(impulse_hit.truncated_bandpass > 0.0);
        for _ in 0..5 {
            impulse_filter.update(0.0);
        }
        let last_in_window = impulse_filter.update(0.0);
        assert!(last_in_window.truncated_bandpass < 0.0);
        let after_window = impulse_filter.update(0.0);
        assert_eq!(after_window.truncated_bandpass, 0.0);
        assert!(after_window.bandpass.abs() > 0.0);

        let closes = fixture::test_input();
        let mut instance = TruncatedBandpassFilter::new_default().unwrap();
        for &close_price in &closes[..15] {
            instance.update(close_price);
        }
        let saved_state = instance.state();
        let saved_output = instance.output();

        let nan_pair = instance.try_update(f64::NAN).unwrap();
        assert!(nan_pair.truncated_bandpass.is_nan());
        assert!(nan_pair.bandpass.is_nan());
        assert_eq!(instance.state(), saved_state);
        assert_eq!(instance.output(), saved_output);

        assert!(instance.try_update(f64::INFINITY).is_err());
        assert!(instance.try_update(f64::NEG_INFINITY).is_err());
        assert_eq!(instance.state(), saved_state);

        let mut overflow_filter = TruncatedBandpassFilter::create(TruncatedBandpassFilterParams {
            period: 3,
            bandwidth: 0.01,
            length: 10,
            ..Default::default()
        });
        overflow_filter.try_update(0.0).unwrap();
        overflow_filter.try_update(-f64::MAX).unwrap();
        overflow_filter.try_update(0.0).unwrap();
        let pre_overflow_state = overflow_filter.state();
        assert!(overflow_filter.try_update(f64::MAX).is_err());
        assert_eq!(overflow_filter.state(), pre_overflow_state);

        instance.reset();
        assert!(!instance.is_primed());
        assert_eq!(instance.samples_seen(), 0);
        assert!(instance.truncated_bandpass().is_nan());
        assert!(instance.bandpass().is_nan());
        for &close_price in &closes[..15] {
            instance.update(close_price);
        }
        assert_eq!(instance.state(), saved_state);
        assert_eq!(instance.output(), saved_output);
    }

    #[test]
    fn test_validation_mnemonics_metadata_descriptor_and_entities() {
        assert!(TruncatedBandpassFilter::new(&TruncatedBandpassFilterParams {
            period: 2,
            ..Default::default()
        })
        .is_err());
        assert!(TruncatedBandpassFilter::new(&TruncatedBandpassFilterParams {
            length: 0,
            ..Default::default()
        })
        .is_err());
        assert!(TruncatedBandpassFilter::new(&TruncatedBandpassFilterParams {
            length: 98,
            ..Default::default()
        })
        .is_err());
        assert!(TruncatedBandpassFilter::new(&TruncatedBandpassFilterParams {
            bandwidth: 0.0,
            ..Default::default()
        })
        .is_err());
        assert!(TruncatedBandpassFilter::new(&TruncatedBandpassFilterParams {
            bandwidth: -0.1,
            ..Default::default()
        })
        .is_err());
        assert!(TruncatedBandpassFilter::new(&TruncatedBandpassFilterParams {
            period: 20,
            bandwidth: 5.0,
            ..Default::default()
        })
        .is_err());
        assert!(TruncatedBandpassFilter::new(&TruncatedBandpassFilterParams {
            bandwidth: f64::NAN,
            ..Default::default()
        })
        .is_err());
        assert!(TruncatedBandpassFilter::new(&TruncatedBandpassFilterParams {
            bandwidth: f64::INFINITY,
            ..Default::default()
        })
        .is_err());
        assert!(TruncatedBandpassFilter::new(&TruncatedBandpassFilterParams {
            period: 20,
            bandwidth: 1e-100,
            ..Default::default()
        })
        .is_err());

        assert_eq!(mnemonic(&default_params()), "tbpf(20, 0.1, 10)");
        assert_eq!(bandpass_mnemonic(&default_params()), "tbpf-bp(20, 0.1, 10)");
        assert_eq!(
            mnemonic(&TruncatedBandpassFilterParams {
                bar_component: Some(BarComponent::Open),
                ..Default::default()
            }),
            "tbpf(20, 0.1, 10, o)"
        );
        assert_eq!(
            mnemonic(&TruncatedBandpassFilterParams {
                quote_component: Some(QuoteComponent::Bid),
                ..Default::default()
            }),
            "tbpf(20, 0.1, 10, b)"
        );
        assert_eq!(
            mnemonic(&TruncatedBandpassFilterParams {
                trade_component: Some(TradeComponent::Volume),
                ..Default::default()
            }),
            "tbpf(20, 0.1, 10, v)"
        );
        assert_eq!(
            mnemonic(&TruncatedBandpassFilterParams {
                period: 30,
                bandwidth: 0.25,
                length: 15,
                bar_component: Some(BarComponent::Typical),
                quote_component: Some(QuoteComponent::Weighted),
                ..Default::default()
            }),
            "tbpf(30, 0.25, 15, hlc/3, (bbs+aas)/(bs+as))"
        );

        let mut instance = TruncatedBandpassFilter::create(TruncatedBandpassFilterParams {
            period: 20,
            bandwidth: 0.1,
            length: 10,
            bar_component: Some(BarComponent::Median),
            quote_component: Some(QuoteComponent::WeightedMid),
            trade_component: Some(TradeComponent::Volume),
        });
        let meta = instance.metadata();
        assert_eq!(meta.identifier, Identifier::TruncatedBandpassFilter);
        assert_eq!(meta.mnemonic, "tbpf(20, 0.1, 10, hl/2, (bas+abs)/(bs+as), v)");
        assert_eq!(
            meta.description,
            "Truncated bandpass filter tbpf(20, 0.1, 10, hl/2, (bas+abs)/(bs+as), v)"
        );
        assert_eq!(meta.outputs.len(), 2);
        assert_eq!(
            meta.outputs[0].kind,
            TruncatedBandpassFilterOutput::TruncatedBandpass as i32
        );
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);
        assert_eq!(
            meta.outputs[1].kind,
            TruncatedBandpassFilterOutput::Bandpass as i32
        );
        assert_eq!(meta.outputs[1].shape, Shape::Scalar);
        assert_eq!(
            meta.outputs[1].mnemonic,
            "tbpf-bp(20, 0.1, 10, hl/2, (bas+abs)/(bs+as), v)"
        );
        assert_eq!(
            meta.outputs[1].description,
            "Truncated bandpass filter standard bandpass tbpf-bp(20, 0.1, 10, hl/2, (bas+abs)/(bs+as), v)"
        );

        let desc = descriptor_of(Identifier::TruncatedBandpassFilter).unwrap();
        assert_eq!(desc.family, "John Ehlers");
        assert_eq!(desc.adaptivity, Adaptivity::Static);
        assert_eq!(desc.input_requirement, InputRequirement::ScalarInput);
        assert_eq!(desc.volume_usage, VolumeUsage::NoVolume);
        assert_eq!(desc.outputs.len(), 2);
        assert_eq!(desc.outputs[0].role, Role::Oscillator);
        assert_eq!(desc.outputs[0].pane, Pane::Own);
        assert_eq!(desc.outputs[1].role, Role::Oscillator);
        assert_eq!(desc.outputs[1].pane, Pane::Own);

        let mut direct = TruncatedBandpassFilter::new_default().unwrap();
        let highs = fixture::test_high();
        let lows = fixture::test_low();
        for step in 0..16 {
            let timestamp = 1_700_000_000_i64 + (step as i64) * 60;
            let high_price = highs[step];
            let low_price = lows[step];
            let median_price = 0.5 * (high_price + low_price);
            let expected = direct.update(median_price);

            let entity_outputs = match step % 4 {
                0 => {
                    let bar_sample = Bar::new(
                        timestamp,
                        median_price,
                        high_price,
                        low_price,
                        median_price,
                        1000.0,
                    );
                    instance.update_bar(&bar_sample)
                }
                1 => {
                    let quote_sample = Quote::new(timestamp, low_price, high_price, 5.0, 5.0);
                    instance.update_quote(&quote_sample)
                }
                2 => {
                    let trade_sample = Trade::new(timestamp, 99.0, median_price);
                    instance.update_trade(&trade_sample)
                }
                _ => {
                    let scalar_sample = Scalar::new(timestamp, median_price);
                    instance.update_scalar(&scalar_sample)
                }
            };

            assert_eq!(entity_outputs.len(), 2);
            let primary_scalar = entity_outputs[0].downcast_ref::<Scalar>().unwrap();
            let companion_scalar = entity_outputs[1].downcast_ref::<Scalar>().unwrap();
            assert_eq!(primary_scalar.time, timestamp);
            assert_eq!(companion_scalar.time, timestamp);
            assert_close_or_nan(
                primary_scalar.value,
                expected.truncated_bandpass,
                "entity:bpt",
                step,
            );
            assert_close_or_nan(companion_scalar.value, expected.bandpass, "entity:bp", step);
        }
    }
}
