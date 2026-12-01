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
use crate::indicators::core::metadata::Metadata;

const PASSTHROUGH_COUNT: usize = 3;

/// Output series identifiers for Ehlers' Laguerre Filter (LGFIL).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum LaguerreFilterOutput {
    /// Five-tap binomial-weighted Laguerre filter output.
    Value = 1,
    /// Companion L0 Ultimate Smoother stage output.
    UltimateSmoother = 2,
}

pub type OutputKind = LaguerreFilterOutput;

impl LaguerreFilterOutput {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Value => "value",
            Self::UltimateSmoother => "ultimateSmoother",
        }
    }
}

impl std::fmt::Display for LaguerreFilterOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

/// Parameters for Ehlers' Laguerre Filter (LGFIL) indicator (TASC July 2025).
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct LaguerreFilterParams {
    /// Critical period in bars for the L0 Ultimate Smoother stage (`>= 1.0`). Default is `40.0`.
    pub length: f64,
    /// Common recursive stage damping coefficient in `[0.0, 1.0)`. Default is `0.8`.
    pub gamma: f64,
    /// Bar component to extract (`None` defaults to `Close` and is omitted from the mnemonic).
    pub bar_component: Option<BarComponent>,
    /// Quote component to extract (`None` defaults to `Mid` and is omitted from the mnemonic).
    pub quote_component: Option<QuoteComponent>,
    /// Trade component to extract (`None` defaults to `Price` and is omitted from the mnemonic).
    pub trade_component: Option<TradeComponent>,
}

pub type Params = LaguerreFilterParams;

impl Default for LaguerreFilterParams {
    fn default() -> Self {
        Self {
            length: 40.0,
            gamma: 0.8,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Returns Ehlers' July 2025 TASC default parameters (`length = 40.0`, `gamma = 0.8`).
pub fn default_params() -> LaguerreFilterParams {
    LaguerreFilterParams::default()
}

/// Formats a float parameter cleanly for mnemonics without `-0`.
pub fn format_number(value: f64) -> String {
    let normalized = if value == 0.0 { 0.0 } else { value };
    format!("{normalized}")
}

fn format_mnemonic(prefix: &str, params: &LaguerreFilterParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let comp_suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    let length_text = format_number(params.length);
    let gamma_text = format_number(params.gamma);
    format!("{prefix}({length_text}, {gamma_text}{comp_suffix})")
}

/// Builds the primary Laguerre filter mnemonic for `LaguerreFilter`.
pub fn mnemonic(params: &LaguerreFilterParams) -> String {
    format_mnemonic("lgfil", params)
}

/// Builds the companion L0 Ultimate Smoother mnemonic for `LaguerreFilter`.
pub fn ultimate_smoother_mnemonic(params: &LaguerreFilterParams) -> String {
    format_mnemonic("lgfil-ulsm", params)
}

/// Two scalar outputs emitted per sample by `LaguerreFilter`.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct LaguerreFilterResult {
    pub laguerre: f64,
    pub ultimate_smoother: f64,
}

/// Immutable diagnostic snapshot of committed internal Laguerre Filter state.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct LaguerreFilterState {
    pub accepted_samples: usize,
    pub price1: f64,
    pub price2: f64,
    pub output1: f64,
    pub output2: f64,
    pub stages: [f64; 5],
}

/// Validated runtime configuration for `LaguerreFilter`.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ResolvedLaguerreFilterParams {
    pub length: f64,
    pub gamma: f64,
}

pub type ResolvedParams = ResolvedLaguerreFilterParams;

fn unavailable_output() -> LaguerreFilterResult {
    LaguerreFilterResult {
        laguerre: f64::NAN,
        ultimate_smoother: f64::NAN,
    }
}

/// Ehlers' July 2025 five-tap Laguerre Filter with Ultimate Smoother L0 stage.
pub struct LaguerreFilter {
    resolved: ResolvedLaguerreFilterParams,
    metadata: Metadata,
    c1: f64,
    c2: f64,
    c3: f64,
    sample_count: usize,
    price1: f64,
    price2: f64,
    output1: f64,
    output2: f64,
    stage_values: [f64; 5],
    last_output: LaguerreFilterResult,
    bar_func: fn(&Bar) -> f64,
    quote_func: fn(&Quote) -> f64,
    trade_func: fn(&Trade) -> f64,
}

impl LaguerreFilter {
    /// Creates a new `LaguerreFilter` with the supplied parameters.
    pub fn new(params: &LaguerreFilterParams) -> Result<Self, String> {
        const INVALID: &str = "invalid laguerre filter parameters";

        if !params.length.is_finite() || params.length < 1.0 {
            return Err(format!("{INVALID}: length must be a finite real >= 1"));
        }
        if !params.gamma.is_finite() || !(0.0..1.0).contains(&params.gamma) {
            return Err(format!("{INVALID}: gamma must satisfy 0 <= gamma < 1"));
        }

        let resolved_length = params.length;
        let resolved_gamma = if params.gamma == 0.0 { 0.0 } else { params.gamma };

        let angle = SQRT_2 * PI / resolved_length;
        let a1 = (-angle).exp();
        let b1 = 2.0 * a1 * angle.cos();
        let c2 = b1;
        let c3 = -a1 * a1;
        let c1 = (1.0 + c2 - c3) / 4.0;
        if !(c1.is_finite() && c2.is_finite() && c3.is_finite()) {
            return Err(format!("{INVALID}: non-finite filter coefficients"));
        }

        let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);

        let mnemonic_value = mnemonic(params);
        let description_value = format!("Laguerre filter {mnemonic_value}");
        let mnemonic_smoother = ultimate_smoother_mnemonic(params);
        let description_smoother = format!("Laguerre filter Ultimate Smoother {mnemonic_smoother}");

        let metadata = build_metadata(
            Identifier::LaguerreFilter,
            &mnemonic_value,
            &description_value,
            &[
                OutputText {
                    mnemonic: mnemonic_value.clone(),
                    description: description_value.clone(),
                },
                OutputText {
                    mnemonic: mnemonic_smoother,
                    description: description_smoother,
                },
            ],
        );

        Ok(Self {
            resolved: ResolvedLaguerreFilterParams {
                length: resolved_length,
                gamma: resolved_gamma,
            },
            metadata,
            c1,
            c2,
            c3,
            sample_count: 0,
            price1: 0.0,
            price2: 0.0,
            output1: 0.0,
            output2: 0.0,
            stage_values: [0.0; 5],
            last_output: unavailable_output(),
            bar_func: bar_component_value(bar_comp),
            quote_func: quote_component_value(quote_comp),
            trade_func: trade_component_value(trade_comp),
        })
    }

    /// Creates a new `LaguerreFilter` with default parameters (`length = 40.0`, `gamma = 0.8`).
    pub fn new_default() -> Result<Self, String> {
        Self::new(&default_params())
    }

    /// Clears all internal smoother and Laguerre stage histories back to zero.
    pub fn reset(&mut self) {
        self.sample_count = 0;
        self.price1 = 0.0;
        self.price2 = 0.0;
        self.output1 = 0.0;
        self.output2 = 0.0;
        self.stage_values = [0.0; 5];
        self.last_output = unavailable_output();
    }

    pub fn parameters(&self) -> ResolvedLaguerreFilterParams {
        self.resolved
    }

    pub fn length(&self) -> f64 {
        self.resolved.length
    }

    pub fn gamma(&self) -> f64 {
        self.resolved.gamma
    }

    pub fn warmup_bars(&self) -> usize {
        0
    }

    pub fn samples_seen(&self) -> usize {
        self.sample_count
    }

    pub fn value(&self) -> f64 {
        self.last_output.laguerre
    }

    pub fn laguerre(&self) -> f64 {
        self.last_output.laguerre
    }

    pub fn ultimate_smoother(&self) -> f64 {
        self.last_output.ultimate_smoother
    }

    pub fn output(&self) -> LaguerreFilterResult {
        self.last_output
    }

    pub fn stages(&self) -> [f64; 5] {
        self.stage_values
    }

    pub fn state(&self) -> LaguerreFilterState {
        LaguerreFilterState {
            accepted_samples: self.sample_count,
            price1: self.price1,
            price2: self.price2,
            output1: self.output1,
            output2: self.output2,
            stages: self.stage_values,
        }
    }

    /// Consumes one scalar sample and returns the two outputs or an error on invalid/overflowing input.
    pub fn try_update(&mut self, sample: f64) -> Result<LaguerreFilterResult, String> {
        if sample.is_infinite() {
            return Err("sample must be finite or NaN (missing sample)".to_string());
        }
        if sample.is_nan() {
            return Ok(unavailable_output());
        }

        let l0 = if self.sample_count < PASSTHROUGH_COUNT {
            sample
        } else {
            (1.0 - self.c1) * sample
                + (2.0 * self.c1 - self.c2) * self.price1
                - (self.c1 + self.c3) * self.price2
                + self.c2 * self.output1
                + self.c3 * self.output2
        };

        let old_stages = self.stage_values;
        let stage_gamma = self.resolved.gamma;
        let l1 = -stage_gamma * old_stages[0] + old_stages[0] + stage_gamma * old_stages[1];
        let l2 = -stage_gamma * old_stages[1] + old_stages[1] + stage_gamma * old_stages[2];
        let l3 = -stage_gamma * old_stages[2] + old_stages[2] + stage_gamma * old_stages[3];
        let l4 = -stage_gamma * old_stages[3] + old_stages[3] + stage_gamma * old_stages[4];
        let weighted = (l0 + 4.0 * l1 + 6.0 * l2 + 4.0 * l3 + l4) / 16.0;

        if !(l0.is_finite()
            && l1.is_finite()
            && l2.is_finite()
            && l3.is_finite()
            && l4.is_finite()
            && weighted.is_finite())
        {
            return Err("laguerre filter arithmetic overflowed".to_string());
        }

        let computed = LaguerreFilterResult {
            laguerre: weighted,
            ultimate_smoother: l0,
        };

        self.price2 = self.price1;
        self.price1 = sample;
        self.output2 = self.output1;
        self.output1 = l0;
        self.stage_values = [l0, l1, l2, l3, l4];
        self.sample_count += 1;
        self.last_output = computed;
        Ok(computed)
    }

    /// Consumes one scalar sample and returns the two outputs, panicking on non-NaN invalid/overflowing input.
    pub fn update(&mut self, sample: f64) -> LaguerreFilterResult {
        self.try_update(sample)
            .unwrap_or_else(|err| panic!("LaguerreFilter::update failed: {err}"))
    }

    fn wrap_entity(time: i64, computed: LaguerreFilterResult) -> Output {
        vec![
            Box::new(Scalar {
                time,
                value: computed.laguerre,
            }),
            Box::new(Scalar {
                time,
                value: computed.ultimate_smoother,
            }),
        ]
    }
}

impl Indicator for LaguerreFilter {
    fn is_primed(&self) -> bool {
        self.sample_count >= 1
    }

    fn metadata(&self) -> Metadata {
        self.metadata.clone()
    }

    fn update_scalar(&mut self, sample: &Scalar) -> Output {
        let computed = self.update(sample.value);
        Self::wrap_entity(sample.time, computed)
    }

    fn update_bar(&mut self, sample: &Bar) -> Output {
        let extracted = (self.bar_func)(sample);
        let computed = self.update(extracted);
        Self::wrap_entity(sample.time, computed)
    }

    fn update_quote(&mut self, sample: &Quote) -> Output {
        let extracted = (self.quote_func)(sample);
        let computed = self.update(extracted);
        Self::wrap_entity(sample.time, computed)
    }

    fn update_trade(&mut self, sample: &Trade) -> Output {
        let extracted = (self.trade_func)(sample);
        let computed = self.update(extracted);
        Self::wrap_entity(sample.time, computed)
    }
}

#[cfg(test)]
mod tests {
    use super::super::testdata;
    use super::*;
    use crate::indicators::core::descriptor::descriptor_of;
    use crate::indicators::core::outputs::shape::Shape;
    use crate::indicators::core::pane::Pane;
    use crate::indicators::core::role::Role;

    const FIXTURE_TOLERANCE: f64 = 5e-13;
    const EXACT_TOLERANCE: f64 = 1e-14;

    fn assert_close_or_nan(actual_value: f64, expected_value: f64, tolerance: f64, label: &str) {
        if expected_value.is_nan() {
            assert!(
                actual_value.is_nan(),
                "{label}: expected NaN, got {actual_value}"
            );
        } else {
            assert!(
                actual_value.is_finite(),
                "{label}: expected finite {expected_value}, got {actual_value}"
            );
            let scale = 1.0_f64.max(expected_value.abs());
            assert!(
                (actual_value - expected_value).abs() <= tolerance * scale,
                "{label}: actual={actual_value}, expected={expected_value}"
            );
        }
    }

    fn assert_series_matches(
        label: &str,
        length: f64,
        gamma: f64,
        input_close: &[f64],
        expected_laguerre: &[f64],
        expected_smoother: &[f64],
    ) {
        assert_eq!(input_close.len(), 252);
        assert_eq!(expected_laguerre.len(), 252);
        assert_eq!(expected_smoother.len(), 252);

        let mut indicator = LaguerreFilter::new(&LaguerreFilterParams {
            length,
            gamma,
            ..Default::default()
        })
        .unwrap();

        assert!(!indicator.is_primed());
        assert_eq!(indicator.warmup_bars(), 0);
        assert!(indicator.value().is_nan());
        assert!(indicator.ultimate_smoother().is_nan());

        for (bar_index, &price) in input_close.iter().enumerate() {
            let computed = indicator.update(price);
            assert!(indicator.is_primed());
            assert_eq!(indicator.samples_seen(), bar_index + 1);
            assert_close_or_nan(
                computed.laguerre,
                expected_laguerre[bar_index],
                FIXTURE_TOLERANCE,
                &format!("{label}.laguerre[{bar_index}]"),
            );
            assert_close_or_nan(
                computed.ultimate_smoother,
                expected_smoother[bar_index],
                FIXTURE_TOLERANCE,
                &format!("{label}.ultimate_smoother[{bar_index}]"),
            );
            assert_close_or_nan(
                indicator.value(),
                expected_laguerre[bar_index],
                FIXTURE_TOLERANCE,
                &format!("{label}.value_getter[{bar_index}]"),
            );
            assert_close_or_nan(
                indicator.ultimate_smoother(),
                expected_smoother[bar_index],
                FIXTURE_TOLERANCE,
                &format!("{label}.smoother_getter[{bar_index}]"),
            );
        }

        indicator.reset();
        assert!(!indicator.is_primed());
        assert_eq!(indicator.samples_seen(), 0);
        assert!(indicator.value().is_nan());
        assert!(indicator.ultimate_smoother().is_nan());
        assert_eq!(indicator.stages(), [0.0; 5]);

        for (bar_index, &price) in input_close.iter().take(12).enumerate() {
            let replayed = indicator.update(price);
            assert_close_or_nan(
                replayed.laguerre,
                expected_laguerre[bar_index],
                FIXTURE_TOLERANCE,
                &format!("{label}.replay_laguerre[{bar_index}]"),
            );
            assert_close_or_nan(
                replayed.ultimate_smoother,
                expected_smoother[bar_index],
                FIXTURE_TOLERANCE,
                &format!("{label}.replay_smoother[{bar_index}]"),
            );
        }
    }

    #[test]
    fn test_laguerre_filter_all_reference_vectors() {
        let input_close = testdata::testdata::test_input();

        struct ReferenceCase {
            label: &'static str,
            length: f64,
            gamma: f64,
            laguerre_fn: fn() -> Vec<f64>,
            smoother_fn: fn() -> Vec<f64>,
        }

        let cases = [
            ReferenceCase {
                label: "L40_G0_8",
                length: 40.0,
                gamma: 0.8,
                laguerre_fn: testdata::expected_l40_g0_8_laguerre,
                smoother_fn: testdata::expected_l40_g0_8_ultimate_smoother,
            },
            ReferenceCase {
                label: "L30_G0_5",
                length: 30.0,
                gamma: 0.5,
                laguerre_fn: testdata::expected_l30_g0_5_laguerre,
                smoother_fn: testdata::expected_l30_g0_5_ultimate_smoother,
            },
            ReferenceCase {
                label: "L30_G0_8",
                length: 30.0,
                gamma: 0.8,
                laguerre_fn: testdata::expected_l30_g0_8_laguerre,
                smoother_fn: testdata::expected_l30_g0_8_ultimate_smoother,
            },
            ReferenceCase {
                label: "L60_G0_2",
                length: 60.0,
                gamma: 0.2,
                laguerre_fn: testdata::expected_l60_g0_2_laguerre,
                smoother_fn: testdata::expected_l60_g0_2_ultimate_smoother,
            },
            ReferenceCase {
                label: "L20_G0_8",
                length: 20.0,
                gamma: 0.8,
                laguerre_fn: testdata::expected_l20_g0_8_laguerre,
                smoother_fn: testdata::expected_l20_g0_8_ultimate_smoother,
            },
            ReferenceCase {
                label: "L1_G0",
                length: 1.0,
                gamma: 0.0,
                laguerre_fn: testdata::expected_l1_g0_laguerre,
                smoother_fn: testdata::expected_l1_g0_ultimate_smoother,
            },
            ReferenceCase {
                label: "L2_G0_2",
                length: 2.0,
                gamma: 0.2,
                laguerre_fn: testdata::expected_l2_g0_2_laguerre,
                smoother_fn: testdata::expected_l2_g0_2_ultimate_smoother,
            },
            ReferenceCase {
                label: "L5_G0_5",
                length: 5.0,
                gamma: 0.5,
                laguerre_fn: testdata::expected_l5_g0_5_laguerre,
                smoother_fn: testdata::expected_l5_g0_5_ultimate_smoother,
            },
            ReferenceCase {
                label: "L10_G0_8",
                length: 10.0,
                gamma: 0.8,
                laguerre_fn: testdata::expected_l10_g0_8_laguerre,
                smoother_fn: testdata::expected_l10_g0_8_ultimate_smoother,
            },
            ReferenceCase {
                label: "L20_G0",
                length: 20.0,
                gamma: 0.0,
                laguerre_fn: testdata::expected_l20_g0_laguerre,
                smoother_fn: testdata::expected_l20_g0_ultimate_smoother,
            },
            ReferenceCase {
                label: "L20_G0_2",
                length: 20.0,
                gamma: 0.2,
                laguerre_fn: testdata::expected_l20_g0_2_laguerre,
                smoother_fn: testdata::expected_l20_g0_2_ultimate_smoother,
            },
            ReferenceCase {
                label: "L20_G0_5",
                length: 20.0,
                gamma: 0.5,
                laguerre_fn: testdata::expected_l20_g0_5_laguerre,
                smoother_fn: testdata::expected_l20_g0_5_ultimate_smoother,
            },
            ReferenceCase {
                label: "L20_G0_95",
                length: 20.0,
                gamma: 0.95,
                laguerre_fn: testdata::expected_l20_g0_95_laguerre,
                smoother_fn: testdata::expected_l20_g0_95_ultimate_smoother,
            },
            ReferenceCase {
                label: "L20_G0_99",
                length: 20.0,
                gamma: 0.99,
                laguerre_fn: testdata::expected_l20_g0_99_laguerre,
                smoother_fn: testdata::expected_l20_g0_99_ultimate_smoother,
            },
            ReferenceCase {
                label: "L20_5_G0_8",
                length: 20.5,
                gamma: 0.8,
                laguerre_fn: testdata::expected_l20_5_g0_8_laguerre,
                smoother_fn: testdata::expected_l20_5_g0_8_ultimate_smoother,
            },
            ReferenceCase {
                label: "L252_G0_8",
                length: 252.0,
                gamma: 0.8,
                laguerre_fn: testdata::expected_l252_g0_8_laguerre,
                smoother_fn: testdata::expected_l252_g0_8_ultimate_smoother,
            },
        ];

        for case in cases {
            let expected_laguerre = (case.laguerre_fn)();
            let expected_smoother = (case.smoother_fn)();
            assert_series_matches(
                case.label,
                case.length,
                case.gamma,
                &input_close,
                &expected_laguerre,
                &expected_smoother,
            );
        }
    }

    #[test]
    fn test_laguerre_filter_metadata_mnemonics_and_output_enum() {
        assert_eq!(LaguerreFilterOutput::Value.as_str(), "value");
        assert_eq!(
            LaguerreFilterOutput::UltimateSmoother.as_str(),
            "ultimateSmoother"
        );
        assert_eq!(format!("{}", LaguerreFilterOutput::Value), "value");
        assert_eq!(
            format!("{}", LaguerreFilterOutput::UltimateSmoother),
            "ultimateSmoother"
        );

        let defaults = default_params();
        assert_eq!(mnemonic(&defaults), "lgfil(40, 0.8)");
        assert_eq!(
            ultimate_smoother_mnemonic(&defaults),
            "lgfil-ulsm(40, 0.8)"
        );

        assert_eq!(
            mnemonic(&LaguerreFilterParams {
                length: 20.0,
                gamma: -0.0,
                bar_component: Some(BarComponent::Median),
                quote_component: None,
                trade_component: None,
            }),
            "lgfil(20, 0, hl/2)"
        );
        assert_eq!(
            mnemonic(&LaguerreFilterParams {
                length: 20.5,
                gamma: 0.8,
                bar_component: None,
                quote_component: Some(QuoteComponent::Weighted),
                trade_component: None,
            }),
            "lgfil(20.5, 0.8, (bbs+aas)/(bs+as))"
        );
        assert_eq!(
            mnemonic(&LaguerreFilterParams {
                length: 30.0,
                gamma: 0.5,
                bar_component: None,
                quote_component: None,
                trade_component: Some(TradeComponent::Volume),
            }),
            "lgfil(30, 0.5, v)"
        );
        assert_eq!(
            ultimate_smoother_mnemonic(&LaguerreFilterParams {
                length: 30.0,
                gamma: 0.5,
                bar_component: Some(BarComponent::Typical),
                quote_component: Some(QuoteComponent::Bid),
                trade_component: None,
            }),
            "lgfil-ulsm(30, 0.5, hlc/3, b)"
        );
        assert_eq!(
            mnemonic(&LaguerreFilterParams {
                length: 30.0,
                gamma: 0.5,
                bar_component: Some(BarComponent::Open),
                quote_component: None,
                trade_component: Some(TradeComponent::Volume),
            }),
            "lgfil(30, 0.5, o, v)"
        );
        assert_eq!(
            mnemonic(&LaguerreFilterParams {
                length: 30.0,
                gamma: 0.5,
                bar_component: None,
                quote_component: Some(QuoteComponent::Ask),
                trade_component: Some(TradeComponent::Volume),
            }),
            "lgfil(30, 0.5, a, v)"
        );
        assert_eq!(
            mnemonic(&LaguerreFilterParams {
                length: 30.0,
                gamma: 0.5,
                bar_component: Some(BarComponent::Open),
                quote_component: Some(QuoteComponent::Ask),
                trade_component: Some(TradeComponent::Volume),
            }),
            "lgfil(30, 0.5, o, a, v)"
        );

        let indicator = LaguerreFilter::new_default().unwrap();
        let meta = indicator.metadata();
        assert_eq!(meta.identifier, Identifier::LaguerreFilter);
        assert_eq!(meta.mnemonic, "lgfil(40, 0.8)");
        assert_eq!(meta.description, "Laguerre filter lgfil(40, 0.8)");
        assert_eq!(meta.outputs.len(), 2);
        assert_eq!(meta.outputs[0].kind, LaguerreFilterOutput::Value as i32);
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);
        assert_eq!(meta.outputs[0].mnemonic, "lgfil(40, 0.8)");
        assert_eq!(
            meta.outputs[0].description,
            "Laguerre filter lgfil(40, 0.8)"
        );
        assert_eq!(
            meta.outputs[1].kind,
            LaguerreFilterOutput::UltimateSmoother as i32
        );
        assert_eq!(meta.outputs[1].shape, Shape::Scalar);
        assert_eq!(meta.outputs[1].mnemonic, "lgfil-ulsm(40, 0.8)");
        assert_eq!(
            meta.outputs[1].description,
            "Laguerre filter Ultimate Smoother lgfil-ulsm(40, 0.8)"
        );

        let desc = descriptor_of(Identifier::LaguerreFilter).unwrap();
        assert_eq!(desc.family, "John Ehlers");
        assert_eq!(desc.outputs.len(), 2);
        assert_eq!(desc.outputs[0].role, Role::Smoother);
        assert_eq!(desc.outputs[0].pane, Pane::Price);
        assert_eq!(desc.outputs[1].role, Role::Smoother);
        assert_eq!(desc.outputs[1].pane, Pane::Price);
    }

    #[test]
    fn test_laguerre_filter_validation_non_finite_and_entities() {
        for bad_length in [0.0, 0.5, -1.0, f64::NAN, f64::INFINITY, f64::NEG_INFINITY] {
            assert!(LaguerreFilter::new(&LaguerreFilterParams {
                length: bad_length,
                gamma: 0.8,
                ..Default::default()
            })
            .is_err());
        }
        for bad_gamma in [-0.1, 1.0, 1.1, f64::NAN, f64::INFINITY, f64::NEG_INFINITY] {
            assert!(LaguerreFilter::new(&LaguerreFilterParams {
                length: 40.0,
                gamma: bad_gamma,
                ..Default::default()
            })
            .is_err());
        }

        let input_close = testdata::testdata::test_input();
        let input_open = testdata::testdata::test_open();
        let input_high = testdata::testdata::test_high();
        let input_low = testdata::testdata::test_low();

        let mut zero_gamma = LaguerreFilter::new(&LaguerreFilterParams {
            length: 20.0,
            gamma: 0.0,
            ..Default::default()
        })
        .unwrap();
        let mut smoother_history = [0.0_f64; 4];
        for (bar_index, &sample) in input_close.iter().take(20).enumerate() {
            let computed = zero_gamma.update(sample);
            if bar_index == 0 {
                assert_close_or_nan(computed.ultimate_smoother, sample, EXACT_TOLERANCE, "bar0.l0");
                assert_close_or_nan(
                    computed.laguerre,
                    sample / 16.0,
                    EXACT_TOLERANCE,
                    "bar0.laguerre",
                );
            }
            let expected_tap = (computed.ultimate_smoother
                + 4.0 * smoother_history[0]
                + 6.0 * smoother_history[1]
                + 4.0 * smoother_history[2]
                + smoother_history[3])
                / 16.0;
            assert_close_or_nan(computed.laguerre, expected_tap, EXACT_TOLERANCE, "zero_gamma.tap");
            smoother_history = [
                computed.ultimate_smoother,
                smoother_history[0],
                smoother_history[1],
                smoother_history[2],
            ];
        }

        let mut reference = LaguerreFilter::new(&LaguerreFilterParams {
            length: 20.5,
            gamma: 0.8,
            ..Default::default()
        })
        .unwrap();
        let mut candidate = LaguerreFilter::new(&LaguerreFilterParams {
            length: 20.5,
            gamma: 0.8,
            ..Default::default()
        })
        .unwrap();

        for &price in input_close.iter().take(100) {
            reference.update(price);
            candidate.update(price);
        }

        let state_before = candidate.state();
        let missing = candidate.update(f64::NAN);
        assert!(missing.laguerre.is_nan());
        assert!(missing.ultimate_smoother.is_nan());
        assert_eq!(candidate.state(), state_before);

        assert!(candidate.try_update(f64::INFINITY).is_err());
        assert!(candidate.try_update(f64::NEG_INFINITY).is_err());
        assert_eq!(candidate.state(), state_before);

        for &price in input_close.iter().skip(100) {
            let want = reference.update(price);
            let got = candidate.update(price);
            assert_close_or_nan(got.laguerre, want.laguerre, EXACT_TOLERANCE, "resume.laguerre");
            assert_close_or_nan(
                got.ultimate_smoother,
                want.ultimate_smoother,
                EXACT_TOLERANCE,
                "resume.smoother",
            );
        }

        let mut entity_indicator = LaguerreFilter::new(&LaguerreFilterParams {
            length: 20.0,
            gamma: 0.5,
            bar_component: Some(BarComponent::Median),
            quote_component: Some(QuoteComponent::Mid),
            trade_component: Some(TradeComponent::Price),
        })
        .unwrap();
        let mut scalar_reference = LaguerreFilter::new(&LaguerreFilterParams {
            length: 20.0,
            gamma: 0.5,
            ..Default::default()
        })
        .unwrap();

        for bar_index in 0..15 {
            let bar = Bar {
                time: (bar_index + 1) as i64,
                open: input_open[bar_index],
                high: input_high[bar_index],
                low: input_low[bar_index],
                close: input_close[bar_index],
                volume: 1000.0,
            };
            let entity_outputs = entity_indicator.update_bar(&bar);
            let want = scalar_reference.update(bar.median());
            let got_laguerre = entity_outputs[0].downcast_ref::<Scalar>().unwrap();
            let got_smoother = entity_outputs[1].downcast_ref::<Scalar>().unwrap();
            assert_eq!(got_laguerre.time, bar.time);
            assert_eq!(got_smoother.time, bar.time);
            assert_close_or_nan(got_laguerre.value, want.laguerre, EXACT_TOLERANCE, "bar.laguerre");
            assert_close_or_nan(
                got_smoother.value,
                want.ultimate_smoother,
                EXACT_TOLERANCE,
                "bar.smoother",
            );
        }

        let quote = Quote {
            time: 16,
            bid_price: 99.5,
            ask_price: 100.5,
            bid_size: 10.0,
            ask_size: 10.0,
        };
        let quote_outputs = entity_indicator.update_quote(&quote);
        let want_quote = scalar_reference.update(quote.mid());
        assert_close_or_nan(
            quote_outputs[0].downcast_ref::<Scalar>().unwrap().value,
            want_quote.laguerre,
            EXACT_TOLERANCE,
            "quote.laguerre",
        );

        let trade = Trade {
            time: 17,
            price: 101.25,
            volume: 25.0,
        };
        let trade_outputs = entity_indicator.update_trade(&trade);
        let want_trade = scalar_reference.update(trade.price);
        assert_close_or_nan(
            trade_outputs[0].downcast_ref::<Scalar>().unwrap().value,
            want_trade.laguerre,
            EXACT_TOLERANCE,
            "trade.laguerre",
        );

        let scalar_sample = Scalar {
            time: 18,
            value: 102.75,
        };
        let scalar_outputs = entity_indicator.update_scalar(&scalar_sample);
        let want_scalar = scalar_reference.update(scalar_sample.value);
        assert_close_or_nan(
            scalar_outputs[0].downcast_ref::<Scalar>().unwrap().value,
            want_scalar.laguerre,
            EXACT_TOLERANCE,
            "scalar.laguerre",
        );
    }
}
