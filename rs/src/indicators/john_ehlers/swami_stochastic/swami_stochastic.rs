//! Ehlers' 2012 TradeStation and 2013 book Swami Stochastic variants.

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

/// Published Swami Stochastic calculation to use.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub enum SwamiStochasticVariant {
    /// TradeStation EMA cascade.
    Classic2012,
    /// Chapter 16 roofed stochastic.
    #[default]
    Roofed2013,
}

/// Configuration for Ehlers' Swami Stochastic.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct SwamiStochasticParams {
    /// First period. Defaults to 5 for the roofed variant or 6 for classic.
    pub min_period: Option<usize>,
    /// Last period, inclusive.
    pub max_period: usize,
    pub variant: SwamiStochasticVariant,
    /// Classic numerator and range EMA weight.
    pub range_alpha: f64,
    /// Classic output EMA weight.
    pub output_alpha: f64,
    /// Roofed SuperSmoother period.
    pub shortest_cycle_period: f64,
    /// Roofed high-pass period.
    pub longest_cycle_period: f64,
    pub bar_component: Option<BarComponent>,
    pub quote_component: Option<QuoteComponent>,
    pub trade_component: Option<TradeComponent>,
}

impl Default for SwamiStochasticParams {
    fn default() -> Self {
        Self {
            min_period: None,
            max_period: 48,
            variant: SwamiStochasticVariant::Roofed2013,
            range_alpha: 0.5,
            output_alpha: 0.2,
            shortest_cycle_period: 10.0,
            longest_cycle_period: 48.0,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

impl SwamiStochasticParams {
    fn minimum(&self) -> usize {
        self.min_period.unwrap_or(match self.variant {
            SwamiStochasticVariant::Classic2012 => 6,
            SwamiStochasticVariant::Roofed2013 => 5,
        })
    }
}

/// Format the active variant's parameters and component suffix.
pub fn mnemonic(params: &SwamiStochasticParams) -> String {
    let minimum = params.minimum();
    let maximum = params.max_period;
    let suffix = component_triple_mnemonic(
        params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT),
        params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT),
        params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT),
    );
    match params.variant {
        SwamiStochasticVariant::Classic2012 => format!(
            "swasto(2012, {minimum}, {maximum}, {}, {}{suffix})",
            params.range_alpha, params.output_alpha,
        ),
        SwamiStochasticVariant::Roofed2013 => format!(
            "swasto(2013, {minimum}, {maximum}, {}, {}{suffix})",
            params.shortest_cycle_period, params.longest_cycle_period,
        ),
    }
}

/// Output kind for the Swami Stochastic.
#[repr(u8)]
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum SwamiStochasticOutput {
    /// The normalized stochastic heatmap column.
    Value = 1,
}

#[derive(Clone, Copy, Default)]
struct Bin {
    numerator: f64,
    denominator: f64,
    ratio: f64,
    value: f64,
    previous_value: f64,
}

fn zeroed_buffer<T: Default + Clone>(length: usize) -> Result<Vec<T>, String> {
    let mut buffer = Vec::new();
    buffer
        .try_reserve_exact(length)
        .map_err(|error| error.to_string())?;
    buffer.resize(length, T::default());
    Ok(buffer)
}

/// Streams a classic or roofed stochastic bank over an inclusive range of periods.
pub struct SwamiStochastic {
    params: SwamiStochasticParams,
    meta: Metadata,
    minimum: usize,
    warmup: usize,
    bar_func: fn(&Bar) -> f64,
    quote_func: fn(&Quote) -> f64,
    trade_func: fn(&Trade) -> f64,
    history: Vec<f64>,
    bins: Vec<Bin>,
    next_bins: Vec<Bin>,
    count: usize,
    roof: Option<RoofFilter>,
}

const OVERFLOW: &str = "SWASTO arithmetic overflowed";

impl SwamiStochastic {
    /// Create SWASTO with the supplied parameters.
    pub fn new(params: &SwamiStochasticParams) -> Result<Self, String> {
        let minimum = params.minimum();
        let maximum = params.max_period;
        if minimum < 2 || maximum < minimum || maximum.checked_add(4).is_none() {
            return Err("require maxPeriod >= minPeriod >= 2 and representable warm-up".into());
        }

        let range_alpha = params.range_alpha;
        let output_alpha = params.output_alpha;
        let shortest = params.shortest_cycle_period;
        let longest = params.longest_cycle_period;
        if !(range_alpha > 0.0 && range_alpha <= 1.0 && output_alpha > 0.0 && output_alpha <= 1.0) {
            return Err("rangeAlpha and outputAlpha must be in (0, 1]".into());
        }
        if !shortest.is_finite() || !longest.is_finite() || shortest < 2.0 || longest <= shortest {
            return Err("require finite longestCyclePeriod > shortestCyclePeriod >= 2".into());
        }
        let (roof, warmup) = match params.variant {
            SwamiStochasticVariant::Classic2012 => {
                if shortest != 10.0 || longest != 48.0 {
                    return Err("cycle periods do not configure classic_2012".into());
                }
                (None, maximum - 1)
            }
            SwamiStochasticVariant::Roofed2013 => {
                if range_alpha != 0.5 || output_alpha != 0.2 {
                    return Err("EMA weights do not configure roofed_2013".into());
                }
                (Some(RoofFilter::new_swami(longest, shortest)?), maximum + 3)
            }
        };
        let text = mnemonic(params);
        let description = format!("Swami Stochastic (SWASTO) {text}");
        let meta = build_metadata(
            Identifier::SwamiStochastic,
            &text,
            &description,
            &[OutputText {
                mnemonic: text.clone(),
                description: description.clone(),
            }],
        );
        let width = maximum - minimum + 1;
        Ok(Self {
            params: SwamiStochasticParams {
                min_period: Some(minimum),
                ..*params
            },
            meta,
            minimum,
            warmup,
            bar_func: bar_component_value(params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT)),
            quote_func: quote_component_value(
                params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT),
            ),
            trade_func: trade_component_value(
                params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT),
            ),
            history: zeroed_buffer(maximum - 1)?,
            bins: zeroed_buffer(width)?,
            next_bins: zeroed_buffer(width)?,
            count: 0,
            roof,
        })
    }

    /// Create SWASTO with the 2013 roofed defaults.
    pub fn new_default() -> Result<Self, String> {
        Self::new(&SwamiStochasticParams::default())
    }

    /// Return the resolved configuration.
    pub fn parameters(&self) -> SwamiStochasticParams {
        self.params
    }

    /// Count the accepted samples preceding the first full column.
    pub fn warmup_bars(&self) -> usize {
        self.warmup
    }

    /// Count the accepted samples since reset.
    pub fn samples_seen(&self) -> usize {
        self.count
    }

    /// Clear sample history and restore the zero-seeded recurrences.
    pub fn reset(&mut self) {
        self.count = 0;
        self.history.fill(0.0);
        self.bins.fill(Bin::default());
        self.next_bins.fill(Bin::default());
        if let Some(roof) = &mut self.roof {
            roof.reset();
        }
    }

    fn update_classic(&self, state: Bin, distance: f64, span: f64) -> Result<Bin, String> {
        let range_alpha = self.params.range_alpha;
        let output_alpha = self.params.output_alpha;
        let numerator = range_alpha * distance + (1.0 - range_alpha) * state.numerator;
        let denominator = range_alpha * span + (1.0 - range_alpha) * state.denominator;
        let value = if denominator != 0.0 {
            output_alpha * (numerator / denominator) + (1.0 - output_alpha) * state.value
        } else {
            state.value
        };
        if !numerator.is_finite() || !denominator.is_finite() || !value.is_finite() {
            return Err(OVERFLOW.into());
        }
        Ok(Bin {
            numerator,
            denominator,
            value,
            ..Bin::default()
        })
    }

    fn update_bank(&mut self, current: f64, history_count: usize) -> Result<(), String> {
        // Extending the window by one observation gives the extrema for the next period.
        let mut high = current;
        let mut low = current;
        let available = history_count.min(self.history.len());
        for (i, &older) in self.history[..available].iter().enumerate() {
            high = high.max(older);
            low = low.min(older);
            let period = i + 2;
            if period < self.minimum {
                continue;
            }
            let index = period - self.minimum;
            let state = self.bins[index];
            let distance = current - low;
            let span = high - low;
            if !distance.is_finite() || !span.is_finite() {
                return Err(OVERFLOW.into());
            }
            self.next_bins[index] = if let Some(roof) = &self.roof {
                let ratio = if span != 0.0 { distance / span } else { 0.5 };
                let value = roof.smooth(ratio, state.ratio, state.value, state.previous_value);
                if !value.is_finite() {
                    return Err(OVERFLOW.into());
                }
                Bin {
                    ratio,
                    value: value.clamp(0.0, 1.0),
                    previous_value: state.value,
                    ..Bin::default()
                }
            } else {
                self.update_classic(state, distance, span)?
            };
        }

        let retained = available.min(self.history.len() - 1);
        self.history.copy_within(..retained, 1);
        self.history[0] = current;
        std::mem::swap(&mut self.bins, &mut self.next_bins);
        Ok(())
    }

    /// Consume one price and report invalid input or arithmetic.
    pub fn try_update(&mut self, sample: f64, time: i64) -> Result<Heatmap, String> {
        let first = self.minimum as f64;
        let last = self.params.max_period as f64;
        if sample.is_nan() {
            return Ok(Heatmap::empty(time, first, last, 1.0));
        }
        if !sample.is_finite() {
            return Err("price must be finite or NaN".into());
        }

        let (current, history_count, highpass) = match &self.roof {
            None => (Some(sample), self.count, 0.0),
            Some(_) if self.count < 2 => (None, 0, 0.0),
            Some(roof) => {
                let (high, filtered) = roof.candidate(sample)?;
                (Some(filtered), self.count - 2, high)
            }
        };
        if let Some(value) = current {
            self.update_bank(value, history_count)?;
        }
        if let Some(roof) = &mut self.roof {
            roof.commit(sample, highpass, current.unwrap_or(0.0));
        }
        self.count += 1;

        if !self.is_primed() {
            return Ok(Heatmap::empty(time, first, last, 1.0));
        }
        let values: Vec<_> = self.bins.iter().map(|state| state.value).collect();
        let (value_min, value_max) = values
            .iter()
            .fold((values[0], values[0]), |(low, high), &value| {
                (low.min(value), high.max(value))
            });
        Ok(Heatmap::new(
            time, first, last, 1.0, value_min, value_max, values,
        ))
    }

    /// Consume one price and return its heatmap column.
    pub fn update(&mut self, sample: f64, time: i64) -> Heatmap {
        self.try_update(sample, time)
            .expect("invalid SWASTO update")
    }
}

impl Indicator for SwamiStochastic {
    fn is_primed(&self) -> bool {
        self.count > self.warmup
    }

    fn metadata(&self) -> Metadata {
        self.meta.clone()
    }

    fn update_scalar(&mut self, sample: &Scalar) -> Output {
        vec![Box::new(self.update(sample.value, sample.time))]
    }

    fn update_bar(&mut self, sample: &Bar) -> Output {
        let price = (self.bar_func)(sample);
        vec![Box::new(self.update(price, sample.time))]
    }

    fn update_quote(&mut self, sample: &Quote) -> Output {
        let price = (self.quote_func)(sample);
        vec![Box::new(self.update(price, sample.time))]
    }

    fn update_trade(&mut self, sample: &Trade) -> Output {
        let price = (self.trade_func)(sample);
        vec![Box::new(self.update(price, sample.time))]
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::indicators::core::outputs::shape::Shape;
    use crate::indicators::factory::create_indicator;
    use crate::indicators::john_ehlers::swami_stochastic::testdata::{
        testdata::{test_high, test_input, test_low, test_open},
        *,
    };

    #[test]
    fn swami_stochastic_reference() {
        use SwamiStochasticVariant::Classic2012;
        let defaults = SwamiStochasticParams::default();
        let cases = [
            (
                "v2012_p06_p148",
                SwamiStochasticParams {
                    variant: Classic2012,
                    min_period: Some(6),
                    ..defaults
                },
                expected_v2012_p06_p148_heatmap(),
                expected_v2012_p06_p148_min(),
                expected_v2012_p06_p148_max(),
            ),
            (
                "v2012_p06_p124",
                SwamiStochasticParams {
                    variant: Classic2012,
                    max_period: 24,
                    ..defaults
                },
                expected_v2012_p06_p124_heatmap(),
                expected_v2012_p06_p124_min(),
                expected_v2012_p06_p124_max(),
            ),
            (
                "v2012_p06_p148_ra1_oa0_5",
                SwamiStochasticParams {
                    variant: Classic2012,
                    range_alpha: 1.0,
                    output_alpha: 0.5,
                    ..defaults
                },
                expected_v2012_p06_p148_ra1_oa0_5_heatmap(),
                expected_v2012_p06_p148_ra1_oa0_5_min(),
                expected_v2012_p06_p148_ra1_oa0_5_max(),
            ),
            (
                "v2012_p02_p12",
                SwamiStochasticParams {
                    variant: Classic2012,
                    min_period: Some(2),
                    max_period: 2,
                    ..defaults
                },
                expected_v2012_p02_p12_heatmap(),
                expected_v2012_p02_p12_min(),
                expected_v2012_p02_p12_max(),
            ),
            (
                "v2013_p05_p148",
                defaults,
                expected_v2013_p05_p148_heatmap(),
                expected_v2013_p05_p148_min(),
                expected_v2013_p05_p148_max(),
            ),
            (
                "v2013_p05_p124",
                SwamiStochasticParams {
                    max_period: 24,
                    ..defaults
                },
                expected_v2013_p05_p124_heatmap(),
                expected_v2013_p05_p124_min(),
                expected_v2013_p05_p124_max(),
            ),
            (
                "v2013_p05_p148_lp10_5",
                SwamiStochasticParams {
                    shortest_cycle_period: 10.5,
                    ..defaults
                },
                expected_v2013_p05_p148_lp10_5_heatmap(),
                expected_v2013_p05_p148_lp10_5_min(),
                expected_v2013_p05_p148_lp10_5_max(),
            ),
            (
                "v2013_p05_p148_lp20_hp80",
                SwamiStochasticParams {
                    shortest_cycle_period: 20.0,
                    longest_cycle_period: 80.0,
                    ..defaults
                },
                expected_v2013_p05_p148_lp20_hp80_heatmap(),
                expected_v2013_p05_p148_lp20_hp80_min(),
                expected_v2013_p05_p148_lp20_hp80_max(),
            ),
        ];
        let (open, high, low, close) = (test_open(), test_high(), test_low(), test_input());
        for (name, params, rows, minima, maxima) in cases {
            let mut indicator = SwamiStochastic::new(&params).unwrap();
            let minimum = indicator.parameters().min_period.unwrap();
            let maximum = params.max_period;
            let width = maximum - minimum + 1;
            let warmup = if params.variant == Classic2012 {
                maximum - 1
            } else {
                maximum + 3
            };
            assert_eq!(indicator.warmup_bars(), warmup);
            for (i, &price) in close.iter().enumerate() {
                let bar = Bar::new(1234, open[i], high[i], low[i], price, 0.0);
                let output = indicator.update_bar(&bar);
                let column = output[0].downcast_ref::<Heatmap>().unwrap();
                assert_eq!(column.time, 1234);
                assert_eq!(
                    (
                        column.parameter_first,
                        column.parameter_last,
                        column.parameter_resolution
                    ),
                    (minimum as f64, maximum as f64, 1.0)
                );
                assert_eq!(rows[i].len(), width);
                assert_eq!(indicator.is_primed(), i >= warmup);
                if i < warmup {
                    assert!(
                        column.is_empty() && column.value_min.is_nan() && column.value_max.is_nan()
                    );
                    assert!(
                        minima[i].is_nan()
                            && maxima[i].is_nan()
                            && rows[i].iter().all(|value| value.is_nan())
                    );
                    continue;
                }
                assert_eq!(column.values.len(), width);
                assert_eq!(
                    column.value_min,
                    column.values.iter().copied().reduce(f64::min).unwrap()
                );
                assert_eq!(
                    column.value_max,
                    column.values.iter().copied().reduce(f64::max).unwrap()
                );
                let bounds = [(column.value_min, minima[i]), (column.value_max, maxima[i])];
                for (actual, expected) in bounds
                    .into_iter()
                    .chain(column.values.iter().copied().zip(rows[i].iter().copied()))
                {
                    assert!(
                        (actual - expected).abs() <= 1e-13,
                        "{name}, bar {}: {actual:.17} != {expected:.17}",
                        i + 1
                    );
                }
            }
            assert_eq!(indicator.samples_seen(), 252);
        }
    }

    #[test]
    fn swami_stochastic_streaming() {
        use SwamiStochasticVariant::{Classic2012, Roofed2013};
        for variant in [Classic2012, Roofed2013] {
            let options = SwamiStochasticParams {
                variant,
                min_period: Some(2),
                max_period: 3,
                ..Default::default()
            };
            let mut indicator = SwamiStochastic::new(&options).unwrap();
            let mut control = SwamiStochastic::new(&options).unwrap();
            let prices = [9.0, 8.0, 7.0, 11.0, 5.0, 12.0, 13.0, 9.0];
            let mut outputs: Vec<_> = prices
                .iter()
                .map(|&price| indicator.update(price, 0))
                .collect();
            for (&price, output) in prices.iter().zip(&outputs) {
                assert_eq!(control.update(price, 0).values, output.values);
            }
            let previous_column = outputs.last_mut().unwrap();
            let saved = previous_column.values.clone();
            assert!(indicator.update(f64::NAN, 0).is_empty());
            assert!(indicator.try_update(f64::INFINITY, 0).is_err());
            assert_eq!(indicator.samples_seen(), prices.len());
            assert!(indicator.is_primed());
            assert_eq!(
                indicator.update(5.0, 0).values,
                control.update(5.0, 0).values
            );
            assert_eq!(previous_column.values, saved);
            previous_column.values[0] = -1.0;
            indicator.reset();
            assert_eq!(indicator.samples_seen(), 0);
            let replay = prices
                .into_iter()
                .map(|price| indicator.update(price, 0))
                .last()
                .unwrap();
            assert_eq!(replay.values, saved);

            indicator.reset();
            let flat = (0..160).map(|_| indicator.update(-10.0, 0)).last().unwrap();
            let neutral = if variant == Roofed2013 { 0.5 } else { 0.0 };
            assert!(
                flat.values
                    .iter()
                    .all(|&value| (value - neutral).abs() <= 1e-13)
            );

            let (overflow_options, prefix, rejected) = if variant == Roofed2013 {
                (
                    SwamiStochasticParams {
                        shortest_cycle_period: 2.0,
                        longest_cycle_period: 2.5,
                        ..options
                    },
                    &[8e307, 1.0][..],
                    1e308,
                )
            } else {
                (options, &[8e307][..], -1.1e308)
            };
            let mut indicator = SwamiStochastic::new(&overflow_options).unwrap();
            let mut control = SwamiStochastic::new(&overflow_options).unwrap();
            for &price in prefix {
                indicator.update(price, 0);
                control.update(price, 0);
            }
            assert!(indicator.try_update(rejected, 0).is_err());
            assert_eq!(indicator.samples_seen(), prefix.len());
            for price in 2..9 {
                assert_eq!(
                    indicator.update(f64::from(price), 0).values,
                    control.update(f64::from(price), 0).values
                );
            }
        }
    }

    #[test]
    fn swami_stochastic_factory_and_routing() {
        let identifier = Identifier::SwamiStochastic;
        assert_eq!(identifier.as_str(), "swamiStochastic");
        assert_eq!(Identifier::from_str(identifier.as_str()), Some(identifier));
        let metadata = create_indicator(identifier, "{}").unwrap().metadata();
        assert_eq!(metadata.mnemonic, "swasto(2013, 5, 48, 10, 48)");
        let classic = create_indicator(identifier, r#"{"variant":"classic_2012"}"#).unwrap();
        assert_eq!(classic.metadata().mnemonic, "swasto(2012, 6, 48, 0.5, 0.2)");
        for options in [
            r#"{"variant":"unknown"}"#,
            r#"{"minPeriod":1}"#,
            r#"{"maxPeriod":4.5}"#,
            r#"{"maxPeriod":null}"#,
            r#"{"outputAlpha":0.7}"#,
            r#"{"variant":"classic_2012","shortestCyclePeriod":9}"#,
            r#"{"unknown":1}"#,
        ] {
            assert!(create_indicator(identifier, options).is_err(), "{options}");
        }
        for flags in 0..8 {
            let options = SwamiStochasticParams {
                variant: SwamiStochasticVariant::Classic2012,
                min_period: Some(2),
                max_period: 2,
                bar_component: (flags & 1 != 0).then_some(BarComponent::High),
                quote_component: (flags & 2 != 0).then_some(QuoteComponent::Bid),
                trade_component: (flags & 4 != 0).then_some(TradeComponent::Volume),
                ..Default::default()
            };
            let mut indicator = SwamiStochastic::new(&options).unwrap();
            let mut control = SwamiStochastic::new(&options).unwrap();
            let suffix = [
                if flags & 1 != 0 { ", h" } else { "" },
                if flags & 2 != 0 { ", b" } else { "" },
                if flags & 4 != 0 { ", v" } else { "" },
            ]
            .concat();
            let expected = format!("swasto(2012, 2, 2, 0.5, 0.2{suffix})");
            let metadata = indicator.metadata();
            assert_eq!(metadata.identifier, identifier);
            assert_eq!(metadata.mnemonic, expected);
            assert_eq!(metadata.outputs.len(), 1);
            assert_eq!(metadata.outputs[0].mnemonic, expected);
            assert_eq!(metadata.outputs[0].shape, Shape::Heatmap);
            assert_eq!(
                metadata.outputs[0].kind,
                SwamiStochasticOutput::Value as i32
            );

            let outputs = [
                indicator.update_bar(&Bar::new(1234, 5.0, 11.0, 1.0, 5.0, 2.0)),
                indicator.update_quote(&Quote::new(1234, 9.0, 13.0, 1.0, 2.0)),
                indicator.update_trade(&Trade::new(1234, 8.0, 15.0)),
                indicator.update_scalar(&Scalar::new(1234, 4.0)),
            ];
            let prices = [
                if flags & 1 != 0 { 11.0 } else { 5.0 },
                if flags & 2 != 0 { 9.0 } else { 11.0 },
                if flags & 4 != 0 { 15.0 } else { 8.0 },
                4.0,
            ];
            for (output, price) in outputs.iter().zip(prices) {
                let column = output[0].downcast_ref::<Heatmap>().unwrap();
                assert_eq!(column.time, 1234);
                assert_eq!(column.values, control.update(price, 1234).values);
            }
        }
    }
}
