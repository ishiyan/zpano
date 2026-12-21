//! Streaming ADARSI from Ehlers' Cycle Analytics for Traders, Listing 11-1.

use crate::entities::bar::Bar;
use crate::entities::bar_component::{
    BarComponent, DEFAULT_BAR_COMPONENT, component_value as bar_component_value,
};
use crate::entities::quote::Quote;
use crate::entities::quote_component::{
    DEFAULT_QUOTE_COMPONENT, QuoteComponent, component_value as quote_component_value,
};
use crate::entities::scalar::Scalar;
use crate::entities::trade::Trade;
use crate::entities::trade_component::{
    DEFAULT_TRADE_COMPONENT, TradeComponent, component_value as trade_component_value,
};
use crate::indicators::core::build_metadata::{OutputText, build_metadata};
use crate::indicators::core::component_triple_mnemonic::component_triple_mnemonic;
use crate::indicators::core::identifier::Identifier;
use crate::indicators::core::indicator::{Indicator, Output};
use crate::indicators::core::metadata::Metadata;

pub use crate::indicators::john_ehlers::roofed_autocorrelation::CycleState;
use crate::indicators::john_ehlers::roofed_autocorrelation::RoofedAutocorrelation;

const PERIODOGRAM_DECAY: f64 = 0.991;
const UNAVAILABLE: AdaptiveOutput = AdaptiveOutput {
    value: f64::NAN,
    dominant_cycle: f64::NAN,
    lookback_length: f64::NAN,
};

/// The three output kinds in their stream order.
#[repr(u8)]
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum AdaptiveRelativeStrengthIndexOutput {
    /// The smoothed adaptive RSI.
    Value = 1,
    /// The dominant cycle estimate in bars.
    DominantCycle,
    /// The number of changes used for the adaptive RSI.
    LookbackLength,
}

/// The three values published on a single update.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct AdaptiveOutput {
    pub value: f64,
    pub dominant_cycle: f64,
    pub lookback_length: f64,
}

/// Configuration for Ehlers' Adaptive Relative Strength Index (ADARSI).
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct AdaptiveRelativeStrengthIndexParams {
    /// Shortest trial cycle in bars, at least six.
    pub min_period: usize,
    /// Longest trial cycle in bars, at least min_period.
    pub max_period: usize,
    /// Pearson window length, at least two or zero to use the lag.
    pub averaging_length: usize,
    /// High-pass cutoff in bars, at least five.
    pub highpass_period: f64,
    /// Roofing and RSI SuperSmoother cutoff in bars, at least two.
    pub smoothing_period: f64,
    /// Bar input component, defaulting to Close.
    pub bar_component: Option<BarComponent>,
    /// Quote input component, defaulting to Mid.
    pub quote_component: Option<QuoteComponent>,
    /// Trade input component, defaulting to Price.
    pub trade_component: Option<TradeComponent>,
}

impl Default for AdaptiveRelativeStrengthIndexParams {
    fn default() -> Self {
        Self {
            min_period: 10,
            max_period: 48,
            averaging_length: 3,
            highpass_period: 48.0,
            smoothing_period: 10.0,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Returns the configured ADARSI mnemonic.
pub fn mnemonic(params: &AdaptiveRelativeStrengthIndexParams) -> String {
    let suffix = component_triple_mnemonic(
        params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT),
        params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT),
        params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT),
    );
    format!(
        "adarsi({}, {}, {}, {}, {}{suffix})",
        params.min_period,
        params.max_period,
        params.averaging_length,
        params.highpass_period,
        params.smoothing_period,
    )
}

/// Committed diagnostics, including during warmup.
#[derive(Debug, Clone, PartialEq)]
pub struct AdaptiveState {
    pub cycle: CycleState,
    pub lookback_length: usize,
    pub raw_ratio: f64,
    pub value: f64,
    pub denominator: f64,
}

/// Smooths the RSI of roofed prices over half the estimated dominant cycle.
pub struct AdaptiveRelativeStrengthIndex {
    params: AdaptiveRelativeStrengthIndexParams,
    required: usize,
    meta: Metadata,
    bar_func: fn(&Bar) -> f64,
    quote_func: fn(&Quote) -> f64,
    trade_func: fn(&Trade) -> f64,
    cycle: RoofedAutocorrelation,
    ratio: f64,
    denominator: f64,
    value1: f64,
    value2: f64,
    lookback_length: usize,
    count: usize,
    last_output: AdaptiveOutput,
}

impl AdaptiveRelativeStrengthIndex {
    /// Creates ADARSI with the supplied parameters.
    pub fn new(params: &AdaptiveRelativeStrengthIndexParams) -> Result<Self, String> {
        let cycle = RoofedAutocorrelation::new(
            params.min_period,
            params.max_period,
            params.averaging_length,
            params.highpass_period,
            params.smoothing_period,
            PERIODOGRAM_DECAY,
            "ADARSI",
        )?;
        let text = mnemonic(params);
        let description = format!("Adaptive Relative Strength Index (ADARSI) {text}");
        let suffix = &text["adarsi".len()..];
        let meta = build_metadata(
            Identifier::AdaptiveRelativeStrengthIndex,
            &text,
            &description,
            &[
                OutputText {
                    mnemonic: text.clone(),
                    description: description.clone(),
                },
                OutputText {
                    mnemonic: format!("adarsi-dc{suffix}"),
                    description: "Dominant cycle in bars".into(),
                },
                OutputText {
                    mnemonic: format!("adarsi-lb{suffix}"),
                    description: "RSI lookback length in bars".into(),
                },
            ],
        );
        Ok(Self {
            params: *params,
            required: cycle.required.max(params.max_period / 2 + 2),
            meta,
            bar_func: bar_component_value(params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT)),
            quote_func: quote_component_value(
                params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT),
            ),
            trade_func: trade_component_value(
                params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT),
            ),
            cycle,
            ratio: 0.0,
            denominator: 0.0,
            value1: 0.0,
            value2: 0.0,
            lookback_length: params.min_period / 2,
            count: 0,
            last_output: UNAVAILABLE,
        })
    }

    /// Creates ADARSI with the reference defaults.
    pub fn new_default() -> Result<Self, String> {
        Self::new(&AdaptiveRelativeStrengthIndexParams::default())
    }

    /// Returns a copy of the configuration.
    pub fn parameters(&self) -> AdaptiveRelativeStrengthIndexParams {
        self.params
    }

    /// Returns the number of accepted samples preceding the first output.
    pub fn warmup_bars(&self) -> usize {
        self.required - 1
    }

    /// Returns the number of accepted samples since reset.
    pub fn samples_seen(&self) -> usize {
        self.count
    }

    /// Returns the most recent accepted output.
    pub fn output(&self) -> AdaptiveOutput {
        self.last_output
    }

    /// Returns a snapshot of the latest committed diagnostics.
    pub fn state(&self) -> AdaptiveState {
        AdaptiveState {
            cycle: self.cycle.state(),
            lookback_length: self.lookback_length,
            raw_ratio: self.ratio,
            value: self.value1,
            denominator: self.denominator,
        }
    }

    /// Restores zero prehistory while retaining the configuration.
    pub fn reset(&mut self) {
        self.cycle.reset();
        self.ratio = 0.0;
        self.denominator = 0.0;
        self.value1 = 0.0;
        self.value2 = 0.0;
        self.lookback_length = self.params.min_period / 2;
        self.count = 0;
        self.last_output = UNAVAILABLE;
    }

    /// Processes one sample and reports invalid input or arithmetic.
    pub fn try_update(&mut self, sample: f64) -> Result<AdaptiveOutput, String> {
        if sample.is_nan() {
            return Ok(UNAVAILABLE);
        }
        if !sample.is_finite() {
            return Err("sample must be finite or NaN".into());
        }
        let candidate = self.cycle.prepare(sample)?;
        let dominant_cycle = candidate.dominant_cycle;
        let history = self.cycle.candidate_history();
        let lookback_length = (dominant_cycle / 2.0 - 1.0) as usize + 1;
        let mut up = 0.0;
        let mut down = 0.0;
        for j in 0..lookback_length {
            let (newer, older) = (history[j], history[j + 1]);
            if newer > older {
                up += newer - older;
            } else if newer < older {
                down += older - newer;
            }
        }
        let denominator = up + down;
        let ratio = if denominator != 0.0 {
            up / denominator
        } else {
            self.ratio
        };
        // The previous ratio was computed with that bar's own lookback.
        let value = if denominator != 0.0 && self.denominator != 0.0 {
            self.cycle
                .smooth(ratio, self.ratio, self.value1, self.value2)
        } else {
            self.value1
        };
        if !denominator.is_finite() || !ratio.is_finite() || !value.is_finite() {
            return Err("adaptive RSI arithmetic overflowed".into());
        }

        self.cycle.commit(sample, candidate);
        self.denominator = denominator;
        self.ratio = ratio;
        // Advance both output lags even when zero movement holds the value.
        self.value2 = self.value1;
        self.value1 = value;
        self.lookback_length = lookback_length;
        self.count += 1;
        if self.is_primed() {
            self.last_output = AdaptiveOutput {
                value,
                dominant_cycle,
                lookback_length: lookback_length as f64,
            };
        }
        Ok(self.last_output)
    }

    /// Processes one sample, panicking on invalid input or arithmetic.
    pub fn update(&mut self, sample: f64) -> AdaptiveOutput {
        self.try_update(sample).expect("invalid ADARSI update")
    }

    fn update_entity(&mut self, time: i64, sample: f64) -> Output {
        let result = self.update(sample);
        vec![
            Box::new(Scalar::new(time, result.value)),
            Box::new(Scalar::new(time, result.dominant_cycle)),
            Box::new(Scalar::new(time, result.lookback_length)),
        ]
    }
}

impl Indicator for AdaptiveRelativeStrengthIndex {
    fn is_primed(&self) -> bool {
        self.count >= self.required
    }

    fn metadata(&self) -> Metadata {
        self.meta.clone()
    }

    fn update_scalar(&mut self, sample: &Scalar) -> Output {
        self.update_entity(sample.time, sample.value)
    }

    fn update_bar(&mut self, sample: &Bar) -> Output {
        self.update_entity(sample.time, (self.bar_func)(sample))
    }

    fn update_quote(&mut self, sample: &Quote) -> Output {
        self.update_entity(sample.time, (self.quote_func)(sample))
    }

    fn update_trade(&mut self, sample: &Trade) -> Output {
        self.update_entity(sample.time, (self.trade_func)(sample))
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::indicators::core::outputs::shape::Shape;
    use crate::indicators::john_ehlers::adaptive_relative_strength_index::testdata::{
        testdata::{test_high, test_input, test_low, test_open},
        *,
    };

    fn assert_output(actual: AdaptiveOutput, expected: [f64; 3], index: usize) {
        let values = [actual.value, actual.dominant_cycle, actual.lookback_length];
        for (i, (value, target)) in values.into_iter().zip(expected).enumerate() {
            if target.is_nan() {
                assert!(
                    value.is_nan(),
                    "bar {index}, output {i}: got {value}, want NaN"
                );
            } else if i == 2 {
                assert_eq!(value, target, "bar {index}: incorrect lookback");
            } else {
                let tolerance = 1e-13 * target.abs().max(1.0);
                assert!(
                    (value - target).abs() <= tolerance,
                    "bar {index}, output {i}: got {value}, want {target}"
                );
            }
        }
    }

    #[test]
    fn adaptive_relative_strength_index_reference_cases() {
        type Case = (
            (usize, usize, usize, f64, f64),
            fn() -> Vec<f64>,
            fn() -> Vec<f64>,
            fn() -> Vec<f64>,
        );
        let cases: [Case; 12] = [
            (
                (10, 48, 3, 48.0, 10.0),
                expected_p010_p148_a3_hp48_lp10_value,
                expected_p010_p148_a3_hp48_lp10_dominant_cycle,
                expected_p010_p148_a3_hp48_lp10_lookback_length,
            ),
            (
                (10, 48, 0, 48.0, 10.0),
                expected_p010_p148_a0_hp48_lp10_value,
                expected_p010_p148_a0_hp48_lp10_dominant_cycle,
                expected_p010_p148_a0_hp48_lp10_lookback_length,
            ),
            (
                (10, 48, 2, 48.0, 10.0),
                expected_p010_p148_a2_hp48_lp10_value,
                expected_p010_p148_a2_hp48_lp10_dominant_cycle,
                expected_p010_p148_a2_hp48_lp10_lookback_length,
            ),
            (
                (10, 48, 5, 48.0, 10.0),
                expected_p010_p148_a5_hp48_lp10_value,
                expected_p010_p148_a5_hp48_lp10_dominant_cycle,
                expected_p010_p148_a5_hp48_lp10_lookback_length,
            ),
            (
                (10, 48, 20, 48.0, 10.0),
                expected_p010_p148_a20_hp48_lp10_value,
                expected_p010_p148_a20_hp48_lp10_dominant_cycle,
                expected_p010_p148_a20_hp48_lp10_lookback_length,
            ),
            (
                (10, 48, 100, 48.0, 10.0),
                expected_p010_p148_a100_hp48_lp10_value,
                expected_p010_p148_a100_hp48_lp10_dominant_cycle,
                expected_p010_p148_a100_hp48_lp10_lookback_length,
            ),
            (
                (10, 48, 3, 48.0, 10.5),
                expected_p010_p148_a3_hp48_lp10_5_value,
                expected_p010_p148_a3_hp48_lp10_5_dominant_cycle,
                expected_p010_p148_a3_hp48_lp10_5_lookback_length,
            ),
            (
                (10, 48, 3, 80.0, 20.0),
                expected_p010_p148_a3_hp80_lp20_value,
                expected_p010_p148_a3_hp80_lp20_dominant_cycle,
                expected_p010_p148_a3_hp80_lp20_lookback_length,
            ),
            (
                (6, 24, 3, 24.0, 6.0),
                expected_p06_p124_a3_hp24_lp6_value,
                expected_p06_p124_a3_hp24_lp6_dominant_cycle,
                expected_p06_p124_a3_hp24_lp6_lookback_length,
            ),
            (
                (20, 20, 3, 48.0, 10.0),
                expected_p020_p120_a3_hp48_lp10_value,
                expected_p020_p120_a3_hp48_lp10_dominant_cycle,
                expected_p020_p120_a3_hp48_lp10_lookback_length,
            ),
            (
                (10, 48, 204, 48.0, 10.0),
                expected_p010_p148_a204_hp48_lp10_value,
                expected_p010_p148_a204_hp48_lp10_dominant_cycle,
                expected_p010_p148_a204_hp48_lp10_lookback_length,
            ),
            (
                (24, 60, 3, 60.0, 12.0),
                expected_p024_p160_a3_hp60_lp12_value,
                expected_p024_p160_a3_hp60_lp12_dominant_cycle,
                expected_p024_p160_a3_hp60_lp12_lookback_length,
            ),
        ];
        let input = test_input();
        for (
            (min_period, max_period, averaging_length, highpass_period, smoothing_period),
            value,
            cycle,
            lookback,
        ) in cases
        {
            let params = AdaptiveRelativeStrengthIndexParams {
                min_period,
                max_period,
                averaging_length,
                highpass_period,
                smoothing_period,
                ..Default::default()
            };
            let mut indicator = AdaptiveRelativeStrengthIndex::new(&params).unwrap();
            assert!(!indicator.is_primed());
            let (values, cycles, lookbacks) = (value(), cycle(), lookback());
            assert_eq!(
                [values.len(), cycles.len(), lookbacks.len()],
                [input.len(); 3]
            );
            for (i, &sample) in input.iter().enumerate() {
                assert_output(
                    indicator.update(sample),
                    [values[i], cycles[i], lookbacks[i]],
                    i,
                );
                assert_eq!(indicator.is_primed(), !values[i].is_nan());
            }
            assert_eq!(indicator.samples_seen(), 252);
        }
    }

    #[test]
    fn adaptive_relative_strength_index_reset_and_rejected_observations() {
        let mut indicator = AdaptiveRelativeStrengthIndex::new_default().unwrap();
        assert_eq!(indicator.warmup_bars(), 50);
        let input = test_input();
        let values = expected_p010_p148_a3_hp48_lp10_value();
        let cycles = expected_p010_p148_a3_hp48_lp10_dominant_cycle();
        let lookbacks = expected_p010_p148_a3_hp48_lp10_lookback_length();
        let initial_state = indicator.state();
        for _ in 0..2 {
            for (i, &sample) in input.iter().enumerate() {
                let before = indicator.output();
                let state = indicator.state();
                assert_output(indicator.update(f64::NAN), [f64::NAN; 3], i);
                assert!(indicator.try_update(f64::INFINITY).is_err());
                assert!(indicator.try_update(-1e308).is_err());
                assert_output(
                    indicator.output(),
                    [before.value, before.dominant_cycle, before.lookback_length],
                    i,
                );
                assert_eq!(indicator.samples_seen(), i);
                assert_eq!(indicator.state(), state);
                assert_output(
                    indicator.update(sample),
                    [values[i], cycles[i], lookbacks[i]],
                    i,
                );
            }
            indicator.reset();
            assert!(!indicator.is_primed());
            assert_eq!(indicator.state(), initial_state);
        }
        for _ in 0..51 {
            indicator.update(0.0);
        }
        assert_output(indicator.output(), [0.0, 10.0, 5.0], 50);
    }

    #[test]
    fn adaptive_relative_strength_index_smoothing_guard_and_diagnostics() {
        let mut indicator = AdaptiveRelativeStrengthIndex::new_default().unwrap();
        indicator.update(0.0);
        assert!(!indicator.state().cycle.has_cycle);
        indicator.update(1.0);
        let first = indicator.state();
        assert!(first.denominator > 0.0);
        assert_eq!(first.raw_ratio, 1.0);
        assert_eq!(first.value, 0.0);
        indicator.update(2.0);
        assert!(indicator.state().value > 0.0);
        for sample in test_input() {
            indicator.update(sample);
        }
        let mut state = indicator.state();
        assert!(state.cycle.has_cycle);
        assert_eq!(
            state.lookback_length as f64,
            indicator.output().lookback_length
        );
        state.cycle.correlations[0] = 10.0;
        state.cycle.smoothed_power[0] = -1.0;
        state.cycle.normalized_power[0] = -1.0;
        let current = indicator.state().cycle;
        assert_ne!(current.correlations[0], 10.0);
        assert!(current.smoothed_power[0] >= 0.0);
        assert!(current.normalized_power[0] >= 0.0);
        assert_eq!(first.cycle.smoothed_power[0], 0.0);
    }

    #[test]
    fn adaptive_relative_strength_index_metadata_and_routing() {
        let cases = [
            (None, None, None, ""),
            (Some(BarComponent::Open), None, None, ", o"),
            (None, Some(QuoteComponent::Bid), None, ", b"),
            (None, None, Some(TradeComponent::Volume), ", v"),
            (
                Some(BarComponent::Open),
                Some(QuoteComponent::Bid),
                None,
                ", o, b",
            ),
            (
                Some(BarComponent::Open),
                None,
                Some(TradeComponent::Volume),
                ", o, v",
            ),
            (
                None,
                Some(QuoteComponent::Bid),
                Some(TradeComponent::Volume),
                ", b, v",
            ),
        ];
        for (bar_component, quote_component, trade_component, suffix) in cases {
            let params = AdaptiveRelativeStrengthIndexParams {
                smoothing_period: 10.5,
                bar_component,
                quote_component,
                trade_component,
                ..Default::default()
            };
            let meta = AdaptiveRelativeStrengthIndex::new(&params)
                .unwrap()
                .metadata();
            let arguments = format!("(10, 48, 3, 48, 10.5{suffix})");
            assert_eq!(meta.identifier, Identifier::AdaptiveRelativeStrengthIndex);
            assert_eq!(meta.mnemonic, format!("adarsi{arguments}"));
            assert_eq!(meta.outputs.len(), 3);
            for (i, prefix) in ["adarsi", "adarsi-dc", "adarsi-lb"].into_iter().enumerate() {
                let output = &meta.outputs[i];
                assert_eq!(output.shape, Shape::Scalar);
                assert_eq!(output.kind, i as i32 + 1);
                assert_eq!(output.mnemonic, format!("{prefix}{arguments}"));
            }
        }

        let params = AdaptiveRelativeStrengthIndexParams {
            bar_component: Some(BarComponent::Open),
            quote_component: Some(QuoteComponent::Bid),
            trade_component: Some(TradeComponent::Volume),
            ..Default::default()
        };
        let mut indicator = AdaptiveRelativeStrengthIndex::new(&params).unwrap();
        let mut control = AdaptiveRelativeStrengthIndex::new_default().unwrap();
        let time = 123;
        let (open, high, low) = (test_open(), test_high(), test_low());
        for (i, sample) in test_input().into_iter().enumerate() {
            let result = match i % 4 {
                0 => indicator.update_bar(&Bar::new(time, open[i], high[i], low[i], sample, 0.0)),
                1 => indicator.update_quote(&Quote::new(time, sample, sample + 2.0, 0.0, 0.0)),
                2 => indicator.update_trade(&Trade::new(time, -sample, sample)),
                _ => indicator.update_scalar(&Scalar::new(time, sample)),
            };
            assert_eq!(result.len(), 3);
            let component = |i: usize| {
                let scalar = result[i].downcast_ref::<Scalar>().unwrap();
                assert_eq!(scalar.time, time);
                scalar.value
            };
            let target = control.update(if i % 4 == 0 { open[i] } else { sample });
            assert_output(
                AdaptiveOutput {
                    value: component(0),
                    dominant_cycle: component(1),
                    lookback_length: component(2),
                },
                [target.value, target.dominant_cycle, target.lookback_length],
                i,
            );
        }
    }
}
