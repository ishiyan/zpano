//! Ehlers' RSI with Hann windowing (TASC, January 2022).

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

/// Parameters for Ehlers' RSI with Hann windowing.
pub struct RsiHannParams {
    /// Number of consecutive price differences to weigh (at least one, default 14).
    pub length: usize,
    /// Bar component, defaulting to Close.
    pub bar_component: Option<BarComponent>,
    /// Quote component, defaulting to Mid.
    pub quote_component: Option<QuoteComponent>,
    /// Trade component, defaulting to Price.
    pub trade_component: Option<TradeComponent>,
}

impl Default for RsiHannParams {
    fn default() -> Self {
        Self {
            length: 14,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Describes the RSI Hann output.
#[repr(u8)]
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum RsiHannOutput {
    /// The Hann-weighted directional ratio in [-1, 1].
    Value = 1,
}

/// Returns the configured RSI Hann mnemonic.
pub fn mnemonic(params: &RsiHannParams) -> String {
    let suffix = component_triple_mnemonic(
        params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT),
        params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT),
        params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT),
    );
    format!("rsih({}{suffix})", params.length)
}

fn previous_index(index: usize, length: usize) -> usize {
    if index == 0 { length } else { index - 1 }
}

/// Compares Hann-weighted gains and losses over consecutive price differences.
pub struct RsiHann {
    line: LineIndicator,
    metadata: Metadata,
    weights: Vec<f64>,
    prices: Vec<f64>,
    price_count: usize,
    next_index: usize,
    last_output: f64,
}

impl RsiHann {
    /// Creates an RSI Hann instance using the supplied parameters.
    pub fn new(params: &RsiHannParams) -> Result<Self, String> {
        let length = params.length;
        if length == 0 {
            return Err("RSIH length must be a positive integer".into());
        }
        let capacity = length.checked_add(1).ok_or("RSIH length overflows")?;
        let mut prices = Vec::new();
        prices
            .try_reserve_exact(capacity)
            .map_err(|error| error.to_string())?;
        prices.resize(capacity, 0.0);

        let mut weights = Vec::new();
        weights
            .try_reserve_exact(length)
            .map_err(|error| error.to_string())?;
        for i in 1..=length {
            let angle_degrees = 360.0 * i as f64 / capacity as f64;
            weights.push(1.0 - (angle_degrees * (std::f64::consts::PI / 180.0)).cos());
        }

        let label = mnemonic(params);
        let description = format!("RSI with Hann windowing (RSIH) {label}");
        let metadata = build_metadata(
            Identifier::RsiHann,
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
            weights,
            prices,
            price_count: 0,
            next_index: 0,
            last_output: 0.0,
        })
    }

    /// Returns the configured number of consecutive differences.
    pub fn length(&self) -> usize {
        self.weights.len()
    }

    /// Returns the number of samples preceding the first available value.
    pub fn warmup_bars(&self) -> usize {
        self.length()
    }

    /// Returns the latest accepted output, or NaN during warmup.
    pub fn value(&self) -> f64 {
        if self.is_primed() {
            self.last_output
        } else {
            f64::NAN
        }
    }

    /// Discards accepted history and restores the initial ratio of zero.
    pub fn reset(&mut self) {
        self.price_count = 0;
        self.next_index = 0;
        self.last_output = 0.0;
    }

    /// Processes one finite sample without committing a failed update.
    pub fn try_update(&mut self, sample: f64) -> Result<f64, String> {
        if !sample.is_finite() {
            return Err("RSIH input must be finite".into());
        }
        let length = self.length();
        let mut index = previous_index(self.next_index, length);
        if self.price_count > 0 && !(sample - self.prices[index]).is_finite() {
            return Err("RSIH price differences must be finite".into());
        }

        let mut result = self.last_output;
        if self.price_count >= length {
            // All earlier differences were checked when their newer price arrived.
            let mut newer = sample;
            let mut gains = 0.0;
            let mut losses = 0.0;
            for weight in &self.weights {
                let older = self.prices[index];
                let up_change = newer - older;
                let down_change = older - newer;
                if up_change > 0.0 {
                    gains += weight * up_change;
                }
                if down_change > 0.0 {
                    losses += weight * down_change;
                }
                newer = older;
                index = previous_index(index, length);
            }
            let movement = gains + losses;
            if !movement.is_finite() {
                return Err("RSIH weighted price-change sums must be finite".into());
            }
            if movement != 0.0 {
                result = (gains - losses) / movement;
            }
        }

        self.prices[self.next_index] = sample;
        self.next_index = (self.next_index + 1) % self.prices.len();
        if self.price_count < self.prices.len() {
            self.price_count += 1;
        }
        self.last_output = result;
        Ok(self.value())
    }

    /// Processes one sample and panics on invalid input or arithmetic overflow.
    pub fn update(&mut self, sample: f64) -> f64 {
        self.try_update(sample).expect("invalid RSIH update")
    }
}

impl Indicator for RsiHann {
    fn is_primed(&self) -> bool {
        self.price_count == self.prices.len()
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
    use crate::indicators::john_ehlers::rsi_hann::testdata::testdata;

    fn subject(length: usize) -> RsiHann {
        RsiHann::new(&RsiHannParams {
            length,
            ..Default::default()
        })
        .unwrap()
    }

    fn compare(actual: f64, expected: f64, i: usize) {
        if expected.is_nan() {
            assert!(actual.is_nan(), "sample {i}: got {actual}, expected NaN");
        } else {
            assert!(
                (actual - expected).abs() <= 1e-13,
                "sample {i}: got {actual}, expected {expected}"
            );
            assert!(actual.abs() <= 1.0);
        }
    }

    #[test]
    fn reference_series() {
        let input = testdata::test_input();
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
            let mut indicator = subject(length);
            assert_eq!(indicator.warmup_bars(), length);
            assert_eq!(expected.len(), input.len());
            for (i, (&sample, want)) in input.iter().zip(expected).enumerate() {
                compare(indicator.update(sample), want, i);
                compare(indicator.value(), want, i);
                assert_eq!(indicator.is_primed(), i >= length);
            }
        }
    }

    #[test]
    fn flat_windows_and_reset() {
        let mut indicator = subject(3);
        for sample in [-2.0, -1.0, 0.0] {
            assert!(indicator.update(sample).is_nan());
        }
        for _ in 0..4 {
            assert_eq!(indicator.update(1.0), 1.0);
        }
        indicator.reset();
        assert!(!indicator.is_primed());
        assert!(indicator.value().is_nan());
        for _ in 0..3 {
            assert!(indicator.update(1.0).is_nan());
        }
        assert_eq!(indicator.update(1.0), 0.0);

        let input = testdata::test_input();
        let mut replay = subject(14);
        let first: Vec<_> = input.iter().map(|&sample| replay.update(sample)).collect();
        replay.reset();
        for (i, (sample, expected)) in input.into_iter().zip(first).enumerate() {
            compare(replay.update(sample), expected, i);
        }
    }

    #[test]
    fn invalid_samples_leave_state_intact() {
        let mut warmup = subject(2);
        assert!(warmup.update(-1e308).is_nan());
        for sample in [f64::NAN, f64::INFINITY, f64::NEG_INFINITY, 1e308] {
            assert!(warmup.try_update(sample).is_err());
        }
        assert!(warmup.update(-1e308).is_nan());
        assert_eq!(warmup.update(-1e308), 0.0);

        let mut primed = subject(1);
        primed.update(0.0);
        assert_eq!(primed.update(1.0), 1.0);
        assert!(primed.try_update(1e308).is_err());
        assert!(primed.is_primed());
        assert_eq!(primed.value(), 1.0);
        assert_eq!(primed.update(1.0), 1.0);
    }

    #[test]
    fn bar_input_matches_reference() {
        let mut indicator = subject(14);
        let input = testdata::test_input();
        let opens = testdata::test_open();
        let highs = testdata::test_high();
        let lows = testdata::test_low();
        let expected = testdata::expected_l14();
        for (i, close) in input.into_iter().enumerate() {
            let time = i as i64;
            let bar = Bar::new(time, opens[i], highs[i], lows[i], close, 0.0);
            let output = indicator.update_bar(&bar);
            assert_eq!(output.len(), 1);
            let scalar = output[0].downcast_ref::<Scalar>().unwrap();
            assert_eq!(scalar.time, time);
            compare(scalar.value, expected[i], i);
        }
    }

    #[test]
    fn configured_inputs_and_timestamps() {
        let mut indicator = RsiHann::new(&RsiHannParams {
            length: 1,
            bar_component: Some(BarComponent::Open),
            quote_component: Some(QuoteComponent::Bid),
            trade_component: Some(TradeComponent::Volume),
        })
        .unwrap();
        let time = 10;
        let first_bar = indicator.update_bar(&Bar::new(time, 1.0, 5.0, 0.0, 4.0, 0.0));
        let second_bar = indicator.update_bar(&Bar::new(time, 2.0, 5.0, 0.0, 3.0, 0.0));
        indicator.reset();
        let first_quote = indicator.update_quote(&Quote::new(time, 1.0, 9.0, 0.0, 0.0));
        let second_quote = indicator.update_quote(&Quote::new(time, 2.0, 5.0, 0.0, 0.0));
        indicator.reset();
        let first_trade = indicator.update_trade(&Trade::new(time, 4.0, 1.0));
        let second_trade = indicator.update_trade(&Trade::new(time, 3.0, 2.0));
        indicator.reset();
        let first_scalar = indicator.update_scalar(&Scalar::new(time, 1.0));
        let second_scalar = indicator.update_scalar(&Scalar::new(time, 2.0));
        for (first, second) in [
            (first_bar, second_bar),
            (first_quote, second_quote),
            (first_trade, second_trade),
            (first_scalar, second_scalar),
        ] {
            assert_eq!(first.len(), 1);
            assert_eq!(second.len(), 1);
            assert!(first[0].downcast_ref::<Scalar>().unwrap().value.is_nan());
            let scalar = second[0].downcast_ref::<Scalar>().unwrap();
            assert_eq!(scalar.time, time);
            assert_eq!(scalar.value, 1.0);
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
            let indicator = RsiHann::new(&RsiHannParams {
                bar_component,
                quote_component,
                trade_component,
                ..Default::default()
            })
            .unwrap();
            let metadata = indicator.metadata();
            assert_eq!(metadata.identifier, Identifier::RsiHann);
            assert_eq!(metadata.mnemonic, format!("rsih(14{suffix})"));
            assert!(metadata.description.contains("RSIH"));
            assert_eq!(metadata.outputs.len(), 1);
            let output = &metadata.outputs[0];
            assert_eq!(output.kind, RsiHannOutput::Value as i32);
            assert_eq!(output.shape, Shape::Scalar);
            assert_eq!(output.mnemonic, metadata.mnemonic);
        }
    }

    #[test]
    fn factory_defaults_and_validation() {
        let id = Identifier::RsiHann;
        assert_eq!(id.as_str(), "rsiHann");
        assert_eq!(Identifier::from_str("rsiHann"), Some(id));
        assert_eq!(
            create_indicator(id, "{}").unwrap().metadata().mnemonic,
            "rsih(14)"
        );
        let custom = create_indicator(
            id,
            r#"{"length":1,"barComponent":0,"quoteComponent":0,"tradeComponent":1}"#,
        )
        .unwrap();
        assert_eq!(custom.metadata().mnemonic, "rsih(1, o, b, v)");
        for input in [
            r#"{"length":0}"#,
            r#"{"length":-1}"#,
            r#"{"length":1.5}"#,
            r#"{"length":true}"#,
            r#"{"length":null}"#,
            r#"{"length":"14"}"#,
        ] {
            assert!(create_indicator(id, input).is_err(), "accepted {input}");
        }
    }
}
