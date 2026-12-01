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

const SLOPE_HISTORY_CAPACITY: usize = 4;

/// Output series identifiers for Ehlers' Projected Moving Average (PMA).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum ProjectedMovingAverageOutput {
    Value = 1,
    Slope = 2,
    Prediction = 3,
    SlopePrediction = 4,
    Sma = 5,
}

pub type OutputKind = ProjectedMovingAverageOutput;

impl ProjectedMovingAverageOutput {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Value => "value",
            Self::Slope => "slope",
            Self::Prediction => "prediction",
            Self::SlopePrediction => "slopePrediction",
            Self::Sma => "sma",
        }
    }
}

impl std::fmt::Display for ProjectedMovingAverageOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

/// Parameters for Ehlers' Projected Moving Average (PMA) indicator (TASC March 2025).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ProjectedMovingAverageParams {
    pub length: i32,
    pub bar_component: Option<BarComponent>,
    pub quote_component: Option<QuoteComponent>,
    pub trade_component: Option<TradeComponent>,
}

pub type Params = ProjectedMovingAverageParams;

impl Default for ProjectedMovingAverageParams {
    fn default() -> Self {
        Self {
            length: 20,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Returns Ehlers' March 2025 TASC default parameters (`length = 20`).
pub fn default_params() -> ProjectedMovingAverageParams {
    ProjectedMovingAverageParams::default()
}

fn format_mnemonic(prefix: &str, params: &ProjectedMovingAverageParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let comp_suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    format!("{prefix}({}{comp_suffix})", params.length)
}

/// Builds the primary PMA mnemonic for `ProjectedMovingAverage`.
pub fn mnemonic(params: &ProjectedMovingAverageParams) -> String {
    format_mnemonic("pma", params)
}

/// Builds the regression slope mnemonic for `ProjectedMovingAverage`.
pub fn slope_mnemonic(params: &ProjectedMovingAverageParams) -> String {
    format_mnemonic("pma-slope", params)
}

/// Builds the PMA prediction mnemonic for `ProjectedMovingAverage`.
pub fn prediction_mnemonic(params: &ProjectedMovingAverageParams) -> String {
    format_mnemonic("pma-pred", params)
}

/// Builds the slope prediction mnemonic for `ProjectedMovingAverage`.
pub fn slope_prediction_mnemonic(params: &ProjectedMovingAverageParams) -> String {
    format_mnemonic("pma-slope-pred", params)
}

/// Builds the companion SMA mnemonic for `ProjectedMovingAverage`.
pub fn sma_mnemonic(params: &ProjectedMovingAverageParams) -> String {
    format_mnemonic("pma-sma", params)
}

/// Five scalar outputs emitted per sample by `ProjectedMovingAverage`.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ProjectedMovingAverageResult {
    pub pma: f64,
    pub slope: f64,
    pub prediction: f64,
    pub slope_prediction: f64,
    pub sma: f64,
}

/// Immutable diagnostic snapshot of committed internal PMA state.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ProjectedMovingAverageState {
    pub accepted_samples: usize,
    pub valid_slopes: usize,
    pub pma: f64,
    pub slope: f64,
    pub prediction: f64,
    pub slope_prediction: f64,
    pub sma: f64,
}

/// Validated runtime configuration for `ProjectedMovingAverage`.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ResolvedProjectedMovingAverageParams {
    pub length: usize,
}

fn unavailable_output() -> ProjectedMovingAverageResult {
    ProjectedMovingAverageResult {
        pma: f64::NAN,
        slope: f64::NAN,
        prediction: f64::NAN,
        slope_prediction: f64::NAN,
        sma: f64::NAN,
    }
}

/// Ehlers' March 2025 Projected Moving Average (PMA) indicator.
pub struct ProjectedMovingAverage {
    resolved: ResolvedProjectedMovingAverageParams,
    metadata: Metadata,
    price_ring: Vec<f64>,
    next_slot: usize,
    sample_count: usize,
    slope_ring: [f64; SLOPE_HISTORY_CAPACITY],
    slope_head: usize,
    valid_slopes: usize,
    last_output: ProjectedMovingAverageResult,
    bar_func: fn(&Bar) -> f64,
    quote_func: fn(&Quote) -> f64,
    trade_func: fn(&Trade) -> f64,
}

impl ProjectedMovingAverage {
    /// Creates a new `ProjectedMovingAverage` with the supplied parameters.
    pub fn new(params: &ProjectedMovingAverageParams) -> Result<Self, String> {
        const INVALID: &str = "invalid projected moving average parameters";

        if params.length < 2 {
            return Err(format!("{INVALID}: length must be an integer >= 2"));
        }
        let length_usize = params.length as usize;

        let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);

        let mnemonic_value = mnemonic(params);
        let description_value = format!("Projected moving average {mnemonic_value}");
        let mnemonic_slope = slope_mnemonic(params);
        let description_slope = format!("Projected moving average slope {mnemonic_slope}");
        let mnemonic_prediction = prediction_mnemonic(params);
        let description_prediction =
            format!("Projected moving average prediction {mnemonic_prediction}");
        let mnemonic_slope_prediction = slope_prediction_mnemonic(params);
        let description_slope_prediction =
            format!("Projected moving average slope prediction {mnemonic_slope_prediction}");
        let mnemonic_sma = sma_mnemonic(params);
        let description_sma = format!("Projected moving average SMA {mnemonic_sma}");

        let metadata = build_metadata(
            Identifier::ProjectedMovingAverage,
            &mnemonic_value,
            &description_value,
            &[
                OutputText {
                    mnemonic: mnemonic_value.clone(),
                    description: description_value.clone(),
                },
                OutputText {
                    mnemonic: mnemonic_slope,
                    description: description_slope,
                },
                OutputText {
                    mnemonic: mnemonic_prediction,
                    description: description_prediction,
                },
                OutputText {
                    mnemonic: mnemonic_slope_prediction,
                    description: description_slope_prediction,
                },
                OutputText {
                    mnemonic: mnemonic_sma,
                    description: description_sma,
                },
            ],
        );

        Ok(Self {
            resolved: ResolvedProjectedMovingAverageParams {
                length: length_usize,
            },
            metadata,
            price_ring: vec![0.0; length_usize],
            next_slot: 0,
            sample_count: 0,
            slope_ring: [0.0; SLOPE_HISTORY_CAPACITY],
            slope_head: 0,
            valid_slopes: 0,
            last_output: unavailable_output(),
            bar_func: bar_component_value(bar_comp),
            quote_func: quote_component_value(quote_comp),
            trade_func: trade_component_value(trade_comp),
        })
    }

    /// Creates a new `ProjectedMovingAverage` with default parameters (`length = 20`).
    pub fn new_default() -> Result<Self, String> {
        Self::new(&default_params())
    }

    /// Clears the price ring, valid-slope history, and priming state.
    pub fn reset(&mut self) {
        self.price_ring.fill(0.0);
        self.next_slot = 0;
        self.sample_count = 0;
        self.slope_ring.fill(0.0);
        self.slope_head = 0;
        self.valid_slopes = 0;
        self.last_output = unavailable_output();
    }

    pub fn parameters(&self) -> ResolvedProjectedMovingAverageParams {
        self.resolved
    }

    pub fn length(&self) -> usize {
        self.resolved.length
    }

    pub fn warmup_bars(&self) -> usize {
        self.resolved.length - 1
    }

    pub fn prediction_warmup_bars(&self) -> usize {
        self.resolved.length + 1
    }

    pub fn slope_prediction_warmup_bars(&self) -> usize {
        self.resolved.length + 3
    }

    pub fn samples_seen(&self) -> usize {
        self.sample_count
    }

    pub fn is_prediction_primed(&self) -> bool {
        self.valid_slopes >= 3
    }

    pub fn is_slope_prediction_primed(&self) -> bool {
        self.valid_slopes >= 5
    }

    pub fn value(&self) -> f64 {
        self.last_output.pma
    }

    pub fn pma(&self) -> f64 {
        self.last_output.pma
    }

    pub fn slope(&self) -> f64 {
        self.last_output.slope
    }

    pub fn prediction(&self) -> f64 {
        self.last_output.prediction
    }

    pub fn slope_prediction(&self) -> f64 {
        self.last_output.slope_prediction
    }

    pub fn sma(&self) -> f64 {
        self.last_output.sma
    }

    pub fn output(&self) -> ProjectedMovingAverageResult {
        self.last_output
    }

    pub fn state(&self) -> ProjectedMovingAverageState {
        ProjectedMovingAverageState {
            accepted_samples: self.sample_count,
            valid_slopes: self.valid_slopes,
            pma: self.last_output.pma,
            slope: self.last_output.slope,
            prediction: self.last_output.prediction,
            slope_prediction: self.last_output.slope_prediction,
            sma: self.last_output.sma,
        }
    }

    /// Consumes one scalar sample and returns the five outputs or an error on invalid/overflowing input.
    pub fn try_update(&mut self, sample: f64) -> Result<ProjectedMovingAverageResult, String> {
        if sample.is_infinite() {
            return Err("sample must be finite or NaN (missing sample)".to_string());
        }
        if sample.is_nan() {
            return Ok(unavailable_output());
        }

        let window_len = self.resolved.length;
        let prospective_next = (self.next_slot + 1) % window_len;
        let prospective_count = self.sample_count + 1;
        if prospective_count < window_len {
            self.price_ring[self.next_slot] = sample;
            self.next_slot = prospective_next;
            self.sample_count = prospective_count;
            self.last_output = unavailable_output();
            return Ok(self.last_output);
        }

        let real_length = window_len as f64;
        let mut sx = 0.0;
        let mut sy = 0.0;
        let mut sxx = 0.0;
        let mut sxy = 0.0;

        for count in 1..=window_len {
            let observed = if count == 1 {
                sample
            } else {
                let ring_index = (prospective_next + window_len - count) % window_len;
                self.price_ring[ring_index]
            };
            let real_count = count as f64;
            sx += real_count;
            sy += observed;
            sxx += real_count * real_count;
            sxy += real_count * observed;
        }

        let numerator = real_length * sxy - sx * sy;
        let denominator = real_length * sxx - sx * sx;
        let slope_value = -numerator / denominator;
        let sma_value = sy / real_length;
        let pma_value = sma_value + (slope_value * real_length) / 2.0;

        if !(slope_value.is_finite() && sma_value.is_finite() && pma_value.is_finite()) {
            return Err("projected moving average arithmetic overflowed".to_string());
        }

        let prediction_value = if self.valid_slopes >= 2 {
            let slope_lag_two = self.slope_ring[(self.slope_head + 2) % SLOPE_HISTORY_CAPACITY];
            let forecast = pma_value + 0.5 * (slope_value - slope_lag_two) * real_length;
            if !forecast.is_finite() {
                return Err("projected moving average prediction overflowed".to_string());
            }
            forecast
        } else {
            f64::NAN
        };

        let slope_prediction_value = if self.valid_slopes >= 4 {
            let slope_lag_four = self.slope_ring[self.slope_head];
            let slope_forecast = 1.5 * slope_value - 0.5 * slope_lag_four;
            if !slope_forecast.is_finite() {
                return Err("projected moving average slope prediction overflowed".to_string());
            }
            slope_forecast
        } else {
            f64::NAN
        };

        let computed = ProjectedMovingAverageResult {
            pma: pma_value,
            slope: slope_value,
            prediction: prediction_value,
            slope_prediction: slope_prediction_value,
            sma: sma_value,
        };

        self.price_ring[self.next_slot] = sample;
        self.next_slot = prospective_next;
        self.sample_count = prospective_count;
        self.slope_ring[self.slope_head] = slope_value;
        self.slope_head = (self.slope_head + 1) % SLOPE_HISTORY_CAPACITY;
        self.valid_slopes += 1;
        self.last_output = computed;
        Ok(computed)
    }

    /// Consumes one scalar sample and returns the five outputs, panicking on non-NaN invalid/overflowing input.
    pub fn update(&mut self, sample: f64) -> ProjectedMovingAverageResult {
        self.try_update(sample)
            .unwrap_or_else(|err| panic!("ProjectedMovingAverage::update failed: {err}"))
    }

    fn wrap_entity(time: i64, computed: ProjectedMovingAverageResult) -> Output {
        vec![
            Box::new(Scalar {
                time,
                value: computed.pma,
            }),
            Box::new(Scalar {
                time,
                value: computed.slope,
            }),
            Box::new(Scalar {
                time,
                value: computed.prediction,
            }),
            Box::new(Scalar {
                time,
                value: computed.slope_prediction,
            }),
            Box::new(Scalar {
                time,
                value: computed.sma,
            }),
        ]
    }
}

impl Indicator for ProjectedMovingAverage {
    fn is_primed(&self) -> bool {
        self.sample_count >= self.resolved.length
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
    use super::super::testdata;
    use super::*;
    use crate::indicators::core::descriptor::descriptor_of;
    use crate::indicators::core::outputs::shape::Shape;
    use crate::indicators::core::pane::Pane;
    use crate::indicators::core::role::Role;

    const FIXTURE_TOLERANCE: f64 = 5e-13;

    fn assert_series_match(actual: &[f64], expected: &[f64], label: &str) {
        assert_eq!(actual.len(), expected.len(), "{label}: length mismatch");
        for (bar_index, (&actual_value, &expected_value)) in
            actual.iter().zip(expected.iter()).enumerate()
        {
            if expected_value.is_nan() {
                assert!(
                    actual_value.is_nan(),
                    "{label}[{bar_index}]: expected NaN, got {actual_value}"
                );
            } else {
                assert!(
                    actual_value.is_finite(),
                    "{label}[{bar_index}]: expected finite {expected_value}, got {actual_value}"
                );
                let scale = 1.0_f64.max(expected_value.abs());
                assert!(
                    (actual_value - expected_value).abs() <= FIXTURE_TOLERANCE * scale,
                    "{label}[{bar_index}]: actual={actual_value}, expected={expected_value}"
                );
            }
        }
    }

    #[test]
    fn test_projected_moving_average_all_reference_vectors() {
        let input_close = testdata::testdata::test_input();
        let cases: [(i32, Vec<f64>, Vec<f64>, Vec<f64>, Vec<f64>, Vec<f64>); 12] = [
            (
                2,
                testdata::expected_l2_pma(),
                testdata::expected_l2_slope(),
                testdata::expected_l2_prediction(),
                testdata::expected_l2_slope_prediction(),
                testdata::expected_l2_sma(),
            ),
            (
                3,
                testdata::expected_l3_pma(),
                testdata::expected_l3_slope(),
                testdata::expected_l3_prediction(),
                testdata::expected_l3_slope_prediction(),
                testdata::expected_l3_sma(),
            ),
            (
                4,
                testdata::expected_l4_pma(),
                testdata::expected_l4_slope(),
                testdata::expected_l4_prediction(),
                testdata::expected_l4_slope_prediction(),
                testdata::expected_l4_sma(),
            ),
            (
                5,
                testdata::expected_l5_pma(),
                testdata::expected_l5_slope(),
                testdata::expected_l5_prediction(),
                testdata::expected_l5_slope_prediction(),
                testdata::expected_l5_sma(),
            ),
            (
                8,
                testdata::expected_l8_pma(),
                testdata::expected_l8_slope(),
                testdata::expected_l8_prediction(),
                testdata::expected_l8_slope_prediction(),
                testdata::expected_l8_sma(),
            ),
            (
                14,
                testdata::expected_l14_pma(),
                testdata::expected_l14_slope(),
                testdata::expected_l14_prediction(),
                testdata::expected_l14_slope_prediction(),
                testdata::expected_l14_sma(),
            ),
            (
                20,
                testdata::expected_l20_pma(),
                testdata::expected_l20_slope(),
                testdata::expected_l20_prediction(),
                testdata::expected_l20_slope_prediction(),
                testdata::expected_l20_sma(),
            ),
            (
                30,
                testdata::expected_l30_pma(),
                testdata::expected_l30_slope(),
                testdata::expected_l30_prediction(),
                testdata::expected_l30_slope_prediction(),
                testdata::expected_l30_sma(),
            ),
            (
                60,
                testdata::expected_l60_pma(),
                testdata::expected_l60_slope(),
                testdata::expected_l60_prediction(),
                testdata::expected_l60_slope_prediction(),
                testdata::expected_l60_sma(),
            ),
            (
                100,
                testdata::expected_l100_pma(),
                testdata::expected_l100_slope(),
                testdata::expected_l100_prediction(),
                testdata::expected_l100_slope_prediction(),
                testdata::expected_l100_sma(),
            ),
            (
                200,
                testdata::expected_l200_pma(),
                testdata::expected_l200_slope(),
                testdata::expected_l200_prediction(),
                testdata::expected_l200_slope_prediction(),
                testdata::expected_l200_sma(),
            ),
            (
                252,
                testdata::expected_l252_pma(),
                testdata::expected_l252_slope(),
                testdata::expected_l252_prediction(),
                testdata::expected_l252_slope_prediction(),
                testdata::expected_l252_sma(),
            ),
        ];

        for (
            window_length,
            expected_pma,
            expected_slope,
            expected_prediction,
            expected_slope_prediction,
            expected_sma,
        ) in cases
        {
            let mut indicator = ProjectedMovingAverage::new(&ProjectedMovingAverageParams {
                length: window_length,
                ..Default::default()
            })
            .unwrap();
            let len_usize = window_length as usize;
            assert_eq!(indicator.warmup_bars(), len_usize - 1);
            assert_eq!(indicator.prediction_warmup_bars(), len_usize + 1);
            assert_eq!(indicator.slope_prediction_warmup_bars(), len_usize + 3);

            let mut actual_pma = Vec::with_capacity(input_close.len());
            let mut actual_slope = Vec::with_capacity(input_close.len());
            let mut actual_prediction = Vec::with_capacity(input_close.len());
            let mut actual_slope_prediction = Vec::with_capacity(input_close.len());
            let mut actual_sma = Vec::with_capacity(input_close.len());

            for (bar_index, &price) in input_close.iter().enumerate() {
                let computed = indicator.update(price);
                actual_pma.push(computed.pma);
                actual_slope.push(computed.slope);
                actual_prediction.push(computed.prediction);
                actual_slope_prediction.push(computed.slope_prediction);
                actual_sma.push(computed.sma);

                assert_eq!(indicator.is_primed(), bar_index + 1 >= len_usize);
                assert_eq!(
                    indicator.is_prediction_primed(),
                    bar_index + 1 >= len_usize + 2
                );
                assert_eq!(
                    indicator.is_slope_prediction_primed(),
                    bar_index + 1 >= len_usize + 4
                );
            }

            assert_series_match(&actual_pma, &expected_pma, &format!("L{window_length}_PMA"));
            assert_series_match(
                &actual_slope,
                &expected_slope,
                &format!("L{window_length}_SLOPE"),
            );
            assert_series_match(
                &actual_prediction,
                &expected_prediction,
                &format!("L{window_length}_PREDICTION"),
            );
            assert_series_match(
                &actual_slope_prediction,
                &expected_slope_prediction,
                &format!("L{window_length}_SLOPE_PREDICTION"),
            );
            assert_series_match(&actual_sma, &expected_sma, &format!("L{window_length}_SMA"));
        }
    }

    #[test]
    fn test_projected_moving_average_mnemonics_metadata_and_descriptor() {
        let defaults = default_params();
        assert_eq!(mnemonic(&defaults), "pma(20)");
        assert_eq!(slope_mnemonic(&defaults), "pma-slope(20)");
        assert_eq!(prediction_mnemonic(&defaults), "pma-pred(20)");
        assert_eq!(slope_prediction_mnemonic(&defaults), "pma-slope-pred(20)");
        assert_eq!(sma_mnemonic(&defaults), "pma-sma(20)");

        let mnemonic_cases = [
            (
                ProjectedMovingAverageParams {
                    length: 14,
                    ..Default::default()
                },
                "pma(14)",
            ),
            (
                ProjectedMovingAverageParams {
                    length: 14,
                    bar_component: Some(BarComponent::Median),
                    ..Default::default()
                },
                "pma(14, hl/2)",
            ),
            (
                ProjectedMovingAverageParams {
                    length: 14,
                    quote_component: Some(QuoteComponent::Weighted),
                    ..Default::default()
                },
                "pma(14, (bbs+aas)/(bs+as))",
            ),
            (
                ProjectedMovingAverageParams {
                    length: 14,
                    trade_component: Some(TradeComponent::Volume),
                    ..Default::default()
                },
                "pma(14, v)",
            ),
            (
                ProjectedMovingAverageParams {
                    length: 14,
                    bar_component: Some(BarComponent::Typical),
                    quote_component: Some(QuoteComponent::Ask),
                    trade_component: None,
                },
                "pma(14, hlc/3, a)",
            ),
            (
                ProjectedMovingAverageParams {
                    length: 14,
                    bar_component: Some(BarComponent::Open),
                    quote_component: Some(QuoteComponent::Bid),
                    trade_component: Some(TradeComponent::Volume),
                },
                "pma(14, o, b, v)",
            ),
        ];
        for (case_params, expected_mnemonic) in mnemonic_cases {
            assert_eq!(mnemonic(&case_params), expected_mnemonic);
        }

        let indicator = ProjectedMovingAverage::new_default().unwrap();
        let meta = indicator.metadata();
        assert_eq!(meta.identifier, Identifier::ProjectedMovingAverage);
        assert_eq!(meta.mnemonic, "pma(20)");
        assert_eq!(meta.description, "Projected moving average pma(20)");
        assert_eq!(meta.outputs.len(), 5);
        assert_eq!(meta.outputs[0].kind, ProjectedMovingAverageOutput::Value as i32);
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);
        assert_eq!(meta.outputs[0].mnemonic, "pma(20)");
        assert_eq!(meta.outputs[1].mnemonic, "pma-slope(20)");
        assert_eq!(meta.outputs[2].mnemonic, "pma-pred(20)");
        assert_eq!(meta.outputs[3].mnemonic, "pma-slope-pred(20)");
        assert_eq!(meta.outputs[4].mnemonic, "pma-sma(20)");

        let desc = descriptor_of(Identifier::ProjectedMovingAverage).unwrap();
        assert_eq!(desc.family, "John Ehlers");
        assert_eq!(desc.outputs.len(), 5);
        assert_eq!(desc.outputs[0].role, Role::Smoother);
        assert_eq!(desc.outputs[0].pane, Pane::Price);
        assert_eq!(desc.outputs[1].role, Role::Oscillator);
        assert_eq!(desc.outputs[1].pane, Pane::Own);
        assert_eq!(desc.outputs[2].role, Role::Forecast);
        assert_eq!(desc.outputs[2].pane, Pane::Price);
        assert_eq!(desc.outputs[3].role, Role::Signal);
        assert_eq!(desc.outputs[3].pane, Pane::Own);
        assert_eq!(desc.outputs[4].role, Role::Smoother);
        assert_eq!(desc.outputs[4].pane, Pane::Price);
    }

    #[test]
    fn test_projected_moving_average_entities_reset_and_validation() {
        for bad_length in [0, 1, -4] {
            assert!(ProjectedMovingAverage::new(&ProjectedMovingAverageParams {
                length: bad_length,
                ..Default::default()
            })
            .is_err());
        }

        let input_close = testdata::testdata::test_input();
        let input_open = testdata::testdata::test_open();
        let input_high = testdata::testdata::test_high();
        let input_low = testdata::testdata::test_low();

        let mut reference = ProjectedMovingAverage::new_default().unwrap();
        let mut candidate = ProjectedMovingAverage::new_default().unwrap();
        for &price in &input_close[..80] {
            reference.update(price);
            candidate.update(price);
        }

        let missing = candidate.update(f64::NAN);
        assert!(missing.pma.is_nan());
        assert!(missing.slope.is_nan());
        assert!(missing.prediction.is_nan());
        assert!(missing.slope_prediction.is_nan());
        assert!(missing.sma.is_nan());

        assert!(candidate.try_update(f64::INFINITY).is_err());
        assert!(candidate.try_update(f64::NEG_INFINITY).is_err());

        for &price in &input_close[80..] {
            let want = reference.update(price);
            let got = candidate.update(price);
            assert!((got.pma - want.pma).abs() <= 1e-14);
        }

        candidate.reset();
        assert!(!candidate.is_primed());
        assert!(!candidate.is_prediction_primed());
        assert!(!candidate.is_slope_prediction_primed());
        assert_eq!(candidate.samples_seen(), 0);

        let replayed: Vec<f64> = input_close.iter().map(|&p| candidate.update(p).pma).collect();
        assert_series_match(&replayed, &testdata::expected_l20_pma(), "reset_replay");

        let mut bar_indicator = ProjectedMovingAverage::new(&ProjectedMovingAverageParams {
            length: 5,
            bar_component: Some(BarComponent::Median),
            ..Default::default()
        })
        .unwrap();
        let mut direct_indicator = ProjectedMovingAverage::new(&ProjectedMovingAverageParams {
            length: 5,
            ..Default::default()
        })
        .unwrap();
        for bar_index in 0..12 {
            let bar_sample = Bar {
                time: bar_index as i64,
                open: input_open[bar_index],
                high: input_high[bar_index],
                low: input_low[bar_index],
                close: input_close[bar_index],
                volume: 1000.0,
            };
            let bar_out = bar_indicator.update_bar(&bar_sample);
            let direct_out = direct_indicator.update(bar_sample.median());
            assert_eq!(bar_out.len(), 5);
            let got_scalar = bar_out[0].downcast_ref::<Scalar>().unwrap();
            if direct_out.pma.is_nan() {
                assert!(got_scalar.value.is_nan());
            } else {
                assert!((got_scalar.value - direct_out.pma).abs() <= 1e-14);
            }
        }

        let mut entity_indicator = ProjectedMovingAverage::new(&ProjectedMovingAverageParams {
            length: 2,
            ..Default::default()
        })
        .unwrap();
        assert_eq!(
            entity_indicator
                .update_scalar(&Scalar {
                    time: 1,
                    value: 100.0
                })
                .len(),
            5
        );
        assert_eq!(
            entity_indicator
                .update_quote(&Quote {
                    time: 2,
                    bid_price: 101.0,
                    ask_price: 103.0,
                    bid_size: 10.0,
                    ask_size: 10.0
                })
                .len(),
            5
        );
        assert_eq!(
            entity_indicator
                .update_trade(&Trade {
                    time: 3,
                    price: 104.0,
                    volume: 5.0
                })
                .len(),
            5
        );
    }
}
