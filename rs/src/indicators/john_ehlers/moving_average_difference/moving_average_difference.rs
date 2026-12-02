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

/// Output series identifiers for Ehlers' Moving Average Difference (MAD) indicator.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum MovingAverageDifferenceOutput {
    Value = 1,
}

pub type OutputKind = MovingAverageDifferenceOutput;

impl MovingAverageDifferenceOutput {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Value => "value",
        }
    }
}

impl std::fmt::Display for MovingAverageDifferenceOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

/// Parameters for Ehlers' Moving Average Difference (MAD) indicator (TASC October 2021).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct MovingAverageDifferenceParams {
    pub short_length: i32,
    pub long_length: i32,
    pub bar_component: Option<BarComponent>,
    pub quote_component: Option<QuoteComponent>,
    pub trade_component: Option<TradeComponent>,
}

pub type Params = MovingAverageDifferenceParams;

impl Default for MovingAverageDifferenceParams {
    fn default() -> Self {
        Self {
            short_length: 8,
            long_length: 23,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Returns Ehlers' October 2021 TASC default parameters (`short_length = 8, long_length = 23`).
pub fn default_params() -> MovingAverageDifferenceParams {
    MovingAverageDifferenceParams::default()
}

/// Diagnostic snapshot of committed internal MAD state.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct MovingAverageDifferenceState {
    pub short_average: f64,
    pub long_average: f64,
    pub difference: f64,
    pub mad: f64,
}

fn empty_state() -> MovingAverageDifferenceState {
    MovingAverageDifferenceState {
        short_average: f64::NAN,
        long_average: f64::NAN,
        difference: f64::NAN,
        mad: f64::NAN,
    }
}

/// Validated runtime configuration for `MovingAverageDifference`.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ResolvedMovingAverageDifferenceParams {
    pub short_length: usize,
    pub long_length: usize,
}

/// Builds the canonical mnemonic for `MovingAverageDifference`.
pub fn mnemonic(params: &MovingAverageDifferenceParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    format!("mad({}, {}{suffix})", params.short_length, params.long_length)
}

/// Ehlers' Moving Average Difference (MAD) percentage SMA spread oscillator.
pub struct MovingAverageDifference {
    line: LineIndicator,
    metadata: Metadata,
    parameters: ResolvedMovingAverageDifferenceParams,
    capacity: usize,
    prices: Vec<f64>,
    price_count: usize,
    next_index: usize,
    samples_seen: usize,
    primed: bool,
    current_value: f64,
    state_snapshot: MovingAverageDifferenceState,
}

impl MovingAverageDifference {
    /// Creates a validated `MovingAverageDifference` instance from `params`.
    pub fn new(params: &MovingAverageDifferenceParams) -> Result<Self, String> {
        if params.short_length < 1 {
            return Err(
                "invalid moving average difference parameters: short_length must be a positive integer"
                    .to_string(),
            );
        }
        if params.long_length < 1 {
            return Err(
                "invalid moving average difference parameters: long_length must be a positive integer"
                    .to_string(),
            );
        }

        let short_length = params.short_length as usize;
        let long_length = params.long_length as usize;
        let capacity = short_length.max(long_length);

        let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);

        let bar_func = bar_component_value(bar_comp);
        let quote_func = quote_component_value(quote_comp);
        let trade_func = trade_component_value(trade_comp);

        let mnemonic_text = mnemonic(params);
        let description_text = format!("Moving Average Difference {mnemonic_text}");
        let metadata = build_metadata(
            Identifier::MovingAverageDifference,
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
            parameters: ResolvedMovingAverageDifferenceParams {
                short_length,
                long_length,
            },
            capacity,
            prices: vec![0.0; capacity],
            price_count: 0,
            next_index: 0,
            samples_seen: 0,
            primed: false,
            current_value: f64::NAN,
            state_snapshot: empty_state(),
        })
    }

    /// Creates a `MovingAverageDifference` instance with default parameters (`short_length = 8, long_length = 23`).
    pub fn new_default() -> Result<Self, String> {
        Self::new(&default_params())
    }

    /// Alias for `new_default`.
    pub fn default_instance() -> Result<Self, String> {
        Self::new_default()
    }

    /// Clears all streaming state while preserving configuration.
    pub fn reset(&mut self) {
        self.prices.fill(0.0);
        self.price_count = 0;
        self.next_index = 0;
        self.samples_seen = 0;
        self.primed = false;
        self.current_value = f64::NAN;
        self.state_snapshot = empty_state();
    }

    pub fn parameters(&self) -> ResolvedMovingAverageDifferenceParams {
        self.parameters
    }

    pub fn short_length(&self) -> usize {
        self.parameters.short_length
    }

    pub fn long_length(&self) -> usize {
        self.parameters.long_length
    }

    pub fn warmup_bars(&self) -> usize {
        self.capacity - 1
    }

    pub fn samples_seen(&self) -> usize {
        self.samples_seen
    }

    pub fn value(&self) -> f64 {
        self.current_value
    }

    pub fn short_average(&self) -> f64 {
        self.state_snapshot.short_average
    }

    pub fn long_average(&self) -> f64 {
        self.state_snapshot.long_average
    }

    pub fn difference(&self) -> f64 {
        self.state_snapshot.difference
    }

    pub fn state(&self) -> MovingAverageDifferenceState {
        self.state_snapshot
    }

    pub fn mnemonic_str(&self) -> &str {
        &self.line.mnemonic
    }

    fn compute_average(
        &self,
        newest_price: f64,
        new_count: usize,
        write_index: usize,
        window_length: usize,
    ) -> Result<f64, String> {
        if new_count < window_length {
            return Ok(f64::NAN);
        }
        let mut sum = 0.0 + newest_price;
        let capacity = self.capacity;
        for lag in 1..window_length {
            let ring_index = (write_index + capacity - lag) % capacity;
            sum = sum + self.prices[ring_index];
        }
        if !sum.is_finite() {
            return Err("SMA sum must be finite".to_string());
        }
        Ok(sum / (window_length as f64))
    }

    /// Consumes one scalar sample with transactional validation and returns the percentage MAD value.
    pub fn try_update(&mut self, sample: f64) -> Result<f64, String> {
        if sample.is_infinite() {
            return Err("sample must be finite or NaN (missing sample)".to_string());
        }
        if sample.is_nan() {
            return Ok(f64::NAN);
        }

        let capacity = self.capacity;
        let write_index = self.next_index;
        let new_count = if self.price_count < capacity {
            self.price_count + 1
        } else {
            capacity
        };
        let new_next = (write_index + 1) % capacity;
        let now_primed = new_count == capacity;

        let short_average = self.compute_average(
            sample,
            new_count,
            write_index,
            self.parameters.short_length,
        )?;
        let long_average = self.compute_average(
            sample,
            new_count,
            write_index,
            self.parameters.long_length,
        )?;

        let mut difference_value = f64::NAN;
        let mut mad_value = f64::NAN;
        if now_primed {
            difference_value = short_average - long_average;
            if !difference_value.is_finite() {
                return Err("MAD difference must be finite".to_string());
            }
            if long_average != 0.0 {
                mad_value = 100.0 * difference_value / long_average;
                if !mad_value.is_finite() {
                    return Err("MAD output must be finite".to_string());
                }
            }
        }

        self.prices[write_index] = sample;
        self.price_count = new_count;
        self.next_index = new_next;
        self.samples_seen += 1;
        self.primed = now_primed;
        self.current_value = mad_value;
        self.state_snapshot = MovingAverageDifferenceState {
            short_average,
            long_average,
            difference: difference_value,
            mad: mad_value,
        };

        Ok(mad_value)
    }

    /// Consumes one scalar sample and returns the percentage MAD value, panicking on non-NaN invalid/overflowing input.
    pub fn update(&mut self, sample: f64) -> f64 {
        self.try_update(sample)
            .unwrap_or_else(|reason| panic!("MovingAverageDifference::update failed: {reason}"))
    }
}

impl Indicator for MovingAverageDifference {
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
    use crate::indicators::john_ehlers::moving_average_difference::testdata as fixtures;
    use crate::indicators::john_ehlers::moving_average_difference::testdata::testdata as inputs;

    const FIXTURE_TOLERANCE: f64 = 5e-13;
    const EXACT_TOLERANCE: f64 = 1e-14;

    fn assert_close_or_nan(actual: f64, expected: f64, tolerance: f64, label: &str) {
        if expected.is_nan() {
            assert!(actual.is_nan(), "{label}: expected NaN, got {actual}");
            return;
        }
        assert!(
            !actual.is_nan(),
            "{label}: expected {expected}, got NaN"
        );
        let scale = actual.abs().max(expected.abs());
        let allowed = tolerance.max(tolerance * scale);
        assert!(
            (actual - expected).abs() <= allowed,
            "{label}: expected {expected}, got {actual} (diff {})",
            (actual - expected).abs()
        );
    }

    fn assert_state_equal(
        actual: MovingAverageDifferenceState,
        expected: MovingAverageDifferenceState,
        label: &str,
    ) {
        assert_close_or_nan(
            actual.short_average,
            expected.short_average,
            0.0,
            &format!("{label}.short_average"),
        );
        assert_close_or_nan(
            actual.long_average,
            expected.long_average,
            0.0,
            &format!("{label}.long_average"),
        );
        assert_close_or_nan(
            actual.difference,
            expected.difference,
            0.0,
            &format!("{label}.difference"),
        );
        assert_close_or_nan(actual.mad, expected.mad, 0.0, &format!("{label}.mad"));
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
        let reference_cases: [(i32, i32, fn() -> Vec<f64>); 16] = [
            (8, 23, fixtures::expected_sl8_ll23),
            (5, 20, fixtures::expected_sl5_ll20),
            (5, 30, fixtures::expected_sl5_ll30),
            (8, 16, fixtures::expected_sl8_ll16),
            (1, 2, fixtures::expected_sl1_ll2),
            (1, 23, fixtures::expected_sl1_ll23),
            (2, 3, fixtures::expected_sl2_ll3),
            (23, 8, fixtures::expected_sl23_ll8),
            (5, 10, fixtures::expected_sl5_ll10),
            (10, 25, fixtures::expected_sl10_ll25),
            (15, 30, fixtures::expected_sl15_ll30),
            (20, 40, fixtures::expected_sl20_ll40),
            (30, 60, fixtures::expected_sl30_ll60),
            (60, 120, fixtures::expected_sl60_ll120),
            (126, 252, fixtures::expected_sl126_ll252),
            (8, 8, fixtures::expected_sl8_ll8),
        ];

        for (short_length, long_length, expected_fn) in reference_cases {
            let expected = expected_fn();
            assert_eq!(expected.len(), input_close.len());

            let params = MovingAverageDifferenceParams {
                short_length,
                long_length,
                ..Default::default()
            };
            let mut indicator = MovingAverageDifference::new(&params).unwrap();
            let short_count = short_length as usize;
            let long_count = long_length as usize;
            let warmup = short_count.max(long_count) - 1;
            assert_eq!(indicator.warmup_bars(), warmup);

            for (bar_index, &close_price) in input_close.iter().enumerate() {
                let computed = indicator.update(close_price);
                assert_eq!(indicator.is_primed(), bar_index >= warmup);
                assert_eq!(computed.is_nan(), bar_index < warmup);
                assert_eq!(indicator.short_average().is_nan(), bar_index < short_count - 1);
                assert_eq!(indicator.long_average().is_nan(), bar_index < long_count - 1);
                assert_close_or_nan(
                    computed,
                    expected[bar_index],
                    FIXTURE_TOLERANCE,
                    &format!("SL{short_length}_LL{long_length}[{bar_index}]"),
                );
            }
        }
    }

    #[test]
    fn test_metadata_descriptor_and_mnemonics() {
        let indicator = MovingAverageDifference::new_default().unwrap();
        let meta = indicator.metadata();
        assert_eq!(meta.identifier, Identifier::MovingAverageDifference);
        assert_eq!(meta.mnemonic, "mad(8, 23)");
        assert_eq!(meta.description, "Moving Average Difference mad(8, 23)");
        assert_eq!(meta.outputs.len(), 1);
        assert_eq!(meta.outputs[0].kind, MovingAverageDifferenceOutput::Value as i32);
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);
        assert_eq!(meta.outputs[0].mnemonic, "mad(8, 23)");
        assert_eq!(meta.outputs[0].description, "Moving Average Difference mad(8, 23)");
        assert_eq!(MovingAverageDifferenceOutput::Value.to_string(), "value");

        let descriptor = descriptor_of(Identifier::MovingAverageDifference).unwrap();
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
                MovingAverageDifferenceParams {
                    short_length: 5,
                    long_length: 20,
                    ..Default::default()
                },
                "mad(5, 20)",
            ),
            (
                MovingAverageDifferenceParams {
                    short_length: 5,
                    long_length: 20,
                    bar_component: Some(BarComponent::Median),
                    ..Default::default()
                },
                "mad(5, 20, hl/2)",
            ),
            (
                MovingAverageDifferenceParams {
                    short_length: 5,
                    long_length: 20,
                    quote_component: Some(QuoteComponent::Bid),
                    ..Default::default()
                },
                "mad(5, 20, b)",
            ),
            (
                MovingAverageDifferenceParams {
                    short_length: 5,
                    long_length: 20,
                    trade_component: Some(TradeComponent::Volume),
                    ..Default::default()
                },
                "mad(5, 20, v)",
            ),
            (
                MovingAverageDifferenceParams {
                    short_length: 5,
                    long_length: 20,
                    bar_component: Some(BarComponent::Open),
                    quote_component: Some(QuoteComponent::Bid),
                    trade_component: None,
                },
                "mad(5, 20, o, b)",
            ),
            (
                MovingAverageDifferenceParams {
                    short_length: 5,
                    long_length: 20,
                    bar_component: Some(BarComponent::High),
                    quote_component: None,
                    trade_component: Some(TradeComponent::Volume),
                },
                "mad(5, 20, h, v)",
            ),
            (
                MovingAverageDifferenceParams {
                    short_length: 5,
                    long_length: 20,
                    bar_component: None,
                    quote_component: Some(QuoteComponent::Ask),
                    trade_component: Some(TradeComponent::Volume),
                },
                "mad(5, 20, a, v)",
            ),
        ];

        for (case_params, expected_mnemonic) in mnemonic_cases {
            assert_eq!(mnemonic(&case_params), expected_mnemonic);
            let instance = MovingAverageDifference::new(&case_params).unwrap();
            assert_eq!(instance.mnemonic_str(), expected_mnemonic);
        }
    }

    #[test]
    fn test_entity_routing_parity() {
        let input_open = inputs::test_open();
        let input_high = inputs::test_high();
        let input_low = inputs::test_low();
        let input_close = inputs::test_input();

        let mut direct_indicator = MovingAverageDifference::new_default().unwrap();
        let mut scalar_indicator = MovingAverageDifference::new_default().unwrap();
        let mut close_bar_indicator = MovingAverageDifference::new_default().unwrap();
        let mut quote_indicator = MovingAverageDifference::new_default().unwrap();
        let mut trade_indicator = MovingAverageDifference::new_default().unwrap();

        let median_params = MovingAverageDifferenceParams {
            bar_component: Some(BarComponent::Median),
            ..Default::default()
        };
        let mut median_bar_indicator = MovingAverageDifference::new(&median_params).unwrap();
        let mut median_scalar_indicator = MovingAverageDifference::new_default().unwrap();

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
            let quote_sample = Quote::new(timestamp, close_price - 0.25, close_price + 0.25, 10.0, 10.0);
            let trade_sample = Trade::new(timestamp, close_price, 50.0);

            let direct_output = direct_indicator.update(close_price);
            let scalar_output = extract_scalar(&scalar_indicator.update_scalar(&scalar_sample));
            let close_bar_output = extract_scalar(&close_bar_indicator.update_bar(&bar_sample));
            let quote_output = extract_scalar(&quote_indicator.update_quote(&quote_sample));
            let trade_output = extract_scalar(&trade_indicator.update_trade(&trade_sample));
            let median_bar_output = extract_scalar(&median_bar_indicator.update_bar(&bar_sample));
            let median_direct_output =
                median_scalar_indicator.update(0.5 * (input_high[bar_index] + input_low[bar_index]));

            assert_close_or_nan(scalar_output, direct_output, EXACT_TOLERANCE, "scalar");
            assert_close_or_nan(close_bar_output, direct_output, EXACT_TOLERANCE, "bar close");
            assert_close_or_nan(quote_output, direct_output, EXACT_TOLERANCE, "quote mid");
            assert_close_or_nan(trade_output, direct_output, EXACT_TOLERANCE, "trade price");
            assert_close_or_nan(
                median_bar_output,
                median_direct_output,
                EXACT_TOLERANCE,
                "bar median",
            );
        }
    }

    #[test]
    fn test_edge_cases_and_validation() {
        let input_close = inputs::test_input();
        let expected_default = fixtures::expected_sl8_ll23();
        let expected_5_10 = fixtures::expected_sl5_ll10();

        let mut zero_denom = MovingAverageDifference::new(&MovingAverageDifferenceParams {
            short_length: 1,
            long_length: 2,
            ..Default::default()
        })
        .unwrap();
        assert!(zero_denom.update(1.0).is_nan());
        assert!(zero_denom.update(-1.0).is_nan());
        assert!(zero_denom.is_primed());
        assert_eq!(zero_denom.long_average(), 0.0);
        assert_eq!(zero_denom.difference(), -1.0);
        assert_close_or_nan(zero_denom.update(3.0), 200.0, EXACT_TOLERANCE, "recovery");

        let mut forward = MovingAverageDifference::new(&MovingAverageDifferenceParams {
            short_length: 8,
            long_length: 23,
            ..Default::default()
        })
        .unwrap();
        let mut reverse = MovingAverageDifference::new(&MovingAverageDifferenceParams {
            short_length: 23,
            long_length: 8,
            ..Default::default()
        })
        .unwrap();
        for &close_price in &input_close {
            let forward_value = forward.update(close_price);
            let reverse_value = reverse.update(close_price);
            if forward.is_primed() {
                assert_eq!(forward.short_average(), reverse.long_average());
                assert_close_or_nan(
                    reverse_value,
                    -100.0 * forward_value / (100.0 + forward_value),
                    1e-12,
                    "reverse identity",
                );
            }
        }

        for factor in [8.0_f64, -1.0_f64] {
            let mut scaled = MovingAverageDifference::new_default().unwrap();
            for (bar_index, &close_price) in input_close.iter().enumerate() {
                assert_close_or_nan(
                    scaled.update(factor * close_price),
                    expected_default[bar_index],
                    EXACT_TOLERANCE,
                    "scale invariance",
                );
            }
        }

        let mut subject = MovingAverageDifference::new(&MovingAverageDifferenceParams {
            short_length: 5,
            long_length: 10,
            ..Default::default()
        })
        .unwrap();
        for (bar_index, &close_price) in input_close.iter().enumerate() {
            if matches!(bar_index, 0 | 3 | 9 | 50) {
                let before = subject.state();
                let seen_before = subject.samples_seen();
                assert!(subject.update(f64::NAN).is_nan());
                assert_state_equal(subject.state(), before, "NaN state");
                assert_eq!(subject.samples_seen(), seen_before);
            }
            assert_close_or_nan(
                subject.update(close_price),
                expected_5_10[bar_index],
                FIXTURE_TOLERANCE,
                "NaN skip stream",
            );
        }

        let snapshot = subject.state();
        assert!(subject.try_update(f64::INFINITY).is_err());
        assert!(subject.try_update(f64::NEG_INFINITY).is_err());
        assert_state_equal(subject.state(), snapshot, "infinite sample");

        let mut overflow_probe = MovingAverageDifference::new(&MovingAverageDifferenceParams {
            short_length: 1,
            long_length: 2,
            ..Default::default()
        })
        .unwrap();
        let _ = overflow_probe.update(1e308);
        let overflow_snapshot = overflow_probe.state();
        assert!(overflow_probe.try_update(1e308).is_err());
        assert_eq!(overflow_probe.samples_seen(), 1);
        assert_state_equal(overflow_probe.state(), overflow_snapshot, "overflow");

        subject.reset();
        assert!(!subject.is_primed());
        assert_eq!(subject.samples_seen(), 0);
        for (bar_index, &close_price) in input_close.iter().enumerate() {
            assert_close_or_nan(
                subject.update(close_price),
                expected_5_10[bar_index],
                FIXTURE_TOLERANCE,
                "after reset",
            );
        }

        for (bad_short, bad_long) in [(0, 23), (-1, 23), (8, 0), (8, -5)] {
            assert!(
                MovingAverageDifference::new(&MovingAverageDifferenceParams {
                    short_length: bad_short,
                    long_length: bad_long,
                    ..Default::default()
                })
                .is_err()
            );
        }
    }
}
