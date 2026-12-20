//! Cyber Cycle oscillator from John Ehlers' May 2004 article The Inverse Fisher Transform.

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

const STARTUP_BARS: u8 = 6;

/// The output series of IFCC.
#[repr(u8)]
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum InverseFisherCyberCycleOutput {
    /// The inverse Fisher-transformed Cyber Cycle.
    Value = 1,
}

/// Configures the Cyber Cycle coefficient and the input components.
pub struct InverseFisherCyberCycleParams {
    /// Coefficient in (0, 1] whose pole (1 - alpha) is below one. Default: 0.07.
    pub alpha: f64,
    /// Bar input component, defaulting to Close.
    pub bar_component: Option<BarComponent>,
    /// Quote input component, defaulting to Mid.
    pub quote_component: Option<QuoteComponent>,
    /// Trade input component, defaulting to Price.
    pub trade_component: Option<TradeComponent>,
}

impl Default for InverseFisherCyberCycleParams {
    fn default() -> Self {
        Self {
            alpha: 0.07,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Returns the mnemonic for the specified parameters.
pub fn mnemonic(params: &InverseFisherCyberCycleParams) -> String {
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
    format!("ifcc({number}{suffix})")
}

/// Applies the inverse Fisher transform to Ehlers' Cyber Cycle.
pub struct InverseFisherCyberCycle {
    line: LineIndicator,
    metadata: Metadata,
    feedforward: f64,
    feedback1: f64,
    feedback2: f64,
    price1: f64,
    price2: f64,
    price3: f64,
    smooth1: f64,
    smooth2: f64,
    cycle1: f64,
    cycle2: f64,
    startup_count: u8,
    current_value: f64,
}

impl InverseFisherCyberCycle {
    /// Creates IFCC with the reference defaults.
    pub fn new_default() -> Result<Self, String> {
        Self::new(&InverseFisherCyberCycleParams::default())
    }

    /// Creates IFCC with the supplied parameters.
    ///
    /// # Errors
    /// Returns an error if alpha is outside (0, 1] or its pole rounds to one.
    pub fn new(params: &InverseFisherCyberCycleParams) -> Result<Self, String> {
        let alpha = params.alpha;
        let pole = 1.0 - alpha;
        if !(alpha > 0.0 && alpha <= 1.0) || pole == 1.0 {
            return Err("alpha must be finite in (0, 1] and produce a pole below one".into());
        }
        let mnemonic = mnemonic(params);
        let description = format!("Inverse Fisher Cyber Cycle (IFCC) {mnemonic}");
        let metadata = build_metadata(
            Identifier::InverseFisherCyberCycle,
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

        let gain = 1.0 - 0.5 * alpha;
        Ok(Self {
            line,
            metadata,
            feedforward: gain * gain,
            feedback1: 2.0 * pole,
            feedback2: pole * pole,
            price1: 0.0,
            price2: 0.0,
            price3: 0.0,
            smooth1: 0.0,
            smooth2: 0.0,
            cycle1: 0.0,
            cycle2: 0.0,
            startup_count: 0,
            current_value: f64::NAN,
        })
    }

    /// Restores zero prehistory and clears the latest value.
    pub fn reset(&mut self) {
        (self.price1, self.price2, self.price3) = (0.0, 0.0, 0.0);
        (self.smooth1, self.smooth2, self.cycle1, self.cycle2) = (0.0, 0.0, 0.0, 0.0);
        self.startup_count = 0;
        self.current_value = f64::NAN;
    }

    /// Returns the number of accepted samples before the first output.
    pub fn warmup_bars(&self) -> usize {
        0
    }

    /// Returns the latest accepted output, or NaN before priming.
    pub fn value(&self) -> f64 {
        self.current_value
    }

    /// Consumes one sample, skipping NaN and rejecting invalid arithmetic.
    ///
    /// # Errors
    /// Returns an error on infinity or overflow without advancing the stream.
    pub fn try_update(&mut self, price: f64) -> Result<f64, String> {
        if price.is_nan() {
            return Ok(f64::NAN);
        }
        if !price.is_finite() {
            return Err("sample must be finite or NaN".into());
        }

        let smooth = (price + 2.0 * self.price1 + 2.0 * self.price2 + self.price3) / 6.0;
        if !smooth.is_finite() {
            return Err("Cyber Cycle smoother overflowed".into());
        }
        let startup = self.startup_count < STARTUP_BARS;
        let cycle = if startup {
            (price - 2.0 * self.price1 + self.price2) / 4.0
        } else {
            self.feedforward * (smooth - 2.0 * self.smooth1 + self.smooth2)
                + self.feedback1 * self.cycle1
                - self.feedback2 * self.cycle2
        };
        if !cycle.is_finite() {
            return Err("Cyber Cycle arithmetic overflowed".into());
        }
        let value = if cycle > 350.0 {
            1.0
        } else if cycle < -350.0 {
            -1.0
        } else {
            let exponential = (2.0 * cycle).exp();
            (exponential - 1.0) / (exponential + 1.0)
        };

        // Preserve both Smooth and raw Cycle seeds for the first recursive bar.
        (self.price1, self.price2, self.price3) = (price, self.price1, self.price2);
        (self.smooth1, self.smooth2) = (smooth, self.smooth1);
        (self.cycle1, self.cycle2) = (cycle, self.cycle1);
        if startup {
            self.startup_count += 1;
        }
        self.current_value = value;
        Ok(value)
    }

    /// Consumes one sample and returns the current IFCC value.
    ///
    /// # Panics
    /// Panics on infinity or overflow. Use [`Self::try_update`] for a fallible update.
    pub fn update(&mut self, price: f64) -> f64 {
        self.try_update(price).expect("invalid IFCC update")
    }
}

impl Indicator for InverseFisherCyberCycle {
    fn is_primed(&self) -> bool {
        self.startup_count > 0
    }

    fn metadata(&self) -> Metadata {
        self.metadata.clone()
    }

    fn update_scalar(&mut self, sample: &Scalar) -> Output {
        let value = self.update(sample.value);
        self.line.update_scalar(sample, |_| value)
    }

    fn update_bar(&mut self, sample: &Bar) -> Output {
        let price = (self.line.bar_func)(sample);
        self.update_scalar(&Scalar::new(sample.time, price))
    }

    fn update_quote(&mut self, sample: &Quote) -> Output {
        let price = (self.line.quote_func)(sample);
        self.update_scalar(&Scalar::new(sample.time, price))
    }

    fn update_trade(&mut self, sample: &Trade) -> Output {
        let price = (self.line.trade_func)(sample);
        self.update_scalar(&Scalar::new(sample.time, price))
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::indicators::core::outputs::shape::Shape;
    use crate::indicators::factory::factory::create_indicator;
    use crate::indicators::john_ehlers::inverse_fisher_cyber_cycle::testdata::testdata;

    #[test]
    fn matches_all_reference_cases() {
        let input = testdata::test_input();
        let cases = [
            (0.001, testdata::expected_a0_001()),
            (0.005, testdata::expected_a0_005()),
            (0.01, testdata::expected_a0_01()),
            (0.03, testdata::expected_a0_03()),
            (0.05, testdata::expected_a0_05()),
            (0.07, testdata::expected_a0_07()),
            (0.1, testdata::expected_a0_1()),
            (0.15, testdata::expected_a0_15()),
            (0.25, testdata::expected_a0_25()),
            (0.5, testdata::expected_a0_5()),
            (0.9, testdata::expected_a0_9()),
            (1.0, testdata::expected_a1()),
        ];
        assert_eq!(input.len(), 252);
        for (alpha, expected) in cases {
            let params = InverseFisherCyberCycleParams {
                alpha,
                ..Default::default()
            };
            let mut subject = InverseFisherCyberCycle::new(&params).unwrap();
            assert_eq!(subject.warmup_bars(), 0);
            assert!(!subject.is_primed());
            assert!(subject.value().is_nan());
            assert_eq!(expected.len(), input.len());
            for (i, (&price, target)) in input.iter().zip(expected).enumerate() {
                let actual = subject.update(price);
                assert!(
                    actual.is_finite() && (actual - target).abs() <= 1e-13,
                    "alpha {alpha}, bar {}: {actual} != {target}",
                    i + 1
                );
                assert!(subject.is_primed());
                assert_eq!(subject.value(), actual);
            }
        }
    }

    #[test]
    fn omits_nan_switches_after_six_samples_and_replays_after_reset() {
        let input = testdata::test_input();
        let mut subject = InverseFisherCyberCycle::new_default().unwrap();
        let mut other = InverseFisherCyberCycle::new(&InverseFisherCyberCycleParams {
            alpha: 1.0,
            ..Default::default()
        })
        .unwrap();
        assert!(subject.update(f64::NAN).is_nan());
        assert!(!subject.is_primed());
        let mut first = [0.0; 7];
        for (i, &price) in input[..6].iter().enumerate() {
            first[i] = subject.update(price);
            assert_eq!(first[i], other.update(price));
        }
        assert!(subject.update(f64::NAN).is_nan());
        assert_eq!(subject.value(), first[5]);
        first[6] = subject.update(input[6]);
        assert!((first[6] - testdata::expected_a0_07()[6]).abs() <= 1e-13);
        assert_ne!(first[6], other.update(input[6]));
        subject.reset();
        assert!(!subject.is_primed());
        assert!(subject.value().is_nan());
        for (&price, expected) in input.iter().zip(first) {
            assert_eq!(subject.update(price), expected);
        }
    }

    #[test]
    fn rejects_invalid_alpha_and_keeps_state_on_update_errors() {
        for alpha in [0.0, -0.01, 1.01, f64::NAN, f64::INFINITY, 1e-300] {
            assert!(
                InverseFisherCyberCycle::new(&InverseFisherCyberCycleParams {
                    alpha,
                    ..Default::default()
                })
                .is_err(),
                "accepted alpha {alpha}"
            );
        }
        for (first, overflow) in [(7e307_f64, "smoother"), (-7e307, "Cycle arithmetic")] {
            let mut subject = InverseFisherCyberCycle::new_default().unwrap();
            let mut control = InverseFisherCyberCycle::new_default().unwrap();
            assert_eq!(subject.update(first), first.signum());
            control.update(first);
            assert!(subject.try_update(7e307).unwrap_err().contains(overflow));
            for invalid in [f64::INFINITY, f64::NEG_INFINITY] {
                assert!(subject.try_update(invalid).is_err());
            }
            assert_eq!(subject.value(), first.signum());
            assert_eq!(subject.update(0.0), control.update(0.0));
            subject.reset();
            assert_eq!(subject.update(4e-20), 0.0);
        }
    }

    #[test]
    fn metadata_and_component_mnemonics() {
        use BarComponent::{Average, Close, Open};
        use QuoteComponent::{Bid, Mid, Weighted};
        use TradeComponent::{Price, Volume};

        let cases = [
            (0.07, None, None, None, "ifcc(0.07)"),
            (0.07, Some(Open), None, None, "ifcc(0.07, o)"),
            (0.07, None, Some(Bid), None, "ifcc(0.07, b)"),
            (0.07, None, None, Some(Volume), "ifcc(0.07, v)"),
            (0.07, Some(Open), Some(Bid), None, "ifcc(0.07, o, b)"),
            (0.07, Some(Open), None, Some(Volume), "ifcc(0.07, o, v)"),
            (0.07, None, Some(Bid), Some(Volume), "ifcc(0.07, b, v)"),
            (1.0, Some(Close), Some(Mid), Some(Price), "ifcc(1)"),
            (
                1e-16,
                Some(Average),
                Some(Weighted),
                Some(Volume),
                "ifcc(1e-16, ohlc/4, (bbs+aas)/(bs+as), v)",
            ),
        ];
        for (alpha, bar_component, quote_component, trade_component, expected) in cases {
            let params = InverseFisherCyberCycleParams {
                alpha,
                bar_component,
                quote_component,
                trade_component,
            };
            assert_eq!(mnemonic(&params), expected);
            let meta = InverseFisherCyberCycle::new(&params).unwrap().metadata();
            assert_eq!(meta.identifier, Identifier::InverseFisherCyberCycle);
            assert_eq!(meta.mnemonic, expected);
            assert_eq!(
                meta.description,
                format!("Inverse Fisher Cyber Cycle (IFCC) {expected}")
            );
            assert_eq!(meta.outputs.len(), 1);
            assert_eq!(
                meta.outputs[0].kind,
                InverseFisherCyberCycleOutput::Value as i32
            );
            assert_eq!(meta.outputs[0].shape, Shape::Scalar);
            assert_eq!(meta.outputs[0].mnemonic, expected);
        }
    }

    #[test]
    fn updates_timestamped_entities_with_default_and_custom_components() {
        let time = 123;
        let scalar = Scalar::new(time, 2.0);
        let bar = Bar::new(
            time,
            testdata::test_open()[0] / 100.0,
            testdata::test_high()[0] / 100.0,
            testdata::test_low()[0] / 100.0,
            testdata::test_input()[0] / 100.0,
            10.0,
        );
        let quote = Quote::new(time, 1.0, 3.0, 4.0, 5.0);
        let trade = Trade::new(time, 2.0, 3.0);
        let custom = InverseFisherCyberCycleParams {
            bar_component: Some(BarComponent::Open),
            quote_component: Some(QuoteComponent::Bid),
            trade_component: Some(TradeComponent::Volume),
            ..Default::default()
        };
        for (params, prices) in [
            (Default::default(), [2.0, bar.close, 2.0, 2.0]),
            (custom, [2.0, bar.open, 1.0, 3.0]),
        ] {
            let mut subject = InverseFisherCyberCycle::new(&params).unwrap();
            let mut control = InverseFisherCyberCycle::new(&params).unwrap();
            for (output, price) in [
                subject.update_scalar(&scalar),
                subject.update_bar(&bar),
                subject.update_quote(&quote),
                subject.update_trade(&trade),
            ]
            .into_iter()
            .zip(prices)
            {
                assert_eq!(output.len(), 1);
                let result = output[0].downcast_ref::<Scalar>().unwrap();
                assert_eq!(result.time, time);
                assert_eq!(result.value, control.update(price));
            }
        }
    }

    #[test]
    fn factory_defaults_overrides_and_invalid_params() {
        let id = Identifier::InverseFisherCyberCycle;
        assert_eq!(Identifier::from_str(id.as_str()), Some(id));
        for (params, expected) in [
            ("{}", "ifcc(0.07)"),
            (r#"{"alpha":0.5,"barComponent":5}"#, "ifcc(0.5, hl/2)"),
        ] {
            let meta = create_indicator(id, params).unwrap().metadata();
            assert_eq!(meta.identifier, id);
            assert_eq!(meta.mnemonic, expected);
        }
        for params in [
            r#"{"alpha":0}"#,
            r#"{"alpha":1e-300}"#,
            r#"{"alpha":null}"#,
            r#"{"alpha":"0.07"}"#,
            r#"{"beta":0.5}"#,
        ] {
            assert!(create_indicator(id, params).is_err(), "accepted {params}");
        }
    }
}
