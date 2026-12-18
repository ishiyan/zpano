use std::f64::consts::{PI, SQRT_2};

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

const PASSTHROUGH_COUNT: usize = 3;
const MAX_ORDER: usize = 10;
const NUMERIC_OVERFLOW: &str = "Continuation Index arithmetic overflowed";

/// Identifies the scalar Continuation Index output.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum ContinuationIndexOutput {
    /// The continuation value in [-1, 1] after priming.
    Value = 1,
}

/// Parameters for Ehlers' Continuation Index (CONI).
pub struct ContinuationIndexParams {
    /// Stage retention coefficient in [0, 1). Default: 0.8.
    pub gamma: f64,
    /// Number of stages, from 1 to 10. Default: 8.
    pub order: usize,
    /// Positive normalization window and slow filter period. Default: 40.
    pub length: usize,
    /// Bar input. If unset, Close is used and omitted from the mnemonic.
    pub bar_component: Option<BarComponent>,
    /// Quote input. If unset, Mid is used and omitted from the mnemonic.
    pub quote_component: Option<QuoteComponent>,
    /// Trade input. If unset, Price is used and omitted from the mnemonic.
    pub trade_component: Option<TradeComponent>,
}

impl Default for ContinuationIndexParams {
    fn default() -> Self {
        Self {
            gamma: 0.8,
            order: 8,
            length: 40,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Builds the Continuation Index mnemonic.
pub fn mnemonic(params: &ContinuationIndexParams) -> String {
    let gamma = if params.gamma == 0.0 {
        0.0
    } else {
        params.gamma
    };
    let gamma_text = if gamma > 0.0 && gamma < 1e-4 {
        format!("{gamma:e}")
    } else {
        gamma.to_string()
    };
    let suffix = component_triple_mnemonic(
        params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT),
        params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT),
        params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT),
    );
    format!(
        "coni({gamma_text}, {}, {}{suffix})",
        params.order, params.length
    )
}

struct UltimateSmoother {
    c1: f64,
    c2: f64,
    a0: f64,
    price1: f64,
    price2: f64,
    output1: f64,
    output2: f64,
}

impl UltimateSmoother {
    fn new(period: f64) -> Self {
        let angle = SQRT_2 * PI / period;
        let damping = (-angle).exp();
        let c1 = 2.0 * damping * angle.cos();
        let c2 = damping * damping;
        Self {
            c1,
            c2,
            a0: (1.0 + c1 + c2) / 4.0,
            price1: 0.0,
            price2: 0.0,
            output1: 0.0,
            output2: 0.0,
        }
    }

    fn preview(&self, sample: f64, passthrough: bool) -> f64 {
        if passthrough {
            return sample;
        }
        (1.0 - self.a0) * sample
            + (2.0 * self.a0 - self.c1) * self.price1
            + (self.c2 - self.a0) * self.price2
            + self.c1 * self.output1
            - self.c2 * self.output2
    }

    fn commit(&mut self, sample: f64, output: f64) {
        self.price2 = self.price1;
        self.price1 = sample;
        self.output2 = self.output1;
        self.output1 = output;
    }

    fn reset(&mut self) {
        self.price1 = 0.0;
        self.price2 = 0.0;
        self.output1 = 0.0;
        self.output2 = 0.0;
    }
}

fn inverse_fisher(reference: f64) -> f64 {
    let exponent = 2.0 * reference;
    let exponential = exponent.exp();
    if exponential == f64::INFINITY {
        let exponential = (-exponent).exp();
        return (1.0 - exponential) / (1.0 + exponential);
    }
    (exponential - 1.0) / (exponential + 1.0)
}

/// John Ehlers' Continuation Index (CONI, TASC September 2025).
pub struct ContinuationIndex {
    line: LineIndicator,
    metadata: Metadata,
    gamma: f64,
    order: usize,
    fast: UltimateSmoother,
    slow: UltimateSmoother,
    components: [f64; MAX_ORDER],
    differences: Vec<f64>,
    next_slot: usize,
    sample_count: usize,
    reference: f64,
    current_value: f64,
}

impl ContinuationIndex {
    /// Constructs a Continuation Index from validated parameters.
    pub fn new(params: &ContinuationIndexParams) -> Result<Self, String> {
        if !(0.0..1.0).contains(&params.gamma) {
            return Err("gamma must be finite and in [0, 1)".into());
        }
        if !(1..=MAX_ORDER).contains(&params.order) {
            return Err(format!("order must be an integer from 1 to {MAX_ORDER}"));
        }
        if params.length == 0 {
            return Err("length must be a positive integer".into());
        }

        let mut differences = Vec::new();
        differences
            .try_reserve_exact(params.length)
            .map_err(|error| format!("cannot allocate Continuation Index window: {error}"))?;
        differences.resize(params.length, 0.0);

        let text = mnemonic(params);
        let description = format!("Continuation Index (CONI) {text}");
        let metadata = build_metadata(
            Identifier::ContinuationIndex,
            &text,
            &description,
            &[OutputText {
                mnemonic: text.clone(),
                description: description.clone(),
            }],
        );
        let line = LineIndicator::new(
            text,
            description,
            bar_component_value(params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT)),
            quote_component_value(params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT)),
            trade_component_value(params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT)),
        );

        Ok(Self {
            line,
            metadata,
            gamma: params.gamma,
            order: params.order,
            fast: UltimateSmoother::new(params.length as f64 / 2.0),
            slow: UltimateSmoother::new(params.length as f64),
            components: [0.0; MAX_ORDER],
            differences,
            next_slot: 0,
            sample_count: 0,
            reference: 0.0,
            current_value: f64::NAN,
        })
    }

    /// Clears the streaming state while preserving configuration.
    pub fn reset(&mut self) {
        self.fast.reset();
        self.slow.reset();
        self.components.fill(0.0);
        self.differences.fill(0.0);
        self.next_slot = 0;
        self.sample_count = 0;
        self.reference = 0.0;
        self.current_value = f64::NAN;
    }

    /// Number of initial accepted samples that produce NaN.
    pub fn warmup_bars(&self) -> usize {
        self.differences.len() - 1
    }

    /// Latest value from an accepted sample, initially NaN.
    pub fn value(&self) -> f64 {
        self.current_value
    }

    /// Consumes one finite observation or returns NaN for a missing sample.
    pub fn try_update(&mut self, sample: f64) -> Result<f64, String> {
        if sample.is_nan() {
            return Ok(f64::NAN);
        }
        if sample.is_infinite() {
            return Err("sample must be finite or NaN".into());
        }

        let passthrough = self.sample_count < PASSTHROUGH_COUNT;
        let fast = self.fast.preview(sample, passthrough);
        let slow = self.slow.preview(sample, passthrough);
        let mut components = [0.0; MAX_ORDER];
        components[0] = slow;
        let mut sum = slow;
        for (i, current) in components.iter_mut().enumerate().take(self.order).skip(1) {
            let previous = self.components[i - 1];
            let component = -self.gamma * previous + previous + self.gamma * self.components[i];
            *current = component;
            sum += component;
        }
        let difference = fast - sum / self.order as f64;
        if !difference.is_finite() {
            return Err(NUMERIC_OVERFLOW.into());
        }

        let magnitude = difference.abs();
        let mut reference = self.reference;
        let mut value = f64::NAN;
        let length = self.differences.len();
        if self.sample_count >= length - 1 {
            // Preview the ring with today's magnitude in place of the oldest entry.
            sum = magnitude;
            let mut index = self.next_slot;
            for _ in 1..length {
                if index == 0 {
                    index = length;
                }
                index -= 1;
                sum += self.differences[index];
            }
            let normalizer = sum / length as f64;
            if !normalizer.is_finite() {
                return Err(NUMERIC_OVERFLOW.into());
            }
            if normalizer != 0.0 {
                reference = 2.0 * difference / normalizer;
                if !reference.is_finite() {
                    return Err(NUMERIC_OVERFLOW.into());
                }
            }
            value = inverse_fisher(reference);
        }

        self.fast.commit(sample, fast);
        self.slow.commit(sample, slow);
        self.components = components;
        self.differences[self.next_slot] = magnitude;
        self.next_slot = (self.next_slot + 1) % length;
        if self.sample_count < length.max(PASSTHROUGH_COUNT) {
            self.sample_count += 1;
        }
        self.reference = reference;
        self.current_value = value;
        Ok(value)
    }

    /// Consumes the next sample, panicking on an invalid sample or numeric overflow.
    pub fn update(&mut self, sample: f64) -> f64 {
        self.try_update(sample)
            .unwrap_or_else(|reason| panic!("ContinuationIndex::update failed: {reason}"))
    }
}

impl Indicator for ContinuationIndex {
    fn is_primed(&self) -> bool {
        self.sample_count >= self.differences.len()
    }

    fn metadata(&self) -> Metadata {
        self.metadata.clone()
    }

    fn update_scalar(&mut self, sample: &Scalar) -> Output {
        let value = self.update(sample.value);
        vec![Box::new(Scalar::new(sample.time, value))]
    }

    fn update_bar(&mut self, sample: &Bar) -> Output {
        let value = (self.line.bar_func)(sample);
        self.update_scalar(&Scalar::new(sample.time, value))
    }

    fn update_quote(&mut self, sample: &Quote) -> Output {
        let value = (self.line.quote_func)(sample);
        self.update_scalar(&Scalar::new(sample.time, value))
    }

    fn update_trade(&mut self, sample: &Trade) -> Output {
        let value = (self.line.trade_func)(sample);
        self.update_scalar(&Scalar::new(sample.time, value))
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::indicators::core::descriptor::descriptor_of;
    use crate::indicators::core::outputs::shape::Shape;
    use crate::indicators::core::pane::Pane;
    use crate::indicators::core::role::Role;
    use crate::indicators::factory::factory::create_indicator;
    use crate::indicators::john_ehlers::continuation_index::testdata as data;
    use data::testdata::{test_high, test_input, test_low, test_open};

    fn assert_value(actual: f64, expected: f64, index: usize) {
        if expected.is_nan() {
            assert!(actual.is_nan(), "bar {index}: got {actual}, want NaN");
        } else {
            let tolerance = 1e-13_f64.max(5e-13 * expected.abs());
            assert!(
                (actual - expected).abs() <= tolerance,
                "bar {index}: got {actual:.17}, want {expected:.17}"
            );
        }
    }

    #[test]
    fn matches_all_reference_fixtures() {
        let cases = [
            (0.8, 8, 40, data::expected_g0_8_o8_l40()),
            (0.8, 8, 20, data::expected_g0_8_o8_l20()),
            (0.8, 8, 60, data::expected_g0_8_o8_l60()),
            (0.8, 8, 21, data::expected_g0_8_o8_l21()),
            (0.8, 8, 2, data::expected_g0_8_o8_l2()),
            (0.8, 8, 252, data::expected_g0_8_o8_l252()),
            (0.0, 8, 40, data::expected_g0_o8_l40()),
            (0.4, 8, 40, data::expected_g0_4_o8_l40()),
            (0.95, 8, 40, data::expected_g0_95_o8_l40()),
            (0.999, 8, 40, data::expected_g0_999_o8_l40()),
            (0.8, 1, 40, data::expected_g0_8_o1_l40()),
            (0.8, 2, 40, data::expected_g0_8_o2_l40()),
            (0.8, 4, 40, data::expected_g0_8_o4_l40()),
            (0.8, 10, 40, data::expected_g0_8_o10_l40()),
            (0.0, 1, 40, data::expected_g0_o1_l40()),
            (0.4, 4, 20, data::expected_g0_4_o4_l20()),
        ];
        let input = test_input();
        for (gamma, order, length, expected) in cases {
            let mut subject = ContinuationIndex::new(&ContinuationIndexParams {
                gamma,
                order,
                length,
                ..Default::default()
            })
            .unwrap();
            assert!(!subject.is_primed());
            assert!(subject.value().is_nan());
            assert_eq!(subject.warmup_bars(), length - 1);
            assert_eq!(input.len(), expected.len());
            for (i, (&sample, want)) in input.iter().zip(expected).enumerate() {
                let primed = i >= length - 1;
                let actual = subject.update(sample);
                assert_eq!(subject.is_primed(), primed, "bar {i}");
                assert_eq!(want.is_nan(), !primed, "bar {i}");
                assert_value(actual, want, i);
                assert_value(subject.value(), actual, i);
            }
        }
    }

    #[test]
    fn skips_nan_rejects_infinities_and_replays_after_reset() {
        let mut subject = ContinuationIndex::new(&Default::default()).unwrap();
        let input = test_input();
        let expected = data::expected_g0_8_o8_l40();
        for _ in 0..2 {
            for (i, (&sample, &want)) in input.iter().zip(&expected).enumerate() {
                let before = subject.value();
                let primed = subject.is_primed();
                assert!(subject.try_update(f64::NAN).unwrap().is_nan());
                assert!(subject.try_update(f64::INFINITY).is_err());
                assert!(subject.try_update(f64::NEG_INFINITY).is_err());
                assert_value(subject.value(), before, i);
                assert_eq!(subject.is_primed(), primed, "bar {i}");
                assert_value(subject.update(sample), want, i);
            }
            subject.reset();
            assert!(!subject.is_primed());
            assert!(subject.value().is_nan());
        }
    }

    #[test]
    fn length_one_zero_denominator_and_overflow() {
        let params = ContinuationIndexParams {
            gamma: 0.0,
            order: 2,
            length: 1,
            ..Default::default()
        };
        let mut subject = ContinuationIndex::new(&params).unwrap();
        let first = subject.update(1.0);
        assert!(subject.is_primed());
        assert!(first > 0.0);
        assert_eq!(subject.update(1.0), first);

        subject.reset();
        let mut control = ContinuationIndex::new(&params).unwrap();
        let large = subject.update(1e308);
        assert_eq!(large, control.update(1e308));
        assert!(subject.try_update(1e308).is_err());
        assert_eq!(subject.value(), large);
        assert_eq!(subject.update(0.0), control.update(0.0));

        for expected in [1.0, -1.0] {
            let mut saturation = ContinuationIndex::new(&ContinuationIndexParams {
                length: 252,
                ..Default::default()
            })
            .unwrap();
            for _ in 0..251 {
                assert!(saturation.update(0.0).is_nan());
            }
            assert_eq!(saturation.update(expected * 100.0), expected);
        }
    }

    #[test]
    fn routes_entity_inputs_and_preserves_timestamps() {
        let mut bar_open = ContinuationIndex::new(&ContinuationIndexParams {
            bar_component: Some(BarComponent::Open),
            ..Default::default()
        })
        .unwrap();
        let mut scalar = ContinuationIndex::new(&Default::default()).unwrap();
        let mut quote_mid = ContinuationIndex::new(&Default::default()).unwrap();
        let mut trade_price = ContinuationIndex::new(&Default::default()).unwrap();
        let mut bar_close = ContinuationIndex::new(&Default::default()).unwrap();
        let high = test_high();
        let low = test_low();
        let close = test_input();
        let expected = data::expected_g0_8_o8_l40();
        for (i, sample) in test_open().into_iter().enumerate() {
            let time = i as i64;
            let bar = Bar::new(time, sample, high[i], low[i], close[i], 1000.0);
            let scalar_output = scalar.update_scalar(&Scalar::new(time, sample));
            let scalar_output = scalar_output[0].downcast_ref::<Scalar>().unwrap();
            let outputs = [
                bar_open.update_bar(&bar),
                quote_mid.update_quote(&Quote::new(time, sample - 1.0, sample + 1.0, 10.0, 10.0)),
                trade_price.update_trade(&Trade::new(time, sample, 10.0)),
            ];
            assert_eq!(scalar_output.time, time);
            for output in outputs {
                assert_eq!(output.len(), 1);
                let result = output[0].downcast_ref::<Scalar>().unwrap();
                assert_eq!(result.time, time);
                assert_value(result.value, scalar_output.value, i);
            }
            let close_output = bar_close.update_bar(&bar);
            assert_value(
                close_output[0].downcast_ref::<Scalar>().unwrap().value,
                expected[i],
                i,
            );
        }
    }

    #[test]
    fn builds_component_mnemonics_and_scalar_metadata() {
        let bar = Some(BarComponent::Open);
        let quote = Some(QuoteComponent::Bid);
        let trade = Some(TradeComponent::Volume);
        for (bar_component, quote_component, trade_component, suffix) in [
            (None, None, None, ""),
            (bar, None, None, ", o"),
            (None, quote, None, ", b"),
            (None, None, trade, ", v"),
            (bar, quote, None, ", o, b"),
            (bar, None, trade, ", o, v"),
            (None, quote, trade, ", b, v"),
        ] {
            let params = ContinuationIndexParams {
                bar_component,
                quote_component,
                trade_component,
                ..Default::default()
            };
            let expected = format!("coni(0.8, 8, 40{suffix})");
            assert_eq!(mnemonic(&params), expected);
            let metadata = ContinuationIndex::new(&params).unwrap().metadata();
            assert_eq!(metadata.identifier, Identifier::ContinuationIndex);
            assert_eq!(metadata.mnemonic, expected);
            assert_eq!(
                metadata.description,
                format!("Continuation Index (CONI) {expected}")
            );
            assert_eq!(metadata.outputs.len(), 1);
            assert_eq!(
                metadata.outputs[0].kind,
                ContinuationIndexOutput::Value as i32
            );
            assert_eq!(metadata.outputs[0].shape, Shape::Scalar);
            assert_eq!(metadata.outputs[0].mnemonic, expected);
        }
        let descriptor = descriptor_of(Identifier::ContinuationIndex).unwrap();
        assert_eq!(descriptor.outputs[0].role, Role::BoundedOscillator);
        assert_eq!(descriptor.outputs[0].pane, Pane::Own);
    }

    #[test]
    fn factory_defaults_overrides_and_validation() {
        let identifier = Identifier::ContinuationIndex;
        assert_eq!(Identifier::from_str("continuationIndex"), Some(identifier));
        assert_eq!(identifier.as_str(), "continuationIndex");
        for (params, expected) in [
            ("{}", "coni(0.8, 8, 40)"),
            (
                r#"{"gamma":0,"length":1,"barComponent":0}"#,
                "coni(0, 8, 1, o)",
            ),
        ] {
            let subject = create_indicator(identifier, params).unwrap();
            assert_eq!(subject.metadata().mnemonic, expected);
        }
        for invalid in [
            r#"{"gamma":-0.1}"#,
            r#"{"gamma":1}"#,
            r#"{"gamma":false}"#,
            r#"{"gamma":null}"#,
            r#"{"order":0}"#,
            r#"{"order":11}"#,
            r#"{"order":1.5}"#,
            r#"{"order":true}"#,
            r#"{"length":0}"#,
            r#"{"length":-1}"#,
            r#"{"length":1.5}"#,
            r#"{"length":true}"#,
            r#"{"barComponent":99}"#,
        ] {
            assert!(
                create_indicator(identifier, invalid).is_err(),
                "accepted {invalid}"
            );
        }
        for gamma in [f64::INFINITY, f64::NAN] {
            assert!(ContinuationIndex::new(&ContinuationIndexParams {
                gamma,
                ..Default::default()
            })
            .is_err());
        }
    }
}
