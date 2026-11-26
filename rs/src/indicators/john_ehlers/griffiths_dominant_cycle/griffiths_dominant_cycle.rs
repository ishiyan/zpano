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

const TWO_PI: f64 = 2.0 * PI;
const AGC_DECAY: f64 = 0.991;
const INITIAL_PEAK: f64 = 0.1;
const POWER_SCALE: f64 = 0.1;
const MAX_CYCLE_CHANGE: f64 = 2.0;
const ARRAY_LIMIT: i32 = 200;

/// Output indices for Ehlers' Griffiths Dominant Cycle indicator.
#[repr(u8)]
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum GriffithsDominantCycleOutput {
    Value = 1,
}

/// Parameters for Ehlers' Griffiths Dominant Cycle indicator (January 2025 article).
#[derive(Debug, Clone, Copy)]
pub struct GriffithsDominantCycleParams {
    /// Shortest evaluated integer cycle period and SuperSmoother cutoff in `[3, 199]`, `< upper_bound`. Default: `18`.
    pub lower_bound: i32,
    /// Longest evaluated integer cycle period and high-pass cutoff in `[4, 200]`, `> lower_bound`. Default: `40`.
    pub upper_bound: i32,
    /// Griffiths LMS adaptive filter tap count and reciprocal step size in `[2, 200]`. Default: `40`.
    pub length: i32,
    /// Bar component extracted by `update_bar`; `None` defaults to `Close`.
    pub bar_component: Option<BarComponent>,
    /// Quote component extracted by `update_quote`; `None` defaults to `Mid`.
    pub quote_component: Option<QuoteComponent>,
    /// Trade component extracted by `update_trade`; `None` defaults to `Price`.
    pub trade_component: Option<TradeComponent>,
}

pub type Params = GriffithsDominantCycleParams;

impl Default for GriffithsDominantCycleParams {
    fn default() -> Self {
        Self {
            lower_bound: 18,
            upper_bound: 40,
            length: 40,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Returns Ehlers' January 2025 article default parameters.
pub fn default_params() -> GriffithsDominantCycleParams {
    GriffithsDominantCycleParams::default()
}

/// Builds the mnemonic for `GriffithsDominantCycle`.
pub fn mnemonic(params: &GriffithsDominantCycleParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let comp_suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    format!(
        "gdc({}, {}, {}{comp_suffix})",
        params.lower_bound, params.upper_bound, params.length
    )
}

/// Immutable diagnostic snapshot of committed internal Griffiths LMS adaptive state.
#[derive(Debug, Clone, PartialEq)]
pub struct DominantCycleState {
    pub accepted_samples: usize,
    pub high_pass: f64,
    pub filtered: f64,
    pub peak: f64,
    pub signal: f64,
    pub fitted_value: f64,
    pub coefficients: Vec<f64>,
    pub power: Vec<f64>,
    pub cycle: f64,
}

/// Resolved integer parameters for an active `GriffithsDominantCycle` instance.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ResolvedParams {
    pub lower_bound: usize,
    pub upper_bound: usize,
    pub length: usize,
}

/// Ehlers' Griffiths Dominant Cycle indicator (January 2025 article).
pub struct GriffithsDominantCycle {
    resolved: ResolvedParams,
    bins_count: usize,
    mu_step: f64,
    prime_count: usize,
    hp1: f64,
    hp2: f64,
    hp3: f64,
    ss1: f64,
    ss2: f64,
    ss3: f64,
    cosines: Vec<Vec<f64>>,
    sines: Vec<Vec<f64>>,
    metadata: Metadata,
    sample_count: usize,
    price_previous: f64,
    price_older: f64,
    hp_previous: f64,
    hp_older: f64,
    lp_previous: f64,
    lp_older: f64,
    peak: f64,
    signal: f64,
    fitted_value: f64,
    history: Vec<f64>,
    coefficients: Vec<f64>,
    power: Vec<f64>,
    cycle: f64,
    current_value: f64,
    bar_func: fn(&Bar) -> f64,
    quote_func: fn(&Quote) -> f64,
    trade_func: fn(&Trade) -> f64,
}

impl GriffithsDominantCycle {
    /// Creates a new `GriffithsDominantCycle` with the supplied parameters.
    pub fn new(params: &GriffithsDominantCycleParams) -> Result<Self, String> {
        const INVALID: &str = "invalid Griffiths dominant cycle parameters";

        if params.lower_bound < 3 || params.lower_bound > ARRAY_LIMIT {
            return Err(format!(
                "{INVALID}: lower_bound must be in [3, {ARRAY_LIMIT}]"
            ));
        }
        if params.upper_bound < 4 || params.upper_bound > ARRAY_LIMIT {
            return Err(format!(
                "{INVALID}: upper_bound must be in [4, {ARRAY_LIMIT}]"
            ));
        }
        if params.length < 2 || params.length > ARRAY_LIMIT {
            return Err(format!("{INVALID}: length must be in [2, {ARRAY_LIMIT}]"));
        }
        if params.lower_bound >= params.upper_bound {
            return Err(format!(
                "{INVALID}: lower_bound must be less than upper_bound"
            ));
        }

        let lower_bound = params.lower_bound as usize;
        let upper_bound = params.upper_bound as usize;
        let tap_count = params.length as usize;
        let bins_count = upper_bound - lower_bound + 1;
        let prime_count = tap_count.max(4);
        let mu_step = 1.0 / (tap_count as f64);

        let hp_angle = SQRT_2 * PI / (upper_bound as f64);
        let hp_alpha = (-hp_angle).exp();
        let hp2 = 2.0 * hp_alpha * hp_angle.cos();
        let hp3 = -hp_alpha * hp_alpha;
        let hp1 = (1.0 + hp2 - hp3) / 4.0;

        let ss_angle = SQRT_2 * PI / (lower_bound as f64);
        let ss_alpha = (-ss_angle).exp();
        let ss2 = 2.0 * ss_alpha * ss_angle.cos();
        let ss3 = -ss_alpha * ss_alpha;
        let ss1 = 1.0 - ss2 - ss3;

        let mut cosines = Vec::with_capacity(bins_count);
        let mut sines = Vec::with_capacity(bins_count);
        for bin_index in 0..bins_count {
            let period = (lower_bound + bin_index) as f64;
            let mut cosine_row = vec![0.0; tap_count + 1];
            let mut sine_row = vec![0.0; tap_count + 1];
            for tap in 1..=tap_count {
                let angle = (TWO_PI * (tap as f64)) / period;
                cosine_row[tap] = angle.cos();
                sine_row[tap] = angle.sin();
            }
            cosines.push(cosine_row);
            sines.push(sine_row);
        }

        let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);

        let mnemonic_text = mnemonic(params);
        let description_text = format!("Griffiths dominant cycle {mnemonic_text}");
        let metadata = build_metadata(
            Identifier::GriffithsDominantCycle,
            &mnemonic_text,
            &description_text,
            &[OutputText {
                mnemonic: mnemonic_text.clone(),
                description: description_text.clone(),
            }],
        );

        let mut instance = Self {
            resolved: ResolvedParams {
                lower_bound,
                upper_bound,
                length: tap_count,
            },
            bins_count,
            mu_step,
            prime_count,
            hp1,
            hp2,
            hp3,
            ss1,
            ss2,
            ss3,
            cosines,
            sines,
            metadata,
            sample_count: 0,
            price_previous: 0.0,
            price_older: 0.0,
            hp_previous: 0.0,
            hp_older: 0.0,
            lp_previous: 0.0,
            lp_older: 0.0,
            peak: INITIAL_PEAK,
            signal: 0.0,
            fitted_value: 0.0,
            history: vec![0.0; tap_count],
            coefficients: vec![0.0; tap_count + 1],
            power: vec![0.0; bins_count],
            cycle: 0.0,
            current_value: f64::NAN,
            bar_func: bar_component_value(bar_comp),
            quote_func: quote_component_value(quote_comp),
            trade_func: trade_component_value(trade_comp),
        };
        instance.reset();
        Ok(instance)
    }

    /// Creates a `GriffithsDominantCycle` with Ehlers' January 2025 article defaults.
    pub fn new_default() -> Result<Self, String> {
        Self::new(&default_params())
    }

    /// Alias for `new_default`.
    pub fn default_instance() -> Result<Self, String> {
        Self::new_default()
    }

    /// Clears streaming state while preserving configuration.
    pub fn reset(&mut self) {
        self.sample_count = 0;
        self.price_previous = 0.0;
        self.price_older = 0.0;
        self.hp_previous = 0.0;
        self.hp_older = 0.0;
        self.lp_previous = 0.0;
        self.lp_older = 0.0;
        self.peak = INITIAL_PEAK;
        self.signal = 0.0;
        self.fitted_value = 0.0;
        self.history.fill(0.0);
        self.coefficients.fill(0.0);
        self.power.fill(0.0);
        self.cycle = 0.0;
        self.current_value = f64::NAN;
    }

    pub fn parameters(&self) -> ResolvedParams {
        self.resolved
    }

    pub fn lower_bound(&self) -> usize {
        self.resolved.lower_bound
    }

    pub fn upper_bound(&self) -> usize {
        self.resolved.upper_bound
    }

    pub fn length(&self) -> usize {
        self.resolved.length
    }

    pub fn warmup_bars(&self) -> usize {
        self.prime_count - 1
    }

    pub fn samples_seen(&self) -> usize {
        self.sample_count
    }

    pub fn value(&self) -> f64 {
        self.current_value
    }

    pub fn state(&self) -> DominantCycleState {
        DominantCycleState {
            accepted_samples: self.sample_count,
            high_pass: self.hp_previous,
            filtered: self.lp_previous,
            peak: self.peak,
            signal: self.signal,
            fitted_value: self.fitted_value,
            coefficients: self.coefficients.clone(),
            power: self.power.clone(),
            cycle: self.cycle,
        }
    }

    /// Updates the indicator with one scalar observation, returning `Err` on infinite or overflowing input.
    pub fn try_update(&mut self, sample: f64) -> Result<f64, String> {
        if sample.is_nan() {
            return Ok(f64::NAN);
        }
        if !sample.is_finite() {
            return Err("input must be finite or NaN (missing sample)".to_string());
        }

        let next_count = self.sample_count + 1;
        let (high_pass, filtered) = if next_count < 4 {
            (0.0, 0.0)
        } else {
            let hp_candidate = self.hp1 * (sample - 2.0 * self.price_previous + self.price_older)
                + self.hp2 * self.hp_previous
                + self.hp3 * self.hp_older;
            let lp_candidate = self.ss1 * (hp_candidate + self.hp_previous) / 2.0
                + self.ss2 * self.lp_previous
                + self.ss3 * self.lp_older;
            if !hp_candidate.is_finite() || !lp_candidate.is_finite() {
                return Err(
                    "filter calculation overflowed; input magnitude is too large".to_string(),
                );
            }
            (hp_candidate, lp_candidate)
        };

        let mut next_peak = AGC_DECAY * self.peak;
        if filtered.abs() > next_peak {
            next_peak = filtered.abs();
        }
        let next_signal = if next_peak != 0.0 {
            filtered / next_peak
        } else {
            self.signal
        };
        if !next_peak.is_finite() || !next_signal.is_finite() {
            return Err("AGC calculation overflowed".to_string());
        }

        let tap_count = self.resolved.length;
        let mut next_history = vec![0.0; tap_count];
        next_history[0] = next_signal;
        if tap_count > 1 {
            next_history[1..tap_count].copy_from_slice(&self.history[0..(tap_count - 1)]);
        }

        let mut window = vec![0.0; tap_count + 1];
        for tap in 1..=tap_count {
            window[tap] = next_history[tap_count - tap];
        }

        let mut fitted = 0.0;
        for tap in 1..=tap_count {
            fitted += window[tap_count - tap] * self.coefficients[tap];
        }
        let error_term = window[tap_count] - fitted;
        let mut next_coefficients = self.coefficients.clone();
        for tap in 1..=tap_count {
            next_coefficients[tap] += self.mu_step * error_term * window[tap_count - tap];
            if !next_coefficients[tap].is_finite() {
                return Err(
                    "input causes non-finite adaptive coefficient arithmetic; state was not changed"
                        .to_string(),
                );
            }
        }

        let mut raw_power = vec![0.0; self.bins_count];
        for bin_index in 0..self.bins_count {
            let cosine_row = &self.cosines[bin_index];
            let sine_row = &self.sines[bin_index];
            let mut real_part = 0.0;
            let mut imaginary_part = 0.0;
            for tap in 1..=tap_count {
                let coefficient = next_coefficients[tap];
                real_part += coefficient * cosine_row[tap];
                imaginary_part += coefficient * sine_row[tap];
            }
            let denominator =
                (1.0 - real_part) * (1.0 - real_part) + imaginary_part * imaginary_part;
            if denominator <= 0.0 || !denominator.is_finite() {
                return Err("all-pole spectrum denominator is not finite and positive".to_string());
            }
            let power_bin = POWER_SCALE / denominator;
            if !power_bin.is_finite() {
                return Err("all-pole spectrum power overflowed".to_string());
            }
            raw_power[bin_index] = power_bin;
        }

        let mut peak_maximum = 0.0;
        let mut peak_period = self.resolved.lower_bound as f64;
        for (bin_index, &power_bin) in raw_power.iter().enumerate() {
            if power_bin > peak_maximum {
                peak_maximum = power_bin;
                peak_period = (self.resolved.lower_bound + bin_index) as f64;
            }
        }

        let mut next_cycle = peak_period;
        if next_cycle > self.cycle + MAX_CYCLE_CHANGE {
            next_cycle = self.cycle + MAX_CYCLE_CHANGE;
        }
        if next_cycle < self.cycle - MAX_CYCLE_CHANGE {
            next_cycle = self.cycle - MAX_CYCLE_CHANGE;
        }

        self.sample_count = next_count;
        self.price_older = self.price_previous;
        self.price_previous = sample;
        self.hp_older = self.hp_previous;
        self.hp_previous = high_pass;
        self.lp_older = self.lp_previous;
        self.lp_previous = filtered;
        self.peak = next_peak;
        self.signal = next_signal;
        self.fitted_value = fitted;
        self.history = next_history;
        self.coefficients = next_coefficients;
        self.power = raw_power;
        self.cycle = next_cycle;

        if self.sample_count >= self.prime_count {
            self.current_value = next_cycle;
            Ok(next_cycle)
        } else {
            self.current_value = f64::NAN;
            Ok(f64::NAN)
        }
    }

    /// Updates the indicator with one scalar observation, panicking on non-NaN invalid input.
    pub fn update(&mut self, sample: f64) -> f64 {
        self.try_update(sample)
            .unwrap_or_else(|err| panic!("GriffithsDominantCycle::update failed: {err}"))
    }
}

impl Indicator for GriffithsDominantCycle {
    fn is_primed(&self) -> bool {
        self.sample_count >= self.prime_count
    }

    fn metadata(&self) -> Metadata {
        self.metadata.clone()
    }

    fn update_scalar(&mut self, sample: &Scalar) -> Output {
        let output_value = self.update(sample.value);
        vec![Box::new(Scalar::new(sample.time, output_value))]
    }

    fn update_bar(&mut self, sample: &Bar) -> Output {
        let price = (self.bar_func)(sample);
        let output_value = self.update(price);
        vec![Box::new(Scalar::new(sample.time, output_value))]
    }

    fn update_quote(&mut self, sample: &Quote) -> Output {
        let price = (self.quote_func)(sample);
        let output_value = self.update(price);
        vec![Box::new(Scalar::new(sample.time, output_value))]
    }

    fn update_trade(&mut self, sample: &Trade) -> Output {
        let price = (self.trade_func)(sample);
        let output_value = self.update(price);
        vec![Box::new(Scalar::new(sample.time, output_value))]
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
    use crate::indicators::john_ehlers::griffiths_dominant_cycle::testdata as fixtures;
    use crate::indicators::john_ehlers::griffiths_dominant_cycle::testdata::testdata as inputs;

    const FIXTURE_TOLERANCE: f64 = 2e-13;

    fn assert_close_or_nan(actual: f64, expected: f64, context: &str) {
        if expected.is_nan() {
            assert!(actual.is_nan(), "{context}: expected NaN, got {actual}");
            return;
        }
        assert!(!actual.is_nan(), "{context}: expected {expected}, got NaN");
        let difference = (actual - expected).abs();
        assert!(
            difference <= FIXTURE_TOLERANCE,
            "{context}: expected {expected:.17e}, got {actual:.17e} (diff {difference:.3e})"
        );
    }

    #[test]
    fn test_griffiths_dominant_cycle_reference_fixtures() {
        let closes = inputs::test_input();
        assert_eq!(closes.len(), 252);

        let cases: [(&str, GriffithsDominantCycleParams, Vec<f64>); 8] = [
            (
                "LB10_UB40_L40",
                GriffithsDominantCycleParams {
                    lower_bound: 10,
                    upper_bound: 40,
                    length: 40,
                    ..Default::default()
                },
                fixtures::expected_lb10_ub40_l40_dc(),
            ),
            (
                "LB10_UB40_L54",
                GriffithsDominantCycleParams {
                    lower_bound: 10,
                    upper_bound: 40,
                    length: 54,
                    ..Default::default()
                },
                fixtures::expected_lb10_ub40_l54_dc(),
            ),
            (
                "LB18_UB40_L40",
                GriffithsDominantCycleParams {
                    lower_bound: 18,
                    upper_bound: 40,
                    length: 40,
                    ..Default::default()
                },
                fixtures::expected_lb18_ub40_l40_dc(),
            ),
            (
                "LB18_UB40_L80",
                GriffithsDominantCycleParams {
                    lower_bound: 18,
                    upper_bound: 40,
                    length: 80,
                    ..Default::default()
                },
                fixtures::expected_lb18_ub40_l80_dc(),
            ),
            (
                "LB12_UB24_L24",
                GriffithsDominantCycleParams {
                    lower_bound: 12,
                    upper_bound: 24,
                    length: 24,
                    ..Default::default()
                },
                fixtures::expected_lb12_ub24_l24_dc(),
            ),
            (
                "LB9_UB18_L18",
                GriffithsDominantCycleParams {
                    lower_bound: 9,
                    upper_bound: 18,
                    length: 18,
                    ..Default::default()
                },
                fixtures::expected_lb9_ub18_l18_dc(),
            ),
            (
                "LB9_UB99_L99",
                GriffithsDominantCycleParams {
                    lower_bound: 9,
                    upper_bound: 99,
                    length: 99,
                    ..Default::default()
                },
                fixtures::expected_lb9_ub99_l99_dc(),
            ),
            (
                "LB24_UB60_L60",
                GriffithsDominantCycleParams {
                    lower_bound: 24,
                    upper_bound: 60,
                    length: 60,
                    ..Default::default()
                },
                fixtures::expected_lb24_ub60_l60_dc(),
            ),
        ];

        for (case_name, params, expected_dc) in cases {
            let mut indicator = GriffithsDominantCycle::new(&params).unwrap();
            let tap_count = params.length as usize;
            let prime_count = tap_count.max(4);
            let mut previous_cycle = 0.0;

            for (bar_index, &close_price) in closes.iter().enumerate() {
                let actual = indicator.update(close_price);
                assert_eq!(indicator.is_primed(), bar_index + 1 >= prime_count);
                assert_close_or_nan(actual, expected_dc[bar_index], &format!("{case_name}[{bar_index}]"));
                assert_close_or_nan(
                    indicator.value(),
                    expected_dc[bar_index],
                    &format!("{case_name}[{bar_index}] stored"),
                );

                let current_state = indicator.state();
                assert!((current_state.cycle - previous_cycle).abs() <= MAX_CYCLE_CHANGE + 1e-15);
                previous_cycle = current_state.cycle;
                assert_eq!(current_state.coefficients[0], 0.0);
                assert_eq!(current_state.coefficients[tap_count], 0.0);
            }
        }
    }

    #[test]
    fn test_griffiths_dominant_cycle_mnemonics_metadata_and_descriptor() {
        assert_eq!(mnemonic(&default_params()), "gdc(18, 40, 40)");
        assert_eq!(
            mnemonic(&GriffithsDominantCycleParams {
                lower_bound: 12,
                upper_bound: 24,
                length: 24,
                bar_component: Some(BarComponent::Median),
                ..Default::default()
            }),
            "gdc(12, 24, 24, hl/2)"
        );

        let indicator = GriffithsDominantCycle::new_default().unwrap();
        let meta = indicator.metadata();
        assert_eq!(meta.identifier, Identifier::GriffithsDominantCycle);
        assert_eq!(meta.mnemonic, "gdc(18, 40, 40)");
        assert_eq!(meta.description, "Griffiths dominant cycle gdc(18, 40, 40)");
        assert_eq!(meta.outputs.len(), 1);
        assert_eq!(
            meta.outputs[0].kind,
            GriffithsDominantCycleOutput::Value as i32
        );
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);

        let desc = descriptor_of(Identifier::GriffithsDominantCycle).unwrap();
        assert_eq!(desc.family, "John Ehlers");
        assert_eq!(desc.adaptivity, Adaptivity::Adaptive);
        assert_eq!(desc.input_requirement, InputRequirement::ScalarInput);
        assert_eq!(desc.volume_usage, VolumeUsage::NoVolume);
        assert_eq!(desc.outputs.len(), 1);
        assert_eq!(desc.outputs[0].role, Role::CyclePeriod);
        assert_eq!(desc.outputs[0].pane, Pane::Own);
    }

    #[test]
    fn test_griffiths_dominant_cycle_entity_routing() {
        let closes = inputs::test_input();
        let opens = inputs::test_open();
        let highs = inputs::test_high();
        let lows = inputs::test_low();

        let mut scalar_ind = GriffithsDominantCycle::new_default().unwrap();
        let mut bar_ind = GriffithsDominantCycle::new_default().unwrap();
        let mut quote_ind = GriffithsDominantCycle::new_default().unwrap();
        let mut trade_ind = GriffithsDominantCycle::new_default().unwrap();
        let mut median_ind = GriffithsDominantCycle::new(&GriffithsDominantCycleParams {
            bar_component: Some(BarComponent::Median),
            ..Default::default()
        })
        .unwrap();
        let mut median_direct = GriffithsDominantCycle::new_default().unwrap();

        for bar_index in 0..60 {
            let stamp = (1_700_000_000 + bar_index * 86_400) as i64;
            let close_price = closes[bar_index];
            let scalar_sample = Scalar::new(stamp, close_price);
            let bar_sample = Bar {
                time: stamp,
                open: opens[bar_index],
                high: highs[bar_index],
                low: lows[bar_index],
                close: close_price,
                volume: 100.0,
            };
            let quote_sample = Quote {
                time: stamp,
                bid_price: close_price - 0.5,
                ask_price: close_price + 0.5,
                bid_size: 10.0,
                ask_size: 10.0,
            };
            let trade_sample = Trade {
                time: stamp,
                price: close_price,
                volume: 50.0,
            };

            let scalar_out = *scalar_ind.update_scalar(&scalar_sample)[0]
                .downcast_ref::<Scalar>()
                .unwrap();
            let bar_out = *bar_ind.update_bar(&bar_sample)[0]
                .downcast_ref::<Scalar>()
                .unwrap();
            let quote_out = *quote_ind.update_quote(&quote_sample)[0]
                .downcast_ref::<Scalar>()
                .unwrap();
            let trade_out = *trade_ind.update_trade(&trade_sample)[0]
                .downcast_ref::<Scalar>()
                .unwrap();

            assert_eq!(scalar_out.time, stamp);
            assert_close_or_nan(scalar_out.value, bar_out.value, "bar routing");
            assert_close_or_nan(scalar_out.value, quote_out.value, "quote routing");
            assert_close_or_nan(scalar_out.value, trade_out.value, "trade routing");

            let median_out = *median_ind.update_bar(&bar_sample)[0]
                .downcast_ref::<Scalar>()
                .unwrap();
            let expected_median = median_direct.update((highs[bar_index] + lows[bar_index]) / 2.0);
            assert_close_or_nan(median_out.value, expected_median, "median routing");
        }
    }

    #[test]
    fn test_griffiths_dominant_cycle_edge_cases_and_validation() {
        let mut short_ind = GriffithsDominantCycle::new(&GriffithsDominantCycleParams {
            lower_bound: 18,
            upper_bound: 40,
            length: 2,
            ..Default::default()
        })
        .unwrap();
        assert_eq!(short_ind.warmup_bars(), 3);
        for step in 1..=14 {
            let output_value = short_ind.update(100.0);
            let expected_internal = (2 * step).min(18) as f64;
            assert_eq!(short_ind.state().signal, 0.0);
            assert_eq!(short_ind.state().cycle, expected_internal);
            if step < 4 {
                assert!(output_value.is_nan());
            } else {
                assert_eq!(output_value, expected_internal);
            }
        }

        let mut boundary_ind = GriffithsDominantCycle::new(&GriffithsDominantCycleParams {
            lower_bound: 9,
            upper_bound: 200,
            length: 200,
            ..Default::default()
        })
        .unwrap();
        for step in 0..210 {
            let synthetic = 100.0 + (TWO_PI * (step as f64) / 30.0).sin();
            let output_value = boundary_ind.update(synthetic);
            if step + 1 < 200 {
                assert!(output_value.is_nan());
            } else {
                assert!(output_value.is_finite());
            }
        }

        let closes = inputs::test_input();
        let mut subject = GriffithsDominantCycle::new_default().unwrap();
        let mut clean = GriffithsDominantCycle::new_default().unwrap();
        for &close_price in &closes[..60] {
            let before = subject.state();
            assert!(subject.update(f64::NAN).is_nan());
            assert_eq!(subject.state(), before);
            assert_close_or_nan(
                subject.update(close_price),
                clean.update(close_price),
                "NaN invariance",
            );
        }

        let saved_state = subject.state();
        for bad_sample in [f64::INFINITY, f64::NEG_INFINITY] {
            assert!(subject.try_update(bad_sample).is_err());
            assert_eq!(subject.state(), saved_state);
        }

        let mut overflow_ind = GriffithsDominantCycle::new_default().unwrap();
        for sample in [0.0, 0.0, -1e308] {
            overflow_ind.update(sample);
        }
        let overflow_before = overflow_ind.state();
        assert!(overflow_ind.try_update(1e308).is_err());
        assert_eq!(overflow_ind.state(), overflow_before);

        subject.reset();
        let mut fresh = GriffithsDominantCycle::new_default().unwrap();
        assert_eq!(subject.state(), fresh.state());
        for &close_price in &closes[..50] {
            assert_close_or_nan(
                subject.update(close_price),
                fresh.update(close_price),
                "post-reset parity",
            );
        }

        for bad_params in [
            GriffithsDominantCycleParams {
                lower_bound: 2,
                ..Default::default()
            },
            GriffithsDominantCycleParams {
                lower_bound: 200,
                upper_bound: 200,
                ..Default::default()
            },
            GriffithsDominantCycleParams {
                lower_bound: 40,
                upper_bound: 40,
                ..Default::default()
            },
            GriffithsDominantCycleParams {
                upper_bound: 201,
                ..Default::default()
            },
            GriffithsDominantCycleParams {
                length: 1,
                ..Default::default()
            },
            GriffithsDominantCycleParams {
                length: 201,
                ..Default::default()
            },
        ] {
            assert!(GriffithsDominantCycle::new(&bad_params).is_err());
        }
    }
}
