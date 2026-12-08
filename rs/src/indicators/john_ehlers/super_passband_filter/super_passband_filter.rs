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

pub const DEFAULT_PERIOD1: f64 = 40.0;
pub const DEFAULT_PERIOD2: f64 = 60.0;
pub const DEFAULT_RMS_WINDOW: i32 = 50;
const MIN_PERIOD_EXCLUSIVE: f64 = 2.5;
const MIN_RMS_WINDOW: i32 = 1;
const HEURISTIC_ALPHA_FACTOR: f64 = 5.0;

/// Describes the outputs of Ehlers' `SuperPassbandFilter` indicator.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum SuperPassbandFilterOutput {
    /// The two-EMA difference passband waveform.
    Passband = 1,
    /// The positive root-mean-square trigger level (`+RMS`).
    Rms = 2,
    /// The negative root-mean-square trigger level (`-RMS`).
    NegativeRms = 3,
    /// The composite `(-RMS, +RMS)` trigger envelope band.
    Band = 4,
}

pub type OutputKind = SuperPassbandFilterOutput;

impl SuperPassbandFilterOutput {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Passband => "passband",
            Self::Rms => "rms",
            Self::NegativeRms => "negativeRms",
            Self::Band => "band",
        }
    }
}

impl std::fmt::Display for SuperPassbandFilterOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

/// Parameters to create a `SuperPassbandFilter` instance.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct SuperPassbandFilterParams {
    /// First EMA heuristic critical period in bars (`> 2.5`). Default is `40.0`.
    pub period1: f64,
    /// Second EMA heuristic critical period in bars (`> 2.5`). Default is `60.0`.
    pub period2: f64,
    /// Rolling window length and divisor for the passband RMS calculation (`>= 1`). Default is `50`.
    pub rms_window: i32,
    /// Bar component to extract (`None` defaults to `Close` and is omitted from the mnemonic).
    pub bar_component: Option<BarComponent>,
    /// Quote component to extract (`None` defaults to `Mid` and is omitted from the mnemonic).
    pub quote_component: Option<QuoteComponent>,
    /// Trade component to extract (`None` defaults to `Price` and is omitted from the mnemonic).
    pub trade_component: Option<TradeComponent>,
}

pub type Params = SuperPassbandFilterParams;

impl Default for SuperPassbandFilterParams {
    fn default() -> Self {
        Self {
            period1: DEFAULT_PERIOD1,
            period2: DEFAULT_PERIOD2,
            rms_window: DEFAULT_RMS_WINDOW,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Returns default Ehlers July 2016 Super Passband Filter parameters.
pub fn default_params() -> SuperPassbandFilterParams {
    SuperPassbandFilterParams::default()
}

fn format_number(number: f64) -> String {
    let normalized = if number == 0.0 { 0.0 } else { number };
    format!("{normalized}")
}

fn format_mnemonic(prefix: &str, params: &SuperPassbandFilterParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    let period1_text = format_number(params.period1);
    let period2_text = format_number(params.period2);
    format!("{prefix}({period1_text}, {period2_text}, {}{suffix})", params.rms_window)
}

/// Formats the primary passband mnemonic (`spbf(...)`).
pub fn mnemonic(params: &SuperPassbandFilterParams) -> String {
    format_mnemonic("spbf", params)
}

/// Formats the positive RMS mnemonic (`spbf-rms(...)`).
pub fn rms_mnemonic(params: &SuperPassbandFilterParams) -> String {
    format_mnemonic("spbf-rms", params)
}

/// Formats the negative RMS mnemonic (`spbf-neg-rms(...)`).
pub fn negative_rms_mnemonic(params: &SuperPassbandFilterParams) -> String {
    format_mnemonic("spbf-neg-rms", params)
}

/// Formats the composite band mnemonic (`spbf-band(...)`).
pub fn band_mnemonic(params: &SuperPassbandFilterParams) -> String {
    format_mnemonic("spbf-band", params)
}

/// Scalar outputs produced on a single observation of `SuperPassbandFilter`.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct PassbandOutput {
    pub passband: f64,
    pub rms: f64,
    pub negative_rms: f64,
}

fn unavailable_output() -> PassbandOutput {
    PassbandOutput {
        passband: f64::NAN,
        rms: f64::NAN,
        negative_rms: f64::NAN,
    }
}

/// Snapshot of `SuperPassbandFilter` internal streaming state.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct SuperPassbandFilterState {
    pub accepted_samples: usize,
    pub price1: f64,
    pub pb1: f64,
    pub pb2: f64,
}

/// Validated parameters stored on a `SuperPassbandFilter` instance.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ResolvedSuperPassbandFilterParams {
    pub period1: f64,
    pub period2: f64,
    pub rms_window: usize,
}

/// John F. Ehlers' Super Passband Filter (`SPBF`, TASC July 2016).
pub struct SuperPassbandFilter {
    line: LineIndicator,
    metadata: Metadata,
    parameters: ResolvedSuperPassbandFilterParams,
    prime_count: usize,
    q1: f64,
    q2: f64,
    input0: f64,
    input1: f64,
    feedback1: f64,
    feedback2: f64,
    rms_ring: Vec<f64>,
    ring_head: usize,
    samples_seen: usize,
    price1: f64,
    pb1: f64,
    pb2: f64,
    last_output: PassbandOutput,
}

impl SuperPassbandFilter {
    /// Creates a new `SuperPassbandFilter` instance with validated parameters.
    pub fn new(params: &SuperPassbandFilterParams) -> Result<Self, String> {
        if !params.period1.is_finite() || params.period1 <= MIN_PERIOD_EXCLUSIVE {
            return Err(
                "invalid super passband filter parameters: period1 must be finite and greater than 2.5"
                    .to_string(),
            );
        }
        if !params.period2.is_finite() || params.period2 <= MIN_PERIOD_EXCLUSIVE {
            return Err(
                "invalid super passband filter parameters: period2 must be finite and greater than 2.5"
                    .to_string(),
            );
        }
        if params.rms_window < MIN_RMS_WINDOW {
            return Err(
                "invalid super passband filter parameters: rms_window must be an integer >= 1"
                    .to_string(),
            );
        }

        let window_usize = params.rms_window as usize;
        let prime_count = window_usize.max(2);

        let a1 = HEURISTIC_ALPHA_FACTOR / params.period1;
        let a2 = HEURISTIC_ALPHA_FACTOR / params.period2;
        let q1 = 1.0 - a1;
        let q2 = 1.0 - a2;
        let input0 = a1 - a2;
        let input1 = a2 * q1 - a1 * q2;
        let feedback1 = q1 + q2;
        let feedback2 = q1 * q2;

        let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);

        let bar_func = bar_component_value(bar_comp);
        let quote_func = quote_component_value(quote_comp);
        let trade_func = trade_component_value(trade_comp);

        let mnemonic_primary = mnemonic(params);
        let description_primary = format!("Super Passband Filter {mnemonic_primary}");
        let mnemonic_rms = rms_mnemonic(params);
        let description_rms = format!("Super Passband Filter RMS {mnemonic_rms}");
        let mnemonic_negative_rms = negative_rms_mnemonic(params);
        let description_negative_rms =
            format!("Super Passband Filter negative RMS {mnemonic_negative_rms}");
        let mnemonic_band = band_mnemonic(params);
        let description_band = format!("Super Passband Filter band {mnemonic_band}");

        let metadata = build_metadata(
            Identifier::SuperPassbandFilter,
            &mnemonic_primary,
            &description_primary,
            &[
                OutputText {
                    mnemonic: mnemonic_primary.clone(),
                    description: description_primary.clone(),
                },
                OutputText {
                    mnemonic: mnemonic_rms,
                    description: description_rms,
                },
                OutputText {
                    mnemonic: mnemonic_negative_rms,
                    description: description_negative_rms,
                },
                OutputText {
                    mnemonic: mnemonic_band,
                    description: description_band,
                },
            ],
        );

        let line = LineIndicator::new(
            mnemonic_primary,
            description_primary,
            bar_func,
            quote_func,
            trade_func,
        );

        Ok(Self {
            line,
            metadata,
            parameters: ResolvedSuperPassbandFilterParams {
                period1: params.period1,
                period2: params.period2,
                rms_window: window_usize,
            },
            prime_count,
            q1,
            q2,
            input0,
            input1,
            feedback1,
            feedback2,
            rms_ring: vec![0.0; window_usize],
            ring_head: 0,
            samples_seen: 0,
            price1: 0.0,
            pb1: 0.0,
            pb2: 0.0,
            last_output: unavailable_output(),
        })
    }

    /// Creates a new `SuperPassbandFilter` instance using default parameters.
    pub fn new_default() -> Result<Self, String> {
        Self::new(&default_params())
    }

    /// Alias for `new_default()`.
    pub fn default_instance() -> Result<Self, String> {
        Self::new_default()
    }

    /// Clears streaming history while retaining configured coefficients and ring allocation.
    pub fn reset(&mut self) {
        self.rms_ring.fill(0.0);
        self.ring_head = 0;
        self.samples_seen = 0;
        self.price1 = 0.0;
        self.pb1 = 0.0;
        self.pb2 = 0.0;
        self.last_output = unavailable_output();
    }

    pub fn parameters(&self) -> ResolvedSuperPassbandFilterParams {
        self.parameters
    }

    pub fn period1(&self) -> f64 {
        self.parameters.period1
    }

    pub fn period2(&self) -> f64 {
        self.parameters.period2
    }

    pub fn rms_window(&self) -> usize {
        self.parameters.rms_window
    }

    pub fn q1(&self) -> f64 {
        self.q1
    }

    pub fn q2(&self) -> f64 {
        self.q2
    }

    pub fn passband_warmup_bars(&self) -> usize {
        1
    }

    pub fn rms_warmup_bars(&self) -> usize {
        if self.parameters.rms_window <= 2 {
            1
        } else {
            self.parameters.rms_window - 1
        }
    }

    pub fn warmup_bars(&self) -> usize {
        self.rms_warmup_bars()
    }

    pub fn samples_seen(&self) -> usize {
        self.samples_seen
    }

    pub fn is_passband_primed(&self) -> bool {
        self.samples_seen >= 2
    }

    pub fn output(&self) -> PassbandOutput {
        self.last_output
    }

    pub fn passband(&self) -> f64 {
        self.last_output.passband
    }

    pub fn rms(&self) -> f64 {
        self.last_output.rms
    }

    pub fn negative_rms(&self) -> f64 {
        self.last_output.negative_rms
    }

    pub fn state(&self) -> SuperPassbandFilterState {
        SuperPassbandFilterState {
            accepted_samples: self.samples_seen,
            price1: self.price1,
            pb1: self.pb1,
            pb2: self.pb2,
        }
    }

    pub fn mnemonic_str(&self) -> &str {
        &self.line.mnemonic
    }

    /// Consumes one scalar sample, returning `Err` on infinite or overflowing arithmetic without mutating state.
    pub fn try_update(&mut self, sample: f64) -> Result<PassbandOutput, String> {
        if sample.is_infinite() {
            return Err("sample must be finite or NaN".to_string());
        }
        if sample.is_nan() {
            return Ok(unavailable_output());
        }

        let pb = if self.samples_seen == 0 {
            0.0
        } else {
            let candidate = self.input0 * sample
                + self.input1 * self.price1
                + self.feedback1 * self.pb1
                - self.feedback2 * self.pb2;
            if !candidate.is_finite() {
                return Err("passband arithmetic overflowed".to_string());
            }
            candidate
        };

        let prospective_count = self.samples_seen + 1;
        let rms = if prospective_count >= self.prime_count {
            let mut sum_squares = 0.0 + pb * pb;
            let mut cursor = self.ring_head;
            for _ in 1..self.parameters.rms_window {
                cursor = if cursor == 0 {
                    self.parameters.rms_window - 1
                } else {
                    cursor - 1
                };
                let entry = self.rms_ring[cursor];
                sum_squares = sum_squares + entry * entry;
            }
            if !sum_squares.is_finite() {
                return Err("rms sum of squares overflowed".to_string());
            }
            (sum_squares / (self.parameters.rms_window as f64)).sqrt()
        } else {
            f64::NAN
        };

        self.rms_ring[self.ring_head] = pb;
        self.ring_head = if self.ring_head + 1 == self.parameters.rms_window {
            0
        } else {
            self.ring_head + 1
        };
        self.price1 = sample;
        self.pb2 = self.pb1;
        self.pb1 = pb;
        self.samples_seen = prospective_count;

        let computed = PassbandOutput {
            passband: if prospective_count >= 2 { pb } else { f64::NAN },
            rms,
            negative_rms: -rms,
        };
        self.last_output = computed;

        Ok(computed)
    }

    /// Consumes one scalar sample, panicking on infinite or overflowing arithmetic.
    pub fn update(&mut self, sample: f64) -> PassbandOutput {
        self.try_update(sample)
            .unwrap_or_else(|reason| panic!("SuperPassbandFilter::update failed: {reason}"))
    }
}

fn wrap_entity(timestamp: i64, computed: PassbandOutput) -> Output {
    let band_item = if computed.negative_rms.is_nan() || computed.rms.is_nan() {
        Band::empty(timestamp)
    } else {
        Band::new(timestamp, computed.negative_rms, computed.rms)
    };
    vec![
        Box::new(Scalar::new(timestamp, computed.passband)),
        Box::new(Scalar::new(timestamp, computed.rms)),
        Box::new(Scalar::new(timestamp, computed.negative_rms)),
        Box::new(band_item),
    ]
}

impl Indicator for SuperPassbandFilter {
    fn is_primed(&self) -> bool {
        self.samples_seen >= self.prime_count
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
    use crate::indicators::john_ehlers::super_passband_filter::{
        band_mnemonic, default_params, mnemonic, negative_rms_mnemonic, rms_mnemonic, testdata,
        SuperPassbandFilter, SuperPassbandFilterOutput, SuperPassbandFilterParams,
    };

    const FIXTURE_TOLERANCE: f64 = 1e-13;

    fn assert_scalar(actual: f64, expected: f64, label: &str) {
        if expected.is_nan() {
            assert!(actual.is_nan(), "{label}: expected NaN, got {actual}");
            return;
        }
        assert!(!actual.is_nan(), "{label}: expected {expected}, got NaN");
        assert!(
            (actual - expected).abs() <= FIXTURE_TOLERANCE,
            "{label}: expected {expected}, got {actual} (diff {})",
            (actual - expected).abs()
        );
        if expected == 0.0 {
            assert_eq!(
                actual.is_sign_negative(),
                expected.is_sign_negative(),
                "{label}: zero sign mismatch"
            );
        }
    }

    #[test]
    fn test_all_twenty_reference_cases() {
        let closes = testdata::testdata::test_input();
        assert_eq!(closes.len(), 252);

        let cases: Vec<(
            &str,
            SuperPassbandFilterParams,
            Vec<f64>,
            Vec<f64>,
            Vec<f64>,
        )> = vec![
            (
                "P12_6_P210_W50",
                SuperPassbandFilterParams { period1: 2.6, period2: 10.0, rms_window: 50, ..Default::default() },
                testdata::expected_p12_6_p210_w50_pb(),
                testdata::expected_p12_6_p210_w50_rms(),
                testdata::expected_p12_6_p210_w50_neg_rms(),
            ),
            (
                "P13_P24_W50",
                SuperPassbandFilterParams { period1: 3.0, period2: 4.0, rms_window: 50, ..Default::default() },
                testdata::expected_p13_p24_w50_pb(),
                testdata::expected_p13_p24_w50_rms(),
                testdata::expected_p13_p24_w50_neg_rms(),
            ),
            (
                "P14_P23_W50",
                SuperPassbandFilterParams { period1: 4.0, period2: 3.0, rms_window: 50, ..Default::default() },
                testdata::expected_p14_p23_w50_pb(),
                testdata::expected_p14_p23_w50_rms(),
                testdata::expected_p14_p23_w50_neg_rms(),
            ),
            (
                "P15_P210_W50",
                SuperPassbandFilterParams { period1: 5.0, period2: 10.0, rms_window: 50, ..Default::default() },
                testdata::expected_p15_p210_w50_pb(),
                testdata::expected_p15_p210_w50_rms(),
                testdata::expected_p15_p210_w50_neg_rms(),
            ),
            (
                "P110_P220_W50",
                SuperPassbandFilterParams { period1: 10.0, period2: 20.0, rms_window: 50, ..Default::default() },
                testdata::expected_p110_p220_w50_pb(),
                testdata::expected_p110_p220_w50_rms(),
                testdata::expected_p110_p220_w50_neg_rms(),
            ),
            (
                "P120_P240_W50",
                SuperPassbandFilterParams { period1: 20.0, period2: 40.0, rms_window: 50, ..Default::default() },
                testdata::expected_p120_p240_w50_pb(),
                testdata::expected_p120_p240_w50_rms(),
                testdata::expected_p120_p240_w50_neg_rms(),
            ),
            (
                "P140_P260_W50",
                SuperPassbandFilterParams { period1: 40.0, period2: 60.0, rms_window: 50, ..Default::default() },
                testdata::expected_p140_p260_w50_pb(),
                testdata::expected_p140_p260_w50_rms(),
                testdata::expected_p140_p260_w50_neg_rms(),
            ),
            (
                "P160_P240_W50",
                SuperPassbandFilterParams { period1: 60.0, period2: 40.0, rms_window: 50, ..Default::default() },
                testdata::expected_p160_p240_w50_pb(),
                testdata::expected_p160_p240_w50_rms(),
                testdata::expected_p160_p240_w50_neg_rms(),
            ),
            (
                "P140_P240_W50",
                SuperPassbandFilterParams { period1: 40.0, period2: 40.0, rms_window: 50, ..Default::default() },
                testdata::expected_p140_p240_w50_pb(),
                testdata::expected_p140_p240_w50_rms(),
                testdata::expected_p140_p240_w50_neg_rms(),
            ),
            (
                "P140_P241_W50",
                SuperPassbandFilterParams { period1: 40.0, period2: 41.0, rms_window: 50, ..Default::default() },
                testdata::expected_p140_p241_w50_pb(),
                testdata::expected_p140_p241_w50_rms(),
                testdata::expected_p140_p241_w50_neg_rms(),
            ),
            (
                "P140_5_P260_5_W50",
                SuperPassbandFilterParams { period1: 40.5, period2: 60.5, rms_window: 50, ..Default::default() },
                testdata::expected_p140_5_p260_5_w50_pb(),
                testdata::expected_p140_5_p260_5_w50_rms(),
                testdata::expected_p140_5_p260_5_w50_neg_rms(),
            ),
            (
                "P180_P2120_W50",
                SuperPassbandFilterParams { period1: 80.0, period2: 120.0, rms_window: 50, ..Default::default() },
                testdata::expected_p180_p2120_w50_pb(),
                testdata::expected_p180_p2120_w50_rms(),
                testdata::expected_p180_p2120_w50_neg_rms(),
            ),
            (
                "P1150_P2200_W50",
                SuperPassbandFilterParams { period1: 150.0, period2: 200.0, rms_window: 50, ..Default::default() },
                testdata::expected_p1150_p2200_w50_pb(),
                testdata::expected_p1150_p2200_w50_rms(),
                testdata::expected_p1150_p2200_w50_neg_rms(),
            ),
            (
                "P1200_P2252_W50",
                SuperPassbandFilterParams { period1: 200.0, period2: 252.0, rms_window: 50, ..Default::default() },
                testdata::expected_p1200_p2252_w50_pb(),
                testdata::expected_p1200_p2252_w50_rms(),
                testdata::expected_p1200_p2252_w50_neg_rms(),
            ),
            (
                "P140_P260_W1",
                SuperPassbandFilterParams { period1: 40.0, period2: 60.0, rms_window: 1, ..Default::default() },
                testdata::expected_p140_p260_w1_pb(),
                testdata::expected_p140_p260_w1_rms(),
                testdata::expected_p140_p260_w1_neg_rms(),
            ),
            (
                "P140_P260_W2",
                SuperPassbandFilterParams { period1: 40.0, period2: 60.0, rms_window: 2, ..Default::default() },
                testdata::expected_p140_p260_w2_pb(),
                testdata::expected_p140_p260_w2_rms(),
                testdata::expected_p140_p260_w2_neg_rms(),
            ),
            (
                "P140_P260_W10",
                SuperPassbandFilterParams { period1: 40.0, period2: 60.0, rms_window: 10, ..Default::default() },
                testdata::expected_p140_p260_w10_pb(),
                testdata::expected_p140_p260_w10_rms(),
                testdata::expected_p140_p260_w10_neg_rms(),
            ),
            (
                "P140_P260_W100",
                SuperPassbandFilterParams { period1: 40.0, period2: 60.0, rms_window: 100, ..Default::default() },
                testdata::expected_p140_p260_w100_pb(),
                testdata::expected_p140_p260_w100_rms(),
                testdata::expected_p140_p260_w100_neg_rms(),
            ),
            (
                "P140_P260_W252",
                SuperPassbandFilterParams { period1: 40.0, period2: 60.0, rms_window: 252, ..Default::default() },
                testdata::expected_p140_p260_w252_pb(),
                testdata::expected_p140_p260_w252_rms(),
                testdata::expected_p140_p260_w252_neg_rms(),
            ),
            (
                "P140_P260_W300",
                SuperPassbandFilterParams { period1: 40.0, period2: 60.0, rms_window: 300, ..Default::default() },
                testdata::expected_p140_p260_w300_pb(),
                testdata::expected_p140_p260_w300_rms(),
                testdata::expected_p140_p260_w300_neg_rms(),
            ),
        ];
        assert_eq!(cases.len(), 20);

        for (name, parameters, expected_pb, expected_rms, expected_neg_rms) in cases {
            let mut indicator = SuperPassbandFilter::new(&parameters).unwrap();
            let window_usize = parameters.rms_window as usize;
            let expected_warmup = if window_usize <= 2 { 1 } else { window_usize - 1 };
            assert_eq!(indicator.passband_warmup_bars(), 1);
            assert_eq!(indicator.warmup_bars(), expected_warmup);

            for (bar_index, &close_price) in closes.iter().enumerate() {
                let computed = indicator.update(close_price);
                assert_eq!(indicator.is_passband_primed(), bar_index >= 1);
                assert_eq!(indicator.is_primed(), bar_index >= expected_warmup);
                assert_scalar(computed.passband, expected_pb[bar_index], &format!("{name} pb[{bar_index}]"));
                assert_scalar(computed.rms, expected_rms[bar_index], &format!("{name} rms[{bar_index}]"));
                assert_scalar(
                    computed.negative_rms,
                    expected_neg_rms[bar_index],
                    &format!("{name} neg_rms[{bar_index}]"),
                );
            }

            assert_scalar(indicator.passband(), expected_pb[251], &format!("{name} getter pb"));
            assert_scalar(indicator.rms(), expected_rms[251], &format!("{name} getter rms"));
            assert_scalar(
                indicator.negative_rms(),
                expected_neg_rms[251],
                &format!("{name} getter neg_rms"),
            );
        }
    }

    #[test]
    fn test_mnemonics_metadata_validation_reset_and_entities() {
        let defaults = default_params();
        assert_eq!(mnemonic(&defaults), "spbf(40, 60, 50)");
        assert_eq!(rms_mnemonic(&defaults), "spbf-rms(40, 60, 50)");
        assert_eq!(negative_rms_mnemonic(&defaults), "spbf-neg-rms(40, 60, 50)");
        assert_eq!(band_mnemonic(&defaults), "spbf-band(40, 60, 50)");

        assert_eq!(
            mnemonic(&SuperPassbandFilterParams { period1: 40.5, period2: 60.5, rms_window: 50, ..Default::default() }),
            "spbf(40.5, 60.5, 50)"
        );
        assert_eq!(
            mnemonic(&SuperPassbandFilterParams { bar_component: Some(BarComponent::Median), ..Default::default() }),
            "spbf(40, 60, 50, hl/2)"
        );
        assert_eq!(
            rms_mnemonic(&SuperPassbandFilterParams { quote_component: Some(QuoteComponent::Bid), ..Default::default() }),
            "spbf-rms(40, 60, 50, b)"
        );
        assert_eq!(
            negative_rms_mnemonic(&SuperPassbandFilterParams { trade_component: Some(TradeComponent::Volume), ..Default::default() }),
            "spbf-neg-rms(40, 60, 50, v)"
        );
        assert_eq!(
            band_mnemonic(&SuperPassbandFilterParams {
                bar_component: Some(BarComponent::Typical),
                quote_component: Some(QuoteComponent::Ask),
                ..Default::default()
            }),
            "spbf-band(40, 60, 50, hlc/3, a)"
        );
        assert_eq!(
            mnemonic(&SuperPassbandFilterParams {
                bar_component: Some(BarComponent::Open),
                trade_component: Some(TradeComponent::Volume),
                ..Default::default()
            }),
            "spbf(40, 60, 50, o, v)"
        );
        assert_eq!(
            mnemonic(&SuperPassbandFilterParams {
                quote_component: Some(QuoteComponent::Weighted),
                trade_component: Some(TradeComponent::Volume),
                ..Default::default()
            }),
            "spbf(40, 60, 50, (bbs+aas)/(bs+as), v)"
        );
        assert_eq!(
            mnemonic(&SuperPassbandFilterParams {
                bar_component: Some(BarComponent::Average),
                quote_component: Some(QuoteComponent::Ask),
                trade_component: Some(TradeComponent::Volume),
                ..Default::default()
            }),
            "spbf(40, 60, 50, ohlc/4, a, v)"
        );

        let descriptor = descriptor_of(Identifier::SuperPassbandFilter).unwrap();
        assert_eq!(descriptor.family, "John Ehlers");
        assert_eq!(descriptor.adaptivity, Adaptivity::Static);
        assert_eq!(descriptor.input_requirement, InputRequirement::ScalarInput);
        assert_eq!(descriptor.volume_usage, VolumeUsage::NoVolume);
        assert_eq!(descriptor.outputs.len(), 4);
        assert_eq!(descriptor.outputs[0].role, Role::Oscillator);
        assert_eq!(descriptor.outputs[0].pane, Pane::Own);

        let mut indicator = SuperPassbandFilter::new_default().unwrap();
        let meta = indicator.metadata();
        assert_eq!(meta.identifier, Identifier::SuperPassbandFilter);
        assert_eq!(meta.mnemonic, "spbf(40, 60, 50)");
        assert_eq!(meta.outputs.len(), 4);
        assert_eq!(meta.outputs[0].kind, SuperPassbandFilterOutput::Passband as i32);
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);
        assert_eq!(meta.outputs[3].shape, Shape::Band);

        assert!(SuperPassbandFilter::new(&SuperPassbandFilterParams { period1: 2.5, ..Default::default() }).is_err());
        assert!(SuperPassbandFilter::new(&SuperPassbandFilterParams { period2: 2.5, ..Default::default() }).is_err());
        assert!(SuperPassbandFilter::new(&SuperPassbandFilterParams { rms_window: 0, ..Default::default() }).is_err());

        let closes = testdata::testdata::test_input();
        for &price in &closes[..55] {
            indicator.update(price);
        }
        let snapshot = indicator.state();
        let nan_out = indicator.update(f64::NAN);
        assert!(nan_out.passband.is_nan());
        assert!(nan_out.rms.is_nan());
        assert_eq!(indicator.state(), snapshot);
        assert!(indicator.try_update(f64::INFINITY).is_err());
        assert_eq!(indicator.state(), snapshot);

        indicator.reset();
        assert!(!indicator.is_primed());
        assert_eq!(indicator.samples_seen(), 0);

        let mut entity_ind = SuperPassbandFilter::new(&SuperPassbandFilterParams {
            period1: 10.0,
            period2: 20.0,
            rms_window: 3,
            bar_component: Some(BarComponent::Median),
            ..Default::default()
        })
        .unwrap();

        let opens = testdata::testdata::test_open();
        let highs = testdata::testdata::test_high();
        let lows = testdata::testdata::test_low();
        let bar0 = Bar::new(1000, opens[0], highs[0], lows[0], closes[0], 1000.0);
        let out0 = entity_ind.update_bar(&bar0);
        assert_eq!(out0.len(), 4);
        assert!(out0[3].downcast_ref::<Band>().unwrap().is_empty());

        let quote1 = Quote::new(2000, 99.0, 101.0, 10.0, 10.0);
        let out1 = entity_ind.update_quote(&quote1);
        assert!(out1[3].downcast_ref::<Band>().unwrap().is_empty());

        let trade2 = Trade::new(3000, 104.0, 50.0);
        let out2 = entity_ind.update_trade(&trade2);
        let band2 = out2[3].downcast_ref::<Band>().unwrap();
        assert!(!band2.is_empty());
        assert_eq!(band2.lower, out2[2].downcast_ref::<Scalar>().unwrap().value);
        assert_eq!(band2.upper, out2[1].downcast_ref::<Scalar>().unwrap().value);

        let scalar3 = Scalar::new(4000, 106.0);
        let out3 = entity_ind.update_scalar(&scalar3);
        assert!(!out3[3].downcast_ref::<Band>().unwrap().is_empty());
    }
}
