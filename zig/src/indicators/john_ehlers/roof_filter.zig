const std = @import("std");
const math = std.math;

const two_pi: f64 = 2.0 * math.pi;
const sqrt_two: f64 = math.sqrt2;

pub const Error = error{ InvalidHighpassPeriod, InvalidSmoothingPeriod, UnstableFilterCoefficients, NumericOverflow };

/// Shared zero-seeded two-pole roofing stage.
pub const RoofFilter = struct {
    hp0: f64,
    hp1: f64,
    hp2: f64,
    ss1: f64,
    ss2: f64,
    ss3: f64,
    x1: f64 = 0.0,
    x2: f64 = 0.0,
    h1: f64 = 0.0,
    h2: f64 = 0.0,
    f1: f64 = 0.0,
    f2: f64 = 0.0,

    pub fn init(highpass_period: f64, smoothing_period: f64) Error!RoofFilter {
        if (!math.isFinite(highpass_period) or highpass_period < 5.0) {
            return error.InvalidHighpassPeriod;
        }
        if (!math.isFinite(smoothing_period) or smoothing_period < 2.0) {
            return error.InvalidSmoothingPeriod;
        }

        const angle = two_pi / (sqrt_two * highpass_period);
        const cosine = @cos(angle);
        const alpha = (cosine + @sin(angle) - 1.0) / cosine;
        return initWithAlpha(alpha, smoothing_period, false);
    }

    pub fn initSwami(highpass_period: f64, smoothing_period: f64) Error!RoofFilter {
        return initSwamiWithAngle(highpass_period, smoothing_period, 1.0);
    }

    pub fn initSwamiConvolution(highpass_period: f64, smoothing_period: f64) Error!RoofFilter {
        return initSwamiWithAngle(highpass_period, smoothing_period, 2.0);
    }

    fn initSwamiWithAngle(highpass_period: f64, smoothing_period: f64, highpass_angle_multiplier: f64) Error!RoofFilter {
        @setFloatMode(.strict);
        if (!math.isFinite(smoothing_period) or smoothing_period < 2) {
            return error.InvalidSmoothingPeriod;
        }
        if (!math.isFinite(highpass_period) or highpass_period <= smoothing_period) {
            return error.InvalidHighpassPeriod;
        }
        const angle = highpass_angle_multiplier * sqrt_two * math.pi / highpass_period;
        if (!(angle > 0 and angle < math.pi)) return error.UnstableFilterCoefficients;
        const tangent = @tan(angle / 2);
        return initWithAlpha(2 * tangent / (1 + tangent), smoothing_period, true);
    }

    fn initWithAlpha(alpha: f64, smoothing_period: f64, swami: bool) Error!RoofFilter {
        const pole = 1.0 - alpha;
        const attenuation = @exp(-sqrt_two * math.pi / smoothing_period);
        const hp0 = (1.0 - alpha / 2.0) * (1.0 - alpha / 2.0);
        const hp1 = 2.0 * pole;
        const hp2 = pole * pole;
        const ss2 = 2.0 * attenuation * @cos(sqrt_two * math.pi / smoothing_period);
        const ss3 = -attenuation * attenuation;
        const ss1 = 1.0 - ss2 - ss3;

        const stable_pole = if (swami) @abs(pole) < 1.0 else pole > 0.0 and pole < 1.0;
        if (!(stable_pole and attenuation > 0.0 and attenuation < 1.0 and ss1 > 0.0) or
            !math.isFinite(hp0) or
            !math.isFinite(hp1) or
            !math.isFinite(hp2) or
            !math.isFinite(ss1) or
            !math.isFinite(ss2) or
            !math.isFinite(ss3))
        {
            return error.UnstableFilterCoefficients;
        }

        return .{
            .hp0 = hp0,
            .hp1 = hp1,
            .hp2 = hp2,
            .ss1 = ss1,
            .ss2 = ss2,
            .ss3 = ss3,
        };
    }

    pub fn reset(self: *RoofFilter) void {
        self.x1 = 0.0;
        self.x2 = 0.0;
        self.h1 = 0.0;
        self.h2 = 0.0;
        self.f1 = 0.0;
        self.f2 = 0.0;
    }

    pub fn candidate(self: *const RoofFilter, price: f64) Error!struct { high: f64, filtered: f64 } {
        const high = self.hp0 * (price - 2.0 * self.x1 + self.x2) + self.hp1 * self.h1 - self.hp2 * self.h2;
        const filtered = self.smooth(high, self.h1, self.f1, self.f2);
        if (!math.isFinite(high) or !math.isFinite(filtered)) {
            return error.NumericOverflow;
        }
        return .{ .high = high, .filtered = filtered };
    }

    /// Applies the same coefficients used by the roofing stage.
    pub fn smooth(self: *const RoofFilter, value: f64, previous_value: f64, output1: f64, output2: f64) f64 {
        return self.ss1 * (value + previous_value) / 2.0 + self.ss2 * output1 + self.ss3 * output2;
    }

    pub fn commit(self: *RoofFilter, price: f64, high: f64, filtered: f64) void {
        self.x2 = self.x1;
        self.x1 = price;
        self.h2 = self.h1;
        self.h1 = high;
        self.f2 = self.f1;
        self.f1 = filtered;
    }
};
