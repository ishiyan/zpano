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
use crate::indicators::core::outputs::band::Band;

const PASSTHROUGH_COUNT: usize = 3;

/// Describes the outputs of Ehlers' `UltimateBands` indicator.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum UltimateBandsOutput {
    /// The second-order Ultimate Smoother center line.
    Center = 1,
    /// The root-mean-square residual dispersion about zero (`SD`).
    StandardDeviation = 2,
    /// The upper band (`center + num_standard_deviations * standard_deviation`).
    Upper = 3,
    /// The lower band (`center - num_standard_deviations * standard_deviation`).
    Lower = 4,
    /// The composite envelope band pairing `lower` and `upper`.
    Band = 5,
}

pub type OutputKind = UltimateBandsOutput;

impl UltimateBandsOutput {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Center => "center",
            Self::StandardDeviation => "standardDeviation",
            Self::Upper => "upper",
            Self::Lower => "lower",
            Self::Band => "band",
        }
    }
}

impl std::fmt::Display for UltimateBandsOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

/// Parameters to create an `UltimateBands` instance.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct UltimateBandsParams {
    /// Shared Ultimate Smoother cutoff period and RMS residual window length (`>= 1`). Default is `20`.
    pub length: i32,
    /// Nonnegative finite RMS width scale factor (`>= 0.0`). Default is `1.0`.
    pub num_standard_deviations: f64,
    /// Bar component to extract (`None` defaults to `Close` and is omitted from the mnemonic).
    pub bar_component: Option<BarComponent>,
    /// Quote component to extract (`None` defaults to `Mid` and is omitted from the mnemonic).
    pub quote_component: Option<QuoteComponent>,
    /// Trade component to extract (`None` defaults to `Price` and is omitted from the mnemonic).
    pub trade_component: Option<TradeComponent>,
}

pub type Params = UltimateBandsParams;

impl Default for UltimateBandsParams {
    fn default() -> Self {
        Self {
            length: 20,
            num_standard_deviations: 1.0,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Returns default Ehlers May 2024 Ultimate Bands parameters (`length = 20`, `num_standard_deviations = 1.0`).
pub fn default_params() -> UltimateBandsParams {
    UltimateBandsParams::default()
}

fn format_number(number: f64) -> String {
    let normalized = if number == 0.0 { 0.0 } else { number };
    format!("{normalized}")
}

fn format_mnemonic(prefix: &str, params: &UltimateBandsParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    let multiplier_text = format_number(params.num_standard_deviations);
    format!("{prefix}({}, {multiplier_text}{suffix})", params.length)
}

/// Formats the primary center mnemonic (`ulb(...)`).
pub fn mnemonic(params: &UltimateBandsParams) -> String {
    format_mnemonic("ulb", params)
}

/// Formats the residual RMS dispersion mnemonic (`ulb-sd(...)`).
pub fn standard_deviation_mnemonic(params: &UltimateBandsParams) -> String {
    format_mnemonic("ulb-sd", params)
}

/// Formats the upper band mnemonic (`ulb-upper(...)`).
pub fn upper_mnemonic(params: &UltimateBandsParams) -> String {
    format_mnemonic("ulb-upper", params)
}

/// Formats the lower band mnemonic (`ulb-lower(...)`).
pub fn lower_mnemonic(params: &UltimateBandsParams) -> String {
    format_mnemonic("ulb-lower", params)
}

/// Formats the composite band mnemonic (`ulb-band(...)`).
pub fn band_mnemonic(params: &UltimateBandsParams) -> String {
    format_mnemonic("ulb-band", params)
}

/// Scalar outputs produced on a single observation of `UltimateBands`.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct BandsOutput {
    pub center: f64,
    pub standard_deviation: f64,
    pub upper: f64,
    pub lower: f64,
}

fn unavailable_output() -> BandsOutput {
    BandsOutput {
        center: f64::NAN,
        standard_deviation: f64::NAN,
        upper: f64::NAN,
        lower: f64::NAN,
    }
}

/// Snapshot of `UltimateBands` internal streaming state.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct UltimateBandsState {
    pub accepted_samples: usize,
    pub price_1: f64,
    pub price_2: f64,
    pub output_1: f64,
    pub output_2: f64,
    pub persistent_standard_deviation: f64,
}

/// Validated parameters stored on an `UltimateBands` instance.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ResolvedUltimateBandsParams {
    pub length: usize,
    pub num_standard_deviations: f64,
}

/// John F. Ehlers' Ultimate Bands (`ULB`, TASC May 2024).
pub struct UltimateBands {
    line: LineIndicator,
    metadata: Metadata,
    parameters: ResolvedUltimateBandsParams,
    c1: f64,
    c2: f64,
    c3: f64,
    squares_ring: Vec<f64>,
    ring_head: usize,
    samples_seen: usize,
    price_1: f64,
    price_2: f64,
    output_1: f64,
    output_2: f64,
    persistent_sd: f64,
    last_output: BandsOutput,
}

impl UltimateBands {
    /// Creates a new `UltimateBands` instance with validated parameters.
    pub fn new(params: &UltimateBandsParams) -> Result<Self, String> {
        if params.length < 1 {
            return Err(
                "invalid ultimate bands parameters: length must be an integer >= 1".to_string(),
            );
        }
        if !params.num_standard_deviations.is_finite() || params.num_standard_deviations < 0.0 {
            return Err(
                "invalid ultimate bands parameters: num_standard_deviations must be finite and >= 0"
                    .to_string(),
            );
        }

        let length_usize = params.length as usize;
        let length_float = params.length as f64;
        let angle = 2.0_f64.sqrt() * PI / length_float;
        let a1 = (-angle).exp();
        let c2 = 2.0 * a1 * angle.cos();
        let c3 = -a1 * a1;
        let c1 = (1.0 + c2 - c3) / 4.0;
        if !c1.is_finite() || !c2.is_finite() || !c3.is_finite() {
            return Err(
                "invalid ultimate bands parameters: smoother coefficients must be finite"
                    .to_string(),
            );
        }

        let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);

        let bar_func = bar_component_value(bar_comp);
        let quote_func = quote_component_value(quote_comp);
        let trade_func = trade_component_value(trade_comp);

        let mnemonic_center = mnemonic(params);
        let description_center = format!("Ultimate Bands {mnemonic_center}");
        let mnemonic_sd = standard_deviation_mnemonic(params);
        let description_sd = format!("Ultimate Bands standard deviation {mnemonic_sd}");
        let mnemonic_upper = upper_mnemonic(params);
        let description_upper = format!("Ultimate Bands upper {mnemonic_upper}");
        let mnemonic_lower = lower_mnemonic(params);
        let description_lower = format!("Ultimate Bands lower {mnemonic_lower}");
        let mnemonic_band = band_mnemonic(params);
        let description_band = format!("Ultimate Bands band {mnemonic_band}");

        let metadata = build_metadata(
            Identifier::UltimateBands,
            &mnemonic_center,
            &description_center,
            &[
                OutputText {
                    mnemonic: mnemonic_center.clone(),
                    description: description_center.clone(),
                },
                OutputText {
                    mnemonic: mnemonic_sd,
                    description: description_sd,
                },
                OutputText {
                    mnemonic: mnemonic_upper,
                    description: description_upper,
                },
                OutputText {
                    mnemonic: mnemonic_lower,
                    description: description_lower,
                },
                OutputText {
                    mnemonic: mnemonic_band,
                    description: description_band,
                },
            ],
        );

        let line = LineIndicator::new(
            mnemonic_center,
            description_center,
            bar_func,
            quote_func,
            trade_func,
        );

        Ok(Self {
            line,
            metadata,
            parameters: ResolvedUltimateBandsParams {
                length: length_usize,
                num_standard_deviations: params.num_standard_deviations,
            },
            c1,
            c2,
            c3,
            squares_ring: vec![0.0; length_usize],
            ring_head: 0,
            samples_seen: 0,
            price_1: 0.0,
            price_2: 0.0,
            output_1: 0.0,
            output_2: 0.0,
            persistent_sd: 0.0,
            last_output: unavailable_output(),
        })
    }

    /// Creates a new `UltimateBands` instance using default parameters.
    pub fn new_default() -> Result<Self, String> {
        Self::new(&default_params())
    }

    /// Alias for `new_default()`.
    pub fn default_instance() -> Result<Self, String> {
        Self::new_default()
    }

    /// Clears streaming history while retaining configured coefficients and ring allocation.
    pub fn reset(&mut self) {
        self.squares_ring.fill(0.0);
        self.ring_head = 0;
        self.samples_seen = 0;
        self.price_1 = 0.0;
        self.price_2 = 0.0;
        self.output_1 = 0.0;
        self.output_2 = 0.0;
        self.persistent_sd = 0.0;
        self.last_output = unavailable_output();
    }

    pub fn parameters(&self) -> ResolvedUltimateBandsParams {
        self.parameters
    }

    pub fn length(&self) -> usize {
        self.parameters.length
    }

    pub fn num_standard_deviations(&self) -> f64 {
        self.parameters.num_standard_deviations
    }

    pub fn warmup_bars(&self) -> usize {
        self.parameters.length - 1
    }

    pub fn samples_seen(&self) -> usize {
        self.samples_seen
    }

    pub fn output(&self) -> BandsOutput {
        self.last_output
    }

    pub fn center(&self) -> f64 {
        self.last_output.center
    }

    pub fn standard_deviation(&self) -> f64 {
        self.last_output.standard_deviation
    }

    pub fn upper(&self) -> f64 {
        self.last_output.upper
    }

    pub fn lower(&self) -> f64 {
        self.last_output.lower
    }

    pub fn state(&self) -> UltimateBandsState {
        UltimateBandsState {
            accepted_samples: self.samples_seen,
            price_1: self.price_1,
            price_2: self.price_2,
            output_1: self.output_1,
            output_2: self.output_2,
            persistent_standard_deviation: self.persistent_sd,
        }
    }

    pub fn mnemonic_str(&self) -> &str {
        &self.line.mnemonic
    }

    /// Consumes one scalar sample, returning `Err` on infinite or overflowing arithmetic without mutating state.
    pub fn try_update(&mut self, sample: f64) -> Result<BandsOutput, String> {
        if sample.is_infinite() {
            return Err("sample must be finite or NaN".to_string());
        }
        if sample.is_nan() {
            return Ok(unavailable_output());
        }

        let center = if self.samples_seen < PASSTHROUGH_COUNT {
            sample
        } else {
            (1.0 - self.c1) * sample
                + (2.0 * self.c1 - self.c2) * self.price_1
                - (self.c1 + self.c3) * self.price_2
                + self.c2 * self.output_1
                + self.c3 * self.output_2
        };

        if !center.is_finite() {
            return Err("indicator arithmetic overflowed".to_string());
        }

        let residual = sample - center;
        let square = residual * residual;
        if !square.is_finite() {
            return Err("residual square overflowed".to_string());
        }

        let prospective_count = self.samples_seen + 1;
        let mut next_sd = self.persistent_sd;

        let computed = if prospective_count < self.parameters.length {
            BandsOutput {
                center,
                standard_deviation: f64::NAN,
                upper: f64::NAN,
                lower: f64::NAN,
            }
        } else {
            let mut sum_squares = 0.0;
            sum_squares += square;
            let mut cursor = self.ring_head;
            for _ in 1..self.parameters.length {
                cursor = if cursor == 0 {
                    self.parameters.length - 1
                } else {
                    cursor - 1
                };
                sum_squares += self.squares_ring[cursor];
            }
            if !sum_squares.is_finite() {
                return Err("residual sum of squares overflowed".to_string());
            }

            if sum_squares != 0.0 {
                next_sd = (sum_squares / (self.parameters.length as f64)).sqrt();
            }

            let displacement = self.parameters.num_standard_deviations * next_sd;
            let upper = center + displacement;
            let lower = center - displacement;
            if !upper.is_finite() || !lower.is_finite() {
                return Err("band displacement overflowed".to_string());
            }
            BandsOutput {
                center,
                standard_deviation: next_sd,
                upper,
                lower,
            }
        };

        self.price_2 = self.price_1;
        self.price_1 = sample;
        self.output_2 = self.output_1;
        self.output_1 = center;
        self.squares_ring[self.ring_head] = square;
        self.ring_head = if self.ring_head + 1 == self.parameters.length {
            0
        } else {
            self.ring_head + 1
        };
        self.persistent_sd = next_sd;
        self.samples_seen = prospective_count;
        self.last_output = computed;

        Ok(computed)
    }

    /// Consumes one scalar sample, panicking on infinite or overflowing arithmetic.
    pub fn update(&mut self, sample: f64) -> BandsOutput {
        self.try_update(sample)
            .unwrap_or_else(|reason| panic!("UltimateBands::update failed: {reason}"))
    }
}

fn wrap_entity(timestamp: i64, computed: BandsOutput) -> Output {
    let band_item = if computed.lower.is_nan() || computed.upper.is_nan() {
        Band::empty(timestamp)
    } else {
        Band::new(timestamp, computed.lower, computed.upper)
    };
    vec![
        Box::new(Scalar::new(timestamp, computed.center)),
        Box::new(Scalar::new(timestamp, computed.standard_deviation)),
        Box::new(Scalar::new(timestamp, computed.upper)),
        Box::new(Scalar::new(timestamp, computed.lower)),
        Box::new(band_item),
    ]
}

impl Indicator for UltimateBands {
    fn is_primed(&self) -> bool {
        self.samples_seen >= self.parameters.length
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
    use crate::indicators::john_ehlers::ultimate_bands::testdata as fixtures;
    use crate::indicators::john_ehlers::ultimate_bands::testdata::testdata as inputs;

    const FIXTURE_TOLERANCE: f64 = 5e-12;
    const TIGHT_TOLERANCE: f64 = 1e-13;

    fn assert_series_close(
        actual: &[f64],
        expected: &[f64],
        tolerance: f64,
        label: &str,
    ) {
        assert_eq!(actual.len(), expected.len(), "{label} length mismatch");
        for (index, (&got, &want)) in actual.iter().zip(expected.iter()).enumerate() {
            if want.is_nan() {
                assert!(
                    got.is_nan(),
                    "{label}[{index}]: expected NaN, got {got:.17e}"
                );
            } else {
                assert!(
                    !got.is_nan(),
                    "{label}[{index}]: expected {want:.17e}, got NaN"
                );
                let difference = (got - want).abs();
                assert!(
                    difference <= tolerance,
                    "{label}[{index}]: expected {want:.17e}, got {got:.17e}, diff {difference:.3e}"
                );
            }
        }
    }

    fn verify_reference_case(
        length: i32,
        num_standard_deviations: f64,
        expected_center: &[f64],
        expected_sd: &[f64],
        expected_upper: &[f64],
        expected_lower: &[f64],
        case_name: &str,
    ) {
        let input_close = inputs::test_input();
        let mut indicator = UltimateBands::new(&UltimateBandsParams {
            length,
            num_standard_deviations,
            ..Default::default()
        })
        .expect("valid parameters");

        let length_usize = length as usize;
        assert_eq!(indicator.warmup_bars(), length_usize - 1);
        assert!(!indicator.is_primed());

        let mut center_values = Vec::with_capacity(input_close.len());
        let mut sd_values = Vec::with_capacity(input_close.len());
        let mut upper_values = Vec::with_capacity(input_close.len());
        let mut lower_values = Vec::with_capacity(input_close.len());

        for (index, &close) in input_close.iter().enumerate() {
            let computed = indicator.update(close);
            assert_eq!(
                indicator.is_primed(),
                index + 1 >= length_usize,
                "{case_name} primed state at bar {index}"
            );
            center_values.push(computed.center);
            sd_values.push(computed.standard_deviation);
            upper_values.push(computed.upper);
            lower_values.push(computed.lower);
        }

        assert_series_close(
            &center_values,
            expected_center,
            FIXTURE_TOLERANCE,
            &format!("{case_name}.center"),
        );
        assert_series_close(
            &sd_values,
            expected_sd,
            FIXTURE_TOLERANCE,
            &format!("{case_name}.sd"),
        );
        assert_series_close(
            &upper_values,
            expected_upper,
            FIXTURE_TOLERANCE,
            &format!("{case_name}.upper"),
        );
        assert_series_close(
            &lower_values,
            expected_lower,
            FIXTURE_TOLERANCE,
            &format!("{case_name}.lower"),
        );
    }

    #[test]
    fn matches_all_twelve_reference_cases() {
        let cases: Vec<(i32, f64, Vec<f64>, Vec<f64>, Vec<f64>, Vec<f64>, &str)> = vec![
            (
                20,
                1.0,
                fixtures::expected_l20_m1_center(),
                fixtures::expected_l20_m1_sd(),
                fixtures::expected_l20_m1_upper(),
                fixtures::expected_l20_m1_lower(),
                "L20_M1",
            ),
            (
                1,
                1.0,
                fixtures::expected_l1_m1_center(),
                fixtures::expected_l1_m1_sd(),
                fixtures::expected_l1_m1_upper(),
                fixtures::expected_l1_m1_lower(),
                "L1_M1",
            ),
            (
                2,
                1.0,
                fixtures::expected_l2_m1_center(),
                fixtures::expected_l2_m1_sd(),
                fixtures::expected_l2_m1_upper(),
                fixtures::expected_l2_m1_lower(),
                "L2_M1",
            ),
            (
                3,
                1.0,
                fixtures::expected_l3_m1_center(),
                fixtures::expected_l3_m1_sd(),
                fixtures::expected_l3_m1_upper(),
                fixtures::expected_l3_m1_lower(),
                "L3_M1",
            ),
            (
                5,
                1.0,
                fixtures::expected_l5_m1_center(),
                fixtures::expected_l5_m1_sd(),
                fixtures::expected_l5_m1_upper(),
                fixtures::expected_l5_m1_lower(),
                "L5_M1",
            ),
            (
                8,
                1.0,
                fixtures::expected_l8_m1_center(),
                fixtures::expected_l8_m1_sd(),
                fixtures::expected_l8_m1_upper(),
                fixtures::expected_l8_m1_lower(),
                "L8_M1",
            ),
            (
                40,
                1.0,
                fixtures::expected_l40_m1_center(),
                fixtures::expected_l40_m1_sd(),
                fixtures::expected_l40_m1_upper(),
                fixtures::expected_l40_m1_lower(),
                "L40_M1",
            ),
            (
                60,
                1.0,
                fixtures::expected_l60_m1_center(),
                fixtures::expected_l60_m1_sd(),
                fixtures::expected_l60_m1_upper(),
                fixtures::expected_l60_m1_lower(),
                "L60_M1",
            ),
            (
                252,
                1.0,
                fixtures::expected_l252_m1_center(),
                fixtures::expected_l252_m1_sd(),
                fixtures::expected_l252_m1_upper(),
                fixtures::expected_l252_m1_lower(),
                "L252_M1",
            ),
            (
                20,
                0.0,
                fixtures::expected_l20_m0_center(),
                fixtures::expected_l20_m0_sd(),
                fixtures::expected_l20_m0_upper(),
                fixtures::expected_l20_m0_lower(),
                "L20_M0",
            ),
            (
                20,
                0.5,
                fixtures::expected_l20_m0_5_center(),
                fixtures::expected_l20_m0_5_sd(),
                fixtures::expected_l20_m0_5_upper(),
                fixtures::expected_l20_m0_5_lower(),
                "L20_M0_5",
            ),
            (
                20,
                2.0,
                fixtures::expected_l20_m2_center(),
                fixtures::expected_l20_m2_sd(),
                fixtures::expected_l20_m2_upper(),
                fixtures::expected_l20_m2_lower(),
                "L20_M2",
            ),
        ];

        for (length, multiplier, exp_center, exp_sd, exp_upper, exp_lower, name) in cases {
            verify_reference_case(
                length,
                multiplier,
                &exp_center,
                &exp_sd,
                &exp_upper,
                &exp_lower,
                name,
            );
        }
    }

    #[test]
    fn formats_mnemonics_with_component_combinations() {
        let defaults = default_params();
        assert_eq!(mnemonic(&defaults), "ulb(20, 1)");
        assert_eq!(standard_deviation_mnemonic(&defaults), "ulb-sd(20, 1)");
        assert_eq!(upper_mnemonic(&defaults), "ulb-upper(20, 1)");
        assert_eq!(lower_mnemonic(&defaults), "ulb-lower(20, 1)");
        assert_eq!(band_mnemonic(&defaults), "ulb-band(20, 1)");

        assert_eq!(
            mnemonic(&UltimateBandsParams {
                length: 20,
                num_standard_deviations: -0.0,
                ..Default::default()
            }),
            "ulb(20, 0)"
        );
        assert_eq!(
            mnemonic(&UltimateBandsParams {
                length: 20,
                num_standard_deviations: 0.5,
                ..Default::default()
            }),
            "ulb(20, 0.5)"
        );
        assert_eq!(
            mnemonic(&UltimateBandsParams {
                bar_component: Some(BarComponent::Median),
                ..Default::default()
            }),
            "ulb(20, 1, hl/2)"
        );
        assert_eq!(
            mnemonic(&UltimateBandsParams {
                quote_component: Some(QuoteComponent::Bid),
                ..Default::default()
            }),
            "ulb(20, 1, b)"
        );
        assert_eq!(
            mnemonic(&UltimateBandsParams {
                trade_component: Some(TradeComponent::Volume),
                ..Default::default()
            }),
            "ulb(20, 1, v)"
        );
        assert_eq!(
            mnemonic(&UltimateBandsParams {
                bar_component: Some(BarComponent::Open),
                quote_component: Some(QuoteComponent::Ask),
                ..Default::default()
            }),
            "ulb(20, 1, o, a)"
        );
        assert_eq!(
            mnemonic(&UltimateBandsParams {
                bar_component: Some(BarComponent::High),
                trade_component: Some(TradeComponent::Volume),
                ..Default::default()
            }),
            "ulb(20, 1, h, v)"
        );
        assert_eq!(
            mnemonic(&UltimateBandsParams {
                quote_component: Some(QuoteComponent::SpreadBp),
                trade_component: Some(TradeComponent::Volume),
                ..Default::default()
            }),
            "ulb(20, 1, spread bp, v)"
        );
        assert_eq!(
            mnemonic(&UltimateBandsParams {
                length: 14,
                num_standard_deviations: 2.5,
                bar_component: Some(BarComponent::Typical),
                quote_component: Some(QuoteComponent::WeightedMid),
                trade_component: Some(TradeComponent::Volume),
            }),
            "ulb(14, 2.5, hlc/3, (bas+abs)/(bs+as), v)"
        );
    }

    #[test]
    fn exposes_matching_metadata_and_descriptor() {
        let indicator = UltimateBands::new_default().expect("default instance");
        let meta = indicator.metadata();
        assert_eq!(meta.identifier, Identifier::UltimateBands);
        assert_eq!(meta.mnemonic, "ulb(20, 1)");
        assert_eq!(meta.description, "Ultimate Bands ulb(20, 1)");
        assert_eq!(meta.outputs.len(), 5);

        assert_eq!(meta.outputs[0].kind, UltimateBandsOutput::Center as i32);
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);
        assert_eq!(meta.outputs[0].mnemonic, "ulb(20, 1)");
        assert_eq!(meta.outputs[0].description, "Ultimate Bands ulb(20, 1)");

        assert_eq!(
            meta.outputs[1].kind,
            UltimateBandsOutput::StandardDeviation as i32
        );
        assert_eq!(meta.outputs[1].shape, Shape::Scalar);
        assert_eq!(meta.outputs[1].mnemonic, "ulb-sd(20, 1)");
        assert_eq!(
            meta.outputs[1].description,
            "Ultimate Bands standard deviation ulb-sd(20, 1)"
        );

        assert_eq!(meta.outputs[2].kind, UltimateBandsOutput::Upper as i32);
        assert_eq!(meta.outputs[2].shape, Shape::Scalar);
        assert_eq!(meta.outputs[2].mnemonic, "ulb-upper(20, 1)");
        assert_eq!(
            meta.outputs[2].description,
            "Ultimate Bands upper ulb-upper(20, 1)"
        );

        assert_eq!(meta.outputs[3].kind, UltimateBandsOutput::Lower as i32);
        assert_eq!(meta.outputs[3].shape, Shape::Scalar);
        assert_eq!(meta.outputs[3].mnemonic, "ulb-lower(20, 1)");
        assert_eq!(
            meta.outputs[3].description,
            "Ultimate Bands lower ulb-lower(20, 1)"
        );

        assert_eq!(meta.outputs[4].kind, UltimateBandsOutput::Band as i32);
        assert_eq!(meta.outputs[4].shape, Shape::Band);
        assert_eq!(meta.outputs[4].mnemonic, "ulb-band(20, 1)");
        assert_eq!(
            meta.outputs[4].description,
            "Ultimate Bands band ulb-band(20, 1)"
        );

        let descriptor = descriptor_of(Identifier::UltimateBands).expect("descriptor registered");
        assert_eq!(descriptor.family, "John Ehlers");
        assert_eq!(descriptor.adaptivity, Adaptivity::Static);
        assert_eq!(descriptor.input_requirement, InputRequirement::ScalarInput);
        assert_eq!(descriptor.volume_usage, VolumeUsage::NoVolume);
        assert_eq!(descriptor.outputs.len(), 5);
        assert_eq!(descriptor.outputs[0].role, Role::Smoother);
        assert_eq!(descriptor.outputs[0].pane, Pane::Price);
        assert_eq!(descriptor.outputs[1].role, Role::Volatility);
        assert_eq!(descriptor.outputs[1].pane, Pane::Own);
        assert_eq!(descriptor.outputs[2].role, Role::Envelope);
        assert_eq!(descriptor.outputs[3].role, Role::Envelope);
        assert_eq!(descriptor.outputs[4].role, Role::Envelope);
        assert_eq!(descriptor.outputs[4].shape, Shape::Band);
    }

    #[test]
    fn preserves_passthrough_rms_and_zero_sum_retention() {
        let mut indicator = UltimateBands::new(&UltimateBandsParams {
            length: 3,
            num_standard_deviations: 1.0,
            ..Default::default()
        })
        .expect("length 3 instance");

        let out0 = indicator.update(10.0);
        assert_eq!(out0.center, 10.0);
        assert!(out0.standard_deviation.is_nan());

        let out1 = indicator.update(20.0);
        assert_eq!(out1.center, 20.0);
        assert!(out1.standard_deviation.is_nan());

        let out2 = indicator.update(30.0);
        assert_eq!(out2.center, 30.0);
        assert_eq!(out2.standard_deviation, 0.0);
        assert_eq!(out2.upper, 30.0);
        assert_eq!(out2.lower, 30.0);

        let mut single = UltimateBands::new(&UltimateBandsParams {
            length: 1,
            num_standard_deviations: 1.0,
            ..Default::default()
        })
        .expect("length 1 instance");

        let _ = single.update(100.0);
        let _ = single.update(100.0);
        let _ = single.update(100.0);
        let jump = single.update(110.0);
        assert!(jump.standard_deviation > 0.0);
        let retained_sd = jump.standard_deviation;

        // Force residual == 0 on bar 4 by choosing price that equals its own recurrence output:
        // center = (1 - c1) * price + rest  =>  price * c1 = rest  =>  price = rest / c1
        let snapshot = single.state();
        let angle = 2.0_f64.sqrt() * PI / 1.0;
        let a1 = (-angle).exp();
        let c2 = 2.0 * a1 * angle.cos();
        let c3 = -a1 * a1;
        let c1 = (1.0 + c2 - c3) / 4.0;
        let rest = (2.0 * c1 - c2) * snapshot.price_1 - (c1 + c3) * snapshot.price_2
            + c2 * snapshot.output_1
            + c3 * snapshot.output_2;
        let zero_residual_price = rest / c1;
        let after_zero = single.update(zero_residual_price);
        if (zero_residual_price - after_zero.center).abs() == 0.0 {
            assert!(
                (after_zero.standard_deviation - retained_sd).abs() <= TIGHT_TOLERANCE,
                "expected retained SD {retained_sd}, got {}",
                after_zero.standard_deviation
            );
        }
    }

    #[test]
    fn validates_parameters_nan_infinity_reset_and_entities() {
        assert!(UltimateBands::new(&UltimateBandsParams {
            length: 0,
            ..Default::default()
        })
        .is_err());
        assert!(UltimateBands::new(&UltimateBandsParams {
            length: -5,
            ..Default::default()
        })
        .is_err());
        assert!(UltimateBands::new(&UltimateBandsParams {
            num_standard_deviations: -0.1,
            ..Default::default()
        })
        .is_err());
        assert!(UltimateBands::new(&UltimateBandsParams {
            num_standard_deviations: f64::NAN,
            ..Default::default()
        })
        .is_err());
        assert!(UltimateBands::new(&UltimateBandsParams {
            num_standard_deviations: f64::INFINITY,
            ..Default::default()
        })
        .is_err());

        let input_close = inputs::test_input();
        let input_open = inputs::test_open();
        let input_high = inputs::test_high();
        let input_low = inputs::test_low();

        let mut reference = UltimateBands::new_default().expect("reference instance");
        let mut with_gaps = UltimateBands::new_default().expect("gapped instance");

        for (index, &close) in input_close.iter().take(30).enumerate() {
            if index == 2 || index == 19 {
                let before = with_gaps.state();
                let nan_out = with_gaps.update(f64::NAN);
                assert!(nan_out.center.is_nan());
                assert!(nan_out.standard_deviation.is_nan());
                assert!(nan_out.upper.is_nan());
                assert!(nan_out.lower.is_nan());
                assert_eq!(with_gaps.state(), before);

                assert!(with_gaps.try_update(f64::INFINITY).is_err());
                assert!(with_gaps.try_update(f64::NEG_INFINITY).is_err());
                assert_eq!(with_gaps.state(), before);
            }

            let expected = reference.update(close);
            let actual = with_gaps.update(close);
            assert!((actual.center - expected.center).abs() <= TIGHT_TOLERANCE);
            if expected.standard_deviation.is_nan() {
                assert!(actual.standard_deviation.is_nan());
            } else {
                assert!(
                    (actual.standard_deviation - expected.standard_deviation).abs()
                        <= TIGHT_TOLERANCE
                );
                assert!((actual.upper - expected.upper).abs() <= TIGHT_TOLERANCE);
                assert!((actual.lower - expected.lower).abs() <= TIGHT_TOLERANCE);
            }
        }

        with_gaps.reset();
        assert!(!with_gaps.is_primed());
        assert_eq!(with_gaps.samples_seen(), 0);
        let mut fresh = UltimateBands::new_default().expect("fresh instance");
        for &close in input_close.iter().take(25) {
            let reset_out = with_gaps.update(close);
            let fresh_out = fresh.update(close);
            assert_eq!(reset_out.center, fresh_out.center);
            if fresh_out.standard_deviation.is_nan() {
                assert!(reset_out.standard_deviation.is_nan());
            } else {
                assert_eq!(reset_out.standard_deviation, fresh_out.standard_deviation);
                assert_eq!(reset_out.upper, fresh_out.upper);
                assert_eq!(reset_out.lower, fresh_out.lower);
            }
        }

        let mut bar_indicator = UltimateBands::new_default().expect("bar indicator");
        let mut scalar_indicator = UltimateBands::new_default().expect("scalar indicator");
        for index in 0..25 {
            let timestamp = (index as i64) * 60_000;
            let bar = Bar::new(
                timestamp,
                input_open[index],
                input_high[index],
                input_low[index],
                input_close[index],
                1_000.0,
            );
            let bar_outputs = bar_indicator.update_bar(&bar);
            let scalar_outputs =
                scalar_indicator.update_scalar(&Scalar::new(timestamp, input_close[index]));
            assert_eq!(bar_outputs.len(), 5);
            assert_eq!(scalar_outputs.len(), 5);

            let bar_center = bar_outputs[0]
                .downcast_ref::<Scalar>()
                .expect("center scalar");
            let scalar_center = scalar_outputs[0]
                .downcast_ref::<Scalar>()
                .expect("center scalar");
            assert_eq!(bar_center.time, timestamp);
            assert_eq!(bar_center.value, scalar_center.value);

            let band = bar_outputs[4].downcast_ref::<Band>().expect("band output");
            assert_eq!(band.time, timestamp);
            if index + 1 < 20 {
                assert!(band.is_empty());
            } else {
                assert!(!band.is_empty());
                let lower_scalar = bar_outputs[3]
                    .downcast_ref::<Scalar>()
                    .expect("lower scalar");
                let upper_scalar = bar_outputs[2]
                    .downcast_ref::<Scalar>()
                    .expect("upper scalar");
                assert_eq!(band.lower, lower_scalar.value);
                assert_eq!(band.upper, upper_scalar.value);
            }
        }

        let mut quote_indicator = UltimateBands::new(&UltimateBandsParams {
            length: 2,
            num_standard_deviations: 1.0,
            quote_component: Some(QuoteComponent::Bid),
            trade_component: Some(TradeComponent::Volume),
            ..Default::default()
        })
        .expect("quote/trade indicator");
        let quote_out = quote_indicator.update_quote(&Quote::new(1_000, 50.0, 52.0, 10.0, 20.0));
        assert_eq!(
            quote_out[0]
                .downcast_ref::<Scalar>()
                .expect("quote center")
                .value,
            50.0
        );
        let trade_out = quote_indicator.update_trade(&Trade::new(2_000, 99.0, 60.0));
        assert_eq!(
            trade_out[0]
                .downcast_ref::<Scalar>()
                .expect("trade center")
                .value,
            60.0
        );
        assert!(
            !trade_out[4]
                .downcast_ref::<Band>()
                .expect("trade band")
                .is_empty()
        );
    }
}
