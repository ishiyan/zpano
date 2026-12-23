//! Ehlers' TradeStation Swami CCI, with one smoothed CCI per period.

use crate::entities::bar::Bar;
use crate::entities::quote::Quote;
use crate::entities::scalar::Scalar;
use crate::entities::trade::Trade;
use crate::indicators::core::build_metadata::{OutputText, build_metadata};
use crate::indicators::core::identifier::Identifier;
use crate::indicators::core::indicator::{Indicator, Output};
use crate::indicators::core::metadata::Metadata;
use crate::indicators::core::outputs::heatmap::Heatmap;

/// Configuration for Ehlers' Swami Commodity Channel Index (SWACCI).
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct SwamiCommodityChannelIndexParams {
    /// Shortest CCI period, at least two.
    pub min_period: usize,
    /// Longest CCI period, at least min_period.
    pub max_period: usize,
    /// EMA weight, greater than zero and at most one.
    pub alpha: f64,
}

impl Default for SwamiCommodityChannelIndexParams {
    fn default() -> Self {
        Self {
            min_period: 12,
            max_period: 48,
            alpha: 0.33,
        }
    }
}

/// Returns the configured SWACCI mnemonic.
pub fn mnemonic(params: &SwamiCommodityChannelIndexParams) -> String {
    format!(
        "swacci({}, {}, {})",
        params.min_period, params.max_period, params.alpha
    )
}

/// Output kind for Ehlers' Swami Commodity Channel Index.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum SwamiCommodityChannelIndexOutput {
    /// The normalized CCI heatmap column.
    Value = 1,
}

/// Plots normalized, smoothed CCI values over a range of periods.
pub struct SwamiCommodityChannelIndex {
    params: SwamiCommodityChannelIndexParams,
    meta: Metadata,
    complement: f64,
    history: Vec<f64>,
    colors: Vec<f64>,
    next_colors: Vec<f64>,
    count: usize,
}

fn zeroed_buffer(length: usize) -> Result<Vec<f64>, String> {
    let mut buffer = Vec::new();
    buffer
        .try_reserve_exact(length)
        .map_err(|error| error.to_string())?;
    buffer.resize(length, 0.0);
    Ok(buffer)
}

impl SwamiCommodityChannelIndex {
    /// Creates SWACCI with the supplied parameters.
    pub fn new(params: &SwamiCommodityChannelIndexParams) -> Result<Self, String> {
        let SwamiCommodityChannelIndexParams {
            min_period,
            max_period,
            alpha,
        } = *params;
        if min_period < 2 || max_period < min_period {
            return Err("require maxPeriod >= minPeriod >= 2".into());
        }
        if !(alpha > 0.0 && alpha <= 1.0) {
            return Err("alpha must be finite and in (0, 1]".into());
        }

        let text = mnemonic(params);
        let description = format!("Swami Commodity Channel Index (SWACCI) {text}");
        let meta = build_metadata(
            Identifier::SwamiCommodityChannelIndex,
            &text,
            &description,
            &[OutputText {
                mnemonic: text.clone(),
                description: description.clone(),
            }],
        );
        let width = max_period - min_period + 1;
        Ok(Self {
            params: *params,
            meta,
            complement: if alpha == 0.33 { 0.67 } else { 1.0 - alpha },
            history: zeroed_buffer(max_period)?,
            colors: zeroed_buffer(width)?,
            next_colors: zeroed_buffer(width)?,
            count: 0,
        })
    }

    /// Creates SWACCI with the TradeStation defaults.
    pub fn new_default() -> Result<Self, String> {
        Self::new(&SwamiCommodityChannelIndexParams::default())
    }

    /// Returns a copy of the configuration.
    pub fn parameters(&self) -> SwamiCommodityChannelIndexParams {
        self.params
    }

    /// Returns the number of accepted samples preceding the first column.
    pub fn warmup_bars(&self) -> usize {
        self.params.max_period - 1
    }

    /// Returns the number of accepted samples since reset.
    pub fn samples_seen(&self) -> usize {
        self.count
    }

    /// Restores the initial history and zero-seeded EMA states.
    pub fn reset(&mut self) {
        self.count = 0;
        self.history.fill(0.0);
        self.colors.fill(0.0);
        self.next_colors.fill(0.0);
    }

    /// Consumes a scalar price and reports invalid input or arithmetic.
    pub fn try_update(&mut self, sample: f64, time: i64) -> Result<Heatmap, String> {
        let SwamiCommodityChannelIndexParams {
            min_period,
            max_period,
            alpha,
        } = self.params;
        if sample.is_nan() {
            return Ok(Heatmap::empty(
                time,
                min_period as f64,
                max_period as f64,
                1.0,
            ));
        }
        if !sample.is_finite() {
            return Err("price must be finite or NaN".into());
        }

        let available = (self.count + 1).min(max_period);
        // Stage the EMA states with the new price as the first sample of every window.
        for period in min_period..=available {
            let window = &self.history[..period - 1];
            let mut total = sample;
            for &price in window {
                total += price;
            }
            let average = total / period as f64;
            let distance = sample - average;
            let mut deviation = distance.abs();
            for &price in window {
                deviation += (price - average).abs();
            }
            deviation /= period as f64;
            if !deviation.is_finite() {
                return Err("SWACCI deviation overflowed".into());
            }
            let denominator = 0.015 * deviation;
            if denominator == 0.0 && deviation != 0.0 {
                return Err("SWACCI denominator underflowed".into());
            }
            let cci = if deviation != 0.0 {
                distance / denominator
            } else {
                0.0
            };
            let target = (cci / 100.0 + 1.0) / 2.0;
            let index = period - min_period;
            let color = alpha * target + self.complement * self.colors[index];
            if !color.is_finite() {
                return Err("SWACCI arithmetic overflowed".into());
            }
            self.next_colors[index] = color.clamp(0.0, 1.0);
        }

        self.history.copy_within(..available - 1, 1);
        self.history[0] = sample;
        std::mem::swap(&mut self.colors, &mut self.next_colors);
        self.count += 1;

        if !self.is_primed() {
            return Ok(Heatmap::empty(
                time,
                min_period as f64,
                max_period as f64,
                1.0,
            ));
        }
        let mut value_min = self.colors[0];
        let mut value_max = value_min;
        for &value in &self.colors[1..] {
            value_min = value_min.min(value);
            value_max = value_max.max(value);
        }
        Ok(Heatmap::new(
            time,
            min_period as f64,
            max_period as f64,
            1.0,
            value_min,
            value_max,
            self.colors.clone(),
        ))
    }

    /// Consumes a high, low, and close using their typical price.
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
        if close.is_nan() || high.is_nan() || low.is_nan() {
            return self.try_update(f64::NAN, time);
        }
        if close < low || close > high {
            return Err("require low <= close <= high".into());
        }
        self.try_update((high + low + close) / 3.0, time)
    }

    /// Consumes a scalar price, panicking on invalid input or arithmetic.
    pub fn update(&mut self, sample: f64, time: i64) -> Heatmap {
        self.try_update(sample, time)
            .expect("invalid SWACCI update")
    }

    /// Consumes a high, low, and close, panicking on invalid input or arithmetic.
    pub fn update_hlc(&mut self, close: f64, high: f64, low: f64, time: i64) -> Heatmap {
        self.try_update_hlc(close, high, low, time)
            .expect("invalid SWACCI HLC update")
    }
}

impl Indicator for SwamiCommodityChannelIndex {
    fn is_primed(&self) -> bool {
        self.count >= self.params.max_period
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
    use crate::indicators::john_ehlers::swami_commodity_channel_index::testdata::{
        testdata::{test_high, test_input, test_low, test_open},
        *,
    };

    #[test]
    fn swami_commodity_channel_index_reference_cases() {
        let cases = [
            (
                SwamiCommodityChannelIndexParams {
                    min_period: 12,
                    max_period: 48,
                    alpha: 0.33,
                },
                expected_p012_p148_a0_33_heatmap(),
                expected_p012_p148_a0_33_min(),
                expected_p012_p148_a0_33_max(),
            ),
            (
                SwamiCommodityChannelIndexParams {
                    min_period: 2,
                    max_period: 48,
                    alpha: 0.33,
                },
                expected_p02_p148_a0_33_heatmap(),
                expected_p02_p148_a0_33_min(),
                expected_p02_p148_a0_33_max(),
            ),
            (
                SwamiCommodityChannelIndexParams {
                    min_period: 12,
                    max_period: 24,
                    alpha: 0.33,
                },
                expected_p012_p124_a0_33_heatmap(),
                expected_p012_p124_a0_33_min(),
                expected_p012_p124_a0_33_max(),
            ),
            (
                SwamiCommodityChannelIndexParams {
                    min_period: 48,
                    max_period: 48,
                    alpha: 0.33,
                },
                expected_p048_p148_a0_33_heatmap(),
                expected_p048_p148_a0_33_min(),
                expected_p048_p148_a0_33_max(),
            ),
            (
                SwamiCommodityChannelIndexParams {
                    min_period: 12,
                    max_period: 48,
                    alpha: 0.1,
                },
                expected_p012_p148_a0_1_heatmap(),
                expected_p012_p148_a0_1_min(),
                expected_p012_p148_a0_1_max(),
            ),
            (
                SwamiCommodityChannelIndexParams {
                    min_period: 12,
                    max_period: 48,
                    alpha: 0.5,
                },
                expected_p012_p148_a0_5_heatmap(),
                expected_p012_p148_a0_5_min(),
                expected_p012_p148_a0_5_max(),
            ),
            (
                SwamiCommodityChannelIndexParams {
                    min_period: 12,
                    max_period: 48,
                    alpha: 1.0,
                },
                expected_p012_p148_a1_heatmap(),
                expected_p012_p148_a1_min(),
                expected_p012_p148_a1_max(),
            ),
            (
                SwamiCommodityChannelIndexParams {
                    min_period: 12,
                    max_period: 252,
                    alpha: 0.33,
                },
                expected_p012_p1252_a0_33_heatmap(),
                expected_p012_p1252_a0_33_min(),
                expected_p012_p1252_a0_33_max(),
            ),
        ];
        let (open, high, low, close) = (test_open(), test_high(), test_low(), test_input());
        let stamp = 123;
        for (params, heatmap, minima, maxima) in cases {
            let mut indicator = SwamiCommodityChannelIndex::new(&params).unwrap();
            let SwamiCommodityChannelIndexParams {
                min_period,
                max_period,
                ..
            } = params;
            assert_eq!(indicator.warmup_bars(), max_period - 1);
            for index in 0..close.len() {
                let output = indicator.update_bar(&Bar::new(
                    stamp,
                    open[index],
                    high[index],
                    low[index],
                    close[index],
                    0.0,
                ));
                assert_eq!(output.len(), 1);
                let column = output[0].downcast_ref::<Heatmap>().unwrap();
                assert_eq!(column.time, stamp);
                assert_eq!(
                    (
                        column.parameter_first,
                        column.parameter_last,
                        column.parameter_resolution
                    ),
                    (min_period as f64, max_period as f64, 1.0)
                );
                let expected = &heatmap[index];
                assert_eq!(expected.len(), max_period - min_period + 1);
                assert_eq!(indicator.is_primed(), index >= max_period - 1);
                if index < max_period - 1 {
                    assert!(column.is_empty());
                    assert!(column.value_min.is_nan() && column.value_max.is_nan());
                    assert!(minima[index].is_nan() && maxima[index].is_nan());
                    assert!(expected.iter().all(|value| value.is_nan()));
                } else {
                    assert_eq!(column.values.len(), expected.len());
                    for (bin, (&actual, &target)) in column.values.iter().zip(expected).enumerate()
                    {
                        assert!(
                            (actual - target).abs() <= 1e-13,
                            "{} bar {index} bin {bin}: {actual} vs {target}",
                            mnemonic(&params)
                        );
                    }
                    assert!((column.value_min - minima[index]).abs() <= 1e-13);
                    assert!((column.value_max - maxima[index]).abs() <= 1e-13);
                    assert_eq!(
                        column.value_min,
                        column.values.iter().copied().fold(f64::INFINITY, f64::min)
                    );
                    assert_eq!(
                        column.value_max,
                        column
                            .values
                            .iter()
                            .copied()
                            .fold(f64::NEG_INFINITY, f64::max)
                    );
                }
            }
            assert_eq!(indicator.samples_seen(), 252);
        }
    }

    #[test]
    fn swami_commodity_channel_index_startup_and_reset() {
        let mut indicator = SwamiCommodityChannelIndex::new(&SwamiCommodityChannelIndexParams {
            min_period: 2,
            max_period: 4,
            alpha: 0.5,
        })
        .unwrap();
        for _ in 0..2 {
            for _ in 0..3 {
                assert!(indicator.update(-10.0, 1).is_empty());
            }
            let mut first = indicator.update(-10.0, 1);
            assert_eq!(first.values, [0.4375, 0.375, 0.25]);

            assert!(indicator.update_hlc(0.0, f64::NAN, -1.0, 2).is_empty());
            assert!(indicator.try_update_hlc(2.0, 1.0, -1.0, 2).is_err());
            assert!(indicator.try_update(f64::INFINITY, 2).is_err());
            assert!(indicator.try_update_hlc(1e308, 1e308, 1e308, 2).is_err());
            assert!(indicator.is_primed());
            assert_eq!(indicator.samples_seen(), 4);
            assert_eq!(indicator.update(-10.0, 3).values, [0.46875, 0.4375, 0.375]);
            assert_eq!(first.values, [0.4375, 0.375, 0.25]);

            first.values[0] = -1.0;
            assert_eq!(
                indicator.update(-10.0, 4).values,
                [0.484375, 0.46875, 0.4375]
            );
            indicator.reset();
            assert!(!indicator.is_primed());
            assert_eq!(indicator.samples_seen(), 0);
        }
    }

    #[test]
    fn swami_commodity_channel_index_rejects_overflow_without_advancing() {
        let params = SwamiCommodityChannelIndexParams {
            min_period: 2,
            max_period: 2,
            alpha: 0.33,
        };
        let mut indicator = SwamiCommodityChannelIndex::new(&params).unwrap();
        let mut control = SwamiCommodityChannelIndex::new(&params).unwrap();
        indicator.update(1e308, 0);
        control.update(1e308, 0);
        assert!(indicator.try_update(1e308, 0).is_err());
        assert_eq!(indicator.samples_seen(), 1);
        assert_eq!(
            indicator.update(0.0, 0).values,
            control.update(0.0, 0).values
        );
    }

    #[test]
    fn swami_commodity_channel_index_clips_after_smoothing() {
        let mut indicator = SwamiCommodityChannelIndex::new(&SwamiCommodityChannelIndexParams {
            min_period: 12,
            max_period: 12,
            alpha: 0.33,
        })
        .unwrap();
        for _ in 0..30 {
            indicator.update(10.0, 0);
        }
        assert_eq!(indicator.update(100.0, 0).values, [1.0]);
    }

    #[test]
    fn swami_commodity_channel_index_entity_routing() {
        let stamp = 123;
        let params = SwamiCommodityChannelIndexParams {
            min_period: 2,
            max_period: 2,
            alpha: 0.33,
        };
        let mut indicator = SwamiCommodityChannelIndex::new(&params).unwrap();
        let mut control = SwamiCommodityChannelIndex::new(&params).unwrap();
        let updates = [
            (indicator.update_scalar(&Scalar::new(stamp, 2.0)), 2.0),
            (
                indicator.update_bar(&Bar::new(stamp, f64::NAN, 5.0, -1.0, 0.0, f64::NAN)),
                4.0 / 3.0,
            ),
            (
                indicator.update_quote(&Quote::new(stamp, 2.0, 6.0, 1.0, 10.0)),
                4.0,
            ),
            (indicator.update_trade(&Trade::new(stamp, 3.0, 100.0)), 3.0),
        ];
        for (output, price) in updates {
            let column = output[0].downcast_ref::<Heatmap>().unwrap();
            assert_eq!(column.time, stamp);
            assert_eq!(column.values, control.update(price, stamp).values);
        }
    }

    #[test]
    fn swami_commodity_channel_index_factory_and_metadata() {
        let id = Identifier::SwamiCommodityChannelIndex;
        assert_eq!(id.as_str(), "swamiCommodityChannelIndex");
        assert_eq!(Identifier::from_str(id.as_str()), Some(id));
        assert_eq!(
            SwamiCommodityChannelIndex::new_default()
                .unwrap()
                .warmup_bars(),
            47
        );
        let meta = create_indicator(id, "{}").unwrap().metadata();
        assert_eq!(meta.identifier, id);
        assert_eq!(meta.mnemonic, "swacci(12, 48, 0.33)");
        assert_eq!(meta.outputs.len(), 1);
        assert_eq!(meta.outputs[0].mnemonic, meta.mnemonic);
        assert_eq!(meta.outputs[0].shape, Shape::Heatmap);
        assert_eq!(
            meta.outputs[0].kind,
            SwamiCommodityChannelIndexOutput::Value as i32
        );
        let wide = create_indicator(id, r#"{"minPeriod":2,"maxPeriod":258,"alpha":1}"#).unwrap();
        assert_eq!(wide.metadata().mnemonic, "swacci(2, 258, 1)");

        for invalid in [
            r#"{"minPeriod":1}"#,
            r#"{"maxPeriod":2}"#,
            r#"{"minPeriod":2.5}"#,
            r#"{"minPeriod":true}"#,
            r#"{"alpha":0}"#,
            r#"{"alpha":1.1}"#,
            r#"{"alpha":null}"#,
            r#"{"alpha":true}"#,
            r#"{"unknown":1}"#,
        ] {
            assert!(create_indicator(id, invalid).is_err(), "accepted {invalid}");
        }
    }
}
