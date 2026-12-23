//! Roofed autocorrelation cycle estimator from Ehlers’ Chapter 11.

const std = @import("std");
const math = std.math;

const dft_lag_start = 3;

const Error = error{ InvalidParameters, UnstableCoefficients, ArithmeticOverflow, OutOfMemory };

const FourierWeights = struct { sine: f64, cosine: f64 };

// Reference libm rounding differences from wide evaluation on the
// period 6–60 and lag 3–60 grid, keyed by the binary64 angle bits.
fn fourierSinCos(angle: f64) FourierWeights {
    return switch (@as(u64, @bitCast(angle))) {
        0x3fef8a042d82bb19 => .{ .sine = 0x1.aacdee8cc8dbcp-1, .cosine = 0x1.1acf94eca4811p-1 },
        0x3ff921fb54442d19 => .{ .sine = 1.0, .cosine = -0x1.72cece675d1fcp-53 },
        0x400833afa67a8a3e => .{ .sine = 0x1.db843e5771748p-4, .cosine = -0x1.fc89bcef44cf4p-1 },
        0x400af8c2cad287ce => .{ .sine = -0x1.d2a4dc48247e2p-3, .cosine = -0x1.f28834e3a3cc7p-1 },
        0x400d19dfa4f0a000 => .{ .sine = -0x1.e75ec0ded7be6p-2, .cosine = -0x1.c24a622e3e9fbp-1 },
        0x4014bc08f251d867 => .{ .sine = -0x1.c83201d3d2c6ep-1, .cosine = 0x1.d0e2e2b44ddfep-2 },
        0x40188121d88f4591 => .{ .sine = -0x1.4060b67a8537ep-3, .cosine = 0x1.f9b24942fe45bp-1 },
        0x401b75b886bc443b => .{ .sine = 0x1.19593da35850cp-1, .cosine = 0x1.abc50ef4734abp-1 },
        0x401fb0696a3fb34b => .{ .sine = 0x1.fece70dfd3efcp-1, .cosine = -0x1.17855b599f3b1p-4 },
        0x4027330f617a023e => .{ .sine = -0x1.a55e242a4c3d0p-1, .cosine = 0x1.22d961ea7111cp-1 },
        else => coefficientSinCos(angle),
    };
}

// Round once after evaluating in wide precision. A one-ulp error at
// construction can change the integer lookback selected by the centroid.
fn coefficientSinCos(angle: f64) FourierWeights {
    @setFloatMode(.strict);
    const two_pi: f128 = 2.0 * math.pi;
    const turns: f128 = @round(@as(f128, angle) / two_pi);
    const x = @as(f128, angle) - turns * two_pi;
    const negative_square = -x * x;
    var sine_term = x;
    var sine = x;
    var cosine_term: f128 = 1.0;
    var cosine: f128 = 1.0;
    for (1..49) |i| {
        const order = 2 * i;
        sine_term = sine_term * negative_square / @as(f128, @floatFromInt(order * (order + 1)));
        cosine_term = cosine_term * negative_square / @as(f128, @floatFromInt(order * (order - 1)));
        sine += sine_term;
        cosine += cosine_term;
    }
    return .{ .sine = @floatCast(sine), .cosine = @floatCast(cosine) };
}

// The exponent is between -sqrt(2)*pi/2 and zero.
fn coefficientExp(exponent: f64) f64 {
    @setFloatMode(.strict);
    var term: f128 = 1.0;
    var sum: f128 = 1.0;
    for (1..49) |i| {
        term = term * @as(f128, exponent) / @as(f128, @floatFromInt(i));
        sum += term;
    }
    return @floatCast(sum);
}

const Candidate = struct {
    history: []const f64,
    dominant_cycle: f64,
    high: f64,
    maximum: f64,
};

/// An independent snapshot of committed roofing and cycle diagnostics.
pub const CycleState = struct {
    allocator: std.mem.Allocator,
    high_pass: f64,
    filtered: f64,
    correlations: []f64,
    smoothed_power: []f64,
    normalized_power: []f64,
    normalization_maximum: f64,
    dominant_cycle: f64,
    has_cycle: bool,

    pub fn deinit(self: *CycleState) void {
        self.allocator.free(self.correlations);
        self.allocator.free(self.smoothed_power);
        self.allocator.free(self.normalized_power);
        self.* = undefined;
    }
};

pub const RoofedAutocorrelation = struct {
    allocator: std.mem.Allocator,
    min_period: usize,
    max_period: usize,
    averaging_length: usize,
    periodogram_decay: f64,
    required: usize,
    highpass0: f64,
    highpass1: f64,
    highpass2: f64,
    smoother1: f64,
    smoother2: f64,
    smoother3: f64,
    lag_span: usize,
    fourier_weights: []FourierWeights,
    history: []f64,
    next_history: []f64,
    correlations: []f64,
    next_correlations: []f64,
    power: []f64,
    next_power: []f64,
    price1: f64 = 0.0,
    price2: f64 = 0.0,
    high1: f64 = 0.0,
    high2: f64 = 0.0,
    maximum: f64 = 0.0,
    dominant_cycle: f64,

    pub fn init(
        allocator: std.mem.Allocator,
        minimum: usize,
        maximum: usize,
        averaging: usize,
        highpass_period: f64,
        smoothing_period: f64,
        periodogram_decay: f64,
    ) Error!RoofedAutocorrelation {
        @setFloatMode(.strict);
        if (minimum < 6 or maximum < minimum or averaging == 1) return error.InvalidParameters;
        if (!math.isFinite(highpass_period) or highpass_period < 5.0 or
            !math.isFinite(smoothing_period) or smoothing_period < 2.0) return error.InvalidParameters;

        const window = if (averaging == 0) maximum else averaging;
        const max_float_elements = math.maxInt(usize) / @sizeOf(f64);
        if (maximum > max_float_elements - 2 or window > max_float_elements - maximum) return error.InvalidParameters;
        const required = maximum + window;
        const bin_count = maximum - minimum + 1;
        const lag_span = maximum - dft_lag_start + 1;
        if (bin_count > math.maxInt(usize) / @sizeOf(FourierWeights) / lag_span) return error.InvalidParameters;

        const sqrt_two = @sqrt(@as(f64, 2.0));
        const pi: f64 = math.pi;
        const highpass_angle = (2.0 * pi) / (sqrt_two * highpass_period);
        const highpass_weights = coefficientSinCos(highpass_angle);
        const alpha = (highpass_weights.cosine + highpass_weights.sine - 1.0) / highpass_weights.cosine;
        const pole = 1.0 - alpha;
        const smoothing_angle = (sqrt_two * pi) / smoothing_period;
        const decay = coefficientExp(-smoothing_angle);
        const smoother2 = 2.0 * decay * coefficientSinCos(smoothing_angle).cosine;
        const smoother3 = -decay * decay;
        const smoother1 = 1.0 - smoother2 - smoother3;
        if (!(pole > 0.0 and pole < 1.0 and decay > 0.0 and decay < 1.0 and smoother1 > 0.0)) {
            return error.UnstableCoefficients;
        }

        const fourier_weights = try allocator.alloc(FourierWeights, bin_count * lag_span);
        errdefer allocator.free(fourier_weights);
        const history = try allocator.alloc(f64, required);
        errdefer allocator.free(history);
        const next_history = try allocator.alloc(f64, required);
        errdefer allocator.free(next_history);
        const correlations = try allocator.alloc(f64, maximum + 1);
        errdefer allocator.free(correlations);
        const next_correlations = try allocator.alloc(f64, maximum + 1);
        errdefer allocator.free(next_correlations);
        const power = try allocator.alloc(f64, bin_count);
        errdefer allocator.free(power);
        const next_power = try allocator.alloc(f64, bin_count);
        errdefer allocator.free(next_power);

        var self = RoofedAutocorrelation{
            .allocator = allocator,
            .min_period = minimum,
            .max_period = maximum,
            .averaging_length = averaging,
            .periodogram_decay = periodogram_decay,
            .required = required,
            .highpass0 = (1.0 - alpha / 2.0) * (1.0 - alpha / 2.0),
            .highpass1 = 2.0 * pole,
            .highpass2 = pole * pole,
            .smoother1 = smoother1,
            .smoother2 = smoother2,
            .smoother3 = smoother3,
            .lag_span = lag_span,
            .fourier_weights = fourier_weights,
            .history = history,
            .next_history = next_history,
            .correlations = correlations,
            .next_correlations = next_correlations,
            .power = power,
            .next_power = next_power,
            .dominant_cycle = @floatFromInt(minimum),
        };
        for (0..bin_count) |i| {
            const period: f64 = @floatFromInt(minimum + i);
            for (0..lag_span) |j| {
                const lag: f64 = @floatFromInt(dft_lag_start + j);
                fourier_weights[i * lag_span + j] = fourierSinCos((2.0 * pi) * lag / period);
            }
        }
        self.reset();
        return self;
    }

    pub fn deinit(self: *RoofedAutocorrelation) void {
        self.allocator.free(self.fourier_weights);
        self.allocator.free(self.history);
        self.allocator.free(self.next_history);
        self.allocator.free(self.correlations);
        self.allocator.free(self.next_correlations);
        self.allocator.free(self.power);
        self.allocator.free(self.next_power);
    }

    pub fn reset(self: *RoofedAutocorrelation) void {
        @memset(self.history, 0.0);
        @memset(self.correlations, 0.0);
        @memset(self.power, 0.0);
        self.price1 = 0.0;
        self.price2 = 0.0;
        self.high1 = 0.0;
        self.high2 = 0.0;
        self.maximum = 0.0;
        self.dominant_cycle = @floatFromInt(self.min_period);
    }

    /// Copies committed diagnostics using the caller's allocator.
    pub fn state(self: *const RoofedAutocorrelation, allocator: std.mem.Allocator) std.mem.Allocator.Error!CycleState {
        @setFloatMode(.strict);
        const correlations = try allocator.dupe(f64, self.correlations);
        errdefer allocator.free(correlations);
        const power = try allocator.dupe(f64, self.power);
        errdefer allocator.free(power);
        const normalized = try allocator.alloc(f64, self.power.len);
        for (self.power, normalized) |value, *target| {
            target.* = if (self.maximum > 0.0) value / self.maximum else 0.0;
        }
        return .{
            .allocator = allocator,
            .high_pass = self.high1,
            .filtered = self.history[0],
            .correlations = correlations,
            .smoothed_power = power,
            .normalized_power = normalized,
            .normalization_maximum = self.maximum,
            .dominant_cycle = self.dominant_cycle,
            .has_cycle = self.maximum > 0.0,
        };
    }

    pub fn smooth(self: *const RoofedAutocorrelation, value: f64, previous_value: f64, output1: f64, output2: f64) f64 {
        @setFloatMode(.strict);
        return self.smoother1 * (value + previous_value) / 2.0 + self.smoother2 * output1 + self.smoother3 * output2;
    }

    /// Exposes the staged cycle and its newest-first scratch history.
    pub fn prepare(self: *RoofedAutocorrelation, sample: f64) Error!Candidate {
        @setFloatMode(.strict);
        const high = self.highpass0 * (sample - 2.0 * self.price1 + self.price2) +
            self.highpass1 * self.high1 - self.highpass2 * self.high2;
        const filtered = self.smooth(high, self.high1, self.history[0], self.history[1]);
        if (!math.isFinite(high) or !math.isFinite(filtered)) return error.ArithmeticOverflow;
        const history = self.next_history;
        history[0] = filtered;
        @memcpy(history[1..], self.history[0 .. history.len - 1]);

        const maximum, const dominant_cycle = try self.estimateCycle(history);
        return .{ .history = history, .dominant_cycle = dominant_cycle, .high = high, .maximum = maximum };
    }

    /// Advances the histories after the downstream calculation succeeds.
    pub fn commit(self: *RoofedAutocorrelation, sample: f64, candidate: Candidate) void {
        std.mem.swap([]f64, &self.history, &self.next_history);
        std.mem.swap([]f64, &self.correlations, &self.next_correlations);
        std.mem.swap([]f64, &self.power, &self.next_power);
        self.price2 = self.price1;
        self.price1 = sample;
        self.high2 = self.high1;
        self.high1 = candidate.high;
        self.maximum = candidate.maximum;
        self.dominant_cycle = candidate.dominant_cycle;
    }

    fn estimateCycle(self: *RoofedAutocorrelation, history: []const f64) Error!struct { f64, f64 } {
        @setFloatMode(.strict);
        const correlations = self.next_correlations;
        for (correlations, 0..) |*correlation, lag| {
            const length = if (self.averaging_length == 0) lag else self.averaging_length;
            var sx: f64 = 0.0;
            var sy: f64 = 0.0;
            var sxx: f64 = 0.0;
            var sxy: f64 = 0.0;
            var syy: f64 = 0.0;
            for (0..length) |j| {
                const x = history[j];
                const y = history[lag + j];
                sx += x;
                sy += y;
                sxx += x * x;
                sxy += x * y;
                syy += y * y;
            }
            const window: f64 = @floatFromInt(length);
            const denominator = (window * sxx - sx * sx) * (window * syy - sy * sy);
            if (!math.isFinite(sx) or !math.isFinite(sy) or !math.isFinite(sxx) or
                !math.isFinite(sxy) or !math.isFinite(syy) or !math.isFinite(denominator)) return error.ArithmeticOverflow;
            correlation.* = if (denominator > 0.0)
                (window * sxy - sx * sy) / @sqrt(denominator)
            else
                self.correlations[lag];
            if (!math.isFinite(correlation.*)) return error.ArithmeticOverflow;
        }

        var maximum = self.periodogram_decay * self.maximum;
        for (self.power, self.next_power, 0..) |previous_power, *power, i| {
            var cosine_part: f64 = 0.0;
            var sine_part: f64 = 0.0;
            for (0..self.lag_span) |j| {
                const correlation = correlations[dft_lag_start + j];
                const weights = self.fourier_weights[i * self.lag_span + j];
                cosine_part += correlation * weights.cosine;
                sine_part += correlation * weights.sine;
            }
            const squared_sum = cosine_part * cosine_part + sine_part * sine_part;
            // The Chapter 11 listing squares the Fourier power before smoothing it.
            power.* = 0.2 * squared_sum * squared_sum + 0.8 * previous_power;
            if (!math.isFinite(power.*)) return error.ArithmeticOverflow;
            maximum = @max(maximum, power.*);
        }

        var weight: f64 = 0.0;
        var weighted_period: f64 = 0.0;
        if (maximum != 0.0) {
            for (self.next_power, 0..) |power, i| {
                const normalized = power / maximum;
                if (normalized >= 0.5) {
                    const period: f64 = @floatFromInt(self.min_period + i);
                    weighted_period += period * normalized;
                    weight += normalized;
                }
            }
        }
        const dominant_cycle = if (weight != 0.0) weighted_period / weight else self.dominant_cycle;
        if (!math.isFinite(dominant_cycle)) return error.ArithmeticOverflow;
        const minimum: f64 = @floatFromInt(self.min_period);
        const maximum_period: f64 = @floatFromInt(self.max_period);
        return .{ maximum, @min(maximum_period, @max(minimum, dominant_cycle)) };
    }
};
