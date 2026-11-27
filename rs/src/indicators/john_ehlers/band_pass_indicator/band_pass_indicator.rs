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
use crate::indicators::core::metadata::Metadata;

const TWO_PI: f64 = 2.0 * PI;
const AGC_DECAY: f64 = 0.991;
const PRIME_COUNT: usize = 4;

/// Describes the outputs of Ehlers' `BandPassIndicator`.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum BandPassIndicatorOutput {
    /// AGC-normalized band-pass resonator signal.
    Signal = 1,
    /// High-passed leading trigger derived from the normalized signal.
    Trigger = 2,
}

pub type OutputKind = BandPassIndicatorOutput;

impl BandPassIndicatorOutput {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Signal => "signal",
            Self::Trigger => "trigger",
        }
    }
}

impl std::fmt::Display for BandPassIndicatorOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

/// Parameters to create a `BandPassIndicator` instance.
///
/// Defaults correspond to Ehlers' Cycle Analytics for Traders Listing 5-1 settings.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct BandPassIndicatorParams {
    /// Center cycle period in bars (`>= 6.0`). Default is `20.0`.
    pub period: f64,
    /// Fractional passband width satisfying `0.0 < bandwidth < period / 6.0`. Default is `0.3`.
    pub bandwidth: f64,
    /// Bar component to extract (`None` defaults to `Close` and is omitted from the mnemonic).
    pub bar_component: Option<BarComponent>,
    /// Quote component to extract (`None` defaults to `Mid` and is omitted from the mnemonic).
    pub quote_component: Option<QuoteComponent>,
    /// Trade component to extract (`None` defaults to `Price` and is omitted from the mnemonic).
    pub trade_component: Option<TradeComponent>,
}

pub type Params = BandPassIndicatorParams;

impl Default for BandPassIndicatorParams {
    fn default() -> Self {
        Self {
            period: 20.0,
            bandwidth: 0.3,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Returns default Ehlers Listing 5-1 parameters.
pub fn default_params() -> BandPassIndicatorParams {
    BandPassIndicatorParams::default()
}

/// Formats a float parameter cleanly for mnemonics without `-0`.
pub fn format_number(value: f64) -> String {
    let normalized = if value == 0.0 { 0.0 } else { value };
    format!("{normalized}")
}

fn format_mnemonic(prefix: &str, params: &BandPassIndicatorParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let comp_suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    let period_text = format_number(params.period);
    let bandwidth_text = format_number(params.bandwidth);
    format!("{prefix}({period_text}, {bandwidth_text}{comp_suffix})")
}

/// Builds the primary signal mnemonic for `BandPassIndicator`.
pub fn mnemonic(params: &BandPassIndicatorParams) -> String {
    format_mnemonic("bpi", params)
}

/// Builds the trigger mnemonic for `BandPassIndicator`.
pub fn trigger_mnemonic(params: &BandPassIndicatorParams) -> String {
    format_mnemonic("bpi-trig", params)
}

/// AGC-normalized band-pass signal and high-passed trigger per observation.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct BandPassOutput {
    pub signal: f64,
    pub trigger: f64,
}

/// Immutable snapshot of committed internal Band-Pass Indicator state.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct BandPassState {
    pub accepted_samples: usize,
    pub high_pass: f64,
    pub band_pass: f64,
    pub peak: f64,
    pub signal: f64,
    pub trigger: f64,
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ResolvedParams {
    pub period: f64,
    pub bandwidth: f64,
}

fn high_pass_alpha(angle: f64) -> Result<f64, String> {
    let cosine = angle.cos();
    let value = (cosine + angle.sin() - 1.0) / cosine;
    if !(value > 0.0 && value < 2.0) {
        return Err("period must yield a resolvable stable high-pass pole".to_string());
    }
    Ok(value)
}

/// Ehlers' Band-Pass Indicator (Cycle Analytics for Traders, Chapter 5, Listing 5-1).
pub struct BandPassIndicator {
    resolved: ResolvedParams,
    front_gain: f64,
    front_pole: f64,
    trigger_gain: f64,
    trigger_pole: f64,
    beta: f64,
    bp_alpha: f64,
    metadata: Metadata,
    sample_count: usize,
    price_previous: f64,
    hp_previous: f64,
    hp_older: f64,
    bp_previous: f64,
    bp_older: f64,
    peak: f64,
    signal_state: f64,
    trigger_state: f64,
    last_output: BandPassOutput,
    bar_func: fn(&Bar) -> f64,
    quote_func: fn(&Quote) -> f64,
    trade_func: fn(&Trade) -> f64,
}

impl BandPassIndicator {
    /// Creates a new `BandPassIndicator` with the supplied parameters.
    pub fn new(params: &BandPassIndicatorParams) -> Result<Self, String> {
        const INVALID: &str = "invalid band-pass indicator parameters";

        if !params.period.is_finite() || params.period < 6.0 {
            return Err(format!("{INVALID}: period must be a finite real >= 6"));
        }
        if !params.bandwidth.is_finite()
            || !(params.bandwidth > 0.0 && params.bandwidth < params.period / 6.0)
        {
            return Err(format!(
                "{INVALID}: bandwidth must satisfy 0 < bandwidth < period/6"
            ));
        }

        let front_alpha = high_pass_alpha(TWO_PI * 0.25 * params.bandwidth / params.period)
            .map_err(|err| format!("{INVALID}: {err}"))?;
        let trigger_alpha = high_pass_alpha(TWO_PI * 1.5 * params.bandwidth / params.period)
            .map_err(|err| format!("{INVALID}: {err}"))?;
        let front_gain = 1.0 + front_alpha / 2.0;
        let front_pole = 1.0 - front_alpha;
        let trigger_gain = 1.0 + trigger_alpha / 2.0;
        let trigger_pole = 1.0 - trigger_alpha;
        let beta = (TWO_PI / params.period).cos();
        let gamma = 1.0 / (TWO_PI * params.bandwidth / params.period).cos();
        let bp_alpha = gamma - (gamma * gamma - 1.0).sqrt();
        if !(bp_alpha > 0.0
            && bp_alpha < 1.0
            && front_pole.abs() < 1.0
            && trigger_pole.abs() < 1.0)
        {
            return Err(format!(
                "{INVALID}: parameters must yield resolvable stable filter poles"
            ));
        }

        let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);

        let mnemonic_text = mnemonic(params);
        let description_text = format!("Band-pass indicator {mnemonic_text}");
        let mnemonic_trig = trigger_mnemonic(params);
        let description_trig = format!("Band-pass indicator trigger {mnemonic_trig}");

        let metadata = build_metadata(
            Identifier::BandPassIndicator,
            &mnemonic_text,
            &description_text,
            &[
                OutputText {
                    mnemonic: mnemonic_text.clone(),
                    description: description_text.clone(),
                },
                OutputText {
                    mnemonic: mnemonic_trig,
                    description: description_trig,
                },
            ],
        );

        Ok(Self {
            resolved: ResolvedParams {
                period: params.period,
                bandwidth: params.bandwidth,
            },
            front_gain,
            front_pole,
            trigger_gain,
            trigger_pole,
            beta,
            bp_alpha,
            metadata,
            sample_count: 0,
            price_previous: 0.0,
            hp_previous: 0.0,
            hp_older: 0.0,
            bp_previous: 0.0,
            bp_older: 0.0,
            peak: 0.0,
            signal_state: 0.0,
            trigger_state: 0.0,
            last_output: BandPassOutput {
                signal: f64::NAN,
                trigger: f64::NAN,
            },
            bar_func: bar_component_value(bar_comp),
            quote_func: quote_component_value(quote_comp),
            trade_func: trade_component_value(trade_comp),
        })
    }

    /// Creates a new `BandPassIndicator` with default Ehlers Listing 5-1 parameters.
    pub fn new_default() -> Result<Self, String> {
        Self::new(&default_params())
    }

    /// Resets streaming filter, AGC, and trigger state while preserving parameters.
    pub fn reset(&mut self) {
        self.sample_count = 0;
        self.price_previous = 0.0;
        self.hp_previous = 0.0;
        self.hp_older = 0.0;
        self.bp_previous = 0.0;
        self.bp_older = 0.0;
        self.peak = 0.0;
        self.signal_state = 0.0;
        self.trigger_state = 0.0;
        self.last_output = BandPassOutput {
            signal: f64::NAN,
            trigger: f64::NAN,
        };
    }

    pub fn parameters(&self) -> ResolvedParams {
        self.resolved
    }

    pub fn period(&self) -> f64 {
        self.resolved.period
    }

    pub fn bandwidth(&self) -> f64 {
        self.resolved.bandwidth
    }

    pub fn warmup_bars(&self) -> usize {
        PRIME_COUNT - 1
    }

    pub fn samples_seen(&self) -> usize {
        self.sample_count
    }

    pub fn signal(&self) -> f64 {
        self.last_output.signal
    }

    pub fn trigger(&self) -> f64 {
        self.last_output.trigger
    }

    pub fn output(&self) -> BandPassOutput {
        self.last_output
    }

    pub fn state(&self) -> BandPassState {
        BandPassState {
            accepted_samples: self.sample_count,
            high_pass: self.hp_previous,
            band_pass: self.bp_previous,
            peak: self.peak,
            signal: self.signal_state,
            trigger: self.trigger_state,
        }
    }

    /// Feeds one scalar observation and returns `BandPassOutput` or an error on invalid/overflowing input.
    pub fn try_update(&mut self, sample: f64) -> Result<BandPassOutput, String> {
        if sample.is_infinite() {
            return Err("input must be finite or NaN (missing sample)".to_string());
        }
        if sample.is_nan() {
            return Ok(BandPassOutput {
                signal: f64::NAN,
                trigger: f64::NAN,
            });
        }

        let high_pass =
            self.front_gain * (sample - self.price_previous) + self.front_pole * self.hp_previous;
        let alpha = self.bp_alpha;
        let mut band_pass = 0.5 * (1.0 - alpha) * (high_pass - self.hp_older)
            + self.beta * (1.0 + alpha) * self.bp_previous
            - alpha * self.bp_older;
        if self.sample_count < 2 {
            band_pass = 0.0;
        }

        let mut next_peak = AGC_DECAY * self.peak;
        if band_pass.abs() > next_peak {
            next_peak = band_pass.abs();
        }
        let next_signal = if next_peak != 0.0 {
            band_pass / next_peak
        } else {
            self.signal_state
        };
        let next_trigger = self.trigger_gain * (next_signal - self.signal_state)
            + self.trigger_pole * self.trigger_state;

        if !high_pass.is_finite()
            || !band_pass.is_finite()
            || !next_peak.is_finite()
            || !next_signal.is_finite()
            || !next_trigger.is_finite()
        {
            return Err("indicator arithmetic overflowed".to_string());
        }

        self.price_previous = sample;
        self.hp_older = self.hp_previous;
        self.hp_previous = high_pass;
        self.bp_older = self.bp_previous;
        self.bp_previous = band_pass;
        self.peak = next_peak;
        self.signal_state = next_signal;
        self.trigger_state = next_trigger;
        self.sample_count += 1;

        let computed = if self.sample_count >= PRIME_COUNT {
            BandPassOutput {
                signal: next_signal,
                trigger: next_trigger,
            }
        } else {
            BandPassOutput {
                signal: f64::NAN,
                trigger: f64::NAN,
            }
        };
        self.last_output = computed;
        Ok(computed)
    }

    /// Updates the indicator with one scalar observation, panicking on non-NaN invalid input.
    pub fn update(&mut self, sample: f64) -> BandPassOutput {
        self.try_update(sample)
            .unwrap_or_else(|err| panic!("BandPassIndicator::update failed: {err}"))
    }

    fn wrap_entity(time: i64, output_value: BandPassOutput) -> Output {
        vec![
            Box::new(Scalar::new(time, output_value.signal)),
            Box::new(Scalar::new(time, output_value.trigger)),
        ]
    }
}

impl Indicator for BandPassIndicator {
    fn is_primed(&self) -> bool {
        self.sample_count >= PRIME_COUNT
    }

    fn metadata(&self) -> Metadata {
        self.metadata.clone()
    }

    fn update_scalar(&mut self, sample: &Scalar) -> Output {
        let output_value = self.update(sample.value);
        Self::wrap_entity(sample.time, output_value)
    }

    fn update_bar(&mut self, sample: &Bar) -> Output {
        let price = (self.bar_func)(sample);
        let output_value = self.update(price);
        Self::wrap_entity(sample.time, output_value)
    }

    fn update_quote(&mut self, sample: &Quote) -> Output {
        let price = (self.quote_func)(sample);
        let output_value = self.update(price);
        Self::wrap_entity(sample.time, output_value)
    }

    fn update_trade(&mut self, sample: &Trade) -> Output {
        let price = (self.trade_func)(sample);
        let output_value = self.update(price);
        Self::wrap_entity(sample.time, output_value)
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
    use crate::indicators::john_ehlers::band_pass_indicator::testdata as fixtures;
    use crate::indicators::john_ehlers::band_pass_indicator::testdata::testdata as inputs;

    const FIXTURE_TOLERANCE: f64 = 5e-13;
    const EXACT_TOLERANCE: f64 = 1e-14;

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

        let cases: &[(&str, BandPassIndicatorParams, fn() -> Vec<f64>, fn() -> Vec<f64>)] = &[
            (
                "P20_B0_3",
                BandPassIndicatorParams { period: 20.0, bandwidth: 0.3, ..default_params() },
                fixtures::expected_p20_b0_3_signal,
                fixtures::expected_p20_b0_3_trigger,
            ),
            (
                "P10_B0_3",
                BandPassIndicatorParams { period: 10.0, bandwidth: 0.3, ..default_params() },
                fixtures::expected_p10_b0_3_signal,
                fixtures::expected_p10_b0_3_trigger,
            ),
            (
                "P40_B0_3",
                BandPassIndicatorParams { period: 40.0, bandwidth: 0.3, ..default_params() },
                fixtures::expected_p40_b0_3_signal,
                fixtures::expected_p40_b0_3_trigger,
            ),
            (
                "P60_B0_3",
                BandPassIndicatorParams { period: 60.0, bandwidth: 0.3, ..default_params() },
                fixtures::expected_p60_b0_3_signal,
                fixtures::expected_p60_b0_3_trigger,
            ),
            (
                "P20_B0_1",
                BandPassIndicatorParams { period: 20.0, bandwidth: 0.1, ..default_params() },
                fixtures::expected_p20_b0_1_signal,
                fixtures::expected_p20_b0_1_trigger,
            ),
            (
                "P20_B0_7",
                BandPassIndicatorParams { period: 20.0, bandwidth: 0.7, ..default_params() },
                fixtures::expected_p20_b0_7_signal,
                fixtures::expected_p20_b0_7_trigger,
            ),
            (
                "P20_5_B0_3",
                BandPassIndicatorParams { period: 20.5, bandwidth: 0.3, ..default_params() },
                fixtures::expected_p20_5_b0_3_signal,
                fixtures::expected_p20_5_b0_3_trigger,
            ),
            (
                "P10_B0_7",
                BandPassIndicatorParams { period: 10.0, bandwidth: 0.7, ..default_params() },
                fixtures::expected_p10_b0_7_signal,
                fixtures::expected_p10_b0_7_trigger,
            ),
            (
                "P6_B0_3",
                BandPassIndicatorParams { period: 6.0, bandwidth: 0.3, ..default_params() },
                fixtures::expected_p6_b0_3_signal,
                fixtures::expected_p6_b0_3_trigger,
            ),
            (
                "P6_B0_7",
                BandPassIndicatorParams { period: 6.0, bandwidth: 0.7, ..default_params() },
                fixtures::expected_p6_b0_7_signal,
                fixtures::expected_p6_b0_7_trigger,
            ),
            (
                "P100_B0_3",
                BandPassIndicatorParams { period: 100.0, bandwidth: 0.3, ..default_params() },
                fixtures::expected_p100_b0_3_signal,
                fixtures::expected_p100_b0_3_trigger,
            ),
            (
                "P252_B0_3",
                BandPassIndicatorParams { period: 252.0, bandwidth: 0.3, ..default_params() },
                fixtures::expected_p252_b0_3_signal,
                fixtures::expected_p252_b0_3_trigger,
            ),
        ];

        for (name, params, signal_fn, trigger_fn) in cases {
            let expected_signal = signal_fn();
            let expected_trigger = trigger_fn();
            let mut indicator = BandPassIndicator::new(params).unwrap();
            assert_eq!(indicator.warmup_bars(), 3);
            for (bar_index, &price) in close.iter().enumerate() {
                let computed = indicator.update(price);
                assert_close_or_nan(
                    computed.signal,
                    expected_signal[bar_index],
                    FIXTURE_TOLERANCE,
                    &format!("{name} signal[{bar_index}]"),
                );
                assert_close_or_nan(
                    computed.trigger,
                    expected_trigger[bar_index],
                    FIXTURE_TOLERANCE,
                    &format!("{name} trigger[{bar_index}]"),
                );
                assert_close_or_nan(
                    indicator.signal(),
                    expected_signal[bar_index],
                    FIXTURE_TOLERANCE,
                    &format!("{name} getter signal[{bar_index}]"),
                );
                assert_close_or_nan(
                    indicator.trigger(),
                    expected_trigger[bar_index],
                    FIXTURE_TOLERANCE,
                    &format!("{name} getter trigger[{bar_index}]"),
                );
            }
        }
    }

    #[test]
    fn test_mnemonics_metadata_and_descriptor() {
        assert_eq!(format_number(-0.0), "0");
        assert_eq!(mnemonic(&default_params()), "bpi(20, 0.3)");
        assert_eq!(trigger_mnemonic(&default_params()), "bpi-trig(20, 0.3)");
        assert_eq!(
            mnemonic(&BandPassIndicatorParams {
                bar_component: Some(DEFAULT_BAR_COMPONENT),
                quote_component: Some(DEFAULT_QUOTE_COMPONENT),
                trade_component: Some(DEFAULT_TRADE_COMPONENT),
                ..default_params()
            }),
            "bpi(20, 0.3)"
        );
        assert_eq!(
            mnemonic(&BandPassIndicatorParams {
                period: 20.5,
                bandwidth: 0.7,
                ..default_params()
            }),
            "bpi(20.5, 0.7)"
        );
        assert_eq!(
            mnemonic(&BandPassIndicatorParams {
                period: 10.0,
                bandwidth: 0.3,
                bar_component: Some(BarComponent::Median),
                ..default_params()
            }),
            "bpi(10, 0.3, hl/2)"
        );
        assert_eq!(
            mnemonic(&BandPassIndicatorParams {
                period: 10.0,
                bandwidth: 0.3,
                quote_component: Some(QuoteComponent::Bid),
                ..default_params()
            }),
            "bpi(10, 0.3, b)"
        );
        assert_eq!(
            mnemonic(&BandPassIndicatorParams {
                period: 10.0,
                bandwidth: 0.3,
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "bpi(10, 0.3, v)"
        );
        assert_eq!(
            mnemonic(&BandPassIndicatorParams {
                period: 10.0,
                bandwidth: 0.3,
                bar_component: Some(BarComponent::Typical),
                quote_component: Some(QuoteComponent::Ask),
                ..default_params()
            }),
            "bpi(10, 0.3, hlc/3, a)"
        );
        assert_eq!(
            mnemonic(&BandPassIndicatorParams {
                period: 10.0,
                bandwidth: 0.3,
                bar_component: Some(BarComponent::Open),
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "bpi(10, 0.3, o, v)"
        );
        assert_eq!(
            mnemonic(&BandPassIndicatorParams {
                period: 10.0,
                bandwidth: 0.3,
                quote_component: Some(QuoteComponent::SpreadBp),
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "bpi(10, 0.3, spread bp, v)"
        );
        assert_eq!(
            trigger_mnemonic(&BandPassIndicatorParams {
                period: 20.5,
                bandwidth: 0.3,
                bar_component: Some(BarComponent::Weighted),
                quote_component: Some(QuoteComponent::WeightedMid),
                trade_component: Some(TradeComponent::Volume),
            }),
            "bpi-trig(20.5, 0.3, hlcc/4, (bas+abs)/(bs+as), v)"
        );

        let indicator = BandPassIndicator::new_default().unwrap();
        let meta = indicator.metadata();
        assert_eq!(meta.identifier, Identifier::BandPassIndicator);
        assert_eq!(meta.mnemonic, "bpi(20, 0.3)");
        assert_eq!(meta.description, "Band-pass indicator bpi(20, 0.3)");
        assert_eq!(meta.outputs.len(), 2);
        assert_eq!(meta.outputs[0].kind, BandPassIndicatorOutput::Signal as i32);
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);
        assert_eq!(meta.outputs[0].mnemonic, "bpi(20, 0.3)");
        assert_eq!(meta.outputs[1].kind, BandPassIndicatorOutput::Trigger as i32);
        assert_eq!(meta.outputs[1].shape, Shape::Scalar);
        assert_eq!(meta.outputs[1].mnemonic, "bpi-trig(20, 0.3)");
        assert_eq!(
            meta.outputs[1].description,
            "Band-pass indicator trigger bpi-trig(20, 0.3)"
        );

        let descriptor = descriptor_of(Identifier::BandPassIndicator).unwrap();
        assert_eq!(descriptor.family, "John Ehlers");
        assert_eq!(descriptor.adaptivity, Adaptivity::Static);
        assert_eq!(descriptor.input_requirement, InputRequirement::ScalarInput);
        assert_eq!(descriptor.volume_usage, VolumeUsage::NoVolume);
        assert_eq!(descriptor.outputs.len(), 2);
        assert_eq!(descriptor.outputs[0].role, Role::Oscillator);
        assert_eq!(descriptor.outputs[0].pane, Pane::Own);
        assert_eq!(descriptor.outputs[1].role, Role::Signal);
        assert_eq!(descriptor.outputs[1].pane, Pane::Own);
    }

    #[test]
    fn test_entity_routing_analytic_nan_overflow_and_validation() {
        let close = inputs::test_input();
        let open = inputs::test_open();
        let high = inputs::test_high();
        let low = inputs::test_low();

        let mut bar_ind = BandPassIndicator::new(&BandPassIndicatorParams {
            bar_component: Some(BarComponent::Open),
            ..default_params()
        })
        .unwrap();
        let mut direct_open = BandPassIndicator::new_default().unwrap();
        for bar_index in 0..30 {
            let bar = Bar::new(
                bar_index as i64,
                open[bar_index],
                high[bar_index],
                low[bar_index],
                close[bar_index],
                1000.0,
            );
            let wrapped = bar_ind.update_bar(&bar);
            let direct = direct_open.update(open[bar_index]);
            let signal_scalar = wrapped[0].downcast_ref::<Scalar>().unwrap();
            let trigger_scalar = wrapped[1].downcast_ref::<Scalar>().unwrap();
            assert_close_or_nan(signal_scalar.value, direct.signal, EXACT_TOLERANCE, "bar signal");
            assert_close_or_nan(trigger_scalar.value, direct.trigger, EXACT_TOLERANCE, "bar trigger");
        }

        let mut base_ind = BandPassIndicator::new_default().unwrap();
        let mut scaled_ind = BandPassIndicator::new_default().unwrap();
        let angle = 1.5 * 0.3 * TWO_PI / 20.0;
        let alpha = (angle.cos() + angle.sin() - 1.0) / angle.cos();
        let mut previous_signal = 0.0;
        let mut previous_trigger = 0.0;
        let mut max_difference = 0.0_f64;
        for (bar_index, &price) in close.iter().enumerate() {
            base_ind.update(price);
            scaled_ind.update(price * 8.0);
            let state = base_ind.state();
            let scaled_state = scaled_ind.state();
            if bar_index < 2 {
                assert_eq!(state.band_pass, 0.0);
            }
            assert!(state.signal.abs() <= 1.0);
            let expected_trigger = (1.0 + alpha / 2.0) * (state.signal - previous_signal)
                + (1.0 - alpha) * previous_trigger;
            assert_close_or_nan(state.trigger, expected_trigger, EXACT_TOLERANCE, "analytic trigger");
            assert_close_or_nan(state.signal, scaled_state.signal, EXACT_TOLERANCE, "scale signal");
            assert_close_or_nan(state.trigger, scaled_state.trigger, EXACT_TOLERANCE, "scale trigger");
            max_difference = max_difference.max((state.trigger - 0.9 * previous_signal).abs());
            previous_signal = state.signal;
            previous_trigger = state.trigger;
        }
        assert!(max_difference > 0.2);

        let mut zero_ind = BandPassIndicator::new_default().unwrap();
        for step in 1..=8 {
            let out = zero_ind.update(0.0);
            assert_eq!(zero_ind.is_primed(), step >= 4);
            if step < 4 {
                assert!(out.signal.is_nan());
                assert!(out.trigger.is_nan());
            } else {
                assert_eq!(out.signal, 0.0);
                assert_eq!(out.trigger, 0.0);
            }
        }

        let mut subject = BandPassIndicator::new_default().unwrap();
        let mut clean = BandPassIndicator::new_default().unwrap();
        for (bar_index, &price) in close.iter().take(40).enumerate() {
            if matches!(bar_index, 0 | 2 | 15) {
                let before_state = subject.state();
                let nan_out = subject.update(f64::NAN);
                assert!(nan_out.signal.is_nan());
                assert!(nan_out.trigger.is_nan());
                assert_eq!(subject.state(), before_state);
            }
            let sub_out = subject.update(price);
            let clean_out = clean.update(price);
            assert_close_or_nan(sub_out.signal, clean_out.signal, EXACT_TOLERANCE, "nan skip signal");
            assert_close_or_nan(sub_out.trigger, clean_out.trigger, EXACT_TOLERANCE, "nan skip trigger");
        }

        let snapshot = subject.state();
        assert!(subject.try_update(f64::INFINITY).is_err());
        assert_eq!(subject.state(), snapshot);

        let mut overflow_ind = BandPassIndicator::new_default().unwrap();
        overflow_ind.update(-1e308);
        let overflow_before = overflow_ind.state();
        assert!(overflow_ind.try_update(1e308).is_err());
        assert_eq!(overflow_ind.state(), overflow_before);

        subject.reset();
        let mut fresh = BandPassIndicator::new_default().unwrap();
        assert_eq!(subject.state(), fresh.state());
        for &price in close.iter().take(30) {
            assert_close_or_nan(
                subject.update(price).trigger,
                fresh.update(price).trigger,
                EXACT_TOLERANCE,
                "post-reset",
            );
        }

        for bad in [
            BandPassIndicatorParams { period: 5.0, ..default_params() },
            BandPassIndicatorParams { period: 0.0, ..default_params() },
            BandPassIndicatorParams { period: f64::NAN, ..default_params() },
            BandPassIndicatorParams { bandwidth: 0.0, ..default_params() },
            BandPassIndicatorParams { bandwidth: -0.1, ..default_params() },
            BandPassIndicatorParams { period: 6.0, bandwidth: 1.0, ..default_params() },
            BandPassIndicatorParams { bandwidth: 1e-300, ..default_params() },
            BandPassIndicatorParams { period: 1e300, ..default_params() },
        ] {
            assert!(BandPassIndicator::new(&bad).is_err());
        }
    }
}
