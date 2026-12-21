//! John F. Ehlers' Rocket RSI (TASC, May 2018).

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

const RATIO_LIMIT: f64 = 0.999;

/// Parameters for Ehlers' Rocket RSI.
pub struct RocketRsiParams {
    /// Real SuperSmoother period, at least three.
    pub smooth_length: f64,
    /// Number of filtered changes, at least one. Momentum uses this length minus one.
    pub rsi_length: usize,
    /// Bar component, defaulting to Close.
    pub bar_component: Option<BarComponent>,
    /// Quote component, defaulting to Mid.
    pub quote_component: Option<QuoteComponent>,
    /// Trade component, defaulting to Price.
    pub trade_component: Option<TradeComponent>,
}

impl Default for RocketRsiParams {
    fn default() -> Self {
        Self {
            smooth_length: 8.0,
            rsi_length: 10,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Describes the Rocket RSI output.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum RocketRsiOutput {
    /// The Fisher-transformed gain/loss ratio of smoothed momentum.
    Value = 1,
}

/// Returns the configured Rocket RSI mnemonic.
pub fn mnemonic(params: &RocketRsiParams) -> String {
    let suffix = component_triple_mnemonic(
        params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT),
        params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT),
        params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT),
    );
    format!(
        "rorsi({}, {}{suffix})",
        params.smooth_length, params.rsi_length
    )
}

/// Fisher-transforms the centered RSI of SuperSmoother-filtered momentum.
pub struct RocketRsi {
    line: LineIndicator,
    metadata: Metadata,
    smooth_length: f64,
    c1: f64,
    c2: f64,
    c3: f64,
    prices: Vec<f64>,
    filtered_history: Vec<f64>,
    price_count: usize,
    price_index: usize,
    previous_momentum: Option<f64>,
    previous_filtered: f64,
    older_filtered: f64,
    filtered_count: usize,
    filtered_index: usize,
    ratio: f64,
    last_output: f64,
}

impl RocketRsi {
    /// Creates a Rocket RSI instance using the supplied parameters.
    pub fn new(params: &RocketRsiParams) -> Result<Self, String> {
        let smooth_length = params.smooth_length;
        if !smooth_length.is_finite() || smooth_length < 3.0 {
            return Err("RORSI smoothing length must be finite and at least 3".into());
        }
        let length = params.rsi_length;
        if length == 0 || length > isize::MAX as usize / size_of::<f64>() {
            return Err("RORSI RSI length must be a positive integer that fits in memory".into());
        }

        let angle = (std::f64::consts::SQRT_2 * std::f64::consts::PI) / smooth_length;
        let pole = (-angle).exp();
        let c2 = 2.0 * pole * angle.cos();
        let c3 = -pole * pole;
        let c1 = 1.0 - c2 - c3;
        if !(0.0 < pole && pole < 1.0 && c1 > 0.0) {
            return Err(
                "RORSI smoothing length must yield representable stable coefficients".into(),
            );
        }

        let mut prices = Vec::new();
        prices
            .try_reserve_exact(length - 1)
            .map_err(|error| error.to_string())?;
        prices.resize(length - 1, 0.0);
        let mut filtered_history = Vec::new();
        filtered_history
            .try_reserve_exact(length)
            .map_err(|error| error.to_string())?;
        filtered_history.resize(length, 0.0);

        let label = mnemonic(params);
        let description = format!("Rocket RSI (RORSI) {label}");
        let metadata = build_metadata(
            Identifier::RocketRsi,
            &label,
            &description,
            &[OutputText {
                mnemonic: label.clone(),
                description: description.clone(),
            }],
        );
        let line = LineIndicator::new(
            label,
            description,
            bar_component_value(params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT)),
            quote_component_value(params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT)),
            trade_component_value(params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT)),
        );
        Ok(Self {
            line,
            metadata,
            smooth_length,
            c1,
            c2,
            c3,
            prices,
            filtered_history,
            price_count: 0,
            price_index: 0,
            previous_momentum: None,
            previous_filtered: 0.0,
            older_filtered: 0.0,
            filtered_count: 0,
            filtered_index: 0,
            ratio: 0.0,
            last_output: f64::NAN,
        })
    }

    /// Returns the configured SuperSmoother period.
    pub fn smooth_length(&self) -> f64 {
        self.smooth_length
    }

    /// Returns the configured number of filtered changes.
    pub fn rsi_length(&self) -> usize {
        self.filtered_history.len()
    }

    /// Returns the number of samples preceding the first available value.
    pub fn warmup_bars(&self) -> usize {
        2 * self.rsi_length()
    }

    /// Returns the latest accepted output, or NaN during warmup.
    pub fn value(&self) -> f64 {
        self.last_output
    }

    /// Discards accepted history and restores the initial filter and ratio seeds.
    pub fn reset(&mut self) {
        self.price_count = 0;
        self.price_index = 0;
        self.previous_momentum = None;
        self.previous_filtered = 0.0;
        self.older_filtered = 0.0;
        self.filtered_count = 0;
        self.filtered_index = 0;
        self.ratio = 0.0;
        self.last_output = f64::NAN;
    }

    /// Processes one sample and rejects invalid input or overflow without changing state.
    pub fn try_update(&mut self, sample: f64) -> Result<f64, String> {
        if !sample.is_finite() {
            return Err("RORSI input must be finite".into());
        }
        if self.price_count < self.prices.len() {
            self.prices[self.price_count] = sample;
            self.price_count += 1;
            return Ok(f64::NAN);
        }

        let momentum = if self.prices.is_empty() {
            0.0
        } else {
            sample - self.prices[self.price_index]
        };
        if !momentum.is_finite() {
            return Err("RORSI momentum must be finite".into());
        }
        let mut filtered = None;
        let mut ratio = self.ratio;
        let mut result = f64::NAN;
        if let Some(previous_momentum) = self.previous_momentum {
            let pair = momentum + previous_momentum;
            let current = self.c1 * pair / 2.0
                + self.c2 * self.previous_filtered
                + self.c3 * self.older_filtered;
            if !pair.is_finite() || !current.is_finite() {
                return Err("RORSI SuperSmoother arithmetic must be finite".into());
            }
            filtered = Some(current);
            if self.filtered_count == self.rsi_length() {
                ratio = self.calculate_ratio(current)?;
                result = 0.5 * ((1.0 + ratio) / (1.0 - ratio)).ln();
            }
        }

        // Commit the candidate only after all its arithmetic has succeeded.
        if !self.prices.is_empty() {
            self.prices[self.price_index] = sample;
            self.price_index = (self.price_index + 1) % self.prices.len();
        }
        self.previous_momentum = Some(momentum);
        if let Some(current) = filtered {
            self.older_filtered = self.previous_filtered;
            self.previous_filtered = current;
            self.filtered_history[self.filtered_index] = current;
            self.filtered_index = (self.filtered_index + 1) % self.rsi_length();
            self.filtered_count = (self.filtered_count + 1).min(self.rsi_length());
        }
        self.ratio = ratio;
        self.last_output = result;
        Ok(result)
    }

    fn calculate_ratio(&self, filtered: f64) -> Result<f64, String> {
        // Treat the candidate as newest, then read the stored filter values backwards.
        let length = self.rsi_length();
        let mut index = self.filtered_index;
        let mut newer = filtered;
        let mut gains = 0.0;
        let mut losses = 0.0;
        for _ in 0..length {
            index = if index == 0 { length - 1 } else { index - 1 };
            let older = self.filtered_history[index];
            let difference = newer - older;
            if !difference.is_finite() {
                return Err("RORSI filtered changes must be finite".into());
            }
            // Preserve the source's left-associated accumulation.
            if difference > 0.0 {
                gains = (gains + newer) - older;
            } else if difference < 0.0 {
                losses = (losses + older) - newer;
            }
            if !gains.is_finite() || !losses.is_finite() {
                return Err("RORSI gain and loss sums must be finite".into());
            }
            newer = older;
        }
        let total = gains + losses;
        let numerator = gains - losses;
        if !total.is_finite() || !numerator.is_finite() {
            return Err("RORSI gain and loss totals must be finite".into());
        }
        if total == 0.0 {
            return Ok(self.ratio);
        }
        let ratio = numerator / total;
        if !ratio.is_finite() {
            return Err("RORSI ratio must be finite".into());
        }
        Ok(ratio.clamp(-RATIO_LIMIT, RATIO_LIMIT))
    }

    /// Processes one sample and panics on invalid input or arithmetic overflow.
    pub fn update(&mut self, sample: f64) -> f64 {
        self.try_update(sample).expect("invalid RORSI update")
    }
}

impl Indicator for RocketRsi {
    fn is_primed(&self) -> bool {
        !self.last_output.is_nan()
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
    use crate::indicators::john_ehlers::rocket_rsi::testdata as data;

    fn subject(smooth_length: f64, rsi_length: usize) -> RocketRsi {
        RocketRsi::new(&RocketRsiParams {
            smooth_length,
            rsi_length,
            ..Default::default()
        })
        .unwrap()
    }

    fn compare(actual: f64, expected: f64, i: usize) {
        if expected.is_nan() {
            assert!(actual.is_nan(), "sample {i}: got {actual}, want NaN");
        } else {
            assert!(
                (actual - expected).abs() <= 1e-13,
                "sample {i}: got {actual}, want {expected}"
            );
        }
    }

    #[test]
    fn reference_series() {
        let input = data::testdata::test_input();
        let cases = [
            (8.0, 10, data::expected_s8_r10()),
            (3.0, 1, data::expected_s3_r1()),
            (3.0, 2, data::expected_s3_r2()),
            (3.0, 5, data::expected_s3_r5()),
            (3.0, 10, data::expected_s3_r10()),
            (5.0, 10, data::expected_s5_r10()),
            (10.0, 10, data::expected_s10_r10()),
            (8.5, 10, data::expected_s8_5_r10()),
            (20.0, 10, data::expected_s20_r10()),
            (8.0, 5, data::expected_s8_r5()),
            (8.0, 8, data::expected_s8_r8()),
            (8.0, 14, data::expected_s8_r14()),
            (8.0, 20, data::expected_s8_r20()),
            (8.0, 30, data::expected_s8_r30()),
            (10.0, 20, data::expected_s10_r20()),
            (20.0, 40, data::expected_s20_r40()),
            (40.0, 80, data::expected_s40_r80()),
            (8.0, 125, data::expected_s8_r125()),
            (8.0, 126, data::expected_s8_r126()),
            (252.0, 10, data::expected_s252_r10()),
        ];
        for (smooth_length, rsi_length, expected) in cases {
            let mut indicator = subject(smooth_length, rsi_length);
            assert_eq!(indicator.smooth_length(), smooth_length);
            assert_eq!(indicator.warmup_bars(), 2 * rsi_length);
            assert_eq!(expected.len(), input.len());
            for (i, (&sample, expected)) in input.iter().zip(expected).enumerate() {
                compare(indicator.update(sample), expected, i);
                compare(indicator.value(), expected, i);
                assert_eq!(indicator.is_primed(), i >= 2 * rsi_length);
            }
        }
    }

    #[test]
    fn clipping_flat_window_and_reset() {
        let limit = 0.5 * (1.999_f64 / (1.0 - 0.999)).ln();
        let mut indicator = subject(3.0, 2);
        for sign in [1.0, -1.0] {
            indicator.reset();
            assert!(!indicator.is_primed());
            assert!(indicator.value().is_nan());
            for i in 0..80 {
                let actual = indicator.update(sign * (i * i) as f64);
                if i >= 70 {
                    compare(actual, sign * limit, i);
                }
            }
        }
        indicator.reset();
        for i in 0..500 {
            let actual = indicator.update(i as f64);
            if i >= 490 {
                compare(actual, limit, i);
            }
        }
        let mut replay = subject(8.5, 10);
        let input = data::testdata::test_input();
        let expected = data::expected_s8_5_r10();
        for _ in 0..2 {
            for (i, (&sample, &expected)) in input.iter().zip(&expected).enumerate() {
                compare(replay.update(sample), expected, i);
            }
            replay.reset();
        }
    }

    #[test]
    fn rejected_updates_preserve_state() {
        let mut indicator = subject(8.0, 2);
        let mut control = subject(8.0, 2);
        for (i, sample) in [-1e308, 0.0].into_iter().enumerate() {
            compare(indicator.update(sample), control.update(sample), i);
            assert!(indicator.try_update(1e308).is_err());
            compare(indicator.value(), control.value(), i);
        }
        for i in 0..5 {
            compare(indicator.update(0.0), control.update(0.0), i);
        }

        let mut replay = subject(8.0, 10);
        let input = data::testdata::test_input();
        let expected = data::expected_s8_r10();
        for (i, (sample, expected)) in input.into_iter().zip(expected).enumerate() {
            if [0, 9, 15, 21].contains(&i) {
                let old_value = replay.value();
                for invalid in [f64::NAN, f64::INFINITY, f64::NEG_INFINITY] {
                    assert!(replay.try_update(invalid).is_err());
                    compare(replay.value(), old_value, i);
                }
            }
            compare(replay.update(sample), expected, i);
        }
    }

    #[test]
    fn entity_inputs_preserve_timestamps() {
        let mut indicator = RocketRsi::new(&RocketRsiParams {
            bar_component: Some(BarComponent::Open),
            quote_component: Some(QuoteComponent::Bid),
            trade_component: Some(TradeComponent::Volume),
            ..Default::default()
        })
        .unwrap();
        let input = data::testdata::test_input();
        let expected = data::expected_s8_r10();
        for kind in 0..4 {
            indicator.reset();
            for (i, (&sample, &expected)) in input.iter().zip(&expected).enumerate() {
                let time = i as i64;
                let output = match kind {
                    0 => indicator.update_scalar(&Scalar::new(time, sample)),
                    1 => indicator.update_bar(&Bar::new(time, sample, 0.0, 0.0, 0.0, 0.0)),
                    2 => indicator.update_quote(&Quote::new(time, sample, 0.0, 0.0, 0.0)),
                    3 => indicator.update_trade(&Trade::new(time, 0.0, sample)),
                    _ => unreachable!(),
                };
                assert_eq!(output.len(), 1);
                let scalar = output[0].downcast_ref::<Scalar>().unwrap();
                assert_eq!(scalar.time, time);
                compare(scalar.value, expected, i);
            }
        }
    }

    #[test]
    fn default_bar_component_matches_fixture() {
        let mut indicator = subject(8.0, 10);
        let input = data::testdata::test_input();
        let expected = data::expected_s8_r10();
        let opens = data::testdata::test_open();
        let highs = data::testdata::test_high();
        let lows = data::testdata::test_low();
        for (i, (sample, expected)) in input.into_iter().zip(expected).enumerate() {
            let time = i as i64;
            let output =
                indicator.update_bar(&Bar::new(time, opens[i], highs[i], lows[i], sample, 0.0));
            let scalar = output[0].downcast_ref::<Scalar>().unwrap();
            assert_eq!(scalar.time, time);
            compare(scalar.value, expected, i);
        }
    }

    #[test]
    fn metadata_and_mnemonics() {
        let bar = Some(BarComponent::Open);
        let quote = Some(QuoteComponent::Bid);
        let trade = Some(TradeComponent::Volume);
        for (bar_component, quote_component, trade_component, suffix) in [
            (None, None, None, ""),
            (bar, None, None, ", o"),
            (None, quote, None, ", b"),
            (None, None, trade, ", v"),
            (bar, quote, None, ", o, b"),
            (bar, None, trade, ", o, v"),
            (None, quote, trade, ", b, v"),
        ] {
            let metadata = RocketRsi::new(&RocketRsiParams {
                smooth_length: 8.5,
                bar_component,
                quote_component,
                trade_component,
                ..Default::default()
            })
            .unwrap()
            .metadata();
            assert_eq!(metadata.identifier, Identifier::RocketRsi);
            assert_eq!(metadata.mnemonic, format!("rorsi(8.5, 10{suffix})"));
            assert!(metadata.description.contains("RORSI"));
            assert_eq!(metadata.outputs.len(), 1);
            let output = &metadata.outputs[0];
            assert_eq!(output.kind, RocketRsiOutput::Value as i32);
            assert_eq!(output.shape, Shape::Scalar);
            assert_eq!(output.mnemonic, metadata.mnemonic);
        }
    }

    #[test]
    fn factory_defaults_and_validation() {
        let id = Identifier::RocketRsi;
        assert_eq!(id.as_str(), "rocketRsi");
        assert_eq!(Identifier::from_str("rocketRsi"), Some(id));
        assert_eq!(
            create_indicator(id, "{}").unwrap().metadata().mnemonic,
            "rorsi(8, 10)"
        );
        let configured =
            create_indicator(id, r#"{"smoothLength":8.5,"rsiLength":2,"barComponent":0}"#).unwrap();
        assert_eq!(configured.metadata().mnemonic, "rorsi(8.5, 2, o)");
        for input in [
            r#"{"smoothLength":2.9}"#,
            r#"{"smoothLength":1e300}"#,
            r#"{"smoothLength":true}"#,
            r#"{"rsiLength":0}"#,
            r#"{"rsiLength":-1}"#,
            r#"{"rsiLength":1.5}"#,
            r#"{"rsiLength":null}"#,
            r#"{"unknown":1}"#,
        ] {
            assert!(create_indicator(id, input).is_err(), "accepted {input}");
        }
    }
}
