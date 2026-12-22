//! John F. Ehlers' Adaptive SuperSmoother (ADASUS), TASC September 2026.

use crate::entities::bar::Bar;
use crate::entities::bar_component::{self, BarComponent};
use crate::entities::quote::Quote;
use crate::entities::quote_component::{self, QuoteComponent};
use crate::entities::scalar::Scalar;
use crate::entities::trade::Trade;
use crate::entities::trade_component::{self, TradeComponent};
use crate::indicators::core::build_metadata::{OutputText, build_metadata};
use crate::indicators::core::component_triple_mnemonic::component_triple_mnemonic;
use crate::indicators::core::identifier::Identifier;
use crate::indicators::core::indicator::{Indicator, Output};
use crate::indicators::core::metadata::Metadata;
use std::f64::consts::PI;

/// Configure the base period, RMS window, and input components.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct AdaptiveSuperSmootherParams {
    /// Positive finite base critical period. Default: 20.
    pub period0: f64,
    /// Positive RMS window length. Default: 81.
    pub rms_length: usize,
    /// Defaults to Close.
    pub bar_component: Option<BarComponent>,
    /// Defaults to Mid.
    pub quote_component: Option<QuoteComponent>,
    /// Defaults to Price.
    pub trade_component: Option<TradeComponent>,
}

impl Default for AdaptiveSuperSmootherParams {
    fn default() -> Self {
        Self {
            period0: 20.0,
            rms_length: 81,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Format the mnemonic, omitting default components.
pub fn mnemonic(params: &AdaptiveSuperSmootherParams) -> String {
    let suffix = component_triple_mnemonic(
        params
            .bar_component
            .unwrap_or(bar_component::DEFAULT_BAR_COMPONENT),
        params
            .quote_component
            .unwrap_or(quote_component::DEFAULT_QUOTE_COMPONENT),
        params
            .trade_component
            .unwrap_or(trade_component::DEFAULT_TRADE_COMPONENT),
    );
    format!("adasus({}, {}{suffix})", params.period0, params.rms_length)
}

/// Output indices for the four scalar outputs.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum AdaptiveSuperSmootherOutput {
    SS = 1,
    FixedSS,
    Osc,
    Period,
}

/// Adaptive line, fixed-period line, oscillator, and next-sample period.
#[derive(Debug, Clone, Copy)]
pub struct AdaptiveSuperSmootherResult {
    pub ss: f64,
    pub fixed_ss: f64,
    pub osc: f64,
    pub period: f64,
}

const UNAVAILABLE: AdaptiveSuperSmootherResult = AdaptiveSuperSmootherResult {
    ss: f64::NAN,
    fixed_ss: f64::NAN,
    osc: f64::NAN,
    period: f64::NAN,
};

#[derive(Clone, Copy)]
struct Coefficients {
    a0: f64,
    c1: f64,
    c2: f64,
}

fn compute_coefficients(period: f64) -> Coefficients {
    let radius = (-1.414 * 3.14159 / period).exp();
    let c1 = if radius == 0.0 {
        0.0
    } else {
        let angle = (1.414 * 180.0 / period) * (PI / 180.0);
        2.0 * radius * angle.cos()
    };
    let c2 = radius * radius;
    Coefficients {
        a0: ((1.0 - c1) + c2) / 2.0,
        c1,
        c2,
    }
}

#[derive(Clone, Copy)]
struct SuperSmoother {
    period: f64,
    coefficients: Coefficients,
    startup_count: usize,
    previous_input: f64,
    previous_output: f64,
    older_output: f64,
}

impl SuperSmoother {
    fn new(period: f64) -> Self {
        Self {
            period,
            coefficients: compute_coefficients(period),
            startup_count: 0,
            previous_input: 0.0,
            previous_output: 0.0,
            older_output: 0.0,
        }
    }

    fn advance(mut self, sample: f64, period: f64) -> Self {
        let output = if self.startup_count < 3 {
            self.startup_count += 1;
            sample
        } else {
            if period != self.period {
                self.period = period;
                self.coefficients = compute_coefficients(period);
            }
            let Coefficients { a0, c1, c2 } = self.coefficients;
            (a0 * (sample + self.previous_input) + c1 * self.previous_output)
                - c2 * self.older_output
        };
        self.previous_input = sample;
        self.older_output = self.previous_output;
        self.previous_output = output;
        self
    }
}

/// Streaming Adaptive SuperSmoother.
pub struct AdaptiveSuperSmoother {
    params: AdaptiveSuperSmootherParams,
    metadata: Metadata,
    bar_func: fn(&Bar) -> f64,
    quote_func: fn(&Quote) -> f64,
    trade_func: fn(&Trade) -> f64,
    adaptive: SuperSmoother,
    fixed: SuperSmoother,
    next_period: f64,
    normalized_roc: f64,
    differences: Vec<f64>,
    next_slot: usize,
    difference_count: usize,
    last_output: AdaptiveSuperSmootherResult,
}

impl AdaptiveSuperSmoother {
    /// Construct a filter with the article defaults.
    pub fn new_default() -> Result<Self, String> {
        Self::new(&AdaptiveSuperSmootherParams::default())
    }

    /// Construct a filter from validated parameters.
    pub fn new(params: &AdaptiveSuperSmootherParams) -> Result<Self, String> {
        if !params.period0.is_finite() || params.period0 <= 0.0 {
            return Err("period0 must be finite and > 0".into());
        }
        if params.rms_length == 0 {
            return Err("rmsLength must be an integer >= 1".into());
        }

        let mut differences = Vec::new();
        differences
            .try_reserve_exact(params.rms_length)
            .map_err(|error| error.to_string())?;
        differences.resize(params.rms_length, 0.0);
        let mnemonic = mnemonic(params);
        let description = format!("Adaptive SuperSmoother (ADASUS) {mnemonic}");
        let suffix = &mnemonic["adasus".len()..];
        let fixed_mnemonic = format!("adasus-fixed{suffix}");
        let osc_mnemonic = format!("adasus-osc{suffix}");
        let period_mnemonic = format!("adasus-period{suffix}");
        let metadata = build_metadata(
            Identifier::AdaptiveSuperSmoother,
            &mnemonic,
            &description,
            &[
                OutputText {
                    mnemonic: mnemonic.clone(),
                    description: description.clone(),
                },
                OutputText {
                    description: format!("Fixed SuperSmoother {fixed_mnemonic}"),
                    mnemonic: fixed_mnemonic,
                },
                OutputText {
                    description: format!("Adaptive SuperSmoother oscillator {osc_mnemonic}"),
                    mnemonic: osc_mnemonic,
                },
                OutputText {
                    description: format!("Tuned critical period {period_mnemonic}"),
                    mnemonic: period_mnemonic,
                },
            ],
        );

        let smoother = SuperSmoother::new(params.period0);
        Ok(Self {
            params: *params,
            metadata,
            bar_func: bar_component::component_value(
                params
                    .bar_component
                    .unwrap_or(bar_component::DEFAULT_BAR_COMPONENT),
            ),
            quote_func: quote_component::component_value(
                params
                    .quote_component
                    .unwrap_or(quote_component::DEFAULT_QUOTE_COMPONENT),
            ),
            trade_func: trade_component::component_value(
                params
                    .trade_component
                    .unwrap_or(trade_component::DEFAULT_TRADE_COMPONENT),
            ),
            adaptive: smoother,
            fixed: smoother,
            next_period: params.period0,
            normalized_roc: 0.0,
            differences,
            next_slot: 0,
            difference_count: 0,
            last_output: UNAVAILABLE,
        })
    }

    pub fn period0(&self) -> f64 {
        self.params.period0
    }
    pub fn rms_length(&self) -> usize {
        self.params.rms_length
    }
    pub fn warmup_bars(&self) -> usize {
        self.params.rms_length
    }
    pub fn last_output(&self) -> AdaptiveSuperSmootherResult {
        self.last_output
    }
    pub fn ss_value(&self) -> f64 {
        self.last_output.ss
    }
    pub fn fixed_ss_value(&self) -> f64 {
        self.last_output.fixed_ss
    }
    pub fn osc_value(&self) -> f64 {
        self.last_output.osc
    }
    pub fn period_value(&self) -> f64 {
        self.last_output.period
    }
    pub fn is_primed(&self) -> bool {
        self.difference_count == self.params.rms_length
    }

    /// Restart the filters and RMS warmup.
    pub fn reset(&mut self) {
        let smoother = SuperSmoother::new(self.params.period0);
        self.adaptive = smoother;
        self.fixed = smoother;
        self.next_period = self.params.period0;
        self.normalized_roc = 0.0;
        self.next_slot = 0;
        self.difference_count = 0;
        self.last_output = UNAVAILABLE;
    }

    /// Advance by one sample. A NaN is skipped and returns four NaNs.
    pub fn try_update(&mut self, sample: f64) -> Result<AdaptiveSuperSmootherResult, String> {
        if sample.is_nan() {
            return Ok(UNAVAILABLE);
        }
        if !sample.is_finite() {
            return Err("sample must be finite or NaN".into());
        }

        let adaptive = self.adaptive.advance(sample, self.next_period);
        let fixed = self.fixed.advance(sample, self.params.period0);
        let ss = adaptive.previous_output;
        let fixed_ss = fixed.previous_output;
        if !ss.is_finite() || !fixed_ss.is_finite() {
            return Err("smoother arithmetic overflowed".into());
        }
        if self.adaptive.startup_count == 0 {
            self.adaptive = adaptive;
            self.fixed = fixed;
            return Ok(UNAVAILABLE);
        }

        let difference = ss - self.adaptive.previous_output;
        if !difference.is_finite() {
            return Err("difference arithmetic overflowed".into());
        }
        let length = self.params.rms_length;
        let difference_count = (self.difference_count + 1).min(length);

        // Check the candidate first and include the partial window during warmup.
        let mut sum_squared = 0.0 + difference * difference;
        let mut index = self.next_slot;
        for _ in 1..difference_count {
            if index == 0 {
                index = length;
            }
            index -= 1;
            let value = self.differences[index];
            sum_squared += value * value;
        }
        if !sum_squared.is_finite() {
            return Err("RMS arithmetic overflowed".into());
        }

        let mut output = UNAVAILABLE;
        if difference_count == length {
            let rms = (sum_squared / length as f64).sqrt();
            let normalized_roc = if rms == 0.0 {
                self.normalized_roc
            } else {
                (difference / rms).abs().min(2.0)
            };
            let factor = 1.0 - 0.5 * normalized_roc;
            let period = ((self.params.period0 * factor) * factor).max(2.0);
            let osc = ss - fixed_ss;
            if !osc.is_finite() {
                return Err("oscillator arithmetic overflowed".into());
            }

            output = AdaptiveSuperSmootherResult {
                ss,
                fixed_ss,
                osc,
                period,
            };
            self.next_period = period;
            self.normalized_roc = normalized_roc;
        }

        self.adaptive = adaptive;
        self.fixed = fixed;
        self.differences[self.next_slot] = difference;
        self.next_slot = (self.next_slot + 1) % length;
        self.difference_count = difference_count;
        self.last_output = output;
        Ok(output)
    }

    /// Advance by one sample, panicking on rejection.
    pub fn update(&mut self, sample: f64) -> AdaptiveSuperSmootherResult {
        self.try_update(sample)
            .expect("AdaptiveSuperSmoother.update failed")
    }
}

fn wrap_entity(time: i64, output: AdaptiveSuperSmootherResult) -> Output {
    vec![
        Box::new(Scalar::new(time, output.ss)),
        Box::new(Scalar::new(time, output.fixed_ss)),
        Box::new(Scalar::new(time, output.osc)),
        Box::new(Scalar::new(time, output.period)),
    ]
}

impl Indicator for AdaptiveSuperSmoother {
    fn is_primed(&self) -> bool {
        self.is_primed()
    }

    fn metadata(&self) -> Metadata {
        self.metadata.clone()
    }

    fn update_scalar(&mut self, sample: &Scalar) -> Output {
        wrap_entity(sample.time, self.update(sample.value))
    }

    fn update_bar(&mut self, sample: &Bar) -> Output {
        let value = (self.bar_func)(sample);
        wrap_entity(sample.time, self.update(value))
    }

    fn update_quote(&mut self, sample: &Quote) -> Output {
        let value = (self.quote_func)(sample);
        wrap_entity(sample.time, self.update(value))
    }

    fn update_trade(&mut self, sample: &Trade) -> Output {
        let value = (self.trade_func)(sample);
        wrap_entity(sample.time, self.update(value))
    }
}

#[cfg(test)]
#[path = "testdata.rs"]
mod fixture;

#[cfg(test)]
mod tests {
    use super::fixture::testdata as fixtures;
    use super::*;
    use crate::indicators::core::outputs::shape::Shape;
    use crate::indicators::factory::factory::create_indicator;

    fn values(output: AdaptiveSuperSmootherResult) -> [f64; 4] {
        [output.ss, output.fixed_ss, output.osc, output.period]
    }

    fn assert_values(actual: [f64; 4], expected: [f64; 4], tolerances: [f64; 4], sample: usize) {
        for i in 0..4 {
            let value = actual[i];
            let reference = expected[i];
            if reference.is_nan() {
                assert!(
                    value.is_nan(),
                    "sample {sample} output {i}: {value}, want NaN"
                );
            } else {
                assert!(
                    (value - reference).abs() <= tolerances[i],
                    "sample {sample} output {i}: {value:.17}, want {reference:.17}"
                );
            }
        }
    }

    #[test]
    fn reference_grid() {
        let input = fixtures::test_input();
        let cases = [
            (
                20.0,
                81,
                [
                    fixtures::expected_p20_r81_ss(),
                    fixtures::expected_p20_r81_fixed(),
                    fixtures::expected_p20_r81_osc(),
                    fixtures::expected_p20_r81_period(),
                ],
            ),
            (
                10.0,
                81,
                [
                    fixtures::expected_p10_r81_ss(),
                    fixtures::expected_p10_r81_fixed(),
                    fixtures::expected_p10_r81_osc(),
                    fixtures::expected_p10_r81_period(),
                ],
            ),
            (
                12.0,
                81,
                [
                    fixtures::expected_p12_r81_ss(),
                    fixtures::expected_p12_r81_fixed(),
                    fixtures::expected_p12_r81_osc(),
                    fixtures::expected_p12_r81_period(),
                ],
            ),
            (
                4.0,
                81,
                [
                    fixtures::expected_p4_r81_ss(),
                    fixtures::expected_p4_r81_fixed(),
                    fixtures::expected_p4_r81_osc(),
                    fixtures::expected_p4_r81_period(),
                ],
            ),
            (
                2.0,
                81,
                [
                    fixtures::expected_p2_r81_ss(),
                    fixtures::expected_p2_r81_fixed(),
                    fixtures::expected_p2_r81_osc(),
                    fixtures::expected_p2_r81_period(),
                ],
            ),
            (
                30.0,
                81,
                [
                    fixtures::expected_p30_r81_ss(),
                    fixtures::expected_p30_r81_fixed(),
                    fixtures::expected_p30_r81_osc(),
                    fixtures::expected_p30_r81_period(),
                ],
            ),
            (
                40.0,
                81,
                [
                    fixtures::expected_p40_r81_ss(),
                    fixtures::expected_p40_r81_fixed(),
                    fixtures::expected_p40_r81_osc(),
                    fixtures::expected_p40_r81_period(),
                ],
            ),
            (
                60.0,
                81,
                [
                    fixtures::expected_p60_r81_ss(),
                    fixtures::expected_p60_r81_fixed(),
                    fixtures::expected_p60_r81_osc(),
                    fixtures::expected_p60_r81_period(),
                ],
            ),
            (
                20.0,
                2,
                [
                    fixtures::expected_p20_r2_ss(),
                    fixtures::expected_p20_r2_fixed(),
                    fixtures::expected_p20_r2_osc(),
                    fixtures::expected_p20_r2_period(),
                ],
            ),
            (
                20.0,
                10,
                [
                    fixtures::expected_p20_r10_ss(),
                    fixtures::expected_p20_r10_fixed(),
                    fixtures::expected_p20_r10_osc(),
                    fixtures::expected_p20_r10_period(),
                ],
            ),
            (
                20.0,
                20,
                [
                    fixtures::expected_p20_r20_ss(),
                    fixtures::expected_p20_r20_fixed(),
                    fixtures::expected_p20_r20_osc(),
                    fixtures::expected_p20_r20_period(),
                ],
            ),
            (
                20.0,
                50,
                [
                    fixtures::expected_p20_r50_ss(),
                    fixtures::expected_p20_r50_fixed(),
                    fixtures::expected_p20_r50_osc(),
                    fixtures::expected_p20_r50_period(),
                ],
            ),
            (
                20.0,
                120,
                [
                    fixtures::expected_p20_r120_ss(),
                    fixtures::expected_p20_r120_fixed(),
                    fixtures::expected_p20_r120_osc(),
                    fixtures::expected_p20_r120_period(),
                ],
            ),
            (
                14.0,
                20,
                [
                    fixtures::expected_p14_r20_ss(),
                    fixtures::expected_p14_r20_fixed(),
                    fixtures::expected_p14_r20_osc(),
                    fixtures::expected_p14_r20_period(),
                ],
            ),
            (
                12.5,
                81,
                [
                    fixtures::expected_p12_5_r81_ss(),
                    fixtures::expected_p12_5_r81_fixed(),
                    fixtures::expected_p12_5_r81_osc(),
                    fixtures::expected_p12_5_r81_period(),
                ],
            ),
            (
                20.0,
                251,
                [
                    fixtures::expected_p20_r251_ss(),
                    fixtures::expected_p20_r251_fixed(),
                    fixtures::expected_p20_r251_osc(),
                    fixtures::expected_p20_r251_period(),
                ],
            ),
        ];
        let tolerances = [1e-9, 1e-12, 1e-9, 2e-8];
        for (period0, rms_length, expected) in cases {
            let mut indicator = AdaptiveSuperSmoother::new(&AdaptiveSuperSmootherParams {
                period0,
                rms_length,
                ..Default::default()
            })
            .unwrap();
            assert_eq!(indicator.warmup_bars(), rms_length);
            assert!(expected.iter().all(|series| series.len() == input.len()));

            for (i, &sample) in input.iter().enumerate() {
                let result = indicator.update(sample);
                assert_values(
                    values(result),
                    std::array::from_fn(|j| expected[j][i]),
                    tolerances,
                    i,
                );
                assert_eq!(indicator.is_primed(), i >= rms_length);
                if i == rms_length || (period0 == 2.0 && i > rms_length) {
                    assert_eq!(result.ss, result.fixed_ss);
                    assert_eq!(result.osc, 0.0);
                }
                if period0 == 2.0 && i >= rms_length {
                    assert_eq!(result.period, 2.0);
                }
            }
        }
    }

    #[test]
    fn chronological_reference() {
        let input = fixtures::test_input();
        let (period0, rms_length) = (60.0, 81);
        let mut indicator = AdaptiveSuperSmoother::new(&AdaptiveSuperSmootherParams {
            period0,
            rms_length,
            ..Default::default()
        })
        .unwrap();
        let mut adaptive = vec![0.0; input.len()];
        let mut fixed = vec![0.0; input.len()];
        let mut differences = vec![0.0; input.len()];
        let (mut next_period, mut normalized_roc) = (period0, 0.0);

        let smoother = |history: &[f64], i: usize, period: f64| {
            if i < 3 {
                return input[i];
            }
            let Coefficients { a0, c1, c2 } = compute_coefficients(period);
            (a0 * (input[i] + input[i - 1]) + c1 * history[i - 1]) - c2 * history[i - 2]
        };
        for (i, &sample) in input.iter().enumerate() {
            adaptive[i] = smoother(&adaptive, i, next_period);
            fixed[i] = smoother(&fixed, i, period0);
            if i > 0 {
                differences[i] = adaptive[i] - adaptive[i - 1];
            }
            let actual = indicator.update(sample);
            if i < rms_length {
                continue;
            }

            let mut sum_squared = 0.0;
            for &value in differences[i + 1 - rms_length..=i].iter().rev() {
                sum_squared += value * value;
            }
            let rms = (sum_squared / rms_length as f64).sqrt();
            if rms != 0.0 {
                normalized_roc = (differences[i] / rms).abs().min(2.0);
            }
            let factor = 1.0 - 0.5 * normalized_roc;
            next_period = ((period0 * factor) * factor).max(2.0);
            let expected = [adaptive[i], fixed[i], adaptive[i] - fixed[i], next_period];
            assert_values(values(actual), expected, [1e-13; 4], i);
        }
    }

    #[test]
    fn state_feedback_and_reset() {
        let mut indicator = AdaptiveSuperSmoother::new(&AdaptiveSuperSmootherParams {
            rms_length: 1,
            ..Default::default()
        })
        .unwrap();
        assert_values(
            values(indicator.update(100.0)),
            values(UNAVAILABLE),
            [0.0; 4],
            0,
        );
        assert_values(
            values(indicator.update(f64::NAN)),
            values(UNAVAILABLE),
            [0.0; 4],
            0,
        );
        for sample in [f64::INFINITY, f64::NEG_INFINITY, 1e200] {
            assert!(indicator.try_update(sample).is_err());
            assert!(!indicator.is_primed());
        }

        let expected = [110.0, 110.0, 0.0, 5.0];
        assert_eq!(values(indicator.update(110.0)), expected);
        assert_eq!(values(indicator.update(110.0)), expected);
        let result = indicator.update(120.0);
        assert_ne!(result.ss, result.fixed_ss);
        indicator.update(f64::NAN);
        assert_eq!(values(indicator.last_output()), values(result));
        assert_eq!(
            [
                indicator.ss_value(),
                indicator.fixed_ss_value(),
                indicator.osc_value(),
                indicator.period_value()
            ],
            values(result),
        );
        indicator.reset();
        assert!(!indicator.is_primed());
        assert_values(
            values(indicator.last_output()),
            values(UNAVAILABLE),
            [0.0; 4],
            0,
        );
        assert_values(
            values(indicator.update(100.0)),
            values(UNAVAILABLE),
            [0.0; 4],
            0,
        );
        assert_eq!(values(indicator.update(110.0)), expected);
    }

    #[test]
    fn rejects_overflow_in_partial_window() {
        let mut indicator = AdaptiveSuperSmoother::new(&AdaptiveSuperSmootherParams {
            rms_length: 3,
            ..Default::default()
        })
        .unwrap();
        indicator.update(0.0);
        indicator.update(1e154);
        assert!(indicator.try_update(0.0).is_err());
        assert!(!indicator.is_primed());
        indicator.update(1e154);
        assert!(
            values(indicator.update(1e154))
                .iter()
                .all(|value| value.is_finite())
        );
        assert!(indicator.is_primed());
    }

    #[test]
    fn small_period_and_long_window() {
        let mut tiny = AdaptiveSuperSmoother::new(&AdaptiveSuperSmootherParams {
            period0: f64::from_bits(1),
            rms_length: 1,
            ..Default::default()
        })
        .unwrap();
        for sample in [10.0, 12.0, 14.0] {
            tiny.update(sample);
        }
        let result = tiny.update(16.0);
        assert_eq!(result.fixed_ss, 15.0);
        assert_eq!(result.period, 2.0);
        assert!(result.ss.is_finite());

        let input = fixtures::test_input();
        let mut long_window = AdaptiveSuperSmoother::new(&AdaptiveSuperSmootherParams {
            rms_length: input.len(),
            ..Default::default()
        })
        .unwrap();
        for (i, sample) in input.into_iter().enumerate() {
            assert_values(
                values(long_window.update(sample)),
                values(UNAVAILABLE),
                [0.0; 4],
                i,
            );
        }
        assert!(!long_window.is_primed());
    }

    #[test]
    fn components_metadata_and_factory() {
        let identifier = Identifier::AdaptiveSuperSmoother;
        assert_eq!(identifier.as_str(), "adaptiveSuperSmoother");
        assert_eq!(Identifier::from_str(identifier.as_str()), Some(identifier));
        let default = create_indicator(identifier, "{}").unwrap();
        assert_eq!(default.metadata().mnemonic, "adasus(20, 81)");
        for (bar, quote, trade, suffix) in [
            (None, None, None, ""),
            (
                Some(BarComponent::Close),
                Some(QuoteComponent::Mid),
                Some(TradeComponent::Price),
                "",
            ),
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
        ] {
            let params = AdaptiveSuperSmootherParams {
                period0: 12.5,
                rms_length: 2,
                bar_component: bar,
                quote_component: quote,
                trade_component: trade,
            };
            assert_eq!(mnemonic(&params), format!("adasus(12.5, 2{suffix})"));
        }

        let mut entity = create_indicator(identifier,
            r#"{"period0":12.5,"rmsLength":1,"barComponent":0,"quoteComponent":0,"tradeComponent":1}"#,
        ).unwrap();
        let metadata = entity.metadata();
        assert_eq!(metadata.identifier, identifier);
        assert_eq!(metadata.mnemonic, "adasus(12.5, 1, o, b, v)");
        assert_eq!(metadata.outputs.len(), 4);
        for (i, prefix) in ["adasus", "adasus-fixed", "adasus-osc", "adasus-period"]
            .iter()
            .enumerate()
        {
            let output = &metadata.outputs[i];
            assert_eq!(
                output.kind,
                AdaptiveSuperSmootherOutput::SS as i32 + i as i32
            );
            assert_eq!(output.shape, Shape::Scalar);
            assert_eq!(output.mnemonic, format!("{prefix}(12.5, 1, o, b, v)"));
        }

        let timestamp = 100;
        let mut numeric = AdaptiveSuperSmoother::new(&AdaptiveSuperSmootherParams {
            period0: 12.5,
            rms_length: 1,
            ..Default::default()
        })
        .unwrap();
        let bar = Bar::new(
            timestamp,
            fixtures::test_open()[1],
            fixtures::test_high()[1],
            fixtures::test_low()[1],
            fixtures::test_input()[1],
            0.0,
        );
        let wrapped = [
            entity.update_scalar(&Scalar::new(timestamp, 10.0)),
            entity.update_bar(&bar),
            entity.update_quote(&Quote::new(timestamp, 14.0, 24.0, 0.0, 0.0)),
            entity.update_trade(&Trade::new(timestamp, 35.0, 23.0)),
        ];
        for (i, (outputs, sample)) in wrapped
            .into_iter()
            .zip([10.0, bar.open, 14.0, 23.0])
            .enumerate()
        {
            assert_eq!(outputs.len(), 4);
            let actual = std::array::from_fn(|j| {
                let scalar = outputs[j].downcast_ref::<Scalar>().unwrap();
                assert_eq!(scalar.time, timestamp);
                scalar.value
            });
            assert_values(actual, values(numeric.update(sample)), [0.0; 4], i);
        }

        for params in [
            r#"{"period0":0}"#,
            r#"{"period0":true}"#,
            r#"{"period0":"20"}"#,
            r#"{"rmsLength":0}"#,
            r#"{"rmsLength":1.5}"#,
            r#"{"rmsLength":null}"#,
            r#"{"unknown":1}"#,
        ] {
            assert!(create_indicator(identifier, params).is_err(), "{params}");
        }
    }
}
