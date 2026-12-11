use crate::entities::bar::Bar;
use crate::entities::quote::Quote;
use crate::entities::scalar::Scalar;
use crate::entities::trade::Trade;
use crate::indicators::core::build_metadata::{OutputText, build_metadata};
use crate::indicators::core::identifier::Identifier;
use crate::indicators::core::indicator::{Indicator, Output};
use crate::indicators::core::metadata::Metadata;

/// Configuration of Ehlers' FM Demodulator (FMD).
pub struct FmDemodulatorParams {
    /// Positive integer smoother critical period, default 30.
    pub period: usize,
    /// Fixed input contract: close_open (default) or close_difference.
    pub input_mode: String,
}

impl Default for FmDemodulatorParams {
    fn default() -> Self {
        Self {
            period: 30,
            input_mode: "close_open".into(),
        }
    }
}

/// FMD's single scalar timing output.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum FmDemodulatorOutput {
    /// Smoothed limited derivative with raw startup seeds.
    Value = 1,
}

/// Builds the FMD mnemonic, including a non-default input mode.
pub fn mnemonic(params: &FmDemodulatorParams) -> String {
    let mode = if params.input_mode == "close_difference" {
        ",close_difference"
    } else {
        ""
    };
    format!("fmd({}{mode})", params.period)
}

/// FM Demodulator (FMD), John F. Ehlers, TASC May 2021.
/// Hard-limits Close-Open with gain 10, then applies a two-pole recurrence.
/// The first two raw derivatives seed output history; limited derivatives seed
/// separate input history. Work and storage are O(1), with no rounded state.
pub struct FmDemodulator {
    period: usize,
    close_difference: bool,
    c1: f64,
    c2: f64,
    c3: f64,
    bars: usize,
    count: usize,
    previous_close: Option<f64>,
    limited1: f64,
    output1: f64,
    output2: f64,
    current_value: f64,
    metadata: Metadata,
}

impl FmDemodulator {
    /// Creates FMD with validated configuration and empty streaming history.
    pub fn new(params: &FmDemodulatorParams) -> Result<Self, String> {
        if params.period == 0 {
            return Err("period must be a positive integer".into());
        }
        let close_difference = match params.input_mode.as_str() {
            "close_open" => false,
            "close_difference" => true,
            _ => return Err("input_mode must be close_open or close_difference".into()),
        };
        let angle = 2.0_f64.sqrt() * std::f64::consts::PI / params.period as f64;
        let a1 = (-angle).exp();
        let c2 = 2.0 * a1 * angle.cos();
        let c3 = -a1 * a1;
        let c1 = 1.0 - c2 - c3;
        if !(a1 > 0.0 && a1 < 1.0) || !c1.is_finite() || c1 <= 0.0 {
            return Err("period must yield numerically resolvable stable coefficients".into());
        }
        let mnemonic = mnemonic(params);
        let description = format!("FM Demodulator (FMD) {mnemonic}");
        let metadata = build_metadata(
            Identifier::FmDemodulator,
            &mnemonic,
            &description,
            &[OutputText {
                mnemonic: mnemonic.clone(),
                description: description.clone(),
            }],
        );
        Ok(Self {
            period: params.period,
            close_difference,
            c1,
            c2,
            c3,
            bars: 0,
            count: 0,
            previous_close: None,
            limited1: 0.0,
            output1: 0.0,
            output2: 0.0,
            current_value: f64::NAN,
            metadata,
        })
    }

    /// Clears all observations while retaining configuration and coefficients.
    pub fn reset(&mut self) {
        self.bars = 0;
        self.count = 0;
        self.previous_close = None;
        self.limited1 = 0.0;
        self.output1 = 0.0;
        self.output2 = 0.0;
        self.current_value = f64::NAN;
    }

    /// Returns the configured smoother critical period.
    pub fn period(&self) -> usize {
        self.period
    }
    /// Returns the fixed input contract.
    pub fn input_mode(&self) -> &'static str {
        if self.close_difference {
            "close_difference"
        } else {
            "close_open"
        }
    }
    /// Returns the NaN-prefix length, independent of IIR settling.
    pub fn warmup_bars(&self) -> usize {
        usize::from(self.close_difference)
    }
    /// Returns the number of accepted price observations.
    pub fn samples_seen(&self) -> usize {
        self.bars
    }
    /// Returns the latest accepted output, or NaN before priming.
    pub fn value(&self) -> f64 {
        self.current_value
    }
    /// Alias for the latest accepted output.
    pub fn output(&self) -> f64 {
        self.current_value
    }
    /// Reports availability after the first valid derivative.
    pub fn is_primed(&self) -> bool {
        self.count > 0
    }

    /// Accepts close/open, or close/None in close_difference mode.
    /// Invalid inputs and arithmetic overflow leave all committed fields unchanged.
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
            Some(
                open_value
                    .filter(|value| value.is_finite())
                    .ok_or_else(|| "one finite open value is required".to_string())?,
            )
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
        let mut limited = 10.0 * derivative;
        if !limited.is_finite() {
            return Err("limiter multiplication overflowed".into());
        }
        if limited > 1.0 {
            limited = 1.0;
        }
        if limited < -1.0 {
            limited = -1.0;
        }
        let current_bar = self.count + 1;
        let mut result = derivative;
        if current_bar >= 3 {
            result = self.c1 * (limited + self.limited1) / 2.0
                + self.c2 * self.output1
                + self.c3 * self.output2;
            if !result.is_finite() {
                return Err("SuperSmoother arithmetic overflowed".into());
            }
        }
        self.limited1 = limited;
        self.output2 = self.output1;
        self.output1 = result;
        self.previous_close = Some(close);
        self.count = current_bar;
        self.bars += 1;
        self.current_value = result;
        Ok(result)
    }

    /// Updates FMD, panicking on invalid input or arithmetic overflow.
    pub fn update(&mut self, close: f64, open_value: Option<f64>) -> f64 {
        self.try_update(close, open_value)
            .unwrap_or_else(|reason| panic!("FmDemodulator::update failed: {reason}"))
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

impl Indicator for FmDemodulator {
    fn is_primed(&self) -> bool {
        FmDemodulator::is_primed(self)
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
    use crate::indicators::core::outputs::shape::Shape;
    use crate::indicators::factory::create_indicator;
    use crate::indicators::john_ehlers::fm_demodulator::testdata::testdata as data;

    fn check_value(actual: f64, expected: f64) {
        if expected.is_nan() {
            assert!(actual.is_nan());
        } else {
            assert!(
                actual.is_finite() && (actual - expected).abs() <= 1e-13,
                "expected {expected:.17}, got {actual:.17}, difference {}",
                actual - expected
            );
        }
    }

    #[test]
    fn reference_cases_and_replay() {
        let closes = data::test_input();
        let opens = data::test_open();
        let highs = data::test_high();
        let lows = data::test_low();
        let cases = [
            (30, data::expected_p30()),
            (1, data::expected_p1()),
            (2, data::expected_p2()),
            (3, data::expected_p3()),
            (5, data::expected_p5()),
            (8, data::expected_p8()),
            (10, data::expected_p10()),
            (14, data::expected_p14()),
            (20, data::expected_p20()),
            (48, data::expected_p48()),
            (60, data::expected_p60()),
            (100, data::expected_p100()),
            (126, data::expected_p126()),
            (252, data::expected_p252()),
        ];
        for (period, expected) in cases {
            let mut detector = FmDemodulator::new(&FmDemodulatorParams {
                period,
                ..Default::default()
            })
            .unwrap();
            assert_eq!(expected.len(), 252);
            assert_eq!(closes.len(), 252);
            assert_eq!(detector.warmup_bars(), 0);
            assert!(!detector.is_primed());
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
                    assert!(detector.is_primed());
                    assert_eq!(detector.samples_seen(), i + 1);
                    assert_eq!(detector.value(), actual);
                    assert_eq!(detector.output(), actual);
                }
                detector.reset();
                assert!(!detector.is_primed());
                assert!(detector.value().is_nan());
                assert_eq!(detector.samples_seen(), 0);
            }
            let mut alternate = FmDemodulator::new(&FmDemodulatorParams {
                period,
                input_mode: "close_difference".into(),
            })
            .unwrap();
            check_value(alternate.update(closes[0], None), f64::NAN);
            assert!(!alternate.is_primed());
            assert_eq!(alternate.warmup_bars(), 1);
            for i in 1..252 {
                assert_eq!(
                    alternate.update(closes[i], None),
                    detector.update(closes[i], Some(closes[i - 1]))
                );
            }
        }
    }

    #[test]
    fn startup_limiter_and_steady_state() {
        let mut detector = FmDemodulator::new(&Default::default()).unwrap();
        assert_eq!(detector.update(10.0, Some(0.0)), 10.0);
        assert_eq!(detector.update(-20.0, Some(0.0)), -20.0);
        let angle = 2.0_f64.sqrt() * std::f64::consts::PI / 30.0;
        let radius = (-angle).exp();
        let feedback1 = 2.0 * radius * angle.cos();
        let feedback2 = -radius * radius;
        check_value(
            detector.update(0.0, Some(0.0)),
            (1.0 - feedback1 - feedback2) * (-1.0) / 2.0 + feedback1 * (-20.0) + feedback2 * 10.0,
        );
        for (derivative, limited) in [
            (0.05, 0.5),
            (-0.05, -0.5),
            (0.1, 1.0),
            (-0.1, -1.0),
            (10.0, 1.0),
            (-10.0, -1.0),
            (0.0, 0.0),
        ] {
            detector.update(derivative, Some(0.0));
            assert_eq!(detector.limited1, limited);
        }
        let mut small = FmDemodulator::new(&Default::default()).unwrap();
        let mut large = FmDemodulator::new(&Default::default()).unwrap();
        for _ in 0..2 {
            small.update(0.0, Some(0.0));
            large.update(0.0, Some(0.0));
        }
        for i in 0..60 {
            let sign = if i % 3 == 0 { -1.0 } else { 1.0 };
            assert_eq!(
                small.update(sign * 0.2, Some(0.0)),
                large.update(sign * 100.0, Some(0.0))
            );
        }
        for (derivative, target) in [(0.0, 0.0), (0.05, 0.5), (2.0, 1.0), (-2.0, -1.0)] {
            let mut filter = FmDemodulator::new(&FmDemodulatorParams {
                period: 10,
                ..Default::default()
            })
            .unwrap();
            let mut value = f64::NAN;
            for _ in 0..300 {
                value = filter.update(derivative, Some(0.0));
            }
            check_value(value, target);
        }
    }

    #[test]
    fn validation_and_transactional_rejection() {
        for period in [0, usize::MAX] {
            assert!(
                FmDemodulator::new(&FmDemodulatorParams {
                    period,
                    ..Default::default()
                })
                .is_err()
            );
        }
        assert!(
            FmDemodulator::new(&FmDemodulatorParams {
                input_mode: "bad".into(),
                ..Default::default()
            })
            .is_err()
        );
        let mut detector = FmDemodulator::new(&Default::default()).unwrap();
        let mut control = FmDemodulator::new(&Default::default()).unwrap();
        let closes = data::test_input();
        let opens = data::test_open();
        for i in 0..20 {
            detector.update(closes[i], Some(opens[i]));
            control.update(closes[i], Some(opens[i]));
        }
        for (close, open) in [
            (f64::NAN, Some(1.0)),
            (1.0, Some(f64::INFINITY)),
            (1.0, None),
            (1e308, Some(-1e308)),
            (1e308, Some(0.0)),
        ] {
            let before = detector.value();
            let count = detector.samples_seen();
            assert!(detector.try_update(close, open).is_err());
            assert_eq!(detector.value(), before);
            assert_eq!(detector.samples_seen(), count);
        }
        assert_eq!(
            detector.update(closes[20], Some(opens[20])),
            control.update(closes[20], Some(opens[20]))
        );
        let mut alternate = FmDemodulator::new(&FmDemodulatorParams {
            input_mode: "close_difference".into(),
            ..Default::default()
        })
        .unwrap();
        assert!(alternate.try_update(1.0, Some(0.0)).is_err());
        assert_eq!(alternate.samples_seen(), 0);
        let mut paired = FmDemodulator::new(&Default::default()).unwrap();
        paired.update(100.0, Some(100.0));
        alternate.update(100.0, None);
        assert_eq!(paired.update(150.0, Some(150.0)), 0.0);
        assert_eq!(alternate.update(150.0, None), 50.0);
        let mut overflow = FmDemodulator::new(&FmDemodulatorParams {
            period: 252,
            ..Default::default()
        })
        .unwrap();
        overflow.update(-1e307, Some(0.0));
        overflow.update(1e307, Some(0.0));
        let mut rejected = false;
        for _ in 0..252 {
            let before = overflow.value();
            let count = overflow.samples_seen();
            if overflow.try_update(0.0, Some(0.0)).is_err() {
                assert_eq!(overflow.value(), before);
                assert_eq!(overflow.samples_seen(), count);
                rejected = true;
                break;
            }
        }
        assert!(rejected);
    }

    #[test]
    fn metadata_entities_and_factory() {
        let detector = create_indicator(Identifier::FmDemodulator, "{}").unwrap();
        let metadata = detector.metadata();
        assert_eq!(metadata.identifier, Identifier::FmDemodulator);
        assert_eq!(metadata.mnemonic, "fmd(30)");
        assert_eq!(metadata.description, "FM Demodulator (FMD) fmd(30)");
        assert_eq!(metadata.outputs.len(), 1);
        assert_eq!(metadata.outputs[0].kind, FmDemodulatorOutput::Value as i32);
        assert_eq!(metadata.outputs[0].shape, Shape::Scalar);
        assert_eq!(metadata.outputs[0].mnemonic, metadata.mnemonic);
        let alternate = create_indicator(
            Identifier::FmDemodulator,
            r#"{"inputMode":"close_difference"}"#,
        )
        .unwrap();
        assert_eq!(alternate.metadata().mnemonic, "fmd(30,close_difference)");
        assert_eq!(
            FmDemodulator::new(&Default::default()).unwrap().period(),
            30
        );
        for json in ["", r#"{"period":1}"#, r#"{"period":252}"#] {
            assert!(create_indicator(Identifier::FmDemodulator, json).is_ok());
        }
        for json in [
            r#"{"period":0}"#,
            r#"{"period":1.5}"#,
            r#"{"period":true}"#,
            r#"{"inputMode":"bad"}"#,
            r#"{"unknown":1}"#,
        ] {
            assert!(create_indicator(Identifier::FmDemodulator, json).is_err());
        }
        let scalar = Scalar::new(1, 10.0);
        let trade = Trade::new(1, 10.0, 1.0);
        let quote = Quote::new(1, 9.0, 11.0, 1.0, 1.0);
        for mode in ["close_open", "close_difference"] {
            let mut detector = FmDemodulator::new(&FmDemodulatorParams {
                input_mode: mode.into(),
                ..Default::default()
            })
            .unwrap();
            assert_eq!(detector.input_mode(), mode);
            for route in 0..3 {
                detector.reset();
                for replay in 0..2 {
                    let output = match route {
                        0 => detector.update_scalar(&scalar),
                        1 => detector.update_trade(&trade),
                        _ => detector.update_quote(&quote),
                    };
                    assert_eq!(output.len(), 1);
                    let scalar = output[0].downcast_ref::<Scalar>().unwrap();
                    assert_eq!(scalar.time, 1);
                    check_value(
                        scalar.value,
                        if mode == "close_difference" {
                            if replay == 0 { f64::NAN } else { 0.0 }
                        } else if route == 2 {
                            2.0
                        } else {
                            0.0
                        },
                    );
                }
            }
        }
    }
}
