//! Ehlers' NinjaTrader Swami Swing Wave heatmap.

use std::f64::consts::PI;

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

/// Configure the inclusive period bank, bandwidth, and input components.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct SwamiSwingWaveParams {
    pub min_period: usize,
    pub max_period: usize,
    pub delta: f64,
    pub bar_component: Option<BarComponent>,
    pub quote_component: Option<QuoteComponent>,
    pub trade_component: Option<TradeComponent>,
}

impl Default for SwamiSwingWaveParams {
    fn default() -> Self {
        Self {
            min_period: 8,
            max_period: 40,
            delta: 0.1,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Format the SWASW mnemonic and its input component suffix.
pub fn mnemonic(params: &SwamiSwingWaveParams) -> String {
    let suffix = component_triple_mnemonic(
        params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT),
        params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT),
        params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT),
    );
    format!(
        "swasw({}, {}, {}{suffix})",
        params.min_period, params.max_period, params.delta,
    )
}

/// Output kind for Ehlers' Swami Swing Wave.
#[repr(u8)]
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum SwamiSwingWaveOutput {
    /// The swing-position heatmap column.
    Value = 1,
}

struct PeriodState {
    alpha: f64,
    gain: f64,
    feedback: f64,
    band_pass_previous: f64,
    band_pass_older: f64,
    band_pass_history: Vec<f64>,
}

impl PeriodState {
    fn new(period: usize, delta: f64) -> Result<Self, String> {
        let beta = (2.0 * PI / period as f64).cos();
        let gamma = 1.0 / (4.0 * PI * delta / period as f64).cos();
        let alpha = gamma - (gamma * gamma - 1.0).sqrt();
        if !(0.0 < alpha && alpha < 1.0) {
            return Err("delta must yield representably stable band-pass poles".into());
        }
        let mut band_pass_history = Vec::new();
        band_pass_history
            .try_reserve_exact(period)
            .map_err(|error| error.to_string())?;
        band_pass_history.resize(period, 0.0);
        Ok(Self {
            alpha,
            gain: 0.5 * (1.0 - alpha),
            feedback: beta * (1.0 + alpha),
            band_pass_previous: 0.0,
            band_pass_older: 0.0,
            band_pass_history,
        })
    }

    fn reset(&mut self) {
        // Each window is overwritten by actual observations before it is read.
        self.band_pass_previous = 0.0;
        self.band_pass_older = 0.0;
    }

    fn update(&mut self, difference: f64, filtered_index: usize) {
        let (previous, older) = (self.band_pass_previous, self.band_pass_older);
        let band_pass = self.gain * difference + self.feedback * previous - self.alpha * older;
        self.band_pass_previous = band_pass;
        self.band_pass_older = previous;
        let index = filtered_index % self.band_pass_history.len();
        self.band_pass_history[index] = band_pass;
    }

    fn value(&self) -> f64 {
        let (mut lower, mut upper) = (self.band_pass_previous, self.band_pass_previous);
        for &band_pass in &self.band_pass_history {
            lower = lower.min(band_pass);
            upper = upper.max(band_pass);
        }
        let spread = upper - lower;
        if spread <= 1e-12 {
            // The NinjaTrader BPF uses the previous raw filter value here.
            return self.band_pass_older;
        }
        ((self.band_pass_previous - lower) / spread).clamp(0.0, 1.0)
    }
}

/// Stream swing positions across an inclusive bank of cycle periods.
pub struct SwamiSwingWave {
    params: SwamiSwingWaveParams,
    meta: Metadata,
    bar_func: fn(&Bar) -> f64,
    quote_func: fn(&Quote) -> f64,
    trade_func: fn(&Trade) -> f64,
    periods: Vec<PeriodState>,
    price_previous: f64,
    price_older: f64,
    count: usize,
}

impl SwamiSwingWave {
    /// Create SWASW with the supplied parameters.
    pub fn new(params: &SwamiSwingWaveParams) -> Result<Self, String> {
        let (minimum, maximum, delta) = (params.min_period, params.max_period, params.delta);
        if minimum < 3 || maximum < minimum {
            return Err("require max_period >= min_period >= 3".into());
        }
        if maximum > usize::MAX - 2 {
            return Err("SWASW history is too large".into());
        }
        if !(0.0 < delta && delta < minimum as f64 / 8.0) {
            return Err("delta must satisfy 0 < delta < min_period/8".into());
        }
        let mut periods = Vec::new();
        periods
            .try_reserve_exact(maximum - minimum + 1)
            .map_err(|error| error.to_string())?;
        for period in minimum..=maximum {
            periods.push(PeriodState::new(period, delta)?);
        }
        let text = mnemonic(params);
        let description = format!("Swami Swing Wave (SWASW) {text}");
        let meta = build_metadata(
            Identifier::SwamiSwingWave,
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
            periods,
            price_previous: 0.0,
            price_older: 0.0,
            count: 0,
        })
    }

    /// Return the configuration.
    pub fn parameters(&self) -> SwamiSwingWaveParams {
        self.params
    }

    /// Return the number of accepted samples before the first full column.
    pub fn warmup_bars(&self) -> usize {
        self.params.max_period + 1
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

    /// Consume one sample and return an independently owned heatmap column.
    pub fn try_update(&mut self, sample: f64, time: i64) -> Result<Heatmap, String> {
        if sample.is_infinite() {
            return Err("price must be finite or NaN".into());
        }
        let (minimum, maximum) = (self.params.min_period as f64, self.params.max_period as f64);
        if sample.is_nan() {
            return Ok(Heatmap::empty(time, minimum, maximum, 1.0));
        }

        if self.count >= 2 {
            let filtered_index = self.count - 2;
            let difference = sample - self.price_older;
            for period in &mut self.periods {
                period.update(difference, filtered_index);
            }
        }
        self.price_older = self.price_previous;
        self.price_previous = sample;
        self.count += 1;
        if !self.is_primed() {
            return Ok(Heatmap::empty(time, minimum, maximum, 1.0));
        }
        let mut values = Vec::with_capacity(self.periods.len());
        let mut value_min = f64::INFINITY;
        let mut value_max = f64::NEG_INFINITY;
        for period in &self.periods {
            let value = period.value();
            values.push(value);
            value_min = value_min.min(value);
            value_max = value_max.max(value);
        }
        Ok(Heatmap::new(
            time, minimum, maximum, 1.0, value_min, value_max, values,
        ))
    }

    /// Consume one sample and panic if the input is invalid.
    pub fn update(&mut self, sample: f64, time: i64) -> Heatmap {
        self.try_update(sample, time).expect("SWASW update failed")
    }
}

impl Indicator for SwamiSwingWave {
    fn is_primed(&self) -> bool {
        self.count > self.warmup_bars()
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
    use crate::indicators::john_ehlers::swami_swing_wave::testdata::{testdata::test_input, *};

    #[test]
    fn swami_swing_wave_reference_cases() {
        let cases = [
            (
                (8, 40, 0.1),
                expected_p08_p140_d0_1_heatmap(),
                expected_p08_p140_d0_1_min(),
                expected_p08_p140_d0_1_max(),
            ),
            (
                (16, 48, 0.1),
                expected_p016_p148_d0_1_heatmap(),
                expected_p016_p148_d0_1_min(),
                expected_p016_p148_d0_1_max(),
            ),
            (
                (3, 12, 0.1),
                expected_p03_p112_d0_1_heatmap(),
                expected_p03_p112_d0_1_min(),
                expected_p03_p112_d0_1_max(),
            ),
            (
                (8, 24, 0.1),
                expected_p08_p124_d0_1_heatmap(),
                expected_p08_p124_d0_1_min(),
                expected_p08_p124_d0_1_max(),
            ),
            (
                (8, 40, 0.25),
                expected_p08_p140_d0_25_heatmap(),
                expected_p08_p140_d0_25_min(),
                expected_p08_p140_d0_25_max(),
            ),
            (
                (8, 40, 0.5),
                expected_p08_p140_d0_5_heatmap(),
                expected_p08_p140_d0_5_min(),
                expected_p08_p140_d0_5_max(),
            ),
            (
                (40, 40, 0.1),
                expected_p040_p140_d0_1_heatmap(),
                expected_p040_p140_d0_1_min(),
                expected_p040_p140_d0_1_max(),
            ),
            (
                (8, 250, 0.1),
                expected_p08_p1250_d0_1_heatmap(),
                expected_p08_p1250_d0_1_min(),
                expected_p08_p1250_d0_1_max(),
            ),
        ];
        let samples = test_input();
        for ((min_period, max_period, delta), heatmaps, minima, maxima) in cases {
            let params = SwamiSwingWaveParams {
                min_period,
                max_period,
                delta,
                ..Default::default()
            };
            let mut indicator = SwamiSwingWave::new(&params).unwrap();
            let warmup = max_period + 1;
            let width = max_period - min_period + 1;
            assert_eq!(indicator.warmup_bars(), warmup);
            assert_eq!(
                [samples.len(), heatmaps.len(), minima.len(), maxima.len()],
                [252; 4]
            );
            for (i, &price) in samples.iter().enumerate() {
                let time = i as i64;
                let column = indicator.update(price, time);
                assert_eq!(column.time, time);
                assert_eq!(column.parameter_first, min_period as f64);
                assert_eq!(column.parameter_last, max_period as f64);
                assert_eq!(column.parameter_resolution, 1.0);
                assert_eq!(indicator.is_primed(), i >= warmup);
                assert_eq!(heatmaps[i].len(), width);
                if i < warmup {
                    assert!(column.is_empty());
                    assert!(
                        [column.value_min, column.value_max, minima[i], maxima[i]]
                            .into_iter()
                            .all(f64::is_nan)
                    );
                    assert!(heatmaps[i].iter().all(|value| value.is_nan()));
                    continue;
                }
                assert_eq!(column.values.len(), width);
                assert!(
                    (column.value_min - minima[i]).abs() <= 1e-13,
                    "{params:?}, bar {i}, minimum"
                );
                assert!(
                    (column.value_max - maxima[i]).abs() <= 1e-13,
                    "{params:?}, bar {i}, maximum"
                );
                let mut lower = f64::INFINITY;
                let mut upper = f64::NEG_INFINITY;
                for (j, (&value, &expected)) in column.values.iter().zip(&heatmaps[i]).enumerate() {
                    assert!(
                        (value - expected).abs() <= 1e-13,
                        "{params:?}, bar {i}, bin {j}: got {value:.17}, want {expected:.17}"
                    );
                    lower = lower.min(value);
                    upper = upper.max(value);
                }
                assert_eq!(column.value_min, lower);
                assert_eq!(column.value_max, upper);
            }
            assert_eq!(indicator.samples_seen(), 252);
        }
    }

    #[test]
    fn swami_swing_wave_skip_reset_and_ownership() {
        let params = SwamiSwingWaveParams {
            min_period: 3,
            max_period: 5,
            ..Default::default()
        };
        let mut indicator = SwamiSwingWave::new(&params).unwrap();
        let time = 1234;
        let samples = test_input();
        assert!(indicator.update(f64::NAN, time).is_empty());
        assert!(indicator.update(samples[0], time).is_empty());
        assert!(indicator.update(f64::NAN, time).is_empty());
        for &price in &samples[1..6] {
            assert!(indicator.update(price, time).is_empty());
        }
        let first = indicator.update(samples[6], time);
        let saved = first.values.clone();
        let missing = indicator.update(f64::NAN, time + 1);
        assert_eq!(missing.time, time + 1);
        assert!(missing.is_empty());
        assert!(missing.value_min.is_nan() && missing.value_max.is_nan());
        for invalid in [f64::INFINITY, f64::NEG_INFINITY] {
            assert!(indicator.try_update(invalid, time).is_err());
        }
        assert!(indicator.is_primed());
        assert_eq!(indicator.samples_seen(), 7);
        indicator.update(samples[7], time).values[0] = f64::NAN;
        let following = indicator.update(samples[8], time);
        assert_eq!(first.values, saved);
        indicator.reset();
        assert!(!indicator.is_primed());
        assert_eq!(indicator.samples_seen(), 0);
        for &price in &samples[..6] {
            assert!(indicator.update(price, time).is_empty());
        }
        assert_eq!(indicator.update(samples[6], time).values, saved);
        indicator.update(samples[7], time);
        assert_eq!(indicator.update(samples[8], time).values, following.values);
    }

    #[test]
    fn swami_swing_wave_flat_input_and_raw_fallback() {
        let params = SwamiSwingWaveParams {
            min_period: 8,
            max_period: 8,
            delta: 0.5,
            ..Default::default()
        };
        let mut indicator = SwamiSwingWave::new(&params).unwrap();
        for _ in 0..9 {
            indicator.update(-10.0, 0);
        }
        assert_eq!(indicator.update(-10.0, 0).values, [0.0]);
        indicator.reset();
        for i in 0..499 {
            indicator.update(20.0 * i as f64, 0);
        }
        let column = indicator.update(20.0 * 499.0, 0);
        assert_eq!(column.values.len(), 1);
        assert!((column.values[0] - 20.0 * std::f64::consts::SQRT_2).abs() <= 1e-10);
        assert_eq!(column.value_min, column.values[0]);
        assert_eq!(column.value_max, column.values[0]);
    }

    #[test]
    fn swami_swing_wave_routes_entity_components() {
        let custom = SwamiSwingWaveParams {
            min_period: 3,
            max_period: 5,
            bar_component: Some(BarComponent::High),
            quote_component: Some(QuoteComponent::Bid),
            trade_component: Some(TradeComponent::Volume),
            ..Default::default()
        };
        const TIME: i64 = 1234;
        type Update = fn(&mut SwamiSwingWave, f64) -> Output;
        let routes: [(SwamiSwingWaveParams, Update); 5] = [
            (custom, |s, price| {
                s.update_scalar(&Scalar::new(TIME, price))
            }),
            (custom, |s, price| {
                s.update_bar(&Bar::new(TIME, 10.0, price, 0.0, 10.0, 0.0))
            }),
            (custom, |s, price| {
                s.update_quote(&Quote::new(TIME, price, 200.0, 1.0, 1.0))
            }),
            (custom, |s, price| {
                s.update_trade(&Trade::new(TIME, 100.0, price))
            }),
            (SwamiSwingWaveParams::default(), |s, price| {
                s.update_bar(&Bar::new(TIME, 10.0, 120.0, 0.0, price, 0.0))
            }),
        ];
        let samples = test_input();
        for (params, update) in routes {
            let mut indicator = SwamiSwingWave::new(&params).unwrap();
            let mut control = SwamiSwingWave::new(&params).unwrap();
            for &price in &samples[..50] {
                let output = update(&mut indicator, price);
                assert_eq!(output.len(), 1);
                let column = output[0].downcast_ref::<Heatmap>().unwrap();
                assert_eq!(column.time, TIME);
                assert_eq!(column.values, control.update(price, TIME).values);
            }
        }
    }

    #[test]
    fn swami_swing_wave_metadata_and_factory() {
        let id = Identifier::SwamiSwingWave;
        assert_eq!(Identifier::from_str("swamiSwingWave"), Some(id));
        assert_eq!(id.as_str(), "swamiSwingWave");
        for (bar_component, quote_component, trade_component, suffix) in [
            (None, None, None, ""),
            (
                Some(BarComponent::Close),
                Some(QuoteComponent::Mid),
                Some(TradeComponent::Price),
                "",
            ),
            (Some(BarComponent::High), None, None, ", h"),
            (None, Some(QuoteComponent::Bid), None, ", b"),
            (None, None, Some(TradeComponent::Volume), ", v"),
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
                ", b, v",
            ),
        ] {
            let indicator = SwamiSwingWave::new(&SwamiSwingWaveParams {
                bar_component,
                quote_component,
                trade_component,
                ..Default::default()
            })
            .unwrap();
            let metadata = indicator.metadata();
            let expected = format!("swasw(8, 40, 0.1{suffix})");
            assert_eq!(metadata.identifier, id);
            assert_eq!(metadata.mnemonic, expected);
            assert!(metadata.description.contains("SWASW"));
            assert_eq!(metadata.outputs.len(), 1);
            assert_eq!(metadata.outputs[0].mnemonic, expected);
            assert_eq!(metadata.outputs[0].shape, Shape::Heatmap);
            assert_eq!(metadata.outputs[0].kind, SwamiSwingWaveOutput::Value as i32);
        }
        assert_eq!(
            create_indicator(id, "{}").unwrap().metadata().mnemonic,
            "swasw(8, 40, 0.1)"
        );
        let configured =
            create_indicator(id, r#"{"maxPeriod":12,"delta":0.25,"barComponent":1}"#).unwrap();
        assert_eq!(configured.metadata().mnemonic, "swasw(8, 12, 0.25, h)");
        for invalid in [
            r#"{"minPeriod":2}"#,
            r#"{"minPeriod":true}"#,
            r#"{"maxPeriod":7}"#,
            r#"{"maxPeriod":9.5}"#,
            r#"{"maxPeriod":null}"#,
            r#"{"delta":0}"#,
            r#"{"delta":1}"#,
            r#"{"delta":1e-20}"#,
            r#"{"delta":null}"#,
            r#"{"barComponent":255}"#,
            r#"{"unknown":0}"#,
        ] {
            assert!(create_indicator(id, invalid).is_err(), "{invalid}");
        }
    }
}
