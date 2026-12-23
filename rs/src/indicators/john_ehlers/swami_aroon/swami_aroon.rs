//! Ehlers' TradeStation Swami Aroon binary heatmap.

use crate::entities::bar::Bar;
use crate::entities::quote::Quote;
use crate::entities::scalar::Scalar;
use crate::entities::trade::Trade;
use crate::indicators::core::build_metadata::{OutputText, build_metadata};
use crate::indicators::core::identifier::Identifier;
use crate::indicators::core::indicator::{Indicator, Output};
use crate::indicators::core::metadata::Metadata;
use crate::indicators::core::outputs::heatmap::Heatmap;

const MIN_PERIOD: usize = 4;
const MAX_PERIOD: usize = 60;

/// The inclusive display range of Ehlers' Swami Aroon (SWAARO).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct SwamiAroonParams {
    /// First displayed period, at least four.
    pub min_period: usize,
    /// Last displayed period, between min_period and 60.
    pub max_period: usize,
}

impl Default for SwamiAroonParams {
    fn default() -> Self {
        Self {
            min_period: 8,
            max_period: 48,
        }
    }
}

/// Returns the configured SWAARO mnemonic.
pub fn mnemonic(params: &SwamiAroonParams) -> String {
    format!("swaaro({}, {})", params.min_period, params.max_period)
}

/// Describes the Swami Aroon output.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum SwamiAroonOutput {
    /// The binary Aroon heatmap column.
    Value = 1,
}

/// Streams the TradeStation Aroon trend direction over a range of periods.
pub struct SwamiAroon {
    params: SwamiAroonParams,
    meta: Metadata,
    high_history: [f64; MAX_PERIOD + 1],
    low_history: [f64; MAX_PERIOD + 1],
    count: usize,
    high_age: usize,
    low_age: usize,
}

impl SwamiAroon {
    /// Creates SWAARO with the supplied parameters.
    pub fn new(params: &SwamiAroonParams) -> Result<Self, String> {
        let minimum = params.min_period;
        let maximum = params.max_period;
        if minimum < MIN_PERIOD || maximum < minimum || maximum > MAX_PERIOD {
            return Err("require 4 <= min_period <= max_period <= 60".into());
        }

        let text = mnemonic(params);
        let description = format!("Swami Aroon (SWAARO) {text}");
        let meta = build_metadata(
            Identifier::SwamiAroon,
            &text,
            &description,
            &[OutputText {
                mnemonic: text.clone(),
                description: description.clone(),
            }],
        );
        Ok(Self {
            params: *params,
            meta,
            high_history: [0.0; MAX_PERIOD + 1],
            low_history: [0.0; MAX_PERIOD + 1],
            count: 0,
            high_age: 0,
            low_age: 0,
        })
    }

    /// Returns a copy of the display configuration.
    pub fn parameters(&self) -> SwamiAroonParams {
        self.params
    }

    /// Returns the number of accepted samples preceding the first column.
    pub fn warmup_bars(&self) -> usize {
        MAX_PERIOD
    }

    /// Returns the number of accepted samples since reset.
    pub fn samples_seen(&self) -> usize {
        self.count
    }

    /// Clears the history and both retained extrema ages.
    pub fn reset(&mut self) {
        self.high_history.fill(0.0);
        self.low_history.fill(0.0);
        self.count = 0;
        self.high_age = 0;
        self.low_age = 0;
    }

    /// Consumes a scalar price as the close, high, and low.
    pub fn try_update(&mut self, sample: f64, time: i64) -> Result<Heatmap, String> {
        self.try_update_hlc(sample, sample, sample, time)
    }

    /// Consumes one observation and returns its Aroon heatmap column.
    pub fn try_update_hlc(
        &mut self,
        close: f64,
        high: f64,
        low: f64,
        time: i64,
    ) -> Result<Heatmap, String> {
        if close.is_infinite() || high.is_infinite() || low.is_infinite() {
            return Err("prices must be finite or NaN".into());
        }

        let minimum = self.params.min_period;
        let maximum = self.params.max_period;
        if close.is_nan() || high.is_nan() || low.is_nan() {
            return Ok(Heatmap::empty(time, minimum as f64, maximum as f64, 1.0));
        }
        if close < low || close > high {
            return Err("require low <= close <= high".into());
        }

        self.high_history.copy_within(..MAX_PERIOD, 1);
        self.low_history.copy_within(..MAX_PERIOD, 1);
        self.high_history[0] = high;
        self.low_history[0] = low;
        self.count += 1;
        if !self.is_primed() {
            return Ok(Heatmap::empty(time, minimum as f64, maximum as f64, 1.0));
        }

        let mut values = Vec::with_capacity(maximum - minimum + 1);
        for period in MIN_PERIOD..=MAX_PERIOD {
            // The thresholds restart at the close. The TradeStation ages persist
            // between periods and bars, including periods outside the display range.
            let mut highest = close;
            let mut lowest = close;
            for lag in 0..=period {
                let high_value = self.high_history[lag];
                let low_value = self.low_history[lag];
                if high_value > highest {
                    highest = high_value;
                    self.high_age = lag;
                }
                if low_value < lowest {
                    lowest = low_value;
                    self.low_age = lag;
                }
            }
            if (minimum..=maximum).contains(&period) {
                values.push(if self.high_age > self.low_age {
                    0.0
                } else {
                    1.0
                });
            }
        }

        let mut value_min = values[0];
        let mut value_max = value_min;
        for &value in &values[1..] {
            value_min = f64::min(value_min, value);
            value_max = f64::max(value_max, value);
        }
        Ok(Heatmap::new(
            time,
            minimum as f64,
            maximum as f64,
            1.0,
            value_min,
            value_max,
            values,
        ))
    }

    /// Consumes a scalar price and panics on invalid input.
    pub fn update(&mut self, sample: f64, time: i64) -> Heatmap {
        self.update_hlc(sample, sample, sample, time)
    }

    /// Consumes one observation and panics on invalid input.
    pub fn update_hlc(&mut self, close: f64, high: f64, low: f64, time: i64) -> Heatmap {
        self.try_update_hlc(close, high, low, time)
            .expect("invalid SWAARO HLC update")
    }
}

impl Indicator for SwamiAroon {
    fn is_primed(&self) -> bool {
        self.count > MAX_PERIOD
    }

    fn metadata(&self) -> Metadata {
        self.meta.clone()
    }

    fn update_scalar(&mut self, sample: &Scalar) -> Output {
        vec![Box::new(self.update(sample.value, sample.time))]
    }

    fn update_bar(&mut self, sample: &Bar) -> Output {
        vec![Box::new(self.update_hlc(
            sample.close,
            sample.high,
            sample.low,
            sample.time,
        ))]
    }

    fn update_quote(&mut self, sample: &Quote) -> Output {
        vec![Box::new(self.update(sample.mid(), sample.time))]
    }

    fn update_trade(&mut self, sample: &Trade) -> Output {
        vec![Box::new(self.update(sample.price, sample.time))]
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::indicators::core::outputs::shape::Shape;
    use crate::indicators::factory::create_indicator;
    use crate::indicators::john_ehlers::swami_aroon::testdata::{
        testdata::{test_high, test_input, test_low, test_open},
        *,
    };

    #[test]
    fn swami_aroon_reference_cases() {
        let cases = [
            (
                8,
                48,
                expected_p08_p148_heatmap(),
                expected_p08_p148_min(),
                expected_p08_p148_max(),
            ),
            (
                12,
                48,
                expected_p012_p148_heatmap(),
                expected_p012_p148_min(),
                expected_p012_p148_max(),
            ),
            (
                4,
                60,
                expected_p04_p160_heatmap(),
                expected_p04_p160_min(),
                expected_p04_p160_max(),
            ),
            (
                8,
                24,
                expected_p08_p124_heatmap(),
                expected_p08_p124_min(),
                expected_p08_p124_max(),
            ),
            (
                24,
                48,
                expected_p024_p148_heatmap(),
                expected_p024_p148_min(),
                expected_p024_p148_max(),
            ),
            (
                4,
                4,
                expected_p04_p14_heatmap(),
                expected_p04_p14_min(),
                expected_p04_p14_max(),
            ),
            (
                60,
                60,
                expected_p060_p160_heatmap(),
                expected_p060_p160_min(),
                expected_p060_p160_max(),
            ),
            (
                12,
                32,
                expected_p012_p132_heatmap(),
                expected_p012_p132_min(),
                expected_p012_p132_max(),
            ),
        ];
        let closes = test_input();
        let highs = test_high();
        let lows = test_low();
        let opens = test_open();
        for (minimum, maximum, rows, minimums, maximums) in cases {
            let params = SwamiAroonParams {
                min_period: minimum,
                max_period: maximum,
            };
            let mut indicator = SwamiAroon::new(&params).unwrap();
            assert_eq!(indicator.warmup_bars(), 60);
            for (index, &close) in closes.iter().enumerate() {
                let stamp = index as i64;
                let bar = Bar::new(stamp, opens[index], highs[index], lows[index], close, 0.0);
                let output = indicator.update_bar(&bar);
                assert_eq!(output.len(), 1);
                let column = output[0].downcast_ref::<Heatmap>().unwrap();
                assert_eq!(column.time, stamp);
                assert_eq!(
                    (
                        column.parameter_first,
                        column.parameter_last,
                        column.parameter_resolution
                    ),
                    (minimum as f64, maximum as f64, 1.0),
                );
                assert_eq!(rows[index].len(), maximum - minimum + 1);
                assert_eq!(indicator.is_primed(), index >= 60);
                if index < 60 {
                    assert!(column.is_empty());
                    assert!(column.value_min.is_nan() && column.value_max.is_nan());
                    assert!(minimums[index].is_nan() && maximums[index].is_nan());
                    assert!(rows[index].iter().all(|value| value.is_nan()));
                } else {
                    assert_eq!(
                        column.values, rows[index],
                        "periods {minimum}..{maximum}, bar {index}"
                    );
                    assert_eq!(
                        (column.value_min, column.value_max),
                        (minimums[index], maximums[index])
                    );
                }
            }
            assert_eq!(indicator.samples_seen(), 252);
        }
    }

    #[test]
    fn swami_aroon_retained_ages_missing_input_and_reset() {
        let params = SwamiAroonParams {
            min_period: 4,
            max_period: 4,
        };
        let mut indicator = SwamiAroon::new(&params).unwrap();
        let time = 123;
        for _ in 0..2 {
            assert!(!indicator.is_primed());
            assert_eq!(indicator.samples_seen(), 0);
            assert!(indicator.update(f64::NAN, time).is_empty());
            for value in (0..56).map(f64::from).chain([100.0, 70.0, 90.0, 60.0]) {
                assert!(indicator.update(value, time).is_empty());
            }
            let first = indicator.update(65.0, time);
            assert_eq!(first.values, [0.0]);

            let missing = indicator.update_hlc(0.0, f64::NAN, -1.0, time);
            assert!(missing.is_empty());
            assert_eq!(missing.time, time);
            assert!(indicator.try_update(f64::INFINITY, time).is_err());
            assert!(
                indicator
                    .try_update_hlc(f64::NAN, f64::INFINITY, 0.0, time)
                    .is_err()
            );
            assert!(indicator.try_update_hlc(2.0, 1.0, 0.0, time).is_err());
            assert!(indicator.is_primed());
            assert_eq!(indicator.samples_seen(), 61);

            let mut second = indicator.update(-1.0, time);
            assert_eq!(second.values, [1.0]);
            assert_eq!(first.values, [0.0]);
            second.values[0] = -1.0;
            assert_eq!(first.values, [0.0]);
            indicator.reset();
        }
    }

    #[test]
    fn swami_aroon_entity_routing() {
        let params = SwamiAroonParams {
            min_period: 4,
            max_period: 60,
        };
        let mut indicator = SwamiAroon::new(&params).unwrap();
        let mut control = SwamiAroon::new(&params).unwrap();
        let time = 123;
        for _ in 0..60 {
            indicator.update(3.0, time);
            control.update(3.0, time);
        }
        let updates = [
            (
                indicator.update_scalar(&Scalar::new(time, 3.0)),
                (3.0, 3.0, 3.0),
            ),
            (
                indicator.update_bar(&Bar::new(time, f64::NAN, 8.0, -1.0, 0.0, f64::NAN)),
                (0.0, 8.0, -1.0),
            ),
            (
                indicator.update_quote(&Quote::new(time, 2.0, 6.0, 1.0, 10.0)),
                (4.0, 4.0, 4.0),
            ),
            (
                indicator.update_trade(&Trade::new(time, 3.0, 100.0)),
                (3.0, 3.0, 3.0),
            ),
        ];
        for (output, (close, high, low)) in updates {
            let column = output[0].downcast_ref::<Heatmap>().unwrap();
            assert_eq!(column.time, time);
            assert_eq!(
                column.values,
                control.update_hlc(close, high, low, time).values
            );
        }
    }

    #[test]
    fn swami_aroon_factory_and_metadata() {
        let identifier = Identifier::SwamiAroon;
        assert_eq!(identifier.as_str(), "swamiAroon");
        assert_eq!(Identifier::from_str(identifier.as_str()), Some(identifier));
        let metadata = create_indicator(identifier, "{}").unwrap().metadata();
        assert_eq!(metadata.identifier, identifier);
        assert_eq!(metadata.mnemonic, "swaaro(8, 48)");
        assert_eq!(metadata.description, "Swami Aroon (SWAARO) swaaro(8, 48)");
        assert_eq!(metadata.outputs.len(), 1);
        assert_eq!(metadata.outputs[0].mnemonic, metadata.mnemonic);
        assert_eq!(metadata.outputs[0].shape, Shape::Heatmap);
        assert_eq!(metadata.outputs[0].kind, SwamiAroonOutput::Value as i32);
        for (params, expected) in [
            (r#"{"minPeriod":4,"maxPeriod":4}"#, "swaaro(4, 4)"),
            (r#"{"maxPeriod":60}"#, "swaaro(8, 60)"),
        ] {
            assert_eq!(
                create_indicator(identifier, params)
                    .unwrap()
                    .metadata()
                    .mnemonic,
                expected
            );
        }
        for params in [
            r#"{"minPeriod":3}"#,
            r#"{"maxPeriod":61}"#,
            r#"{"maxPeriod":7}"#,
            r#"{"minPeriod":4.5}"#,
            r#"{"minPeriod":true}"#,
            r#"{"maxPeriod":null}"#,
            r#"{"unknown":1}"#,
        ] {
            assert!(
                create_indicator(identifier, params).is_err(),
                "accepted {params}"
            );
        }
    }
}
