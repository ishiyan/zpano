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

const MIN_PERIOD: f64 = 1.0;
const HANN_LENGTH: usize = 12;
const RMS_LENGTH: usize = 100;
const WARMUP_BARS: usize = (HANN_LENGTH - 1) + (RMS_LENGTH - 1);
const TWO_PI: f64 = 2.0 * PI;
const DEGREES_TO_RADIANS: f64 = PI / 180.0;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum SyntheticOscillatorOutput {
    Value = 1,
}

pub type OutputKind = SyntheticOscillatorOutput;

impl SyntheticOscillatorOutput {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Value => "value",
        }
    }
}

impl std::fmt::Display for SyntheticOscillatorOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct SyntheticOscillatorParams {
    pub lower_bound: f64,
    pub upper_bound: f64,
    pub length: usize,
    pub bar_component: Option<BarComponent>,
    pub quote_component: Option<QuoteComponent>,
    pub trade_component: Option<TradeComponent>,
}

pub type Params = SyntheticOscillatorParams;

impl Default for SyntheticOscillatorParams {
    fn default() -> Self {
        Self {
            lower_bound: 15.0,
            upper_bound: 25.0,
            length: 4,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

pub fn default_params() -> SyntheticOscillatorParams {
    SyntheticOscillatorParams::default()
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct SyntheticOscillatorState {
    pub hann: f64,
    pub highpass: f64,
    pub lowpass: f64,
    pub real: f64,
    pub roc: f64,
    pub imag: f64,
    pub denominator: f64,
    pub dominant_cycle: f64,
    pub bandpass: f64,
    pub phase_degrees: f64,
    pub synth: f64,
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ResolvedSyntheticOscillatorParams {
    pub lower_bound: f64,
    pub upper_bound: f64,
    pub length: usize,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum BiquadKind {
    Highpass,
    SuperSmoother,
    UltimateSmoother,
}

#[derive(Debug, Clone, Copy)]
struct BiquadCoefficients {
    b: f64,
    square: f64,
    gain: f64,
    kind: BiquadKind,
}

#[derive(Debug, Clone, Copy, Default)]
struct BiquadState {
    count: usize,
    price_1: f64,
    price_2: f64,
    output_1: f64,
    output_2: f64,
}

#[derive(Debug, Clone, Copy)]
struct RmsPreview {
    rms_value: f64,
    primed: bool,
    write_square: f64,
    next_count: usize,
    next_index: usize,
    next_last_rms: f64,
}

fn to_radians(degrees: f64) -> f64 {
    degrees * DEGREES_TO_RADIANS
}

fn format_number(number: f64) -> String {
    let normalized = if number == 0.0 { 0.0 } else { number };
    format!("{normalized}")
}

fn make_biquad_coefficients(period: f64, kind: BiquadKind) -> Result<BiquadCoefficients, String> {
    let theta = SQRT_2 * PI / period;
    let radius = (-theta).exp();
    let b = 2.0 * radius * theta.cos();
    let square = radius * radius;
    let gain = match kind {
        BiquadKind::SuperSmoother => (1.0 - b + square) / 2.0,
        BiquadKind::Highpass | BiquadKind::UltimateSmoother => (1.0 + b + square) / 4.0,
    };
    if !b.is_finite() || !square.is_finite() || !gain.is_finite() {
        return Err("period must yield finite second-order filter coefficients".to_string());
    }
    Ok(BiquadCoefficients {
        b,
        square,
        gain,
        kind,
    })
}

fn step_biquad(
    coefficients: BiquadCoefficients,
    current_state: BiquadState,
    price: f64,
) -> Result<(f64, BiquadState), String> {
    if !price.is_finite() {
        return Err("biquad input must be finite".to_string());
    }

    let output = if current_state.count < 3 {
        match coefficients.kind {
            BiquadKind::Highpass => 0.0,
            BiquadKind::SuperSmoother | BiquadKind::UltimateSmoother => price,
        }
    } else {
        match coefficients.kind {
            BiquadKind::Highpass => {
                coefficients.gain * (price - 2.0 * current_state.price_1 + current_state.price_2)
                    + coefficients.b * current_state.output_1
                    - coefficients.square * current_state.output_2
            }
            BiquadKind::SuperSmoother => {
                coefficients.gain * (price + current_state.price_1)
                    + coefficients.b * current_state.output_1
                    - coefficients.square * current_state.output_2
            }
            BiquadKind::UltimateSmoother => {
                (1.0 - coefficients.gain) * price
                    + (2.0 * coefficients.gain - coefficients.b) * current_state.price_1
                    - (coefficients.gain - coefficients.square) * current_state.price_2
                    + coefficients.b * current_state.output_1
                    - coefficients.square * current_state.output_2
            }
        }
    };

    if !output.is_finite() {
        return Err("biquad output must be finite".to_string());
    }

    Ok((
        output,
        BiquadState {
            count: current_state.count + 1,
            price_1: price,
            price_2: current_state.price_1,
            output_1: output,
            output_2: current_state.output_1,
        },
    ))
}

fn preview_rms(
    squares: &[f64; RMS_LENGTH],
    count: usize,
    next_index: usize,
    last_rms: f64,
    sample: f64,
) -> Result<RmsPreview, String> {
    if !sample.is_finite() {
        return Err("RMS input must be finite".to_string());
    }
    let square = sample * sample;
    if !square.is_finite() {
        return Err("squared RMS input must be finite".to_string());
    }

    let updated_count = if count < RMS_LENGTH { count + 1 } else { RMS_LENGTH };
    let updated_next = (next_index + 1) % RMS_LENGTH;
    if updated_count < RMS_LENGTH {
        return Ok(RmsPreview {
            rms_value: f64::NAN,
            primed: false,
            write_square: square,
            next_count: updated_count,
            next_index: updated_next,
            next_last_rms: last_rms,
        });
    }

    let mut total = 0.0;
    for lag in 0..RMS_LENGTH {
        let term = if lag == 0 {
            square
        } else {
            squares[(updated_next + RMS_LENGTH - 1 - lag) % RMS_LENGTH]
        };
        total += term;
    }
    if !total.is_finite() {
        return Err("RMS sum must be finite".to_string());
    }

    let updated_last_rms = if total != 0.0 {
        (total / (RMS_LENGTH as f64)).sqrt()
    } else {
        last_rms
    };

    Ok(RmsPreview {
        rms_value: updated_last_rms,
        primed: true,
        write_square: square,
        next_count: updated_count,
        next_index: updated_next,
        next_last_rms: updated_last_rms,
    })
}

fn initial_snapshot_state() -> SyntheticOscillatorState {
    SyntheticOscillatorState {
        hann: f64::NAN,
        highpass: f64::NAN,
        lowpass: f64::NAN,
        real: 0.0,
        roc: 0.0,
        imag: 0.0,
        denominator: 0.0,
        dominant_cycle: 0.0,
        bandpass: 0.0,
        phase_degrees: 0.0,
        synth: 0.0,
    }
}

pub fn mnemonic(params: &SyntheticOscillatorParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    let lower_text = format_number(params.lower_bound);
    let upper_text = format_number(params.upper_bound);
    format!("syosc({lower_text}, {upper_text}, {}{suffix})", params.length)
}

pub struct SyntheticOscillator {
    line: LineIndicator,
    metadata: Metadata,
    parameters: ResolvedSyntheticOscillatorParams,
    midpoint_value: f64,

    hann_weights: [f64; HANN_LENGTH],
    hann_coefficient: f64,

    measurement_hp_coeffs: BiquadCoefficients,
    measurement_lp_coeffs: BiquadCoefficients,
    timing_hp_coeffs: BiquadCoefficients,
    timing_lp_coeffs: BiquadCoefficients,

    hann_prices: [f64; HANN_LENGTH],
    hann_count: usize,
    hann_next: usize,

    measurement_hp_state: BiquadState,
    measurement_lp_state: BiquadState,
    timing_hp_state: BiquadState,
    timing_lp_state: BiquadState,

    rms_real_squares: [f64; RMS_LENGTH],
    rms_real_count: usize,
    rms_real_next: usize,
    rms_real_last: f64,

    rms_imag_squares: [f64; RMS_LENGTH],
    rms_imag_count: usize,
    rms_imag_next: usize,
    rms_imag_last: f64,

    samples_seen: usize,
    real_value: f64,
    imag_value: f64,
    dominant_cycle_value: f64,
    bandpass_value: f64,
    phase_value: f64,
    synth_value: f64,
    current_value: f64,
    snapshot_state: SyntheticOscillatorState,
}

impl SyntheticOscillator {
    pub fn new(params: &SyntheticOscillatorParams) -> Result<Self, String> {
        if !params.lower_bound.is_finite() || params.lower_bound < MIN_PERIOD {
            return Err(
                "invalid synthetic oscillator parameters: lowerBound must be a finite real >= 1"
                    .to_string(),
            );
        }
        if !params.upper_bound.is_finite() || params.upper_bound < MIN_PERIOD {
            return Err(
                "invalid synthetic oscillator parameters: upperBound must be a finite real >= 1"
                    .to_string(),
            );
        }
        if params.lower_bound > params.upper_bound {
            return Err(
                "invalid synthetic oscillator parameters: lowerBound must not exceed upperBound"
                    .to_string(),
            );
        }
        if params.length < 1 {
            return Err(
                "invalid synthetic oscillator parameters: length must be a positive integer >= 1"
                    .to_string(),
            );
        }

        let product = params.lower_bound * params.upper_bound;
        if !product.is_finite() {
            return Err(
                "invalid synthetic oscillator parameters: bound product must be finite"
                    .to_string(),
            );
        }
        let midpoint_value = product.sqrt();

        let mut hann_weights = [0.0; HANN_LENGTH];
        let mut hann_coefficient = 0.0;
        for step in 1..=HANN_LENGTH {
            let weight =
                1.0 - to_radians(360.0 * (step as f64) / ((HANN_LENGTH + 1) as f64)).cos();
            hann_weights[step - 1] = weight;
            hann_coefficient += weight;
        }

        let measurement_hp_coeffs =
            make_biquad_coefficients(params.upper_bound, BiquadKind::Highpass)?;
        let measurement_lp_coeffs =
            make_biquad_coefficients(params.lower_bound, BiquadKind::SuperSmoother)?;
        let timing_hp_coeffs = make_biquad_coefficients(midpoint_value, BiquadKind::Highpass)?;
        let timing_lp_coeffs =
            make_biquad_coefficients(midpoint_value, BiquadKind::UltimateSmoother)?;

        let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);

        let bar_func = bar_component_value(bar_comp);
        let quote_func = quote_component_value(quote_comp);
        let trade_func = trade_component_value(trade_comp);

        let mnemonic_text = mnemonic(params);
        let description_text = format!("Synthetic Oscillator {mnemonic_text}");
        let metadata = build_metadata(
            Identifier::SyntheticOscillator,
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
            parameters: ResolvedSyntheticOscillatorParams {
                lower_bound: params.lower_bound,
                upper_bound: params.upper_bound,
                length: params.length,
            },
            midpoint_value,
            hann_weights,
            hann_coefficient,
            measurement_hp_coeffs,
            measurement_lp_coeffs,
            timing_hp_coeffs,
            timing_lp_coeffs,
            hann_prices: [0.0; HANN_LENGTH],
            hann_count: 0,
            hann_next: 0,
            measurement_hp_state: BiquadState::default(),
            measurement_lp_state: BiquadState::default(),
            timing_hp_state: BiquadState::default(),
            timing_lp_state: BiquadState::default(),
            rms_real_squares: [0.0; RMS_LENGTH],
            rms_real_count: 0,
            rms_real_next: 0,
            rms_real_last: 0.0,
            rms_imag_squares: [0.0; RMS_LENGTH],
            rms_imag_count: 0,
            rms_imag_next: 0,
            rms_imag_last: 0.0,
            samples_seen: 0,
            real_value: 0.0,
            imag_value: 0.0,
            dominant_cycle_value: 0.0,
            bandpass_value: 0.0,
            phase_value: 0.0,
            synth_value: 0.0,
            current_value: f64::NAN,
            snapshot_state: initial_snapshot_state(),
        })
    }

    pub fn new_default() -> Result<Self, String> {
        Self::new(&default_params())
    }

    pub fn default_instance() -> Result<Self, String> {
        Self::new_default()
    }

    pub fn reset(&mut self) {
        self.hann_prices = [0.0; HANN_LENGTH];
        self.hann_count = 0;
        self.hann_next = 0;

        self.measurement_hp_state = BiquadState::default();
        self.measurement_lp_state = BiquadState::default();
        self.timing_hp_state = BiquadState::default();
        self.timing_lp_state = BiquadState::default();

        self.rms_real_squares = [0.0; RMS_LENGTH];
        self.rms_real_count = 0;
        self.rms_real_next = 0;
        self.rms_real_last = 0.0;

        self.rms_imag_squares = [0.0; RMS_LENGTH];
        self.rms_imag_count = 0;
        self.rms_imag_next = 0;
        self.rms_imag_last = 0.0;

        self.samples_seen = 0;
        self.real_value = 0.0;
        self.imag_value = 0.0;
        self.dominant_cycle_value = 0.0;
        self.bandpass_value = 0.0;
        self.phase_value = 0.0;
        self.synth_value = 0.0;
        self.current_value = f64::NAN;
        self.snapshot_state = initial_snapshot_state();
    }

    pub fn parameters(&self) -> ResolvedSyntheticOscillatorParams {
        self.parameters
    }

    pub fn lower_bound(&self) -> f64 {
        self.parameters.lower_bound
    }

    pub fn upper_bound(&self) -> f64 {
        self.parameters.upper_bound
    }

    pub fn length(&self) -> usize {
        self.parameters.length
    }

    pub fn midpoint(&self) -> f64 {
        self.midpoint_value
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

    pub fn state(&self) -> SyntheticOscillatorState {
        self.snapshot_state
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

        let old_real = self.real_value;
        let old_imag = self.imag_value;
        let old_bandpass = self.bandpass_value;
        let old_synth = self.synth_value;

        let hann_write_index = self.hann_next;
        let next_hann_count = if self.hann_count < HANN_LENGTH {
            self.hann_count + 1
        } else {
            HANN_LENGTH
        };
        let next_hann_next = (hann_write_index + 1) % HANN_LENGTH;
        let hann_primed = next_hann_count == HANN_LENGTH;

        let mut hann_value = f64::NAN;
        if hann_primed {
            let mut hann_sum = 0.0;
            for lag in 0..HANN_LENGTH {
                let term = if lag == 0 {
                    sample
                } else {
                    self.hann_prices[(next_hann_next + HANN_LENGTH - 1 - lag) % HANN_LENGTH]
                };
                let product = self.hann_weights[lag] * term;
                if !product.is_finite() {
                    return Err("Hann weighted term must be finite".to_string());
                }
                hann_sum += product;
            }
            if !hann_sum.is_finite() {
                return Err("Hann sum must be finite".to_string());
            }
            hann_value = hann_sum / self.hann_coefficient;
            if !hann_value.is_finite() {
                return Err("Hann output must be finite".to_string());
            }
        }

        let mut highpass_value = f64::NAN;
        let mut lowpass_value = f64::NAN;
        let mut next_measurement_hp = self.measurement_hp_state;
        let mut next_measurement_lp = self.measurement_lp_state;
        let mut next_real = old_real;
        let mut rms_real_preview: Option<RmsPreview> = None;

        if hann_primed {
            let (hp_out, hp_state) = step_biquad(
                self.measurement_hp_coeffs,
                self.measurement_hp_state,
                hann_value,
            )?;
            highpass_value = hp_out;
            next_measurement_hp = hp_state;

            let (lp_out, lp_state) = step_biquad(
                self.measurement_lp_coeffs,
                self.measurement_lp_state,
                highpass_value,
            )?;
            lowpass_value = lp_out;
            next_measurement_lp = lp_state;

            let preview = preview_rms(
                &self.rms_real_squares,
                self.rms_real_count,
                self.rms_real_next,
                self.rms_real_last,
                lowpass_value,
            )?;
            if preview.primed && preview.rms_value != 0.0 {
                next_real = lowpass_value / preview.rms_value;
                if !next_real.is_finite() {
                    return Err("normalized real channel must be finite".to_string());
                }
            }
            rms_real_preview = Some(preview);
        }

        let roc = next_real - old_real;
        if !roc.is_finite() {
            return Err("real rate of change must be finite".to_string());
        }

        let rms_imag_preview = preview_rms(
            &self.rms_imag_squares,
            self.rms_imag_count,
            self.rms_imag_next,
            self.rms_imag_last,
            roc,
        )?;
        let mut next_imag = old_imag;
        if rms_imag_preview.primed && rms_imag_preview.rms_value != 0.0 {
            next_imag = roc / rms_imag_preview.rms_value;
            if !next_imag.is_finite() {
                return Err("normalized imaginary channel must be finite".to_string());
            }
        }

        let denominator = (next_real - old_real) * next_imag - (next_imag - old_imag) * next_real;
        if !denominator.is_finite() {
            return Err("cycle denominator must be finite".to_string());
        }

        let mut next_dominant_cycle = self.dominant_cycle_value;
        if denominator != 0.0 {
            let energy = next_real * next_real + next_imag * next_imag;
            if !energy.is_finite() {
                return Err("phasor energy must be finite".to_string());
            }
            next_dominant_cycle = TWO_PI * energy / denominator;
            if next_dominant_cycle.is_nan() {
                return Err("dominant cycle estimate must not be NaN".to_string());
            }
        }
        if next_dominant_cycle < self.parameters.lower_bound {
            next_dominant_cycle = self.parameters.lower_bound;
        }
        if next_dominant_cycle > self.parameters.upper_bound {
            next_dominant_cycle = self.parameters.upper_bound;
        }

        let (timing_hp_out, next_timing_hp) =
            step_biquad(self.timing_hp_coeffs, self.timing_hp_state, sample)?;
        let (bandpass_out, next_timing_lp) =
            step_biquad(self.timing_lp_coeffs, self.timing_lp_state, timing_hp_out)?;

        let mut next_phase = self.phase_value + 360.0 / next_dominant_cycle;
        if !next_phase.is_finite() {
            return Err("phase angle must be finite".to_string());
        }
        if bandpass_out > 0.0 && old_bandpass <= 0.0 {
            next_phase = 180.0 / next_dominant_cycle;
        }
        if bandpass_out < 0.0 && old_bandpass >= 0.0 {
            next_phase = 180.0 + 180.0 / next_dominant_cycle;
        }

        let mut synth_out = to_radians(next_phase).sin();
        if next_phase > 0.0 && next_phase < 90.0 && synth_out < old_synth {
            synth_out = old_synth;
        }
        if next_phase > 180.0 && next_phase < 270.0 && synth_out > old_synth {
            synth_out = old_synth;
        }

        // Commit all stages atomically after every arithmetic check succeeds.
        self.hann_prices[hann_write_index] = sample;
        self.hann_count = next_hann_count;
        self.hann_next = next_hann_next;

        self.measurement_hp_state = next_measurement_hp;
        self.measurement_lp_state = next_measurement_lp;
        if let Some(real_commit) = rms_real_preview {
            self.rms_real_squares[self.rms_real_next] = real_commit.write_square;
            self.rms_real_count = real_commit.next_count;
            self.rms_real_next = real_commit.next_index;
            self.rms_real_last = real_commit.next_last_rms;
        }

        self.rms_imag_squares[self.rms_imag_next] = rms_imag_preview.write_square;
        self.rms_imag_count = rms_imag_preview.next_count;
        self.rms_imag_next = rms_imag_preview.next_index;
        self.rms_imag_last = rms_imag_preview.next_last_rms;

        self.timing_hp_state = next_timing_hp;
        self.timing_lp_state = next_timing_lp;

        self.real_value = next_real;
        self.imag_value = next_imag;
        self.dominant_cycle_value = next_dominant_cycle;
        self.bandpass_value = bandpass_out;
        self.phase_value = next_phase;
        self.synth_value = synth_out;
        self.samples_seen += 1;

        self.snapshot_state = SyntheticOscillatorState {
            hann: hann_value,
            highpass: highpass_value,
            lowpass: lowpass_value,
            real: next_real,
            roc,
            imag: next_imag,
            denominator,
            dominant_cycle: next_dominant_cycle,
            bandpass: bandpass_out,
            phase_degrees: next_phase,
            synth: synth_out,
        };

        let published = if self.is_primed() { synth_out } else { f64::NAN };
        self.current_value = published;

        Ok(published)
    }

    pub fn update(&mut self, sample: f64) -> f64 {
        self.try_update(sample)
            .unwrap_or_else(|reason| panic!("SyntheticOscillator::update failed: {reason}"))
    }
}

impl Indicator for SyntheticOscillator {
    fn is_primed(&self) -> bool {
        self.rms_real_count == RMS_LENGTH && self.rms_imag_count == RMS_LENGTH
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
    use crate::indicators::john_ehlers::synthetic_oscillator::testdata::{
        self, testdata as inputs,
    };

    const FIXTURE_TOLERANCE: f64 = 5e-13;
    const EXACT_TOLERANCE: f64 = 1e-13;

    fn assert_close_or_nan(actual: f64, expected: f64, tolerance: f64, label: &str) {
        if expected.is_nan() {
            assert!(actual.is_nan(), "{label}: expected NaN, got {actual:.17e}");
            return;
        }
        assert!(
            !actual.is_nan() && (actual - expected).abs() <= tolerance,
            "{label}: expected {expected:.17e}, got {actual:.17e} (diff {:.3e})",
            (actual - expected).abs()
        );
    }

    fn same_float_or_nan(first: f64, second: f64) -> bool {
        (first.is_nan() && second.is_nan()) || first == second
    }

    fn same_state(first: &SyntheticOscillatorState, second: &SyntheticOscillatorState) -> bool {
        same_float_or_nan(first.hann, second.hann)
            && same_float_or_nan(first.highpass, second.highpass)
            && same_float_or_nan(first.lowpass, second.lowpass)
            && same_float_or_nan(first.real, second.real)
            && same_float_or_nan(first.roc, second.roc)
            && same_float_or_nan(first.imag, second.imag)
            && same_float_or_nan(first.denominator, second.denominator)
            && same_float_or_nan(first.dominant_cycle, second.dominant_cycle)
            && same_float_or_nan(first.bandpass, second.bandpass)
            && same_float_or_nan(first.phase_degrees, second.phase_degrees)
            && same_float_or_nan(first.synth, second.synth)
    }

    fn reference_cases() -> Vec<(&'static str, f64, f64, usize, Vec<f64>)> {
        vec![
            ("LB15_UB25_L4", 15.0, 25.0, 4, testdata::expected_lb15_ub25_l4()),
            ("LB15_UB25_L8", 15.0, 25.0, 8, testdata::expected_lb15_ub25_l8()),
            ("LB17_UB23_L8", 17.0, 23.0, 8, testdata::expected_lb17_ub23_l8()),
            ("LB1_UB2_L4", 1.0, 2.0, 4, testdata::expected_lb1_ub2_l4()),
            ("LB8_UB16_L4", 8.0, 16.0, 4, testdata::expected_lb8_ub16_l4()),
            ("LB10_UB20_L4", 10.0, 20.0, 4, testdata::expected_lb10_ub20_l4()),
            ("LB12_UB24_L4", 12.0, 24.0, 4, testdata::expected_lb12_ub24_l4()),
            ("LB20_UB20_L4", 20.0, 20.0, 4, testdata::expected_lb20_ub20_l4()),
            ("LB20_UB40_L4", 20.0, 40.0, 4, testdata::expected_lb20_ub40_l4()),
            ("LB30_UB60_L4", 30.0, 60.0, 4, testdata::expected_lb30_ub60_l4()),
            ("LB60_UB120_L4", 60.0, 120.0, 4, testdata::expected_lb60_ub120_l4()),
            ("LB100_UB200_L4", 100.0, 200.0, 4, testdata::expected_lb100_ub200_l4()),
            ("LB126_UB252_L4", 126.0, 252.0, 4, testdata::expected_lb126_ub252_l4()),
            ("LB15_5_UB25_5_L4", 15.5, 25.5, 4, testdata::expected_lb15_5_ub25_5_l4()),
            ("LB15_UB25_L1", 15.0, 25.0, 1, testdata::expected_lb15_ub25_l1()),
            ("LB15_UB25_L12", 15.0, 25.0, 12, testdata::expected_lb15_ub25_l12()),
        ]
    }

    #[test]
    fn test_reference_fixtures() {
        let close = inputs::test_input();
        assert_eq!(close.len(), 252);

        for (label, lower_bound, upper_bound, length, expected) in reference_cases() {
            assert_eq!(expected.len(), 252);
            let mut indicator = SyntheticOscillator::new(&SyntheticOscillatorParams {
                lower_bound,
                upper_bound,
                length,
                ..default_params()
            })
            .unwrap();
            assert_eq!(indicator.warmup_bars(), 110);
            assert!(!indicator.is_primed());
            assert!(indicator.value().is_nan());

            for (bar_index, &price) in close.iter().enumerate() {
                let actual = indicator.update(price);
                assert_eq!(indicator.samples_seen(), bar_index + 1);
                if bar_index < 110 {
                    assert!(!indicator.is_primed(), "{label} unprimed[{bar_index}]");
                    assert!(actual.is_nan(), "{label} startup NaN[{bar_index}]");
                } else {
                    assert!(indicator.is_primed(), "{label} primed[{bar_index}]");
                    assert!((-1.0..=1.0).contains(&actual), "{label} bounds[{bar_index}]");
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
        assert_eq!(mnemonic(&default_params()), "syosc(15, 25, 4)");
        assert_eq!(
            mnemonic(&SyntheticOscillatorParams {
                lower_bound: 15.5,
                upper_bound: 25.5,
                length: 8,
                ..default_params()
            }),
            "syosc(15.5, 25.5, 8)"
        );
        assert_eq!(
            mnemonic(&SyntheticOscillatorParams {
                bar_component: Some(BarComponent::Median),
                ..default_params()
            }),
            "syosc(15, 25, 4, hl/2)"
        );
        assert_eq!(
            mnemonic(&SyntheticOscillatorParams {
                quote_component: Some(QuoteComponent::Bid),
                ..default_params()
            }),
            "syosc(15, 25, 4, b)"
        );
        assert_eq!(
            mnemonic(&SyntheticOscillatorParams {
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "syosc(15, 25, 4, v)"
        );
        assert_eq!(
            mnemonic(&SyntheticOscillatorParams {
                bar_component: Some(BarComponent::Typical),
                quote_component: Some(QuoteComponent::Ask),
                ..default_params()
            }),
            "syosc(15, 25, 4, hlc/3, a)"
        );
        assert_eq!(
            mnemonic(&SyntheticOscillatorParams {
                bar_component: Some(BarComponent::Open),
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "syosc(15, 25, 4, o, v)"
        );
        assert_eq!(
            mnemonic(&SyntheticOscillatorParams {
                quote_component: Some(QuoteComponent::Ask),
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "syosc(15, 25, 4, a, v)"
        );
        assert_eq!(
            mnemonic(&SyntheticOscillatorParams {
                bar_component: Some(BarComponent::Average),
                quote_component: Some(QuoteComponent::Ask),
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "syosc(15, 25, 4, ohlc/4, a, v)"
        );

        let indicator = SyntheticOscillator::new_default().unwrap();
        assert_eq!(indicator.lower_bound(), 15.0);
        assert_eq!(indicator.upper_bound(), 25.0);
        assert_eq!(indicator.length(), 4);
        assert_close_or_nan(indicator.midpoint(), 375.0_f64.sqrt(), EXACT_TOLERANCE, "midpoint");

        let meta = indicator.metadata();
        assert_eq!(meta.identifier, Identifier::SyntheticOscillator);
        assert_eq!(meta.mnemonic, "syosc(15, 25, 4)");
        assert_eq!(meta.description, "Synthetic Oscillator syosc(15, 25, 4)");
        assert_eq!(meta.outputs.len(), 1);
        assert_eq!(meta.outputs[0].kind, SyntheticOscillatorOutput::Value as i32);
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);
        assert_eq!(meta.outputs[0].mnemonic, "syosc(15, 25, 4)");
        assert_eq!(meta.outputs[0].description, "Synthetic Oscillator syosc(15, 25, 4)");
        assert_eq!(SyntheticOscillatorOutput::Value.to_string(), "value");

        let descriptor = descriptor_of(Identifier::SyntheticOscillator).unwrap();
        assert_eq!(descriptor.family, "John Ehlers");
        assert_eq!(descriptor.adaptivity, Adaptivity::Adaptive);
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

        let mut via_bar = SyntheticOscillator::new(&SyntheticOscillatorParams {
            bar_component: Some(BarComponent::Open),
            ..default_params()
        })
        .unwrap();
        let mut via_scalar = SyntheticOscillator::new_default().unwrap();
        let mut via_quote = SyntheticOscillator::new_default().unwrap();
        let mut via_trade = SyntheticOscillator::new_default().unwrap();

        for bar_index in 0..150 {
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
    fn test_scale_nan_overflow_reset_and_validation() {
        let close = inputs::test_input();

        let mut base_ind = SyntheticOscillator::new_default().unwrap();
        let mut scaled_ind = SyntheticOscillator::new_default().unwrap();
        for (bar_index, &price) in close.iter().enumerate() {
            let base_out = base_ind.update(price);
            let scaled_out = scaled_ind.update(8.0 * price);
            assert_close_or_nan(scaled_out, base_out, 1e-11, &format!("scale[{bar_index}]"));
        }

        let mut subject = SyntheticOscillator::new_default().unwrap();
        let mut clean = SyntheticOscillator::new_default().unwrap();
        for bar_index in 0..140 {
            if matches!(bar_index, 0 | 5 | 11 | 50 | 109 | 115) {
                let before_state = subject.state();
                let before_seen = subject.samples_seen();
                let nan_out = subject.update(f64::NAN);
                assert!(nan_out.is_nan());
                assert!(same_state(&subject.state(), &before_state));
                assert_eq!(subject.samples_seen(), before_seen);
            }
            assert_close_or_nan(
                subject.update(close[bar_index]),
                clean.update(close[bar_index]),
                EXACT_TOLERANCE,
                &format!("nan skip[{bar_index}]"),
            );
        }

        let snapshot = subject.state();
        let snapshot_seen = subject.samples_seen();
        assert!(subject.try_update(f64::INFINITY).is_err());
        assert!(same_state(&subject.state(), &snapshot));
        assert_eq!(subject.samples_seen(), snapshot_seen);
        assert!(subject.try_update(f64::NEG_INFINITY).is_err());
        assert!(same_state(&subject.state(), &snapshot));
        assert_eq!(subject.samples_seen(), snapshot_seen);

        let mut overflow_ind = SyntheticOscillator::new_default().unwrap();
        overflow_ind.update(1e308);
        overflow_ind.update(-1e308);
        overflow_ind.update(1e308);
        let before_overflow = overflow_ind.state();
        assert!(overflow_ind.try_update(-1e308).is_err());
        assert!(same_state(&overflow_ind.state(), &before_overflow));

        subject.reset();
        let mut fresh = SyntheticOscillator::new_default().unwrap();
        assert!(same_state(&subject.state(), &fresh.state()));
        assert!(!subject.is_primed());
        assert!(subject.value().is_nan());
        for (bar_index, &price) in close.iter().take(130).enumerate() {
            assert_close_or_nan(
                subject.update(price),
                fresh.update(price),
                EXACT_TOLERANCE,
                &format!("reset[{bar_index}]"),
            );
        }

        for bad in [
            SyntheticOscillatorParams {
                lower_bound: 0.0,
                ..default_params()
            },
            SyntheticOscillatorParams {
                upper_bound: 0.0,
                ..default_params()
            },
            SyntheticOscillatorParams {
                lower_bound: 25.0,
                upper_bound: 15.0,
                ..default_params()
            },
            SyntheticOscillatorParams {
                lower_bound: f64::NAN,
                ..default_params()
            },
            SyntheticOscillatorParams {
                upper_bound: f64::INFINITY,
                ..default_params()
            },
            SyntheticOscillatorParams {
                lower_bound: 1e308,
                upper_bound: 1e308,
                ..default_params()
            },
            SyntheticOscillatorParams {
                length: 0,
                ..default_params()
            },
        ] {
            assert!(SyntheticOscillator::new(&bad).is_err());
        }
    }
}
