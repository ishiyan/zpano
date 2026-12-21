//! Roofed autocorrelation cycle estimator from Ehlers’ Chapter 11.

use std::f64::consts::{PI, SQRT_2};

const DFT_LAG_START: usize = 3;

fn zero_buffer(length: usize) -> Result<Vec<f64>, String> {
    let mut values = Vec::new();
    values
        .try_reserve_exact(length)
        .map_err(|error| error.to_string())?;
    values.resize(length, 0.0);
    Ok(values)
}

pub(super) struct Candidate {
    high: f64,
    maximum: f64,
    pub(super) dominant_cycle: f64,
}

/// An independent snapshot of committed roofing and cycle diagnostics.
#[derive(Debug, Clone, PartialEq)]
pub struct CycleState {
    pub high_pass: f64,
    pub filtered: f64,
    pub correlations: Vec<f64>,
    pub smoothed_power: Vec<f64>,
    pub normalized_power: Vec<f64>,
    pub normalization_maximum: f64,
    pub dominant_cycle: f64,
    pub has_cycle: bool,
}

pub(super) struct RoofedAutocorrelation {
    min_period: usize,
    max_period: usize,
    averaging_length: usize,
    periodogram_decay: f64,
    pub(super) required: usize,
    highpass0: f64,
    highpass1: f64,
    highpass2: f64,
    smoother1: f64,
    smoother2: f64,
    smoother3: f64,
    lag_span: usize,
    cosines: Vec<f64>,
    sines: Vec<f64>,
    history: Vec<f64>,
    next_history: Vec<f64>,
    correlations: Vec<f64>,
    next_correlations: Vec<f64>,
    power: Vec<f64>,
    next_power: Vec<f64>,
    price1: f64,
    price2: f64,
    high1: f64,
    high2: f64,
    maximum: f64,
    dominant_cycle: f64,
}

impl RoofedAutocorrelation {
    pub(super) fn new(
        minimum: usize,
        maximum: usize,
        averaging: usize,
        highpass_period: f64,
        smoothing_period: f64,
        periodogram_decay: f64,
        name: &str,
    ) -> Result<Self, String> {
        if minimum < 6 || maximum < minimum {
            return Err("require maxPeriod >= minPeriod >= 6".into());
        }
        if averaging == 1 {
            return Err("averagingLength must be zero or >= 2".into());
        }
        if !highpass_period.is_finite() || highpass_period < 5.0 {
            return Err("highpassPeriod must be finite and >= 5".into());
        }
        if !smoothing_period.is_finite() || smoothing_period < 2.0 {
            return Err("smoothingPeriod must be finite and >= 2".into());
        }
        let window = if averaging == 0 { maximum } else { averaging };
        let max_float_elements = isize::MAX as usize / size_of::<f64>();
        if maximum > max_float_elements - 2 || window > max_float_elements - maximum {
            return Err(format!("{name} history size is too large"));
        }
        let required = maximum + window;
        let bin_count = maximum - minimum + 1;
        let lag_span = maximum - DFT_LAG_START + 1;
        if bin_count > max_float_elements / lag_span {
            return Err(format!("{name} periodogram size is too large"));
        }

        let highpass_angle = (2.0 * PI) / (SQRT_2 * highpass_period);
        let cosine = highpass_angle.cos();
        let alpha = (cosine + highpass_angle.sin() - 1.0) / cosine;
        let pole = 1.0 - alpha;
        let smoothing_angle = (SQRT_2 * PI) / smoothing_period;
        let decay = (-smoothing_angle).exp();
        let smoother2 = 2.0 * decay * smoothing_angle.cos();
        let smoother3 = -decay * decay;
        let smoother1 = 1.0 - smoother2 - smoother3;
        if !(pole > 0.0 && pole < 1.0 && decay > 0.0 && decay < 1.0 && smoother1 > 0.0) {
            return Err("filter periods must yield stable coefficients".into());
        }

        let coefficient_count = bin_count * lag_span;
        let mut cosines = Vec::new();
        let mut sines = Vec::new();
        cosines
            .try_reserve_exact(coefficient_count)
            .map_err(|error| error.to_string())?;
        sines
            .try_reserve_exact(coefficient_count)
            .map_err(|error| error.to_string())?;
        for period in minimum..=maximum {
            for lag in DFT_LAG_START..=maximum {
                let angle = (2.0 * PI) * lag as f64 / period as f64;
                cosines.push(angle.cos());
                sines.push(angle.sin());
            }
        }

        Ok(Self {
            min_period: minimum,
            max_period: maximum,
            averaging_length: averaging,
            periodogram_decay,
            required,
            highpass0: (1.0 - alpha / 2.0) * (1.0 - alpha / 2.0),
            highpass1: 2.0 * pole,
            highpass2: pole * pole,
            smoother1,
            smoother2,
            smoother3,
            lag_span,
            cosines,
            sines,
            history: zero_buffer(required)?,
            next_history: zero_buffer(required)?,
            correlations: zero_buffer(maximum + 1)?,
            next_correlations: zero_buffer(maximum + 1)?,
            power: zero_buffer(bin_count)?,
            next_power: zero_buffer(bin_count)?,
            price1: 0.0,
            price2: 0.0,
            high1: 0.0,
            high2: 0.0,
            maximum: 0.0,
            dominant_cycle: minimum as f64,
        })
    }

    pub(super) fn reset(&mut self) {
        self.history.fill(0.0);
        self.correlations.fill(0.0);
        self.power.fill(0.0);
        self.price1 = 0.0;
        self.price2 = 0.0;
        self.high1 = 0.0;
        self.high2 = 0.0;
        self.maximum = 0.0;
        self.dominant_cycle = self.min_period as f64;
    }

    pub(super) fn state(&self) -> CycleState {
        let normalized_power = if self.maximum > 0.0 {
            self.power.iter().map(|power| power / self.maximum).collect()
        } else {
            vec![0.0; self.power.len()]
        };
        CycleState {
            high_pass: self.high1,
            filtered: self.history[0],
            correlations: self.correlations.clone(),
            smoothed_power: self.power.clone(),
            normalized_power,
            normalization_maximum: self.maximum,
            dominant_cycle: self.dominant_cycle,
            has_cycle: self.maximum > 0.0,
        }
    }

    pub(super) fn smooth(
        &self,
        value: f64,
        previous_value: f64,
        output1: f64,
        output2: f64,
    ) -> f64 {
        self.smoother1 * (value + previous_value) / 2.0
            + self.smoother2 * output1
            + self.smoother3 * output2
    }

    pub(super) fn prepare(&mut self, sample: f64) -> Result<Candidate, String> {
        let high = self.highpass0 * (sample - 2.0 * self.price1 + self.price2)
            + self.highpass1 * self.high1
            - self.highpass2 * self.high2;
        let filtered = self.smooth(high, self.high1, self.history[0], self.history[1]);
        if !high.is_finite() || !filtered.is_finite() {
            return Err("roofing arithmetic overflowed".into());
        }
        self.next_history[0] = filtered;
        self.next_history[1..].copy_from_slice(&self.history[..self.history.len() - 1]);

        let (maximum, dominant_cycle) = self.estimate_cycle()?;
        Ok(Candidate {
            high,
            maximum,
            dominant_cycle,
        })
    }

    /// The newest-first scratch history staged by prepare.
    pub(super) fn candidate_history(&self) -> &[f64] {
        &self.next_history
    }

    pub(super) fn commit(
        &mut self,
        sample: f64,
        Candidate {
            high,
            maximum,
            dominant_cycle,
        }: Candidate,
    ) {
        std::mem::swap(&mut self.history, &mut self.next_history);
        std::mem::swap(&mut self.correlations, &mut self.next_correlations);
        std::mem::swap(&mut self.power, &mut self.next_power);
        self.price2 = self.price1;
        self.price1 = sample;
        self.high2 = self.high1;
        self.high1 = high;
        self.maximum = maximum;
        self.dominant_cycle = dominant_cycle;
    }

    fn estimate_cycle(&mut self) -> Result<(f64, f64), String> {
        for (lag, correlation) in self.next_correlations.iter_mut().enumerate() {
            let length = if self.averaging_length == 0 {
                lag
            } else {
                self.averaging_length
            };
            let (mut sx, mut sy, mut sxx, mut sxy, mut syy) = (0.0, 0.0, 0.0, 0.0, 0.0);
            for j in 0..length {
                let (x, y) = (self.next_history[j], self.next_history[lag + j]);
                sx += x;
                sy += y;
                sxx += x * x;
                sxy += x * y;
                syy += y * y;
            }
            let window = length as f64;
            let denominator = (window * sxx - sx * sx) * (window * syy - sy * sy);
            if ![sx, sy, sxx, sxy, syy, denominator]
                .into_iter()
                .all(f64::is_finite)
            {
                return Err("Pearson arithmetic overflowed".into());
            }
            *correlation = if denominator > 0.0 {
                (window * sxy - sx * sy) / denominator.sqrt()
            } else {
                self.correlations[lag]
            };
            if !correlation.is_finite() {
                return Err("Pearson correlation overflowed".into());
            }
        }

        let mut maximum = self.periodogram_decay * self.maximum;
        for (i, power) in self.next_power.iter_mut().enumerate() {
            let (mut cosine_part, mut sine_part) = (0.0, 0.0);
            for j in 0..self.lag_span {
                let correlation = self.next_correlations[DFT_LAG_START + j];
                cosine_part += correlation * self.cosines[i * self.lag_span + j];
                sine_part += correlation * self.sines[i * self.lag_span + j];
            }
            let squared_sum = cosine_part * cosine_part + sine_part * sine_part;
            // The Chapter 11 listing squares the Fourier power before smoothing it.
            *power = 0.2 * squared_sum * squared_sum + 0.8 * self.power[i];
            if !power.is_finite() {
                return Err("periodogram arithmetic overflowed".into());
            }
            maximum = maximum.max(*power);
        }

        let (mut weight, mut weighted_period) = (0.0, 0.0);
        if maximum != 0.0 {
            for (i, power) in self.next_power.iter().enumerate() {
                let normalized = power / maximum;
                if normalized >= 0.5 {
                    weighted_period += (self.min_period + i) as f64 * normalized;
                    weight += normalized;
                }
            }
        }
        let dominant_cycle = if weight != 0.0 {
            weighted_period / weight
        } else {
            self.dominant_cycle
        };
        if !dominant_cycle.is_finite() {
            return Err("dominant period arithmetic overflowed".into());
        }
        Ok((
            maximum,
            dominant_cycle.clamp(self.min_period as f64, self.max_period as f64),
        ))
    }
}
