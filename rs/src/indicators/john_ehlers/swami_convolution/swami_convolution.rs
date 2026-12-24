//! Ehlers' Listing 13-1 folded-window correlation heatmap.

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
use crate::indicators::core::outputs::heatmap::Heatmap;
use crate::indicators::john_ehlers::roof_filter::RoofFilter;

/// Optional chart displacement from calculation time.
pub const DISPLAY_OFFSET_BARS: i32 = -4;

/// Configure the inclusive period bank, roofing cutoffs, and input components.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct SwamiConvolutionParams {
    pub min_period: usize,
    pub max_period: usize,
    pub shortest_cycle_period: f64,
    pub longest_cycle_period: f64,
    pub bar_component: Option<BarComponent>,
    pub quote_component: Option<QuoteComponent>,
    pub trade_component: Option<TradeComponent>,
}

impl Default for SwamiConvolutionParams {
    fn default() -> Self {
        Self {
            min_period: 3,
            max_period: 48,
            shortest_cycle_period: 40.0,
            longest_cycle_period: 80.0,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Format the SWACON mnemonic and its input component suffix.
pub fn mnemonic(params: &SwamiConvolutionParams) -> String {
    let suffix = component_triple_mnemonic(
        params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT),
        params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT),
        params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT),
    );
    format!(
        "swacon({}, {}, {}, {}{suffix})",
        params.min_period,
        params.max_period,
        params.shortest_cycle_period,
        params.longest_cycle_period,
    )
}

/// Output kind for the Swami Convolution.
#[repr(u8)]
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum SwamiConvolutionOutput {
    /// The signed convolution heatmap column.
    Value = 1,
}

/// One owned column and its per-period diagnostics in ascending period order.
#[derive(Debug, Clone)]
pub struct SwamiConvolutionResult {
    pub heatmap: Heatmap,
    pub correlation: Vec<f64>,
    pub strength: Vec<f64>,
    pub direction: Vec<f64>,
}

/// Streams a signed correlation heatmap over an inclusive period range.
pub struct SwamiConvolution {
    params: SwamiConvolutionParams,
    meta: Metadata,
    bar_func: fn(&Bar) -> f64,
    quote_func: fn(&Quote) -> f64,
    trade_func: fn(&Trade) -> f64,
    roof: RoofFilter,
    history: Vec<f64>,
    correlation: Vec<f64>,
    count: usize,
}

impl SwamiConvolution {
    /// Create SWACON with the supplied parameters.
    pub fn new(params: &SwamiConvolutionParams) -> Result<Self, String> {
        let (minimum, maximum) = (params.min_period, params.max_period);
        if minimum < 3 || maximum < minimum {
            return Err("require max_period >= min_period >= 3".into());
        }
        let roof = RoofFilter::new_swami_convolution(
            params.longest_cycle_period,
            params.shortest_cycle_period,
        )?;
        let width = maximum - minimum + 1;
        let mut history = Vec::new();
        let mut correlation = Vec::new();
        history
            .try_reserve_exact(maximum)
            .map_err(|error| error.to_string())?;
        correlation
            .try_reserve_exact(width)
            .map_err(|error| error.to_string())?;
        history.resize(maximum, 0.0);
        correlation.resize(width, 0.0);
        let text = mnemonic(params);
        let description = format!("Swami Convolution (SWACON) {text}");
        let meta = build_metadata(
            Identifier::SwamiConvolution,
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
            bar_func: bar_component_value(params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT)),
            quote_func: quote_component_value(
                params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT),
            ),
            trade_func: trade_component_value(
                params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT),
            ),
            roof,
            history,
            correlation,
            count: 0,
        })
    }

    /// Return the configuration.
    pub fn parameters(&self) -> SwamiConvolutionParams {
        self.params
    }

    /// Return the number of accepted samples preceding the first full column.
    pub fn warmup_bars(&self) -> usize {
        self.params.max_period + 1
    }

    /// Return the number of accepted samples since reset.
    pub fn samples_seen(&self) -> usize {
        self.count
    }

    /// Restore zero-seeded filter and correlation histories.
    pub fn reset(&mut self) {
        self.roof.reset();
        self.history.fill(0.0);
        self.correlation.fill(0.0);
        self.count = 0;
    }

    fn update_correlation(&mut self, filtered: f64) {
        let history = &mut self.history;
        let retained = (self.count - 2).min(history.len() - 1);
        history.copy_within(..retained, 1);
        history[0] = filtered;

        let minimum = self.params.min_period;
        for period in minimum..=retained + 1 {
            let (mut sum_x, mut sum_y, mut sum_xx, mut sum_xy, mut sum_yy) =
                (0.0, 0.0, 0.0, 0.0, 0.0);
            for j in 0..period {
                let x = history[j];
                let y = history[period - 1 - j];
                sum_x += x;
                sum_y += y;
                sum_xx += x * x;
                sum_xy += x * y;
                sum_yy += y * y;
            }
            let width = period as f64;
            let product = (width * sum_xx - sum_x * sum_x) * (width * sum_yy - sum_y * sum_y);
            // The listing retains the previous correlation for a degenerate window.
            if product > 0.0 {
                self.correlation[period - minimum] =
                    (width * sum_xy - sum_x * sum_y) / product.sqrt();
            }
        }
    }

    fn empty_result(&self, time: i64) -> SwamiConvolutionResult {
        SwamiConvolutionResult {
            heatmap: Heatmap::empty(
                time,
                self.params.min_period as f64,
                self.params.max_period as f64,
                1.0,
            ),
            correlation: Vec::new(),
            strength: Vec::new(),
            direction: Vec::new(),
        }
    }

    /// Consume one sample and return the heatmap and its diagnostics.
    pub fn try_update(&mut self, sample: f64, time: i64) -> Result<SwamiConvolutionResult, String> {
        if sample.is_nan() {
            return Ok(self.empty_result(time));
        }
        if !sample.is_finite() {
            return Err("price must be finite or NaN".into());
        }

        let (highpass, filtered) = if self.count >= 2 {
            let (highpass, filtered) = self.roof.candidate(sample)?;
            self.update_correlation(filtered);
            (highpass, filtered)
        } else {
            (0.0, 0.0)
        };
        self.roof.commit(sample, highpass, filtered);
        self.count += 1;
        if !self.is_primed() {
            return Ok(self.empty_result(time));
        }

        let width = self.correlation.len();
        let mut strength = Vec::with_capacity(width);
        let mut direction = Vec::with_capacity(width);
        let mut values = Vec::with_capacity(width);
        let (mut value_min, mut value_max) = (f64::INFINITY, f64::NEG_INFINITY);
        for (index, correlation) in self.correlation.iter().enumerate() {
            let period = self.params.min_period + index;
            let exponential = (3.0 * correlation).exp();
            let magnitude = (1.0 + (exponential - 1.0) / (exponential + 1.0)) / 2.0;
            let sign = if self.history[period / 2] < filtered {
                1.0
            } else {
                -1.0
            };
            let value = sign * magnitude;
            strength.push(magnitude);
            direction.push(sign);
            values.push(value);
            value_min = value_min.min(value);
            value_max = value_max.max(value);
        }
        let heatmap = Heatmap::new(
            time,
            self.params.min_period as f64,
            self.params.max_period as f64,
            1.0,
            value_min,
            value_max,
            values,
        );
        Ok(SwamiConvolutionResult {
            heatmap,
            correlation: self.correlation.clone(),
            strength,
            direction,
        })
    }

    /// Consume one sample and panic if the input is invalid.
    pub fn update(&mut self, sample: f64, time: i64) -> SwamiConvolutionResult {
        self.try_update(sample, time).expect("SWACON update failed")
    }
}

impl Indicator for SwamiConvolution {
    fn is_primed(&self) -> bool {
        self.count > self.warmup_bars()
    }

    fn metadata(&self) -> Metadata {
        self.meta.clone()
    }

    fn update_scalar(&mut self, sample: &Scalar) -> Output {
        vec![Box::new(self.update(sample.value, sample.time).heatmap)]
    }

    fn update_bar(&mut self, sample: &Bar) -> Output {
        let price = (self.bar_func)(sample);
        vec![Box::new(self.update(price, sample.time).heatmap)]
    }

    fn update_quote(&mut self, sample: &Quote) -> Output {
        let price = (self.quote_func)(sample);
        vec![Box::new(self.update(price, sample.time).heatmap)]
    }

    fn update_trade(&mut self, sample: &Trade) -> Output {
        let price = (self.trade_func)(sample);
        vec![Box::new(self.update(price, sample.time).heatmap)]
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::indicators::core::outputs::shape::Shape;
    use crate::indicators::factory::create_indicator;
    use crate::indicators::john_ehlers::swami_convolution::testdata::{
        testdata::{test_high, test_input, test_low, test_open},
        *,
    };

    fn check_close(actual: f64, expected: f64, bar: usize, field: &str) {
        if expected.is_nan() {
            assert!(
                actual.is_nan(),
                "bar {bar}, {field}: expected NaN, got {actual}"
            );
        } else {
            assert!(
                (actual - expected).abs() <= 1e-13,
                "bar {bar}, {field}: expected {expected:.17}, got {actual:.17}",
            );
        }
    }

    fn result_values(result: &SwamiConvolutionResult) -> [&[f64]; 4] {
        [
            &result.heatmap.values,
            &result.correlation,
            &result.strength,
            &result.direction,
        ]
    }

    #[test]
    fn swami_convolution_reference() {
        let cases = [
            (
                (3, 48, 40.0, 80.0),
                expected_p03_p148_lp40_hp80_heatmap(),
                expected_p03_p148_lp40_hp80_min(),
                expected_p03_p148_lp40_hp80_max(),
                expected_p03_p148_lp40_hp80_correlation(),
                expected_p03_p148_lp40_hp80_strength(),
                expected_p03_p148_lp40_hp80_direction(),
            ),
            (
                (3, 48, 10.0, 48.0),
                expected_p03_p148_lp10_hp48_heatmap(),
                expected_p03_p148_lp10_hp48_min(),
                expected_p03_p148_lp10_hp48_max(),
                expected_p03_p148_lp10_hp48_correlation(),
                expected_p03_p148_lp10_hp48_strength(),
                expected_p03_p148_lp10_hp48_direction(),
            ),
            (
                (3, 48, 20.0, 80.0),
                expected_p03_p148_lp20_hp80_heatmap(),
                expected_p03_p148_lp20_hp80_min(),
                expected_p03_p148_lp20_hp80_max(),
                expected_p03_p148_lp20_hp80_correlation(),
                expected_p03_p148_lp20_hp80_strength(),
                expected_p03_p148_lp20_hp80_direction(),
            ),
            (
                (3, 48, 40.5, 80.0),
                expected_p03_p148_lp40_5_hp80_heatmap(),
                expected_p03_p148_lp40_5_hp80_min(),
                expected_p03_p148_lp40_5_hp80_max(),
                expected_p03_p148_lp40_5_hp80_correlation(),
                expected_p03_p148_lp40_5_hp80_strength(),
                expected_p03_p148_lp40_5_hp80_direction(),
            ),
            (
                (3, 24, 40.0, 80.0),
                expected_p03_p124_lp40_hp80_heatmap(),
                expected_p03_p124_lp40_hp80_min(),
                expected_p03_p124_lp40_hp80_max(),
                expected_p03_p124_lp40_hp80_correlation(),
                expected_p03_p124_lp40_hp80_strength(),
                expected_p03_p124_lp40_hp80_direction(),
            ),
            (
                (3, 3, 10.0, 48.0),
                expected_p03_p13_lp10_hp48_heatmap(),
                expected_p03_p13_lp10_hp48_min(),
                expected_p03_p13_lp10_hp48_max(),
                expected_p03_p13_lp10_hp48_correlation(),
                expected_p03_p13_lp10_hp48_strength(),
                expected_p03_p13_lp10_hp48_direction(),
            ),
            (
                (24, 48, 40.0, 80.0),
                expected_p024_p148_lp40_hp80_heatmap(),
                expected_p024_p148_lp40_hp80_min(),
                expected_p024_p148_lp40_hp80_max(),
                expected_p024_p148_lp40_hp80_correlation(),
                expected_p024_p148_lp40_hp80_strength(),
                expected_p024_p148_lp40_hp80_direction(),
            ),
            (
                (3, 48, 40.0, 160.0),
                expected_p03_p148_lp40_hp160_heatmap(),
                expected_p03_p148_lp40_hp160_min(),
                expected_p03_p148_lp40_hp160_max(),
                expected_p03_p148_lp40_hp160_correlation(),
                expected_p03_p148_lp40_hp160_strength(),
                expected_p03_p148_lp40_hp160_direction(),
            ),
        ];
        let input = test_input();
        assert_eq!(input.len(), 252);
        for (
            (minimum, maximum, shortest, longest),
            heatmaps,
            minima,
            maxima,
            correlations,
            strengths,
            directions,
        ) in cases
        {
            let params = SwamiConvolutionParams {
                min_period: minimum,
                max_period: maximum,
                shortest_cycle_period: shortest,
                longest_cycle_period: longest,
                ..Default::default()
            };
            let mut indicator = SwamiConvolution::new(&params).unwrap();
            let warmup = maximum + 1;
            let width = maximum - minimum + 1;
            assert_eq!(indicator.warmup_bars(), warmup);
            for length in [
                heatmaps.len(),
                minima.len(),
                maxima.len(),
                correlations.len(),
                strengths.len(),
                directions.len(),
            ] {
                assert_eq!(length, input.len());
            }
            for (i, price) in input.iter().copied().enumerate() {
                let stamp = 1234 + i as i64;
                let result = indicator.update(price, stamp);
                let column = &result.heatmap;
                assert_eq!(column.time, stamp);
                assert_eq!(column.parameter_first, minimum as f64);
                assert_eq!(column.parameter_last, maximum as f64);
                assert_eq!(column.parameter_resolution, 1.0);
                assert_eq!(indicator.is_primed(), i >= warmup);
                check_close(column.value_min, minima[i], i, "minimum");
                check_close(column.value_max, maxima[i], i, "maximum");
                let expected = [
                    &heatmaps[i],
                    &correlations[i],
                    &strengths[i],
                    &directions[i],
                ];
                for (field, (actual, expected)) in
                    result_values(&result).into_iter().zip(expected).enumerate()
                {
                    assert_eq!(expected.len(), width);
                    if i < warmup {
                        assert!(actual.is_empty() && expected.iter().all(|value| value.is_nan()));
                    } else {
                        assert_eq!(actual.len(), width);
                        if field == 3 {
                            assert_eq!(actual, expected);
                        }
                        for (&left, &right) in actual.iter().zip(expected) {
                            check_close(
                                left,
                                right,
                                i,
                                ["heatmap", "correlation", "strength", "direction"][field],
                            );
                        }
                    }
                }
            }
            assert_eq!(indicator.samples_seen(), input.len());
        }
    }

    #[test]
    fn swami_convolution_streaming_and_ownership() {
        let mut indicator = SwamiConvolution::new(&SwamiConvolutionParams {
            max_period: 3,
            ..Default::default()
        })
        .unwrap();
        let input = test_input();
        assert!(indicator.update(f64::NAN, 1234).heatmap.is_empty());
        assert_eq!(indicator.samples_seen(), 0);
        for &price in &input[..4] {
            assert!(indicator.update(price, 1234).heatmap.is_empty());
        }
        let first = indicator.update(input[4], 1234);
        let saved = first.clone();
        let missing = indicator.update(f64::NAN, 1235);
        assert_eq!(missing.heatmap.time, 1235);
        assert!(missing.heatmap.value_min.is_nan() && missing.heatmap.value_max.is_nan());
        assert!(
            result_values(&missing)
                .into_iter()
                .all(|row| row.is_empty())
        );
        for value in [f64::INFINITY, f64::NEG_INFINITY] {
            assert!(indicator.try_update(value, 1234).is_err());
        }
        assert!(indicator.is_primed());
        assert_eq!(indicator.samples_seen(), 5);
        let mut next = indicator.update(input[5], 1234);
        assert_eq!(result_values(&first), result_values(&saved));
        next.heatmap.values[0] = f64::NAN;
        next.correlation[0] = f64::NAN;
        next.strength[0] = f64::NAN;
        next.direction[0] = f64::NAN;
        let following = indicator.update(input[6], 1234);
        indicator.reset();
        assert!(!indicator.is_primed());
        assert_eq!(indicator.samples_seen(), 0);
        let replay: Vec<_> = input[..7]
            .iter()
            .map(|&price| indicator.update(price, 1234))
            .collect();
        assert_eq!(result_values(&replay[4]), result_values(&saved));
        assert_eq!(result_values(&replay[6]), result_values(&following));
        assert_eq!(DISPLAY_OFFSET_BARS, -4);
    }

    #[test]
    fn swami_convolution_flat_prices() {
        let mut indicator = SwamiConvolution::new(&SwamiConvolutionParams {
            max_period: 4,
            ..Default::default()
        })
        .unwrap();
        for _ in 0..7 {
            indicator.update(-10.0, 1234);
        }
        let result = indicator.update(-10.0, 1234);
        assert_eq!(result.heatmap.values, [-0.5, -0.5]);
        assert_eq!(result.heatmap.value_min, -0.5);
        assert_eq!(result.heatmap.value_max, -0.5);
        assert_eq!(result.correlation, [0.0, 0.0]);
        assert_eq!(result.strength, [0.5, 0.5]);
        assert_eq!(result.direction, [-1.0, -1.0]);
    }

    #[test]
    fn swami_convolution_entity_routing() {
        let params = SwamiConvolutionParams {
            max_period: 3,
            bar_component: Some(BarComponent::High),
            quote_component: Some(QuoteComponent::Bid),
            trade_component: Some(TradeComponent::Volume),
            ..Default::default()
        };
        let stamp = 1234;
        let mut indicator = SwamiConvolution::new(&params).unwrap();
        let mut control = SwamiConvolution::new(&params).unwrap();
        for price in [1.0, 2.0, 1.0, 4.0] {
            indicator.update(price, stamp);
            control.update(price, stamp);
        }
        let high = test_high()[0];
        let bar = Bar::new(
            stamp,
            test_open()[0],
            high,
            test_low()[0],
            test_input()[0],
            0.0,
        );
        for (output, price) in [
            (indicator.update_scalar(&Scalar::new(stamp, 8.0)), 8.0),
            (indicator.update_bar(&bar), high),
            (
                indicator.update_quote(&Quote::new(stamp, 10.0, 12.0, 1.0, 1.0)),
                10.0,
            ),
            (indicator.update_trade(&Trade::new(stamp, 4.0, 11.0)), 11.0),
        ] {
            assert_eq!(output.len(), 1);
            let column = output[0].downcast_ref::<Heatmap>().unwrap();
            assert_eq!(column.time, stamp);
            assert_eq!(column.values, control.update(price, stamp).heatmap.values);
        }
    }

    #[test]
    fn swami_convolution_metadata_and_mnemonics() {
        let (high, bid, volume) = (
            Some(BarComponent::High),
            Some(QuoteComponent::Bid),
            Some(TradeComponent::Volume),
        );
        for (bar, quote, trade, suffix) in [
            (None, None, None, ""),
            (high, None, None, ", h"),
            (None, bid, None, ", b"),
            (None, None, volume, ", v"),
            (high, bid, None, ", h, b"),
            (high, None, volume, ", h, v"),
            (None, bid, volume, ", b, v"),
        ] {
            let indicator = SwamiConvolution::new(&SwamiConvolutionParams {
                shortest_cycle_period: 40.5,
                bar_component: bar,
                quote_component: quote,
                trade_component: trade,
                ..Default::default()
            })
            .unwrap();
            let metadata = indicator.metadata();
            let name = format!("swacon(3, 48, 40.5, 80{suffix})");
            assert_eq!(metadata.identifier, Identifier::SwamiConvolution);
            assert_eq!(metadata.mnemonic, name);
            assert!(metadata.description.contains("SWACON"));
            assert_eq!(metadata.outputs.len(), 1);
            assert_eq!(
                metadata.outputs[0].kind,
                SwamiConvolutionOutput::Value as i32
            );
            assert_eq!(metadata.outputs[0].shape, Shape::Heatmap);
            assert_eq!(metadata.outputs[0].mnemonic, name);
        }
    }

    #[test]
    fn swami_convolution_factory() {
        let identifier = Identifier::SwamiConvolution;
        assert_eq!(identifier.as_str(), "swamiConvolution");
        assert_eq!(Identifier::from_str("swamiConvolution"), Some(identifier));
        let defaults = create_indicator(identifier, "{}").unwrap();
        assert_eq!(defaults.metadata().mnemonic, "swacon(3, 48, 40, 80)");
        let configured =
            create_indicator(identifier, r#"{"maxPeriod":3,"shortestCyclePeriod":10.5}"#).unwrap();
        assert_eq!(configured.metadata().mnemonic, "swacon(3, 3, 10.5, 80)");
        for params in [
            r#"{"minPeriod":2}"#,
            r#"{"minPeriod":true}"#,
            r#"{"maxPeriod":3.5}"#,
            r#"{"maxPeriod":null}"#,
            r#"{"minPeriod":5,"maxPeriod":3}"#,
            r#"{"shortestCyclePeriod":1}"#,
            r#"{"longestCyclePeriod":40}"#,
            r#"{"shortestCyclePeriod":2,"longestCyclePeriod":2.5}"#,
            r#"{"longestCyclePeriod":1e300}"#,
            r#"{"barComponent":255}"#,
            r#"{"unknown":0}"#,
        ] {
            assert!(
                create_indicator(identifier, params).is_err(),
                "accepted {params}"
            );
        }
    }
}
