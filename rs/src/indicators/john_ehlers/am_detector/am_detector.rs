use crate::entities::bar::Bar;
use crate::entities::quote::Quote;
use crate::entities::scalar::Scalar;
use crate::entities::trade::Trade;
use crate::indicators::core::build_metadata::{OutputText, build_metadata};
use crate::indicators::core::identifier::Identifier;
use crate::indicators::core::indicator::{Indicator, Output};
use crate::indicators::core::metadata::Metadata;

/// Configuration of Ehlers' AM Detector (AMD).
pub struct AmDetectorParams {
    /// Positive number of rectified differences per maximum, default 4.
    pub envelope_length: usize,
    /// Positive number of complete envelopes per average, default 8.
    pub average_length: usize,
    /// Fixed input contract: close_open (default) or close_difference.
    pub input_mode: String,
}

impl Default for AmDetectorParams {
    fn default() -> Self {
        Self {
            envelope_length: 4,
            average_length: 8,
            input_mode: "close_open".into(),
        }
    }
}

/// AMD's single volatility output.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum AmDetectorOutput {
    /// Smoothed amplitude envelope in price units.
    Value = 1,
}

/// Builds the AMD mnemonic, including the non-default input mode.
pub fn mnemonic(params: &AmDetectorParams) -> String {
    let mode = if params.input_mode == "close_difference" {
        ",close_difference"
    } else {
        ""
    };
    format!(
        "amd({},{}{mode})",
        params.envelope_length, params.average_length
    )
}

/// AM Detector (AMD), John F. Ehlers, TASC May 2021.
/// Rectifies Close-Open, takes a complete-window maximum, then averages complete
/// envelopes newest to oldest. Work and storage are O(E+A), without partial
/// windows, fabricated history, or rolling sums.
pub struct AmDetector {
    envelope_length: usize,
    average_length: usize,
    close_difference: bool,
    warmup_bars: usize,
    bars: usize,
    previous_close: Option<f64>,
    rectified: Vec<f64>,
    envelopes: Vec<f64>,
    current_value: f64,
    metadata: Metadata,
}

impl AmDetector {
    /// Creates AMD with validated configuration and empty streaming windows.
    pub fn new(params: &AmDetectorParams) -> Result<Self, String> {
        if params.envelope_length == 0 || params.average_length == 0 {
            return Err("AMD window lengths must be positive integers".into());
        }
        let close_difference = match params.input_mode.as_str() {
            "close_open" => false,
            "close_difference" => true,
            _ => return Err("input_mode must be close_open or close_difference".into()),
        };
        let warmup_bars = (params.envelope_length - 1)
            .checked_add(params.average_length - 1)
            .and_then(|count| count.checked_add(usize::from(close_difference)))
            .ok_or_else(|| "AMD warmup exceeds the integer range".to_string())?;
        let mnemonic = mnemonic(params);
        let description = format!("AM Detector (AMD) {mnemonic}");
        let metadata = build_metadata(
            Identifier::AmDetector,
            &mnemonic,
            &description,
            &[OutputText {
                mnemonic: mnemonic.clone(),
                description: description.clone(),
            }],
        );
        Ok(Self {
            envelope_length: params.envelope_length,
            average_length: params.average_length,
            close_difference,
            warmup_bars,
            bars: 0,
            previous_close: None,
            rectified: Vec::new(),
            envelopes: Vec::new(),
            current_value: f64::NAN,
            metadata,
        })
    }

    /// Clears observations, retaining configuration.
    pub fn reset(&mut self) {
        self.bars = 0;
        self.previous_close = None;
        self.rectified.clear();
        self.envelopes.clear();
        self.current_value = f64::NAN;
    }

    /// Returns the configured maximum-window length.
    pub fn envelope_length(&self) -> usize {
        self.envelope_length
    }
    /// Returns the configured averaging-window length.
    pub fn average_length(&self) -> usize {
        self.average_length
    }
    /// Returns the fixed input contract.
    pub fn input_mode(&self) -> &'static str {
        if self.close_difference {
            "close_difference"
        } else {
            "close_open"
        }
    }
    /// Returns the NaN-prefix length and zero-based first numeric index.
    pub fn warmup_bars(&self) -> usize {
        self.warmup_bars
    }
    /// Returns the accepted observation count.
    pub fn samples_seen(&self) -> usize {
        self.bars
    }
    /// Returns the latest accepted output.
    pub fn value(&self) -> f64 {
        self.current_value
    }
    /// Alias for the latest output.
    pub fn output(&self) -> f64 {
        self.current_value
    }
    /// Reports availability of a complete output, including zero.
    pub fn is_primed(&self) -> bool {
        self.bars > self.warmup_bars
    }

    /// Accepts close/open, or one close with None in close_difference mode.
    /// Invalid inputs and arithmetic overflow leave committed state unchanged.
    pub fn try_update(&mut self, close: f64, open_value: Option<f64>) -> Result<f64, String> {
        if !close.is_finite() {
            return Err("close must be finite".into());
        }
        let reference = if self.close_difference {
            if open_value.is_some() {
                return Err("omit open in close_difference mode".into());
            }
            self.previous_close
        } else {
            let opening = open_value
                .filter(|value| value.is_finite())
                .ok_or_else(|| "one finite open value is required".to_string())?;
            Some(opening)
        };
        let Some(reference) = reference else {
            self.previous_close = Some(close);
            self.bars += 1;
            self.current_value = f64::NAN;
            return Ok(self.current_value);
        };
        let derivative = close - reference;
        if !derivative.is_finite() {
            return Err("bar difference overflowed".into());
        }
        let retained = self.rectified.len().min(self.envelope_length - 1);
        let mut rectified = Vec::with_capacity(retained + 1);
        rectified.push(derivative.abs());
        rectified.extend_from_slice(&self.rectified[..retained]);
        let mut envelopes = self.envelopes.clone();
        let mut result = f64::NAN;
        if rectified.len() == self.envelope_length {
            let mut envelope = rectified[0];
            for &value in &rectified {
                if value > envelope {
                    envelope = value;
                }
            }
            let retained = self.envelopes.len().min(self.average_length - 1);
            envelopes = Vec::with_capacity(retained + 1);
            envelopes.push(envelope);
            envelopes.extend_from_slice(&self.envelopes[..retained]);
            if envelopes.len() == self.average_length {
                let mut sum = 0.0;
                for &value in &envelopes {
                    sum = sum + value;
                    if !sum.is_finite() {
                        return Err("envelope sum overflowed".into());
                    }
                }
                result = sum / self.average_length as f64;
            }
        }
        self.rectified = rectified;
        self.envelopes = envelopes;
        self.previous_close = Some(close);
        self.bars += 1;
        self.current_value = result;
        Ok(result)
    }

    /// Updates AMD, panicking on invalid input or arithmetic overflow.
    pub fn update(&mut self, close: f64, open_value: Option<f64>) -> f64 {
        self.try_update(close, open_value)
            .unwrap_or_else(|reason| panic!("AmDetector::update failed: {reason}"))
    }

    fn update_entity(&mut self, time: i64, close: f64, open_value: f64) -> Output {
        let opening = if self.close_difference {
            None
        } else {
            Some(open_value)
        };
        let value = self.update(close, opening);
        vec![Box::new(Scalar::new(time, value))]
    }
}

impl Indicator for AmDetector {
    fn is_primed(&self) -> bool {
        AmDetector::is_primed(self)
    }
    fn metadata(&self) -> Metadata {
        self.metadata.clone()
    }
    fn update_bar(&mut self, sample: &Bar) -> Output {
        self.update_entity(sample.time, sample.close, sample.open)
    }
    fn update_quote(&mut self, sample: &Quote) -> Output {
        let close = if self.close_difference {
            sample.mid()
        } else {
            sample.ask_price
        };
        self.update_entity(sample.time, close, sample.bid_price)
    }
    fn update_scalar(&mut self, sample: &Scalar) -> Output {
        self.update_entity(sample.time, sample.value, sample.value)
    }
    fn update_trade(&mut self, sample: &Trade) -> Output {
        self.update_entity(sample.time, sample.price, sample.price)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::indicators::factory::create_indicator;
    use crate::indicators::john_ehlers::am_detector::testdata::testdata as data;
    use crate::indicators::john_ehlers::am_detector::testdata::testdata as inputs;

    fn check_value(actual: f64, expected: f64) {
        if expected.is_nan() {
            assert!(actual.is_nan(), "expected NaN, got {actual}");
        } else {
            assert!(
                actual.is_finite() && (actual - expected).abs() <= 1e-13,
                "expected {expected:.17}, got {actual:.17}"
            );
        }
    }

    #[test]
    fn reference_cases_and_close_difference() {
        let closes = inputs::test_input();
        let opens = inputs::test_open();
        let highs = inputs::test_high();
        let lows = inputs::test_low();
        let cases = [
            (4, 8, data::expected_e4_a8()),
            (1, 1, data::expected_e1_a1()),
            (1, 8, data::expected_e1_a8()),
            (4, 1, data::expected_e4_a1()),
            (2, 4, data::expected_e2_a4()),
            (4, 4, data::expected_e4_a4()),
            (4, 16, data::expected_e4_a16()),
            (4, 32, data::expected_e4_a32()),
            (8, 8, data::expected_e8_a8()),
            (8, 16, data::expected_e8_a16()),
            (16, 8, data::expected_e16_a8()),
            (16, 16, data::expected_e16_a16()),
            (32, 32, data::expected_e32_a32()),
            (4, 249, data::expected_e4_a249()),
            (4, 250, data::expected_e4_a250()),
            (252, 1, data::expected_e252_a1()),
        ];
        for (envelope_length, average_length, expected) in cases {
            let mut options = AmDetectorParams {
                envelope_length,
                average_length,
                ..Default::default()
            };
            let mut detector = AmDetector::new(&options).unwrap();
            assert_eq!(expected.len(), 252);
            for replay in 0..2 {
                for i in 0..252 {
                    let actual = if replay == 0 {
                        detector.update(closes[i], Some(opens[i]))
                    } else {
                        let bar = Bar::new(i as i64, opens[i], highs[i], lows[i], closes[i], 1.0);
                        let output = detector.update_bar(&bar);
                        assert_eq!(output.len(), 1);
                        let scalar = output[0].downcast_ref::<Scalar>().unwrap();
                        assert_eq!(scalar.time, bar.time);
                        scalar.value
                    };
                    check_value(actual, expected[i]);
                    assert_eq!(
                        detector.is_primed(),
                        i >= envelope_length + average_length - 2
                    );
                }
                detector.reset();
                assert!(!detector.is_primed() && detector.value().is_nan());
            }
            options.input_mode = "close_difference".into();
            let mut alternate = AmDetector::new(&options).unwrap();
            check_value(alternate.update(closes[0], None), f64::NAN);
            for i in 1..252 {
                check_value(
                    alternate.update(closes[i], None),
                    detector.update(closes[i], Some(closes[i - 1])),
                );
            }
            assert_eq!(alternate.warmup_bars(), detector.warmup_bars() + 1);
        }
    }

    #[test]
    fn analytic_and_transactional() {
        for difference in [0.0_f64, 2.0, -2.0] {
            let mut detector = AmDetector::new(&Default::default()).unwrap();
            for i in 0..20 {
                let actual = detector.update(100.0 + difference, Some(100.0));
                if i >= 10 {
                    assert_eq!(actual, difference.abs());
                }
            }
        }
        let mut detector = AmDetector::new(&Default::default()).unwrap();
        let values: Vec<_> = (0..45)
            .map(|i| detector.update(if i == 20 { 8.0 } else { 0.0 }, Some(0.0)))
            .collect();
        assert_eq!(
            &values[20..32],
            &[1., 2., 3., 4., 4., 4., 4., 4., 3., 2., 1., 0.]
        );
        let mut control = AmDetector::new(&Default::default()).unwrap();
        detector.reset();
        let closes = inputs::test_input();
        let opens = inputs::test_open();
        for i in 0..20 {
            detector.update(closes[i], Some(opens[i]));
            control.update(closes[i], Some(opens[i]));
        }
        for (close, opening) in [
            (f64::NAN, Some(1.0)),
            (1.0, Some(f64::INFINITY)),
            (1.0, None),
            (1e308, Some(-1e308)),
        ] {
            let before = detector.value();
            let count = detector.samples_seen();
            assert!(detector.try_update(close, opening).is_err());
            assert_eq!(detector.value(), before);
            assert_eq!(detector.samples_seen(), count);
        }
        assert_eq!(
            detector.update(closes[20], Some(opens[20])),
            control.update(closes[20], Some(opens[20]))
        );
        let mut overflow = AmDetector::new(&AmDetectorParams {
            envelope_length: 1,
            average_length: 2,
            ..Default::default()
        })
        .unwrap();
        overflow.update(1e308, Some(0.0));
        assert!(overflow.try_update(1e308, Some(0.0)).is_err());
        assert_eq!(overflow.samples_seen(), 1);
        assert_eq!(overflow.update(0.0, Some(0.0)), 5e307);
        let mut paired = AmDetector::new(&AmDetectorParams {
            envelope_length: 1,
            average_length: 1,
            ..Default::default()
        })
        .unwrap();
        let mut alternate = AmDetector::new(&AmDetectorParams {
            envelope_length: 1,
            average_length: 1,
            input_mode: "close_difference".into(),
        })
        .unwrap();
        paired.update(100.0, Some(100.0));
        alternate.update(100.0, None);
        assert_eq!(paired.update(150.0, Some(150.0)), 0.0);
        assert_eq!(alternate.update(150.0, None), 50.0);
        assert!(alternate.try_update(1.0, Some(0.0)).is_err());
    }

    #[test]
    fn metadata_entities_and_factory() {
        let detector = create_indicator(Identifier::AmDetector, "{}").unwrap();
        let metadata = detector.metadata();
        assert_eq!(metadata.mnemonic, "amd(4,8)");
        assert_eq!(metadata.identifier, Identifier::AmDetector);
        assert_eq!(metadata.outputs.len(), 1);
        assert_eq!(metadata.outputs[0].kind, AmDetectorOutput::Value as i32);
        assert_eq!(metadata.outputs[0].mnemonic, metadata.mnemonic);
        for json in [
            r#"{"envelopeLength":0}"#,
            r#"{"averageLength":1.5}"#,
            r#"{"inputMode":"invalid"}"#,
            r#"{"envelopeLength":true}"#,
        ] {
            assert!(create_indicator(Identifier::AmDetector, json).is_err());
        }
        let mut detector = AmDetector::new(&AmDetectorParams {
            envelope_length: 1,
            average_length: 1,
            ..Default::default()
        })
        .unwrap();
        let scalar = Scalar::new(1, 10.0);
        let trade = Trade::new(1, 10.0, 1.0);
        let quote = Quote::new(1, 9.0, 11.0, 1.0, 1.0);
        for (output, want) in [
            (detector.update_scalar(&scalar), 0.0),
            (detector.update_trade(&trade), 0.0),
            (detector.update_quote(&quote), 2.0),
        ] {
            let scalar = output[0].downcast_ref::<Scalar>().unwrap();
            assert_eq!(scalar.time, 1);
            assert_eq!(scalar.value, want);
        }
    }
}
