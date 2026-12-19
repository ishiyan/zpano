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
use crate::indicators::john_ehlers::roofing_filter::{RoofingFilter, RoofingFilterParams};

/// MESA Stochastic output kinds.
#[repr(u8)]
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum MesaStochasticOutput {
    /// The smoothed stochastic value.
    Value = 1,
}

/// Parameters for Ehlers' MESA Stochastic (MESTO).
#[derive(Debug, Clone, Copy)]
pub struct MesaStochasticParams {
    /// Number of Roofing observations in the window (at least 2). Default 20.
    pub length: usize,
    /// Period of both SuperSmoother stages (at least 2). Default 10.
    pub shortest_cycle_period: f64,
    /// High-pass period (greater than the shortest period). Default 48.
    pub longest_cycle_period: f64,
    /// Input from a bar. Defaults to Close.
    pub bar_component: Option<BarComponent>,
    /// Input from a quote. Defaults to Mid.
    pub quote_component: Option<QuoteComponent>,
    /// Input from a trade. Defaults to Price.
    pub trade_component: Option<TradeComponent>,
}

impl Default for MesaStochasticParams {
    fn default() -> Self {
        Self {
            length: 20,
            shortest_cycle_period: 10.0,
            longest_cycle_period: 48.0,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

pub type Params = MesaStochasticParams;

/// Return the MESA Stochastic reference defaults.
pub fn default_params() -> MesaStochasticParams {
    MesaStochasticParams::default()
}

/// Return the configured indicator mnemonic.
pub fn mnemonic(params: &MesaStochasticParams) -> String {
    let suffix = component_triple_mnemonic(
        params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT),
        params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT),
        params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT),
    );
    format!(
        "mesto({}, {}, {}{suffix})",
        params.length, params.shortest_cycle_period, params.longest_cycle_period
    )
}

/// Streams Ehlers' Roofing Filter, rolling stochastic, and final SuperSmoother
/// from Cycle Analytics for Traders, listing 7-4.
pub struct MesaStochastic {
    metadata: Metadata,
    bar_func: fn(&Bar) -> f64,
    quote_func: fn(&Quote) -> f64,
    trade_func: fn(&Trade) -> f64,

    roofing: RoofingFilter,
    c1: f64,
    c2: f64,
    c3: f64,
    window: Vec<f64>,
    write_index: usize,
    window_count: usize,
    normalized_count: usize,
    previous_stochastic: f64,
    output1: f64,
    output2: f64,
    current_value: f64,
}

impl MesaStochastic {
    /// Create a MESA Stochastic with reference defaults.
    pub fn default_instance() -> Result<Self, String> {
        Self::new(&default_params())
    }

    /// Create a MESA Stochastic with the supplied parameters.
    pub fn new(params: &MesaStochasticParams) -> Result<Self, String> {
        if params.length < 2 {
            return Err("length must be an integer at least 2".to_string());
        }

        let roofing = RoofingFilter::new(&RoofingFilterParams {
            shortest_cycle_period: params.shortest_cycle_period,
            longest_cycle_period: params.longest_cycle_period,
            highpass_poles: 2,
            ..RoofingFilterParams::default()
        })?;
        let smoother_angle = SQRT_2 * PI / params.shortest_cycle_period;
        let a1 = (-smoother_angle).exp();
        let c2 = 2.0 * a1 * smoother_angle.cos();
        let c3 = -a1 * a1;

        let mut window = Vec::new();
        window
            .try_reserve_exact(params.length)
            .map_err(|error| format!("cannot allocate the MESA Stochastic window: {error}"))?;
        window.resize(params.length, 0.0);

        let mnemonic = mnemonic(params);
        let description = format!("MESA Stochastic (MESTO) {mnemonic}");
        let metadata = build_metadata(
            Identifier::MesaStochastic,
            &mnemonic,
            &description,
            &[OutputText {
                mnemonic: mnemonic.clone(),
                description: description.clone(),
            }],
        );
        Ok(Self {
            metadata,
            bar_func: bar_component_value(params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT)),
            quote_func: quote_component_value(
                params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT),
            ),
            trade_func: trade_component_value(
                params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT),
            ),
            roofing,
            c1: 1.0 - c2 - c3,
            c2,
            c3,
            window,
            write_index: 0,
            window_count: 0,
            normalized_count: 0,
            previous_stochastic: 0.0,
            output1: 0.0,
            output2: 0.0,
            current_value: f64::NAN,
        })
    }

    /// Clear the rolling window and all filter histories.
    pub fn reset(&mut self) {
        self.roofing.reset();
        self.window.fill(0.0);
        self.write_index = 0;
        self.window_count = 0;
        self.normalized_count = 0;
        self.previous_stochastic = 0.0;
        self.output1 = 0.0;
        self.output2 = 0.0;
        self.current_value = f64::NAN;
    }

    /// Return the number of observations before the first visible output.
    pub fn warmup_bars(&self) -> usize {
        self.window.len() + 5
    }

    /// Return the latest visible output, or NaN before priming.
    pub fn value(&self) -> f64 {
        self.current_value
    }

    /// Consume a scalar observation and return an error for infinite input.
    pub fn try_update(&mut self, sample: f64) -> Result<f64, String> {
        let roofing = self.roofing.try_update(sample)?;
        if roofing.is_nan() {
            return Ok(f64::NAN);
        }

        let length = self.window.len();
        self.window[self.write_index] = roofing;
        self.write_index = (self.write_index + 1) % length;
        if self.window_count < length {
            self.window_count += 1;
            if self.window_count < length {
                return Ok(f64::NAN);
            }
        }

        let (mut highest, mut lowest) = (roofing, roofing);
        for &value in &self.window {
            if value > highest {
                highest = value;
            }
            if value < lowest {
                lowest = value;
            }
        }
        let span = highest - lowest;
        let stochastic = if span != 0.0 {
            (roofing - lowest) / span
        } else {
            0.5
        };

        let output = self.c1 * (stochastic + self.previous_stochastic) / 2.0
            + self.c2 * self.output1
            + self.c3 * self.output2;
        self.previous_stochastic = stochastic;
        self.output2 = self.output1;
        self.output1 = output;
        if self.normalized_count < 3 {
            self.normalized_count += 1;
            if self.normalized_count < 3 {
                return Ok(f64::NAN);
            }
        }
        self.current_value = output;
        Ok(output)
    }

    /// Consume a scalar observation and panic for infinite input.
    pub fn update(&mut self, sample: f64) -> f64 {
        self.try_update(sample)
            .expect("MesaStochastic::update: sample must be finite or NaN")
    }

    fn update_entity(&mut self, time: i64, sample: f64) -> Output {
        vec![Box::new(Scalar::new(time, self.update(sample)))]
    }
}

impl Indicator for MesaStochastic {
    fn is_primed(&self) -> bool {
        self.normalized_count == 3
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
    use crate::indicators::core::outputs::shape::Shape;
    use crate::indicators::factory::create_indicator;
    use crate::indicators::john_ehlers::mesa_stochastic::testdata as fixtures;
    use fixtures::testdata::{test_high, test_input, test_low, test_open};

    fn assert_value(expected: f64, actual: f64, index: usize) {
        if expected.is_nan() {
            assert!(
                actual.is_nan(),
                "bar {}: expected NaN, got {actual:.17}",
                index + 1
            );
        } else {
            assert!(
                (expected - actual).abs() <= 1e-13,
                "bar {}: expected {expected:.17}, got {actual:.17}",
                index + 1
            );
        }
    }

    #[test]
    fn reference_cases() {
        let cases = [
            (2, 10.0, 48.0, fixtures::expected_n2_lp10_hp48()),
            (5, 10.0, 48.0, fixtures::expected_n5_lp10_hp48()),
            (10, 10.0, 48.0, fixtures::expected_n10_lp10_hp48()),
            (14, 10.0, 48.0, fixtures::expected_n14_lp10_hp48()),
            (20, 10.0, 48.0, fixtures::expected_n20_lp10_hp48()),
            (30, 10.0, 48.0, fixtures::expected_n30_lp10_hp48()),
            (48, 10.0, 48.0, fixtures::expected_n48_lp10_hp48()),
            (100, 10.0, 48.0, fixtures::expected_n100_lp10_hp48()),
            (20, 5.0, 24.0, fixtures::expected_n20_lp5_hp24()),
            (20, 10.5, 48.0, fixtures::expected_n20_lp10_5_hp48()),
            (20, 20.0, 80.0, fixtures::expected_n20_lp20_hp80()),
            (40, 40.0, 80.0, fixtures::expected_n40_lp40_hp80()),
        ];
        let inputs = test_input();
        assert_eq!(inputs.len(), 252);
        let (mut minimum, mut maximum) = (1.0_f64, 0.0_f64);
        for (length, shortest_cycle_period, longest_cycle_period, expected) in cases {
            let mut indicator = MesaStochastic::new(&MesaStochasticParams {
                length,
                shortest_cycle_period,
                longest_cycle_period,
                ..default_params()
            })
            .unwrap();
            let warmup = length + 5;
            assert_eq!(expected.len(), 252);
            assert_eq!(indicator.warmup_bars(), warmup);
            assert!(indicator.value().is_nan() && !indicator.is_primed());
            for (index, (&sample, target)) in inputs.iter().zip(expected).enumerate() {
                let actual = indicator.update(sample);
                assert_value(target, actual, index);
                assert_value(actual, indicator.value(), index);
                assert_eq!(indicator.is_primed(), index >= warmup);
                if !actual.is_nan() {
                    minimum = minimum.min(actual);
                    maximum = maximum.max(actual);
                }
            }
        }
        assert!(minimum < 0.0 && maximum > 1.0);
    }

    #[test]
    fn missing_invalid_and_reset() {
        let inputs = test_input();
        let expected = fixtures::expected_n20_lp10_hp48();
        let mut indicator = MesaStochastic::default_instance().unwrap();
        for _ in 0..2 {
            assert!(indicator.value().is_nan() && !indicator.is_primed());
            for (index, (&sample, &target)) in inputs.iter().zip(&expected).enumerate() {
                let (latest, primed) = (indicator.value(), indicator.is_primed());
                assert!(indicator.update(f64::NAN).is_nan());
                assert!(indicator.try_update(f64::INFINITY).is_err());
                assert!(indicator.try_update(f64::NEG_INFINITY).is_err());
                assert_value(latest, indicator.value(), index);
                assert_eq!(indicator.is_primed(), primed);
                assert_value(target, indicator.update(sample), index);
            }
            indicator.reset();
        }
    }

    #[test]
    fn validation_and_flat_window() {
        for (length, shortest_cycle_period, longest_cycle_period) in [
            (1, 10.0, 48.0),
            (20, 1.5, 48.0),
            (20, f64::NAN, 48.0),
            (20, f64::INFINITY, 48.0),
            (20, 10.0, 10.0),
            (20, 10.0, f64::NAN),
            (20, 10.0, f64::INFINITY),
        ] {
            assert!(
                MesaStochastic::new(&MesaStochasticParams {
                    length,
                    shortest_cycle_period,
                    longest_cycle_period,
                    ..default_params()
                })
                .is_err()
            );
        }
        let mut indicator = MesaStochastic::default_instance().unwrap();
        for _ in 0..252 {
            indicator.update(-7.0);
        }
        assert_value(0.5, indicator.value(), 251);
    }

    #[test]
    fn mnemonics_and_metadata() {
        let (bar, quote, trade) = (
            Some(BarComponent::Open),
            Some(QuoteComponent::Bid),
            Some(TradeComponent::Volume),
        );
        for (bar_component, quote_component, trade_component, suffix) in [
            (None, None, None, ""),
            (bar, None, None, ", o"),
            (None, quote, None, ", b"),
            (None, None, trade, ", v"),
            (bar, quote, None, ", o, b"),
            (bar, None, trade, ", o, v"),
            (None, quote, trade, ", b, v"),
        ] {
            let params = MesaStochasticParams {
                shortest_cycle_period: 10.5,
                bar_component,
                quote_component,
                trade_component,
                ..default_params()
            };
            let expected = format!("mesto(20, 10.5, 48{suffix})");
            let metadata = MesaStochastic::new(&params).unwrap().metadata();
            assert_eq!(mnemonic(&params), expected);
            assert_eq!(metadata.identifier, Identifier::MesaStochastic);
            assert_eq!(metadata.mnemonic, expected);
            assert_eq!(
                metadata.description,
                format!("MESA Stochastic (MESTO) {expected}")
            );
            assert_eq!(metadata.outputs.len(), 1);
            assert_eq!(metadata.outputs[0].kind, MesaStochasticOutput::Value as i32);
            assert_eq!(metadata.outputs[0].shape, Shape::Scalar);
            assert_eq!(metadata.outputs[0].mnemonic, expected);
        }
    }

    #[test]
    fn entities_and_factory() {
        let id = Identifier::MesaStochastic;
        assert_eq!(id.as_str(), "mesaStochastic");
        assert_eq!(Identifier::from_str("mesaStochastic"), Some(id));
        assert_eq!(
            create_indicator(id, "{}").unwrap().metadata().mnemonic,
            "mesto(20, 10, 48)"
        );
        for invalid in [
            r#"{"length":2.5}"#,
            r#"{"length":true}"#,
            r#"{"shortestCyclePeriod":null}"#,
            r#"{"extra":5}"#,
        ] {
            assert!(create_indicator(id, invalid).is_err(), "accepted {invalid}");
        }

        let options = r#"{"length":5,"shortestCyclePeriod":10.5,"longestCyclePeriod":60}"#;
        let configured = r#"{"length":5,"shortestCyclePeriod":10.5,"longestCyclePeriod":60,"barComponent":0,"quoteComponent":0,"tradeComponent":1}"#;
        let mut reference = create_indicator(id, options).unwrap();
        let mut bar_indicator = create_indicator(id, configured).unwrap();
        let mut quote_indicator = create_indicator(id, configured).unwrap();
        let mut trade_indicator = create_indicator(id, configured).unwrap();
        assert_eq!(
            bar_indicator.metadata().mnemonic,
            "mesto(5, 10.5, 60, o, b, v)"
        );
        let (opens, highs, lows) = (test_open(), test_high(), test_low());
        for (index, close) in test_input().into_iter().enumerate() {
            let (open, high, low) = (opens[index], highs[index], lows[index]);
            let time = 1000 + index as i64;
            let expected = reference.update_scalar(&Scalar::new(time, open));
            let target = expected[0].downcast_ref::<Scalar>().unwrap().value;
            let outputs = [
                bar_indicator.update_bar(&Bar::new(time, open, high, low, close, 1000.0)),
                quote_indicator.update_quote(&Quote::new(time, open, high, 1.0, 1.0)),
                trade_indicator.update_trade(&Trade::new(time, close, open)),
            ];
            for output in outputs {
                assert_eq!(output.len(), 1);
                let scalar = output[0].downcast_ref::<Scalar>().unwrap();
                assert_eq!(scalar.time, time);
                assert_value(target, scalar.value, index);
            }
        }
    }
}
