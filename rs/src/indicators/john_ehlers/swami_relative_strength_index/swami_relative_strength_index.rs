//! Ehlers' 2012 TradeStation and 2013 book Swami RSI variants.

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
use crate::indicators::core::outputs::heatmap::Heatmap;

/// Published Swami RSI calculation to use.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub enum SwamiRelativeStrengthIndexVariant {
    /// TradeStation Wilder-style RSI.
    Classic2012,
    /// Chapter 16 finite-window RSI.
    #[default]
    Roofed2013,
}

/// Configuration for Ehlers' Swami Relative Strength Index.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct SwamiRelativeStrengthIndexParams {
    /// First period. Defaults to 5 for the roofed variant or 12 for classic.
    pub min_period: Option<usize>,
    /// Last period, inclusive.
    pub max_period: usize,
    pub variant: SwamiRelativeStrengthIndexVariant,
    /// Classic output EMA weight.
    pub alpha: f64,
    /// Classic signed-ratio contrast.
    pub contrast: f64,
    /// Roofed SuperSmoother period.
    pub shortest_cycle_period: f64,
    /// Roofed high-pass period.
    pub longest_cycle_period: f64,
    pub bar_component: Option<BarComponent>,
    pub quote_component: Option<QuoteComponent>,
    pub trade_component: Option<TradeComponent>,
}

impl Default for SwamiRelativeStrengthIndexParams {
    fn default() -> Self {
        Self {
            min_period: None,
            max_period: 48,
            variant: SwamiRelativeStrengthIndexVariant::Roofed2013,
            alpha: 0.33,
            contrast: 4.0,
            shortest_cycle_period: 10.0,
            longest_cycle_period: 48.0,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

impl SwamiRelativeStrengthIndexParams {
    fn minimum(&self) -> usize {
        self.min_period.unwrap_or(match self.variant {
            SwamiRelativeStrengthIndexVariant::Classic2012 => 12,
            SwamiRelativeStrengthIndexVariant::Roofed2013 => 5,
        })
    }
}

/// Format the active variant's parameters and component suffix.
pub fn mnemonic(params: &SwamiRelativeStrengthIndexParams) -> String {
    let minimum = params.minimum();
    let maximum = params.max_period;
    let suffix = component_triple_mnemonic(
        params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT),
        params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT),
        params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT),
    );
    match params.variant {
        SwamiRelativeStrengthIndexVariant::Classic2012 => format!(
            "swarsi(2012, {minimum}, {maximum}, {}, {}{suffix})",
            params.alpha,
            params.contrast + 0.0,
        ),
        SwamiRelativeStrengthIndexVariant::Roofed2013 => format!(
            "swarsi(2013, {minimum}, {maximum}, {}, {}{suffix})",
            params.shortest_cycle_period, params.longest_cycle_period,
        ),
    }
}

/// Output kind for the Swami Relative Strength Index.
#[repr(u8)]
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum SwamiRelativeStrengthIndexOutput {
    /// The normalized RSI heatmap column.
    Value = 1,
}

#[derive(Clone, Copy, Default)]
struct Bin {
    net_change: f64,
    absolute_change: f64,
    ratio: f64,
    value: f64,
    previous_value: f64,
}

struct Roofing {
    gain: f64,
    pole: f64,
    c1: f64,
    c2: f64,
    c3: f64,
    highpass1: f64,
    highpass2: f64,
    filtered1: f64,
    filtered2: f64,
    history: Vec<f64>,
}

fn zeroed_buffer<T: Default + Clone>(length: usize) -> Result<Vec<T>, String> {
    let mut buffer = Vec::new();
    buffer
        .try_reserve_exact(length)
        .map_err(|error| error.to_string())?;
    buffer.resize(length, T::default());
    Ok(buffer)
}

impl Roofing {
    fn new(shortest: f64, longest: f64, maximum: usize) -> Result<Self, String> {
        let angle = SQRT_2 * PI / longest;
        if !(angle > 0.0 && angle < PI) {
            return Err("high-pass angle must be strictly between zero and pi".into());
        }
        let tangent = (angle / 2.0).tan();
        let highpass_alpha = 2.0 * tangent / (1.0 + tangent);
        let gain = 1.0 - highpass_alpha / 2.0;
        let pole = 1.0 - highpass_alpha;
        let angle = SQRT_2 * PI / shortest;
        let decay = (-angle).exp();
        let c2 = 2.0 * decay * angle.cos();
        let c3 = -decay * decay;
        let c1 = 1.0 - c2 - c3;
        if !(pole.abs() < 1.0 && decay > 0.0 && decay < 1.0 && c1 > 0.0) {
            return Err("cycle periods must yield stable roofing coefficients".into());
        }
        Ok(Self {
            gain,
            pole,
            c1,
            c2,
            c3,
            highpass1: 0.0,
            highpass2: 0.0,
            filtered1: 0.0,
            filtered2: 0.0,
            history: zeroed_buffer(maximum)?,
        })
    }

    fn reset(&mut self) {
        self.highpass1 = 0.0;
        self.highpass2 = 0.0;
        self.filtered1 = 0.0;
        self.filtered2 = 0.0;
        self.history.fill(0.0);
    }
}

/// Streams a classic or roofed RSI bank over an inclusive range of periods.
pub struct SwamiRelativeStrengthIndex {
    params: SwamiRelativeStrengthIndexParams,
    meta: Metadata,
    minimum: usize,
    warmup: usize,
    bar_func: fn(&Bar) -> f64,
    quote_func: fn(&Quote) -> f64,
    trade_func: fn(&Trade) -> f64,
    complement: f64,
    bins: Vec<Bin>,
    next_bins: Vec<Bin>,
    count: usize,
    price1: f64,
    price2: f64,
    roof: Option<Roofing>,
}

const OVERFLOW: &str = "SWARSI arithmetic overflowed";

impl SwamiRelativeStrengthIndex {
    /// Create SWARSI with the supplied parameters.
    pub fn new(params: &SwamiRelativeStrengthIndexParams) -> Result<Self, String> {
        let minimum = params.minimum();
        let maximum = params.max_period;
        if minimum == 0 || maximum < minimum || maximum.checked_add(5).is_none() {
            return Err("require maxPeriod >= minPeriod >= 1 and representable warm-up".into());
        }

        let alpha = params.alpha;
        let contrast = params.contrast;
        let shortest = params.shortest_cycle_period;
        let longest = params.longest_cycle_period;
        if !(alpha > 0.0 && alpha <= 1.0 && contrast.is_finite() && contrast >= 0.0) {
            return Err("require alpha in (0, 1] and finite contrast >= 0".into());
        }
        if !shortest.is_finite() || !longest.is_finite() || shortest < 2.0 || longest <= shortest {
            return Err("require finite longestCyclePeriod > shortestCyclePeriod >= 2".into());
        }
        let (roof, warmup) = match params.variant {
            SwamiRelativeStrengthIndexVariant::Classic2012 => {
                if shortest != 10.0 || longest != 48.0 {
                    return Err("cycle periods do not configure classic_2012".into());
                }
                (None, maximum)
            }
            SwamiRelativeStrengthIndexVariant::Roofed2013 => {
                if alpha != 0.33 || contrast != 4.0 {
                    return Err("alpha and contrast do not configure roofed_2013".into());
                }
                (Some(Roofing::new(shortest, longest, maximum)?), maximum + 4)
            }
        };
        let text = mnemonic(params);
        let description = format!("Swami Relative Strength Index (SWARSI) {text}");
        let meta = build_metadata(
            Identifier::SwamiRelativeStrengthIndex,
            &text,
            &description,
            &[OutputText {
                mnemonic: text.clone(),
                description: description.clone(),
            }],
        );
        let width = maximum - minimum + 1;
        Ok(Self {
            params: SwamiRelativeStrengthIndexParams {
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
            complement: if alpha == 0.33 { 0.67 } else { 1.0 - alpha },
            bins: zeroed_buffer(width)?,
            next_bins: zeroed_buffer(width)?,
            count: 0,
            price1: 0.0,
            price2: 0.0,
            roof,
        })
    }

    /// Create SWARSI with the 2013 roofed defaults.
    pub fn new_default() -> Result<Self, String> {
        Self::new(&SwamiRelativeStrengthIndexParams::default())
    }

    /// Return the resolved configuration.
    pub fn parameters(&self) -> SwamiRelativeStrengthIndexParams {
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
        self.price1 = 0.0;
        self.price2 = 0.0;
        self.bins.fill(Bin::default());
        self.next_bins.fill(Bin::default());
        if let Some(roof) = &mut self.roof {
            roof.reset();
        }
    }

    fn update_classic(&mut self, price: f64) -> Result<(), String> {
        if self.count == 0 {
            return Ok(());
        }
        let difference = price - self.price1;
        for (index, state) in self.bins.iter().enumerate() {
            let weight = 1.0 / (self.minimum + index) as f64;
            let net_change = state.net_change + weight * (difference - state.net_change);
            let absolute_change =
                state.absolute_change + weight * (difference.abs() - state.absolute_change);
            let ratio = if absolute_change != 0.0 {
                net_change / absolute_change
            } else {
                0.0
            };
            let value = self.params.alpha * (self.params.contrast * ratio + 1.0) / 2.0
                + self.complement * state.value;
            if !net_change.is_finite() || !absolute_change.is_finite() || !value.is_finite() {
                return Err(OVERFLOW.into());
            }
            self.next_bins[index] = Bin {
                net_change,
                absolute_change,
                value: value.clamp(0.0, 1.0),
                ..Bin::default()
            };
        }
        Ok(())
    }

    fn update_period_bank(&mut self, price: f64) -> Result<(), String> {
        let Some(roof) = self.roof.as_mut() else {
            return self.update_classic(price);
        };
        if self.count < 2 {
            return Ok(());
        }
        let difference = price - 2.0 * self.price1 + self.price2;
        let highpass = roof.gain * roof.gain * difference + 2.0 * roof.pole * roof.highpass1
            - roof.pole * roof.pole * roof.highpass2;
        let filtered = roof.c1 * (highpass + roof.highpass1) / 2.0
            + roof.c2 * roof.filtered1
            + roof.c3 * roof.filtered2;
        if !highpass.is_finite() || !filtered.is_finite() {
            return Err(OVERFLOW.into());
        }

        // Each longer window extends the same newest-first sums by one change.
        let mut gains = 0.0;
        let mut losses = 0.0;
        let mut newer = filtered;
        let available = (self.count - 2).min(roof.history.len());
        for (i, &older) in roof.history[..available].iter().enumerate() {
            if newer > older {
                gains += newer - older;
            } else if newer < older {
                losses += older - newer;
            }
            newer = older;
            let period = i + 1;
            if period < self.minimum {
                continue;
            }
            let index = period - self.minimum;
            let state = self.bins[index];
            let change_sum = gains + losses;
            let ratio = if change_sum != 0.0 {
                gains / change_sum
            } else {
                state.ratio
            };
            let value = roof.c1 * (ratio + state.ratio) / 2.0
                + roof.c2 * state.value
                + roof.c3 * state.previous_value;
            if !change_sum.is_finite() || !value.is_finite() {
                return Err(OVERFLOW.into());
            }
            self.next_bins[index] = Bin {
                ratio,
                value: value.clamp(0.0, 1.0),
                previous_value: state.value,
                ..Bin::default()
            };
        }

        let retained = available.min(roof.history.len() - 1);
        roof.history.copy_within(..retained, 1);
        roof.history[0] = filtered;
        roof.highpass2 = roof.highpass1;
        roof.highpass1 = highpass;
        roof.filtered2 = roof.filtered1;
        roof.filtered1 = filtered;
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

        self.update_period_bank(sample)?;
        std::mem::swap(&mut self.bins, &mut self.next_bins);
        self.price2 = self.price1;
        self.price1 = sample;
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
            .expect("invalid SWARSI update")
    }
}

impl Indicator for SwamiRelativeStrengthIndex {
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
    use crate::indicators::john_ehlers::swami_relative_strength_index::testdata::{
        testdata::{test_high, test_input, test_low, test_open},
        *,
    };

    #[test]
    fn swami_relative_strength_index_reference() {
        use SwamiRelativeStrengthIndexVariant::Classic2012;
        let defaults = SwamiRelativeStrengthIndexParams::default();
        let cases = [
            (
                "v2012_p012_p148",
                SwamiRelativeStrengthIndexParams {
                    variant: Classic2012,
                    min_period: Some(12),
                    ..defaults
                },
                expected_v2012_p012_p148_heatmap(),
                expected_v2012_p012_p148_min(),
                expected_v2012_p012_p148_max(),
            ),
            (
                "v2012_p012_p148_c1",
                SwamiRelativeStrengthIndexParams {
                    variant: Classic2012,
                    contrast: 1.0,
                    ..defaults
                },
                expected_v2012_p012_p148_c1_heatmap(),
                expected_v2012_p012_p148_c1_min(),
                expected_v2012_p012_p148_c1_max(),
            ),
            (
                "v2012_p012_p124_a0_1",
                SwamiRelativeStrengthIndexParams {
                    variant: Classic2012,
                    max_period: 24,
                    alpha: 0.1,
                    ..defaults
                },
                expected_v2012_p012_p124_a0_1_heatmap(),
                expected_v2012_p012_p124_a0_1_min(),
                expected_v2012_p012_p124_a0_1_max(),
            ),
            (
                "v2012_p01_p11",
                SwamiRelativeStrengthIndexParams {
                    variant: Classic2012,
                    min_period: Some(1),
                    max_period: 1,
                    ..defaults
                },
                expected_v2012_p01_p11_heatmap(),
                expected_v2012_p01_p11_min(),
                expected_v2012_p01_p11_max(),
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
                SwamiRelativeStrengthIndexParams {
                    max_period: 24,
                    ..defaults
                },
                expected_v2013_p05_p124_heatmap(),
                expected_v2013_p05_p124_min(),
                expected_v2013_p05_p124_max(),
            ),
            (
                "v2013_p05_p148_lp10_5",
                SwamiRelativeStrengthIndexParams {
                    shortest_cycle_period: 10.5,
                    ..defaults
                },
                expected_v2013_p05_p148_lp10_5_heatmap(),
                expected_v2013_p05_p148_lp10_5_min(),
                expected_v2013_p05_p148_lp10_5_max(),
            ),
            (
                "v2013_p05_p148_lp20_hp80",
                SwamiRelativeStrengthIndexParams {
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
            let mut indicator = SwamiRelativeStrengthIndex::new(&params).unwrap();
            let minimum = indicator.parameters().min_period.unwrap();
            let maximum = params.max_period;
            let width = maximum - minimum + 1;
            let warmup = if params.variant == Classic2012 {
                maximum
            } else {
                maximum + 4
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
    fn swami_relative_strength_index_streaming() {
        use SwamiRelativeStrengthIndexVariant::{Classic2012, Roofed2013};
        for variant in [Classic2012, Roofed2013] {
            let options = SwamiRelativeStrengthIndexParams {
                variant,
                min_period: Some(1),
                max_period: 2,
                ..Default::default()
            };
            let mut indicator = SwamiRelativeStrengthIndex::new(&options).unwrap();
            let mut control = SwamiRelativeStrengthIndex::new(&options).unwrap();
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
            let neutral = if variant == Classic2012 { 0.5 } else { 0.0 };
            assert!(
                flat.values
                    .iter()
                    .all(|&value| (value - neutral).abs() <= 1e-13)
            );

            indicator.reset();
            indicator.update(1e308, 0);
            if variant == Roofed2013 {
                indicator.update(1e308, 0);
            }
            let count = indicator.samples_seen();
            assert_eq!(indicator.try_update(-1e308, 0).unwrap_err(), OVERFLOW);
            assert_eq!(indicator.samples_seen(), count);
        }
    }

    #[test]
    fn swami_relative_strength_index_factory_and_routing() {
        let identifier = Identifier::SwamiRelativeStrengthIndex;
        assert_eq!(identifier.as_str(), "swamiRelativeStrengthIndex");
        assert_eq!(Identifier::from_str(identifier.as_str()), Some(identifier));
        let metadata = create_indicator(identifier, "{}").unwrap().metadata();
        assert_eq!(metadata.mnemonic, "swarsi(2013, 5, 48, 10, 48)");
        let classic = create_indicator(identifier, r#"{"variant":"classic_2012"}"#).unwrap();
        assert_eq!(classic.metadata().mnemonic, "swarsi(2012, 12, 48, 0.33, 4)");
        for options in [
            r#"{"variant":"unknown"}"#,
            r#"{"minPeriod":0}"#,
            r#"{"maxPeriod":4.5}"#,
            r#"{"maxPeriod":null}"#,
            r#"{"alpha":0.5}"#,
            r#"{"variant":"classic_2012","shortestCyclePeriod":9}"#,
            r#"{"unknown":1}"#,
        ] {
            assert!(create_indicator(identifier, options).is_err(), "{options}");
        }
        for flags in 0..8 {
            let options = SwamiRelativeStrengthIndexParams {
                variant: SwamiRelativeStrengthIndexVariant::Classic2012,
                min_period: Some(1),
                max_period: 1,
                bar_component: (flags & 1 != 0).then_some(BarComponent::High),
                quote_component: (flags & 2 != 0).then_some(QuoteComponent::Bid),
                trade_component: (flags & 4 != 0).then_some(TradeComponent::Volume),
                ..Default::default()
            };
            let mut indicator = SwamiRelativeStrengthIndex::new(&options).unwrap();
            let mut control = SwamiRelativeStrengthIndex::new(&options).unwrap();
            let suffix = [
                if flags & 1 != 0 { ", h" } else { "" },
                if flags & 2 != 0 { ", b" } else { "" },
                if flags & 4 != 0 { ", v" } else { "" },
            ]
            .concat();
            let expected = format!("swarsi(2012, 1, 1, 0.33, 4{suffix})");
            let metadata = indicator.metadata();
            assert_eq!(metadata.identifier, identifier);
            assert_eq!(metadata.mnemonic, expected);
            assert_eq!(metadata.outputs.len(), 1);
            assert_eq!(metadata.outputs[0].mnemonic, expected);
            assert_eq!(metadata.outputs[0].shape, Shape::Heatmap);
            assert_eq!(
                metadata.outputs[0].kind,
                SwamiRelativeStrengthIndexOutput::Value as i32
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
