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

const MIN_BAND_EDGE: f64 = 1.0;
const MIN_BANDWIDTH: f64 = 1.4;
const STARTUP_ZERO_COUNT: usize = 3;
const RMS_LENGTH: usize = 100;
const WARMUP_BARS: usize = RMS_LENGTH - 1;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum UltimateOscillatorOutput {
    Value = 1,
}

pub type OutputKind = UltimateOscillatorOutput;

impl UltimateOscillatorOutput {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Value => "value",
        }
    }
}

impl std::fmt::Display for UltimateOscillatorOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct UltimateOscillatorParams {
    pub band_edge: f64,
    pub bandwidth: f64,
    pub bar_component: Option<BarComponent>,
    pub quote_component: Option<QuoteComponent>,
    pub trade_component: Option<TradeComponent>,
}

pub type Params = UltimateOscillatorParams;

impl Default for UltimateOscillatorParams {
    fn default() -> Self {
        Self {
            band_edge: 20.0,
            bandwidth: 2.0,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

pub fn default_params() -> UltimateOscillatorParams {
    UltimateOscillatorParams::default()
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct UltimateOscillatorState {
    pub samples_seen: usize,
    pub price_1: f64,
    pub price_2: f64,
    pub long_output_1: f64,
    pub long_output_2: f64,
    pub short_output_1: f64,
    pub short_output_2: f64,
    pub rms_count: usize,
    pub rms_next: usize,
    pub last_rms: f64,
    pub last_output: f64,
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ResolvedUltimateOscillatorParams {
    pub band_edge: f64,
    pub bandwidth: f64,
    pub long_period: f64,
}

#[derive(Debug, Clone, Copy)]
struct HighPassCoefficients {
    c1: f64,
    c2: f64,
    c3: f64,
}

fn format_number(number: f64) -> String {
    let normalized = if number == 0.0 { 0.0 } else { number };
    format!("{normalized}")
}

fn compute_high_pass_coefficients(period: f64) -> Result<HighPassCoefficients, String> {
    let angle = 2.0_f64.sqrt() * PI / period;
    let a1 = (-angle).exp();
    let c2 = 2.0 * a1 * angle.cos();
    let c3 = -a1 * a1;
    let c1 = (1.0 + c2 - c3) / 4.0;
    if !c1.is_finite() || !c2.is_finite() || !c3.is_finite() {
        return Err("high-pass coefficients must be finite".to_string());
    }
    Ok(HighPassCoefficients { c1, c2, c3 })
}

pub fn mnemonic(params: &UltimateOscillatorParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    let band_edge_text = format_number(params.band_edge);
    let bandwidth_text = format_number(params.bandwidth);
    format!("ulosc({band_edge_text}, {bandwidth_text}{suffix})")
}

pub struct UltimateOscillator {
    line: LineIndicator,
    metadata: Metadata,
    parameters: ResolvedUltimateOscillatorParams,
    long_c1: f64,
    long_c2: f64,
    long_c3: f64,
    short_c1: f64,
    short_c2: f64,
    short_c3: f64,
    rms_squares: [f64; RMS_LENGTH],
    samples_seen: usize,
    price_1: f64,
    price_2: f64,
    long_output_1: f64,
    long_output_2: f64,
    short_output_1: f64,
    short_output_2: f64,
    rms_next: usize,
    rms_count: usize,
    last_rms: f64,
    last_output: f64,
    current_value: f64,
}

impl UltimateOscillator {
    pub fn new(params: &UltimateOscillatorParams) -> Result<Self, String> {
        if !params.band_edge.is_finite() || params.band_edge < MIN_BAND_EDGE {
            return Err(
                "invalid ultimate oscillator parameters: band_edge must be a finite real >= 1"
                    .to_string(),
            );
        }
        if !params.bandwidth.is_finite() || params.bandwidth < MIN_BANDWIDTH {
            return Err(
                "invalid ultimate oscillator parameters: bandwidth must be a finite real >= 1.4"
                    .to_string(),
            );
        }
        let long_period = params.bandwidth * params.band_edge;
        if !long_period.is_finite() {
            return Err(
                "invalid ultimate oscillator parameters: bandwidth * band_edge must be finite"
                    .to_string(),
            );
        }

        let long_coeffs = compute_high_pass_coefficients(long_period)?;
        let short_coeffs = compute_high_pass_coefficients(params.band_edge)?;

        let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);

        let bar_func = bar_component_value(bar_comp);
        let quote_func = quote_component_value(quote_comp);
        let trade_func = trade_component_value(trade_comp);

        let mnemonic_text = mnemonic(params);
        let description_text = format!("Ultimate Oscillator {mnemonic_text}");
        let metadata = build_metadata(
            Identifier::UltimateOscillatorEhlers,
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
            parameters: ResolvedUltimateOscillatorParams {
                band_edge: params.band_edge,
                bandwidth: params.bandwidth,
                long_period,
            },
            long_c1: long_coeffs.c1,
            long_c2: long_coeffs.c2,
            long_c3: long_coeffs.c3,
            short_c1: short_coeffs.c1,
            short_c2: short_coeffs.c2,
            short_c3: short_coeffs.c3,
            rms_squares: [0.0; RMS_LENGTH],
            samples_seen: 0,
            price_1: 0.0,
            price_2: 0.0,
            long_output_1: 0.0,
            long_output_2: 0.0,
            short_output_1: 0.0,
            short_output_2: 0.0,
            rms_next: 0,
            rms_count: 0,
            last_rms: 0.0,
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
        self.rms_squares = [0.0; RMS_LENGTH];
        self.samples_seen = 0;
        self.price_1 = 0.0;
        self.price_2 = 0.0;
        self.long_output_1 = 0.0;
        self.long_output_2 = 0.0;
        self.short_output_1 = 0.0;
        self.short_output_2 = 0.0;
        self.rms_next = 0;
        self.rms_count = 0;
        self.last_rms = 0.0;
        self.last_output = 0.0;
        self.current_value = f64::NAN;
    }

    pub fn parameters(&self) -> ResolvedUltimateOscillatorParams {
        self.parameters
    }

    pub fn band_edge(&self) -> f64 {
        self.parameters.band_edge
    }

    pub fn bandwidth(&self) -> f64 {
        self.parameters.bandwidth
    }

    pub fn long_period(&self) -> f64 {
        self.parameters.long_period
    }

    pub fn warmup_bars(&self) -> usize {
        WARMUP_BARS
    }

    pub fn samples_seen(&self) -> usize {
        self.samples_seen
    }

    pub fn value(&self) -> f64 {
        self.current_value
    }

    pub fn state(&self) -> UltimateOscillatorState {
        UltimateOscillatorState {
            samples_seen: self.samples_seen,
            price_1: self.price_1,
            price_2: self.price_2,
            long_output_1: self.long_output_1,
            long_output_2: self.long_output_2,
            short_output_1: self.short_output_1,
            short_output_2: self.short_output_2,
            rms_count: self.rms_count,
            rms_next: self.rms_next,
            last_rms: self.last_rms,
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

        let (hp1, hp2) = if self.samples_seen < STARTUP_ZERO_COUNT {
            (0.0, 0.0)
        } else {
            let second_difference = sample - 2.0 * self.price_1 + self.price_2;
            let long_hp = self.long_c1 * second_difference
                + self.long_c2 * self.long_output_1
                + self.long_c3 * self.long_output_2;
            let short_hp = self.short_c1 * second_difference
                + self.short_c2 * self.short_output_1
                + self.short_c3 * self.short_output_2;
            (long_hp, short_hp)
        };

        if !hp1.is_finite() || !hp2.is_finite() {
            return Err("indicator high-pass arithmetic overflowed".to_string());
        }

        let signal = hp1 - hp2;
        if !signal.is_finite() {
            return Err("indicator signal arithmetic overflowed".to_string());
        }

        let square = signal * signal;
        if !square.is_finite() {
            return Err("indicator RMS square overflowed".to_string());
        }

        let write_index = self.rms_next;
        let next_rms_next = (write_index + 1) % RMS_LENGTH;
        let next_rms_count = if self.rms_count < RMS_LENGTH {
            self.rms_count + 1
        } else {
            RMS_LENGTH
        };

        let mut next_rms = self.last_rms;
        let mut next_output = self.last_output;
        let published = if next_rms_count < RMS_LENGTH {
            f64::NAN
        } else {
            let mut total = 0.0 + square;
            for lag in 1..RMS_LENGTH {
                let ring_index = (write_index + RMS_LENGTH - lag) % RMS_LENGTH;
                total = total + self.rms_squares[ring_index];
            }
            if !total.is_finite() {
                return Err("indicator RMS window sum overflowed".to_string());
            }
            if total != 0.0 {
                next_rms = (total / (RMS_LENGTH as f64)).sqrt();
            }
            if next_rms != 0.0 {
                next_output = signal / next_rms;
            }
            if !next_output.is_finite() {
                return Err("indicator normalized output overflowed".to_string());
            }
            next_output
        };

        self.rms_squares[write_index] = square;
        self.rms_next = next_rms_next;
        self.rms_count = next_rms_count;
        self.last_rms = next_rms;
        self.last_output = next_output;
        self.price_2 = self.price_1;
        self.price_1 = sample;
        self.long_output_2 = self.long_output_1;
        self.long_output_1 = hp1;
        self.short_output_2 = self.short_output_1;
        self.short_output_1 = hp2;
        self.samples_seen += 1;
        self.current_value = published;

        Ok(published)
    }

    pub fn update(&mut self, sample: f64) -> f64 {
        self.try_update(sample)
            .unwrap_or_else(|reason| panic!("UltimateOscillator::update failed: {reason}"))
    }
}

impl Indicator for UltimateOscillator {
    fn is_primed(&self) -> bool {
        self.rms_count == RMS_LENGTH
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
    use crate::indicators::john_ehlers::ultimate_oscillator::testdata as fixtures;
    use crate::indicators::john_ehlers::ultimate_oscillator::testdata::testdata as inputs;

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

    fn reference_cases() -> Vec<(&'static str, f64, f64, fn() -> Vec<f64>)> {
        vec![
            ("BE20_BW2", 20.0, 2.0, fixtures::expected_be20_bw2),
            ("BE1_BW2", 1.0, 2.0, fixtures::expected_be1_bw2),
            ("BE2_BW2", 2.0, 2.0, fixtures::expected_be2_bw2),
            ("BE3_BW2", 3.0, 2.0, fixtures::expected_be3_bw2),
            ("BE5_BW2", 5.0, 2.0, fixtures::expected_be5_bw2),
            ("BE10_BW2", 10.0, 2.0, fixtures::expected_be10_bw2),
            ("BE20_5_BW2", 20.5, 2.0, fixtures::expected_be20_5_bw2),
            ("BE30_BW2", 30.0, 2.0, fixtures::expected_be30_bw2),
            ("BE60_BW2", 60.0, 2.0, fixtures::expected_be60_bw2),
            ("BE100_BW2", 100.0, 2.0, fixtures::expected_be100_bw2),
            ("BE252_BW2", 252.0, 2.0, fixtures::expected_be252_bw2),
            ("BE20_BW1_4", 20.0, 1.4, fixtures::expected_be20_bw1_4),
            ("BE20_BW1_5", 20.0, 1.5, fixtures::expected_be20_bw1_5),
            ("BE20_BW3", 20.0, 3.0, fixtures::expected_be20_bw3),
            ("BE20_BW4", 20.0, 4.0, fixtures::expected_be20_bw4),
            ("BE20_BW8", 20.0, 8.0, fixtures::expected_be20_bw8),
        ]
    }

    #[test]
    fn test_reference_fixtures() {
        let close = inputs::test_input();
        assert_eq!(close.len(), 252);

        for (label, band_edge_value, bandwidth_value, expected_fn) in reference_cases() {
            let expected = expected_fn();
            assert_eq!(expected.len(), 252);

            let mut indicator = UltimateOscillator::new(&UltimateOscillatorParams {
                band_edge: band_edge_value,
                bandwidth: bandwidth_value,
                ..default_params()
            })
            .unwrap();
            assert_eq!(indicator.warmup_bars(), 99);
            assert!(!indicator.is_primed());
            assert!(indicator.value().is_nan());

            for (bar_index, &price) in close.iter().enumerate() {
                let actual = indicator.update(price);
                assert_eq!(indicator.samples_seen(), bar_index + 1);
                if bar_index < 99 {
                    assert!(!indicator.is_primed(), "{label}[{bar_index}] warmup");
                    assert!(actual.is_nan(), "{label}[{bar_index}] nan");
                } else {
                    assert!(indicator.is_primed(), "{label}[{bar_index}] primed");
                    assert!(actual.is_finite(), "{label}[{bar_index}] finite");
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
        assert_eq!(mnemonic(&default_params()), "ulosc(20, 2)");
        assert_eq!(
            mnemonic(&UltimateOscillatorParams {
                band_edge: -0.0,
                bandwidth: 2.0,
                ..default_params()
            }),
            "ulosc(0, 2)"
        );
        assert_eq!(
            mnemonic(&UltimateOscillatorParams {
                band_edge: 20.5,
                bandwidth: 1.5,
                ..default_params()
            }),
            "ulosc(20.5, 1.5)"
        );
        assert_eq!(
            mnemonic(&UltimateOscillatorParams {
                band_edge: 30.0,
                bandwidth: 2.0,
                bar_component: Some(BarComponent::Open),
                ..default_params()
            }),
            "ulosc(30, 2, o)"
        );
        assert_eq!(
            mnemonic(&UltimateOscillatorParams {
                band_edge: 30.0,
                bandwidth: 2.0,
                quote_component: Some(QuoteComponent::Bid),
                ..default_params()
            }),
            "ulosc(30, 2, b)"
        );
        assert_eq!(
            mnemonic(&UltimateOscillatorParams {
                band_edge: 30.0,
                bandwidth: 2.0,
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "ulosc(30, 2, v)"
        );
        assert_eq!(
            mnemonic(&UltimateOscillatorParams {
                band_edge: 30.0,
                bandwidth: 2.0,
                bar_component: Some(BarComponent::Median),
                quote_component: Some(QuoteComponent::Bid),
                ..default_params()
            }),
            "ulosc(30, 2, hl/2, b)"
        );
        assert_eq!(
            mnemonic(&UltimateOscillatorParams {
                band_edge: 30.0,
                bandwidth: 2.0,
                bar_component: Some(BarComponent::Typical),
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "ulosc(30, 2, hlc/3, v)"
        );
        assert_eq!(
            mnemonic(&UltimateOscillatorParams {
                band_edge: 30.0,
                bandwidth: 2.0,
                quote_component: Some(QuoteComponent::Ask),
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "ulosc(30, 2, a, v)"
        );
        assert_eq!(
            mnemonic(&UltimateOscillatorParams {
                band_edge: 30.0,
                bandwidth: 2.0,
                bar_component: Some(BarComponent::Average),
                quote_component: Some(QuoteComponent::Ask),
                trade_component: Some(TradeComponent::Volume),
            }),
            "ulosc(30, 2, ohlc/4, a, v)"
        );

        let indicator = UltimateOscillator::new_default().unwrap();
        assert_eq!(indicator.band_edge(), 20.0);
        assert_eq!(indicator.bandwidth(), 2.0);
        assert_eq!(indicator.long_period(), 40.0);
        let meta = indicator.metadata();
        assert_eq!(meta.identifier, Identifier::UltimateOscillatorEhlers);
        assert_eq!(meta.mnemonic, "ulosc(20, 2)");
        assert_eq!(meta.description, "Ultimate Oscillator ulosc(20, 2)");
        assert_eq!(meta.outputs.len(), 1);
        assert_eq!(meta.outputs[0].kind, UltimateOscillatorOutput::Value as i32);
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);
        assert_eq!(meta.outputs[0].mnemonic, "ulosc(20, 2)");

        let descriptor = descriptor_of(Identifier::UltimateOscillatorEhlers).unwrap();
        assert_eq!(descriptor.family, "John Ehlers");
        assert_eq!(descriptor.adaptivity, Adaptivity::Static);
        assert_eq!(descriptor.input_requirement, InputRequirement::ScalarInput);
        assert_eq!(descriptor.volume_usage, VolumeUsage::NoVolume);
        assert_eq!(descriptor.outputs.len(), 1);
        assert_eq!(descriptor.outputs[0].kind, 1);
        assert_eq!(descriptor.outputs[0].shape, Shape::Scalar);
        assert_eq!(descriptor.outputs[0].role, Role::Oscillator);
        assert_eq!(descriptor.outputs[0].pane, Pane::Own);
    }

    #[test]
    fn test_entity_adapters_match_scalar_stream() {
        let open = inputs::test_open();
        let high = inputs::test_high();
        let low = inputs::test_low();
        let close = inputs::test_input();

        let mut via_bar = UltimateOscillator::new(&UltimateOscillatorParams {
            bar_component: Some(BarComponent::Open),
            ..default_params()
        })
        .unwrap();
        let mut via_scalar = UltimateOscillator::new_default().unwrap();
        let mut via_quote = UltimateOscillator::new(&UltimateOscillatorParams {
            quote_component: Some(QuoteComponent::Mid),
            ..default_params()
        })
        .unwrap();
        let mut via_trade = UltimateOscillator::new(&UltimateOscillatorParams {
            trade_component: Some(TradeComponent::Price),
            ..default_params()
        })
        .unwrap();

        for bar_index in 0..130 {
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
    fn test_constants_ramps_nan_inf_overflow_reset_and_validation() {
        let close = inputs::test_input();

        for (_, band_edge_value, bandwidth_value, _) in reference_cases() {
            let mut const_ind = UltimateOscillator::new(&UltimateOscillatorParams {
                band_edge: band_edge_value,
                bandwidth: bandwidth_value,
                ..default_params()
            })
            .unwrap();
            let mut ramp_ind = UltimateOscillator::new(&UltimateOscillatorParams {
                band_edge: band_edge_value,
                bandwidth: bandwidth_value,
                ..default_params()
            })
            .unwrap();
            for step in 0..252 {
                let const_out = const_ind.update(25.0);
                let ramp_out = ramp_ind.update(10.0 + 0.75 * (step as f64));
                if step < 99 {
                    assert!(const_out.is_nan());
                    assert!(ramp_out.is_nan());
                } else {
                    assert_close_or_nan(const_out, 0.0, 1e-12, "constant");
                    assert_close_or_nan(ramp_out, 0.0, 1e-10, "ramp");
                }
            }
        }

        let mut impulse = UltimateOscillator::new(&UltimateOscillatorParams {
            band_edge: 4.0,
            bandwidth: 2.0,
            ..default_params()
        })
        .unwrap();
        for _ in 0..3 {
            impulse.update(0.0);
        }
        impulse.update(10.0);
        for _ in 0..96 {
            impulse.update(0.0);
        }
        assert!(impulse.is_primed());
        assert!(impulse.state().last_rms > 0.0);

        let mut subject = UltimateOscillator::new_default().unwrap();
        let mut clean = UltimateOscillator::new_default().unwrap();
        for bar_index in 0..130 {
            if matches!(bar_index, 0 | 2 | 50 | 99 | 105) {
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

        let mut overflow_ind = UltimateOscillator::new_default().unwrap();
        overflow_ind.update(1e300);
        overflow_ind.update(-1e300);
        overflow_ind.update(1e300);
        let overflow_before = overflow_ind.state();
        assert!(overflow_ind.try_update(-1e300).is_err());
        assert_eq!(overflow_ind.state(), overflow_before);

        subject.reset();
        let mut fresh = UltimateOscillator::new_default().unwrap();
        assert_eq!(subject.state(), fresh.state());
        assert!(!subject.is_primed());
        assert!(subject.value().is_nan());
        for (bar_index, &price) in close.iter().take(120).enumerate() {
            assert_close_or_nan(
                subject.update(price),
                fresh.update(price),
                EXACT_TOLERANCE,
                &format!("reset[{bar_index}]"),
            );
        }

        for bad in [
            UltimateOscillatorParams {
                band_edge: 0.999999,
                ..default_params()
            },
            UltimateOscillatorParams {
                band_edge: 0.0,
                ..default_params()
            },
            UltimateOscillatorParams {
                band_edge: -5.0,
                ..default_params()
            },
            UltimateOscillatorParams {
                band_edge: f64::NAN,
                ..default_params()
            },
            UltimateOscillatorParams {
                band_edge: f64::INFINITY,
                ..default_params()
            },
            UltimateOscillatorParams {
                bandwidth: 1.399999,
                ..default_params()
            },
            UltimateOscillatorParams {
                bandwidth: 0.0,
                ..default_params()
            },
            UltimateOscillatorParams {
                bandwidth: -2.0,
                ..default_params()
            },
            UltimateOscillatorParams {
                bandwidth: f64::NAN,
                ..default_params()
            },
            UltimateOscillatorParams {
                bandwidth: f64::INFINITY,
                ..default_params()
            },
            UltimateOscillatorParams {
                band_edge: 1e308,
                bandwidth: 2.0,
                ..default_params()
            },
        ] {
            assert!(UltimateOscillator::new(&bad).is_err());
        }
    }
}
