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

pub const DEFAULT_PERIOD0: f64 = 20.0;
pub const DEFAULT_RMS_LENGTH: i32 = 81;
const MIN_PERIOD0: f64 = 2.0;
const MIN_RMS_LENGTH: i32 = 1;
const ROC_CEILING: f64 = 2.0;
const PERIOD_FEEDBACK_WEIGHT: f64 = 0.5;
pub(crate) const OMEGA_FACTOR: f64 = std::f64::consts::SQRT_2 * std::f64::consts::PI;

/// Describes the outputs of Ehlers' `JackAndJill` (`JNJ`) indicator.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum JackAndJillOutput {
    /// Closed-loop adaptive 2-pole Butterworth SuperSmoother (`Plot1(Jack)`).
    Jack = 1,
    /// Closed-loop contra-adaptive 2-pole Butterworth SuperSmoother (`Plot2(Jill)`).
    Jill = 2,
    /// Jack minus Jill trend oscillator (`Jack - Jill`).
    Osc = 3,
    /// Composite `(min(Jack, Jill), max(Jack, Jill))` smoother band.
    Band = 4,
}

pub type OutputKind = JackAndJillOutput;

impl JackAndJillOutput {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Jack => "jack",
            Self::Jill => "jill",
            Self::Osc => "osc",
            Self::Band => "band",
        }
    }
}

impl std::fmt::Display for JackAndJillOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

/// Parameters to create a `JackAndJill` instance.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct JackAndJillParams {
    /// Base critical period in bars when normalized rate of change is zero (`>= 2.0`). Default is `20.0`.
    pub period0: f64,
    /// Rolling window length used to normalize 1-bar smoother differences by RMS (`>= 1`). Default is `81`.
    pub rms_length: i32,
    /// Bar component to extract (`None` defaults to `Close` and is omitted from the mnemonic).
    pub bar_component: Option<BarComponent>,
    /// Quote component to extract (`None` defaults to `Mid` and is omitted from the mnemonic).
    pub quote_component: Option<QuoteComponent>,
    /// Trade component to extract (`None` defaults to `Price` and is omitted from the mnemonic).
    pub trade_component: Option<TradeComponent>,
}

pub type Params = JackAndJillParams;

impl Default for JackAndJillParams {
    fn default() -> Self {
        Self {
            period0: DEFAULT_PERIOD0,
            rms_length: DEFAULT_RMS_LENGTH,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Returns default Ehlers December 2026 Jack and Jill parameters.
pub fn default_params() -> JackAndJillParams {
    JackAndJillParams::default()
}

fn format_number(number: f64) -> String {
    let normalized = if number == 0.0 { 0.0 } else { number };
    format!("{normalized}")
}

fn format_mnemonic(prefix: &str, params: &JackAndJillParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    let period_text = format_number(params.period0);
    format!("{prefix}({period_text}, {}{suffix})", params.rms_length)
}

/// Formats the primary Jack smoother mnemonic (`jnj(...)`).
pub fn mnemonic(params: &JackAndJillParams) -> String {
    format_mnemonic("jnj", params)
}

/// Formats the contra-adaptive Jill smoother mnemonic (`jnj-jill(...)`).
pub fn jill_mnemonic(params: &JackAndJillParams) -> String {
    format_mnemonic("jnj-jill", params)
}

/// Formats the Jack minus Jill oscillator mnemonic (`jnj-osc(...)`).
pub fn osc_mnemonic(params: &JackAndJillParams) -> String {
    format_mnemonic("jnj-osc", params)
}

/// Formats the composite `(Jack, Jill)` band mnemonic (`jnj-band(...)`).
pub fn band_mnemonic(params: &JackAndJillParams) -> String {
    format_mnemonic("jnj-band", params)
}

#[derive(Debug, Clone, Copy)]
struct SmootherCoefficients {
    coeff_a0: f64,
    coeff_c1: f64,
    coeff_c2: f64,
}

fn super_smoother_coefficients(period: f64) -> SmootherCoefficients {
    let omega = OMEGA_FACTOR / period;
    let pole_radius = (-omega).exp();
    let coeff_c1 = if pole_radius == 0.0 {
        0.0
    } else {
        (2.0 * pole_radius) * omega.cos()
    };
    let coeff_c2 = pole_radius * pole_radius;
    let coeff_a0 = ((1.0 - coeff_c1) + coeff_c2) / 2.0;
    SmootherCoefficients {
        coeff_a0,
        coeff_c1,
        coeff_c2,
    }
}

#[derive(Debug, Clone, Copy)]
struct SmootherPreview {
    output: f64,
    cached_period: f64,
    coeff_a0: f64,
    coeff_c1: f64,
    coeff_c2: f64,
}

#[derive(Debug, Clone, Copy)]
struct SuperSmoother {
    initial_period: f64,
    cached_period: f64,
    coeff_a0: f64,
    coeff_c1: f64,
    coeff_c2: f64,
    valid_bars: usize,
    previous_input: f64,
    previous_output_1: f64,
    previous_output_2: f64,
}

impl SuperSmoother {
    fn new(initial_period: f64) -> Self {
        let coeffs = super_smoother_coefficients(initial_period);
        Self {
            initial_period,
            cached_period: initial_period,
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
        let coeffs = super_smoother_coefficients(self.initial_period);
        self.cached_period = self.initial_period;
        self.coeff_a0 = coeffs.coeff_a0;
        self.coeff_c1 = coeffs.coeff_c1;
        self.coeff_c2 = coeffs.coeff_c2;
        self.valid_bars = 0;
        self.previous_input = 0.0;
        self.previous_output_1 = 0.0;
        self.previous_output_2 = 0.0;
    }

    fn preview(&self, price: f64, period: f64) -> SmootherPreview {
        let next_bars = self.valid_bars + 1;
        let mut next_period = self.cached_period;
        let mut next_a0 = self.coeff_a0;
        let mut next_c1 = self.coeff_c1;
        let mut next_c2 = self.coeff_c2;

        let output = if next_bars < 4 {
            price
        } else {
            if period != next_period {
                next_period = period;
                let coeffs = super_smoother_coefficients(period);
                next_a0 = coeffs.coeff_a0;
                next_c1 = coeffs.coeff_c1;
                next_c2 = coeffs.coeff_c2;
            }
            (next_a0 * (price + self.previous_input) + next_c1 * self.previous_output_1)
                - next_c2 * self.previous_output_2
        };

        SmootherPreview {
            output,
            cached_period: next_period,
            coeff_a0: next_a0,
            coeff_c1: next_c1,
            coeff_c2: next_c2,
        }
    }

    fn commit(&mut self, price: f64, previewed: SmootherPreview) {
        self.valid_bars += 1;
        self.cached_period = previewed.cached_period;
        self.coeff_a0 = previewed.coeff_a0;
        self.coeff_c1 = previewed.coeff_c1;
        self.coeff_c2 = previewed.coeff_c2;
        self.previous_input = price;
        self.previous_output_2 = self.previous_output_1;
        self.previous_output_1 = previewed.output;
    }
}

/// Scalar outputs produced on a single observation of `JackAndJill`.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct JackAndJillResult {
    pub jack: f64,
    pub jill: f64,
    pub osc: f64,
}

fn unavailable_output() -> JackAndJillResult {
    JackAndJillResult {
        jack: f64::NAN,
        jill: f64::NAN,
        osc: f64::NAN,
    }
}

/// Snapshot of `JackAndJill` internal streaming state.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct JackAndJillState {
    pub accepted_samples: usize,
    pub diff_count: usize,
    pub jack_period: f64,
    pub jill_period: f64,
    pub jack_rms: f64,
    pub jill_rms: f64,
    pub jack_roc: f64,
    pub jill_roc: f64,
}

/// Validated parameters stored on a `JackAndJill` instance.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ResolvedJackAndJillParams {
    pub period0: f64,
    pub rms_length: usize,
}

/// John F. Ehlers' Jack and Jill (`JNJ`, TASC December 2026) indicator.
pub struct JackAndJill {
    line: LineIndicator,
    metadata: Metadata,
    parameters: ResolvedJackAndJillParams,
    samples_seen: usize,
    jack_smoother: SuperSmoother,
    jill_smoother: SuperSmoother,
    jack_period: f64,
    jill_period: f64,
    jack_rms: f64,
    jill_rms: f64,
    jack_roc: f64,
    jill_roc: f64,
    previous_jack: f64,
    previous_jill: f64,
    has_previous: bool,
    jack_diff_ring: Vec<f64>,
    jill_diff_ring: Vec<f64>,
    ring_next: usize,
    diff_count: usize,
    last_output: JackAndJillResult,
}

impl JackAndJill {
    /// Creates a new `JackAndJill` instance with validated parameters.
    pub fn new(params: &JackAndJillParams) -> Result<Self, String> {
        if !params.period0.is_finite() || params.period0 < MIN_PERIOD0 {
            return Err(
                "invalid jack and jill parameters: period0 must be finite and >= 2.0".to_string(),
            );
        }
        if params.rms_length < MIN_RMS_LENGTH {
            return Err(
                "invalid jack and jill parameters: rms_length must be an integer >= 1".to_string(),
            );
        }

        let rms_length_usize = params.rms_length as usize;
        let normalized_period0 = if params.period0 == 0.0 {
            0.0
        } else {
            params.period0
        };

        let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);

        let bar_func = bar_component_value(bar_comp);
        let quote_func = quote_component_value(quote_comp);
        let trade_func = trade_component_value(trade_comp);

        let mnemonic_jack = mnemonic(params);
        let description_jack = format!("Jack and Jill {mnemonic_jack}");
        let mnemonic_jill = jill_mnemonic(params);
        let description_jill = format!("Jack and Jill contra-adaptive smoother {mnemonic_jill}");
        let mnemonic_osc = osc_mnemonic(params);
        let description_osc = format!("Jack and Jill oscillator {mnemonic_osc}");
        let mnemonic_band = band_mnemonic(params);
        let description_band = format!("Jack and Jill band {mnemonic_band}");

        let metadata = build_metadata(
            Identifier::JackAndJill,
            &mnemonic_jack,
            &description_jack,
            &[
                OutputText {
                    mnemonic: mnemonic_jack.clone(),
                    description: description_jack.clone(),
                },
                OutputText {
                    mnemonic: mnemonic_jill,
                    description: description_jill,
                },
                OutputText {
                    mnemonic: mnemonic_osc,
                    description: description_osc,
                },
                OutputText {
                    mnemonic: mnemonic_band,
                    description: description_band,
                },
            ],
        );

        Ok(Self {
            line: LineIndicator::new(
                mnemonic_jack,
                description_jack,
                bar_func,
                quote_func,
                trade_func,
            ),
            metadata,
            parameters: ResolvedJackAndJillParams {
                period0: normalized_period0,
                rms_length: rms_length_usize,
            },
            samples_seen: 0,
            jack_smoother: SuperSmoother::new(normalized_period0),
            jill_smoother: SuperSmoother::new(normalized_period0),
            jack_period: normalized_period0,
            jill_period: normalized_period0,
            jack_rms: 0.0,
            jill_rms: 0.0,
            jack_roc: 0.0,
            jill_roc: 0.0,
            previous_jack: 0.0,
            previous_jill: 0.0,
            has_previous: false,
            jack_diff_ring: vec![0.0; rms_length_usize],
            jill_diff_ring: vec![0.0; rms_length_usize],
            ring_next: 0,
            diff_count: 0,
            last_output: unavailable_output(),
        })
    }

    /// Creates a new `JackAndJill` instance with default Ehlers December 2026 settings.
    pub fn new_default() -> Result<Self, String> {
        Self::new(&JackAndJillParams::default())
    }

    /// Resets streaming state while retaining validated parameters.
    pub fn reset(&mut self) {
        self.samples_seen = 0;
        self.jack_smoother.reset();
        self.jill_smoother.reset();
        self.jack_period = self.parameters.period0;
        self.jill_period = self.parameters.period0;
        self.jack_rms = 0.0;
        self.jill_rms = 0.0;
        self.jack_roc = 0.0;
        self.jill_roc = 0.0;
        self.previous_jack = 0.0;
        self.previous_jill = 0.0;
        self.has_previous = false;
        self.jack_diff_ring.fill(0.0);
        self.jill_diff_ring.fill(0.0);
        self.ring_next = 0;
        self.diff_count = 0;
        self.last_output = unavailable_output();
    }

    /// Validated configuration snapshot.
    pub fn parameters(&self) -> ResolvedJackAndJillParams {
        self.parameters
    }

    /// Base critical period `period0` (`>= 2.0`).
    pub fn period0(&self) -> f64 {
        self.parameters.period0
    }

    /// Rolling RMS normalization length `rms_length` (`>= 1`).
    pub fn rms_length(&self) -> usize {
        self.parameters.rms_length
    }

    /// Number of initial bars returning `NaN` (`rms_length`).
    pub fn warmup_bars(&self) -> usize {
        self.parameters.rms_length
    }

    /// Number of valid finite samples processed since creation or last `reset()`.
    pub fn samples_seen(&self) -> usize {
        self.samples_seen
    }

    /// Active Jack critical period for the next observation.
    pub fn jack_period(&self) -> f64 {
        self.jack_period
    }

    /// Active Jill critical period for the next observation.
    pub fn jill_period(&self) -> f64 {
        self.jill_period
    }

    /// Most recently committed `Jack` value (`NaN` until primed).
    pub fn jack(&self) -> f64 {
        self.last_output.jack
    }

    /// Most recently committed `Jill` value (`NaN` until primed).
    pub fn jill(&self) -> f64 {
        self.last_output.jill
    }

    /// Most recently committed `Osc` (`Jack - Jill`) value (`NaN` until primed).
    pub fn osc(&self) -> f64 {
        self.last_output.osc
    }

    /// Most recently committed `(jack, jill, osc)` triple.
    pub fn output(&self) -> JackAndJillResult {
        self.last_output
    }

    /// Immutable snapshot of internal state.
    pub fn state(&self) -> JackAndJillState {
        JackAndJillState {
            accepted_samples: self.samples_seen,
            diff_count: self.diff_count,
            jack_period: self.jack_period,
            jill_period: self.jill_period,
            jack_rms: self.jack_rms,
            jill_rms: self.jill_rms,
            jack_roc: self.jack_roc,
            jill_roc: self.jill_roc,
        }
    }

    /// Consumes one scalar sample without panicking, preserving state on error or `NaN`.
    pub fn try_update(&mut self, sample: f64) -> Result<JackAndJillResult, String> {
        if sample.is_infinite() {
            return Err("sample must not be infinite".to_string());
        }
        if sample.is_nan() {
            return Ok(unavailable_output());
        }

        let jack_preview = self.jack_smoother.preview(sample, self.jack_period);
        let jill_preview = self.jill_smoother.preview(sample, self.jill_period);
        let jack_value = jack_preview.output;
        let jill_value = jill_preview.output;
        if !jack_value.is_finite() || !jill_value.is_finite() {
            return Err("smoother arithmetic overflow".to_string());
        }

        if !self.has_previous {
            self.jack_smoother.commit(sample, jack_preview);
            self.jill_smoother.commit(sample, jill_preview);
            self.previous_jack = jack_value;
            self.previous_jill = jill_value;
            self.has_previous = true;
            self.samples_seen += 1;
            let unprimed = unavailable_output();
            self.last_output = unprimed;
            return Ok(unprimed);
        }

        let jack_diff = jack_value - self.previous_jack;
        let jill_diff = jill_value - self.previous_jill;
        if !jack_diff.is_finite() || !jill_diff.is_finite() {
            return Err("difference arithmetic overflow".to_string());
        }

        let capacity = self.parameters.rms_length;
        let slot = self.ring_next;
        let prospective_diff_count = if self.diff_count < capacity {
            self.diff_count + 1
        } else {
            capacity
        };

        if prospective_diff_count < capacity {
            self.jack_smoother.commit(sample, jack_preview);
            self.jill_smoother.commit(sample, jill_preview);
            self.previous_jack = jack_value;
            self.previous_jill = jill_value;
            self.jack_diff_ring[slot] = jack_diff;
            self.jill_diff_ring[slot] = jill_diff;
            self.ring_next = (slot + 1) % capacity;
            self.diff_count = prospective_diff_count;
            self.samples_seen += 1;
            let unprimed = unavailable_output();
            self.last_output = unprimed;
            return Ok(unprimed);
        }

        let mut jack_sum_sq = 0.0 + jack_diff * jack_diff;
        let mut jill_sum_sq = 0.0 + jill_diff * jill_diff;
        for offset in 1..capacity {
            let ring_index = (slot + capacity - offset) % capacity;
            let jack_entry = self.jack_diff_ring[ring_index];
            let jill_entry = self.jill_diff_ring[ring_index];
            jack_sum_sq += jack_entry * jack_entry;
            jill_sum_sq += jill_entry * jill_entry;
        }
        if !jack_sum_sq.is_finite() || !jill_sum_sq.is_finite() {
            return Err("rms sum of squares overflow".to_string());
        }

        let capacity_f64 = capacity as f64;
        let mut next_jack_rms = self.jack_rms;
        if jack_sum_sq != 0.0 {
            next_jack_rms = (jack_sum_sq / capacity_f64).sqrt();
        }
        let mut next_jill_rms = self.jill_rms;
        if jill_sum_sq != 0.0 {
            next_jill_rms = (jill_sum_sq / capacity_f64).sqrt();
        }

        let mut next_jack_roc = self.jack_roc;
        if next_jack_rms != 0.0 {
            next_jack_roc = (jack_diff / next_jack_rms).abs();
        }
        if next_jack_roc > ROC_CEILING {
            next_jack_roc = ROC_CEILING;
        }

        let mut next_jill_roc = self.jill_roc;
        if next_jill_rms != 0.0 {
            next_jill_roc = (jill_diff / next_jill_rms).abs();
        }
        if next_jill_roc > ROC_CEILING {
            next_jill_roc = ROC_CEILING;
        }

        let jack_factor = 1.0 - PERIOD_FEEDBACK_WEIGHT * next_jack_roc;
        let mut next_jack_period = (self.parameters.period0 * jack_factor) * jack_factor;
        if next_jack_period < MIN_PERIOD0 {
            next_jack_period = MIN_PERIOD0;
        }

        let jill_factor = 1.0 + PERIOD_FEEDBACK_WEIGHT * next_jill_roc;
        let next_jill_period = (self.parameters.period0 * jill_factor) * jill_factor;

        let osc_value = jack_value - jill_value;
        if !next_jack_period.is_finite() || !next_jill_period.is_finite() || !osc_value.is_finite()
        {
            return Err("period feedback overflow".to_string());
        }

        self.jack_smoother.commit(sample, jack_preview);
        self.jill_smoother.commit(sample, jill_preview);
        self.previous_jack = jack_value;
        self.previous_jill = jill_value;
        self.jack_diff_ring[slot] = jack_diff;
        self.jill_diff_ring[slot] = jill_diff;
        self.ring_next = (slot + 1) % capacity;
        self.diff_count = prospective_diff_count;
        self.samples_seen += 1;
        self.jack_rms = next_jack_rms;
        self.jill_rms = next_jill_rms;
        self.jack_roc = next_jack_roc;
        self.jill_roc = next_jill_roc;
        self.jack_period = next_jack_period;
        self.jill_period = next_jill_period;

        let computed = JackAndJillResult {
            jack: jack_value,
            jill: jill_value,
            osc: osc_value,
        };
        self.last_output = computed;
        Ok(computed)
    }

    /// Consumes one scalar sample, panicking on infinite or overflowing arithmetic.
    pub fn update(&mut self, sample: f64) -> JackAndJillResult {
        self.try_update(sample)
            .unwrap_or_else(|reason| panic!("JackAndJill::update failed: {reason}"))
    }
}

fn wrap_entity(timestamp: i64, computed: JackAndJillResult) -> Output {
    let band_item = if computed.jack.is_nan() || computed.jill.is_nan() {
        Band::empty(timestamp)
    } else {
        Band::new(timestamp, computed.jack, computed.jill)
    };
    vec![
        Box::new(Scalar::new(timestamp, computed.jack)),
        Box::new(Scalar::new(timestamp, computed.jill)),
        Box::new(Scalar::new(timestamp, computed.osc)),
        Box::new(band_item),
    ]
}

impl Indicator for JackAndJill {
    fn is_primed(&self) -> bool {
        self.diff_count >= self.parameters.rms_length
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
    use crate::entities::bar::Bar;
    use crate::entities::bar_component::BarComponent;
    use crate::entities::quote::Quote;
    use crate::entities::quote_component::QuoteComponent;
    use crate::entities::scalar::Scalar;
    use crate::entities::trade::Trade;
    use crate::entities::trade_component::TradeComponent;
    use crate::indicators::core::adaptivity::Adaptivity;
    use crate::indicators::core::descriptor::descriptor_of;
    use crate::indicators::core::identifier::Identifier;
    use crate::indicators::core::indicator::Indicator;
    use crate::indicators::core::input_requirement::InputRequirement;
    use crate::indicators::core::outputs::band::Band;
    use crate::indicators::core::outputs::shape::Shape;
    use crate::indicators::core::pane::Pane;
    use crate::indicators::core::role::Role;
    use crate::indicators::core::volume_usage::VolumeUsage;
    use crate::indicators::john_ehlers::jack_and_jill::testdata::testdata as fixtures;
    use crate::indicators::john_ehlers::jack_and_jill::{
        band_mnemonic, default_params, jill_mnemonic, mnemonic, osc_mnemonic, JackAndJill,
        JackAndJillOutput, JackAndJillParams, JackAndJillResult, OMEGA_FACTOR,
    };

    const FIXTURE_TOLERANCE: f64 = 1e-13;
    const ORACLE_TOLERANCE: f64 = 1e-14;

    fn assert_scalar(actual: f64, expected: f64, tolerance: f64, label: &str) {
        if expected.is_nan() {
            assert!(actual.is_nan(), "{label}: expected NaN, got {actual}");
            return;
        }
        assert!(!actual.is_nan(), "{label}: expected {expected}, got NaN");
        let scale = expected.abs().max(1.0);
        let diff = (actual - expected).abs();
        assert!(
            diff <= tolerance * scale,
            "{label}: expected {expected}, got {actual} (diff {diff}, limit {})",
            tolerance * scale
        );
    }

    fn chronological_oracle(
        prices: &[f64],
        period0: f64,
        rms_length: usize,
    ) -> Vec<JackAndJillResult> {
        let count = prices.len();
        let mut jack_series = vec![0.0; count];
        let mut jill_series = vec![0.0; count];
        let mut results = Vec::with_capacity(count);

        let mut jack_period = period0;
        let mut jill_period = period0;
        let mut jack_rms = 0.0_f64;
        let mut jill_rms = 0.0_f64;
        let mut jack_roc = 0.0_f64;
        let mut jill_roc = 0.0_f64;

        let step_coeffs = |period: f64| -> (f64, f64, f64) {
            let omega = OMEGA_FACTOR / period;
            let pole_radius = (-omega).exp();
            let coeff_c1 = if pole_radius == 0.0 {
                0.0
            } else {
                (2.0 * pole_radius) * omega.cos()
            };
            let coeff_c2 = pole_radius * pole_radius;
            let coeff_a0 = ((1.0 - coeff_c1) + coeff_c2) / 2.0;
            (coeff_a0, coeff_c1, coeff_c2)
        };

        for bar_index in 0..count {
            let price = prices[bar_index];
            if bar_index < 3 {
                jack_series[bar_index] = price;
                jill_series[bar_index] = price;
            } else {
                let (jack_a0, jack_c1, jack_c2) = step_coeffs(jack_period);
                let (jill_a0, jill_c1, jill_c2) = step_coeffs(jill_period);
                jack_series[bar_index] = (jack_a0 * (price + prices[bar_index - 1])
                    + jack_c1 * jack_series[bar_index - 1])
                    - jack_c2 * jack_series[bar_index - 2];
                jill_series[bar_index] = (jill_a0 * (price + prices[bar_index - 1])
                    + jill_c1 * jill_series[bar_index - 1])
                    - jill_c2 * jill_series[bar_index - 2];
            }

            if bar_index < rms_length {
                results.push(JackAndJillResult {
                    jack: f64::NAN,
                    jill: f64::NAN,
                    osc: f64::NAN,
                });
                continue;
            }

            let mut jack_sum_sq = 0.0_f64;
            let mut jill_sum_sq = 0.0_f64;
            for lag in 0..rms_length {
                let cursor = bar_index - lag;
                let jack_diff = jack_series[cursor] - jack_series[cursor - 1];
                let jill_diff = jill_series[cursor] - jill_series[cursor - 1];
                jack_sum_sq += jack_diff * jack_diff;
                jill_sum_sq += jill_diff * jill_diff;
            }

            if jack_sum_sq != 0.0 {
                jack_rms = (jack_sum_sq / rms_length as f64).sqrt();
            }
            if jill_sum_sq != 0.0 {
                jill_rms = (jill_sum_sq / rms_length as f64).sqrt();
            }

            let current_jack_diff = jack_series[bar_index] - jack_series[bar_index - 1];
            let current_jill_diff = jill_series[bar_index] - jill_series[bar_index - 1];

            if jack_rms != 0.0 {
                jack_roc = (current_jack_diff / jack_rms).abs().min(2.0);
            }
            if jill_rms != 0.0 {
                jill_roc = (current_jill_diff / jill_rms).abs().min(2.0);
            }

            let jack_factor = 1.0 - 0.5 * jack_roc;
            jack_period = ((period0 * jack_factor) * jack_factor).max(2.0);
            let jill_factor = 1.0 + 0.5 * jill_roc;
            jill_period = (period0 * jill_factor) * jill_factor;

            results.push(JackAndJillResult {
                jack: jack_series[bar_index],
                jill: jill_series[bar_index],
                osc: jack_series[bar_index] - jill_series[bar_index],
            });
        }

        results
    }

    #[test]
    fn test_all_twenty_reference_cases() {
        let closes = fixtures::test_input();
        assert_eq!(closes.len(), 252);

        let cases: Vec<(
            &str,
            f64,
            i32,
            Vec<f64>,
            Vec<f64>,
            Vec<f64>,
        )> = vec![
            (
                "P20_R81",
                20.0,
                81,
                fixtures::expected_p20_r81_jack(),
                fixtures::expected_p20_r81_jill(),
                fixtures::expected_p20_r81_osc(),
            ),
            (
                "P2_R81",
                2.0,
                81,
                fixtures::expected_p2_r81_jack(),
                fixtures::expected_p2_r81_jill(),
                fixtures::expected_p2_r81_osc(),
            ),
            (
                "P4_R81",
                4.0,
                81,
                fixtures::expected_p4_r81_jack(),
                fixtures::expected_p4_r81_jill(),
                fixtures::expected_p4_r81_osc(),
            ),
            (
                "P7_5_R15",
                7.5,
                15,
                fixtures::expected_p7_5_r15_jack(),
                fixtures::expected_p7_5_r15_jill(),
                fixtures::expected_p7_5_r15_osc(),
            ),
            (
                "P10_R81",
                10.0,
                81,
                fixtures::expected_p10_r81_jack(),
                fixtures::expected_p10_r81_jill(),
                fixtures::expected_p10_r81_osc(),
            ),
            (
                "P12_R81",
                12.0,
                81,
                fixtures::expected_p12_r81_jack(),
                fixtures::expected_p12_r81_jill(),
                fixtures::expected_p12_r81_osc(),
            ),
            (
                "P12_5_R81",
                12.5,
                81,
                fixtures::expected_p12_5_r81_jack(),
                fixtures::expected_p12_5_r81_jill(),
                fixtures::expected_p12_5_r81_osc(),
            ),
            (
                "P14_R20",
                14.0,
                20,
                fixtures::expected_p14_r20_jack(),
                fixtures::expected_p14_r20_jill(),
                fixtures::expected_p14_r20_osc(),
            ),
            (
                "P30_R81",
                30.0,
                81,
                fixtures::expected_p30_r81_jack(),
                fixtures::expected_p30_r81_jill(),
                fixtures::expected_p30_r81_osc(),
            ),
            (
                "P40_R81",
                40.0,
                81,
                fixtures::expected_p40_r81_jack(),
                fixtures::expected_p40_r81_jill(),
                fixtures::expected_p40_r81_osc(),
            ),
            (
                "P60_R81",
                60.0,
                81,
                fixtures::expected_p60_r81_jack(),
                fixtures::expected_p60_r81_jill(),
                fixtures::expected_p60_r81_osc(),
            ),
            (
                "P120_R81",
                120.0,
                81,
                fixtures::expected_p120_r81_jack(),
                fixtures::expected_p120_r81_jill(),
                fixtures::expected_p120_r81_osc(),
            ),
            (
                "P20_R1",
                20.0,
                1,
                fixtures::expected_p20_r1_jack(),
                fixtures::expected_p20_r1_jill(),
                fixtures::expected_p20_r1_osc(),
            ),
            (
                "P20_R2",
                20.0,
                2,
                fixtures::expected_p20_r2_jack(),
                fixtures::expected_p20_r2_jill(),
                fixtures::expected_p20_r2_osc(),
            ),
            (
                "P20_R10",
                20.0,
                10,
                fixtures::expected_p20_r10_jack(),
                fixtures::expected_p20_r10_jill(),
                fixtures::expected_p20_r10_osc(),
            ),
            (
                "P20_R20",
                20.0,
                20,
                fixtures::expected_p20_r20_jack(),
                fixtures::expected_p20_r20_jill(),
                fixtures::expected_p20_r20_osc(),
            ),
            (
                "P20_R50",
                20.0,
                50,
                fixtures::expected_p20_r50_jack(),
                fixtures::expected_p20_r50_jill(),
                fixtures::expected_p20_r50_osc(),
            ),
            (
                "P20_R120",
                20.0,
                120,
                fixtures::expected_p20_r120_jack(),
                fixtures::expected_p20_r120_jill(),
                fixtures::expected_p20_r120_osc(),
            ),
            (
                "P20_R251",
                20.0,
                251,
                fixtures::expected_p20_r251_jack(),
                fixtures::expected_p20_r251_jill(),
                fixtures::expected_p20_r251_osc(),
            ),
            (
                "P20_R252",
                20.0,
                252,
                fixtures::expected_p20_r252_jack(),
                fixtures::expected_p20_r252_jill(),
                fixtures::expected_p20_r252_osc(),
            ),
        ];

        for (case_name, period0, rms_length, expected_jack, expected_jill, expected_osc) in cases {
            let mut indicator = JackAndJill::new(&JackAndJillParams {
                period0,
                rms_length,
                ..Default::default()
            })
            .unwrap();
            let oracle = chronological_oracle(&closes, period0, rms_length as usize);

            for (bar_index, price) in closes.iter().copied().enumerate() {
                let computed = indicator.update(price);
                assert_eq!(indicator.is_primed(), bar_index >= rms_length as usize);

                assert_scalar(
                    computed.jack,
                    expected_jack[bar_index],
                    FIXTURE_TOLERANCE,
                    &format!("{case_name}[{bar_index}].jack"),
                );
                assert_scalar(
                    computed.jill,
                    expected_jill[bar_index],
                    FIXTURE_TOLERANCE,
                    &format!("{case_name}[{bar_index}].jill"),
                );
                assert_scalar(
                    computed.osc,
                    expected_osc[bar_index],
                    FIXTURE_TOLERANCE,
                    &format!("{case_name}[{bar_index}].osc"),
                );

                assert_scalar(
                    computed.jack,
                    oracle[bar_index].jack,
                    ORACLE_TOLERANCE,
                    &format!("{case_name}[{bar_index}].oracle_jack"),
                );
                assert_scalar(
                    computed.jill,
                    oracle[bar_index].jill,
                    ORACLE_TOLERANCE,
                    &format!("{case_name}[{bar_index}].oracle_jill"),
                );
                assert_scalar(
                    computed.osc,
                    oracle[bar_index].osc,
                    ORACLE_TOLERANCE,
                    &format!("{case_name}[{bar_index}].oracle_osc"),
                );
            }
        }
    }

    #[test]
    fn test_metadata_mnemonics_and_descriptor() {
        let defaults = default_params();
        assert_eq!(mnemonic(&defaults), "jnj(20, 81)");
        assert_eq!(jill_mnemonic(&defaults), "jnj-jill(20, 81)");
        assert_eq!(osc_mnemonic(&defaults), "jnj-osc(20, 81)");
        assert_eq!(band_mnemonic(&defaults), "jnj-band(20, 81)");

        let custom = JackAndJillParams {
            period0: 12.5,
            rms_length: 20,
            bar_component: Some(BarComponent::Median),
            quote_component: Some(QuoteComponent::Ask),
            trade_component: Some(TradeComponent::Volume),
        };
        assert_eq!(mnemonic(&custom), "jnj(12.5, 20, hl/2, a, v)");

        let instance = JackAndJill::new_default().unwrap();
        let meta = instance.metadata();
        assert_eq!(meta.identifier, Identifier::JackAndJill);
        assert_eq!(meta.mnemonic, "jnj(20, 81)");
        assert_eq!(meta.description, "Jack and Jill jnj(20, 81)");
        assert_eq!(meta.outputs.len(), 4);
        assert_eq!(meta.outputs[0].kind, JackAndJillOutput::Jack as i32);
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);
        assert_eq!(meta.outputs[1].kind, JackAndJillOutput::Jill as i32);
        assert_eq!(
            meta.outputs[1].description,
            "Jack and Jill contra-adaptive smoother jnj-jill(20, 81)"
        );
        assert_eq!(meta.outputs[2].kind, JackAndJillOutput::Osc as i32);
        assert_eq!(
            meta.outputs[2].description,
            "Jack and Jill oscillator jnj-osc(20, 81)"
        );
        assert_eq!(meta.outputs[3].kind, JackAndJillOutput::Band as i32);
        assert_eq!(meta.outputs[3].shape, Shape::Band);
        assert_eq!(
            meta.outputs[3].description,
            "Jack and Jill band jnj-band(20, 81)"
        );

        let desc = descriptor_of(Identifier::JackAndJill).unwrap();
        assert_eq!(desc.family, "John Ehlers");
        assert_eq!(desc.adaptivity, Adaptivity::Adaptive);
        assert_eq!(desc.input_requirement, InputRequirement::ScalarInput);
        assert_eq!(desc.volume_usage, VolumeUsage::NoVolume);
        assert_eq!(desc.outputs.len(), 4);
        assert_eq!(desc.outputs[0].role, Role::Smoother);
        assert_eq!(desc.outputs[0].pane, Pane::Price);
        assert_eq!(desc.outputs[1].role, Role::Smoother);
        assert_eq!(desc.outputs[1].pane, Pane::Price);
        assert_eq!(desc.outputs[2].role, Role::Oscillator);
        assert_eq!(desc.outputs[2].pane, Pane::Own);
        assert_eq!(desc.outputs[3].role, Role::Envelope);
        assert_eq!(desc.outputs[3].pane, Pane::Price);
    }

    #[test]
    fn test_entity_updates_and_band_ordering() {
        let opens = fixtures::test_open();
        let highs = fixtures::test_high();
        let lows = fixtures::test_low();
        let closes = fixtures::test_input();

        let mut indicator = JackAndJill::new(&JackAndJillParams {
            period0: 7.5,
            rms_length: 15,
            ..Default::default()
        })
        .unwrap();

        for bar_index in 0..40 {
            let bar_sample = Bar::new(
                bar_index as i64,
                opens[bar_index],
                highs[bar_index],
                lows[bar_index],
                closes[bar_index],
                1000.0,
            );
            let outputs = indicator.update_bar(&bar_sample);
            assert_eq!(outputs.len(), 4);
            let jack_scalar = outputs[0].downcast_ref::<Scalar>().unwrap();
            let jill_scalar = outputs[1].downcast_ref::<Scalar>().unwrap();
            let band_value = outputs[3].downcast_ref::<Band>().unwrap();
            if bar_index < 15 {
                assert!(band_value.is_empty());
            } else {
                assert!(!band_value.is_empty());
                assert!(band_value.lower <= band_value.upper);
                assert_eq!(band_value.lower, jack_scalar.value.min(jill_scalar.value));
                assert_eq!(band_value.upper, jack_scalar.value.max(jill_scalar.value));
            }
        }

        let quote_sample = Quote::new(500, 108.0, 110.0, 10.0, 10.0);
        let quote_out = indicator.update_quote(&quote_sample);
        assert!(!quote_out[3].downcast_ref::<Band>().unwrap().is_empty());

        let trade_sample = Trade::new(600, 109.5, 25.0);
        let trade_out = indicator.update_trade(&trade_sample);
        assert!(!trade_out[3].downcast_ref::<Band>().unwrap().is_empty());

        let scalar_sample = Scalar::new(700, 110.0);
        let scalar_out = indicator.update_scalar(&scalar_sample);
        assert!(!scalar_out[3].downcast_ref::<Band>().unwrap().is_empty());
    }

    #[test]
    fn test_validation_state_safety_and_reset() {
        assert!(JackAndJill::new(&JackAndJillParams {
            period0: 1.999,
            ..Default::default()
        })
        .is_err());
        assert!(JackAndJill::new(&JackAndJillParams {
            period0: f64::NAN,
            ..Default::default()
        })
        .is_err());
        assert!(JackAndJill::new(&JackAndJillParams {
            period0: f64::INFINITY,
            ..Default::default()
        })
        .is_err());
        assert!(JackAndJill::new(&JackAndJillParams {
            rms_length: 0,
            ..Default::default()
        })
        .is_err());

        let closes = fixtures::test_input();
        let mut indicator = JackAndJill::new_default().unwrap();
        let mut first_run = Vec::with_capacity(100);
        for price in closes.iter().copied().take(100) {
            first_run.push(indicator.update(price));
        }

        let snapshot = indicator.state();
        let nan_result = indicator.try_update(f64::NAN).unwrap();
        assert!(nan_result.jack.is_nan());
        assert!(nan_result.jill.is_nan());
        assert!(nan_result.osc.is_nan());
        assert_eq!(indicator.state(), snapshot);

        assert!(indicator.try_update(f64::INFINITY).is_err());
        assert_eq!(indicator.state(), snapshot);
        assert!(indicator.try_update(f64::NEG_INFINITY).is_err());
        assert_eq!(indicator.state(), snapshot);

        let mut overflow_indicator = JackAndJill::new(&JackAndJillParams {
            period0: 20.0,
            rms_length: 1,
            ..Default::default()
        })
        .unwrap();
        let _ = overflow_indicator.try_update(1e200).unwrap();
        let overflow_snapshot = overflow_indicator.state();
        assert!(overflow_indicator.try_update(-1e200).is_err());
        assert_eq!(overflow_indicator.state(), overflow_snapshot);

        indicator.reset();
        assert!(!indicator.is_primed());
        assert_eq!(indicator.samples_seen(), 0);
        for (bar_index, price) in closes.iter().copied().take(100).enumerate() {
            let replayed = indicator.update(price);
            if first_run[bar_index].jack.is_nan() {
                assert!(replayed.jack.is_nan());
            } else {
                assert_eq!(replayed, first_run[bar_index]);
            }
        }
    }
}
