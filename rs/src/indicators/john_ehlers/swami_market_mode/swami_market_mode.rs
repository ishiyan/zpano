//! Ehlers' OmniTrader Swami Market Mode heatmap.

use std::f64::consts::PI;

use crate::entities::bar::Bar;
use crate::entities::bar_component::{BarComponent, component_value as bar_component_value};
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

/// Configure the inclusive period bank, bandwidth, thresholds, and inputs.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct SwamiMarketModeParams {
    pub min_period: usize,
    pub max_period: usize,
    pub delta: f64,
    pub fraction: f64,
    pub peak_average_length: usize,
    pub bar_component: Option<BarComponent>,
    pub quote_component: Option<QuoteComponent>,
    pub trade_component: Option<TradeComponent>,
}

impl Default for SwamiMarketModeParams {
    fn default() -> Self {
        Self {
            min_period: 4,
            max_period: 48,
            delta: 0.25,
            fraction: 0.25,
            peak_average_length: 50,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Format the SWAMAM mnemonic and its input component suffix.
pub fn mnemonic(params: &SwamiMarketModeParams) -> String {
    let suffix = component_triple_mnemonic(
        params.bar_component.unwrap_or(BarComponent::Median),
        params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT),
        params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT),
    );
    format!(
        "swamam({}, {}, {}, {}, {}{suffix})",
        params.min_period,
        params.max_period,
        params.delta,
        params.fraction,
        params.peak_average_length,
    )
}

/// Output kind for Ehlers' Swami Market Mode.
#[repr(u8)]
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum SwamiMarketModeOutput {
    /// The categorical market-mode heatmap column.
    Value = 1,
}

/// One owned column and its diagnostics in ascending period order.
#[derive(Debug, Clone)]
pub struct SwamiMarketModeResult {
    pub heatmap: Heatmap,
    pub mean: Vec<f64>,
    pub upper: Vec<f64>,
    pub lower: Vec<f64>,
}

/// Sum newest to oldest, preserving the reference's rounding order.
fn window_average(history: &[f64], newest: usize) -> f64 {
    let mut sum = 0.0;
    for value in history[..=newest]
        .iter()
        .rev()
        .chain(history[newest + 1..].iter().rev())
    {
        sum += value;
    }
    sum / history.len() as f64
}

fn allocate_history(length: usize) -> Result<Vec<f64>, String> {
    let mut history = Vec::new();
    history
        .try_reserve_exact(length)
        .map_err(|error| error.to_string())?;
    history.resize(length, 0.0);
    Ok(history)
}

struct PeriodState {
    alpha: f64,
    gain: f64,
    feedback: f64,
    band_pass_previous: f64,
    band_pass_older: f64,
    peak: f64,
    valley: f64,
    band_pass_history: Vec<f64>,
    peak_history: Vec<f64>,
    valley_history: Vec<f64>,
}

impl PeriodState {
    fn new(period: usize, delta: f64, peak_average_length: usize) -> Result<Self, String> {
        let beta = (2.0 * PI / period as f64).cos();
        let gamma = 1.0 / (4.0 * PI * delta / period as f64).cos();
        let alpha = gamma - (gamma * gamma - 1.0).sqrt();
        if !(0.0 < alpha && alpha < 1.0) {
            return Err("delta must yield representably stable band-pass poles".into());
        }
        Ok(Self {
            alpha,
            gain: 0.5 * (1.0 - alpha),
            feedback: beta * (1.0 + alpha),
            band_pass_previous: 0.0,
            band_pass_older: 0.0,
            peak: 0.0,
            valley: 0.0,
            band_pass_history: allocate_history(2 * period)?,
            peak_history: allocate_history(peak_average_length)?,
            valley_history: allocate_history(peak_average_length)?,
        })
    }

    fn reset(&mut self) {
        // Fresh observations overwrite every window element before publication.
        self.band_pass_previous = 0.0;
        self.band_pass_older = 0.0;
        self.peak = 0.0;
        self.valley = 0.0;
    }

    fn update(&mut self, difference: f64, filtered_index: usize, extremum_index: usize) {
        let (previous, older) = (self.band_pass_previous, self.band_pass_older);
        let band_pass = self.gain * difference + self.feedback * previous - self.alpha * older;
        // Today's value confirms yesterday's strict extremum.
        if previous > band_pass && previous > older {
            self.peak = previous;
        }
        if previous < band_pass && previous < older {
            self.valley = previous;
        }
        self.band_pass_older = previous;
        self.band_pass_previous = band_pass;
        let newest = filtered_index % self.band_pass_history.len();
        self.band_pass_history[newest] = band_pass;
        self.peak_history[extremum_index] = self.peak;
        self.valley_history[extremum_index] = self.valley;
    }
}

/// Streams the market regime for each period in an inclusive bank.
pub struct SwamiMarketMode {
    params: SwamiMarketModeParams,
    meta: Metadata,
    bar_func: fn(&Bar) -> f64,
    quote_func: fn(&Quote) -> f64,
    trade_func: fn(&Trade) -> f64,
    periods: Vec<PeriodState>,
    price_previous: f64,
    price_older: f64,
    count: usize,
}

impl SwamiMarketMode {
    /// Create SWAMAM with the supplied parameters.
    pub fn new(params: &SwamiMarketModeParams) -> Result<Self, String> {
        let (minimum, maximum, length) = (
            params.min_period,
            params.max_period,
            params.peak_average_length,
        );
        if minimum < 3 || maximum < minimum {
            return Err("require max_period >= min_period >= 3".into());
        }
        if length == 0 {
            return Err("peak_average_length must be positive".into());
        }
        if maximum > (usize::MAX - 2) / 2 || length > usize::MAX - 2 {
            return Err("SWAMAM history is too large".into());
        }
        if !(0.0 < params.delta && params.delta < minimum as f64 / 8.0) {
            return Err("delta must satisfy 0 < delta < min_period/8".into());
        }
        if !params.fraction.is_finite() || params.fraction <= 0.0 {
            return Err("fraction must be finite and positive".into());
        }

        let mut periods = Vec::new();
        periods
            .try_reserve_exact(maximum - minimum + 1)
            .map_err(|error| error.to_string())?;
        for period in minimum..=maximum {
            periods.push(PeriodState::new(period, params.delta, length)?);
        }
        let text = mnemonic(params);
        let description = format!("Swami Market Mode (SWAMAM) {text}");
        let meta = build_metadata(
            Identifier::SwamiMarketMode,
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
            bar_func: bar_component_value(params.bar_component.unwrap_or(BarComponent::Median)),
            quote_func: quote_component_value(
                params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT),
            ),
            trade_func: trade_component_value(
                params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT),
            ),
            periods,
            price_previous: 0.0,
            price_older: 0.0,
            count: 0,
        })
    }

    /// Return the configuration.
    pub fn parameters(&self) -> SwamiMarketModeParams {
        self.params
    }

    /// Return the number of accepted samples preceding the first full column.
    pub fn warmup_bars(&self) -> usize {
        (2 * self.params.max_period).max(self.params.peak_average_length) + 1
    }

    /// Return the number of accepted samples since reset.
    pub fn samples_seen(&self) -> usize {
        self.count
    }

    /// Restore the input history and recursive seeds.
    pub fn reset(&mut self) {
        self.count = 0;
        self.price_previous = 0.0;
        self.price_older = 0.0;
        for period in &mut self.periods {
            period.reset();
        }
    }

    fn empty_result(&self, time: i64) -> SwamiMarketModeResult {
        SwamiMarketModeResult {
            heatmap: Heatmap::empty(
                time,
                self.params.min_period as f64,
                self.params.max_period as f64,
                1.0,
            ),
            mean: Vec::new(),
            upper: Vec::new(),
            lower: Vec::new(),
        }
    }

    /// Consume one sample and return the heatmap and its diagnostics.
    pub fn try_update(&mut self, sample: f64, time: i64) -> Result<SwamiMarketModeResult, String> {
        if sample.is_nan() {
            return Ok(self.empty_result(time));
        }
        if !sample.is_finite() {
            return Err("price must be finite or NaN".into());
        }

        let filtered_index = self.count.saturating_sub(2);
        let extremum_index = filtered_index % self.params.peak_average_length;
        if self.count >= 2 {
            let difference = sample - self.price_older;
            for period in &mut self.periods {
                period.update(difference, filtered_index, extremum_index);
            }
        }
        self.price_older = self.price_previous;
        self.price_previous = sample;
        self.count += 1;
        if !self.is_primed() {
            return Ok(self.empty_result(time));
        }

        let width = self.periods.len();
        let (mut values, mut means, mut uppers, mut lowers) = (
            Vec::with_capacity(width),
            Vec::with_capacity(width),
            Vec::with_capacity(width),
            Vec::with_capacity(width),
        );
        let (mut value_min, mut value_max) = (1.0_f64, 0.0_f64);
        for period in &self.periods {
            let mean = window_average(
                &period.band_pass_history,
                filtered_index % period.band_pass_history.len(),
            );
            let upper = self.params.fraction * window_average(&period.peak_history, extremum_index);
            let lower =
                self.params.fraction * window_average(&period.valley_history, extremum_index);
            let value = if mean > upper {
                1.0
            } else if mean < lower {
                0.0
            } else {
                0.5
            };
            values.push(value);
            means.push(mean);
            uppers.push(upper);
            lowers.push(lower);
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
        Ok(SwamiMarketModeResult {
            heatmap,
            mean: means,
            upper: uppers,
            lower: lowers,
        })
    }

    /// Consume one sample and panic if the input is invalid.
    pub fn update(&mut self, sample: f64, time: i64) -> SwamiMarketModeResult {
        self.try_update(sample, time).expect("SWAMAM update failed")
    }
}

impl Indicator for SwamiMarketMode {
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
    use crate::indicators::john_ehlers::swami_market_mode::testdata::{
        testdata::{test_high, test_low},
        *,
    };

    fn result_values(result: &SwamiMarketModeResult) -> [&[f64]; 4] {
        [
            &result.heatmap.values,
            &result.mean,
            &result.upper,
            &result.lower,
        ]
    }

    #[test]
    fn swami_market_mode_reference() {
        let cases = [
            (
                SwamiMarketModeParams {
                    min_period: 4,
                    max_period: 48,
                    delta: 0.25,
                    fraction: 0.25,
                    peak_average_length: 50,
                    ..Default::default()
                },
                expected_p04_p148_d0_25_f0_25_pa50_heatmap(),
                expected_p04_p148_d0_25_f0_25_pa50_min(),
                expected_p04_p148_d0_25_f0_25_pa50_max(),
                expected_p04_p148_d0_25_f0_25_pa50_mean(),
                expected_p04_p148_d0_25_f0_25_pa50_upper(),
                expected_p04_p148_d0_25_f0_25_pa50_lower(),
            ),
            (
                SwamiMarketModeParams {
                    min_period: 12,
                    max_period: 48,
                    delta: 0.5,
                    fraction: 0.1,
                    peak_average_length: 50,
                    ..Default::default()
                },
                expected_p012_p148_d0_5_f0_1_pa50_heatmap(),
                expected_p012_p148_d0_5_f0_1_pa50_min(),
                expected_p012_p148_d0_5_f0_1_pa50_max(),
                expected_p012_p148_d0_5_f0_1_pa50_mean(),
                expected_p012_p148_d0_5_f0_1_pa50_upper(),
                expected_p012_p148_d0_5_f0_1_pa50_lower(),
            ),
            (
                SwamiMarketModeParams {
                    min_period: 4,
                    max_period: 24,
                    delta: 0.25,
                    fraction: 0.25,
                    peak_average_length: 50,
                    ..Default::default()
                },
                expected_p04_p124_d0_25_f0_25_pa50_heatmap(),
                expected_p04_p124_d0_25_f0_25_pa50_min(),
                expected_p04_p124_d0_25_f0_25_pa50_max(),
                expected_p04_p124_d0_25_f0_25_pa50_mean(),
                expected_p04_p124_d0_25_f0_25_pa50_upper(),
                expected_p04_p124_d0_25_f0_25_pa50_lower(),
            ),
            (
                SwamiMarketModeParams {
                    min_period: 4,
                    max_period: 48,
                    delta: 0.1,
                    fraction: 0.25,
                    peak_average_length: 50,
                    ..Default::default()
                },
                expected_p04_p148_d0_1_f0_25_pa50_heatmap(),
                expected_p04_p148_d0_1_f0_25_pa50_min(),
                expected_p04_p148_d0_1_f0_25_pa50_max(),
                expected_p04_p148_d0_1_f0_25_pa50_mean(),
                expected_p04_p148_d0_1_f0_25_pa50_upper(),
                expected_p04_p148_d0_1_f0_25_pa50_lower(),
            ),
            (
                SwamiMarketModeParams {
                    min_period: 4,
                    max_period: 48,
                    delta: 0.25,
                    fraction: 0.1,
                    peak_average_length: 50,
                    ..Default::default()
                },
                expected_p04_p148_d0_25_f0_1_pa50_heatmap(),
                expected_p04_p148_d0_25_f0_1_pa50_min(),
                expected_p04_p148_d0_25_f0_1_pa50_max(),
                expected_p04_p148_d0_25_f0_1_pa50_mean(),
                expected_p04_p148_d0_25_f0_1_pa50_upper(),
                expected_p04_p148_d0_25_f0_1_pa50_lower(),
            ),
            (
                SwamiMarketModeParams {
                    min_period: 4,
                    max_period: 48,
                    delta: 0.25,
                    fraction: 0.5,
                    peak_average_length: 50,
                    ..Default::default()
                },
                expected_p04_p148_d0_25_f0_5_pa50_heatmap(),
                expected_p04_p148_d0_25_f0_5_pa50_min(),
                expected_p04_p148_d0_25_f0_5_pa50_max(),
                expected_p04_p148_d0_25_f0_5_pa50_mean(),
                expected_p04_p148_d0_25_f0_5_pa50_upper(),
                expected_p04_p148_d0_25_f0_5_pa50_lower(),
            ),
            (
                SwamiMarketModeParams {
                    min_period: 4,
                    max_period: 48,
                    delta: 0.25,
                    fraction: 0.25,
                    peak_average_length: 20,
                    ..Default::default()
                },
                expected_p04_p148_d0_25_f0_25_pa20_heatmap(),
                expected_p04_p148_d0_25_f0_25_pa20_min(),
                expected_p04_p148_d0_25_f0_25_pa20_max(),
                expected_p04_p148_d0_25_f0_25_pa20_mean(),
                expected_p04_p148_d0_25_f0_25_pa20_upper(),
                expected_p04_p148_d0_25_f0_25_pa20_lower(),
            ),
            (
                SwamiMarketModeParams {
                    min_period: 4,
                    max_period: 48,
                    delta: 0.25,
                    fraction: 0.25,
                    peak_average_length: 251,
                    ..Default::default()
                },
                expected_p04_p148_d0_25_f0_25_pa251_heatmap(),
                expected_p04_p148_d0_25_f0_25_pa251_min(),
                expected_p04_p148_d0_25_f0_25_pa251_max(),
                expected_p04_p148_d0_25_f0_25_pa251_mean(),
                expected_p04_p148_d0_25_f0_25_pa251_upper(),
                expected_p04_p148_d0_25_f0_25_pa251_lower(),
            ),
        ];
        let (highs, lows) = (test_high(), test_low());
        assert_eq!((highs.len(), lows.len()), (252, 252));
        for (params, heatmaps, minima, maxima, means, uppers, lowers) in cases {
            let mut indicator = SwamiMarketMode::new(&params).unwrap();
            let warmup = (2 * params.max_period).max(params.peak_average_length) + 1;
            let width = params.max_period - params.min_period + 1;
            assert_eq!(indicator.warmup_bars(), warmup);
            assert_eq!(
                [
                    heatmaps.len(),
                    minima.len(),
                    maxima.len(),
                    means.len(),
                    uppers.len(),
                    lowers.len()
                ],
                [252; 6]
            );
            for (i, (&high, &low)) in highs.iter().zip(&lows).enumerate() {
                let time = i as i64;
                let result = indicator.update((high + low) / 2.0, time);
                let column = &result.heatmap;
                assert_eq!(column.time, time);
                assert_eq!(column.parameter_first, params.min_period as f64);
                assert_eq!(column.parameter_last, params.max_period as f64);
                assert_eq!(column.parameter_resolution, 1.0);
                assert_eq!(indicator.is_primed(), i >= warmup);
                let expected = [&heatmaps[i], &means[i], &uppers[i], &lowers[i]];
                assert!(expected.iter().all(|row| row.len() == width));
                if i < warmup {
                    assert!(
                        [column.value_min, column.value_max, minima[i], maxima[i]]
                            .iter()
                            .all(|value| value.is_nan())
                    );
                    assert!(
                        expected
                            .iter()
                            .flat_map(|row| row.iter())
                            .all(|value| value.is_nan())
                    );
                    assert!(result_values(&result).iter().all(|row| row.is_empty()));
                    continue;
                }
                assert_eq!((column.value_min, column.value_max), (minima[i], maxima[i]));
                assert_eq!(column.values, heatmaps[i]);
                for (j, (actual, target)) in result_values(&result)
                    .into_iter()
                    .zip(expected)
                    .enumerate()
                    .skip(1)
                {
                    assert_eq!(actual.len(), width);
                    for (k, (value, reference)) in actual.iter().zip(target).enumerate() {
                        assert!(
                            (value - reference).abs() <= 1e-13,
                            "{params:?}, bar {i}, diagnostic {j}, bin {k}: got {value:.17}, want {reference:.17}"
                        );
                    }
                }
            }
            assert_eq!(indicator.samples_seen(), 252);
        }
    }

    #[test]
    fn swami_market_mode_skip_reset_and_ownership() {
        let params = SwamiMarketModeParams {
            min_period: 3,
            max_period: 3,
            peak_average_length: 1,
            ..Default::default()
        };
        let mut indicator = SwamiMarketMode::new(&params).unwrap();
        let time = 1234;
        let samples = test_high();
        assert!(indicator.update(f64::NAN, time).heatmap.is_empty());
        assert_eq!(indicator.samples_seen(), 0);
        for &price in &samples[..7] {
            assert!(indicator.update(price, time).heatmap.is_empty());
        }
        let first = indicator.update(samples[7], time);
        let saved = first.clone();
        let missing = indicator.update(f64::NAN, time + 1);
        assert_eq!(missing.heatmap.time, time + 1);
        assert!(missing.heatmap.value_min.is_nan() && missing.heatmap.value_max.is_nan());
        assert!(result_values(&missing).iter().all(|row| row.is_empty()));
        for invalid in [f64::INFINITY, f64::NEG_INFINITY] {
            assert!(indicator.try_update(invalid, time).is_err());
        }
        assert!(indicator.is_primed());
        assert_eq!(indicator.samples_seen(), 8);
        let mut next = indicator.update(samples[8], time);
        for row in [
            &mut next.heatmap.values,
            &mut next.mean,
            &mut next.upper,
            &mut next.lower,
        ] {
            row[0] = f64::NAN;
        }
        let following = indicator.update(samples[9], time);
        assert_eq!(result_values(&first), result_values(&saved));
        indicator.reset();
        assert!(!indicator.is_primed());
        assert_eq!(indicator.samples_seen(), 0);
        let replay: Vec<_> = samples[..10]
            .iter()
            .map(|price| indicator.update(*price, time))
            .collect();
        assert_eq!(result_values(&replay[7]), result_values(&saved));
        assert_eq!(result_values(&replay[9]), result_values(&following));
    }

    #[test]
    fn swami_market_mode_flat_prices_and_wide_bank() {
        let mut indicator = SwamiMarketMode::new(&SwamiMarketModeParams {
            min_period: 3,
            max_period: 259,
            peak_average_length: 1,
            ..Default::default()
        })
        .unwrap();
        for _ in 0..indicator.warmup_bars() {
            indicator.update(-10.0, 0);
        }
        let result = indicator.update(-10.0, 0);
        assert_eq!(
            (result.heatmap.value_min, result.heatmap.value_max),
            (0.5, 0.5)
        );
        assert_eq!(
            result_values(&result),
            [&[0.5; 257][..], &[0.0; 257], &[0.0; 257], &[0.0; 257]]
        );
    }

    #[test]
    fn swami_market_mode_routes_entity_components() {
        let params = SwamiMarketModeParams {
            min_period: 3,
            max_period: 5,
            peak_average_length: 5,
            bar_component: Some(BarComponent::High),
            quote_component: Some(QuoteComponent::Bid),
            trade_component: Some(TradeComponent::Volume),
            ..Default::default()
        };
        const TIME: i64 = 1234;
        let updates: [fn(&mut SwamiMarketMode, f64, usize) -> Output; 4] = [
            |s, price, _| s.update_scalar(&Scalar::new(TIME, price)),
            |s, price, i| {
                s.update_bar(&Bar::new(
                    TIME,
                    10.0,
                    price,
                    0.0,
                    10.0 + (i % 3) as f64,
                    0.0,
                ))
            },
            |s, price, i| {
                s.update_quote(&Quote::new(
                    TIME,
                    price,
                    200.0 + 10.0 * (i % 4) as f64,
                    1.0,
                    1.0,
                ))
            },
            |s, price, i| s.update_trade(&Trade::new(TIME, 100.0 + 20.0 * (i % 3) as f64, price)),
        ];
        let samples = test_high();
        for update in updates {
            let mut indicator = SwamiMarketMode::new(&params).unwrap();
            let mut control = SwamiMarketMode::new(&params).unwrap();
            for (i, &price) in samples.iter().enumerate() {
                let output = update(&mut indicator, price, i);
                assert_eq!(output.len(), 1);
                let column = output[0].downcast_ref::<Heatmap>().unwrap();
                assert_eq!(column.time, TIME);
                assert_eq!(column.values, control.update(price, TIME).heatmap.values);
            }
        }
    }

    #[test]
    fn swami_market_mode_metadata_and_factory() {
        let id = Identifier::SwamiMarketMode;
        assert_eq!(Identifier::from_str("swamiMarketMode"), Some(id));
        assert_eq!(id.as_str(), "swamiMarketMode");
        for (bar_component, quote_component, trade_component, suffix) in [
            (None, None, None, ", hl/2"),
            (Some(BarComponent::High), None, None, ", h"),
            (None, Some(QuoteComponent::Bid), None, ", hl/2, b"),
            (None, None, Some(TradeComponent::Volume), ", hl/2, v"),
            (
                Some(BarComponent::High),
                Some(QuoteComponent::Bid),
                None,
                ", h, b",
            ),
            (
                Some(BarComponent::High),
                None,
                Some(TradeComponent::Volume),
                ", h, v",
            ),
            (
                None,
                Some(QuoteComponent::Bid),
                Some(TradeComponent::Volume),
                ", hl/2, b, v",
            ),
        ] {
            let indicator = SwamiMarketMode::new(&SwamiMarketModeParams {
                bar_component,
                quote_component,
                trade_component,
                ..Default::default()
            })
            .unwrap();
            let metadata = indicator.metadata();
            let expected = format!("swamam(4, 48, 0.25, 0.25, 50{suffix})");
            assert_eq!(metadata.identifier, id);
            assert_eq!(metadata.mnemonic, expected);
            assert!(metadata.description.contains("SWAMAM"));
            assert_eq!(metadata.outputs.len(), 1);
            assert_eq!(metadata.outputs[0].mnemonic, expected);
            assert_eq!(metadata.outputs[0].shape, Shape::Heatmap);
            assert_eq!(
                metadata.outputs[0].kind,
                SwamiMarketModeOutput::Value as i32
            );
        }
        assert_eq!(
            create_indicator(id, "{}").unwrap().metadata().mnemonic,
            "swamam(4, 48, 0.25, 0.25, 50, hl/2)"
        );
        let configured = create_indicator(
            id,
            r#"{"maxPeriod":5,"delta":0.1,"fraction":0.5,"peakAverageLength":2}"#,
        )
        .unwrap();
        assert_eq!(
            configured.metadata().mnemonic,
            "swamam(4, 5, 0.1, 0.5, 2, hl/2)"
        );
        for params in [
            r#"{"minPeriod":2}"#,
            r#"{"maxPeriod":3}"#,
            r#"{"maxPeriod":5.5}"#,
            r#"{"delta":0}"#,
            r#"{"delta":0.5}"#,
            r#"{"delta":1e-20}"#,
            r#"{"fraction":0}"#,
            r#"{"fraction":-1}"#,
            r#"{"fraction":null}"#,
            r#"{"peakAverageLength":0}"#,
            r#"{"peakAverageLength":1.5}"#,
            r#"{"barComponent":255}"#,
            r#"{"unknown":0}"#,
        ] {
            assert!(
                create_indicator(id, params).is_err(),
                "factory accepted {params}"
            );
        }
    }
}
