use std::f64::consts::{PI, SQRT_2};

const TWO_PI: f64 = 2.0 * PI;

/// Shared zero-seeded two-pole roofing stage.
#[derive(Debug, Clone)]
pub(super) struct RoofFilter {
    hp0: f64,
    hp1: f64,
    hp2: f64,
    ss1: f64,
    ss2: f64,
    ss3: f64,
    x1: f64,
    x2: f64,
    h1: f64,
    h2: f64,
    f1: f64,
    f2: f64,
}

impl RoofFilter {
    pub(super) fn new(highpass_period: f64, smoothing_period: f64) -> Result<Self, String> {
        if !highpass_period.is_finite() || highpass_period < 5.0 {
            return Err("highpass_period must be a finite real number >= 5.0".to_string());
        }
        if !smoothing_period.is_finite() || smoothing_period < 2.0 {
            return Err("smoothing_period must be a finite real number >= 2.0".to_string());
        }

        let angle = TWO_PI / (SQRT_2 * highpass_period);
        let cosine = angle.cos();
        let alpha = (cosine + angle.sin() - 1.0) / cosine;
        Self::new_with_alpha(alpha, smoothing_period, false)
    }

    pub(super) fn new_swami(highpass_period: f64, smoothing_period: f64) -> Result<Self, String> {
        Self::new_swami_with_angle(highpass_period, smoothing_period, 1.0)
    }

    pub(super) fn new_swami_convolution(
        highpass_period: f64,
        smoothing_period: f64,
    ) -> Result<Self, String> {
        Self::new_swami_with_angle(highpass_period, smoothing_period, 2.0)
    }

    fn new_swami_with_angle(
        highpass_period: f64,
        smoothing_period: f64,
        highpass_angle_multiplier: f64,
    ) -> Result<Self, String> {
        if !highpass_period.is_finite()
            || !smoothing_period.is_finite()
            || smoothing_period < 2.0
            || highpass_period <= smoothing_period
        {
            return Err("require finite highpass_period > smoothing_period >= 2".into());
        }
        let angle = highpass_angle_multiplier * SQRT_2 * PI / highpass_period;
        if !(angle > 0.0 && angle < PI) {
            return Err("high-pass angle must be strictly between zero and pi".into());
        }
        let tangent = (angle / 2.0).tan();
        Self::new_with_alpha(2.0 * tangent / (1.0 + tangent), smoothing_period, true)
    }

    fn new_with_alpha(alpha: f64, smoothing_period: f64, swami: bool) -> Result<Self, String> {
        let pole = 1.0 - alpha;
        let attenuation = (-SQRT_2 * PI / smoothing_period).exp();
        let hp0 = (1.0 - alpha / 2.0) * (1.0 - alpha / 2.0);
        let hp1 = 2.0 * pole;
        let hp2 = pole * pole;
        let ss2 = 2.0 * attenuation * (SQRT_2 * PI / smoothing_period).cos();
        let ss3 = -attenuation * attenuation;
        let ss1 = 1.0 - ss2 - ss3;

        let stable_pole = if swami {
            pole.abs() < 1.0
        } else {
            pole > 0.0 && pole < 1.0
        };
        if !(stable_pole && attenuation > 0.0 && attenuation < 1.0 && ss1 > 0.0)
            || !hp0.is_finite()
            || !hp1.is_finite()
            || !hp2.is_finite()
            || !ss1.is_finite()
            || !ss2.is_finite()
            || !ss3.is_finite()
        {
            return Err("periods must produce finite resolvable stable coefficients".to_string());
        }

        Ok(Self {
            hp0,
            hp1,
            hp2,
            ss1,
            ss2,
            ss3,
            x1: 0.0,
            x2: 0.0,
            h1: 0.0,
            h2: 0.0,
            f1: 0.0,
            f2: 0.0,
        })
    }

    pub(super) fn reset(&mut self) {
        self.x1 = 0.0;
        self.x2 = 0.0;
        self.h1 = 0.0;
        self.h2 = 0.0;
        self.f1 = 0.0;
        self.f2 = 0.0;
    }

    pub(super) fn candidate(&self, price: f64) -> Result<(f64, f64), String> {
        let high =
            self.hp0 * (price - 2.0 * self.x1 + self.x2) + self.hp1 * self.h1 - self.hp2 * self.h2;
        let filtered = self.smooth(high, self.h1, self.f1, self.f2);
        if !high.is_finite() || !filtered.is_finite() {
            return Err("roofing arithmetic overflowed".to_string());
        }
        Ok((high, filtered))
    }

    /// Applies the same coefficients used by the roofing stage.
    pub(super) fn smooth(
        &self,
        value: f64,
        previous_value: f64,
        output1: f64,
        output2: f64,
    ) -> f64 {
        self.ss1 * (value + previous_value) / 2.0 + self.ss2 * output1 + self.ss3 * output2
    }

    pub(super) fn high_pass(&self) -> f64 {
        self.h1
    }

    pub(super) fn filtered(&self) -> f64 {
        self.f1
    }

    pub(super) fn commit(&mut self, price: f64, high: f64, filtered: f64) {
        self.x2 = self.x1;
        self.x1 = price;
        self.h2 = self.h1;
        self.h1 = high;
        self.f2 = self.f1;
        self.f1 = filtered;
    }
}
