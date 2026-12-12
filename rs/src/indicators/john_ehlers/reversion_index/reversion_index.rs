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
use crate::indicators::core::outputs::band::Band;

pub const DEFAULT_LENGTH: i32 = 20;
pub const DEFAULT_SMOOTH_PERIOD: f64 = 8.0;
pub const DEFAULT_TRIGGER_PERIOD: f64 = 4.0;

const MIN_LENGTH: i32 = 1;
const ARTICLE_SQRT_TWO: f64 = 1.414;
const ARTICLE_PI_LITERAL: f64 = 3.14159;
const DEG_TO_RAD: f64 = std::f64::consts::PI / 180.0;

/// Describes the outputs of Ehlers' `ReversionIndex` (`REVI`) indicator.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum ReversionIndexOutput {
    /// Normalized window displacement ratio in `[-1, +1]`.
    Ratio = 1,
    /// Primary 2-pole SuperSmoother of `Ratio`.
    Smooth = 2,
    /// Faster trigger 2-pole SuperSmoother of `Ratio`.
    Trigger = 3,
    /// Composite `(min(Smooth, Trigger), max(Smooth, Trigger))` crossover band.
    Band = 4,
}

pub type OutputKind = ReversionIndexOutput;

impl ReversionIndexOutput {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Ratio => "ratio",
            Self::Smooth => "smooth",
            Self::Trigger => "trigger",
            Self::Band => "band",
        }
    }
}

impl std::fmt::Display for ReversionIndexOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

/// Parameters to create a `ReversionIndex` instance.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ReversionIndexParams {
    /// Number of 1-bar differences in the displacement window (`>= 1`). Default is `20`.
    pub length: i32,
    /// Critical period of the primary 2-pole SuperSmoother (`> 0.0`). Default is `8.0`.
    pub smooth_period: f64,
    /// Critical period of the faster trigger 2-pole SuperSmoother (`> 0.0`). Default is `4.0`.
    pub trigger_period: f64,
    /// Bar component to extract (`None` defaults to `Close` and is omitted from the mnemonic).
    pub bar_component: Option<BarComponent>,
    /// Quote component to extract (`None` defaults to `Mid` and is omitted from the mnemonic).
    pub quote_component: Option<QuoteComponent>,
    /// Trade component to extract (`None` defaults to `Price` and is omitted from the mnemonic).
    pub trade_component: Option<TradeComponent>,
}

pub type Params = ReversionIndexParams;

impl Default for ReversionIndexParams {
    fn default() -> Self {
        Self {
            length: DEFAULT_LENGTH,
            smooth_period: DEFAULT_SMOOTH_PERIOD,
            trigger_period: DEFAULT_TRIGGER_PERIOD,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Returns default Ehlers January 2026 TASC Reversion Index parameters.
pub fn default_params() -> ReversionIndexParams {
    ReversionIndexParams::default()
}

fn format_number(number: f64) -> String {
    let normalized = if number == 0.0 { 0.0 } else { number };
    let magnitude = normalized.abs();
    if normalized != 0.0 && (magnitude < 1e-4 || magnitude >= 1e15) {
        format!("{normalized:e}")
    } else {
        format!("{normalized}")
    }
}

fn format_mnemonic(prefix: &str, params: &ReversionIndexParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    let smooth_text = format_number(params.smooth_period);
    let trigger_text = format_number(params.trigger_period);
    format!("{prefix}({}, {smooth_text}, {trigger_text}{suffix})", params.length)
}

/// Formats the primary reversion ratio mnemonic (`revi(...)`).
pub fn mnemonic(params: &ReversionIndexParams) -> String {
    format_mnemonic("revi", params)
}

/// Formats the primary SuperSmoother mnemonic (`revi-smooth(...)`).
pub fn smooth_mnemonic(params: &ReversionIndexParams) -> String {
    format_mnemonic("revi-smooth", params)
}

/// Formats the faster trigger SuperSmoother mnemonic (`revi-trigger(...)`).
pub fn trigger_mnemonic(params: &ReversionIndexParams) -> String {
    format_mnemonic("revi-trigger", params)
}

/// Formats the composite `(Smooth, Trigger)` band mnemonic (`revi-band(...)`).
pub fn band_mnemonic(params: &ReversionIndexParams) -> String {
    format_mnemonic("revi-band", params)
}

#[derive(Debug, Clone, Copy)]
struct SmootherCoefficients {
    coeff_a0: f64,
    coeff_c1: f64,
    coeff_c2: f64,
}

fn super_smoother_coefficients(period: f64) -> SmootherCoefficients {
    let pole_radius = ((-ARTICLE_SQRT_TWO * ARTICLE_PI_LITERAL) / period).exp();
    let coeff_c1 = if pole_radius == 0.0 {
        0.0
    } else {
        let angle = ((ARTICLE_SQRT_TWO * 180.0) / period) * DEG_TO_RAD;
        (2.0 * pole_radius) * angle.cos()
    };
    let coeff_c2 = pole_radius * pole_radius;
    let coeff_a0 = (1.0 - coeff_c1 + coeff_c2) / 2.0;
    SmootherCoefficients {
        coeff_a0,
        coeff_c1,
        coeff_c2,
    }
}

#[derive(Debug, Clone)]
struct SuperSmoother {
    coeff_a0: f64,
    coeff_c1: f64,
    coeff_c2: f64,
    valid_bars: usize,
    previous_input: f64,
    previous_output_1: f64,
    previous_output_2: f64,
}

impl SuperSmoother {
    fn new(period: f64) -> Self {
        let coeffs = super_smoother_coefficients(period);
        Self {
            coeff_a0: coeffs.coeff_a0,
            coeff_c1: coeffs.coeff_c1,
            coeff_c2: coeffs.coeff_c2,
            valid_bars: 0,
            previous_input: 0.0,
            previous_output_1: 0.0,
            previous_output_2: 0.0,
        }
    }

    fn reset(&mut self) {
        self.valid_bars = 0;
        self.previous_input = 0.0;
        self.previous_output_1 = 0.0;
        self.previous_output_2 = 0.0;
    }

    fn preview(&self, value: f64) -> f64 {
        if self.valid_bars + 1 < 4 {
            value
        } else {
            (self.coeff_a0 * (value + self.previous_input) + self.coeff_c1 * self.previous_output_1)
                - self.coeff_c2 * self.previous_output_2
        }
    }

    fn commit(&mut self, value: f64, output: f64) {
        self.valid_bars += 1;
        self.previous_input = value;
        self.previous_output_2 = self.previous_output_1;
        self.previous_output_1 = output;
    }
}

/// Three scalar outputs produced on a single sample by `ReversionIndex`.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ReversionIndexResult {
    pub ratio: f64,
    pub smooth: f64,
    pub trigger: f64,
}

/// Immutable diagnostic snapshot of committed internal `ReversionIndex` state.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ReversionIndexState {
    pub accepted_samples: usize,
    pub window_count: usize,
    pub retained_ratio: f64,
    pub smooth_valid_bars: usize,
    pub trigger_valid_bars: usize,
}

/// Validated parameter values stored on `ReversionIndex`.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ResolvedReversionIndexParams {
    pub length: usize,
    pub smooth_period: f64,
    pub trigger_period: f64,
}

fn unavailable_output() -> ReversionIndexResult {
    ReversionIndexResult {
        ratio: f64::NAN,
        smooth: f64::NAN,
        trigger: f64::NAN,
    }
}

/// John F. Ehlers' Reversion Index (`REVI`, TASC January 2026) streaming indicator.
pub struct ReversionIndex {
    line: LineIndicator,
    metadata: Metadata,
    parameters: ResolvedReversionIndexParams,
    smooth_smoother: SuperSmoother,
    trigger_smoother: SuperSmoother,
    prices: Vec<f64>,
    next_slot: usize,
    count: usize,
    samples_seen: usize,
    retained_ratio: f64,
    last_output: ReversionIndexResult,
}

impl ReversionIndex {
    /// Creates a new `ReversionIndex` instance with validated parameters.
    pub fn new(params: &ReversionIndexParams) -> Result<Self, String> {
        if params.length < MIN_LENGTH {
            return Err(
                "invalid reversion index parameters: length must be an integer >= 1".to_string(),
            );
        }
        if !params.smooth_period.is_finite() || params.smooth_period <= 0.0 {
            return Err(
                "invalid reversion index parameters: smooth_period must be finite and > 0"
                    .to_string(),
            );
        }
        if !params.trigger_period.is_finite() || params.trigger_period <= 0.0 {
            return Err(
                "invalid reversion index parameters: trigger_period must be finite and > 0"
                    .to_string(),
            );
        }

        let length_usize = params.length as usize;
        let capacity = length_usize
            .checked_add(1)
            .ok_or_else(|| "invalid reversion index parameters: length overflow".to_string())?;

        let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);

        let bar_func = bar_component_value(bar_comp);
        let quote_func = quote_component_value(quote_comp);
        let trade_func = trade_component_value(trade_comp);

        let mnemonic_ratio = mnemonic(params);
        let description_ratio = format!("Reversion Index {mnemonic_ratio}");
        let mnemonic_smooth = smooth_mnemonic(params);
        let description_smooth = format!("Reversion Index smooth {mnemonic_smooth}");
        let mnemonic_trigger = trigger_mnemonic(params);
        let description_trigger = format!("Reversion Index trigger {mnemonic_trigger}");
        let mnemonic_band = band_mnemonic(params);
        let description_band = format!("Reversion Index band {mnemonic_band}");

        let metadata = build_metadata(
            Identifier::ReversionIndex,
            &mnemonic_ratio,
            &description_ratio,
            &[
                OutputText {
                    mnemonic: mnemonic_ratio.clone(),
                    description: description_ratio.clone(),
                },
                OutputText {
                    mnemonic: mnemonic_smooth,
                    description: description_smooth,
                },
                OutputText {
                    mnemonic: mnemonic_trigger,
                    description: description_trigger,
                },
                OutputText {
                    mnemonic: mnemonic_band,
                    description: description_band,
                },
            ],
        );

        Ok(Self {
            line: LineIndicator::new(
                mnemonic_ratio,
                description_ratio,
                bar_func,
                quote_func,
                trade_func,
            ),
            metadata,
            parameters: ResolvedReversionIndexParams {
                length: length_usize,
                smooth_period: params.smooth_period,
                trigger_period: params.trigger_period,
            },
            smooth_smoother: SuperSmoother::new(params.smooth_period),
            trigger_smoother: SuperSmoother::new(params.trigger_period),
            prices: vec![0.0; capacity],
            next_slot: 0,
            count: 0,
            samples_seen: 0,
            retained_ratio: 0.0,
            last_output: unavailable_output(),
        })
    }

    /// Creates a new `ReversionIndex` instance with default Ehlers January 2026 settings.
    pub fn new_default() -> Result<Self, String> {
        Self::new(&ReversionIndexParams::default())
    }

    /// Resets streaming state while retaining validated parameters.
    pub fn reset(&mut self) {
        self.smooth_smoother.reset();
        self.trigger_smoother.reset();
        self.prices.fill(0.0);
        self.next_slot = 0;
        self.count = 0;
        self.samples_seen = 0;
        self.retained_ratio = 0.0;
        self.last_output = unavailable_output();
    }

    /// Validated configuration snapshot.
    pub fn parameters(&self) -> ResolvedReversionIndexParams {
        self.parameters
    }

    /// Displacement difference window length (`>= 1`).
    pub fn length(&self) -> usize {
        self.parameters.length
    }

    /// Primary SuperSmoother period (`> 0.0`).
    pub fn smooth_period(&self) -> f64 {
        self.parameters.smooth_period
    }

    /// Faster trigger SuperSmoother period (`> 0.0`).
    pub fn trigger_period(&self) -> f64 {
        self.parameters.trigger_period
    }

    /// Number of initial bars returning `NaN` (`length`).
    pub fn warmup_bars(&self) -> usize {
        self.parameters.length
    }

    /// Number of valid finite samples processed since creation or last `reset()`.
    pub fn samples_seen(&self) -> usize {
        self.samples_seen
    }

    /// Most recently committed `Ratio` value (`NaN` until primed).
    pub fn ratio(&self) -> f64 {
        self.last_output.ratio
    }

    /// Most recently committed `Smooth` value (`NaN` until primed).
    pub fn smooth(&self) -> f64 {
        self.last_output.smooth
    }

    /// Most recently committed `Trigger` value (`NaN` until primed).
    pub fn trigger(&self) -> f64 {
        self.last_output.trigger
    }

    /// Most recently committed `(ratio, smooth, trigger)` triple.
    pub fn output(&self) -> ReversionIndexResult {
        self.last_output
    }

    /// Immutable snapshot of internal state.
    pub fn state(&self) -> ReversionIndexState {
        ReversionIndexState {
            accepted_samples: self.samples_seen,
            window_count: self.count,
            retained_ratio: self.retained_ratio,
            smooth_valid_bars: self.smooth_smoother.valid_bars,
            trigger_valid_bars: self.trigger_smoother.valid_bars,
        }
    }

    /// Consumes one scalar sample without panicking, preserving state on error or `NaN`.
    pub fn try_update(&mut self, sample: f64) -> Result<ReversionIndexResult, String> {
        if sample.is_infinite() {
            return Err("sample must not be infinite".to_string());
        }
        if sample.is_nan() {
            return Ok(unavailable_output());
        }

        let capacity = self.prices.len();
        let slot = self.next_slot;

        if self.count < self.parameters.length {
            self.prices[slot] = sample;
            self.next_slot = (slot + 1) % capacity;
            self.count += 1;
            self.samples_seen += 1;
            let unprimed = unavailable_output();
            self.last_output = unprimed;
            return Ok(unprimed);
        }

        let mut delta_sum = 0.0_f64;
        let mut abs_delta_sum = 0.0_f64;
        for offset in 0..self.parameters.length {
            let current = if offset == 0 {
                sample
            } else {
                self.prices[(slot + capacity - offset) % capacity]
            };
            let previous = self.prices[(slot + capacity - offset - 1) % capacity];

            // Preserve exact published parenthesization: (delta_sum + current) - previous.
            delta_sum = (delta_sum + current) - previous;
            abs_delta_sum = abs_delta_sum + (current - previous).abs();
        }

        if !delta_sum.is_finite() || !abs_delta_sum.is_finite() {
            return Err("displacement window arithmetic overflow".to_string());
        }

        let next_ratio = if abs_delta_sum != 0.0 {
            delta_sum / abs_delta_sum
        } else {
            self.retained_ratio
        };
        if !next_ratio.is_finite() {
            return Err("reversion ratio arithmetic overflow".to_string());
        }

        let smooth_value = self.smooth_smoother.preview(next_ratio);
        let trigger_value = self.trigger_smoother.preview(next_ratio);
        if !smooth_value.is_finite() || !trigger_value.is_finite() {
            return Err("smoother arithmetic overflow".to_string());
        }

        self.prices[slot] = sample;
        self.next_slot = (slot + 1) % capacity;
        self.count = capacity;
        self.samples_seen += 1;
        self.retained_ratio = next_ratio;
        self.smooth_smoother.commit(next_ratio, smooth_value);
        self.trigger_smoother.commit(next_ratio, trigger_value);

        let computed = ReversionIndexResult {
            ratio: next_ratio,
            smooth: smooth_value,
            trigger: trigger_value,
        };
        self.last_output = computed;
        Ok(computed)
    }

    /// Consumes one scalar sample, panicking on infinite or overflowing arithmetic.
    pub fn update(&mut self, sample: f64) -> ReversionIndexResult {
        self.try_update(sample)
            .unwrap_or_else(|reason| panic!("ReversionIndex::update failed: {reason}"))
    }
}

fn wrap_entity(timestamp: i64, computed: ReversionIndexResult) -> Output {
    let band_item = if computed.smooth.is_nan() || computed.trigger.is_nan() {
        Band::empty(timestamp)
    } else {
        Band::new(timestamp, computed.smooth, computed.trigger)
    };
    vec![
        Box::new(Scalar::new(timestamp, computed.ratio)),
        Box::new(Scalar::new(timestamp, computed.smooth)),
        Box::new(Scalar::new(timestamp, computed.trigger)),
        Box::new(band_item),
    ]
}

impl Indicator for ReversionIndex {
    fn is_primed(&self) -> bool {
        self.count >= self.prices.len()
    }

    fn metadata(&self) -> Metadata {
        self.metadata.clone()
    }

    fn update_scalar(&mut self, sample: &Scalar) -> Output {
        let computed = self.update(sample.value);
        wrap_entity(sample.time, computed)
    }

    fn update_bar(&mut self, sample: &Bar) -> Output {
        let price = (self.line.bar_func)(sample);
        let computed = self.update(price);
        wrap_entity(sample.time, computed)
    }

    fn update_quote(&mut self, sample: &Quote) -> Output {
        let price = (self.line.quote_func)(sample);
        let computed = self.update(price);
        wrap_entity(sample.time, computed)
    }

    fn update_trade(&mut self, sample: &Trade) -> Output {
        let price = (self.line.trade_func)(sample);
        let computed = self.update(price);
        wrap_entity(sample.time, computed)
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
    use crate::indicators::john_ehlers::reversion_index::testdata::testdata as data;

    const EPSILON: f64 = 1e-13;

    fn assert_close_or_nan(actual: f64, expected: f64, label: &str, index: usize) {
        if expected.is_nan() {
            assert!(actual.is_nan(), "{label}[{index}] = {actual}, want NaN");
        } else {
            assert!(!actual.is_nan(), "{label}[{index}] = NaN, want {expected}");
            let diff = (actual - expected).abs();
            assert!(
                diff <= EPSILON,
                "{label}[{index}] = {actual:.15}, want {expected:.15} (diff {diff:e})"
            );
        }
    }

    #[test]
    fn test_reversion_index_reference_grid() {
        let closes = data::test_input();
        let opens = data::test_open();
        let highs = data::test_high();
        let lows = data::test_low();
        assert_eq!(closes.len(), 252);
        assert_eq!(opens.len(), 252);
        assert_eq!(highs.len(), 252);
        assert_eq!(lows.len(), 252);

        let cases: Vec<(&str, i32, f64, f64, Vec<f64>, Vec<f64>, Vec<f64>)> = vec![
            ("L20_S8_T4", 20, 8.0, 4.0, data::expected_l20_s8_t4_ratio(), data::expected_l20_s8_t4_smooth(), data::expected_l20_s8_t4_trigger()),
            ("L10_S8_T4", 10, 8.0, 4.0, data::expected_l10_s8_t4_ratio(), data::expected_l10_s8_t4_smooth(), data::expected_l10_s8_t4_trigger()),
            ("L1_S8_T4", 1, 8.0, 4.0, data::expected_l1_s8_t4_ratio(), data::expected_l1_s8_t4_smooth(), data::expected_l1_s8_t4_trigger()),
            ("L2_S8_T4", 2, 8.0, 4.0, data::expected_l2_s8_t4_ratio(), data::expected_l2_s8_t4_smooth(), data::expected_l2_s8_t4_trigger()),
            ("L5_S8_T4", 5, 8.0, 4.0, data::expected_l5_s8_t4_ratio(), data::expected_l5_s8_t4_smooth(), data::expected_l5_s8_t4_trigger()),
            ("L14_S8_T4", 14, 8.0, 4.0, data::expected_l14_s8_t4_ratio(), data::expected_l14_s8_t4_smooth(), data::expected_l14_s8_t4_trigger()),
            ("L40_S8_T4", 40, 8.0, 4.0, data::expected_l40_s8_t4_ratio(), data::expected_l40_s8_t4_smooth(), data::expected_l40_s8_t4_trigger()),
            ("L251_S8_T4", 251, 8.0, 4.0, data::expected_l251_s8_t4_ratio(), data::expected_l251_s8_t4_smooth(), data::expected_l251_s8_t4_trigger()),
            ("L252_S8_T4", 252, 8.0, 4.0, data::expected_l252_s8_t4_ratio(), data::expected_l252_s8_t4_smooth(), data::expected_l252_s8_t4_trigger()),
            ("L10_S4_T2", 10, 4.0, 2.0, data::expected_l10_s4_t2_ratio(), data::expected_l10_s4_t2_smooth(), data::expected_l10_s4_t2_trigger()),
            ("L10_S12_T6", 10, 12.0, 6.0, data::expected_l10_s12_t6_ratio(), data::expected_l10_s12_t6_smooth(), data::expected_l10_s12_t6_trigger()),
            ("L10_S16_T8", 10, 16.0, 8.0, data::expected_l10_s16_t8_ratio(), data::expected_l10_s16_t8_smooth(), data::expected_l10_s16_t8_trigger()),
            ("L20_S16_T8", 20, 16.0, 8.0, data::expected_l20_s16_t8_ratio(), data::expected_l20_s16_t8_smooth(), data::expected_l20_s16_t8_trigger()),
            ("L10_S8_T8", 10, 8.0, 8.0, data::expected_l10_s8_t8_ratio(), data::expected_l10_s8_t8_smooth(), data::expected_l10_s8_t8_trigger()),
            ("L10_S4_T8", 10, 4.0, 8.0, data::expected_l10_s4_t8_ratio(), data::expected_l10_s4_t8_smooth(), data::expected_l10_s4_t8_trigger()),
            ("L10_S8_5_T4_5", 10, 8.5, 4.5, data::expected_l10_s8_5_t4_5_ratio(), data::expected_l10_s8_5_t4_5_smooth(), data::expected_l10_s8_5_t4_5_trigger()),
        ];

        for (name, length, slow, fast, want_ratio, want_smooth, want_trigger) in cases {
            let mut ind = ReversionIndex::new(&ReversionIndexParams {
                length,
                smooth_period: slow,
                trigger_period: fast,
                ..Default::default()
            })
            .unwrap();
            let warm = length as usize;
            assert_eq!(ind.warmup_bars(), warm);
            for (index, &price) in closes.iter().enumerate() {
                let got = ind.update(price);
                assert_close_or_nan(got.ratio, want_ratio[index], &format!("{name}.ratio"), index);
                assert_close_or_nan(got.smooth, want_smooth[index], &format!("{name}.smooth"), index);
                assert_close_or_nan(got.trigger, want_trigger[index], &format!("{name}.trigger"), index);
                assert_eq!(ind.is_primed(), index >= warm);
            }
        }
    }

    #[test]
    fn test_reversion_index_metadata_descriptor_and_mnemonics() {
        let ind = ReversionIndex::new_default().unwrap();
        let meta = ind.metadata();
        assert_eq!(meta.identifier, Identifier::ReversionIndex);
        assert_eq!(meta.mnemonic, "revi(20, 8, 4)");
        assert_eq!(meta.description, "Reversion Index revi(20, 8, 4)");
        assert_eq!(meta.outputs.len(), 4);
        assert_eq!(meta.outputs[0].mnemonic, "revi(20, 8, 4)");
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);
        assert_eq!(meta.outputs[1].mnemonic, "revi-smooth(20, 8, 4)");
        assert_eq!(meta.outputs[2].mnemonic, "revi-trigger(20, 8, 4)");
        assert_eq!(meta.outputs[3].mnemonic, "revi-band(20, 8, 4)");
        assert_eq!(meta.outputs[3].shape, Shape::Band);

        let desc = descriptor_of(Identifier::ReversionIndex).unwrap();
        assert_eq!(desc.family, "John Ehlers");
        assert_eq!(desc.adaptivity, Adaptivity::Static);
        assert_eq!(desc.input_requirement, InputRequirement::ScalarInput);
        assert_eq!(desc.volume_usage, VolumeUsage::NoVolume);
        assert_eq!(desc.outputs[0].role, Role::BoundedOscillator);
        assert_eq!(desc.outputs[0].pane, Pane::Own);
        assert_eq!(desc.outputs[1].role, Role::Oscillator);
        assert_eq!(desc.outputs[2].role, Role::Signal);
        assert_eq!(desc.outputs[3].role, Role::Envelope);

        assert_eq!(mnemonic(&ReversionIndexParams::default()), "revi(20, 8, 4)");
        assert_eq!(
            mnemonic(&ReversionIndexParams {
                bar_component: Some(BarComponent::Close),
                quote_component: Some(QuoteComponent::Mid),
                trade_component: Some(TradeComponent::Price),
                ..Default::default()
            }),
            "revi(20, 8, 4)"
        );
        assert_eq!(
            mnemonic(&ReversionIndexParams {
                bar_component: Some(BarComponent::Median),
                ..Default::default()
            }),
            "revi(20, 8, 4, hl/2)"
        );
        assert_eq!(
            mnemonic(&ReversionIndexParams {
                quote_component: Some(QuoteComponent::Bid),
                ..Default::default()
            }),
            "revi(20, 8, 4, b)"
        );
        assert_eq!(
            mnemonic(&ReversionIndexParams {
                trade_component: Some(TradeComponent::Volume),
                ..Default::default()
            }),
            "revi(20, 8, 4, v)"
        );
        assert_eq!(
            mnemonic(&ReversionIndexParams {
                bar_component: Some(BarComponent::Median),
                quote_component: Some(QuoteComponent::Bid),
                ..Default::default()
            }),
            "revi(20, 8, 4, hl/2, b)"
        );
        assert_eq!(
            mnemonic(&ReversionIndexParams {
                bar_component: Some(BarComponent::Median),
                trade_component: Some(TradeComponent::Volume),
                ..Default::default()
            }),
            "revi(20, 8, 4, hl/2, v)"
        );
        assert_eq!(
            mnemonic(&ReversionIndexParams {
                quote_component: Some(QuoteComponent::Bid),
                trade_component: Some(TradeComponent::Volume),
                ..Default::default()
            }),
            "revi(20, 8, 4, b, v)"
        );
        assert_eq!(
            mnemonic(&ReversionIndexParams {
                bar_component: Some(BarComponent::Median),
                quote_component: Some(QuoteComponent::Bid),
                trade_component: Some(TradeComponent::Volume),
                ..Default::default()
            }),
            "revi(20, 8, 4, hl/2, b, v)"
        );
    }

    #[test]
    fn test_reversion_index_edge_cases_and_entities() {
        let mut order_ind = ReversionIndex::new(&ReversionIndexParams {
            length: 2,
            ..Default::default()
        })
        .unwrap();
        order_ind.update(1e16);
        order_ind.update(1.0);
        let order_res = order_ind.update(2.0);
        assert_eq!(order_res.ratio, -0.9999999999999998);

        for dir in [-1.0, 1.0] {
            let mut retainer = ReversionIndex::new(&ReversionIndexParams {
                length: 1,
                ..Default::default()
            })
            .unwrap();
            retainer.update(10.0);
            assert_eq!(retainer.update(10.0 + dir).ratio, dir);
            for _ in 0..8 {
                assert_eq!(retainer.update(10.0 + dir).ratio, dir);
            }
        }

        let mut tiny = ReversionIndex::new(&ReversionIndexParams {
            length: 1,
            smooth_period: 5e-324,
            trigger_period: 5e-324,
            ..Default::default()
        })
        .unwrap();
        for v in [1.0, 2.0, 3.0, 1.0] {
            tiny.update(v);
        }
        let tiny_last = tiny.update(4.0);
        assert_eq!(
            tiny_last,
            ReversionIndexResult {
                ratio: 1.0,
                smooth: 0.0,
                trigger: 0.0,
            }
        );

        assert!(ReversionIndex::new(&ReversionIndexParams { length: 0, ..Default::default() }).is_err());
        assert!(ReversionIndex::new(&ReversionIndexParams { smooth_period: 0.0, ..Default::default() }).is_err());
        assert!(ReversionIndex::new(&ReversionIndexParams { trigger_period: -1.0, ..Default::default() }).is_err());

        let closes = data::test_input();
        let mut a = ReversionIndex::new_default().unwrap();
        let mut b = ReversionIndex::new_default().unwrap();
        for (index, &price) in closes[..40].iter().enumerate() {
            if matches!(index, 0 | 5 | 20 | 25) {
                let nan_res = a.update(f64::NAN);
                assert!(nan_res.ratio.is_nan());
            }
            assert!(a.try_update(f64::INFINITY).is_err());
            let ra = a.update(price);
            let rb = b.update(price);
            assert_close_or_nan(ra.smooth, rb.smooth, "smooth", index);
        }

        let mut overflow_ind = ReversionIndex::new(&ReversionIndexParams {
            length: 1,
            ..Default::default()
        })
        .unwrap();
        overflow_ind.update(1e308);
        let before = overflow_ind.state();
        assert!(overflow_ind.try_update(-1e308).is_err());
        assert_eq!(overflow_ind.state(), before);

        a.reset();
        assert!(!a.is_primed());
        assert_eq!(a.samples_seen(), 0);

        let opens = data::test_open();
        let highs = data::test_high();
        let lows = data::test_low();
        let mut entity_ind = ReversionIndex::new(&ReversionIndexParams {
            length: 5,
            bar_component: Some(BarComponent::Median),
            ..Default::default()
        })
        .unwrap();
        for bar_index in 0..15 {
            let bar = Bar::new(
                bar_index as i64,
                opens[bar_index],
                highs[bar_index],
                lows[bar_index],
                closes[bar_index],
                1000.0,
            );
            let out = entity_ind.update_bar(&bar);
            assert_eq!(out.len(), 4);
            let s_smooth = out[1].downcast_ref::<Scalar>().unwrap();
            let s_trigger = out[2].downcast_ref::<Scalar>().unwrap();
            let band = out[3].downcast_ref::<Band>().unwrap();
            if bar_index < 5 {
                assert!(band.is_empty());
            } else {
                assert_eq!(band.lower, s_smooth.value.min(s_trigger.value));
                assert_eq!(band.upper, s_smooth.value.max(s_trigger.value));
            }
        }

        let quote = Quote::new(1, 99.0, 101.0, 10.0, 10.0);
        assert_eq!(entity_ind.update_quote(&quote).len(), 4);
        let trade = Trade::new(1, 100.0, 5.0);
        assert_eq!(entity_ind.update_trade(&trade).len(), 4);
        let scalar = Scalar::new(1, 100.0);
        assert_eq!(entity_ind.update_scalar(&scalar).len(), 4);
    }
}
