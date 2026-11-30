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

const MIN_LENGTH: f64 = 1.0;
const PREAVERAGE_LENGTH: usize = 4;
const PASSTHROUGH_COUNT: usize = 3;
const MINIMUM_STRENGTH: f64 = 0.01;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum UltimateStrengthIndexOutput {
    Value = 1,
}

pub type OutputKind = UltimateStrengthIndexOutput;

impl UltimateStrengthIndexOutput {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Value => "value",
        }
    }
}

impl std::fmt::Display for UltimateStrengthIndexOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct UltimateStrengthIndexParams {
    pub length: f64,
    pub bar_component: Option<BarComponent>,
    pub quote_component: Option<QuoteComponent>,
    pub trade_component: Option<TradeComponent>,
}

pub type Params = UltimateStrengthIndexParams;

impl Default for UltimateStrengthIndexParams {
    fn default() -> Self {
        Self {
            length: 14.0,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

pub fn default_params() -> UltimateStrengthIndexParams {
    UltimateStrengthIndexParams::default()
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct UltimateStrengthIndexState {
    pub accepted_samples: usize,
    pub previous_close: f64,
    pub next_index: usize,
    pub up_history: [f64; PREAVERAGE_LENGTH],
    pub down_history: [f64; PREAVERAGE_LENGTH],
    pub up_input_1: f64,
    pub up_input_2: f64,
    pub up_output_1: f64,
    pub up_output_2: f64,
    pub down_input_1: f64,
    pub down_input_2: f64,
    pub down_output_1: f64,
    pub down_output_2: f64,
    pub last_output: f64,
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ResolvedUltimateStrengthIndexParams {
    pub length: f64,
}

fn format_number(number: f64) -> String {
    let normalized = if number == 0.0 { 0.0 } else { number };
    format!("{normalized}")
}

pub fn mnemonic(params: &UltimateStrengthIndexParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    let length_text = format_number(params.length);
    format!("ulsi({length_text}{suffix})")
}

pub struct UltimateStrengthIndex {
    line: LineIndicator,
    metadata: Metadata,
    parameters: ResolvedUltimateStrengthIndexParams,
    c1: f64,
    c2: f64,
    c3: f64,
    samples_seen: usize,
    previous_close: f64,
    next_index: usize,
    up_history: [f64; PREAVERAGE_LENGTH],
    down_history: [f64; PREAVERAGE_LENGTH],
    up_input_1: f64,
    up_input_2: f64,
    up_output_1: f64,
    up_output_2: f64,
    down_input_1: f64,
    down_input_2: f64,
    down_output_1: f64,
    down_output_2: f64,
    last_output: f64,
    current_value: f64,
}

impl UltimateStrengthIndex {
    pub fn new(params: &UltimateStrengthIndexParams) -> Result<Self, String> {
        if !params.length.is_finite() || params.length < MIN_LENGTH {
            return Err(
                "invalid ultimate strength index parameters: length must be a finite real >= 1"
                    .to_string(),
            );
        }

        let angle = 2.0_f64.sqrt() * PI / params.length;
        let a1 = (-angle).exp();
        let b1 = 2.0 * a1 * angle.cos();
        let c2 = b1;
        let c3 = -a1 * a1;
        let c1 = (1.0 + c2 - c3) / 4.0;
        if !c1.is_finite() || !c2.is_finite() || !c3.is_finite() {
            return Err(
                "invalid ultimate strength index parameters: length must yield finite smoother coefficients"
                    .to_string(),
            );
        }

        let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);

        let bar_func = bar_component_value(bar_comp);
        let quote_func = quote_component_value(quote_comp);
        let trade_func = trade_component_value(trade_comp);

        let mnemonic_text = mnemonic(params);
        let description_text = format!("Ultimate Strength Index {mnemonic_text}");
        let metadata = build_metadata(
            Identifier::UltimateStrengthIndex,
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
            parameters: ResolvedUltimateStrengthIndexParams {
                length: params.length,
            },
            c1,
            c2,
            c3,
            samples_seen: 0,
            previous_close: 0.0,
            next_index: 0,
            up_history: [0.0; PREAVERAGE_LENGTH],
            down_history: [0.0; PREAVERAGE_LENGTH],
            up_input_1: 0.0,
            up_input_2: 0.0,
            up_output_1: 0.0,
            up_output_2: 0.0,
            down_input_1: 0.0,
            down_input_2: 0.0,
            down_output_1: 0.0,
            down_output_2: 0.0,
            last_output: 0.0,
            current_value: f64::NAN,
        })
    }

    pub fn new_default() -> Result<Self, String> {
        Self::new(&default_params())
    }

    pub fn default_instance() -> Result<Self, String> {
        Self::new_default()
    }

    pub fn reset(&mut self) {
        self.samples_seen = 0;
        self.previous_close = 0.0;
        self.next_index = 0;
        self.up_history = [0.0; PREAVERAGE_LENGTH];
        self.down_history = [0.0; PREAVERAGE_LENGTH];
        self.up_input_1 = 0.0;
        self.up_input_2 = 0.0;
        self.up_output_1 = 0.0;
        self.up_output_2 = 0.0;
        self.down_input_1 = 0.0;
        self.down_input_2 = 0.0;
        self.down_output_1 = 0.0;
        self.down_output_2 = 0.0;
        self.last_output = 0.0;
        self.current_value = f64::NAN;
    }

    pub fn parameters(&self) -> ResolvedUltimateStrengthIndexParams {
        self.parameters
    }

    pub fn length(&self) -> f64 {
        self.parameters.length
    }

    pub fn warmup_bars(&self) -> usize {
        0
    }

    pub fn samples_seen(&self) -> usize {
        self.samples_seen
    }

    pub fn value(&self) -> f64 {
        self.current_value
    }

    pub fn state(&self) -> UltimateStrengthIndexState {
        UltimateStrengthIndexState {
            accepted_samples: self.samples_seen,
            previous_close: self.previous_close,
            next_index: self.next_index,
            up_history: self.up_history,
            down_history: self.down_history,
            up_input_1: self.up_input_1,
            up_input_2: self.up_input_2,
            up_output_1: self.up_output_1,
            up_output_2: self.up_output_2,
            down_input_1: self.down_input_1,
            down_input_2: self.down_input_2,
            down_output_1: self.down_output_1,
            down_output_2: self.down_output_2,
            last_output: self.last_output,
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

        let mut up = 0.0;
        let mut down = 0.0;
        if self.samples_seen > 0 {
            if sample > self.previous_close {
                up = sample - self.previous_close;
            } else if sample < self.previous_close {
                down = self.previous_close - sample;
            }
        }

        if !up.is_finite() || !down.is_finite() {
            return Err("one-bar price difference must be finite".to_string());
        }

        let write_index = self.next_index;
        let mut up_total = 0.0 + up;
        let mut down_total = 0.0 + down;
        for lag in 1..PREAVERAGE_LENGTH {
            let ring_index = (write_index + PREAVERAGE_LENGTH - lag) % PREAVERAGE_LENGTH;
            up_total += self.up_history[ring_index];
            down_total += self.down_history[ring_index];
        }

        if !up_total.is_finite() || !down_total.is_finite() {
            return Err("four-bar strength sum must be finite".to_string());
        }

        let preaverage_divisor = PREAVERAGE_LENGTH as f64;
        let averaged_up = up_total / preaverage_divisor;
        let averaged_down = down_total / preaverage_divisor;

        let (smoothed_up, smoothed_down) = if self.samples_seen < PASSTHROUGH_COUNT {
            (averaged_up, averaged_down)
        } else {
            let next_up = (1.0 - self.c1) * averaged_up
                + (2.0 * self.c1 - self.c2) * self.up_input_1
                - (self.c1 + self.c3) * self.up_input_2
                + self.c2 * self.up_output_1
                + self.c3 * self.up_output_2;
            let next_down = (1.0 - self.c1) * averaged_down
                + (2.0 * self.c1 - self.c2) * self.down_input_1
                - (self.c1 + self.c3) * self.down_input_2
                + self.c2 * self.down_output_1
                + self.c3 * self.down_output_2;
            (next_up, next_down)
        };

        if !smoothed_up.is_finite() || !smoothed_down.is_finite() {
            return Err("indicator arithmetic overflowed".to_string());
        }

        let denominator = smoothed_up + smoothed_down;
        if !denominator.is_finite() {
            return Err("indicator arithmetic overflowed".to_string());
        }

        let mut next_output = self.last_output;
        if denominator != 0.0
            && smoothed_up > MINIMUM_STRENGTH
            && smoothed_down > MINIMUM_STRENGTH
        {
            next_output = (smoothed_up - smoothed_down) / denominator;
            if !next_output.is_finite() {
                return Err("indicator arithmetic overflowed".to_string());
            }
        }

        self.up_history[write_index] = up;
        self.down_history[write_index] = down;
        self.next_index = (write_index + 1) % PREAVERAGE_LENGTH;
        self.up_input_2 = self.up_input_1;
        self.up_input_1 = averaged_up;
        self.up_output_2 = self.up_output_1;
        self.up_output_1 = smoothed_up;
        self.down_input_2 = self.down_input_1;
        self.down_input_1 = averaged_down;
        self.down_output_2 = self.down_output_1;
        self.down_output_1 = smoothed_down;
        self.previous_close = sample;
        self.last_output = next_output;
        self.samples_seen += 1;
        self.current_value = next_output;

        Ok(next_output)
    }

    pub fn update(&mut self, sample: f64) -> f64 {
        self.try_update(sample)
            .unwrap_or_else(|reason| panic!("UltimateStrengthIndex::update failed: {reason}"))
    }
}

impl Indicator for UltimateStrengthIndex {
    fn is_primed(&self) -> bool {
        self.samples_seen >= 1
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
    use crate::indicators::john_ehlers::ultimate_strength_index::testdata as fixtures;
    use crate::indicators::john_ehlers::ultimate_strength_index::testdata::testdata as inputs;

    const FIXTURE_TOLERANCE: f64 = 5e-13;
    const EXACT_TOLERANCE: f64 = 1e-13;

    fn assert_close_or_nan(actual: f64, expected: f64, tolerance: f64, context: &str) {
        if expected.is_nan() {
            assert!(actual.is_nan(), "{context}: expected NaN, got {actual}");
        } else {
            assert!(
                actual.is_finite() && (actual - expected).abs() <= tolerance,
                "{context}: expected {expected}, got {actual} (diff {})",
                (actual - expected).abs()
            );
        }
    }

    #[test]
    fn test_reference_fixtures() {
        let close = inputs::test_input();
        assert_eq!(close.len(), 252);
        let expected_bar_two = (3.315 - 0.440) / (3.315 + 0.440);

        let cases: &[(&str, f64, fn() -> Vec<f64>)] = &[
            ("l1", 1.0, fixtures::expected_l1),
            ("l2", 2.0, fixtures::expected_l2),
            ("l3", 3.0, fixtures::expected_l3),
            ("l4", 4.0, fixtures::expected_l4),
            ("l8", 8.0, fixtures::expected_l8),
            ("l14", 14.0, fixtures::expected_l14),
            ("l20", 20.0, fixtures::expected_l20),
            ("l28", 28.0, fixtures::expected_l28),
            ("l28.5", 28.5, fixtures::expected_l28_5),
            ("l56", 56.0, fixtures::expected_l56),
            ("l112", 112.0, fixtures::expected_l112),
            ("l252", 252.0, fixtures::expected_l252),
        ];

        for (label, length_value, expected_fn) in cases {
            let expected = expected_fn();
            assert_eq!(expected.len(), 252);

            let mut indicator = UltimateStrengthIndex::new(&UltimateStrengthIndexParams {
                length: *length_value,
                ..default_params()
            })
            .unwrap();
            assert_eq!(indicator.warmup_bars(), 0);
            assert!(!indicator.is_primed());
            assert!(indicator.value().is_nan());

            for (bar_index, &price) in close.iter().enumerate() {
                let actual = indicator.update(price);
                assert!(indicator.is_primed());
                assert_eq!(indicator.samples_seen(), bar_index + 1);
                assert!((-1.0..=1.0).contains(&actual));
                if bar_index == 0 || bar_index == 1 {
                    assert_eq!(actual, 0.0, "{label} startup[{bar_index}]");
                } else if bar_index == 2 {
                    assert_close_or_nan(
                        actual,
                        expected_bar_two,
                        EXACT_TOLERANCE,
                        &format!("{label}[2]"),
                    );
                }
                assert_close_or_nan(
                    actual,
                    expected[bar_index],
                    FIXTURE_TOLERANCE,
                    &format!("{label}[{bar_index}]"),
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
        assert_eq!(mnemonic(&default_params()), "ulsi(14)");
        assert_eq!(
            mnemonic(&UltimateStrengthIndexParams {
                length: 28.5,
                ..default_params()
            }),
            "ulsi(28.5)"
        );
        assert_eq!(
            mnemonic(&UltimateStrengthIndexParams {
                length: 28.0,
                bar_component: Some(BarComponent::Median),
                ..default_params()
            }),
            "ulsi(28, hl/2)"
        );
        assert_eq!(
            mnemonic(&UltimateStrengthIndexParams {
                length: 28.0,
                quote_component: Some(QuoteComponent::Bid),
                ..default_params()
            }),
            "ulsi(28, b)"
        );
        assert_eq!(
            mnemonic(&UltimateStrengthIndexParams {
                length: 28.0,
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "ulsi(28, v)"
        );
        assert_eq!(
            mnemonic(&UltimateStrengthIndexParams {
                length: 28.0,
                bar_component: Some(BarComponent::Typical),
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "ulsi(28, hlc/3, v)"
        );
        assert_eq!(
            mnemonic(&UltimateStrengthIndexParams {
                length: 28.0,
                bar_component: Some(BarComponent::Average),
                quote_component: Some(QuoteComponent::Ask),
                trade_component: Some(TradeComponent::Volume),
            }),
            "ulsi(28, ohlc/4, a, v)"
        );

        let indicator = UltimateStrengthIndex::new_default().unwrap();
        assert_eq!(indicator.length(), 14.0);
        assert_eq!(indicator.mnemonic_str(), "ulsi(14)");
        let meta = indicator.metadata();
        assert_eq!(meta.identifier, Identifier::UltimateStrengthIndex);
        assert_eq!(meta.mnemonic, "ulsi(14)");
        assert_eq!(meta.description, "Ultimate Strength Index ulsi(14)");
        assert_eq!(meta.outputs.len(), 1);
        assert_eq!(meta.outputs[0].kind, UltimateStrengthIndexOutput::Value as i32);
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);
        assert_eq!(meta.outputs[0].mnemonic, "ulsi(14)");
        assert_eq!(meta.outputs[0].description, "Ultimate Strength Index ulsi(14)");
        assert_eq!(UltimateStrengthIndexOutput::Value.to_string(), "value");

        let descriptor = descriptor_of(Identifier::UltimateStrengthIndex).unwrap();
        assert_eq!(descriptor.family, "John Ehlers");
        assert_eq!(descriptor.adaptivity, Adaptivity::Static);
        assert_eq!(descriptor.input_requirement, InputRequirement::ScalarInput);
        assert_eq!(descriptor.volume_usage, VolumeUsage::NoVolume);
        assert_eq!(descriptor.outputs.len(), 1);
        assert_eq!(descriptor.outputs[0].role, Role::BoundedOscillator);
        assert_eq!(descriptor.outputs[0].pane, Pane::Own);
        assert_eq!(descriptor.outputs[0].shape, Shape::Scalar);
    }

    #[test]
    fn test_entity_routing() {
        let open = inputs::test_open();
        let high = inputs::test_high();
        let low = inputs::test_low();
        let close = inputs::test_input();

        let mut via_bar = UltimateStrengthIndex::new(&UltimateStrengthIndexParams {
            length: 14.0,
            bar_component: Some(BarComponent::Open),
            ..default_params()
        })
        .unwrap();
        let mut via_scalar = UltimateStrengthIndex::new_default().unwrap();
        let mut via_quote = UltimateStrengthIndex::new_default().unwrap();
        let mut via_trade = UltimateStrengthIndex::new_default().unwrap();

        for bar_index in 0..64 {
            let sample = open[bar_index];
            let timestamp = (bar_index + 1) as i64;
            let bar = Bar::new(
                timestamp,
                sample,
                high[bar_index],
                low[bar_index],
                close[bar_index],
                1000.0,
            );
            let scalar = Scalar::new(timestamp, sample);
            let quote = Quote::new(timestamp, sample - 0.25, sample + 0.25, 10.0, 10.0);
            let trade = Trade::new(timestamp, sample, 25.0);

            let bar_out = via_bar.update_bar(&bar)[0]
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

            assert_close_or_nan(bar_out, scalar_out, EXACT_TOLERANCE, "bar vs scalar");
            assert_close_or_nan(quote_out, scalar_out, EXACT_TOLERANCE, "quote vs scalar");
            assert_close_or_nan(trade_out, scalar_out, EXACT_TOLERANCE, "trade vs scalar");
        }
    }

    #[test]
    fn test_threshold_invariants_nan_inf_overflow_reset_and_validation() {
        let close = inputs::test_input();

        let mut exact_boundary = UltimateStrengthIndex::new_default().unwrap();
        assert_eq!(exact_boundary.update(0.0), 0.0);
        assert_eq!(exact_boundary.update(0.04), 0.0);
        assert_eq!(exact_boundary.update(-0.04), 0.0);

        let mut above_boundary = UltimateStrengthIndex::new_default().unwrap();
        above_boundary.update(0.0);
        above_boundary.update(0.0404);
        assert_close_or_nan(
            above_boundary.update(-0.0396),
            (0.0101 - 0.02) / (0.0101 + 0.02),
            1e-12,
            "above boundary",
        );

        for length_value in [1.0, 2.0, 3.0, 4.0, 8.0, 14.0, 20.0, 28.0, 28.5, 56.0, 112.0, 252.0] {
            let mut const_ind = UltimateStrengthIndex::new(&UltimateStrengthIndexParams {
                length: length_value,
                ..default_params()
            })
            .unwrap();
            let mut rising_ind = UltimateStrengthIndex::new(&UltimateStrengthIndexParams {
                length: length_value,
                ..default_params()
            })
            .unwrap();
            let mut falling_ind = UltimateStrengthIndex::new(&UltimateStrengthIndexParams {
                length: length_value,
                ..default_params()
            })
            .unwrap();
            for step in 0..80 {
                let step_float = step as f64;
                assert_eq!(const_ind.update(50.0), 0.0);
                assert_eq!(rising_ind.update(50.0 + 1.25 * step_float), 0.0);
                assert_eq!(falling_ind.update(500.0 - 1.25 * step_float), 0.0);
            }
        }

        let mut base_ind = UltimateStrengthIndex::new_default().unwrap();
        let mut shifted_ind = UltimateStrengthIndex::new_default().unwrap();
        let mut negated_ind = UltimateStrengthIndex::new_default().unwrap();
        for (bar_index, &price) in close.iter().enumerate() {
            let base_out = base_ind.update(price);
            let shifted_out = shifted_ind.update(price + 500.0);
            let negated_out = negated_ind.update(-price);
            assert_close_or_nan(shifted_out, base_out, 1e-11, &format!("shift[{bar_index}]"));
            assert_close_or_nan(
                negated_out,
                -base_out,
                EXACT_TOLERANCE,
                &format!("negated[{bar_index}]"),
            );
        }

        let mut subject = UltimateStrengthIndex::new_default().unwrap();
        let mut clean = UltimateStrengthIndex::new_default().unwrap();
        for bar_index in 0..40 {
            if bar_index == 0 || bar_index == 2 || bar_index == 12 {
                let before_state = subject.state();
                let nan_out = subject.update(f64::NAN);
                assert!(nan_out.is_nan());
                assert_eq!(subject.state(), before_state);
            }
            assert_close_or_nan(
                subject.update(close[bar_index]),
                clean.update(close[bar_index]),
                EXACT_TOLERANCE,
                &format!("nan skip[{bar_index}]"),
            );
        }

        let snapshot = subject.state();
        assert!(subject.try_update(f64::INFINITY).is_err());
        assert_eq!(subject.state(), snapshot);
        assert!(subject.try_update(f64::NEG_INFINITY).is_err());
        assert_eq!(subject.state(), snapshot);

        let mut diff_overflow = UltimateStrengthIndex::new_default().unwrap();
        diff_overflow.update(1e308);
        let diff_before = diff_overflow.state();
        assert!(diff_overflow.try_update(-1e308).is_err());
        assert_eq!(diff_overflow.state(), diff_before);

        let mut sum_overflow = UltimateStrengthIndex::new_default().unwrap();
        sum_overflow.update(0.0);
        sum_overflow.update(1e308);
        sum_overflow.update(0.0);
        let sum_before = sum_overflow.state();
        assert!(sum_overflow.try_update(1e308).is_err());
        assert_eq!(sum_overflow.state(), sum_before);

        subject.reset();
        let mut fresh = UltimateStrengthIndex::new_default().unwrap();
        assert_eq!(subject.state(), fresh.state());
        assert!(!subject.is_primed());
        assert!(subject.value().is_nan());
        for (bar_index, &price) in close.iter().take(25).enumerate() {
            assert_close_or_nan(
                subject.update(price),
                fresh.update(price),
                EXACT_TOLERANCE,
                &format!("reset[{bar_index}]"),
            );
        }

        for bad in [
            UltimateStrengthIndexParams {
                length: 0.999999,
                ..default_params()
            },
            UltimateStrengthIndexParams {
                length: 0.0,
                ..default_params()
            },
            UltimateStrengthIndexParams {
                length: -5.0,
                ..default_params()
            },
            UltimateStrengthIndexParams {
                length: f64::NAN,
                ..default_params()
            },
            UltimateStrengthIndexParams {
                length: f64::INFINITY,
                ..default_params()
            },
            UltimateStrengthIndexParams {
                length: f64::NEG_INFINITY,
                ..default_params()
            },
        ] {
            assert!(UltimateStrengthIndex::new(&bad).is_err());
        }
    }
}
