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
use crate::indicators::core::line_indicator::LineIndicator;
use crate::indicators::core::metadata::Metadata;

const PRIMING_COUNT: usize = 5;

/// Identifies the Even Better Sinewave output.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum EvenBetterSinewaveOutput {
    /// The scalar RMS-normalized waveform.
    Value = 1,
}

/// Parameters for Ehlers' Even Better Sinewave (EBS).
pub struct EvenBetterSinewaveParams {
    /// High-pass cutoff period in bars. Must be finite and at least 5. Default: 40.
    pub duration: f64,
    /// SuperSmoother period in bars. Must be finite and at least 2. Default: 10.
    pub smoothing_period: f64,
    /// Bar input. If unset, Close is used and omitted from the mnemonic.
    pub bar_component: Option<BarComponent>,
    /// Quote input. If unset, Mid is used and omitted from the mnemonic.
    pub quote_component: Option<QuoteComponent>,
    /// Trade input. If unset, Price is used and omitted from the mnemonic.
    pub trade_component: Option<TradeComponent>,
}

impl Default for EvenBetterSinewaveParams {
    fn default() -> Self {
        Self {
            duration: 40.0,
            smoothing_period: 10.0,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Builds the Even Better Sinewave mnemonic.
pub fn mnemonic(params: &EvenBetterSinewaveParams) -> String {
    let suffix = component_triple_mnemonic(
        params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT),
        params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT),
        params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT),
    );
    format!(
        "ebs({}, {}{suffix})",
        params.duration, params.smoothing_period
    )
}

/// John Ehlers' Even Better Sinewave (Cycle Analytics for Traders, Listing 12-1).
pub struct EvenBetterSinewave {
    line: LineIndicator,
    metadata: Metadata,
    pole: f64,
    high_pass_gain: f64,
    c1: f64,
    c2: f64,
    c3: f64,
    previous_sample: f64,
    previous_high_pass: f64,
    previous_filtered: f64,
    older_filtered: f64,
    normalized: f64,
    sample_count: usize,
}

impl EvenBetterSinewave {
    /// Constructs an Even Better Sinewave from validated parameters.
    pub fn new(params: &EvenBetterSinewaveParams) -> Result<Self, String> {
        let duration = params.duration;
        let smoothing_period = params.smoothing_period;
        if !duration.is_finite() || duration < 5.0 {
            return Err("duration must be finite and at least 5".into());
        }
        if !smoothing_period.is_finite() || smoothing_period < 2.0 {
            return Err("smoothing_period must be finite and at least 2".into());
        }

        let high_pass_angle = 2.0 * PI / duration;
        let pole = (1.0 - high_pass_angle.sin()) / high_pass_angle.cos();
        let high_pass_gain = 0.5 * (1.0 + pole);
        let smoother_angle = SQRT_2 * PI / smoothing_period;
        let damping = (-smoother_angle).exp();
        let c2 = 2.0 * damping * smoother_angle.cos();
        let c3 = -damping * damping;
        let c1 = 1.0 - c2 - c3;
        if !(0.0 < pole && pole < 1.0 && 0.0 < damping && damping < 1.0 && c1 > 0.0) {
            return Err("periods must yield resolvable stable filter coefficients".into());
        }

        let text = mnemonic(params);
        let description = format!("Even Better Sinewave (EBS) {text}");
        let metadata = build_metadata(
            Identifier::EvenBetterSinewave,
            &text,
            &description,
            &[OutputText {
                mnemonic: text.clone(),
                description: description.clone(),
            }],
        );
        let line = LineIndicator::new(
            text,
            description,
            bar_component_value(params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT)),
            quote_component_value(params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT)),
            trade_component_value(params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT)),
        );
        Ok(Self {
            line,
            metadata,
            pole,
            high_pass_gain,
            c1,
            c2,
            c3,
            previous_sample: 0.0,
            previous_high_pass: 0.0,
            previous_filtered: 0.0,
            older_filtered: 0.0,
            normalized: 0.0,
            sample_count: 0,
        })
    }

    /// Clears the streaming history and priming state.
    pub fn reset(&mut self) {
        self.previous_sample = 0.0;
        self.previous_high_pass = 0.0;
        self.previous_filtered = 0.0;
        self.older_filtered = 0.0;
        self.normalized = 0.0;
        self.sample_count = 0;
    }

    /// Returns the last accepted public output, or NaN during warm-up.
    pub fn value(&self) -> f64 {
        if self.is_primed() {
            self.normalized
        } else {
            f64::NAN
        }
    }

    /// Consumes a finite observation or returns NaN for a missing sample.
    ///
    /// An invalid sample or arithmetic overflow returns an error without advancing the stream.
    pub fn try_update(&mut self, sample: f64) -> Result<f64, String> {
        if sample.is_nan() {
            return Ok(f64::NAN);
        }
        if sample.is_infinite() {
            return Err("sample must be finite or NaN".into());
        }

        let high_pass = self.high_pass_gain * (sample - self.previous_sample)
            + self.pole * self.previous_high_pass;
        let previous_filtered = self.previous_filtered;
        let older_filtered = self.older_filtered;
        let filtered = self.c1 * (high_pass + self.previous_high_pass) / 2.0
            + self.c2 * previous_filtered
            + self.c3 * older_filtered;
        let mean_wave = (filtered + previous_filtered + older_filtered) / 3.0;
        let mean_power = (filtered * filtered
            + previous_filtered * previous_filtered
            + older_filtered * older_filtered)
            / 3.0;
        let normalized = if mean_power != 0.0 {
            mean_wave / mean_power.sqrt()
        } else {
            self.normalized
        };
        if ![high_pass, filtered, mean_wave, mean_power, normalized]
            .into_iter()
            .all(f64::is_finite)
        {
            return Err("Even Better Sinewave arithmetic overflowed".into());
        }

        self.previous_sample = sample;
        self.previous_high_pass = high_pass;
        self.older_filtered = previous_filtered;
        self.previous_filtered = filtered;
        self.normalized = normalized;
        // The oldest filtered term first has its full feedforward history on sample five.
        if self.sample_count < PRIMING_COUNT {
            self.sample_count += 1;
        }
        Ok(self.value())
    }

    /// Consumes the next sample, panicking on an invalid sample or arithmetic overflow.
    pub fn update(&mut self, sample: f64) -> f64 {
        self.try_update(sample)
            .unwrap_or_else(|reason| panic!("EvenBetterSinewave::update failed: {reason}"))
    }
}

impl Indicator for EvenBetterSinewave {
    fn is_primed(&self) -> bool {
        self.sample_count == PRIMING_COUNT
    }

    fn metadata(&self) -> Metadata {
        self.metadata.clone()
    }

    fn update_scalar(&mut self, sample: &Scalar) -> Output {
        let value = self.update(sample.value);
        vec![Box::new(Scalar::new(sample.time, value))]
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
    use crate::indicators::core::descriptor::descriptor_of;
    use crate::indicators::core::outputs::shape::Shape;
    use crate::indicators::core::pane::Pane;
    use crate::indicators::core::role::Role;
    use crate::indicators::factory::factory::create_indicator;
    use crate::indicators::john_ehlers::even_better_sinewave::testdata as data;
    use data::testdata::{test_high, test_input, test_low, test_open};

    fn assert_value(actual: f64, expected: f64, index: usize) {
        if expected.is_nan() {
            assert!(actual.is_nan(), "bar {index}: expected NaN, got {actual}");
        } else {
            assert!(
                (actual - expected).abs() <= 1e-13,
                "bar {index}: expected {expected:.17}, got {actual:.17}"
            );
        }
    }

    #[test]
    fn matches_all_fixture_series() {
        let input = test_input();
        for (duration, smoothing_period, expected) in [
            (40.0, 10.0, data::expected_d40_lp10_value()),
            (20.0, 10.0, data::expected_d20_lp10_value()),
            (5.0, 10.0, data::expected_d5_lp10_value()),
            (10.0, 10.0, data::expected_d10_lp10_value()),
            (60.0, 10.0, data::expected_d60_lp10_value()),
            (80.0, 10.0, data::expected_d80_lp10_value()),
            (40.5, 10.0, data::expected_d40_5_lp10_value()),
            (40.0, 10.5, data::expected_d40_lp10_5_value()),
            (40.0, 6.0, data::expected_d40_lp6_value()),
            (40.0, 20.0, data::expected_d40_lp20_value()),
            (252.0, 10.0, data::expected_d252_lp10_value()),
            (500.0, 10.0, data::expected_d500_lp10_value()),
        ] {
            let mut indicator = EvenBetterSinewave::new(&EvenBetterSinewaveParams {
                duration,
                smoothing_period,
                ..Default::default()
            })
            .unwrap();
            assert!(!indicator.is_primed());
            assert!(indicator.value().is_nan());
            assert_eq!(expected.len(), input.len());
            for (i, (&sample, want)) in input.iter().zip(expected).enumerate() {
                assert_eq!(want.is_nan(), i < 4);
                assert_value(indicator.update(sample), want, i);
                assert_eq!(indicator.is_primed(), i >= 4);
                assert_value(indicator.value(), want, i);
            }
        }
    }

    #[test]
    fn rejects_invalid_samples_skips_nan_and_resets() {
        let mut indicator = EvenBetterSinewave::new(&Default::default()).unwrap();
        let input = test_input();
        let expected = data::expected_d40_lp10_value();
        for _ in 0..2 {
            assert!(!indicator.is_primed());
            assert!(indicator.value().is_nan());
            for (i, (&sample, &want)) in input.iter().zip(&expected).enumerate() {
                let previous = indicator.value();
                let primed = indicator.is_primed();
                assert!(indicator.try_update(f64::NAN).unwrap().is_nan());
                for invalid in [f64::INFINITY, f64::NEG_INFINITY, 1e308] {
                    assert!(indicator.try_update(invalid).is_err(), "accepted {invalid}");
                }
                assert_value(indicator.value(), previous, i);
                assert_eq!(indicator.is_primed(), primed);
                assert_value(indicator.update(sample), want, i);
            }
            indicator.reset();
        }
    }

    #[test]
    fn retains_the_normalized_value_on_zero_power() {
        let mut zero = EvenBetterSinewave::new(&Default::default()).unwrap();
        for _ in 0..4 {
            assert!(zero.update(0.0).is_nan());
        }
        assert_eq!(zero.update(0.0), 0.0);

        // After the impulse decays, its squared amplitudes underflow to zero.
        let mut tiny = EvenBetterSinewave::new(&EvenBetterSinewaveParams {
            duration: 5.0,
            smoothing_period: 2.0,
            ..Default::default()
        })
        .unwrap();
        tiny.update(1e-159);
        for _ in 0..6 {
            tiny.update(0.0);
        }
        let previous = tiny.value();
        assert!(previous.is_finite());
        assert_ne!(previous, 0.0);
        assert_eq!(tiny.update(0.0), previous);
    }

    #[test]
    fn rejects_invalid_periods() {
        for (duration, smoothing_period) in [
            (4.9, 10.0),
            (40.0, 1.9),
            (f64::NAN, 10.0),
            (40.0, f64::NAN),
            (f64::INFINITY, 10.0),
            (40.0, f64::NEG_INFINITY),
            (1e300, 10.0),
            (40.0, 1e300),
        ] {
            assert!(
                EvenBetterSinewave::new(&EvenBetterSinewaveParams {
                    duration,
                    smoothing_period,
                    ..Default::default()
                })
                .is_err()
            );
        }
    }

    #[test]
    fn routes_entity_inputs_and_preserves_timestamps() {
        let mut scalar = EvenBetterSinewave::new(&Default::default()).unwrap();
        let mut bar_close = EvenBetterSinewave::new(&Default::default()).unwrap();
        let mut bar_open = EvenBetterSinewave::new(&EvenBetterSinewaveParams {
            bar_component: Some(BarComponent::Open),
            ..Default::default()
        })
        .unwrap();
        let mut quote_mid = EvenBetterSinewave::new(&Default::default()).unwrap();
        let mut quote_bid = EvenBetterSinewave::new(&EvenBetterSinewaveParams {
            quote_component: Some(QuoteComponent::Bid),
            ..Default::default()
        })
        .unwrap();
        let mut trade_price = EvenBetterSinewave::new(&Default::default()).unwrap();
        let mut trade_volume = EvenBetterSinewave::new(&EvenBetterSinewaveParams {
            trade_component: Some(TradeComponent::Volume),
            ..Default::default()
        })
        .unwrap();
        let mut open_control = EvenBetterSinewave::new(&Default::default()).unwrap();

        let open = test_open();
        let high = test_high();
        let low = test_low();
        let expected = data::expected_d40_lp10_value();
        for (i, sample) in test_input().into_iter().enumerate() {
            let time = i as i64;
            let bar = Bar::new(time, open[i], high[i], low[i], sample, 1000.0);
            let check = |output: Output, want: f64| {
                assert_eq!(output.len(), 1);
                let value = output[0].downcast_ref::<Scalar>().unwrap();
                assert_eq!(value.time, time);
                assert_value(value.value, want, i);
            };
            let want = expected[i];
            check(scalar.update_scalar(&Scalar::new(time, sample)), want);
            check(bar_close.update_bar(&bar), want);
            check(
                quote_mid.update_quote(&Quote::new(time, sample - 1.0, sample + 1.0, 0.0, 0.0)),
                want,
            );
            check(
                quote_bid.update_quote(&Quote::new(time, sample, sample + 2.0, 0.0, 0.0)),
                want,
            );
            check(
                trade_price.update_trade(&Trade::new(time, sample, 10.0)),
                want,
            );
            check(
                trade_volume.update_trade(&Trade::new(time, 10.0, sample)),
                want,
            );
            check(bar_open.update_bar(&bar), open_control.update(open[i]));
        }
    }

    #[test]
    fn builds_component_mnemonics_and_scalar_metadata() {
        let bar = Some(BarComponent::Open);
        let quote = Some(QuoteComponent::Bid);
        let trade = Some(TradeComponent::Volume);
        for (bar_component, quote_component, trade_component, suffix) in [
            (None, None, None, ""),
            (
                Some(DEFAULT_BAR_COMPONENT),
                Some(DEFAULT_QUOTE_COMPONENT),
                Some(DEFAULT_TRADE_COMPONENT),
                "",
            ),
            (bar, None, None, ", o"),
            (None, quote, None, ", b"),
            (None, None, trade, ", v"),
            (bar, quote, None, ", o, b"),
            (bar, None, trade, ", o, v"),
            (None, quote, trade, ", b, v"),
        ] {
            let params = EvenBetterSinewaveParams {
                bar_component,
                quote_component,
                trade_component,
                ..Default::default()
            };
            let expected = format!("ebs(40, 10{suffix})");
            assert_eq!(mnemonic(&params), expected);
            let metadata = EvenBetterSinewave::new(&params).unwrap().metadata();
            assert_eq!(metadata.identifier, Identifier::EvenBetterSinewave);
            assert_eq!(metadata.mnemonic, expected);
            assert_eq!(
                metadata.description,
                format!("Even Better Sinewave (EBS) {expected}")
            );
            assert_eq!(metadata.outputs.len(), 1);
            assert_eq!(
                metadata.outputs[0].kind,
                EvenBetterSinewaveOutput::Value as i32
            );
            assert_eq!(metadata.outputs[0].shape, Shape::Scalar);
            assert_eq!(metadata.outputs[0].mnemonic, expected);
        }
        let descriptor = descriptor_of(Identifier::EvenBetterSinewave).unwrap();
        assert_eq!(descriptor.outputs[0].role, Role::BoundedOscillator);
        assert_eq!(descriptor.outputs[0].pane, Pane::Own);
    }

    #[test]
    fn factory_defaults_overrides_and_validation() {
        let identifier = Identifier::EvenBetterSinewave;
        assert_eq!(Identifier::from_str("evenBetterSinewave"), Some(identifier));
        assert_eq!(identifier.as_str(), "evenBetterSinewave");
        for (params, expected) in [
            ("{}", "ebs(40, 10)"),
            (
                r#"{"duration":40.5,"smoothingPeriod":10.5,"barComponent":0}"#,
                "ebs(40.5, 10.5, o)",
            ),
            (r#"{"smoothingPeriod":10.5}"#, "ebs(40, 10.5)"),
        ] {
            assert_eq!(
                create_indicator(identifier, params)
                    .unwrap()
                    .metadata()
                    .mnemonic,
                expected
            );
        }
        for invalid in [
            r#"{"duration":4}"#,
            r#"{"smoothingPeriod":1}"#,
            r#"{"smoothingPeriod":false}"#,
            r#"{"duration":null}"#,
            r#"{"duration":1e300}"#,
            r#"{"tradeComponent":99}"#,
        ] {
            assert!(
                create_indicator(identifier, invalid).is_err(),
                "accepted {invalid}"
            );
        }
    }
}
