//! Streaming IFAST from Ehlers' Cycle Analytics for Traders, listings 11-2 and 15-2.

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

use crate::indicators::john_ehlers::roofed_autocorrelation::RoofedAutocorrelation;

const PERIODOGRAM_DECAY: f64 = 0.995;
const UNAVAILABLE: InverseFisherOutput = InverseFisherOutput {
    value: f64::NAN,
    trigger: f64::NAN,
    dominant_cycle: f64::NAN,
    lookback_length: f64::NAN,
};

/// The four output kinds in their stream order.
#[repr(u8)]
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum InverseFisherAdaptiveStochasticOutput {
    /// The inverse Fisher-transformed adaptive Stochastic.
    Value = 1,
    /// The previous transform attenuated to 90 percent.
    Trigger,
    /// The dominant cycle estimate in bars.
    DominantCycle,
    /// The number of roofed observations used for the adaptive Stochastic.
    LookbackLength,
}

/// The four values published on a single update.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct InverseFisherOutput {
    pub value: f64,
    pub trigger: f64,
    pub dominant_cycle: f64,
    pub lookback_length: f64,
}

/// Configuration for Ehlers' Inverse Fisher Adaptive Stochastic (IFAST).
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct InverseFisherAdaptiveStochasticParams {
    /// Shortest trial cycle in bars, at least six.
    pub min_period: usize,
    /// Longest trial cycle in bars, at least min_period.
    pub max_period: usize,
    /// Pearson window length, at least two or zero to use the lag.
    pub averaging_length: usize,
    /// High-pass cutoff in bars, at least five.
    pub highpass_period: f64,
    /// Roofing and Stochastic SuperSmoother cutoff in bars, at least two.
    pub smoothing_period: f64,
    /// Bar input component, defaulting to Close.
    pub bar_component: Option<BarComponent>,
    /// Quote input component, defaulting to Mid.
    pub quote_component: Option<QuoteComponent>,
    /// Trade input component, defaulting to Price.
    pub trade_component: Option<TradeComponent>,
}

impl Default for InverseFisherAdaptiveStochasticParams {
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

/// Returns the configured IFAST mnemonic.
pub fn mnemonic(params: &InverseFisherAdaptiveStochasticParams) -> String {
    let suffix = component_triple_mnemonic(
        params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT),
        params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT),
        params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT),
    );
    format!(
        "ifast({}, {}, {}, {}, {}{suffix})",
        params.min_period,
        params.max_period,
        params.averaging_length,
        params.highpass_period,
        params.smoothing_period,
    )
}

/// Applies an inverse Fisher transform to the roofed, full-cycle adaptive Stochastic.
pub struct InverseFisherAdaptiveStochastic {
    params: InverseFisherAdaptiveStochasticParams,
    required: usize,
    meta: Metadata,
    bar_func: fn(&Bar) -> f64,
    quote_func: fn(&Quote) -> f64,
    trade_func: fn(&Trade) -> f64,
    cycle: RoofedAutocorrelation,
    ratio: f64,
    previous_value: f64,
    base1: f64,
    base2: f64,
    count: usize,
    last_output: InverseFisherOutput,
}

impl InverseFisherAdaptiveStochastic {
    /// Creates IFAST with the supplied parameters.
    pub fn new(params: &InverseFisherAdaptiveStochasticParams) -> Result<Self, String> {
        let cycle = RoofedAutocorrelation::new(
            params.min_period,
            params.max_period,
            params.averaging_length,
            params.highpass_period,
            params.smoothing_period,
            PERIODOGRAM_DECAY,
            "IFAST",
        )?;
        let text = mnemonic(params);
        let description = format!("Inverse Fisher Adaptive Stochastic (IFAST) {text}");
        let suffix = &text["ifast".len()..];
        let meta = build_metadata(
            Identifier::InverseFisherAdaptiveStochastic,
            &text,
            &description,
            &[
                OutputText {
                    mnemonic: text.clone(),
                    description: description.clone(),
                },
                OutputText {
                    mnemonic: format!("ifast-trig{suffix}"),
                    description: "Delayed inverse Fisher trigger".into(),
                },
                OutputText {
                    mnemonic: format!("ifast-dc{suffix}"),
                    description: "Dominant cycle in bars".into(),
                },
                OutputText {
                    mnemonic: format!("ifast-lb{suffix}"),
                    description: "Stochastic lookback length in bars".into(),
                },
            ],
        );
        Ok(Self {
            params: *params,
            required: cycle.required,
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
            previous_value: 0.0,
            base1: 0.0,
            base2: 0.0,
            count: 0,
            last_output: UNAVAILABLE,
        })
    }

    /// Creates IFAST with the reference defaults.
    pub fn new_default() -> Result<Self, String> {
        Self::new(&InverseFisherAdaptiveStochasticParams::default())
    }

    /// Returns a copy of the configuration.
    pub fn parameters(&self) -> InverseFisherAdaptiveStochasticParams {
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
    pub fn output(&self) -> InverseFisherOutput {
        self.last_output
    }

    /// Restores zero prehistory while retaining the configuration.
    pub fn reset(&mut self) {
        self.cycle.reset();
        self.ratio = 0.0;
        self.previous_value = 0.0;
        self.base1 = 0.0;
        self.base2 = 0.0;
        self.count = 0;
        self.last_output = UNAVAILABLE;
    }

    /// Processes one sample and reports invalid input or arithmetic.
    pub fn try_update(&mut self, sample: f64) -> Result<InverseFisherOutput, String> {
        if sample.is_nan() {
            return Ok(UNAVAILABLE);
        }
        if !sample.is_finite() {
            return Err("sample must be finite or NaN".into());
        }
        let candidate = self.cycle.prepare(sample)?;
        let dominant_cycle = candidate.dominant_cycle;
        let history = self.cycle.candidate_history();
        let lookback_length = (dominant_cycle - 1.0).floor() as usize + 1;
        let (mut highest, mut lowest) = (history[0], history[0]);
        for &filtered in &history[..lookback_length] {
            highest = highest.max(filtered);
            lowest = lowest.min(filtered);
        }
        let denominator = highest - lowest;
        let ratio = if denominator != 0.0 {
            (history[0] - lowest) / denominator
        } else {
            self.ratio
        };
        let base = self.cycle.smooth(ratio, self.ratio, self.base1, self.base2);
        if !denominator.is_finite() || !ratio.is_finite() || !base.is_finite() {
            return Err("adaptive Stochastic arithmetic overflowed".into());
        }

        let exponent = 2.0 * 3.0 * (2.0 * (base - 0.5));
        if !exponent.is_finite() {
            return Err("inverse Fisher transform arithmetic overflowed".into());
        }
        let value = if exponent > 700.0 {
            1.0
        } else {
            let exponential = exponent.exp();
            (exponential - 1.0) / (exponential + 1.0)
        };
        // The trigger uses the prior transform even when that bar was still warming up.
        let trigger = 0.9 * self.previous_value;

        self.cycle.commit(sample, candidate);
        self.ratio = ratio;
        self.previous_value = value;
        self.base2 = self.base1;
        self.base1 = base;
        self.count += 1;
        if self.is_primed() {
            self.last_output = InverseFisherOutput {
                value,
                trigger,
                dominant_cycle,
                lookback_length: lookback_length as f64,
            };
        }
        Ok(self.last_output)
    }

    /// Processes one sample, panicking on invalid input or arithmetic.
    pub fn update(&mut self, sample: f64) -> InverseFisherOutput {
        self.try_update(sample).expect("invalid IFAST update")
    }

    fn update_entity(&mut self, time: i64, sample: f64) -> Output {
        let result = self.update(sample);
        vec![
            Box::new(Scalar::new(time, result.value)),
            Box::new(Scalar::new(time, result.trigger)),
            Box::new(Scalar::new(time, result.dominant_cycle)),
            Box::new(Scalar::new(time, result.lookback_length)),
        ]
    }
}

impl Indicator for InverseFisherAdaptiveStochastic {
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
    use crate::indicators::john_ehlers::inverse_fisher_adaptive_stochastic::testdata::{
        testdata::{test_high, test_input, test_low, test_open},
        *,
    };

    fn assert_output(actual: InverseFisherOutput, expected: [f64; 4], index: usize) {
        let values = [
            actual.value,
            actual.trigger,
            actual.dominant_cycle,
            actual.lookback_length,
        ];
        for (i, (value, target)) in values.into_iter().zip(expected).enumerate() {
            if target.is_nan() {
                assert!(
                    value.is_nan(),
                    "bar {index}, output {i}: got {value}, want NaN"
                );
            } else if i == 3 {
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
    fn inverse_fisher_adaptive_stochastic_reference_cases() {
        type Case = (
            (usize, usize, usize, f64, f64),
            fn() -> Vec<f64>,
            fn() -> Vec<f64>,
            fn() -> Vec<f64>,
            fn() -> Vec<f64>,
        );
        let cases: [Case; 12] = [
            (
                (10, 48, 3, 48.0, 10.0),
                expected_p010_p148_a3_hp48_lp10_value,
                expected_p010_p148_a3_hp48_lp10_trigger,
                expected_p010_p148_a3_hp48_lp10_dominant_cycle,
                expected_p010_p148_a3_hp48_lp10_lookback_length,
            ),
            (
                (10, 48, 0, 48.0, 10.0),
                expected_p010_p148_a0_hp48_lp10_value,
                expected_p010_p148_a0_hp48_lp10_trigger,
                expected_p010_p148_a0_hp48_lp10_dominant_cycle,
                expected_p010_p148_a0_hp48_lp10_lookback_length,
            ),
            (
                (10, 48, 2, 48.0, 10.0),
                expected_p010_p148_a2_hp48_lp10_value,
                expected_p010_p148_a2_hp48_lp10_trigger,
                expected_p010_p148_a2_hp48_lp10_dominant_cycle,
                expected_p010_p148_a2_hp48_lp10_lookback_length,
            ),
            (
                (10, 48, 5, 48.0, 10.0),
                expected_p010_p148_a5_hp48_lp10_value,
                expected_p010_p148_a5_hp48_lp10_trigger,
                expected_p010_p148_a5_hp48_lp10_dominant_cycle,
                expected_p010_p148_a5_hp48_lp10_lookback_length,
            ),
            (
                (10, 48, 20, 48.0, 10.0),
                expected_p010_p148_a20_hp48_lp10_value,
                expected_p010_p148_a20_hp48_lp10_trigger,
                expected_p010_p148_a20_hp48_lp10_dominant_cycle,
                expected_p010_p148_a20_hp48_lp10_lookback_length,
            ),
            (
                (10, 48, 100, 48.0, 10.0),
                expected_p010_p148_a100_hp48_lp10_value,
                expected_p010_p148_a100_hp48_lp10_trigger,
                expected_p010_p148_a100_hp48_lp10_dominant_cycle,
                expected_p010_p148_a100_hp48_lp10_lookback_length,
            ),
            (
                (10, 48, 3, 48.0, 10.5),
                expected_p010_p148_a3_hp48_lp10_5_value,
                expected_p010_p148_a3_hp48_lp10_5_trigger,
                expected_p010_p148_a3_hp48_lp10_5_dominant_cycle,
                expected_p010_p148_a3_hp48_lp10_5_lookback_length,
            ),
            (
                (10, 48, 3, 80.0, 20.0),
                expected_p010_p148_a3_hp80_lp20_value,
                expected_p010_p148_a3_hp80_lp20_trigger,
                expected_p010_p148_a3_hp80_lp20_dominant_cycle,
                expected_p010_p148_a3_hp80_lp20_lookback_length,
            ),
            (
                (6, 24, 3, 24.0, 6.0),
                expected_p06_p124_a3_hp24_lp6_value,
                expected_p06_p124_a3_hp24_lp6_trigger,
                expected_p06_p124_a3_hp24_lp6_dominant_cycle,
                expected_p06_p124_a3_hp24_lp6_lookback_length,
            ),
            (
                (20, 20, 3, 48.0, 10.0),
                expected_p020_p120_a3_hp48_lp10_value,
                expected_p020_p120_a3_hp48_lp10_trigger,
                expected_p020_p120_a3_hp48_lp10_dominant_cycle,
                expected_p020_p120_a3_hp48_lp10_lookback_length,
            ),
            (
                (10, 48, 204, 48.0, 10.0),
                expected_p010_p148_a204_hp48_lp10_value,
                expected_p010_p148_a204_hp48_lp10_trigger,
                expected_p010_p148_a204_hp48_lp10_dominant_cycle,
                expected_p010_p148_a204_hp48_lp10_lookback_length,
            ),
            (
                (24, 60, 3, 60.0, 12.0),
                expected_p024_p160_a3_hp60_lp12_value,
                expected_p024_p160_a3_hp60_lp12_trigger,
                expected_p024_p160_a3_hp60_lp12_dominant_cycle,
                expected_p024_p160_a3_hp60_lp12_lookback_length,
            ),
        ];
        let input = test_input();
        for (
            (min_period, max_period, averaging_length, highpass_period, smoothing_period),
            value,
            trigger,
            cycle,
            lookback,
        ) in cases
        {
            let params = InverseFisherAdaptiveStochasticParams {
                min_period,
                max_period,
                averaging_length,
                highpass_period,
                smoothing_period,
                ..Default::default()
            };
            let mut indicator = InverseFisherAdaptiveStochastic::new(&params).unwrap();
            assert!(!indicator.is_primed());
            let (values, triggers, cycles, lookbacks) = (value(), trigger(), cycle(), lookback());
            assert_eq!(
                [values.len(), triggers.len(), cycles.len(), lookbacks.len()],
                [input.len(); 4]
            );
            for (i, &sample) in input.iter().enumerate() {
                assert_output(
                    indicator.update(sample),
                    [values[i], triggers[i], cycles[i], lookbacks[i]],
                    i,
                );
                assert_eq!(indicator.is_primed(), !values[i].is_nan());
            }
            assert_eq!(indicator.samples_seen(), 252);
            assert_eq!(
                indicator.warmup_bars(),
                values.iter().position(|value| !value.is_nan()).unwrap()
            );
        }
    }

    #[test]
    fn inverse_fisher_adaptive_stochastic_reset_and_rejected_observations() {
        let mut indicator = InverseFisherAdaptiveStochastic::new_default().unwrap();
        assert_eq!(indicator.warmup_bars(), 50);
        let input = test_input();
        let values = expected_p010_p148_a3_hp48_lp10_value();
        let triggers = expected_p010_p148_a3_hp48_lp10_trigger();
        let cycles = expected_p010_p148_a3_hp48_lp10_dominant_cycle();
        let lookbacks = expected_p010_p148_a3_hp48_lp10_lookback_length();
        for _ in 0..2 {
            for (i, &sample) in input.iter().enumerate() {
                let before = indicator.output();
                assert_output(indicator.update(f64::NAN), [f64::NAN; 4], i);
                assert!(indicator.try_update(f64::INFINITY).is_err());
                assert!(indicator.try_update(-1e308).is_err());
                assert_output(
                    indicator.output(),
                    [
                        before.value,
                        before.trigger,
                        before.dominant_cycle,
                        before.lookback_length,
                    ],
                    i,
                );
                assert_eq!(indicator.samples_seen(), i);
                assert_output(
                    indicator.update(sample),
                    [values[i], triggers[i], cycles[i], lookbacks[i]],
                    i,
                );
            }
            indicator.reset();
            assert!(!indicator.is_primed());
        }
        for _ in 0..51 {
            indicator.update(0.0);
        }
        assert_output(
            indicator.output(),
            [-3.0_f64.tanh(), -0.9 * 3.0_f64.tanh(), 10.0, 10.0],
            50,
        );
    }

    #[test]
    fn inverse_fisher_adaptive_stochastic_metadata_and_routing() {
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
            let params = InverseFisherAdaptiveStochasticParams {
                smoothing_period: 10.5,
                bar_component,
                quote_component,
                trade_component,
                ..Default::default()
            };
            let meta = InverseFisherAdaptiveStochastic::new(&params)
                .unwrap()
                .metadata();
            let arguments = format!("(10, 48, 3, 48, 10.5{suffix})");
            assert_eq!(meta.identifier, Identifier::InverseFisherAdaptiveStochastic);
            assert_eq!(meta.mnemonic, format!("ifast{arguments}"));
            assert_eq!(meta.outputs.len(), 4);
            for (i, prefix) in ["ifast", "ifast-trig", "ifast-dc", "ifast-lb"]
                .into_iter()
                .enumerate()
            {
                let output = &meta.outputs[i];
                assert_eq!(output.shape, Shape::Scalar);
                assert_eq!(output.kind, i as i32 + 1);
                assert_eq!(output.mnemonic, format!("{prefix}{arguments}"));
            }
        }

        let params = InverseFisherAdaptiveStochasticParams {
            bar_component: Some(BarComponent::Open),
            quote_component: Some(QuoteComponent::Bid),
            trade_component: Some(TradeComponent::Volume),
            ..Default::default()
        };
        let mut indicator = InverseFisherAdaptiveStochastic::new(&params).unwrap();
        let mut control = InverseFisherAdaptiveStochastic::new_default().unwrap();
        let time = 123;
        for (i, sample) in test_input().into_iter().enumerate() {
            let result = match i % 4 {
                0 => indicator.update_bar(&Bar::new(time, sample, sample, -sample, -sample, 0.0)),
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
            let target = control.update(sample);
            assert_output(
                InverseFisherOutput {
                    value: component(0),
                    trigger: component(1),
                    dominant_cycle: component(2),
                    lookback_length: component(3),
                },
                [
                    target.value,
                    target.trigger,
                    target.dominant_cycle,
                    target.lookback_length,
                ],
                i,
            );
        }
    }

    #[test]
    fn inverse_fisher_adaptive_stochastic_default_bar_fixture() {
        let mut indicator = InverseFisherAdaptiveStochastic::new_default().unwrap();
        let (open, high, low, close) = (test_open(), test_high(), test_low(), test_input());
        let values = expected_p010_p148_a3_hp48_lp10_value();
        let triggers = expected_p010_p148_a3_hp48_lp10_trigger();
        let cycles = expected_p010_p148_a3_hp48_lp10_dominant_cycle();
        let lookbacks = expected_p010_p148_a3_hp48_lp10_lookback_length();
        for i in 0..close.len() {
            let result =
                indicator.update_bar(&Bar::new(123, open[i], high[i], low[i], close[i], 0.0));
            let scalar = |j: usize| result[j].downcast_ref::<Scalar>().unwrap().value;
            assert_output(
                InverseFisherOutput {
                    value: scalar(0),
                    trigger: scalar(1),
                    dominant_cycle: scalar(2),
                    lookback_length: scalar(3),
                },
                [values[i], triggers[i], cycles[i], lookbacks[i]],
                i,
            );
        }
    }
}
