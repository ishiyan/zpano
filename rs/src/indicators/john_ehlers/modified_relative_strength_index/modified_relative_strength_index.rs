//! John F. Ehlers' Modified Relative Strength Index (2013, Listing 7-5).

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
use crate::indicators::john_ehlers::roof_filter::RoofFilter;

/// Parameters for Ehlers' Modified Relative Strength Index.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ModifiedRelativeStrengthIndexParams {
    /// Number of filtered changes, at least one.
    pub length: usize,
    /// Real two-pole high-pass period, at least five.
    pub highpass_period: f64,
    /// Real SuperSmoother period shared by both stages, at least two.
    pub smoothing_period: f64,
    /// Bar component, defaulting to Close.
    pub bar_component: Option<BarComponent>,
    /// Quote component, defaulting to Mid.
    pub quote_component: Option<QuoteComponent>,
    /// Trade component, defaulting to Price.
    pub trade_component: Option<TradeComponent>,
}

impl Default for ModifiedRelativeStrengthIndexParams {
    fn default() -> Self {
        Self {
            length: 10,
            highpass_period: 48.0,
            smoothing_period: 10.0,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Describes the Modified Relative Strength Index output.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum ModifiedRelativeStrengthIndexOutput {
    /// The unclipped SuperSmoother output of the fraction-scale RSI.
    Value = 1,
}

/// Diagnostic values from the latest accepted sample.
#[derive(Debug, Clone, Copy, Default, PartialEq)]
pub struct ModifiedRelativeStrengthIndexState {
    pub high_pass: f64,
    pub filtered: f64,
    pub closes_up: f64,
    pub closes_down: f64,
    pub denominator: f64,
    pub raw_ratio: f64,
    pub value: f64,
    pub smoothing_updated: bool,
}

/// Returns the configured Modified Relative Strength Index mnemonic.
pub fn mnemonic(params: &ModifiedRelativeStrengthIndexParams) -> String {
    let suffix = component_triple_mnemonic(
        params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT),
        params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT),
        params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT),
    );
    format!(
        "modrsi({}, {}, {}{suffix})",
        params.length, params.highpass_period, params.smoothing_period
    )
}

/// Smooths the finite-window gain fraction of a two-pole roofing filter.
pub struct ModifiedRelativeStrengthIndex {
    line: LineIndicator,
    metadata: Metadata,
    parameters: ModifiedRelativeStrengthIndexParams,
    roof: RoofFilter,
    history: Vec<f64>,
    next_index: usize,
    samples_seen: usize,
    older_value: f64,
    state: ModifiedRelativeStrengthIndexState,
}

impl ModifiedRelativeStrengthIndex {
    /// Creates a Modified Relative Strength Index using the supplied parameters.
    pub fn new(params: &ModifiedRelativeStrengthIndexParams) -> Result<Self, String> {
        let length = params.length;
        if length == 0 || length > isize::MAX as usize / size_of::<f64>() {
            return Err("MODRSI length must be a positive integer that fits in memory".into());
        }
        let roof = RoofFilter::new(params.highpass_period, params.smoothing_period)?;
        let mut history = Vec::new();
        history
            .try_reserve_exact(length)
            .map_err(|error| error.to_string())?;
        history.resize(length, 0.0);

        let label = mnemonic(params);
        let description = format!("Modified Relative Strength Index (MODRSI) {label}");
        let metadata = build_metadata(
            Identifier::ModifiedRelativeStrengthIndex,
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
            parameters: *params,
            roof,
            history,
            next_index: 0,
            samples_seen: 0,
            older_value: 0.0,
            state: ModifiedRelativeStrengthIndexState::default(),
        })
    }

    /// Returns a copy of the configuration.
    pub fn parameters(&self) -> ModifiedRelativeStrengthIndexParams {
        self.parameters
    }

    /// Returns the number of accepted samples preceding the first public value.
    pub fn warmup_bars(&self) -> usize {
        self.parameters.length + 1
    }

    /// Returns the number of accepted samples since reset.
    pub fn samples_seen(&self) -> usize {
        self.samples_seen
    }

    /// Returns the latest accepted scalar, or NaN during warmup.
    pub fn value(&self) -> f64 {
        if self.is_primed() {
            self.state.value
        } else {
            f64::NAN
        }
    }

    /// Returns a copy of the latest diagnostics, including during warmup.
    pub fn state(&self) -> ModifiedRelativeStrengthIndexState {
        self.state
    }

    /// Restores zero prehistory for the configured filters and lookback.
    pub fn reset(&mut self) {
        self.roof.reset();
        self.history.fill(0.0);
        self.next_index = 0;
        self.samples_seen = 0;
        self.older_value = 0.0;
        self.state = ModifiedRelativeStrengthIndexState::default();
    }

    /// Processes a finite sample or skips a missing NaN.
    pub fn try_update(&mut self, sample: f64) -> Result<f64, String> {
        if sample.is_nan() {
            return Ok(f64::NAN);
        }
        if !sample.is_finite() {
            return Err("MODRSI input must be finite or NaN".into());
        }
        let (high_pass, filtered) = self.roof.candidate(sample)?;

        let length = self.history.len();
        let mut index = self.next_index;
        let mut newer = filtered;
        let mut closes_up = 0.0;
        let mut closes_down = 0.0;
        for _ in 0..length {
            index = if index == 0 { length - 1 } else { index - 1 };
            let older = self.history[index];
            if newer > older {
                closes_up += newer - older;
            } else if newer < older {
                closes_down += older - newer;
            }
            newer = older;
        }

        let denominator = closes_up + closes_down;
        let previous = self.state;
        let raw_ratio = if denominator != 0.0 {
            closes_up / denominator
        } else {
            previous.raw_ratio
        };
        let smoothing_updated = denominator != 0.0 && previous.denominator != 0.0;
        let value = if smoothing_updated {
            self.roof.smooth(
                raw_ratio,
                previous.raw_ratio,
                previous.value,
                self.older_value,
            )
        } else {
            previous.value
        };
        if !closes_up.is_finite()
            || !closes_down.is_finite()
            || !denominator.is_finite()
            || !raw_ratio.is_finite()
            || !value.is_finite()
        {
            return Err("MODRSI arithmetic overflowed".into());
        }

        self.roof.commit(sample, high_pass, filtered);
        self.history[self.next_index] = filtered;
        self.next_index = (self.next_index + 1) % length;
        // The output lags advance even when the denominator guard holds the value.
        self.older_value = previous.value;
        self.state = ModifiedRelativeStrengthIndexState {
            high_pass,
            filtered,
            closes_up,
            closes_down,
            denominator,
            raw_ratio,
            value,
            smoothing_updated,
        };
        self.samples_seen += 1;
        Ok(self.value())
    }

    /// Processes one sample and panics on invalid input or arithmetic overflow.
    pub fn update(&mut self, sample: f64) -> f64 {
        self.try_update(sample).expect("invalid MODRSI update")
    }
}

impl Indicator for ModifiedRelativeStrengthIndex {
    fn is_primed(&self) -> bool {
        self.samples_seen > self.warmup_bars()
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
    use crate::indicators::john_ehlers::modified_relative_strength_index::testdata as data;

    fn subject(params: ModifiedRelativeStrengthIndexParams) -> ModifiedRelativeStrengthIndex {
        ModifiedRelativeStrengthIndex::new(&params).unwrap()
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
            (10, 48.0, 10.0, data::expected_l10_hp48_lp10_value()),
            (1, 48.0, 10.0, data::expected_l1_hp48_lp10_value()),
            (2, 48.0, 10.0, data::expected_l2_hp48_lp10_value()),
            (5, 48.0, 10.0, data::expected_l5_hp48_lp10_value()),
            (14, 48.0, 10.0, data::expected_l14_hp48_lp10_value()),
            (20, 48.0, 10.0, data::expected_l20_hp48_lp10_value()),
            (40, 48.0, 10.0, data::expected_l40_hp48_lp10_value()),
            (10, 48.0, 10.5, data::expected_l10_hp48_lp10_5_value()),
            (10, 80.0, 20.0, data::expected_l10_hp80_lp20_value()),
            (5, 24.0, 6.0, data::expected_l5_hp24_lp6_value()),
            (250, 48.0, 10.0, data::expected_l250_hp48_lp10_value()),
            (251, 48.0, 10.0, data::expected_l251_hp48_lp10_value()),
        ];
        for (length, highpass_period, smoothing_period, expected) in cases {
            let params = ModifiedRelativeStrengthIndexParams {
                length,
                highpass_period,
                smoothing_period,
                ..Default::default()
            };
            let mut indicator = subject(params);
            assert_eq!(indicator.parameters(), params);
            assert_eq!(indicator.warmup_bars(), length + 1);
            assert_eq!(expected.len(), input.len());
            for (i, (&sample, expected)) in input.iter().zip(expected).enumerate() {
                compare(indicator.update(sample), expected, i);
                compare(indicator.value(), expected, i);
                assert_eq!(indicator.samples_seen(), i + 1);
                assert_eq!(indicator.is_primed(), i >= length + 1);
            }
        }
    }

    #[test]
    fn denominator_guard_and_held_feedback() {
        let mut indicator = subject(ModifiedRelativeStrengthIndexParams {
            length: 1,
            ..Default::default()
        });
        assert!(indicator.update(0.0).is_nan());
        assert!(indicator.update(1.0).is_nan());
        assert!(indicator.state().high_pass > 0.0);
        assert!(indicator.state().filtered > 0.0);
        assert_eq!(indicator.state().raw_ratio, 1.0);
        assert_eq!(indicator.state().value, 0.0);
        assert!(!indicator.state().smoothing_updated);
        assert!(indicator.update(2.0) > 0.0);
        assert!(indicator.state().smoothing_updated);

        // Seed output feedback and feed an exactly flat roofing window.
        indicator.reset();
        indicator.state = ModifiedRelativeStrengthIndexState {
            denominator: 1.0,
            raw_ratio: 0.6,
            value: 0.4,
            ..Default::default()
        };
        indicator.older_value = 0.3;
        indicator.update(0.0);
        assert_eq!(indicator.state().denominator, 0.0);
        assert_eq!(indicator.state().raw_ratio, 0.6);
        assert_eq!(indicator.state().value, 0.4);
        assert_eq!(indicator.older_value, 0.4);
        assert!(!indicator.state().smoothing_updated);
    }

    #[test]
    fn overshoot_reset_and_replay() {
        let mut indicator = subject(ModifiedRelativeStrengthIndexParams {
            length: 5,
            ..Default::default()
        });
        let input = data::testdata::test_input();
        let expected = data::expected_l5_hp48_lp10_value();
        for _ in 0..2 {
            let mut below = false;
            let mut above = false;
            for (i, (&sample, &expected)) in input.iter().zip(&expected).enumerate() {
                let actual = indicator.update(sample);
                compare(actual, expected, i);
                below |= actual < 0.0;
                above |= actual > 1.0;
            }
            assert!(below && above);
            indicator.reset();
            assert!(!indicator.is_primed());
            assert_eq!(indicator.samples_seen(), 0);
            assert!(indicator.value().is_nan());
            assert_eq!(
                indicator.state(),
                ModifiedRelativeStrengthIndexState::default()
            );
        }
    }

    #[test]
    fn missing_and_rejected_samples_preserve_state() {
        let mut indicator = subject(Default::default());
        let mut control = subject(Default::default());
        for (i, sample) in data::testdata::test_input().into_iter().enumerate() {
            if [0, 9, 15].contains(&i) {
                let snapshot = indicator.state();
                let old_value = indicator.value();
                let count = indicator.samples_seen();
                assert!(indicator.update(f64::NAN).is_nan());
                for invalid in [f64::INFINITY, f64::NEG_INFINITY] {
                    assert!(indicator.try_update(invalid).is_err());
                }
                assert_eq!(indicator.state(), snapshot);
                assert_eq!(indicator.samples_seen(), count);
                compare(indicator.value(), old_value, i);
            }
            compare(indicator.update(sample), control.update(sample), i);
        }
        compare(indicator.update(8e307), control.update(8e307), 252);
        let snapshot = indicator.state();
        assert!(indicator.try_update(-1.7e308).is_err());
        assert_eq!(indicator.state(), snapshot);
        compare(indicator.update(90.0), control.update(90.0), 253);
        assert_eq!(indicator.state(), control.state());
    }

    #[test]
    fn downstream_overflow_does_not_advance_roof() {
        let params = ModifiedRelativeStrengthIndexParams {
            length: 2,
            ..Default::default()
        };
        let mut indicator = subject(params);
        let mut control = subject(params);
        indicator.history.copy_from_slice(&[-1e308, 1e308]);
        assert!(indicator.try_update(1.0).is_err());
        assert_eq!(indicator.samples_seen(), 0);
        assert_eq!(indicator.history, [-1e308, 1e308]);
        indicator.history.fill(0.0);
        indicator.update(1.0);
        control.update(1.0);
        assert_eq!(indicator.state(), control.state());
    }

    #[test]
    fn entity_inputs_preserve_timestamps() {
        let mut indicator =
            ModifiedRelativeStrengthIndex::new(&ModifiedRelativeStrengthIndexParams {
                bar_component: Some(BarComponent::Open),
                quote_component: Some(QuoteComponent::Bid),
                trade_component: Some(TradeComponent::Volume),
                ..Default::default()
            })
            .unwrap();
        let input = data::testdata::test_input();
        let expected = data::expected_l10_hp48_lp10_value();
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
        let mut indicator = subject(Default::default());
        let input = data::testdata::test_input();
        let expected = data::expected_l10_hp48_lp10_value();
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
            let metadata =
                ModifiedRelativeStrengthIndex::new(&ModifiedRelativeStrengthIndexParams {
                    smoothing_period: 10.5,
                    bar_component,
                    quote_component,
                    trade_component,
                    ..Default::default()
                })
                .unwrap()
                .metadata();
            assert_eq!(
                metadata.identifier,
                Identifier::ModifiedRelativeStrengthIndex
            );
            assert_eq!(metadata.mnemonic, format!("modrsi(10, 48, 10.5{suffix})"));
            assert!(metadata.description.contains("MODRSI"));
            assert_eq!(metadata.outputs.len(), 1);
            let output = &metadata.outputs[0];
            assert_eq!(
                output.kind,
                ModifiedRelativeStrengthIndexOutput::Value as i32
            );
            assert_eq!(output.shape, Shape::Scalar);
            assert_eq!(output.mnemonic, metadata.mnemonic);
        }
    }

    #[test]
    fn factory_defaults_and_validation() {
        let id = Identifier::ModifiedRelativeStrengthIndex;
        assert_eq!(id.as_str(), "modifiedRelativeStrengthIndex");
        assert_eq!(
            Identifier::from_str("modifiedRelativeStrengthIndex"),
            Some(id)
        );
        assert_eq!(
            create_indicator(id, "{}").unwrap().metadata().mnemonic,
            "modrsi(10, 48, 10)"
        );
        let configured = create_indicator(
            id,
            r#"{"length":2,"highpassPeriod":24.5,"smoothingPeriod":10.5,"barComponent":0}"#,
        )
        .unwrap();
        assert_eq!(configured.metadata().mnemonic, "modrsi(2, 24.5, 10.5, o)");
        for input in [
            r#"{"length":0}"#,
            r#"{"length":-1}"#,
            r#"{"length":1.5}"#,
            r#"{"length":null}"#,
            r#"{"highpassPeriod":4.9}"#,
            r#"{"highpassPeriod":true}"#,
            r#"{"smoothingPeriod":1.9}"#,
            r#"{"smoothingPeriod":1e300}"#,
            r#"{"unknown":1}"#,
        ] {
            assert!(create_indicator(id, input).is_err(), "accepted {input}");
        }
    }
}
