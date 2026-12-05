use crate::entities::bar::Bar;
use crate::entities::bar_component::{
    component_value as bar_component_value, BarComponent, DEFAULT_BAR_COMPONENT,
};
use crate::entities::quote::Quote;
use crate::entities::quote_component::{
    component_value as quote_component_value, QuoteComponent, DEFAULT_QUOTE_COMPONENT,
};
use crate::entities::scalar::Scalar;
use crate::entities::trade::Trade;
use crate::entities::trade_component::{
    component_value as trade_component_value, TradeComponent, DEFAULT_TRADE_COMPONENT,
};
use crate::indicators::core::build_metadata::{build_metadata, OutputText};
use crate::indicators::core::component_triple_mnemonic::component_triple_mnemonic;
use crate::indicators::core::identifier::Identifier;
use crate::indicators::core::indicator::{Indicator, Output};
use crate::indicators::core::line_indicator::LineIndicator;
use crate::indicators::core::metadata::Metadata;

const SEARCH_LENGTH: usize = 39;
const WARMUP_BARS: usize = SEARCH_LENGTH - 1;
const MINIMUM_OUTPUT_LENGTH: usize = 3;
const INITIAL_DISCREPANCY: f64 = 0.2;
const DEFAULT_THRESHOLD: f64 = 0.002;
const PRICE_HISTORY_LIMIT: usize = 4;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum MedianAverageAdaptiveFilterOutput {
    Value = 1,
}

pub type OutputKind = MedianAverageAdaptiveFilterOutput;

impl MedianAverageAdaptiveFilterOutput {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Value => "value",
        }
    }
}

impl std::fmt::Display for MedianAverageAdaptiveFilterOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct MedianAverageAdaptiveFilterParams {
    pub threshold: f64,
    pub bar_component: Option<BarComponent>,
    pub quote_component: Option<QuoteComponent>,
    pub trade_component: Option<TradeComponent>,
}

pub type Params = MedianAverageAdaptiveFilterParams;

impl Default for MedianAverageAdaptiveFilterParams {
    fn default() -> Self {
        Self {
            threshold: DEFAULT_THRESHOLD,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

pub fn default_params() -> MedianAverageAdaptiveFilterParams {
    MedianAverageAdaptiveFilterParams::default()
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct MedianAverageAdaptiveFilterState {
    pub samples_seen: usize,
    pub previous_prices: [f64; PRICE_HISTORY_LIMIT],
    pub price_count: usize,
    pub smoothed_window: [f64; SEARCH_LENGTH],
    pub smoothed_count: usize,
    pub candidate_ema: f64,
    pub filtered: f64,
    pub selected_length: Option<usize>,
    pub evaluated_length: Option<usize>,
    pub trial_count: usize,
    pub discrepancy: Option<f64>,
    pub alpha: Option<f64>,
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ResolvedMedianAverageAdaptiveFilterParams {
    pub threshold: f64,
}

fn format_number(number: f64) -> String {
    let normalized = if number == 0.0 { 0.0 } else { number };
    format!("{normalized}")
}

fn sort_slice(values: &mut [f64]) {
    for outer in 1..values.len() {
        let current = values[outer];
        let mut inner = outer;
        while inner > 0 && values[inner - 1] > current {
            values[inner] = values[inner - 1];
            inner -= 1;
        }
        values[inner] = current;
    }
}

fn median_of_prefix(window: &[f64; SEARCH_LENGTH], length: usize) -> f64 {
    let mut scratch = [0.0; SEARCH_LENGTH];
    scratch[..length].copy_from_slice(&window[..length]);
    sort_slice(&mut scratch[..length]);
    scratch[length / 2]
}

pub fn mnemonic(params: &MedianAverageAdaptiveFilterParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    let threshold_text = format_number(params.threshold);
    format!("maaf({threshold_text}{suffix})")
}

pub struct MedianAverageAdaptiveFilter {
    line: LineIndicator,
    metadata: Metadata,
    parameters: ResolvedMedianAverageAdaptiveFilterParams,
    prices: [f64; PRICE_HISTORY_LIMIT],
    price_count: usize,
    smoothed: [f64; SEARCH_LENGTH],
    smoothed_count: usize,
    candidate_ema: f64,
    filtered: f64,
    samples_seen: usize,
    primed: bool,
    current_value: f64,
    selected_length: Option<usize>,
    evaluated_length: Option<usize>,
    trial_count: usize,
    discrepancy: Option<f64>,
    alpha: Option<f64>,
}

impl MedianAverageAdaptiveFilter {
    pub fn new(params: &MedianAverageAdaptiveFilterParams) -> Result<Self, String> {
        if !params.threshold.is_finite() || params.threshold < 0.0 {
            return Err(
                "invalid median-average adaptive filter parameters: threshold must be a finite nonnegative real number"
                    .to_string(),
            );
        }

        let normalized_threshold = if params.threshold == 0.0 {
            0.0
        } else {
            params.threshold
        };

        let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);

        let bar_func = bar_component_value(bar_comp);
        let quote_func = quote_component_value(quote_comp);
        let trade_func = trade_component_value(trade_comp);

        let mnemonic_text = mnemonic(params);
        let description_text = format!("Median-average adaptive filter {mnemonic_text}");
        let metadata = build_metadata(
            Identifier::MedianAverageAdaptiveFilter,
            &mnemonic_text,
            &description_text,
            &[OutputText {
                mnemonic: mnemonic_text.clone(),
                description: description_text.clone(),
            }],
        );
        let line = LineIndicator::new(
            mnemonic_text,
            description_text,
            bar_func,
            quote_func,
            trade_func,
        );

        Ok(Self {
            line,
            metadata,
            parameters: ResolvedMedianAverageAdaptiveFilterParams {
                threshold: normalized_threshold,
            },
            prices: [0.0; PRICE_HISTORY_LIMIT],
            price_count: 0,
            smoothed: [0.0; SEARCH_LENGTH],
            smoothed_count: 0,
            candidate_ema: 0.0,
            filtered: 0.0,
            samples_seen: 0,
            primed: false,
            current_value: f64::NAN,
            selected_length: None,
            evaluated_length: None,
            trial_count: 0,
            discrepancy: None,
            alpha: None,
        })
    }

    pub fn new_default() -> Result<Self, String> {
        Self::new(&default_params())
    }

    pub fn default_instance() -> Result<Self, String> {
        Self::new_default()
    }

    pub fn reset(&mut self) {
        self.prices = [0.0; PRICE_HISTORY_LIMIT];
        self.price_count = 0;
        self.smoothed = [0.0; SEARCH_LENGTH];
        self.smoothed_count = 0;
        self.candidate_ema = 0.0;
        self.filtered = 0.0;
        self.samples_seen = 0;
        self.primed = false;
        self.current_value = f64::NAN;
        self.selected_length = None;
        self.evaluated_length = None;
        self.trial_count = 0;
        self.discrepancy = None;
        self.alpha = None;
    }

    pub fn parameters(&self) -> ResolvedMedianAverageAdaptiveFilterParams {
        self.parameters
    }

    pub fn threshold(&self) -> f64 {
        self.parameters.threshold
    }

    pub fn search_length(&self) -> usize {
        SEARCH_LENGTH
    }

    pub fn warmup_bars(&self) -> usize {
        WARMUP_BARS
    }

    pub fn samples_seen(&self) -> usize {
        self.samples_seen
    }

    pub fn value(&self) -> f64 {
        self.current_value
    }

    pub fn selected_length(&self) -> Option<usize> {
        self.selected_length
    }

    pub fn evaluated_length(&self) -> Option<usize> {
        self.evaluated_length
    }

    pub fn trial_count(&self) -> usize {
        self.trial_count
    }

    pub fn discrepancy(&self) -> Option<f64> {
        self.discrepancy
    }

    pub fn alpha(&self) -> Option<f64> {
        self.alpha
    }

    pub fn state(&self) -> MedianAverageAdaptiveFilterState {
        MedianAverageAdaptiveFilterState {
            samples_seen: self.samples_seen,
            previous_prices: self.prices,
            price_count: self.price_count,
            smoothed_window: self.smoothed,
            smoothed_count: self.smoothed_count,
            candidate_ema: self.candidate_ema,
            filtered: self.filtered,
            selected_length: self.selected_length,
            evaluated_length: self.evaluated_length,
            trial_count: self.trial_count,
            discrepancy: self.discrepancy,
            alpha: self.alpha,
        }
    }

    pub fn mnemonic_str(&self) -> &str {
        &self.line.mnemonic
    }

    pub fn try_update(&mut self, sample: f64) -> Result<f64, String> {
        if sample.is_infinite() {
            return Err("sample must be finite or NaN".to_string());
        }
        if sample.is_nan() {
            return Ok(f64::NAN);
        }

        let bar_number = self.samples_seen + 1;
        let mut next_prices = [0.0; PRICE_HISTORY_LIMIT];
        next_prices[0] = sample;
        let copied_prices = self.price_count.min(PRICE_HISTORY_LIMIT - 1);
        next_prices[1..=copied_prices].copy_from_slice(&self.prices[..copied_prices]);
        let next_price_count = copied_prices + 1;

        let smooth = if bar_number >= PRICE_HISTORY_LIMIT {
            (next_prices[0] + 2.0 * next_prices[1] + 2.0 * next_prices[2] + next_prices[3]) / 6.0
        } else {
            0.0
        };
        if !smooth.is_finite() {
            return Err("non-finite smoother arithmetic; state was not changed".to_string());
        }

        let mut next_smoothed = [0.0; SEARCH_LENGTH];
        next_smoothed[0] = smooth;
        let copied_smoothed = self.smoothed_count.min(SEARCH_LENGTH - 1);
        next_smoothed[1..=copied_smoothed].copy_from_slice(&self.smoothed[..copied_smoothed]);
        let next_smoothed_count = copied_smoothed + 1;

        if bar_number < SEARCH_LENGTH {
            self.prices = next_prices;
            self.price_count = next_price_count;
            self.smoothed = next_smoothed;
            self.smoothed_count = next_smoothed_count;
            self.samples_seen = bar_number;
            self.primed = false;
            self.current_value = f64::NAN;
            return Ok(f64::NAN);
        }

        let mut length: isize = SEARCH_LENGTH as isize;
        let mut discrepancy = INITIAL_DISCREPANCY;
        let previous_candidate = self.candidate_ema;
        let mut candidate = previous_candidate;
        let mut evaluated_length: Option<usize> = None;
        let mut trials: usize = 0;

        while discrepancy > self.parameters.threshold {
            let active_length = length as usize;
            let trial_alpha = 2.0 / (active_length as f64 + 1.0);
            let median_value = median_of_prefix(&next_smoothed, active_length);
            candidate = trial_alpha * smooth + (1.0 - trial_alpha) * previous_candidate;
            if !candidate.is_finite() {
                return Err("non-finite trial EMA; state was not changed".to_string());
            }

            if median_value != 0.0 {
                discrepancy = (median_value - candidate).abs() / median_value;
                if !discrepancy.is_finite() {
                    return Err("non-finite discrepancy; state was not changed".to_string());
                }
            }

            evaluated_length = Some(active_length);
            trials += 1;
            length -= 2;
            if length <= 0 {
                break;
            }
        }

        let selected_length = if length < MINIMUM_OUTPUT_LENGTH as isize {
            MINIMUM_OUTPUT_LENGTH
        } else {
            length as usize
        };
        let output_alpha = 2.0 / (selected_length as f64 + 1.0);
        let filtered = output_alpha * smooth + (1.0 - output_alpha) * self.filtered;
        if !filtered.is_finite() {
            return Err("non-finite output EMA; state was not changed".to_string());
        }

        self.prices = next_prices;
        self.price_count = next_price_count;
        self.smoothed = next_smoothed;
        self.smoothed_count = next_smoothed_count;
        self.candidate_ema = candidate;
        self.filtered = filtered;
        self.samples_seen = bar_number;
        self.primed = true;
        self.current_value = filtered;
        self.selected_length = Some(selected_length);
        self.evaluated_length = evaluated_length;
        self.trial_count = trials;
        self.discrepancy = Some(discrepancy);
        self.alpha = Some(output_alpha);

        Ok(filtered)
    }

    pub fn update(&mut self, sample: f64) -> f64 {
        self.try_update(sample)
            .unwrap_or_else(|reason| panic!("MedianAverageAdaptiveFilter::update failed: {reason}"))
    }
}

impl Indicator for MedianAverageAdaptiveFilter {
    fn is_primed(&self) -> bool {
        self.primed
    }

    fn metadata(&self) -> Metadata {
        self.metadata.clone()
    }

    fn update_scalar(&mut self, sample: &Scalar) -> Output {
        let computed = self.update(sample.value);
        vec![Box::new(Scalar::new(sample.time, computed))]
    }

    fn update_bar(&mut self, sample: &Bar) -> Output {
        let price = (self.line.bar_func)(sample);
        let computed = self.update(price);
        vec![Box::new(Scalar::new(sample.time, computed))]
    }

    fn update_quote(&mut self, sample: &Quote) -> Output {
        let price = (self.line.quote_func)(sample);
        let computed = self.update(price);
        vec![Box::new(Scalar::new(sample.time, computed))]
    }

    fn update_trade(&mut self, sample: &Trade) -> Output {
        let price = (self.line.trade_func)(sample);
        let computed = self.update(price);
        vec![Box::new(Scalar::new(sample.time, computed))]
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::indicators::core::adaptivity::Adaptivity;
    use crate::indicators::core::descriptor::descriptor_of;
    use crate::indicators::core::input_requirement::InputRequirement;
    use crate::indicators::core::outputs::shape::Shape;
    use crate::indicators::core::pane::Pane;
    use crate::indicators::core::role::Role;
    use crate::indicators::core::volume_usage::VolumeUsage;
    use crate::indicators::john_ehlers::median_average_adaptive_filter::testdata::testdata as fixtures;

    const FIXTURE_TOLERANCE: f64 = 5e-12;
    const EXACT_TOLERANCE: f64 = 1e-13;

    fn article_reference(prices: &[f64], threshold: f64) -> Vec<f64> {
        let mut smooth_series = vec![0.0; prices.len()];
        let mut candidate_series = vec![0.0; prices.len()];
        let mut filtered_series = vec![0.0; prices.len()];
        let mut outputs = vec![f64::NAN; prices.len()];

        for step in 0..prices.len() {
            if step >= 3 {
                smooth_series[step] = (prices[step]
                    + 2.0 * prices[step - 1]
                    + 2.0 * prices[step - 2]
                    + prices[step - 3])
                    / 6.0;
            }
            if step < WARMUP_BARS {
                continue;
            }

            let mut length: isize = SEARCH_LENGTH as isize;
            let mut discrepancy = INITIAL_DISCREPANCY;
            let previous_candidate = candidate_series[step - 1];
            let mut candidate = previous_candidate;

            while discrepancy > threshold {
                let active_length = length as usize;
                let trial_alpha = 2.0 / (active_length as f64 + 1.0);
                let mut slice: Vec<f64> =
                    smooth_series[step + 1 - active_length..=step].to_vec();
                sort_slice(&mut slice);
                let median_value = slice[active_length / 2];
                candidate =
                    trial_alpha * smooth_series[step] + (1.0 - trial_alpha) * previous_candidate;
                if median_value != 0.0 {
                    discrepancy = (median_value - candidate).abs() / median_value;
                }
                length -= 2;
                if length <= 0 {
                    break;
                }
            }

            candidate_series[step] = candidate;
            let selected_length = if length < MINIMUM_OUTPUT_LENGTH as isize {
                MINIMUM_OUTPUT_LENGTH
            } else {
                length as usize
            };
            let output_alpha = 2.0 / (selected_length as f64 + 1.0);
            filtered_series[step] = output_alpha * smooth_series[step]
                + (1.0 - output_alpha) * filtered_series[step - 1];
            outputs[step] = filtered_series[step];
        }

        outputs
    }

    fn assert_close_or_nan(actual: f64, expected: f64, tolerance: f64, context: &str) {
        if expected.is_nan() {
            assert!(actual.is_nan(), "{context}: expected NaN, got {actual}");
        } else {
            assert!(
                actual.is_finite() && (actual - expected).abs() <= tolerance,
                "{context}: expected {expected:.17}, got {actual:.17} (diff {:.3e})",
                (actual - expected).abs()
            );
        }
    }

    #[test]
    fn test_all_14_reference_fixtures() {
        let close = fixtures::test_input();
        assert_eq!(close.len(), 252);

        let cases: [(&str, f64, Vec<f64>); 14] = [
            ("T0", 0.0, fixtures::expected_t0()),
            ("T0_0001", 0.0001, fixtures::expected_t0_0001()),
            ("T0_0005", 0.0005, fixtures::expected_t0_0005()),
            ("T0_001", 0.001, fixtures::expected_t0_001()),
            ("T0_002", 0.002, fixtures::expected_t0_002()),
            ("T0_003", 0.003, fixtures::expected_t0_003()),
            ("T0_005", 0.005, fixtures::expected_t0_005()),
            ("T0_01", 0.01, fixtures::expected_t0_01()),
            ("T0_02", 0.02, fixtures::expected_t0_02()),
            ("T0_05", 0.05, fixtures::expected_t0_05()),
            ("T0_1", 0.1, fixtures::expected_t0_1()),
            ("T0_199", 0.199, fixtures::expected_t0_199()),
            ("T0_2", 0.2, fixtures::expected_t0_2()),
            ("T0_25", 0.25, fixtures::expected_t0_25()),
        ];

        for (label, threshold, expected) in cases {
            assert_eq!(expected.len(), 252, "{label} length");
            let mut indicator = MedianAverageAdaptiveFilter::new(
                &MedianAverageAdaptiveFilterParams {
                    threshold,
                    ..default_params()
                },
            )
            .unwrap();
            assert_eq!(indicator.warmup_bars(), 38);
            assert_eq!(indicator.search_length(), 39);
            assert!(!indicator.is_primed());
            assert!(indicator.value().is_nan());

            let exact_expected = article_reference(&close, threshold);
            for (bar_index, &price) in close.iter().enumerate() {
                let actual = indicator.update(price);
                assert_eq!(indicator.samples_seen(), bar_index + 1);
                if bar_index < WARMUP_BARS {
                    assert!(!indicator.is_primed(), "{label}[{bar_index}] warmup");
                    assert!(actual.is_nan(), "{label}[{bar_index}] warmup NaN");
                    assert_eq!(indicator.state().candidate_ema, 0.0);
                    assert_eq!(indicator.state().filtered, 0.0);
                    assert_eq!(indicator.selected_length(), None);
                } else {
                    assert!(indicator.is_primed(), "{label}[{bar_index}] primed");
                    let selected = indicator.selected_length().unwrap();
                    assert!(
                        (MINIMUM_OUTPUT_LENGTH..=SEARCH_LENGTH).contains(&selected)
                            && selected % 2 == 1,
                        "{label}[{bar_index}] selected_length={selected}"
                    );
                }
                assert_close_or_nan(
                    actual,
                    expected[bar_index],
                    FIXTURE_TOLERANCE,
                    &format!("{label}[{bar_index}]"),
                );
                assert_close_or_nan(
                    actual,
                    exact_expected[bar_index],
                    EXACT_TOLERANCE,
                    &format!("{label} exact[{bar_index}]"),
                );
                assert_close_or_nan(
                    indicator.value(),
                    expected[bar_index],
                    FIXTURE_TOLERANCE,
                    &format!("{label} value()[{bar_index}]"),
                );
            }
        }
    }

    #[test]
    fn test_mnemonic_metadata_and_descriptor() {
        assert_eq!(format_number(-0.0), "0");
        assert_eq!(mnemonic(&default_params()), "maaf(0.002)");
        assert_eq!(
            mnemonic(&MedianAverageAdaptiveFilterParams {
                threshold: 0.0,
                ..default_params()
            }),
            "maaf(0)"
        );
        assert_eq!(
            mnemonic(&MedianAverageAdaptiveFilterParams {
                threshold: 0.0001,
                ..default_params()
            }),
            "maaf(0.0001)"
        );
        assert_eq!(
            mnemonic(&MedianAverageAdaptiveFilterParams {
                threshold: 0.005,
                bar_component: Some(BarComponent::Open),
                ..default_params()
            }),
            "maaf(0.005, o)"
        );
        assert_eq!(
            mnemonic(&MedianAverageAdaptiveFilterParams {
                threshold: 0.005,
                quote_component: Some(QuoteComponent::Bid),
                ..default_params()
            }),
            "maaf(0.005, b)"
        );
        assert_eq!(
            mnemonic(&MedianAverageAdaptiveFilterParams {
                threshold: 0.005,
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "maaf(0.005, v)"
        );
        assert_eq!(
            mnemonic(&MedianAverageAdaptiveFilterParams {
                threshold: 0.005,
                bar_component: Some(BarComponent::Median),
                quote_component: Some(QuoteComponent::Bid),
                ..default_params()
            }),
            "maaf(0.005, hl/2, b)"
        );
        assert_eq!(
            mnemonic(&MedianAverageAdaptiveFilterParams {
                threshold: 0.005,
                bar_component: Some(BarComponent::Typical),
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "maaf(0.005, hlc/3, v)"
        );
        assert_eq!(
            mnemonic(&MedianAverageAdaptiveFilterParams {
                threshold: 0.005,
                quote_component: Some(QuoteComponent::Ask),
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "maaf(0.005, a, v)"
        );
        assert_eq!(
            mnemonic(&MedianAverageAdaptiveFilterParams {
                threshold: 0.005,
                bar_component: Some(BarComponent::Average),
                quote_component: Some(QuoteComponent::WeightedMid),
                trade_component: Some(TradeComponent::Volume),
            }),
            "maaf(0.005, ohlc/4, (bas+abs)/(bs+as), v)"
        );

        let indicator = MedianAverageAdaptiveFilter::default_instance().unwrap();
        let meta = indicator.metadata();
        assert_eq!(meta.identifier, Identifier::MedianAverageAdaptiveFilter);
        assert_eq!(meta.mnemonic, "maaf(0.002)");
        assert_eq!(meta.description, "Median-average adaptive filter maaf(0.002)");
        assert_eq!(meta.outputs.len(), 1);
        assert_eq!(
            meta.outputs[0].kind,
            MedianAverageAdaptiveFilterOutput::Value as i32
        );
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);
        assert_eq!(meta.outputs[0].mnemonic, "maaf(0.002)");
        assert_eq!(
            meta.outputs[0].description,
            "Median-average adaptive filter maaf(0.002)"
        );
        assert_eq!(MedianAverageAdaptiveFilterOutput::Value.to_string(), "value");

        let descriptor = descriptor_of(Identifier::MedianAverageAdaptiveFilter).unwrap();
        assert_eq!(descriptor.family, "John Ehlers");
        assert_eq!(descriptor.adaptivity, Adaptivity::Adaptive);
        assert_eq!(descriptor.input_requirement, InputRequirement::ScalarInput);
        assert_eq!(descriptor.volume_usage, VolumeUsage::NoVolume);
        assert_eq!(descriptor.outputs.len(), 1);
        assert_eq!(descriptor.outputs[0].kind, 1);
        assert_eq!(descriptor.outputs[0].shape, Shape::Scalar);
        assert_eq!(descriptor.outputs[0].role, Role::Smoother);
        assert_eq!(descriptor.outputs[0].pane, Pane::Price);
    }

    #[test]
    fn test_entity_routing_bar_scalar_quote_trade() {
        let close = fixtures::test_input();
        let high = fixtures::test_high();
        let low = fixtures::test_low();
        let open = fixtures::test_open();
        let expected_default = fixtures::expected_t0_002();

        let mut via_bar_close = MedianAverageAdaptiveFilter::new_default().unwrap();
        let mut via_bar_median = MedianAverageAdaptiveFilter::new(
            &MedianAverageAdaptiveFilterParams {
                threshold: 0.002,
                bar_component: Some(BarComponent::Median),
                ..default_params()
            },
        )
        .unwrap();
        let mut via_bar_median_ref = MedianAverageAdaptiveFilter::new_default().unwrap();
        let mut via_scalar = MedianAverageAdaptiveFilter::new_default().unwrap();
        let mut via_quote = MedianAverageAdaptiveFilter::new_default().unwrap();
        let mut via_trade = MedianAverageAdaptiveFilter::new_default().unwrap();

        for bar_index in 0..close.len() {
            let close_price = close[bar_index];
            let high_price = high[bar_index];
            let low_price = low[bar_index];
            let open_price = open[bar_index];
            let timestamp = (bar_index + 1) as i64;

            let bar = Bar::new(
                timestamp,
                open_price,
                high_price,
                low_price,
                close_price,
                1000.0,
            );
            let scalar = Scalar::new(timestamp, close_price);
            let quote = Quote::new(timestamp, close_price, close_price, 10.0, 10.0);
            let trade = Trade::new(timestamp, close_price, 50.0);

            let bar_out = via_bar_close.update_bar(&bar)[0]
                .downcast_ref::<Scalar>()
                .unwrap()
                .value;
            let scalar_out = via_scalar.update_scalar(&scalar)[0]
                .downcast_ref::<Scalar>()
                .unwrap()
                .value;
            let quote_out = via_quote.update_quote(&quote)[0]
                .downcast_ref::<Scalar>()
                .unwrap()
                .value;
            let trade_out = via_trade.update_trade(&trade)[0]
                .downcast_ref::<Scalar>()
                .unwrap()
                .value;

            assert_close_or_nan(
                bar_out,
                expected_default[bar_index],
                FIXTURE_TOLERANCE,
                "bar close",
            );
            assert_close_or_nan(bar_out, scalar_out, EXACT_TOLERANCE, "bar vs scalar");
            assert_close_or_nan(quote_out, scalar_out, EXACT_TOLERANCE, "quote vs scalar");
            assert_close_or_nan(trade_out, scalar_out, EXACT_TOLERANCE, "trade vs scalar");

            let bar_med_out = via_bar_median.update_bar(&bar)[0]
                .downcast_ref::<Scalar>()
                .unwrap()
                .value;
            let expected_med = via_bar_median_ref.update(0.5 * (high_price + low_price));
            assert_close_or_nan(bar_med_out, expected_med, EXACT_TOLERANCE, "bar median");
        }
    }

    #[test]
    fn test_edge_branches_atomicity_reset_and_validation() {
        for bad_threshold in [-0.001, -5.0, f64::NAN, f64::INFINITY, f64::NEG_INFINITY] {
            assert!(
                MedianAverageAdaptiveFilter::new(&MedianAverageAdaptiveFilterParams {
                    threshold: bad_threshold,
                    ..default_params()
                })
                .is_err(),
                "expected error for threshold {bad_threshold}"
            );
        }

        let mut zero_stream = MedianAverageAdaptiveFilter::new(
            &MedianAverageAdaptiveFilterParams {
                threshold: 0.0,
                ..default_params()
            },
        )
        .unwrap();
        for _ in 0..45 {
            let computed = zero_stream.update(0.0);
            if zero_stream.is_primed() {
                assert_eq!(computed, 0.0);
                assert_eq!(zero_stream.trial_count(), 20);
                assert_eq!(zero_stream.selected_length(), Some(3));
            }
        }

        let close = fixtures::test_input();
        let mut sentinel_stream = MedianAverageAdaptiveFilter::new(
            &MedianAverageAdaptiveFilterParams {
                threshold: 0.2,
                ..default_params()
            },
        )
        .unwrap();
        for &price in &close[..50] {
            let _ = sentinel_stream.update(price);
        }
        assert_eq!(sentinel_stream.evaluated_length(), None);
        assert_eq!(sentinel_stream.trial_count(), 0);
        assert_eq!(sentinel_stream.selected_length(), Some(39));

        let expected_t0_005 = fixtures::expected_t0_005();
        let mut subject = MedianAverageAdaptiveFilter::new(
            &MedianAverageAdaptiveFilterParams {
                threshold: 0.005,
                ..default_params()
            },
        )
        .unwrap();

        for (bar_index, &close_price) in close.iter().enumerate() {
            if matches!(bar_index, 0 | 3 | 38 | 80) {
                let before_state = subject.state();
                let nan_out = subject.update(f64::NAN);
                assert!(nan_out.is_nan());
                assert_eq!(subject.state(), before_state);
            }
            let snapshot = subject.state();
            assert!(subject.try_update(f64::INFINITY).is_err());
            assert!(subject.try_update(f64::NEG_INFINITY).is_err());
            assert_eq!(subject.state(), snapshot);

            assert_close_or_nan(
                subject.update(close_price),
                expected_t0_005[bar_index],
                FIXTURE_TOLERANCE,
                &format!("nan skip[{bar_index}]"),
            );
        }

        let mut overflowing = MedianAverageAdaptiveFilter::new_default().unwrap();
        for _ in 0..3 {
            let _ = overflowing.update(1e308);
        }
        let overflow_snapshot = overflowing.state();
        assert!(overflowing.try_update(1e308).is_err());
        assert_eq!(overflowing.state(), overflow_snapshot);

        subject.reset();
        let fresh = MedianAverageAdaptiveFilter::new(
            &MedianAverageAdaptiveFilterParams {
                threshold: 0.005,
                ..default_params()
            },
        )
        .unwrap();
        assert_eq!(subject.state(), fresh.state());
        assert!(!subject.is_primed());
        assert!(subject.value().is_nan());
        for (bar_index, &close_price) in close.iter().enumerate() {
            assert_close_or_nan(
                subject.update(close_price),
                expected_t0_005[bar_index],
                FIXTURE_TOLERANCE,
                &format!("reset[{bar_index}]"),
            );
        }
    }
}
