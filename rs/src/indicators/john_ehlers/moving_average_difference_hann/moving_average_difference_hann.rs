use std::f64::consts::PI;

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

const MAX_WINDOW_LENGTH: usize = 1_000_000;
const DEGREES_TO_RADIANS: f64 = PI / 180.0;

/// Output series identifiers for Ehlers' Moving Average Difference-Hann (MADH) indicator.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum MovingAverageDifferenceHannOutput {
    Value = 1,
}

pub type OutputKind = MovingAverageDifferenceHannOutput;

impl MovingAverageDifferenceHannOutput {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Value => "value",
        }
    }
}

impl std::fmt::Display for MovingAverageDifferenceHannOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

/// Parameters for Ehlers' Moving Average Difference-Hann (MADH) indicator (TASC November 2021).
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct MovingAverageDifferenceHannParams {
    pub short_length: i32,
    pub dominant_cycle: f64,
    pub bar_component: Option<BarComponent>,
    pub quote_component: Option<QuoteComponent>,
    pub trade_component: Option<TradeComponent>,
}

pub type Params = MovingAverageDifferenceHannParams;

impl Default for MovingAverageDifferenceHannParams {
    fn default() -> Self {
        Self {
            short_length: 8,
            dominant_cycle: 27.0,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Returns Ehlers' November 2021 TASC default parameters (`short_length = 8, dominant_cycle = 27.0`).
pub fn default_params() -> MovingAverageDifferenceHannParams {
    MovingAverageDifferenceHannParams::default()
}

/// Diagnostic snapshot of committed internal MADH state.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct MovingAverageDifferenceHannState {
    pub short_filter: f64,
    pub long_filter: f64,
    pub difference: f64,
    pub madh: f64,
}

fn empty_state() -> MovingAverageDifferenceHannState {
    MovingAverageDifferenceHannState {
        short_filter: f64::NAN,
        long_filter: f64::NAN,
        difference: f64::NAN,
        madh: 0.0,
    }
}

/// Validated runtime configuration for `MovingAverageDifferenceHann`.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ResolvedMovingAverageDifferenceHannParams {
    pub short_length: usize,
    pub dominant_cycle: f64,
    pub long_length: usize,
}

fn format_number(number: f64) -> String {
    let normalized = if number == 0.0 { 0.0 } else { number };
    format!("{normalized}")
}

/// Builds the 1-based interior Hann FIR weights and normalization coefficient.
pub fn build_hann_kernel(window_length: usize) -> (Vec<f64>, f64) {
    let mut weights = Vec::with_capacity(window_length);
    let mut coefficient = 0.0;
    let denominator = (window_length + 1) as f64;
    for count in 1..=window_length {
        let angle_radians = (360.0 * (count as f64) / denominator) * DEGREES_TO_RADIANS;
        let weight = 1.0 - angle_radians.cos();
        weights.push(weight);
        coefficient = coefficient + weight;
    }
    (weights, coefficient)
}

/// Builds the canonical mnemonic for `MovingAverageDifferenceHann`.
pub fn mnemonic(params: &MovingAverageDifferenceHannParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    let cycle_text = format_number(params.dominant_cycle);
    format!("madh({}, {cycle_text}{suffix})", params.short_length)
}

/// Ehlers' Moving Average Difference-Hann (MADH) percentage Hann-FIR oscillator.
pub struct MovingAverageDifferenceHann {
    line: LineIndicator,
    metadata: Metadata,
    parameters: ResolvedMovingAverageDifferenceHannParams,
    short_weights: Vec<f64>,
    short_coefficient: f64,
    long_weights: Vec<f64>,
    long_coefficient: f64,
    prices: Vec<f64>,
    price_count: usize,
    next_index: usize,
    samples_seen: usize,
    primed: bool,
    persisted_madh: f64,
    current_value: f64,
    state_snapshot: MovingAverageDifferenceHannState,
}

impl MovingAverageDifferenceHann {
    /// Creates a validated `MovingAverageDifferenceHann` instance from `params`.
    pub fn new(params: &MovingAverageDifferenceHannParams) -> Result<Self, String> {
        if params.short_length < 1 || (params.short_length as usize) > MAX_WINDOW_LENGTH {
            return Err(
                "invalid moving average difference hann parameters: short_length must be a positive integer"
                    .to_string(),
            );
        }
        if !params.dominant_cycle.is_finite() || params.dominant_cycle < 1.0 {
            return Err(
                "invalid moving average difference hann parameters: dominant_cycle must be finite and at least 1.0"
                    .to_string(),
            );
        }

        let combined_length = (params.short_length as f64) + params.dominant_cycle / 2.0;
        if !combined_length.is_finite() || combined_length > (MAX_WINDOW_LENGTH as f64) {
            return Err(
                "invalid moving average difference hann parameters: derived long_length must be finite and within bounds"
                    .to_string(),
            );
        }

        let short_length = params.short_length as usize;
        let long_length = combined_length.trunc() as usize;

        let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);

        let bar_func = bar_component_value(bar_comp);
        let quote_func = quote_component_value(quote_comp);
        let trade_func = trade_component_value(trade_comp);

        let (short_weights, short_coefficient) = build_hann_kernel(short_length);
        let (long_weights, long_coefficient) = build_hann_kernel(long_length);

        let mnemonic_text = mnemonic(params);
        let description_text = format!("Moving Average Difference Hann {mnemonic_text}");
        let metadata = build_metadata(
            Identifier::MovingAverageDifferenceHann,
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
            parameters: ResolvedMovingAverageDifferenceHannParams {
                short_length,
                dominant_cycle: params.dominant_cycle,
                long_length,
            },
            short_weights,
            short_coefficient,
            long_weights,
            long_coefficient,
            prices: vec![0.0; long_length],
            price_count: 0,
            next_index: 0,
            samples_seen: 0,
            primed: false,
            persisted_madh: 0.0,
            current_value: f64::NAN,
            state_snapshot: empty_state(),
        })
    }

    /// Creates a `MovingAverageDifferenceHann` instance with default parameters (`short_length = 8, dominant_cycle = 27.0`).
    pub fn new_default() -> Result<Self, String> {
        Self::new(&default_params())
    }

    /// Alias for `new_default`.
    pub fn default_instance() -> Result<Self, String> {
        Self::new_default()
    }

    /// Clears all streaming state while preserving configuration and initial MADH(0).
    pub fn reset(&mut self) {
        self.prices.fill(0.0);
        self.price_count = 0;
        self.next_index = 0;
        self.samples_seen = 0;
        self.primed = false;
        self.persisted_madh = 0.0;
        self.current_value = f64::NAN;
        self.state_snapshot = empty_state();
    }

    pub fn parameters(&self) -> ResolvedMovingAverageDifferenceHannParams {
        self.parameters
    }

    pub fn short_length(&self) -> usize {
        self.parameters.short_length
    }

    pub fn dominant_cycle(&self) -> f64 {
        self.parameters.dominant_cycle
    }

    pub fn long_length(&self) -> usize {
        self.parameters.long_length
    }

    pub fn warmup_bars(&self) -> usize {
        self.parameters.long_length - 1
    }

    pub fn samples_seen(&self) -> usize {
        self.samples_seen
    }

    pub fn value(&self) -> f64 {
        self.current_value
    }

    pub fn short_filter(&self) -> f64 {
        self.state_snapshot.short_filter
    }

    pub fn long_filter(&self) -> f64 {
        self.state_snapshot.long_filter
    }

    pub fn difference(&self) -> f64 {
        self.state_snapshot.difference
    }

    pub fn state(&self) -> MovingAverageDifferenceHannState {
        self.state_snapshot
    }

    pub fn mnemonic_str(&self) -> &str {
        &self.line.mnemonic
    }

    fn compute_filter(
        &self,
        newest_price: f64,
        new_count: usize,
        write_index: usize,
        weights: &[f64],
        coefficient: f64,
    ) -> Result<f64, String> {
        let window_length = weights.len();
        if new_count < window_length {
            return Ok(f64::NAN);
        }
        let mut total = 0.0 + weights[0] * newest_price;
        let capacity = self.parameters.long_length;
        for lag in 1..window_length {
            let ring_index = (write_index + capacity - lag) % capacity;
            total = total + weights[lag] * self.prices[ring_index];
        }
        if !total.is_finite() {
            return Err("weighted filter sum must be finite".to_string());
        }
        let normalized = if coefficient != 0.0 {
            total / coefficient
        } else {
            total
        };
        if !normalized.is_finite() {
            return Err("normalized filter value must be finite".to_string());
        }
        Ok(normalized)
    }

    /// Consumes one scalar sample with transactional validation and returns the percentage MADH value.
    pub fn try_update(&mut self, sample: f64) -> Result<f64, String> {
        if sample.is_infinite() {
            return Err("sample must be finite or NaN (missing sample)".to_string());
        }
        if sample.is_nan() {
            return Ok(f64::NAN);
        }

        let capacity = self.parameters.long_length;
        let write_index = self.next_index;
        let new_count = if self.price_count < capacity {
            self.price_count + 1
        } else {
            capacity
        };
        let new_next = (write_index + 1) % capacity;
        let now_primed = new_count == capacity;

        let short_filter = self.compute_filter(
            sample,
            new_count,
            write_index,
            &self.short_weights,
            self.short_coefficient,
        )?;
        let long_filter = self.compute_filter(
            sample,
            new_count,
            write_index,
            &self.long_weights,
            self.long_coefficient,
        )?;

        let mut difference_value = f64::NAN;
        let mut next_madh = self.persisted_madh;
        let mut published = f64::NAN;
        if now_primed {
            difference_value = short_filter - long_filter;
            if !difference_value.is_finite() {
                return Err("MADH difference must be finite".to_string());
            }
            if long_filter != 0.0 {
                let candidate = 100.0 * difference_value / long_filter;
                if !candidate.is_finite() {
                    return Err("MADH output must be finite".to_string());
                }
                next_madh = candidate;
            }
            published = next_madh;
        }

        self.prices[write_index] = sample;
        self.price_count = new_count;
        self.next_index = new_next;
        self.samples_seen += 1;
        self.primed = now_primed;
        self.persisted_madh = next_madh;
        self.current_value = published;
        self.state_snapshot = MovingAverageDifferenceHannState {
            short_filter,
            long_filter,
            difference: difference_value,
            madh: next_madh,
        };

        Ok(published)
    }

    /// Consumes one scalar sample and returns the percentage MADH value, panicking on non-NaN invalid/overflowing input.
    pub fn update(&mut self, sample: f64) -> f64 {
        self.try_update(sample).unwrap_or_else(|reason| {
            panic!("MovingAverageDifferenceHann::update failed: {reason}")
        })
    }
}

impl Indicator for MovingAverageDifferenceHann {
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
    use crate::indicators::john_ehlers::moving_average_difference_hann::testdata as fixtures;
    use crate::indicators::john_ehlers::moving_average_difference_hann::testdata::testdata as inputs;

    const FIXTURE_TOLERANCE: f64 = 5e-13;
    const EXACT_TOLERANCE: f64 = 1e-14;

    fn assert_close_or_nan(actual: f64, expected: f64, tolerance: f64, label: &str) {
        if expected.is_nan() {
            assert!(actual.is_nan(), "{label}: expected NaN, got {actual}");
            return;
        }
        assert!(!actual.is_nan(), "{label}: expected {expected}, got NaN");
        let scale = actual.abs().max(expected.abs());
        let allowed = tolerance.max(tolerance * scale);
        assert!(
            (actual - expected).abs() <= allowed,
            "{label}: expected {expected}, got {actual} (diff {})",
            (actual - expected).abs()
        );
    }

    fn assert_state_equal(
        actual: MovingAverageDifferenceHannState,
        expected: MovingAverageDifferenceHannState,
        label: &str,
    ) {
        assert_close_or_nan(
            actual.short_filter,
            expected.short_filter,
            0.0,
            &format!("{label}.short_filter"),
        );
        assert_close_or_nan(
            actual.long_filter,
            expected.long_filter,
            0.0,
            &format!("{label}.long_filter"),
        );
        assert_close_or_nan(
            actual.difference,
            expected.difference,
            0.0,
            &format!("{label}.difference"),
        );
        assert_close_or_nan(actual.madh, expected.madh, 0.0, &format!("{label}.madh"));
    }

    fn extract_scalar(output: &Output) -> f64 {
        output[0]
            .downcast_ref::<Scalar>()
            .expect("expected Scalar output")
            .value
    }

    #[test]
    fn test_all_16_reference_fixtures() {
        let input_close = inputs::test_input();
        let reference_cases: [(i32, f64, usize, fn() -> Vec<f64>); 16] = [
            (8, 27.0, 21, fixtures::expected_sl8_dc27),
            (8, 26.0, 21, fixtures::expected_sl8_dc26),
            (8, 28.0, 22, fixtures::expected_sl8_dc28),
            (8, 27.5, 21, fixtures::expected_sl8_dc27_5),
            (1, 1.0, 1, fixtures::expected_sl1_dc1),
            (1, 2.0, 2, fixtures::expected_sl1_dc2),
            (2, 4.0, 4, fixtures::expected_sl2_dc4),
            (5, 30.0, 20, fixtures::expected_sl5_dc30),
            (8, 16.0, 16, fixtures::expected_sl8_dc16),
            (10, 30.0, 25, fixtures::expected_sl10_dc30),
            (15, 30.0, 30, fixtures::expected_sl15_dc30),
            (20, 40.0, 40, fixtures::expected_sl20_dc40),
            (30, 60.0, 60, fixtures::expected_sl30_dc60),
            (60, 120.0, 120, fixtures::expected_sl60_dc120),
            (126, 252.0, 252, fixtures::expected_sl126_dc252),
            (8, 1.0, 8, fixtures::expected_sl8_dc1),
        ];

        for (short_length, dominant_cycle, expected_long_length, expected_fn) in reference_cases {
            let expected = expected_fn();
            assert_eq!(expected.len(), input_close.len());

            let params = MovingAverageDifferenceHannParams {
                short_length,
                dominant_cycle,
                ..Default::default()
            };
            let mut indicator = MovingAverageDifferenceHann::new(&params).unwrap();
            let short_count = short_length as usize;
            assert_eq!(indicator.long_length(), expected_long_length);
            let warmup = expected_long_length - 1;
            assert_eq!(indicator.warmup_bars(), warmup);

            for (bar_index, &close_price) in input_close.iter().enumerate() {
                let computed = indicator.update(close_price);
                assert_eq!(indicator.is_primed(), bar_index >= warmup);
                assert_eq!(computed.is_nan(), bar_index < warmup);
                assert_eq!(indicator.short_filter().is_nan(), bar_index < short_count - 1);
                assert_eq!(
                    indicator.long_filter().is_nan(),
                    bar_index < expected_long_length - 1
                );
                if bar_index < warmup {
                    assert_eq!(indicator.state().madh, 0.0);
                }
                assert_close_or_nan(
                    computed,
                    expected[bar_index],
                    FIXTURE_TOLERANCE,
                    &format!("SL{short_length}_DC{dominant_cycle}[{bar_index}]"),
                );
            }
        }
    }

    #[test]
    fn test_metadata_descriptor_and_mnemonics() {
        let indicator = MovingAverageDifferenceHann::new_default().unwrap();
        assert_eq!(indicator.short_length(), 8);
        assert_eq!(indicator.dominant_cycle(), 27.0);
        assert_eq!(indicator.long_length(), 21);
        assert_eq!(indicator.warmup_bars(), 20);

        let meta = indicator.metadata();
        assert_eq!(meta.identifier, Identifier::MovingAverageDifferenceHann);
        assert_eq!(meta.mnemonic, "madh(8, 27)");
        assert_eq!(meta.description, "Moving Average Difference Hann madh(8, 27)");
        assert_eq!(meta.outputs.len(), 1);
        assert_eq!(
            meta.outputs[0].kind,
            MovingAverageDifferenceHannOutput::Value as i32
        );
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);
        assert_eq!(meta.outputs[0].mnemonic, "madh(8, 27)");
        assert_eq!(
            meta.outputs[0].description,
            "Moving Average Difference Hann madh(8, 27)"
        );
        assert_eq!(MovingAverageDifferenceHannOutput::Value.to_string(), "value");

        let descriptor = descriptor_of(Identifier::MovingAverageDifferenceHann).unwrap();
        assert_eq!(descriptor.family, "John Ehlers");
        assert_eq!(descriptor.adaptivity, Adaptivity::Static);
        assert_eq!(descriptor.input_requirement, InputRequirement::ScalarInput);
        assert_eq!(descriptor.volume_usage, VolumeUsage::NoVolume);
        assert_eq!(descriptor.outputs.len(), 1);
        assert_eq!(descriptor.outputs[0].kind, 1);
        assert_eq!(descriptor.outputs[0].shape, Shape::Scalar);
        assert_eq!(descriptor.outputs[0].role, Role::Oscillator);
        assert_eq!(descriptor.outputs[0].pane, Pane::Own);

        let mnemonic_cases = [
            (
                MovingAverageDifferenceHannParams {
                    short_length: 8,
                    dominant_cycle: 27.0,
                    ..Default::default()
                },
                "madh(8, 27)",
            ),
            (
                MovingAverageDifferenceHannParams {
                    short_length: 8,
                    dominant_cycle: 27.5,
                    ..Default::default()
                },
                "madh(8, 27.5)",
            ),
            (
                MovingAverageDifferenceHannParams {
                    short_length: 5,
                    dominant_cycle: 30.0,
                    bar_component: Some(BarComponent::Median),
                    ..Default::default()
                },
                "madh(5, 30, hl/2)",
            ),
            (
                MovingAverageDifferenceHannParams {
                    short_length: 5,
                    dominant_cycle: 30.0,
                    quote_component: Some(QuoteComponent::Bid),
                    ..Default::default()
                },
                "madh(5, 30, b)",
            ),
            (
                MovingAverageDifferenceHannParams {
                    short_length: 5,
                    dominant_cycle: 30.0,
                    trade_component: Some(TradeComponent::Volume),
                    ..Default::default()
                },
                "madh(5, 30, v)",
            ),
            (
                MovingAverageDifferenceHannParams {
                    short_length: 5,
                    dominant_cycle: 30.0,
                    bar_component: Some(BarComponent::Open),
                    quote_component: Some(QuoteComponent::Bid),
                    trade_component: None,
                },
                "madh(5, 30, o, b)",
            ),
            (
                MovingAverageDifferenceHannParams {
                    short_length: 5,
                    dominant_cycle: 30.0,
                    bar_component: Some(BarComponent::High),
                    quote_component: None,
                    trade_component: Some(TradeComponent::Volume),
                },
                "madh(5, 30, h, v)",
            ),
            (
                MovingAverageDifferenceHannParams {
                    short_length: 5,
                    dominant_cycle: 30.0,
                    bar_component: None,
                    quote_component: Some(QuoteComponent::Ask),
                    trade_component: Some(TradeComponent::Volume),
                },
                "madh(5, 30, a, v)",
            ),
        ];

        for (case_params, expected_mnemonic) in mnemonic_cases {
            assert_eq!(mnemonic(&case_params), expected_mnemonic);
            let instance = MovingAverageDifferenceHann::new(&case_params).unwrap();
            assert_eq!(instance.mnemonic_str(), expected_mnemonic);
        }
    }

    #[test]
    fn test_entity_routing_parity() {
        let input_open = inputs::test_open();
        let input_high = inputs::test_high();
        let input_low = inputs::test_low();
        let input_close = inputs::test_input();

        let mut direct_indicator = MovingAverageDifferenceHann::new_default().unwrap();
        let mut scalar_indicator = MovingAverageDifferenceHann::new_default().unwrap();
        let mut close_bar_indicator = MovingAverageDifferenceHann::new_default().unwrap();
        let mut quote_indicator = MovingAverageDifferenceHann::new_default().unwrap();
        let mut trade_indicator = MovingAverageDifferenceHann::new_default().unwrap();

        let median_params = MovingAverageDifferenceHannParams {
            bar_component: Some(BarComponent::Median),
            ..Default::default()
        };
        let mut median_bar_indicator = MovingAverageDifferenceHann::new(&median_params).unwrap();
        let mut median_scalar_indicator = MovingAverageDifferenceHann::new_default().unwrap();

        for bar_index in 0..input_close.len() {
            let timestamp = (bar_index as i64) + 1;
            let close_price = input_close[bar_index];
            let bar_sample = Bar::new(
                timestamp,
                input_open[bar_index],
                input_high[bar_index],
                input_low[bar_index],
                close_price,
                1000.0,
            );
            let scalar_sample = Scalar::new(timestamp, close_price);
            let quote_sample = Quote::new(
                timestamp,
                close_price - 0.25,
                close_price + 0.25,
                10.0,
                10.0,
            );
            let trade_sample = Trade::new(timestamp, close_price, 50.0);

            let direct = direct_indicator.update(close_price);
            let scalar_out = extract_scalar(&scalar_indicator.update_scalar(&scalar_sample));
            let bar_out = extract_scalar(&close_bar_indicator.update_bar(&bar_sample));
            let quote_out = extract_scalar(&quote_indicator.update_quote(&quote_sample));
            let trade_out = extract_scalar(&trade_indicator.update_trade(&trade_sample));
            let median_bar_out = extract_scalar(&median_bar_indicator.update_bar(&bar_sample));
            let median_direct =
                median_scalar_indicator.update(0.5 * (input_high[bar_index] + input_low[bar_index]));

            assert_close_or_nan(scalar_out, direct, EXACT_TOLERANCE, "scalar");
            assert_close_or_nan(bar_out, direct, EXACT_TOLERANCE, "bar");
            assert_close_or_nan(quote_out, direct, EXACT_TOLERANCE, "quote");
            assert_close_or_nan(trade_out, direct, EXACT_TOLERANCE, "trade");
            assert_close_or_nan(median_bar_out, median_direct, EXACT_TOLERANCE, "median_bar");
        }
    }

    #[test]
    fn test_kernel_zero_hold_trend_nan_overflow_reset_and_validation() {
        let input_close = inputs::test_input();
        let expected_default = fixtures::expected_sl8_dc27();
        let expected_5_30 = fixtures::expected_sl5_dc30();

        for window_length in [1_usize, 2, 3, 8, 21, 252] {
            let (weights, coefficient) = build_hann_kernel(window_length);
            assert!(weights[0] > 0.0);
            assert!(weights[window_length - 1] > 0.0);
            assert!((coefficient - ((window_length + 1) as f64)).abs() < 1e-11);
            let mut weighted_lag_sum = 0.0;
            for (lag, &weight) in weights.iter().enumerate() {
                assert!((weight - weights[window_length - 1 - lag]).abs() < 1e-13);
                weighted_lag_sum += (lag as f64) * weight;
            }
            assert_close_or_nan(
                weighted_lag_sum / coefficient,
                ((window_length - 1) as f64) / 2.0,
                1e-12,
                "centroid",
            );
        }

        let mut zero_hold = MovingAverageDifferenceHann::new(&MovingAverageDifferenceHannParams {
            short_length: 1,
            dominant_cycle: 2.0,
            ..Default::default()
        })
        .unwrap();
        assert!(zero_hold.update(1.0).is_nan());
        let prior_value = zero_hold.update(3.0);
        assert_ne!(prior_value, 0.0);
        let active_before_zero = zero_hold.update(0.0);
        assert_close_or_nan(active_before_zero, -100.0, EXACT_TOLERANCE, "active_before_zero");
        let held_value = zero_hold.update(0.0);
        assert!(zero_hold.is_primed());
        assert_eq!(zero_hold.long_filter(), 0.0);
        assert_eq!(zero_hold.difference(), 0.0);
        assert_eq!(held_value, active_before_zero);
        assert_ne!(zero_hold.update(2.0), held_value);

        let mut flat_zero = MovingAverageDifferenceHann::new_default().unwrap();
        for bar_index in 0..60 {
            let computed = flat_zero.update(0.0);
            if bar_index < 20 {
                assert!(computed.is_nan());
            } else {
                assert_eq!(computed, 0.0);
            }
        }

        let step = 0.5;
        let mut trend = MovingAverageDifferenceHann::new_default().unwrap();
        for bar_index in 0..100 {
            let price = 100.0 + step * (bar_index as f64);
            let madh_value = trend.update(price);
            if trend.is_primed() {
                let short_expected = price - step * (8.0 - 1.0) / 2.0;
                let long_expected = price - step * (21.0 - 1.0) / 2.0;
                assert_close_or_nan(trend.short_filter(), short_expected, 1e-12, "short_trend");
                assert_close_or_nan(trend.long_filter(), long_expected, 1e-12, "long_trend");
                assert_close_or_nan(
                    trend.difference(),
                    step * (21.0 - 8.0) / 2.0,
                    1e-12,
                    "diff_trend",
                );
                assert_close_or_nan(
                    madh_value,
                    100.0 * (short_expected - long_expected) / long_expected,
                    1e-12,
                    "madh_trend",
                );
            }
        }

        for factor in [8.0, -1.0] {
            let mut scaled = MovingAverageDifferenceHann::new_default().unwrap();
            for (bar_index, &close_price) in input_close.iter().enumerate() {
                assert_close_or_nan(
                    scaled.update(factor * close_price),
                    expected_default[bar_index],
                    1e-12,
                    "scale_invariance",
                );
            }
        }

        let mut subject = MovingAverageDifferenceHann::new(&MovingAverageDifferenceHannParams {
            short_length: 5,
            dominant_cycle: 30.0,
            ..Default::default()
        })
        .unwrap();
        for (bar_index, &close_price) in input_close.iter().enumerate() {
            if matches!(bar_index, 0 | 3 | 9 | 50) {
                let before = subject.state();
                let seen_before = subject.samples_seen();
                assert!(subject.update(f64::NAN).is_nan());
                assert_state_equal(subject.state(), before, "nan_skip");
                assert_eq!(subject.samples_seen(), seen_before);
            }
            assert_close_or_nan(
                subject.update(close_price),
                expected_5_30[bar_index],
                FIXTURE_TOLERANCE,
                "nan_interleaved",
            );
        }

        let snapshot = subject.state();
        assert!(subject.try_update(f64::INFINITY).is_err());
        assert!(subject.try_update(f64::NEG_INFINITY).is_err());
        assert_state_equal(subject.state(), snapshot, "inf_reject");

        let mut overflow_probe =
            MovingAverageDifferenceHann::new(&MovingAverageDifferenceHannParams {
                short_length: 1,
                dominant_cycle: 2.0,
                ..Default::default()
            })
            .unwrap();
        overflow_probe.update(8e307);
        let overflow_snapshot = overflow_probe.state();
        assert!(overflow_probe.try_update(8e307).is_err());
        assert_eq!(overflow_probe.samples_seen(), 1);
        assert_state_equal(overflow_probe.state(), overflow_snapshot, "overflow");

        subject.reset();
        assert!(!subject.is_primed());
        assert_eq!(subject.samples_seen(), 0);
        assert_eq!(subject.state().madh, 0.0);
        for (bar_index, &close_price) in input_close.iter().enumerate() {
            assert_close_or_nan(
                subject.update(close_price),
                expected_5_30[bar_index],
                FIXTURE_TOLERANCE,
                "after_reset",
            );
        }

        for bad_short in [0, -1, -100] {
            assert!(MovingAverageDifferenceHann::new(&MovingAverageDifferenceHannParams {
                short_length: bad_short,
                dominant_cycle: 27.0,
                ..Default::default()
            })
            .is_err());
        }
        for bad_cycle in [0.0, 0.999, -1.0, f64::NAN, f64::INFINITY, f64::NEG_INFINITY] {
            assert!(MovingAverageDifferenceHann::new(&MovingAverageDifferenceHannParams {
                short_length: 8,
                dominant_cycle: bad_cycle,
                ..Default::default()
            })
            .is_err());
        }
    }
}
