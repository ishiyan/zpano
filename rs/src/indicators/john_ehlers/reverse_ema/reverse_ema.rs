//! Streaming Reverse EMA from John Ehlers' September 2017 TASC article.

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
use crate::indicators::core::line_indicator::LineIndicator;
use crate::indicators::core::metadata::Metadata;

const WARMUP_BARS: usize = 8;
const EXPONENTS: [f64; WARMUP_BARS] = [1.0, 2.0, 4.0, 8.0, 16.0, 32.0, 64.0, 128.0];

/// Configures the Reverse EMA and its input components.
pub struct ReverseEmaParams {
    /// New-sample weight and final subtraction gain. Must be finite and in (0, 1]. Default is 0.1.
    pub alpha: f64,
    /// Bar input component, defaulting to close and omitted from the mnemonic when default.
    pub bar_component: Option<BarComponent>,
    /// Quote input component, defaulting to mid and omitted from the mnemonic when default.
    pub quote_component: Option<QuoteComponent>,
    /// Trade input component, defaulting to price and omitted from the mnemonic when default.
    pub trade_component: Option<TradeComponent>,
}

impl Default for ReverseEmaParams {
    fn default() -> Self {
        Self {
            alpha: 0.1,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Describes the output of the Reverse EMA indicator.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum ReverseEmaOutput {
    /// The difference between the forward EMA and the scaled final reverse stage.
    Value = 1,
}

/// Returns the mnemonic for the specified parameters.
pub fn mnemonic(params: &ReverseEmaParams) -> String {
    let alpha = params.alpha;
    let number = if alpha > 0.0 && alpha < 1e-6 {
        format!("{alpha:e}")
    } else {
        alpha.to_string()
    };
    let suffix = component_triple_mnemonic(
        params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT),
        params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT),
        params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT),
    );
    format!("reema({number}{suffix})")
}

/// A price-unit oscillator with a forward EMA and eight one-bar reverse stages.
pub struct ReverseEma {
    line: LineIndicator,
    metadata: Metadata,
    alpha: f64,
    complement: f64,
    gains: [f64; WARMUP_BARS],
    ema: f64,
    stages: [f64; WARMUP_BARS],
    count: usize,
    current_value: f64,
}

impl ReverseEma {
    /// Creates a Reverse EMA with the supplied parameters.
    ///
    /// # Errors
    /// Returns an error if alpha is outside (0, 1] or is non-finite.
    pub fn new(params: &ReverseEmaParams) -> Result<Self, String> {
        let alpha = params.alpha;
        if !(alpha > 0.0 && alpha <= 1.0) {
            return Err("alpha must be finite and in (0, 1]".into());
        }
        let complement = 1.0 - alpha;
        let gains = EXPONENTS.map(|exponent| complement.powf(exponent));
        let mnemonic = mnemonic(params);
        let description = format!("Reverse EMA (REEMA) {mnemonic}");
        let metadata = build_metadata(
            Identifier::ReverseEma,
            &mnemonic,
            &description,
            &[OutputText {
                mnemonic: mnemonic.clone(),
                description: description.clone(),
            }],
        );
        let line = LineIndicator::new(
            mnemonic,
            description,
            bar_component_value(params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT)),
            quote_component_value(params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT)),
            trade_component_value(params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT)),
        );
        Ok(Self {
            line,
            metadata,
            alpha,
            complement,
            gains,
            ema: 0.0,
            stages: [0.0; WARMUP_BARS],
            count: 0,
            current_value: f64::NAN,
        })
    }

    /// Returns the configured new-sample weight.
    pub fn alpha(&self) -> f64 {
        self.alpha
    }

    /// Returns the number of accepted samples before the first output.
    pub fn warmup_bars(&self) -> usize {
        WARMUP_BARS
    }

    /// Returns the latest published value, or NaN before priming.
    pub fn value(&self) -> f64 {
        self.current_value
    }

    /// Restores zero prehistory and clears the latest value.
    pub fn reset(&mut self) {
        self.ema = 0.0;
        self.stages.fill(0.0);
        self.count = 0;
        self.current_value = f64::NAN;
    }

    /// Consumes one sample, skipping NaN and returning an error on infinities.
    pub fn try_update(&mut self, sample: f64) -> Result<f64, String> {
        if sample.is_nan() {
            return Ok(f64::NAN);
        }
        if !sample.is_finite() {
            return Err("sample must be finite or NaN".into());
        }

        let ema = self.alpha * sample + self.complement * self.ema;
        let mut current_input = ema;
        let mut previous_input = self.ema;
        // The powers define gains. Every stage reads the preceding stage's one-bar history.
        for (gain, stage) in self.gains.iter().zip(&mut self.stages) {
            let old_stage = *stage;
            let new_stage = gain * current_input + previous_input;
            *stage = new_stage;
            current_input = new_stage;
            previous_input = old_stage;
        }

        self.ema = ema;
        if self.count <= WARMUP_BARS {
            self.count += 1;
        }
        if !self.is_primed() {
            return Ok(f64::NAN);
        }

        self.current_value = ema - self.alpha * current_input;
        Ok(self.current_value)
    }

    /// Consumes one sample, panicking on infinite input.
    pub fn update(&mut self, sample: f64) -> f64 {
        self.try_update(sample).expect("invalid REEMA sample")
    }
}

impl Indicator for ReverseEma {
    fn is_primed(&self) -> bool {
        self.count > WARMUP_BARS
    }

    fn metadata(&self) -> Metadata {
        self.metadata.clone()
    }

    fn update_scalar(&mut self, sample: &Scalar) -> Output {
        let value = self.update(sample.value);
        self.line.update_scalar(sample, |_| value)
    }

    fn update_bar(&mut self, sample: &Bar) -> Output {
        let value = (self.line.bar_func)(sample);
        self.update_scalar(&Scalar::new(sample.time, value))
    }

    fn update_quote(&mut self, sample: &Quote) -> Output {
        let value = (self.line.quote_func)(sample);
        self.update_scalar(&Scalar::new(sample.time, value))
    }

    fn update_trade(&mut self, sample: &Trade) -> Output {
        let value = (self.line.trade_func)(sample);
        self.update_scalar(&Scalar::new(sample.time, value))
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::indicators::core::outputs::shape::Shape;
    use crate::indicators::factory::factory::create_indicator;
    use crate::indicators::john_ehlers::reverse_ema::testdata::{self, testdata as inputs};

    #[test]
    fn matches_all_reference_alpha_cases() {
        let input = inputs::test_input();
        let cases = [
            (0.001, testdata::expected_a0_001()),
            (0.005, testdata::expected_a0_005()),
            (0.01, testdata::expected_a0_01()),
            (0.02, testdata::expected_a0_02()),
            (0.05, testdata::expected_a0_05()),
            (0.075, testdata::expected_a0_075()),
            (0.1, testdata::expected_a0_1()),
            (0.15, testdata::expected_a0_15()),
            (0.2, testdata::expected_a0_2()),
            (0.3, testdata::expected_a0_3()),
            (0.5, testdata::expected_a0_5()),
            (0.8, testdata::expected_a0_8()),
            (0.99, testdata::expected_a0_99()),
            (1.0, testdata::expected_a1()),
        ];
        assert_eq!(input.len(), 252);
        for (alpha, expected) in cases {
            assert_eq!(expected.len(), input.len());
            let mut subject = ReverseEma::new(&ReverseEmaParams {
                alpha,
                ..Default::default()
            })
            .unwrap();
            for (i, (&sample, expected)) in input.iter().zip(expected).enumerate() {
                let actual = subject.update(sample);
                assert_eq!(subject.is_primed(), i >= 8, "alpha {alpha}, bar {}", i + 1);
                if expected.is_nan() {
                    assert!(
                        actual.is_nan(),
                        "alpha {alpha}, bar {}: got {actual}, expected NaN",
                        i + 1
                    );
                } else {
                    assert!(
                        (actual - expected).abs() <= 1e-13,
                        "alpha {alpha}, bar {}: got {actual}, expected {expected}",
                        i + 1,
                    );
                }
            }
        }
    }

    #[test]
    fn skips_missing_and_infinite_samples_and_replays_after_reset() {
        let mut subject = ReverseEma::new(&ReverseEmaParams::default()).unwrap();
        let mut control = ReverseEma::new(&ReverseEmaParams::default()).unwrap();
        assert_eq!(subject.alpha(), 0.1);
        assert_eq!(subject.warmup_bars(), 8);
        assert!(!subject.is_primed());
        assert!(subject.value().is_nan());
        let input = inputs::test_input();
        for (i, &sample) in input.iter().enumerate() {
            let latest = subject.value();
            assert!(subject.update(f64::NAN).is_nan());
            for invalid in [f64::INFINITY, f64::NEG_INFINITY] {
                assert!(subject.try_update(invalid).is_err());
            }
            assert_eq!(subject.value().to_bits(), latest.to_bits());
            let actual = subject.update(sample);
            let expected = control.update(sample);
            if i < 8 {
                assert!(actual.is_nan());
            } else {
                assert_eq!(actual, expected);
            }
        }
        assert_eq!(subject.value(), control.value());
        subject.reset();
        assert!(!subject.is_primed());
        assert!(subject.value().is_nan());
        for &sample in &input[..8] {
            assert!(subject.update(sample).is_nan());
        }
        assert!((subject.update(input[8]) - testdata::expected_a0_1()[8]).abs() <= 1e-13);
    }

    #[test]
    fn validates_alpha_and_alpha_one_is_an_exact_eight_bar_difference() {
        for alpha in [0.0, -0.1, 1.001, f64::NAN, f64::INFINITY, f64::NEG_INFINITY] {
            assert!(
                ReverseEma::new(&ReverseEmaParams {
                    alpha,
                    ..Default::default()
                })
                .is_err()
            );
        }
        let small_alpha = ReverseEma::new(&ReverseEmaParams {
            alpha: 1e-300,
            ..Default::default()
        })
        .unwrap();
        assert_eq!(small_alpha.metadata().mnemonic, "reema(1e-300)");
        let mut subject = ReverseEma::new(&ReverseEmaParams {
            alpha: 1.0,
            ..Default::default()
        })
        .unwrap();
        let input = inputs::test_input();
        for (i, &sample) in input.iter().enumerate() {
            let actual = subject.update(sample);
            if i >= 8 {
                assert_eq!(actual, sample - input[i - 8]);
            }
        }
    }

    #[test]
    fn builds_scalar_metadata_and_component_mnemonics() {
        let open = Some(BarComponent::Open);
        let bid = Some(QuoteComponent::Bid);
        let volume = Some(TradeComponent::Volume);
        for (bar_component, quote_component, trade_component, suffix) in [
            (None, None, None, ""),
            (open, None, None, ", o"),
            (None, bid, None, ", b"),
            (None, None, volume, ", v"),
            (open, bid, None, ", o, b"),
            (open, None, volume, ", o, v"),
            (None, bid, volume, ", b, v"),
            (
                Some(BarComponent::Close),
                Some(QuoteComponent::Mid),
                Some(TradeComponent::Price),
                "",
            ),
        ] {
            let params = ReverseEmaParams {
                bar_component,
                quote_component,
                trade_component,
                ..Default::default()
            };
            let expected = format!("reema(0.1{suffix})");
            assert_eq!(mnemonic(&params), expected);
            let metadata = ReverseEma::new(&params).unwrap().metadata();
            assert_eq!(metadata.identifier, Identifier::ReverseEma);
            assert_eq!(metadata.mnemonic, expected);
            assert_eq!(
                metadata.description,
                format!("Reverse EMA (REEMA) {expected}")
            );
            assert_eq!(metadata.outputs.len(), 1);
            assert_eq!(metadata.outputs[0].kind, ReverseEmaOutput::Value as i32);
            assert_eq!(metadata.outputs[0].shape, Shape::Scalar);
            assert_eq!(metadata.outputs[0].mnemonic, expected);
        }
    }

    #[test]
    fn routes_timestamped_entities_through_configured_components() {
        let time = 123;
        let input = inputs::test_input();
        let scalar = Scalar::new(time, 2.0);
        let bar = Bar::new(
            time,
            inputs::test_open()[0],
            inputs::test_high()[0],
            inputs::test_low()[0],
            input[0],
            10.0,
        );
        let quote = Quote::new(time, 1.0, 3.0, 4.0, 5.0);
        let trade = Trade::new(time, 2.0, 3.0);
        let custom = ReverseEmaParams {
            bar_component: Some(BarComponent::Open),
            quote_component: Some(QuoteComponent::Bid),
            trade_component: Some(TradeComponent::Volume),
            ..Default::default()
        };
        for (params, samples) in [
            (Default::default(), [2.0, bar.close, 2.0, 2.0]),
            (custom, [2.0, bar.open, 1.0, 3.0]),
        ] {
            let mut subject = ReverseEma::new(&params).unwrap();
            let mut control = ReverseEma::new(&params).unwrap();
            for &sample in &input[..8] {
                subject.update(sample);
                control.update(sample);
            }
            let outputs = [
                subject.update_scalar(&scalar),
                subject.update_bar(&bar),
                subject.update_quote(&quote),
                subject.update_trade(&trade),
            ];
            for (output, sample) in outputs.into_iter().zip(samples) {
                assert_eq!(output.len(), 1);
                let result = output[0].downcast_ref::<Scalar>().unwrap();
                assert_eq!(result.time, time);
                assert_eq!(result.value, control.update(sample));
            }
        }
    }

    #[test]
    fn factory_defaults_and_overrides() {
        let id = Identifier::ReverseEma;
        assert_eq!(id.as_str(), "reverseEma");
        assert_eq!(Identifier::from_str(id.as_str()), Some(id));
        for (params, expected) in [
            ("{}", "reema(0.1)"),
            (r#"{"alpha":0.5,"barComponent":0}"#, "reema(0.5, o)"),
        ] {
            let metadata = create_indicator(id, params).unwrap().metadata();
            assert_eq!(metadata.identifier, id);
            assert_eq!(metadata.mnemonic, expected);
        }
        for invalid in [
            r#"{"alpha":0}"#,
            r#"{"alpha":null}"#,
            r#"{"alpha":"0.1"}"#,
            r#"{"barComponent":99}"#,
        ] {
            assert!(create_indicator(id, invalid).is_err(), "accepted {invalid}");
        }
    }
}
