//! Ehlers' Fourier Series Analysis (FSA), TASC June 2019.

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
use std::f64::consts::PI;

const TWO_PI: f64 = 2.0 * PI;
const FOUR_PI: f64 = 4.0 * PI;
const BANDWIDTH: f64 = 0.1;

/// Configuration for Ehlers' three-harmonic Fourier series model.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct FourierSeriesAnalysisParams {
    /// Integer fundamental period and power window >= 7. Default: 20.
    pub fundamental: usize,
    /// Bar input component; None defaults to Close, omitted from the mnemonic.
    pub bar_component: Option<BarComponent>,
    /// Quote input component; None defaults to Mid, omitted from the mnemonic.
    pub quote_component: Option<QuoteComponent>,
    /// Trade input component; None defaults to Price, omitted from the mnemonic.
    pub trade_component: Option<TradeComponent>,
}
pub type Params = FourierSeriesAnalysisParams;
impl Default for FourierSeriesAnalysisParams {
    fn default() -> Self {
        Self {
            fundamental: 20,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}
/// Returns Ehlers' June 2019 defaults.
pub fn default_params() -> Params {
    Params::default()
}
/// Builds the Wave mnemonic, omitting default components.
pub fn mnemonic(params: &Params) -> String {
    let suffix = component_triple_mnemonic(
        params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT),
        params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT),
        params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT),
    );
    format!("fsa({}{suffix})", params.fundamental)
}

/// Describes the two Fourier Series Analysis outputs.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum FourierSeriesAnalysisOutput {
    /// Relative-power-weighted three-harmonic waveform.
    Wave = 1,
    /// Scaled two-bar difference of Wave.
    ROC = 2,
}
impl FourierSeriesAnalysisOutput {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Wave => "wave",
            Self::ROC => "roc",
        }
    }
}

/// Wave and ROC in price units; unavailable components are NaN.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct FourierSeriesOutput {
    pub wave: f64,
    pub roc: f64,
}
fn unavailable_output() -> FourierSeriesOutput {
    FourierSeriesOutput {
        wave: f64::NAN,
        roc: f64::NAN,
    }
}
#[derive(Clone, Copy, Default)]
struct Observation {
    band_pass: [f64; 3],
    quadrature: [f64; 3],
}
#[derive(Clone, Copy, Default)]
struct HarmonicCoefficients {
    l: f64,
    decay: f64,
}

/// A causal three-harmonic filter bank with O(F) storage and work per sample.
pub struct FourierSeriesAnalysis {
    params: Params,
    coefficients: [HarmonicCoefficients; 3],
    quadrature_scale: f64,
    roc_scale: f64,
    bar_func: fn(&Bar) -> f64,
    quote_func: fn(&Quote) -> f64,
    trade_func: fn(&Trade) -> f64,
    meta: Metadata,
    history: Vec<Observation>,
    history_index: usize,
    samples_seen: usize,
    price1: f64,
    price2: f64,
    bp1: [f64; 3],
    bp2: [f64; 3],
    wave1: f64,
    wave2: f64,
    last_output: FourierSeriesOutput,
}
impl FourierSeriesAnalysis {
    /// Constructs FSA from validated parameters.
    pub fn new(params: &Params) -> Result<Self, String> {
        if params.fundamental < 7 {
            return Err("fundamental must be an integer of at least 7".into());
        }
        let real_fundamental = params.fundamental as f64;
        let mut coefficients = [HarmonicCoefficients::default(); 3];
        for (h, coefficient) in coefficients.iter_mut().enumerate() {
            let period = real_fundamental / (h + 1) as f64;
            let l = (TWO_PI / period).cos();
            let g = (BANDWIDTH * TWO_PI / period).cos();
            let decay = 1.0 / g - (1.0 / (g * g) - 1.0).sqrt();
            if !(l > -1.0 && l < 1.0 && g > 0.0 && g < 1.0 && decay > 0.0 && decay < 1.0) {
                return Err("fundamental must yield stable binary64 coefficients".into());
            }
            *coefficient = HarmonicCoefficients { l, decay };
        }
        let wave_mnemonic = mnemonic(params);
        let description = format!("Fourier series analysis (FSA) {wave_mnemonic}");
        let roc_mnemonic = wave_mnemonic.replacen("fsa(", "fsa-roc(", 1);
        let roc_description = format!("Fourier series analysis (FSA) ROC {roc_mnemonic}");
        let meta = build_metadata(
            Identifier::FourierSeriesAnalysis,
            &wave_mnemonic,
            &description,
            &[
                OutputText {
                    mnemonic: wave_mnemonic.clone(),
                    description: format!("{description} Wave"),
                },
                OutputText {
                    mnemonic: roc_mnemonic,
                    description: roc_description,
                },
            ],
        );
        Ok(Self {
            params: *params,
            coefficients,
            quadrature_scale: real_fundamental / TWO_PI,
            roc_scale: real_fundamental / FOUR_PI,
            bar_func: bar_component_value(params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT)),
            quote_func: quote_component_value(
                params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT),
            ),
            trade_func: trade_component_value(
                params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT),
            ),
            meta,
            history: vec![Observation::default(); params.fundamental],
            history_index: 0,
            samples_seen: 0,
            price1: 0.0,
            price2: 0.0,
            bp1: [0.0; 3],
            bp2: [0.0; 3],
            wave1: 0.0,
            wave2: 0.0,
            last_output: unavailable_output(),
        })
    }
    /// Constructs FSA with Ehlers' defaults.
    pub fn new_default() -> Result<Self, String> {
        Self::new(&Params::default())
    }
    /// Returns a configuration copy.
    pub fn parameters(&self) -> Params {
        self.params
    }
    pub fn fundamental(&self) -> usize {
        self.params.fundamental
    }
    pub fn bandwidth(&self) -> f64 {
        BANDWIDTH
    }
    pub fn wave(&self) -> f64 {
        self.last_output.wave
    }
    pub fn roc(&self) -> f64 {
        self.last_output.roc
    }
    pub fn output(&self) -> FourierSeriesOutput {
        self.last_output
    }
    pub fn is_primed(&self) -> bool {
        self.samples_seen >= self.params.fundamental
    }
    /// Restores the original seeds and clears accepted history.
    pub fn reset(&mut self) {
        self.samples_seen = 0;
        self.history_index = 0;
        self.price1 = 0.0;
        self.price2 = 0.0;
        self.bp1 = [0.0; 3];
        self.bp2 = [0.0; 3];
        self.wave1 = 0.0;
        self.wave2 = 0.0;
        self.last_output = unavailable_output();
    }
    /// Accepts a sample; NaN skips it, and failures leave all state unchanged.
    pub fn try_update(&mut self, sample: f64) -> Result<FourierSeriesOutput, String> {
        if sample.is_nan() {
            return Ok(unavailable_output());
        }
        if !sample.is_finite() {
            return Err("sample must be finite or NaN".into());
        }
        let source_bar = self.samples_seen + 1;
        let difference = if source_bar > 3 {
            sample - self.price2
        } else {
            0.0
        };
        let mut candidate = Observation::default();
        for h in 0..3 {
            let HarmonicCoefficients { l, decay } = self.coefficients[h];
            let bp = if source_bar > 3 {
                0.5 * (1.0 - decay) * difference + l * (1.0 + decay) * self.bp1[h]
                    - decay * self.bp2[h]
            } else {
                0.0
            };
            let q = if source_bar > 4 {
                self.quadrature_scale * (bp - self.bp1[h])
            } else {
                0.0
            };
            candidate.band_pass[h] = bp;
            candidate.quadrature[h] = q;
        }
        let mut powers = [0.0; 3];
        let count = self.samples_seen.min(self.params.fundamental - 1);
        for i in 0..=count {
            let old = if i == 0 {
                candidate
            } else {
                self.history
                    [(self.history_index + self.params.fundamental - i) % self.params.fundamental]
            };
            for h in 0..3 {
                // Preserve (P + BP*BP) + Q*Q, newest to oldest.
                powers[h] = powers[h]
                    + old.band_pass[h] * old.band_pass[h]
                    + old.quadrature[h] * old.quadrature[h];
            }
        }
        let mut wave = self.wave1;
        if powers[0] != 0.0 {
            wave = candidate.band_pass[0]
                + (powers[1] / powers[0]).sqrt() * candidate.band_pass[1]
                + (powers[2] / powers[0]).sqrt() * candidate.band_pass[2];
        }
        let roc = self.roc_scale * (wave - self.wave2);
        if !difference.is_finite()
            || !wave.is_finite()
            || !roc.is_finite()
            || !candidate
                .band_pass
                .iter()
                .chain(candidate.quadrature.iter())
                .chain(powers.iter())
                .all(|value| value.is_finite())
        {
            return Err("indicator arithmetic overflowed".into());
        }
        let output = FourierSeriesOutput {
            wave: if source_bar >= self.params.fundamental {
                wave
            } else {
                f64::NAN
            },
            roc: if source_bar >= self.params.fundamental + 2 {
                roc
            } else {
                f64::NAN
            },
        };
        self.history[self.history_index] = candidate;
        self.history_index = (self.history_index + 1) % self.params.fundamental;
        self.price2 = self.price1;
        self.price1 = sample;
        self.bp2 = self.bp1;
        self.bp1 = candidate.band_pass;
        self.wave2 = self.wave1;
        self.wave1 = wave;
        self.samples_seen = source_bar;
        self.last_output = output;
        Ok(output)
    }
    /// Accepts a sample, panicking on invalid input or arithmetic overflow.
    pub fn update(&mut self, sample: f64) -> FourierSeriesOutput {
        self.try_update(sample)
            .expect("FourierSeriesAnalysis.update failed")
    }
}
fn wrap_entity(time: i64, computed: FourierSeriesOutput) -> Output {
    vec![
        Box::new(Scalar::new(time, computed.wave)),
        Box::new(Scalar::new(time, computed.roc)),
    ]
}
impl Indicator for FourierSeriesAnalysis {
    fn is_primed(&self) -> bool {
        FourierSeriesAnalysis::is_primed(self)
    }
    fn metadata(&self) -> Metadata {
        self.meta.clone()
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
    use super::*;
    use crate::indicators::core::outputs::shape::Shape;
    use crate::indicators::factory::factory::create_indicator;

    fn check_value(actual: f64, expected: f64) {
        if expected.is_nan() {
            assert!(actual.is_nan(), "expected NaN, got {actual}");
        } else {
            assert!(
                actual.is_finite() && (actual - expected).abs() <= 1e-13,
                "expected {expected:.17}, got {actual:.17}, difference {}",
                actual - expected
            );
        }
    }
    fn check_pair(actual: FourierSeriesOutput, expected: FourierSeriesOutput) {
        check_value(actual.wave, expected.wave);
        check_value(actual.roc, expected.roc);
    }
    #[test]
    fn all_fixtures_and_reset() {
        let cases = [
            (
                20,
                fixture::expected_f20_wave(),
                fixture::expected_f20_roc(),
            ),
            (7, fixture::expected_f7_wave(), fixture::expected_f7_roc()),
            (8, fixture::expected_f8_wave(), fixture::expected_f8_roc()),
            (9, fixture::expected_f9_wave(), fixture::expected_f9_roc()),
            (
                10,
                fixture::expected_f10_wave(),
                fixture::expected_f10_roc(),
            ),
            (
                12,
                fixture::expected_f12_wave(),
                fixture::expected_f12_roc(),
            ),
            (
                14,
                fixture::expected_f14_wave(),
                fixture::expected_f14_roc(),
            ),
            (
                16,
                fixture::expected_f16_wave(),
                fixture::expected_f16_roc(),
            ),
            (
                19,
                fixture::expected_f19_wave(),
                fixture::expected_f19_roc(),
            ),
            (
                21,
                fixture::expected_f21_wave(),
                fixture::expected_f21_roc(),
            ),
            (
                24,
                fixture::expected_f24_wave(),
                fixture::expected_f24_roc(),
            ),
            (
                30,
                fixture::expected_f30_wave(),
                fixture::expected_f30_roc(),
            ),
            (
                40,
                fixture::expected_f40_wave(),
                fixture::expected_f40_roc(),
            ),
            (
                60,
                fixture::expected_f60_wave(),
                fixture::expected_f60_roc(),
            ),
            (
                80,
                fixture::expected_f80_wave(),
                fixture::expected_f80_roc(),
            ),
            (
                100,
                fixture::expected_f100_wave(),
                fixture::expected_f100_roc(),
            ),
            (
                200,
                fixture::expected_f200_wave(),
                fixture::expected_f200_roc(),
            ),
            (
                250,
                fixture::expected_f250_wave(),
                fixture::expected_f250_roc(),
            ),
            (
                252,
                fixture::expected_f252_wave(),
                fixture::expected_f252_roc(),
            ),
            (
                253,
                fixture::expected_f253_wave(),
                fixture::expected_f253_roc(),
            ),
        ];
        let input = fixture::testdata::test_input();
        for (fundamental, wave, roc) in cases {
            assert_eq!(wave.len(), 252);
            assert_eq!(roc.len(), 252);
            let mut subject = FourierSeriesAnalysis::new(&Params {
                fundamental,
                ..Default::default()
            })
            .unwrap();
            for _ in 0..2 {
                subject.reset();
                assert!(!subject.is_primed());
                for (i, price) in input.iter().enumerate() {
                    if i == 3 || i == fundamental - 1 {
                        let skipped = subject.update(f64::NAN);
                        assert!(skipped.wave.is_nan() && skipped.roc.is_nan());
                    }
                    let actual = subject.update(*price);
                    check_value(actual.wave, wave[i]);
                    check_value(actual.roc, roc[i]);
                    assert_eq!(subject.is_primed(), i + 1 >= fundamental);
                }
            }
        }
    }
    #[test]
    fn metadata_configuration_and_components() {
        let mut params = Params::default();
        let subject = FourierSeriesAnalysis::new(&params).unwrap();
        params.fundamental = 7;
        assert_eq!(params.fundamental, 7);
        let mut copied = subject.parameters();
        copied.fundamental = 9;
        assert_eq!(copied.fundamental, 9);
        assert_eq!(subject.fundamental(), 20);
        assert_eq!(subject.bandwidth(), 0.1);
        let meta = subject.metadata();
        assert_eq!(meta.identifier, Identifier::FourierSeriesAnalysis);
        assert_eq!(meta.mnemonic, "fsa(20)");
        assert_eq!(meta.outputs.len(), 2);
        assert_eq!(
            meta.outputs[0].kind,
            FourierSeriesAnalysisOutput::Wave as i32
        );
        assert_eq!(
            meta.outputs[1].kind,
            FourierSeriesAnalysisOutput::ROC as i32
        );
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);
        assert_eq!(meta.outputs[1].mnemonic, "fsa-roc(20)");
        let choices = [
            (None, None, None, "fsa(20)"),
            (Some(BarComponent::High), None, None, "fsa(20, h)"),
            (None, Some(QuoteComponent::Bid), None, "fsa(20, b)"),
            (None, None, Some(TradeComponent::Volume), "fsa(20, v)"),
            (
                Some(BarComponent::High),
                Some(QuoteComponent::Bid),
                None,
                "fsa(20, h, b)",
            ),
            (
                Some(BarComponent::High),
                None,
                Some(TradeComponent::Volume),
                "fsa(20, h, v)",
            ),
            (
                None,
                Some(QuoteComponent::Bid),
                Some(TradeComponent::Volume),
                "fsa(20, b, v)",
            ),
        ];
        for (bar_component, quote_component, trade_component, expected) in choices {
            let subject = FourierSeriesAnalysis::new(&Params {
                bar_component,
                quote_component,
                trade_component,
                ..Default::default()
            })
            .unwrap();
            assert_eq!(subject.metadata().mnemonic, expected);
        }
    }
    #[test]
    fn entity_routing() {
        let wave = fixture::expected_f20_wave();
        let roc = fixture::expected_f20_roc();
        for kind in 0..4 {
            let mut subject = FourierSeriesAnalysis::new(&Params {
                bar_component: Some(BarComponent::High),
                quote_component: Some(QuoteComponent::Bid),
                trade_component: Some(TradeComponent::Volume),
                ..Default::default()
            })
            .unwrap();
            for (i, price) in fixture::testdata::test_input().into_iter().enumerate() {
                let outputs = match kind {
                    0 => subject.update_scalar(&Scalar::new(123, price)),
                    1 => subject.update_bar(&Bar {
                        time: 123,
                        open: 1.0,
                        high: price,
                        low: 2.0,
                        close: 3.0,
                        volume: 4.0,
                    }),
                    2 => subject.update_quote(&Quote {
                        time: 123,
                        bid_price: price,
                        ask_price: 1.0,
                        bid_size: 2.0,
                        ask_size: 3.0,
                    }),
                    _ => subject.update_trade(&Trade {
                        time: 123,
                        price: 1.0,
                        volume: price,
                    }),
                };
                assert_eq!(outputs.len(), 2);
                let actual_wave = outputs[0].downcast_ref::<Scalar>().unwrap();
                let actual_roc = outputs[1].downcast_ref::<Scalar>().unwrap();
                assert_eq!(actual_wave.time, 123);
                assert_eq!(actual_roc.time, 123);
                check_value(actual_wave.value, wave[i]);
                check_value(actual_roc.value, roc[i]);
            }
        }
    }
    #[test]
    fn missing_invalid_and_overflow_samples() {
        let mut subject = FourierSeriesAnalysis::new_default().unwrap();
        let mut oracle = FourierSeriesAnalysis::new_default().unwrap();
        let input = fixture::testdata::test_input();
        for price in &input[..30] {
            subject.update(*price);
            oracle.update(*price);
        }
        let previous = subject.output();
        let skipped = subject.try_update(f64::NAN).unwrap();
        assert!(skipped.wave.is_nan() && skipped.roc.is_nan());
        for price in [f64::INFINITY, f64::NEG_INFINITY, 1e308] {
            assert!(subject.try_update(price).is_err());
            check_pair(subject.output(), previous);
        }
        for price in &input[30..] {
            check_pair(subject.update(*price), oracle.update(*price));
        }
    }
    #[test]
    fn zero_power_and_factory_validation() {
        let mut subject = FourierSeriesAnalysis::new(&Params {
            fundamental: 7,
            ..Default::default()
        })
        .unwrap();
        for i in 0..12 {
            let actual = subject.update(100.0);
            if i < 3 {
                assert_eq!(subject.bp1, [0.0; 3]);
            }
            if i >= 6 {
                assert_eq!(actual.wave, 0.0);
            }
            if i >= 8 {
                assert_eq!(actual.roc, 0.0);
            }
        }
        subject.reset();
        subject.wave1 = 3.0;
        for _ in 0..7 {
            subject.update(100.0);
        }
        assert_eq!(subject.wave(), 3.0);
        for fundamental in [0, 6, usize::MAX] {
            assert!(
                FourierSeriesAnalysis::new(&Params {
                    fundamental,
                    ..Default::default()
                })
                .is_err()
            );
        }
        for json in ["{}", r#"{"fundamental":7}"#, r#"{"barComponent":1}"#] {
            assert_eq!(
                create_indicator(Identifier::FourierSeriesAnalysis, json)
                    .unwrap()
                    .metadata()
                    .outputs
                    .len(),
                2
            );
        }
        for json in [
            r#"{"fundamental":0}"#,
            r#"{"fundamental":6}"#,
            r#"{"fundamental":7.5}"#,
            r#"{"fundamental":true}"#,
            r#"{"fundamental":null}"#,
            r#"{"bandwidth":0.2}"#,
        ] {
            assert!(
                create_indicator(Identifier::FourierSeriesAnalysis, json).is_err(),
                "accepted {json}"
            );
        }
    }
}
