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

const PEAK_DECAY: f64 = 0.991;
const NAME: &str = "Hilbert Transformer Indicator (HTI)";
const COEFFICIENT_ERROR: &str = "periods must yield resolvable stable filter coefficients";
const OVERFLOW_ERROR: &str = "Hilbert Transformer Indicator arithmetic overflowed";

/// Identifies the HTI scalar outputs in their streaming order.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum HilbertTransformerIndicatorOutput {
    /// The peak-normalized roofing filter output.
    Real = 1,
    /// The normalized quadrature, optionally smoothed.
    Imaginary = 2,
}

/// Parameters for Ehlers' Hilbert Transformer Indicator (HTI).
#[derive(Debug, Clone, Copy)]
pub struct HilbertTransformerIndicatorParams {
    /// High-pass cutoff in bars, at least 5. Default: 48.
    pub highpass_period: f64,
    /// Roofing SuperSmoother period in bars, at least 2. Default: 20.
    pub smoothing_period: f64,
    /// Final SuperSmoother period in bars, at least 2. Default: 10.
    pub quadrature_period: f64,
    /// Apply the final SuperSmoother to normalized quadrature. Default: true.
    pub smooth_imaginary: bool,
    /// Bar input, defaulting to Close.
    pub bar_component: Option<BarComponent>,
    /// Quote input, defaulting to Mid.
    pub quote_component: Option<QuoteComponent>,
    /// Trade input, defaulting to Price.
    pub trade_component: Option<TradeComponent>,
}

impl Default for HilbertTransformerIndicatorParams {
    fn default() -> Self {
        Self {
            highpass_period: 48.0,
            smoothing_period: 20.0,
            quadrature_period: 10.0,
            smooth_imaginary: true,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Builds the indicator mnemonic for the given parameters.
pub fn mnemonic(params: &HilbertTransformerIndicatorParams) -> String {
    let suffix = component_triple_mnemonic(
        params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT),
        params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT),
        params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT),
    );
    format!(
        "hti({}, {}, {}, {}{suffix})",
        params.highpass_period,
        params.smoothing_period,
        params.quadrature_period,
        params.smooth_imaginary
    )
}

/// Real and Imaginary outputs from one observation.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct HilbertTransformerIndicatorResult {
    pub real: f64,
    pub imaginary: f64,
}

/// Snapshot of the committed filter and normalization state.
#[derive(Debug, Clone, Copy, Default, PartialEq)]
pub struct HilbertTransformerIndicatorState {
    pub high_pass: f64,
    pub filtered: f64,
    pub in_phase_peak: f64,
    pub real: f64,
    pub raw_difference: f64,
    pub quadrature_peak: f64,
    pub normalized_quadrature: f64,
    pub imaginary: f64,
}

const UNAVAILABLE_OUTPUT: HilbertTransformerIndicatorResult = HilbertTransformerIndicatorResult {
    real: f64::NAN,
    imaginary: f64::NAN,
};

struct Coefficients {
    c1: f64,
    c2: f64,
    c3: f64,
}

impl Coefficients {
    fn apply(
        &self,
        input: f64,
        previous_input: f64,
        previous_output: f64,
        older_output: f64,
    ) -> f64 {
        self.c1 * (input + previous_input) / 2.0
            + self.c2 * previous_output
            + self.c3 * older_output
    }
}

fn smoother_coefficients(period: f64) -> Result<Coefficients, String> {
    let angle = SQRT_2 * PI / period;
    let damping = (-angle).exp();
    let c2 = 2.0 * damping * angle.cos();
    let c3 = -damping * damping;
    let c1 = 1.0 - c2 - c3;
    if !(0.0 < damping && damping < 1.0 && c1 > 0.0) {
        return Err(COEFFICIENT_ERROR.into());
    }
    Ok(Coefficients { c1, c2, c3 })
}

/// Streams Ehlers' in-phase and quadrature series (Cycle Analytics for Traders, Chapter 14).
pub struct HilbertTransformerIndicator {
    resolved: HilbertTransformerIndicatorParams,
    metadata: Metadata,
    bar_func: fn(&Bar) -> f64,
    quote_func: fn(&Quote) -> f64,
    trade_func: fn(&Trade) -> f64,

    high_pass0: f64,
    high_pass1: f64,
    high_pass2: f64,
    roof_coefficients: Coefficients,
    quadrature_coefficients: Coefficients,

    accepted_samples: usize,
    previous_sample: f64,
    older_sample: f64,
    older_high_pass: f64,
    older_filtered: f64,
    older_imaginary: f64,
    current_state: HilbertTransformerIndicatorState,
}

impl HilbertTransformerIndicator {
    /// Constructs an HTI from validated parameters.
    pub fn new(params: &HilbertTransformerIndicatorParams) -> Result<Self, String> {
        let highpass_period = params.highpass_period;
        let smoothing_period = params.smoothing_period;
        let quadrature_period = params.quadrature_period;
        if !highpass_period.is_finite() || highpass_period < 5.0 {
            return Err("highpass_period must be finite and at least 5".into());
        }
        if !smoothing_period.is_finite() || smoothing_period < 2.0 {
            return Err("smoothing_period must be finite and at least 2".into());
        }
        if !quadrature_period.is_finite() || quadrature_period < 2.0 {
            return Err("quadrature_period must be finite and at least 2".into());
        }

        let angle = (2.0 * PI) / (SQRT_2 * highpass_period);
        let cosine = angle.cos();
        let alpha = (cosine + angle.sin() - 1.0) / cosine;
        let pole = 1.0 - alpha;
        if !(0.0 < pole && pole < 1.0) {
            return Err(COEFFICIENT_ERROR.into());
        }
        let gain = 1.0 - alpha / 2.0;
        let roof_coefficients = smoother_coefficients(smoothing_period)?;
        let quadrature_coefficients = smoother_coefficients(quadrature_period)?;

        let bar_component = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_component = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_component = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
        let resolved = HilbertTransformerIndicatorParams {
            bar_component: Some(bar_component),
            quote_component: Some(quote_component),
            trade_component: Some(trade_component),
            ..*params
        };
        let text = mnemonic(&resolved);
        let arguments = &text["hti".len()..];
        let metadata = build_metadata(
            Identifier::HilbertTransformerIndicator,
            &text,
            &format!("{NAME} {text}"),
            &[
                OutputText {
                    mnemonic: format!("hti-real{arguments}"),
                    description: format!("{NAME} Real"),
                },
                OutputText {
                    mnemonic: format!("hti-imaginary{arguments}"),
                    description: format!("{NAME} Imaginary"),
                },
            ],
        );
        Ok(Self {
            resolved,
            metadata,
            bar_func: bar_component_value(bar_component),
            quote_func: quote_component_value(quote_component),
            trade_func: trade_component_value(trade_component),
            high_pass0: gain * gain,
            high_pass1: 2.0 * pole,
            high_pass2: pole * pole,
            roof_coefficients,
            quadrature_coefficients,
            accepted_samples: 0,
            previous_sample: 0.0,
            older_sample: 0.0,
            older_high_pass: 0.0,
            older_filtered: 0.0,
            older_imaginary: 0.0,
            current_state: HilbertTransformerIndicatorState::default(),
        })
    }

    /// The resolved initialization parameters.
    pub fn parameters(&self) -> HilbertTransformerIndicatorParams {
        self.resolved
    }

    /// The number of accepted observations with unavailable public outputs.
    pub fn warmup_bars(&self) -> usize {
        if self.resolved.smooth_imaginary { 4 } else { 3 }
    }

    /// The number of accepted observations since initialization or reset.
    pub fn samples_seen(&self) -> usize {
        self.accepted_samples
    }

    /// The committed diagnostic snapshot, including during warm-up.
    pub fn state(&self) -> HilbertTransformerIndicatorState {
        self.current_state
    }

    /// The last accepted public output.
    pub fn output(&self) -> HilbertTransformerIndicatorResult {
        if !self.is_primed() {
            return UNAVAILABLE_OUTPUT;
        }
        HilbertTransformerIndicatorResult {
            real: self.current_state.real,
            imaginary: self.current_state.imaginary,
        }
    }

    /// The last accepted public Real value.
    pub fn real(&self) -> f64 {
        self.output().real
    }

    /// The last accepted public Imaginary value.
    pub fn imaginary(&self) -> f64 {
        self.output().imaginary
    }

    /// Clears the histories and restarts the warm-up.
    pub fn reset(&mut self) {
        self.accepted_samples = 0;
        self.previous_sample = 0.0;
        self.older_sample = 0.0;
        self.older_high_pass = 0.0;
        self.older_filtered = 0.0;
        self.older_imaginary = 0.0;
        self.current_state = HilbertTransformerIndicatorState::default();
    }

    /// Advances one observation, or returns two NaNs for a missing observation.
    /// Invalid samples and arithmetic overflow leave the stream untouched.
    pub fn try_update(&mut self, sample: f64) -> Result<HilbertTransformerIndicatorResult, String> {
        if sample.is_nan() {
            return Ok(UNAVAILABLE_OUTPUT);
        }
        if sample.is_infinite() {
            return Err("sample must be finite or NaN".into());
        }

        let previous = self.current_state;
        let high_pass = self.high_pass0 * (sample - 2.0 * self.previous_sample + self.older_sample)
            + self.high_pass1 * previous.high_pass
            - self.high_pass2 * self.older_high_pass;
        let filtered = self.roof_coefficients.apply(
            high_pass,
            previous.high_pass,
            previous.filtered,
            self.older_filtered,
        );
        if !high_pass.is_finite() || !filtered.is_finite() {
            return Err(OVERFLOW_ERROR.into());
        }

        let in_phase_peak = (PEAK_DECAY * previous.in_phase_peak).max(filtered.abs());
        let real = if in_phase_peak != 0.0 {
            filtered / in_phase_peak
        } else {
            previous.real
        };
        let raw_difference = real - previous.real;
        let quadrature_peak = (PEAK_DECAY * previous.quadrature_peak).max(raw_difference.abs());
        let normalized_quadrature = if quadrature_peak != 0.0 {
            raw_difference / quadrature_peak
        } else {
            previous.normalized_quadrature
        };
        let imaginary = if self.resolved.smooth_imaginary {
            self.quadrature_coefficients.apply(
                normalized_quadrature,
                previous.normalized_quadrature,
                previous.imaginary,
                self.older_imaginary,
            )
        } else {
            normalized_quadrature
        };
        if ![
            in_phase_peak,
            real,
            raw_difference,
            quadrature_peak,
            normalized_quadrature,
            imaginary,
        ]
        .into_iter()
        .all(f64::is_finite)
        {
            return Err(OVERFLOW_ERROR.into());
        }

        self.older_sample = self.previous_sample;
        self.previous_sample = sample;
        self.older_high_pass = previous.high_pass;
        self.older_filtered = previous.filtered;
        self.older_imaginary = previous.imaginary;
        self.current_state = HilbertTransformerIndicatorState {
            high_pass,
            filtered,
            in_phase_peak,
            real,
            raw_difference,
            quadrature_peak,
            normalized_quadrature,
            imaginary,
        };
        self.accepted_samples += 1;
        Ok(self.output())
    }

    /// Advances one observation and panics on an invalid sample or arithmetic overflow.
    pub fn update(&mut self, sample: f64) -> HilbertTransformerIndicatorResult {
        self.try_update(sample)
            .unwrap_or_else(|error| panic!("{error}"))
    }

    fn update_entity(&mut self, time: i64, sample: f64) -> Output {
        let result = self.update(sample);
        vec![
            Box::new(Scalar::new(time, result.real)),
            Box::new(Scalar::new(time, result.imaginary)),
        ]
    }
}

impl Indicator for HilbertTransformerIndicator {
    fn is_primed(&self) -> bool {
        self.accepted_samples > self.warmup_bars()
    }

    fn metadata(&self) -> Metadata {
        self.metadata.clone()
    }

    fn update_scalar(&mut self, sample: &Scalar) -> Output {
        self.update_entity(sample.time, sample.value)
    }

    fn update_bar(&mut self, sample: &Bar) -> Output {
        let value = (self.bar_func)(sample);
        self.update_entity(sample.time, value)
    }

    fn update_quote(&mut self, sample: &Quote) -> Output {
        let value = (self.quote_func)(sample);
        self.update_entity(sample.time, value)
    }

    fn update_trade(&mut self, sample: &Trade) -> Output {
        let value = (self.trade_func)(sample);
        self.update_entity(sample.time, value)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::indicators::core::descriptor::descriptor_of;
    use crate::indicators::core::outputs::shape::Shape;
    use crate::indicators::core::pane::Pane;
    use crate::indicators::core::role::Role;
    use crate::indicators::factory::factory::create_indicator;
    use crate::indicators::john_ehlers::hilbert_transformer_indicator::testdata as data;

    fn expect_value(actual: f64, expected: f64, i: usize) {
        if expected.is_nan() {
            assert!(actual.is_nan(), "bar {i}: got {actual}, want NaN");
        } else {
            assert!(
                (actual - expected).abs() <= 1e-13,
                "bar {i}: got {actual}, want {expected}"
            );
        }
    }

    fn expect_result(
        actual: HilbertTransformerIndicatorResult,
        expected: HilbertTransformerIndicatorResult,
        i: usize,
    ) {
        expect_value(actual.real, expected.real, i);
        expect_value(actual.imaginary, expected.imaginary, i);
    }

    #[test]
    fn hilbert_transformer_indicator_reference_fixtures() {
        type Fixture = fn() -> Vec<f64>;
        let cases: [(f64, f64, f64, bool, Fixture, Fixture); 12] = [
            (
                48.0,
                20.0,
                10.0,
                true,
                data::expected_hp48_lp20_qp10_si1_real,
                data::expected_hp48_lp20_qp10_si1_imaginary,
            ),
            (
                48.0,
                20.0,
                10.0,
                false,
                data::expected_hp48_lp20_qp10_si0_real,
                data::expected_hp48_lp20_qp10_si0_imaginary,
            ),
            (
                48.0,
                10.0,
                10.0,
                true,
                data::expected_hp48_lp10_qp10_si1_real,
                data::expected_hp48_lp10_qp10_si1_imaginary,
            ),
            (
                48.0,
                40.0,
                10.0,
                true,
                data::expected_hp48_lp40_qp10_si1_real,
                data::expected_hp48_lp40_qp10_si1_imaginary,
            ),
            (
                48.0,
                20.5,
                10.0,
                true,
                data::expected_hp48_lp20_5_qp10_si1_real,
                data::expected_hp48_lp20_5_qp10_si1_imaginary,
            ),
            (
                48.0,
                20.0,
                10.5,
                true,
                data::expected_hp48_lp20_qp10_5_si1_real,
                data::expected_hp48_lp20_qp10_5_si1_imaginary,
            ),
            (
                48.0,
                20.0,
                2.0,
                true,
                data::expected_hp48_lp20_qp2_si1_real,
                data::expected_hp48_lp20_qp2_si1_imaginary,
            ),
            (
                48.0,
                20.0,
                20.0,
                true,
                data::expected_hp48_lp20_qp20_si1_real,
                data::expected_hp48_lp20_qp20_si1_imaginary,
            ),
            (
                24.0,
                6.0,
                6.0,
                true,
                data::expected_hp24_lp6_qp6_si1_real,
                data::expected_hp24_lp6_qp6_si1_imaginary,
            ),
            (
                80.0,
                20.0,
                10.0,
                true,
                data::expected_hp80_lp20_qp10_si1_real,
                data::expected_hp80_lp20_qp10_si1_imaginary,
            ),
            (
                48.0,
                2.0,
                10.0,
                false,
                data::expected_hp48_lp2_qp10_si0_real,
                data::expected_hp48_lp2_qp10_si0_imaginary,
            ),
            (
                48.0,
                252.0,
                10.0,
                true,
                data::expected_hp48_lp252_qp10_si1_real,
                data::expected_hp48_lp252_qp10_si1_imaginary,
            ),
        ];
        let input = data::testdata::test_input();
        assert_eq!(input.len(), 252);
        for (
            highpass_period,
            smoothing_period,
            quadrature_period,
            smooth_imaginary,
            real,
            imaginary,
        ) in cases
        {
            let params = HilbertTransformerIndicatorParams {
                highpass_period,
                smoothing_period,
                quadrature_period,
                smooth_imaginary,
                ..Default::default()
            };
            let mut subject = HilbertTransformerIndicator::new(&params).unwrap();
            let warmup = if smooth_imaginary { 4 } else { 3 };
            assert_eq!(subject.warmup_bars(), warmup);
            let (real, imaginary) = (real(), imaginary());
            assert_eq!(real.len(), input.len());
            assert_eq!(imaginary.len(), input.len());
            for (i, &sample) in input.iter().enumerate() {
                let expected = HilbertTransformerIndicatorResult {
                    real: real[i],
                    imaginary: imaginary[i],
                };
                assert_eq!(expected.real.is_nan(), i < warmup);
                assert_eq!(expected.imaginary.is_nan(), i < warmup);
                expect_result(subject.update(sample), expected, i);
                expect_value(subject.real(), real[i], i);
                expect_value(subject.imaginary(), imaginary[i], i);
                assert_eq!(subject.is_primed(), i >= warmup);
                assert_eq!(subject.samples_seen(), i + 1);
            }
        }
    }

    #[test]
    fn hilbert_transformer_indicator_reset_and_atomic_rejection() {
        let mut subject = HilbertTransformerIndicator::new(&Default::default()).unwrap();
        let mut control = HilbertTransformerIndicator::new(&Default::default()).unwrap();
        let input = data::testdata::test_input();
        for _ in 0..2 {
            assert_eq!(subject.state(), HilbertTransformerIndicatorState::default());
            assert_eq!(subject.samples_seen(), 0);
            assert!(!subject.is_primed());
            expect_result(subject.output(), UNAVAILABLE_OUTPUT, 0);
            expect_result(subject.update(f64::NAN), UNAVAILABLE_OUTPUT, 0);
            for (i, &sample) in input[..10].iter().enumerate() {
                expect_result(subject.update(sample), control.update(sample), i);
            }
            expect_result(subject.update(7e307), control.update(7e307), 10);
            let (state, count, output) =
                (subject.state(), subject.samples_seen(), subject.output());
            expect_result(subject.update(f64::NAN), UNAVAILABLE_OUTPUT, 11);
            for sample in [f64::INFINITY, f64::NEG_INFINITY, -7e307] {
                assert!(subject.try_update(sample).is_err());
                assert_eq!(
                    (subject.state(), subject.samples_seen(), subject.output()),
                    (state, count, output)
                );
            }
            assert_eq!(subject.update(0.0), control.update(0.0));
            subject.reset();
            control.reset();
        }
    }

    #[test]
    fn hilbert_transformer_indicator_zero_stream_and_invalid_periods() {
        for smooth_imaginary in [true, false] {
            let mut subject =
                HilbertTransformerIndicator::new(&HilbertTransformerIndicatorParams {
                    smooth_imaginary,
                    ..Default::default()
                })
                .unwrap();
            for i in 0..subject.warmup_bars() {
                expect_result(subject.update(0.0), UNAVAILABLE_OUTPUT, i);
            }
            assert_eq!(
                subject.update(0.0),
                HilbertTransformerIndicatorResult {
                    real: 0.0,
                    imaginary: 0.0
                }
            );
        }
        for period in [1.9, f64::NAN, f64::INFINITY, 1e300] {
            for params in [
                HilbertTransformerIndicatorParams {
                    highpass_period: period,
                    ..Default::default()
                },
                HilbertTransformerIndicatorParams {
                    smoothing_period: period,
                    ..Default::default()
                },
                HilbertTransformerIndicatorParams {
                    quadrature_period: period,
                    smooth_imaginary: false,
                    ..Default::default()
                },
            ] {
                assert!(HilbertTransformerIndicator::new(&params).is_err());
            }
        }
    }

    #[test]
    fn hilbert_transformer_indicator_entity_routing() {
        let time = 12345;
        let input = data::testdata::test_input();
        let high = data::testdata::test_high();
        let low = data::testdata::test_low();
        let open = data::testdata::test_open();
        let real = data::expected_hp48_lp20_qp10_si1_real();
        let imaginary = data::expected_hp48_lp20_qp10_si1_imaginary();
        for custom in [false, true] {
            let params = HilbertTransformerIndicatorParams {
                bar_component: custom.then_some(BarComponent::High),
                quote_component: custom.then_some(QuoteComponent::Bid),
                trade_component: custom.then_some(TradeComponent::Volume),
                ..Default::default()
            };
            let mut scalar = HilbertTransformerIndicator::new(&params).unwrap();
            let mut bar = HilbertTransformerIndicator::new(&params).unwrap();
            let mut quote = HilbertTransformerIndicator::new(&params).unwrap();
            let mut trade = HilbertTransformerIndicator::new(&params).unwrap();
            for (i, &sample) in input.iter().take(10).enumerate() {
                let (high, close) = if custom {
                    (sample, sample - 1.0)
                } else {
                    (high[i], sample)
                };
                let (bid, ask) = if custom {
                    (sample, sample + 2.0)
                } else {
                    (sample - 1.0, sample + 1.0)
                };
                let (price, volume) = if custom {
                    (sample + 1.0, sample)
                } else {
                    (sample, sample + 1.0)
                };
                for output in [
                    scalar.update_scalar(&Scalar::new(time, sample)),
                    bar.update_bar(&Bar::new(time, open[i], high, low[i], close, 100.0)),
                    quote.update_quote(&Quote::new(time, bid, ask, 100.0, 100.0)),
                    trade.update_trade(&Trade::new(time, price, volume)),
                ] {
                    assert_eq!(output.len(), 2);
                    let real_output = output[0].downcast_ref::<Scalar>().unwrap();
                    let imaginary_output = output[1].downcast_ref::<Scalar>().unwrap();
                    assert_eq!((real_output.time, imaginary_output.time), (time, time));
                    expect_value(real_output.value, real[i], i);
                    expect_value(imaginary_output.value, imaginary[i], i);
                }
                for subject in [&scalar, &bar, &quote, &trade] {
                    assert_eq!(subject.samples_seen(), i + 1);
                }
            }
        }
    }

    #[test]
    fn hilbert_transformer_indicator_mnemonic_metadata_and_factory() {
        let identifier = Identifier::HilbertTransformerIndicator;
        for mask in 0..8 {
            let params = HilbertTransformerIndicatorParams {
                bar_component: (mask & 1 != 0).then_some(BarComponent::High),
                quote_component: (mask & 2 != 0).then_some(QuoteComponent::Bid),
                trade_component: (mask & 4 != 0).then_some(TradeComponent::Volume),
                ..Default::default()
            };
            let suffix: String = [", h", ", b", ", v"]
                .into_iter()
                .enumerate()
                .filter_map(|(i, text)| (mask & (1 << i) != 0).then_some(text))
                .collect();
            let arguments = format!("(48, 20, 10, true{suffix})");
            let metadata = HilbertTransformerIndicator::new(&params)
                .unwrap()
                .metadata();
            assert_eq!(metadata.identifier, identifier);
            assert_eq!(metadata.mnemonic, format!("hti{arguments}"));
            assert!(metadata.description.contains("(HTI)"));
            assert_eq!(metadata.outputs.len(), 2);
            assert_eq!(
                metadata.outputs[0].kind,
                HilbertTransformerIndicatorOutput::Real as i32
            );
            assert_eq!(
                metadata.outputs[1].kind,
                HilbertTransformerIndicatorOutput::Imaginary as i32
            );
            assert!(
                metadata
                    .outputs
                    .iter()
                    .all(|output| output.shape == Shape::Scalar)
            );
            assert_eq!(metadata.outputs[0].mnemonic, format!("hti-real{arguments}"));
            assert_eq!(
                metadata.outputs[1].mnemonic,
                format!("hti-imaginary{arguments}")
            );
        }
        let descriptor = descriptor_of(identifier).unwrap();
        assert_eq!(descriptor.outputs[0].role, Role::BoundedOscillator);
        assert_eq!(descriptor.outputs[1].role, Role::Oscillator);
        assert!(
            descriptor
                .outputs
                .iter()
                .all(|output| output.pane == Pane::Own)
        );
        assert_eq!(Identifier::from_str(identifier.as_str()), Some(identifier));
        assert_eq!(identifier.as_str(), "hilbertTransformerIndicator");
        assert_eq!(
            create_indicator(identifier, "{}")
                .unwrap()
                .metadata()
                .mnemonic,
            "hti(48, 20, 10, true)"
        );
        let mut raw = create_indicator(
            identifier,
            r#"{"smoothingPeriod":20.5,"smoothImaginary":false,"barComponent":1}"#,
        )
        .unwrap();
        assert_eq!(raw.metadata().mnemonic, "hti(48, 20.5, 10, false, h)");
        for i in 0..4 {
            let output = raw.update_scalar(&Scalar::new(i, 0.0));
            assert_eq!(output.len(), 2);
            assert_eq!(raw.is_primed(), i == 3);
        }
        for params in [
            r#"{"smoothImaginary":0}"#,
            r#"{"smoothImaginary":"false"}"#,
            r#"{"highpassPeriod":null}"#,
            r#"{"extra":5}"#,
        ] {
            assert!(create_indicator(identifier, params).is_err());
        }
    }
}
