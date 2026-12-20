use crate::entities::bar::Bar;
use crate::entities::quote::Quote;
use crate::entities::scalar::Scalar;
use crate::entities::trade::Trade;
use crate::indicators::core::build_metadata::{OutputText, build_metadata};
use crate::indicators::core::identifier::Identifier;
use crate::indicators::core::indicator::{Indicator, Output};
use crate::indicators::core::metadata::Metadata;
use crate::indicators::john_ehlers::moving_average_difference_hann::build_hann_kernel;

/// Configuration for Ehlers' Directional Movement Hann (DMH).
#[derive(Debug, Clone, Copy)]
pub struct DirectionalMovementHannParams {
    /// Number of Hann taps and inverse EMA gain, at least 1.
    pub length: usize,
}

impl Default for DirectionalMovementHannParams {
    fn default() -> Self {
        Self { length: 14 }
    }
}

/// Identifies the scalar DMH value.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum DirectionalMovementHannOutput {
    Value = 1,
}

/// Latest accepted movements, EMA, and DMH. Unavailable values are NaN.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct DirectionalMovementHannState {
    pub upper_move: f64,
    pub lower_move: f64,
    pub plus_dm: f64,
    pub minus_dm: f64,
    pub ema: f64,
    pub dmh: f64,
}

const INITIAL_STATE: DirectionalMovementHannState = DirectionalMovementHannState {
    upper_move: f64::NAN,
    lower_move: f64::NAN,
    plus_dm: f64::NAN,
    minus_dm: f64::NAN,
    ema: 0.0,
    dmh: f64::NAN,
};

/// Builds the DMH mnemonic from the length.
pub fn mnemonic(params: &DirectionalMovementHannParams) -> String {
    format!("dmh({})", params.length)
}

/// Ehlers' Directional Movement using Hann Windowing (TASC, December 2021).
pub struct DirectionalMovementHann {
    metadata: Metadata,
    smoothing_factor: f64,
    retention: f64,
    weights: Vec<f64>,
    coefficient: f64,
    ema_history: Vec<f64>,
    has_previous: bool,
    previous_high: f64,
    previous_low: f64,
    history_count: usize,
    next_index: usize,
    state: DirectionalMovementHannState,
}

impl DirectionalMovementHann {
    /// Constructs a DMH instance with empty streaming history.
    pub fn new(params: &DirectionalMovementHannParams) -> Result<Self, String> {
        let length = params.length;
        if length < 1 {
            return Err("length must be a positive integer".into());
        }
        let mnemonic = mnemonic(params);
        let description = format!("Directional Movement using Hann Windowing (DMH) {mnemonic}");
        let metadata = build_metadata(
            Identifier::DirectionalMovementHann,
            &mnemonic,
            &description,
            &[OutputText {
                mnemonic: mnemonic.clone(),
                description: description.clone(),
            }],
        );
        let (weights, coefficient) = build_hann_kernel(length);
        let smoothing_factor = 1.0 / length as f64;
        Ok(Self {
            metadata,
            smoothing_factor,
            retention: 1.0 - smoothing_factor,
            weights,
            coefficient,
            ema_history: vec![0.0; length],
            has_previous: false,
            previous_high: 0.0,
            previous_low: 0.0,
            history_count: 0,
            next_index: 0,
            state: INITIAL_STATE,
        })
    }

    /// Returns the configured Hann window length.
    pub fn length(&self) -> usize {
        self.weights.len()
    }

    /// Returns the number of leading unavailable outputs on accepted bars.
    pub fn warmup_bars(&self) -> usize {
        self.length()
    }

    /// Returns the latest accepted DMH value, or NaN during warmup.
    pub fn value(&self) -> f64 {
        self.state.dmh
    }

    /// Returns the most recent accepted diagnostic snapshot.
    pub fn state(&self) -> DirectionalMovementHannState {
        self.state
    }

    /// Restores the zero EMA seed and discards accepted history.
    pub fn reset(&mut self) {
        self.has_previous = false;
        self.previous_high = 0.0;
        self.previous_low = 0.0;
        self.history_count = 0;
        self.next_index = 0;
        self.state = INITIAL_STATE;
    }

    /// Consumes a high/low pair, skipping NaN and rejecting invalid arithmetic.
    pub fn try_update(&mut self, high: f64, low: f64) -> Result<f64, String> {
        if high.is_nan() || low.is_nan() {
            return Ok(f64::NAN);
        }
        if !high.is_finite() || !low.is_finite() || high < low {
            return Err("high and low must be finite with high >= low".into());
        }
        if !self.has_previous {
            self.previous_high = high;
            self.previous_low = low;
            self.has_previous = true;
            return Ok(f64::NAN);
        }

        let upper_move = high - self.previous_high;
        let lower_move = self.previous_low - low;
        if !upper_move.is_finite() || !lower_move.is_finite() {
            return Err("directional price differences overflowed".into());
        }
        let (mut plus_dm, mut minus_dm) = (0.0, 0.0);
        if upper_move > lower_move && upper_move > 0.0 {
            plus_dm = upper_move;
        } else if lower_move > upper_move && lower_move > 0.0 {
            minus_dm = lower_move;
        }

        let ema = self.smoothing_factor * (plus_dm - minus_dm) + self.retention * self.state.ema;
        if !ema.is_finite() {
            return Err("DMH EMA overflowed".into());
        }

        let length = self.length();
        let mut dmh = f64::NAN;
        if self.history_count >= length - 1 {
            // Evaluate the prospective window before replacing its oldest observation.
            let mut sum = 0.0;
            sum += self.weights[0] * ema;
            let mut index = self.next_index;
            for weight in &self.weights[1..] {
                if index == 0 {
                    index = length;
                }
                index -= 1;
                sum += weight * self.ema_history[index];
            }
            if !sum.is_finite() {
                return Err("DMH Hann weighted sum overflowed".into());
            }
            dmh = if self.coefficient != 0.0 {
                sum / self.coefficient
            } else {
                0.0
            };
            if !dmh.is_finite() {
                return Err("DMH output overflowed".into());
            }
        }

        self.ema_history[self.next_index] = ema;
        self.next_index = (self.next_index + 1) % length;
        self.history_count = (self.history_count + 1).min(length);
        self.previous_high = high;
        self.previous_low = low;
        self.state = DirectionalMovementHannState {
            upper_move,
            lower_move,
            plus_dm,
            minus_dm,
            ema,
            dmh,
        };
        Ok(dmh)
    }

    /// Consumes a high/low pair and panics on invalid input or arithmetic.
    pub fn update(&mut self, high: f64, low: f64) -> f64 {
        self.try_update(high, low)
            .unwrap_or_else(|error| panic!("{error}"))
    }

    fn update_entity(&mut self, time: i64, high: f64, low: f64) -> Output {
        vec![Box::new(Scalar::new(time, self.update(high, low)))]
    }
}

impl Indicator for DirectionalMovementHann {
    fn is_primed(&self) -> bool {
        self.history_count == self.length()
    }

    fn metadata(&self) -> Metadata {
        self.metadata.clone()
    }

    fn update_bar(&mut self, sample: &Bar) -> Output {
        self.update_entity(sample.time, sample.high, sample.low)
    }

    fn update_quote(&mut self, sample: &Quote) -> Output {
        self.update_entity(sample.time, sample.ask_price, sample.bid_price)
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
    use crate::indicators::factory::factory::create_indicator;
    use crate::indicators::john_ehlers::directional_movement_hann::testdata::{
        self, testdata as inputs,
    };

    fn subject(length: usize) -> DirectionalMovementHann {
        DirectionalMovementHann::new(&DirectionalMovementHannParams { length }).unwrap()
    }

    #[test]
    fn reference_cases() {
        let open = inputs::test_open();
        let high = inputs::test_high();
        let low = inputs::test_low();
        let close = inputs::test_input();
        assert_eq!([open.len(), high.len(), low.len(), close.len()], [252; 4]);
        let cases = [
            (1, testdata::expected_l1()),
            (2, testdata::expected_l2()),
            (3, testdata::expected_l3()),
            (5, testdata::expected_l5()),
            (8, testdata::expected_l8()),
            (10, testdata::expected_l10()),
            (14, testdata::expected_l14()),
            (20, testdata::expected_l20()),
            (30, testdata::expected_l30()),
            (126, testdata::expected_l126()),
            (251, testdata::expected_l251()),
            (252, testdata::expected_l252()),
        ];
        for (length, expected) in cases {
            assert_eq!(expected.len(), 252);
            let mut subject = subject(length);
            assert_eq!(subject.warmup_bars(), length);
            assert!(!subject.is_primed() && subject.value().is_nan());
            for (i, target) in expected.into_iter().enumerate() {
                let bar = Bar::new(i as i64, open[i], high[i], low[i], close[i], 0.0);
                let outputs = subject.update_bar(&bar);
                assert_eq!(outputs.len(), 1);
                let scalar = outputs[0].downcast_ref::<Scalar>().unwrap();
                let actual = scalar.value;
                assert_eq!(scalar.time, bar.time);
                assert_eq!(subject.is_primed(), i >= length, "length {length}, bar {i}");
                assert_eq!(target.is_nan(), i < length, "length {length}, bar {i}");
                if i < length {
                    assert!(
                        actual.is_nan() && subject.value().is_nan(),
                        "length {length}, bar {i}: got {actual}"
                    );
                } else {
                    assert!(
                        (actual - target).abs() <= 1e-13,
                        "length {length}, bar {i}: got {actual}, want {target}"
                    );
                    assert_eq!(subject.value(), actual);
                }
            }
            if length == 252 {
                assert!(subject.update(high[251], low[251]).is_finite());
                assert!(subject.is_primed());
            }
        }
    }

    #[test]
    fn movement_selection_and_reset() {
        let mut subject = subject(1);
        for _ in 0..2 {
            assert!(!subject.is_primed());
            assert!(subject.update(10.0, 8.0).is_nan());
            assert_eq!(subject.update(13.0, 6.0), 3.0);
            assert_eq!(subject.state().plus_dm, 3.0);
            assert_eq!(subject.update(14.0, 5.0), 0.0);
            assert_eq!(subject.update(13.0, 6.0), 0.0);
            assert_eq!(subject.update(14.0, 3.0), -3.0);
            assert_eq!(
                subject.state(),
                DirectionalMovementHannState {
                    upper_move: 1.0,
                    lower_move: 3.0,
                    plus_dm: 0.0,
                    minus_dm: 3.0,
                    ema: -3.0,
                    dmh: -3.0,
                }
            );
            subject.reset();
            assert_eq!(subject.state().ema, 0.0);
            assert!(subject.value().is_nan());
        }
    }

    #[test]
    fn skipped_and_rejected_updates_are_atomic() {
        let mut subject = subject(1);
        assert!(subject.update(f64::NAN, 0.0).is_nan());
        assert!(subject.update(0.0, 0.0).is_nan());
        assert_eq!(subject.update(1.0, 0.0), 1.0);
        let before = subject.state();
        assert!(subject.update(0.0, f64::NAN).is_nan());
        assert_eq!(subject.state(), before);
        for (high, low) in [
            (f64::INFINITY, 0.0),
            (0.0, f64::NEG_INFINITY),
            (1.0, 2.0),
            (1e308, 0.0),
        ] {
            assert!(subject.try_update(high, low).is_err());
            assert_eq!(subject.state(), before);
        }
        assert_eq!(subject.update(2.0, 0.0), 1.0);

        subject.reset();
        assert!(subject.update(-1e308, -1e308).is_nan());
        assert!(
            subject
                .try_update(1e308, 1e308)
                .unwrap_err()
                .contains("differences overflowed")
        );
        assert!(!subject.is_primed());
        assert_eq!(subject.update(-1e308, -1e308), 0.0);
    }

    #[test]
    fn fixed_entity_adapters() {
        let mut subject = subject(1);
        let time = 123;
        let check = |outputs: Output, expected: f64| {
            assert_eq!(outputs.len(), 1);
            let scalar = outputs[0].downcast_ref::<Scalar>().unwrap();
            assert_eq!(scalar.time, time);
            assert_eq!(scalar.value, expected);
        };
        subject.update_bar(&Bar::new(0, 0.0, 10.0, 8.0, 0.0, 0.0));
        check(
            subject.update_bar(&Bar::new(time, 0.0, 13.0, 6.0, 0.0, 0.0)),
            3.0,
        );
        subject.reset();
        subject.update_quote(&Quote::new(0, 8.0, 10.0, 0.0, 0.0));
        check(
            subject.update_quote(&Quote::new(time, 6.0, 13.0, 0.0, 0.0)),
            3.0,
        );
        subject.reset();
        subject.update_scalar(&Scalar::new(0, 10.0));
        check(subject.update_scalar(&Scalar::new(time, 13.0)), 3.0);
        subject.reset();
        subject.update_trade(&Trade::new(0, 10.0, 0.0));
        check(subject.update_trade(&Trade::new(time, 7.0, 0.0)), -3.0);
    }

    #[test]
    fn metadata_and_factory() {
        let identifier = Identifier::DirectionalMovementHann;
        assert_eq!(identifier.as_str(), "directionalMovementHann");
        assert_eq!(Identifier::from_str(identifier.as_str()), Some(identifier));
        assert_eq!(
            mnemonic(&DirectionalMovementHannParams::default()),
            "dmh(14)"
        );
        for (parameters, mnemonic) in [("{}", "dmh(14)"), (r#"{"length":2}"#, "dmh(2)")] {
            let meta = create_indicator(identifier, parameters).unwrap().metadata();
            let description = format!("Directional Movement using Hann Windowing (DMH) {mnemonic}");
            assert_eq!(meta.identifier, identifier);
            assert_eq!(meta.mnemonic, mnemonic);
            assert_eq!(meta.description, description);
            assert_eq!(meta.outputs.len(), 1);
            assert_eq!(meta.outputs[0].mnemonic, mnemonic);
            assert_eq!(meta.outputs[0].shape, Shape::Scalar);
            assert_eq!(
                meta.outputs[0].kind,
                DirectionalMovementHannOutput::Value as i32
            );
        }
        for invalid in [
            r#"{"length":0}"#,
            r#"{"length":-1}"#,
            r#"{"length":1.5}"#,
            r#"{"length":true}"#,
            r#"{"length":null}"#,
            r#"{"length":"14"}"#,
            r#"{"barComponent":1}"#,
        ] {
            assert!(
                create_indicator(identifier, invalid).is_err(),
                "accepted {invalid}"
            );
        }
    }
}
