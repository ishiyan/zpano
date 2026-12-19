//! Streaming FARSI from Ehlers' Cycle Analytics for Traders, listings 11-1 and 15-1.

use std::f64::consts::{PI, SQRT_2};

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

const DFT_LAG_START: usize = 3;
const UNAVAILABLE: FisherOutput = FisherOutput {
    value: f64::NAN,
    dominant_cycle: f64::NAN,
    lookback_length: f64::NAN,
};

/// The three output kinds in their stream order.
#[repr(u8)]
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum FisherAdaptiveRelativeStrengthIndexOutput {
    /// The Fisher-transformed adaptive RSI.
    Value = 1,
    /// The dominant cycle estimate in bars.
    DominantCycle,
    /// The number of changes used for the adaptive RSI.
    LookbackLength,
}

/// The three values published on a single update.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct FisherOutput {
    pub value: f64,
    pub dominant_cycle: f64,
    pub lookback_length: f64,
}

/// Configuration for Ehlers' Fisher Adaptive Relative Strength Index (FARSI).
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct FisherAdaptiveRelativeStrengthIndexParams {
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

impl Default for FisherAdaptiveRelativeStrengthIndexParams {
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

/// Returns the configured FARSI mnemonic.
pub fn mnemonic(params: &FisherAdaptiveRelativeStrengthIndexParams) -> String {
    let suffix = component_triple_mnemonic(
        params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT),
        params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT),
        params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT),
    );
    format!(
        "farsi({}, {}, {}, {}, {}{suffix})",
        params.min_period,
        params.max_period,
        params.averaging_length,
        params.highpass_period,
        params.smoothing_period,
    )
}

fn zero_buffer(length: usize) -> Result<Vec<f64>, String> {
    let mut values = Vec::new();
    values
        .try_reserve_exact(length)
        .map_err(|error| error.to_string())?;
    values.resize(length, 0.0);
    Ok(values)
}

/// Applies a Fisher transform to the roofed, half-cycle adaptive RSI.
pub struct FisherAdaptiveRelativeStrengthIndex {
    params: FisherAdaptiveRelativeStrengthIndexParams,
    required: usize,
    meta: Metadata,
    bar_func: fn(&Bar) -> f64,
    quote_func: fn(&Quote) -> f64,
    trade_func: fn(&Trade) -> f64,
    highpass0: f64,
    highpass1: f64,
    highpass2: f64,
    smoother1: f64,
    smoother2: f64,
    smoother3: f64,
    lag_span: usize,
    cosines: Vec<f64>,
    sines: Vec<f64>,
    history: Vec<f64>,
    next_history: Vec<f64>,
    correlations: Vec<f64>,
    next_correlations: Vec<f64>,
    power: Vec<f64>,
    next_power: Vec<f64>,
    price1: f64,
    price2: f64,
    high1: f64,
    high2: f64,
    maximum: f64,
    dominant_cycle: f64,
    ratio: f64,
    denominator: f64,
    base1: f64,
    base2: f64,
    count: usize,
    last_output: FisherOutput,
}

impl FisherAdaptiveRelativeStrengthIndex {
    /// Creates FARSI with the supplied parameters.
    pub fn new(params: &FisherAdaptiveRelativeStrengthIndexParams) -> Result<Self, String> {
        let (minimum, maximum, averaging) = (
            params.min_period,
            params.max_period,
            params.averaging_length,
        );
        if minimum < 6 || maximum < minimum {
            return Err("require maxPeriod >= minPeriod >= 6".into());
        }
        if averaging == 1 {
            return Err("averagingLength must be zero or >= 2".into());
        }
        if !params.highpass_period.is_finite() || params.highpass_period < 5.0 {
            return Err("highpassPeriod must be finite and >= 5".into());
        }
        if !params.smoothing_period.is_finite() || params.smoothing_period < 2.0 {
            return Err("smoothingPeriod must be finite and >= 2".into());
        }
        let window = if averaging == 0 { maximum } else { averaging };
        let max_float_elements = isize::MAX as usize / size_of::<f64>();
        if maximum > max_float_elements - 2 || window > max_float_elements - maximum {
            return Err("FARSI history size is too large".into());
        }
        let required = (maximum + window).max(maximum / 2 + 2);
        let capacity = required.max(maximum + 2);
        let bin_count = maximum - minimum + 1;
        let lag_span = maximum - DFT_LAG_START + 1;
        if bin_count > max_float_elements / lag_span {
            return Err("FARSI periodogram size is too large".into());
        }

        let highpass_angle = (2.0 * PI) / (SQRT_2 * params.highpass_period);
        let cosine = highpass_angle.cos();
        let alpha = (cosine + highpass_angle.sin() - 1.0) / cosine;
        let pole = 1.0 - alpha;
        let smoothing_angle = (SQRT_2 * PI) / params.smoothing_period;
        let decay = (-smoothing_angle).exp();
        let smoother2 = 2.0 * decay * smoothing_angle.cos();
        let smoother3 = -decay * decay;
        let smoother1 = 1.0 - smoother2 - smoother3;
        if !(pole > 0.0 && pole < 1.0 && decay > 0.0 && decay < 1.0 && smoother1 > 0.0) {
            return Err("filter periods must yield stable coefficients".into());
        }

        let coefficient_count = bin_count * lag_span;
        let mut cosines = Vec::new();
        let mut sines = Vec::new();
        cosines
            .try_reserve_exact(coefficient_count)
            .map_err(|error| error.to_string())?;
        sines
            .try_reserve_exact(coefficient_count)
            .map_err(|error| error.to_string())?;
        for period in minimum..=maximum {
            for lag in DFT_LAG_START..=maximum {
                let angle = (2.0 * PI) * lag as f64 / period as f64;
                cosines.push(angle.cos());
                sines.push(angle.sin());
            }
        }

        let text = mnemonic(params);
        let description = format!("Fisher Adaptive Relative Strength Index (FARSI) {text}");
        let suffix = &text["farsi".len()..];
        let meta = build_metadata(
            Identifier::FisherAdaptiveRelativeStrengthIndex,
            &text,
            &description,
            &[
                OutputText {
                    mnemonic: text.clone(),
                    description: description.clone(),
                },
                OutputText {
                    mnemonic: format!("farsi-dc{suffix}"),
                    description: "Dominant cycle in bars".into(),
                },
                OutputText {
                    mnemonic: format!("farsi-lb{suffix}"),
                    description: "RSI lookback length in bars".into(),
                },
            ],
        );
        Ok(Self {
            params: *params,
            required,
            meta,
            bar_func: bar_component_value(params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT)),
            quote_func: quote_component_value(
                params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT),
            ),
            trade_func: trade_component_value(
                params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT),
            ),
            highpass0: (1.0 - alpha / 2.0) * (1.0 - alpha / 2.0),
            highpass1: 2.0 * pole,
            highpass2: pole * pole,
            smoother1,
            smoother2,
            smoother3,
            lag_span,
            cosines,
            sines,
            history: zero_buffer(capacity)?,
            next_history: zero_buffer(capacity)?,
            correlations: zero_buffer(maximum + 1)?,
            next_correlations: zero_buffer(maximum + 1)?,
            power: zero_buffer(bin_count)?,
            next_power: zero_buffer(bin_count)?,
            price1: 0.0,
            price2: 0.0,
            high1: 0.0,
            high2: 0.0,
            maximum: 0.0,
            dominant_cycle: minimum as f64,
            ratio: 0.0,
            denominator: 0.0,
            base1: 0.0,
            base2: 0.0,
            count: 0,
            last_output: UNAVAILABLE,
        })
    }

    /// Creates FARSI with the reference defaults.
    pub fn new_default() -> Result<Self, String> {
        Self::new(&FisherAdaptiveRelativeStrengthIndexParams::default())
    }

    /// Returns a copy of the configuration.
    pub fn parameters(&self) -> FisherAdaptiveRelativeStrengthIndexParams {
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
    pub fn output(&self) -> FisherOutput {
        self.last_output
    }

    /// Restores zero prehistory while retaining the configuration.
    pub fn reset(&mut self) {
        self.history.fill(0.0);
        self.correlations.fill(0.0);
        self.power.fill(0.0);
        self.price1 = 0.0;
        self.price2 = 0.0;
        self.high1 = 0.0;
        self.high2 = 0.0;
        self.maximum = 0.0;
        self.dominant_cycle = self.params.min_period as f64;
        self.ratio = 0.0;
        self.denominator = 0.0;
        self.base1 = 0.0;
        self.base2 = 0.0;
        self.count = 0;
        self.last_output = UNAVAILABLE;
    }

    /// Processes one sample and reports invalid input or arithmetic.
    pub fn try_update(&mut self, sample: f64) -> Result<FisherOutput, String> {
        if sample.is_nan() {
            return Ok(UNAVAILABLE);
        }
        if !sample.is_finite() {
            return Err("sample must be finite or NaN".into());
        }
        let high = self.highpass0 * (sample - 2.0 * self.price1 + self.price2)
            + self.highpass1 * self.high1
            - self.highpass2 * self.high2;
        let filtered = self.smoother1 * (high + self.high1) / 2.0
            + self.smoother2 * self.history[0]
            + self.smoother3 * self.history[1];
        if !high.is_finite() || !filtered.is_finite() {
            return Err("roofing arithmetic overflowed".into());
        }
        self.next_history[0] = filtered;
        self.next_history[1..].copy_from_slice(&self.history[..self.history.len() - 1]);

        let (maximum, dominant_cycle) = self.estimate_cycle()?;
        let lookback_length = (dominant_cycle / 2.0 - 1.0) as usize + 1;
        let mut up = 0.0;
        let mut down = 0.0;
        for j in 0..lookback_length {
            let (newer, older) = (self.next_history[j], self.next_history[j + 1]);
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
        let base = if denominator != 0.0 && self.denominator != 0.0 {
            self.smoother1 * (ratio + self.ratio) / 2.0
                + self.smoother2 * self.base1
                + self.smoother3 * self.base2
        } else {
            self.base1
        };
        let amplified = 1.5 * (2.0 * (base - 0.5));
        if !denominator.is_finite()
            || !ratio.is_finite()
            || !base.is_finite()
            || !amplified.is_finite()
        {
            return Err("adaptive RSI arithmetic overflowed".into());
        }
        let clipped = amplified.clamp(-0.999, 0.999);
        let value = 0.5 * ((1.0 + clipped) / (1.0 - clipped)).ln();
        if !value.is_finite() {
            return Err("Fisher transform arithmetic overflowed".into());
        }

        // Scratch buffers become visible only after every stage succeeds.
        std::mem::swap(&mut self.history, &mut self.next_history);
        std::mem::swap(&mut self.correlations, &mut self.next_correlations);
        std::mem::swap(&mut self.power, &mut self.next_power);
        self.price2 = self.price1;
        self.price1 = sample;
        self.high2 = self.high1;
        self.high1 = high;
        self.maximum = maximum;
        self.dominant_cycle = dominant_cycle;
        self.denominator = denominator;
        self.ratio = ratio;
        self.base2 = self.base1;
        self.base1 = base;
        self.count += 1;
        if self.is_primed() {
            self.last_output = FisherOutput {
                value,
                dominant_cycle,
                lookback_length: lookback_length as f64,
            };
        }
        Ok(self.last_output)
    }

    fn estimate_cycle(&mut self) -> Result<(f64, f64), String> {
        for (lag, correlation) in self.next_correlations.iter_mut().enumerate() {
            let length = if self.params.averaging_length == 0 {
                lag
            } else {
                self.params.averaging_length
            };
            let (mut sx, mut sy, mut sxx, mut sxy, mut syy) = (0.0, 0.0, 0.0, 0.0, 0.0);
            for j in 0..length {
                let (x, y) = (self.next_history[j], self.next_history[lag + j]);
                sx += x;
                sy += y;
                sxx += x * x;
                sxy += x * y;
                syy += y * y;
            }
            let window = length as f64;
            let denominator = (window * sxx - sx * sx) * (window * syy - sy * sy);
            if ![sx, sy, sxx, sxy, syy, denominator]
                .into_iter()
                .all(f64::is_finite)
            {
                return Err("Pearson arithmetic overflowed".into());
            }
            *correlation = if denominator > 0.0 {
                (window * sxy - sx * sy) / denominator.sqrt()
            } else {
                self.correlations[lag]
            };
            if !correlation.is_finite() {
                return Err("Pearson correlation overflowed".into());
            }
        }

        let mut maximum = 0.991 * self.maximum;
        for (i, power) in self.next_power.iter_mut().enumerate() {
            let (mut cosine_part, mut sine_part) = (0.0, 0.0);
            for j in 0..self.lag_span {
                let correlation = self.next_correlations[DFT_LAG_START + j];
                cosine_part += correlation * self.cosines[i * self.lag_span + j];
                sine_part += correlation * self.sines[i * self.lag_span + j];
            }
            let squared_sum = cosine_part * cosine_part + sine_part * sine_part;
            *power = 0.2 * squared_sum * squared_sum + 0.8 * self.power[i];
            if !power.is_finite() {
                return Err("periodogram arithmetic overflowed".into());
            }
            maximum = maximum.max(*power);
        }

        let (mut weight, mut weighted_period) = (0.0, 0.0);
        if maximum != 0.0 {
            for (i, power) in self.next_power.iter().enumerate() {
                let normalized = power / maximum;
                if normalized >= 0.5 {
                    weighted_period += (self.params.min_period + i) as f64 * normalized;
                    weight += normalized;
                }
            }
        }
        let dominant_cycle = if weight != 0.0 {
            weighted_period / weight
        } else {
            self.dominant_cycle
        };
        if !dominant_cycle.is_finite() {
            return Err("dominant period arithmetic overflowed".into());
        }
        Ok((
            maximum,
            dominant_cycle.clamp(self.params.min_period as f64, self.params.max_period as f64),
        ))
    }

    /// Processes one sample, panicking on invalid input or arithmetic.
    pub fn update(&mut self, sample: f64) -> FisherOutput {
        self.try_update(sample).expect("invalid FARSI update")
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

impl Indicator for FisherAdaptiveRelativeStrengthIndex {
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
    use crate::indicators::john_ehlers::fisher_adaptive_relative_strength_index::testdata::{
        testdata::test_input, *,
    };

    fn assert_output(actual: FisherOutput, expected: [f64; 3], index: usize) {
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
    fn fisher_adaptive_relative_strength_index_reference_cases() {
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
            let params = FisherAdaptiveRelativeStrengthIndexParams {
                min_period,
                max_period,
                averaging_length,
                highpass_period,
                smoothing_period,
                ..Default::default()
            };
            let mut indicator = FisherAdaptiveRelativeStrengthIndex::new(&params).unwrap();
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
    fn fisher_adaptive_relative_strength_index_reset_and_rejected_observations() {
        let mut indicator = FisherAdaptiveRelativeStrengthIndex::new_default().unwrap();
        assert_eq!(indicator.warmup_bars(), 50);
        let input = test_input();
        let values = expected_p010_p148_a3_hp48_lp10_value();
        let cycles = expected_p010_p148_a3_hp48_lp10_dominant_cycle();
        let lookbacks = expected_p010_p148_a3_hp48_lp10_lookback_length();
        for _ in 0..2 {
            for (i, &sample) in input.iter().enumerate() {
                let before = indicator.output();
                assert_output(indicator.update(f64::NAN), [f64::NAN; 3], i);
                assert!(indicator.try_update(f64::INFINITY).is_err());
                assert!(indicator.try_update(-1e308).is_err());
                assert_output(
                    indicator.output(),
                    [before.value, before.dominant_cycle, before.lookback_length],
                    i,
                );
                assert_eq!(indicator.samples_seen(), i);
                assert_output(
                    indicator.update(sample),
                    [values[i], cycles[i], lookbacks[i]],
                    i,
                );
            }
            indicator.reset();
            assert!(!indicator.is_primed());
        }
        for _ in 0..51 {
            indicator.update(0.0);
        }
        assert_output(indicator.output(), [-0.5 * 1999_f64.ln(), 10.0, 5.0], 50);
    }

    #[test]
    fn fisher_adaptive_relative_strength_index_metadata_and_routing() {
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
            let params = FisherAdaptiveRelativeStrengthIndexParams {
                smoothing_period: 10.5,
                bar_component,
                quote_component,
                trade_component,
                ..Default::default()
            };
            let meta = FisherAdaptiveRelativeStrengthIndex::new(&params)
                .unwrap()
                .metadata();
            let arguments = format!("(10, 48, 3, 48, 10.5{suffix})");
            assert_eq!(
                meta.identifier,
                Identifier::FisherAdaptiveRelativeStrengthIndex
            );
            assert_eq!(meta.mnemonic, format!("farsi{arguments}"));
            assert_eq!(meta.outputs.len(), 3);
            for (i, prefix) in ["farsi", "farsi-dc", "farsi-lb"].into_iter().enumerate() {
                let output = &meta.outputs[i];
                assert_eq!(output.shape, Shape::Scalar);
                assert_eq!(output.kind, i as i32 + 1);
                assert_eq!(output.mnemonic, format!("{prefix}{arguments}"));
            }
        }

        let params = FisherAdaptiveRelativeStrengthIndexParams {
            bar_component: Some(BarComponent::Open),
            quote_component: Some(QuoteComponent::Bid),
            trade_component: Some(TradeComponent::Volume),
            ..Default::default()
        };
        let mut indicator = FisherAdaptiveRelativeStrengthIndex::new(&params).unwrap();
        let mut control = FisherAdaptiveRelativeStrengthIndex::new_default().unwrap();
        let time = 123;
        for (i, sample) in test_input().into_iter().enumerate() {
            let result = match i % 4 {
                0 => indicator.update_bar(&Bar::new(time, sample, sample, -sample, -sample, 0.0)),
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
            let target = control.update(sample);
            assert_output(
                FisherOutput {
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
