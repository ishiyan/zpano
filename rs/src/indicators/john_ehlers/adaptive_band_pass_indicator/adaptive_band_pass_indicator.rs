//! Streaming ADABPI from Ehlers' Cycle Analytics for Traders, Listing 11-4.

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

pub use crate::indicators::john_ehlers::roofed_autocorrelation::CycleState;
use crate::indicators::john_ehlers::roofed_autocorrelation::RoofedAutocorrelation;

const PERIODOGRAM_DECAY: f64 = 0.995;
const TUNING_FACTOR: f64 = 0.9;
const PEAK_DECAY: f64 = 0.991;
const LEAD_PEAK_DECAY: f64 = 0.93;
const LEAD_GAIN: f64 = 1.3;
const LEAD_SCALE: f64 = 0.7;
const TWO_PI: f64 = std::f64::consts::TAU;

const UNAVAILABLE: BandPassOutput = BandPassOutput {
    signal: f64::NAN,
    trigger: f64::NAN,
    dominant_cycle: f64::NAN,
    tuned_period: f64::NAN,
};

/// The four output kinds in their stream order.
#[repr(u8)]
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum AdaptiveBandPassIndicatorOutput {
    Signal = 1,
    Trigger,
    DominantCycle,
    TunedPeriod,
}

/// The four values published on a single update.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct BandPassOutput {
    pub signal: f64,
    pub trigger: f64,
    pub dominant_cycle: f64,
    pub tuned_period: f64,
}

/// Configuration for Ehlers' Adaptive Band-Pass Indicator (ADABPI).
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct AdaptiveBandPassIndicatorParams {
    /// Shortest trial cycle in bars, at least six.
    pub min_period: usize,
    /// Longest trial cycle in bars, at least min_period.
    pub max_period: usize,
    /// Pearson window length, at least two or zero to use the lag.
    pub averaging_length: usize,
    /// High-pass cutoff in bars, at least five.
    pub highpass_period: f64,
    /// Roofing SuperSmoother cutoff in bars, at least two.
    pub smoothing_period: f64,
    /// Fractional resonator bandwidth.
    pub bandwidth: f64,
    /// Bar input component, defaulting to Close.
    pub bar_component: Option<BarComponent>,
    /// Quote input component, defaulting to Mid.
    pub quote_component: Option<QuoteComponent>,
    /// Trade input component, defaulting to Price.
    pub trade_component: Option<TradeComponent>,
}

impl Default for AdaptiveBandPassIndicatorParams {
    fn default() -> Self {
        Self {
            min_period: 10,
            max_period: 48,
            averaging_length: 3,
            highpass_period: 48.0,
            smoothing_period: 10.0,
            bandwidth: 0.3,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Returns the configured ADABPI mnemonic.
pub fn mnemonic(params: &AdaptiveBandPassIndicatorParams) -> String {
    let suffix = component_triple_mnemonic(
        params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT),
        params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT),
        params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT),
    );
    format!(
        "adabpi({}, {}, {}, {}, {}, {}{suffix})",
        params.min_period,
        params.max_period,
        params.averaging_length,
        params.highpass_period,
        params.smoothing_period,
        params.bandwidth,
    )
}

/// Committed diagnostics, including during warmup.
#[derive(Debug, Clone, PartialEq)]
pub struct BandPassState {
    pub cycle: CycleState,
    pub band_pass: f64,
    pub peak: f64,
    pub signal: f64,
    pub trigger: f64,
    pub tuned_period: f64,
    pub lead: f64,
    pub lead_peak: f64,
    pub lead_signal: f64,
}

/// Tunes a band-pass resonator to the estimated dominant cycle.
pub struct AdaptiveBandPassIndicator {
    params: AdaptiveBandPassIndicatorParams,
    required: usize,
    meta: Metadata,
    bar_func: fn(&Bar) -> f64,
    quote_func: fn(&Quote) -> f64,
    trade_func: fn(&Trade) -> f64,
    cycle: RoofedAutocorrelation,
    band_pass1: f64,
    band_pass2: f64,
    signal1: f64,
    signal2: f64,
    signal3: f64,
    peak: f64,
    trigger: f64,
    tuned_period: f64,
    lead: f64,
    lead_peak: f64,
    lead_signal: f64,
    count: usize,
    last_output: BandPassOutput,
}

fn band_pass_alpha(bandwidth: f64, tuned_period: f64) -> f64 {
    let gamma = 1.0 / (TWO_PI * bandwidth / tuned_period).cos();
    gamma - (gamma * gamma - 1.0).sqrt()
}

impl AdaptiveBandPassIndicator {
    /// Creates ADABPI with the supplied parameters.
    pub fn new(params: &AdaptiveBandPassIndicatorParams) -> Result<Self, String> {
        if !(params.bandwidth > 0.0
            && params.bandwidth < TUNING_FACTOR * params.min_period as f64 / 4.0)
        {
            return Err("bandwidth must satisfy 0 < bandwidth < 0.9 * minPeriod / 4".into());
        }
        for period in [params.min_period, params.max_period] {
            let alpha = band_pass_alpha(params.bandwidth, TUNING_FACTOR * period as f64);
            if !(alpha > 0.0 && alpha < 1.0) {
                return Err("bandwidth must yield resolvable stable band-pass poles".into());
            }
        }
        let cycle = RoofedAutocorrelation::new(
            params.min_period,
            params.max_period,
            params.averaging_length,
            params.highpass_period,
            params.smoothing_period,
            PERIODOGRAM_DECAY,
            "ADABPI",
        )?;
        let text = mnemonic(params);
        let description = format!("Adaptive Band-Pass Indicator (ADABPI) {text}");
        let suffix = &text["adabpi".len()..];
        let meta = build_metadata(
            Identifier::AdaptiveBandPassIndicator,
            &text,
            &description,
            &[
                OutputText {
                    mnemonic: text.clone(),
                    description: description.clone(),
                },
                OutputText {
                    mnemonic: format!("adabpi-trig{suffix}"),
                    description: "Delayed signal trigger".into(),
                },
                OutputText {
                    mnemonic: format!("adabpi-dc{suffix}"),
                    description: "Dominant cycle in bars".into(),
                },
                OutputText {
                    mnemonic: format!("adabpi-tp{suffix}"),
                    description: "Tuned resonator period in bars".into(),
                },
            ],
        );
        Ok(Self {
            params: *params,
            required: cycle.required.max(4),
            meta,
            bar_func: bar_component_value(params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT)),
            quote_func: quote_component_value(
                params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT),
            ),
            trade_func: trade_component_value(
                params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT),
            ),
            cycle,
            band_pass1: 0.0,
            band_pass2: 0.0,
            signal1: 0.0,
            signal2: 0.0,
            signal3: 0.0,
            peak: 0.0,
            trigger: 0.0,
            tuned_period: TUNING_FACTOR * params.min_period as f64,
            lead: 0.0,
            lead_peak: 0.0,
            lead_signal: 0.0,
            count: 0,
            last_output: UNAVAILABLE,
        })
    }

    /// Creates ADABPI with the reference defaults.
    pub fn new_default() -> Result<Self, String> {
        Self::new(&AdaptiveBandPassIndicatorParams::default())
    }

    /// Returns a copy of the configuration.
    pub fn parameters(&self) -> AdaptiveBandPassIndicatorParams {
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
    pub fn output(&self) -> BandPassOutput {
        self.last_output
    }

    /// Returns a snapshot of the latest committed diagnostics.
    pub fn state(&self) -> BandPassState {
        BandPassState {
            cycle: self.cycle.state(),
            band_pass: self.band_pass1,
            peak: self.peak,
            signal: self.signal1,
            trigger: self.trigger,
            tuned_period: self.tuned_period,
            lead: self.lead,
            lead_peak: self.lead_peak,
            lead_signal: self.lead_signal,
        }
    }

    /// Restores zero prehistory while retaining the configuration.
    pub fn reset(&mut self) {
        self.cycle.reset();
        self.band_pass1 = 0.0;
        self.band_pass2 = 0.0;
        self.signal1 = 0.0;
        self.signal2 = 0.0;
        self.signal3 = 0.0;
        self.peak = 0.0;
        self.trigger = 0.0;
        self.tuned_period = TUNING_FACTOR * self.params.min_period as f64;
        self.lead = 0.0;
        self.lead_peak = 0.0;
        self.lead_signal = 0.0;
        self.count = 0;
        self.last_output = UNAVAILABLE;
    }

    /// Processes one sample and reports invalid input or arithmetic.
    pub fn try_update(&mut self, sample: f64) -> Result<BandPassOutput, String> {
        if sample.is_nan() {
            return Ok(UNAVAILABLE);
        }
        if !sample.is_finite() {
            return Err("sample must be finite or NaN".into());
        }
        let candidate = self.cycle.prepare(sample)?;
        let dominant_cycle = candidate.dominant_cycle;
        let history = self.cycle.candidate_history();
        let tuned_period = TUNING_FACTOR * dominant_cycle;
        let beta = (TWO_PI / tuned_period).cos();
        let alpha = band_pass_alpha(self.params.bandwidth, tuned_period);
        if !(alpha > 0.0 && alpha < 1.0) {
            return Err("adaptive band-pass poles lost numerical resolution".into());
        }

        let mut band_pass = 0.5 * (1.0 - alpha) * (history[0] - history[2])
            + beta * (1.0 + alpha) * self.band_pass1
            - alpha * self.band_pass2;
        if self.count < 2 {
            band_pass = 0.0;
        }
        let peak = (PEAK_DECAY * self.peak).max(band_pass.abs());
        let signal = if peak != 0.0 {
            band_pass / peak
        } else {
            self.signal1
        };
        let trigger = TUNING_FACTOR * self.signal1;
        let lead = LEAD_GAIN * (signal + self.signal1 - self.signal2 - self.signal3) / 4.0;
        let lead_peak = (LEAD_PEAK_DECAY * self.lead_peak).max(lead.abs());
        let lead_signal = if lead_peak != 0.0 {
            LEAD_SCALE * lead / lead_peak
        } else {
            self.lead_signal
        };
        if ![
            band_pass,
            peak,
            signal,
            trigger,
            lead,
            lead_peak,
            lead_signal,
        ]
        .into_iter()
        .all(f64::is_finite)
        {
            return Err("adaptive band-pass arithmetic overflowed".into());
        }

        self.cycle.commit(sample, candidate);
        self.band_pass2 = self.band_pass1;
        self.band_pass1 = band_pass;
        self.signal3 = self.signal2;
        self.signal2 = self.signal1;
        self.signal1 = signal;
        self.peak = peak;
        self.trigger = trigger;
        self.tuned_period = tuned_period;
        self.lead = lead;
        self.lead_peak = lead_peak;
        self.lead_signal = lead_signal;
        self.count += 1;
        if self.is_primed() {
            self.last_output = BandPassOutput {
                signal,
                trigger,
                dominant_cycle,
                tuned_period,
            };
        }
        Ok(self.last_output)
    }

    /// Processes one sample, panicking on invalid input or arithmetic.
    pub fn update(&mut self, sample: f64) -> BandPassOutput {
        self.try_update(sample).expect("invalid ADABPI update")
    }

    fn update_entity(&mut self, time: i64, sample: f64) -> Output {
        let result = self.update(sample);
        vec![
            Box::new(Scalar::new(time, result.signal)),
            Box::new(Scalar::new(time, result.trigger)),
            Box::new(Scalar::new(time, result.dominant_cycle)),
            Box::new(Scalar::new(time, result.tuned_period)),
        ]
    }
}

impl Indicator for AdaptiveBandPassIndicator {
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
    use crate::indicators::john_ehlers::adaptive_band_pass_indicator::testdata::{
        testdata::{test_high, test_input, test_low, test_open},
        *,
    };

    fn output_values(actual: BandPassOutput) -> [f64; 4] {
        [
            actual.signal,
            actual.trigger,
            actual.dominant_cycle,
            actual.tuned_period,
        ]
    }

    fn assert_output(actual: BandPassOutput, expected: [f64; 4], index: usize) {
        for (i, (value, target)) in output_values(actual).into_iter().zip(expected).enumerate() {
            if target.is_nan() {
                assert!(
                    value.is_nan(),
                    "bar {index}, output {i}: got {value}, want NaN"
                );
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
    fn adaptive_band_pass_indicator_reference_cases() {
        type Series = fn() -> Vec<f64>;
        type Case = (
            (usize, usize, usize, f64, f64, f64),
            Series,
            Series,
            Series,
            Series,
        );
        let cases: [Case; 12] = [
            (
                (10, 48, 3, 48.0, 10.0, 0.3),
                expected_p010_p148_a3_hp48_lp10_b0_3_signal,
                expected_p010_p148_a3_hp48_lp10_b0_3_trigger,
                expected_p010_p148_a3_hp48_lp10_b0_3_dominant_cycle,
                expected_p010_p148_a3_hp48_lp10_b0_3_tuned_period,
            ),
            (
                (10, 48, 0, 48.0, 10.0, 0.3),
                expected_p010_p148_a0_hp48_lp10_b0_3_signal,
                expected_p010_p148_a0_hp48_lp10_b0_3_trigger,
                expected_p010_p148_a0_hp48_lp10_b0_3_dominant_cycle,
                expected_p010_p148_a0_hp48_lp10_b0_3_tuned_period,
            ),
            (
                (10, 48, 2, 48.0, 10.0, 0.3),
                expected_p010_p148_a2_hp48_lp10_b0_3_signal,
                expected_p010_p148_a2_hp48_lp10_b0_3_trigger,
                expected_p010_p148_a2_hp48_lp10_b0_3_dominant_cycle,
                expected_p010_p148_a2_hp48_lp10_b0_3_tuned_period,
            ),
            (
                (10, 48, 5, 48.0, 10.0, 0.3),
                expected_p010_p148_a5_hp48_lp10_b0_3_signal,
                expected_p010_p148_a5_hp48_lp10_b0_3_trigger,
                expected_p010_p148_a5_hp48_lp10_b0_3_dominant_cycle,
                expected_p010_p148_a5_hp48_lp10_b0_3_tuned_period,
            ),
            (
                (10, 48, 3, 48.0, 10.0, 0.1),
                expected_p010_p148_a3_hp48_lp10_b0_1_signal,
                expected_p010_p148_a3_hp48_lp10_b0_1_trigger,
                expected_p010_p148_a3_hp48_lp10_b0_1_dominant_cycle,
                expected_p010_p148_a3_hp48_lp10_b0_1_tuned_period,
            ),
            (
                (10, 48, 3, 48.0, 10.0, 0.7),
                expected_p010_p148_a3_hp48_lp10_b0_7_signal,
                expected_p010_p148_a3_hp48_lp10_b0_7_trigger,
                expected_p010_p148_a3_hp48_lp10_b0_7_dominant_cycle,
                expected_p010_p148_a3_hp48_lp10_b0_7_tuned_period,
            ),
            (
                (10, 48, 3, 48.0, 10.5, 0.3),
                expected_p010_p148_a3_hp48_lp10_5_b0_3_signal,
                expected_p010_p148_a3_hp48_lp10_5_b0_3_trigger,
                expected_p010_p148_a3_hp48_lp10_5_b0_3_dominant_cycle,
                expected_p010_p148_a3_hp48_lp10_5_b0_3_tuned_period,
            ),
            (
                (10, 48, 3, 80.0, 20.0, 0.3),
                expected_p010_p148_a3_hp80_lp20_b0_3_signal,
                expected_p010_p148_a3_hp80_lp20_b0_3_trigger,
                expected_p010_p148_a3_hp80_lp20_b0_3_dominant_cycle,
                expected_p010_p148_a3_hp80_lp20_b0_3_tuned_period,
            ),
            (
                (6, 24, 3, 24.0, 6.0, 0.3),
                expected_p06_p124_a3_hp24_lp6_b0_3_signal,
                expected_p06_p124_a3_hp24_lp6_b0_3_trigger,
                expected_p06_p124_a3_hp24_lp6_b0_3_dominant_cycle,
                expected_p06_p124_a3_hp24_lp6_b0_3_tuned_period,
            ),
            (
                (20, 20, 3, 48.0, 10.0, 0.3),
                expected_p020_p120_a3_hp48_lp10_b0_3_signal,
                expected_p020_p120_a3_hp48_lp10_b0_3_trigger,
                expected_p020_p120_a3_hp48_lp10_b0_3_dominant_cycle,
                expected_p020_p120_a3_hp48_lp10_b0_3_tuned_period,
            ),
            (
                (10, 48, 204, 48.0, 10.0, 0.3),
                expected_p010_p148_a204_hp48_lp10_b0_3_signal,
                expected_p010_p148_a204_hp48_lp10_b0_3_trigger,
                expected_p010_p148_a204_hp48_lp10_b0_3_dominant_cycle,
                expected_p010_p148_a204_hp48_lp10_b0_3_tuned_period,
            ),
            (
                (24, 60, 3, 60.0, 12.0, 0.3),
                expected_p024_p160_a3_hp60_lp12_b0_3_signal,
                expected_p024_p160_a3_hp60_lp12_b0_3_trigger,
                expected_p024_p160_a3_hp60_lp12_b0_3_dominant_cycle,
                expected_p024_p160_a3_hp60_lp12_b0_3_tuned_period,
            ),
        ];
        let input = test_input();
        for (
            (
                min_period,
                max_period,
                averaging_length,
                highpass_period,
                smoothing_period,
                bandwidth,
            ),
            signal,
            trigger,
            dominant_cycle,
            tuned_period,
        ) in cases
        {
            let params = AdaptiveBandPassIndicatorParams {
                min_period,
                max_period,
                averaging_length,
                highpass_period,
                smoothing_period,
                bandwidth,
                ..Default::default()
            };
            let mut indicator = AdaptiveBandPassIndicator::new(&params).unwrap();
            let series = [signal(), trigger(), dominant_cycle(), tuned_period()];
            assert!(series.iter().all(|values| values.len() == input.len()));
            for (i, &sample) in input.iter().enumerate() {
                let result = indicator.update(sample);
                assert_output(result, std::array::from_fn(|j| series[j][i]), i);
                assert_eq!(indicator.is_primed(), !series[0][i].is_nan(), "bar {i}");
                if indicator.is_primed() {
                    assert_eq!(result.tuned_period, 0.9 * result.dominant_cycle);
                }
            }
        }
    }

    #[test]
    fn adaptive_band_pass_indicator_state_and_reset() {
        let mut indicator = AdaptiveBandPassIndicator::new_default().unwrap();
        let initial = indicator.state();
        assert_eq!(indicator.warmup_bars(), 50);
        let mut signals = [0.0; 3];
        let mut previous_filtered = 0.0;
        let mut lead_peak: f64 = 0.0;
        let series = [
            expected_p010_p148_a3_hp48_lp10_b0_3_signal(),
            expected_p010_p148_a3_hp48_lp10_b0_3_trigger(),
            expected_p010_p148_a3_hp48_lp10_b0_3_dominant_cycle(),
            expected_p010_p148_a3_hp48_lp10_b0_3_tuned_period(),
        ];
        for (i, sample) in test_input().into_iter().enumerate() {
            if i == 2 || i == 51 {
                let published = indicator.output();
                let state = indicator.state();
                assert_output(indicator.update(f64::NAN), [f64::NAN; 4], i);
                for bad in [f64::INFINITY, -1e308] {
                    assert!(indicator.try_update(bad).is_err(), "accepted {bad}");
                }
                assert_output(indicator.output(), output_values(published), i);
                assert_eq!(indicator.state(), state);
                assert_eq!(indicator.samples_seen(), i);
            }
            assert_output(
                indicator.update(sample),
                std::array::from_fn(|j| series[j][i]),
                i,
            );
            let state = indicator.state();
            if i < 2 {
                assert_eq!(state.band_pass, 0.0);
                assert_eq!(state.signal, 0.0);
                assert_ne!(state.cycle.filtered, previous_filtered);
            }
            assert_eq!(state.trigger, 0.9 * signals[0]);
            let lead = 1.3 * (state.signal + signals[0] - signals[1] - signals[2]) / 4.0;
            lead_peak = (0.93 * lead_peak).max(lead.abs());
            let lead_signal = if lead_peak > 0.0 {
                0.7 * lead / lead_peak
            } else {
                0.0
            };
            assert_eq!(
                (state.lead, state.lead_peak, state.lead_signal),
                (lead, lead_peak, lead_signal)
            );
            previous_filtered = state.cycle.filtered;
            signals = [state.signal, signals[0], signals[1]];
        }
        assert!(indicator.state().cycle.has_cycle);
        indicator.reset();
        assert_eq!(indicator.state(), initial);
        assert_eq!(indicator.samples_seen(), 0);
        assert!(!indicator.is_primed());
        for _ in 0..51 {
            indicator.update(0.0);
        }
        assert_output(indicator.output(), [0.0, 0.0, 10.0, 9.0], 50);
    }

    #[test]
    fn adaptive_band_pass_indicator_metadata_and_routing() {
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
            let params = AdaptiveBandPassIndicatorParams {
                smoothing_period: 10.5,
                bar_component,
                quote_component,
                trade_component,
                ..Default::default()
            };
            let meta = AdaptiveBandPassIndicator::new(&params).unwrap().metadata();
            let arguments = format!("(10, 48, 3, 48, 10.5, 0.3{suffix})");
            assert_eq!(meta.identifier, Identifier::AdaptiveBandPassIndicator);
            assert_eq!(meta.mnemonic, format!("adabpi{arguments}"));
            assert_eq!(meta.outputs.len(), 4);
            for (i, prefix) in ["adabpi", "adabpi-trig", "adabpi-dc", "adabpi-tp"]
                .into_iter()
                .enumerate()
            {
                let output = &meta.outputs[i];
                assert_eq!(output.shape, Shape::Scalar);
                assert_eq!(output.kind, i as i32 + 1);
                assert_eq!(output.mnemonic, format!("{prefix}{arguments}"));
            }
        }

        let params = AdaptiveBandPassIndicatorParams {
            bar_component: Some(BarComponent::Open),
            quote_component: Some(QuoteComponent::Bid),
            trade_component: Some(TradeComponent::Volume),
            ..Default::default()
        };
        let mut indicator = AdaptiveBandPassIndicator::new(&params).unwrap();
        let mut control = AdaptiveBandPassIndicator::new_default().unwrap();
        let time = 123;
        let (open, high, low) = (test_open(), test_high(), test_low());
        for (i, sample) in test_input().into_iter().enumerate() {
            let result = match i % 4 {
                0 => indicator.update_bar(&Bar::new(time, open[i], high[i], low[i], sample, 0.0)),
                1 => indicator.update_quote(&Quote::new(time, sample, sample + 2.0, 0.0, 0.0)),
                2 => indicator.update_trade(&Trade::new(time, -sample, sample)),
                _ => indicator.update_scalar(&Scalar::new(time, sample)),
            };
            assert_eq!(result.len(), 4);
            let component = |i: usize| {
                let scalar = result[i].downcast_ref::<Scalar>().unwrap();
                assert_eq!(scalar.time, time);
                scalar.value
            };
            let target = control.update(if i % 4 == 0 { open[i] } else { sample });
            assert_output(
                BandPassOutput {
                    signal: component(0),
                    trigger: component(1),
                    dominant_cycle: component(2),
                    tuned_period: component(3),
                },
                output_values(target),
                i,
            );
        }
    }
}
