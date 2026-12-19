const std = @import("std");
const math = std.math;

const entities = @import("entities");
const Bar = entities.Bar;
const Quote = entities.Quote;
const Scalar = entities.Scalar;
const Trade = entities.Trade;
const bar_component = entities.bar_component;
const quote_component = entities.quote_component;
const trade_component = entities.trade_component;
const buildMetadata = @import("../../core/build_metadata.zig").buildMetadata;
const componentTripleMnemonic = @import("../../core/component_triple_mnemonic.zig").componentTripleMnemonic;
const indicator_mod = @import("../../core/indicator.zig");
const Metadata = @import("../../core/metadata.zig").Metadata;
const output_metadata = @import("../../core/output_metadata.zig");
const OutputArray = indicator_mod.OutputArray;

const dft_lag_start = 3;
const unavailable: FisherOutput = .{
    .value = math.nan(f64),
    .dominant_cycle = math.nan(f64),
    .lookback_length = math.nan(f64),
};

pub const Error = error{ InvalidParameters, UnstableCoefficients, InvalidSample, ArithmeticOverflow, OutOfMemory, MnemonicTooLong };

/// The three output kinds in their stream order.
pub const FisherAdaptiveRelativeStrengthIndexOutput = enum(u8) {
    value = 1,
    dominant_cycle,
    lookback_length,
};

/// The three values published on a single update.
pub const FisherOutput = struct {
    value: f64,
    dominant_cycle: f64,
    lookback_length: f64,
};

/// Configuration for Ehlers' Fisher Adaptive Relative Strength Index (FARSI).
pub const FisherAdaptiveRelativeStrengthIndexParams = struct {
    /// Shortest trial cycle in bars, at least six.
    min_period: usize = 10,
    /// Longest trial cycle in bars, at least min_period.
    max_period: usize = 48,
    /// Pearson window length, at least two or zero to use the lag.
    averaging_length: usize = 3,
    /// High-pass cutoff in bars, at least five.
    highpass_period: f64 = 48.0,
    /// Roofing and RSI SuperSmoother cutoff in bars, at least two.
    smoothing_period: f64 = 10.0,
    /// Bar input component, defaulting to Close.
    bar_component: ?bar_component.BarComponent = null,
    /// Quote input component, defaulting to Mid.
    quote_component: ?quote_component.QuoteComponent = null,
    /// Trade input component, defaulting to Price.
    trade_component: ?trade_component.TradeComponent = null,
};

/// Returns the reference defaults.
pub fn defaultParams() FisherAdaptiveRelativeStrengthIndexParams {
    return .{};
}

/// Formats the configured FARSI mnemonic.
pub fn mnemonic(storage: []u8, params: FisherAdaptiveRelativeStrengthIndexParams) Error![]const u8 {
    var triple_storage: [64]u8 = undefined;
    const suffix = componentTripleMnemonic(
        &triple_storage,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    return std.fmt.bufPrint(storage, "farsi({d}, {d}, {d}, {d}, {d}{s})", .{
        params.min_period,      params.max_period,       params.averaging_length,
        params.highpass_period, params.smoothing_period, suffix,
    }) catch error.MnemonicTooLong;
}

const FourierWeights = struct { sine: f64, cosine: f64 };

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

/// Applies the Fisher transform to the roofed, half-cycle adaptive RSI.
/// See Ehlers' Cycle Analytics for Traders, listings 11-1 and 15-1.
pub const FisherAdaptiveRelativeStrengthIndex = struct {
    allocator: std.mem.Allocator,
    params: FisherAdaptiveRelativeStrengthIndexParams,
    required: usize,
    bar_func: bar_component.BarFunc,
    quote_func: quote_component.QuoteFunc,
    trade_func: trade_component.TradeFunc,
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
    ratio: f64 = 0.0,
    denominator: f64 = 0.0,
    base1: f64 = 0.0,
    base2: f64 = 0.0,
    count: usize = 0,
    last_output: FisherOutput = unavailable,
    mnemonic_storage: [output_metadata.max_mnemonic_len - 3]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [output_metadata.max_description_len]u8 = undefined,
    description_len: usize = 0,

    /// Creates FARSI and allocates the history and periodogram buffers.
    pub fn init(allocator: std.mem.Allocator, params: FisherAdaptiveRelativeStrengthIndexParams) Error!FisherAdaptiveRelativeStrengthIndex {
        @setFloatMode(.strict);
        const minimum = params.min_period;
        const maximum = params.max_period;
        const averaging = params.averaging_length;
        if (minimum < 6 or maximum < minimum or averaging == 1) return error.InvalidParameters;
        if (!math.isFinite(params.highpass_period) or params.highpass_period < 5.0 or
            !math.isFinite(params.smoothing_period) or params.smoothing_period < 2.0) return error.InvalidParameters;

        const window = if (averaging == 0) maximum else averaging;
        const max_float_elements = math.maxInt(usize) / @sizeOf(f64);
        if (maximum > max_float_elements - 2 or window > max_float_elements - maximum) return error.InvalidParameters;
        const required = @max(maximum + window, maximum / 2 + 2);
        const capacity = @max(required, maximum + 2);
        const bin_count = maximum - minimum + 1;
        const lag_span = maximum - dft_lag_start + 1;
        if (bin_count > math.maxInt(usize) / @sizeOf(FourierWeights) / lag_span) return error.InvalidParameters;

        const sqrt_two = @sqrt(@as(f64, 2.0));
        const pi: f64 = math.pi;
        const highpass_angle = (2.0 * pi) / (sqrt_two * params.highpass_period);
        const highpass_weights = coefficientSinCos(highpass_angle);
        const alpha = (highpass_weights.cosine + highpass_weights.sine - 1.0) / highpass_weights.cosine;
        const pole = 1.0 - alpha;
        const smoothing_angle = (sqrt_two * pi) / params.smoothing_period;
        const decay = coefficientExp(-smoothing_angle);
        const smoother2 = 2.0 * decay * coefficientSinCos(smoothing_angle).cosine;
        const smoother3 = -decay * decay;
        const smoother1 = 1.0 - smoother2 - smoother3;
        if (!(pole > 0.0 and pole < 1.0 and decay > 0.0 and decay < 1.0 and smoother1 > 0.0)) {
            return error.UnstableCoefficients;
        }

        const fourier_weights = try allocator.alloc(FourierWeights, bin_count * lag_span);
        errdefer allocator.free(fourier_weights);
        const history = try allocator.alloc(f64, capacity);
        errdefer allocator.free(history);
        const next_history = try allocator.alloc(f64, capacity);
        errdefer allocator.free(next_history);
        const correlations = try allocator.alloc(f64, maximum + 1);
        errdefer allocator.free(correlations);
        const next_correlations = try allocator.alloc(f64, maximum + 1);
        errdefer allocator.free(next_correlations);
        const power = try allocator.alloc(f64, bin_count);
        errdefer allocator.free(power);
        const next_power = try allocator.alloc(f64, bin_count);
        errdefer allocator.free(next_power);

        var self = FisherAdaptiveRelativeStrengthIndex{
            .allocator = allocator,
            .params = params,
            .required = required,
            .bar_func = bar_component.componentValue(params.bar_component orelse bar_component.default_bar_component),
            .quote_func = quote_component.componentValue(params.quote_component orelse quote_component.default_quote_component),
            .trade_func = trade_component.componentValue(params.trade_component orelse trade_component.default_trade_component),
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
        const text = try mnemonic(&self.mnemonic_storage, params);
        self.mnemonic_len = text.len;
        const description = std.fmt.bufPrint(&self.description_storage, "Fisher Adaptive Relative Strength Index (FARSI) {s}", .{text}) catch
            return error.MnemonicTooLong;
        self.description_len = description.len;
        for (0..bin_count) |i| {
            const period: f64 = @floatFromInt(minimum + i);
            for (0..lag_span) |j| {
                const lag: f64 = @floatFromInt(dft_lag_start + j);
                fourier_weights[i * lag_span + j] = coefficientSinCos((2.0 * pi) * lag / period);
            }
        }
        self.reset();
        return self;
    }

    /// Releases all owned buffers.
    pub fn deinit(self: *FisherAdaptiveRelativeStrengthIndex) void {
        self.allocator.free(self.fourier_weights);
        self.allocator.free(self.history);
        self.allocator.free(self.next_history);
        self.allocator.free(self.correlations);
        self.allocator.free(self.next_correlations);
        self.allocator.free(self.power);
        self.allocator.free(self.next_power);
    }

    pub fn parameters(self: *const FisherAdaptiveRelativeStrengthIndex) FisherAdaptiveRelativeStrengthIndexParams {
        return self.params;
    }

    pub fn warmupBars(self: *const FisherAdaptiveRelativeStrengthIndex) usize {
        return self.required - 1;
    }

    pub fn samplesSeen(self: *const FisherAdaptiveRelativeStrengthIndex) usize {
        return self.count;
    }

    pub fn isPrimed(self: *const FisherAdaptiveRelativeStrengthIndex) bool {
        return self.count >= self.required;
    }

    pub fn output(self: *const FisherAdaptiveRelativeStrengthIndex) FisherOutput {
        return self.last_output;
    }

    /// Restores zero prehistory while retaining the configuration.
    pub fn reset(self: *FisherAdaptiveRelativeStrengthIndex) void {
        @memset(self.history, 0.0);
        @memset(self.correlations, 0.0);
        @memset(self.power, 0.0);
        self.price1 = 0.0;
        self.price2 = 0.0;
        self.high1 = 0.0;
        self.high2 = 0.0;
        self.maximum = 0.0;
        self.dominant_cycle = @floatFromInt(self.params.min_period);
        self.ratio = 0.0;
        self.denominator = 0.0;
        self.base1 = 0.0;
        self.base2 = 0.0;
        self.count = 0;
        self.last_output = unavailable;
    }

    /// Processes one observation and reports invalid input or arithmetic.
    pub fn tryUpdate(self: *FisherAdaptiveRelativeStrengthIndex, sample: f64) Error!FisherOutput {
        @setFloatMode(.strict);
        if (math.isNan(sample)) return unavailable;
        if (!math.isFinite(sample)) return error.InvalidSample;

        const high = self.highpass0 * (sample - 2.0 * self.price1 + self.price2) +
            self.highpass1 * self.high1 - self.highpass2 * self.high2;
        const filtered = self.smoother1 * (high + self.high1) / 2.0 +
            self.smoother2 * self.history[0] + self.smoother3 * self.history[1];
        if (!math.isFinite(high) or !math.isFinite(filtered)) return error.ArithmeticOverflow;
        const history = self.next_history;
        history[0] = filtered;
        @memcpy(history[1..], self.history[0 .. history.len - 1]);

        const maximum, const dominant_cycle = try self.estimateCycle(history);
        const lookback_length = @as(usize, @intFromFloat(dominant_cycle / 2.0 - 1.0)) + 1;
        var up: f64 = 0.0;
        var down: f64 = 0.0;
        for (0..lookback_length) |j| {
            const newer = history[j];
            const older = history[j + 1];
            if (newer > older) {
                up += newer - older;
            } else if (newer < older) {
                down += older - newer;
            }
        }
        const denominator = up + down;
        const ratio = if (denominator != 0.0) up / denominator else self.ratio;
        const base = if (denominator != 0.0 and self.denominator != 0.0)
            self.smoother1 * (ratio + self.ratio) / 2.0 + self.smoother2 * self.base1 + self.smoother3 * self.base2
        else
            self.base1;
        const amplified = 1.5 * (2.0 * (base - 0.5));
        if (!math.isFinite(denominator) or !math.isFinite(ratio) or !math.isFinite(base) or !math.isFinite(amplified)) {
            return error.ArithmeticOverflow;
        }
        const clipped = @min(0.999, @max(-0.999, amplified));
        const value = 0.5 * @log((1.0 + clipped) / (1.0 - clipped));
        if (!math.isFinite(value)) return error.ArithmeticOverflow;

        // Scratch buffers become visible only after every stage succeeds.
        std.mem.swap([]f64, &self.history, &self.next_history);
        std.mem.swap([]f64, &self.correlations, &self.next_correlations);
        std.mem.swap([]f64, &self.power, &self.next_power);
        self.price2 = self.price1;
        self.price1 = sample;
        self.high2 = self.high1;
        self.high1 = high;
        self.maximum = maximum;
        self.dominant_cycle = dominant_cycle;
        self.denominator = denominator;
        self.ratio = ratio;
        self.base2 = self.base1;
        self.base1 = base;
        self.count += 1;
        if (self.isPrimed()) self.last_output = .{
            .value = value,
            .dominant_cycle = dominant_cycle,
            .lookback_length = @floatFromInt(lookback_length),
        };
        return self.last_output;
    }

    fn estimateCycle(self: *FisherAdaptiveRelativeStrengthIndex, history: []const f64) Error!struct { f64, f64 } {
        @setFloatMode(.strict);
        const correlations = self.next_correlations;
        for (correlations, 0..) |*correlation, lag| {
            const length = if (self.params.averaging_length == 0) lag else self.params.averaging_length;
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

        var maximum = 0.991 * self.maximum;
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
                    const period: f64 = @floatFromInt(self.params.min_period + i);
                    weighted_period += period * normalized;
                    weight += normalized;
                }
            }
        }
        const dominant_cycle = if (weight != 0.0) weighted_period / weight else self.dominant_cycle;
        if (!math.isFinite(dominant_cycle)) return error.ArithmeticOverflow;
        const minimum: f64 = @floatFromInt(self.params.min_period);
        const maximum_period: f64 = @floatFromInt(self.params.max_period);
        return .{ maximum, @min(maximum_period, @max(minimum, dominant_cycle)) };
    }

    /// Processes one observation, panicking on invalid input or arithmetic.
    pub fn update(self: *FisherAdaptiveRelativeStrengthIndex, sample: f64) FisherOutput {
        return self.tryUpdate(sample) catch |err| @panic(@errorName(err));
    }

    /// Describes the oscillator and its two adaptive lengths.
    pub fn getMetadata(self: *const FisherAdaptiveRelativeStrengthIndex, out: *Metadata) void {
        const text = self.mnemonic_storage[0..self.mnemonic_len];
        const description = self.description_storage[0..self.description_len];
        const suffix = text["farsi".len..];
        var cycle_storage: [output_metadata.max_mnemonic_len]u8 = undefined;
        var lookback_storage: [output_metadata.max_mnemonic_len]u8 = undefined;
        const cycle_text = std.fmt.bufPrint(&cycle_storage, "farsi-dc{s}", .{suffix}) catch unreachable;
        const lookback_text = std.fmt.bufPrint(&lookback_storage, "farsi-lb{s}", .{suffix}) catch unreachable;
        buildMetadata(out, .fisher_adaptive_relative_strength_index, text, description, &.{
            .{ .mnemonic = text, .description = description },
            .{ .mnemonic = cycle_text, .description = "Dominant cycle in bars" },
            .{ .mnemonic = lookback_text, .description = "RSI lookback length in bars" },
        });
    }

    fn updateEntity(self: *FisherAdaptiveRelativeStrengthIndex, time: i64, sample: f64) OutputArray {
        const result = self.update(sample);
        var values = OutputArray{};
        values.append(.{ .scalar = .{ .time = time, .value = result.value } });
        values.append(.{ .scalar = .{ .time = time, .value = result.dominant_cycle } });
        values.append(.{ .scalar = .{ .time = time, .value = result.lookback_length } });
        return values;
    }

    pub fn updateScalar(self: *FisherAdaptiveRelativeStrengthIndex, sample: *const Scalar) OutputArray {
        return self.updateEntity(sample.time, sample.value);
    }

    pub fn updateBar(self: *FisherAdaptiveRelativeStrengthIndex, sample: *const Bar) OutputArray {
        return self.updateEntity(sample.time, self.bar_func(sample.*));
    }

    pub fn updateQuote(self: *FisherAdaptiveRelativeStrengthIndex, sample: *const Quote) OutputArray {
        return self.updateEntity(sample.time, self.quote_func(sample.*));
    }

    pub fn updateTrade(self: *FisherAdaptiveRelativeStrengthIndex, sample: *const Trade) OutputArray {
        return self.updateEntity(sample.time, self.trade_func(sample.*));
    }

    pub fn indicator(self: *FisherAdaptiveRelativeStrengthIndex) indicator_mod.Indicator {
        return .{ .ptr = @ptrCast(self), .vtable = &vtable };
    }

    const vtable = indicator_mod.Indicator.GenVTable(FisherAdaptiveRelativeStrengthIndex);
};

const testing = std.testing;
const fixture = @import("testdata.zig");

fn expectOutput(expected: FisherOutput, actual: FisherOutput) !void {
    const expected_values = [_]f64{ expected.value, expected.dominant_cycle, expected.lookback_length };
    const actual_values = [_]f64{ actual.value, actual.dominant_cycle, actual.lookback_length };
    for (expected_values, actual_values, 0..) |target, value, i| {
        if (math.isNan(target)) {
            try testing.expect(math.isNan(value));
        } else if (i == 2) {
            try testing.expectEqual(target, value);
        } else {
            try testing.expectApproxEqAbs(target, value, 1e-13 * @max(1.0, @abs(target)));
        }
    }
}

test "FARSI streams all twelve reference cases including exact adaptive lookbacks" {
    const cases = [_]struct {
        params: FisherAdaptiveRelativeStrengthIndexParams,
        value: [252]f64,
        cycle: [252]f64,
        lookback: [252]f64,
    }{
        .{ .params = .{ .min_period = 10, .max_period = 48, .averaging_length = 3, .highpass_period = 48, .smoothing_period = 10 }, .value = fixture.expectedP010_P148_A3_HP48_LP10_VALUE(), .cycle = fixture.expectedP010_P148_A3_HP48_LP10_DOMINANT_CYCLE(), .lookback = fixture.expectedP010_P148_A3_HP48_LP10_LOOKBACK_LENGTH() },
        .{ .params = .{ .min_period = 10, .max_period = 48, .averaging_length = 0, .highpass_period = 48, .smoothing_period = 10 }, .value = fixture.expectedP010_P148_A0_HP48_LP10_VALUE(), .cycle = fixture.expectedP010_P148_A0_HP48_LP10_DOMINANT_CYCLE(), .lookback = fixture.expectedP010_P148_A0_HP48_LP10_LOOKBACK_LENGTH() },
        .{ .params = .{ .min_period = 10, .max_period = 48, .averaging_length = 2, .highpass_period = 48, .smoothing_period = 10 }, .value = fixture.expectedP010_P148_A2_HP48_LP10_VALUE(), .cycle = fixture.expectedP010_P148_A2_HP48_LP10_DOMINANT_CYCLE(), .lookback = fixture.expectedP010_P148_A2_HP48_LP10_LOOKBACK_LENGTH() },
        .{ .params = .{ .min_period = 10, .max_period = 48, .averaging_length = 5, .highpass_period = 48, .smoothing_period = 10 }, .value = fixture.expectedP010_P148_A5_HP48_LP10_VALUE(), .cycle = fixture.expectedP010_P148_A5_HP48_LP10_DOMINANT_CYCLE(), .lookback = fixture.expectedP010_P148_A5_HP48_LP10_LOOKBACK_LENGTH() },
        .{ .params = .{ .min_period = 10, .max_period = 48, .averaging_length = 20, .highpass_period = 48, .smoothing_period = 10 }, .value = fixture.expectedP010_P148_A20_HP48_LP10_VALUE(), .cycle = fixture.expectedP010_P148_A20_HP48_LP10_DOMINANT_CYCLE(), .lookback = fixture.expectedP010_P148_A20_HP48_LP10_LOOKBACK_LENGTH() },
        .{ .params = .{ .min_period = 10, .max_period = 48, .averaging_length = 100, .highpass_period = 48, .smoothing_period = 10 }, .value = fixture.expectedP010_P148_A100_HP48_LP10_VALUE(), .cycle = fixture.expectedP010_P148_A100_HP48_LP10_DOMINANT_CYCLE(), .lookback = fixture.expectedP010_P148_A100_HP48_LP10_LOOKBACK_LENGTH() },
        .{ .params = .{ .min_period = 10, .max_period = 48, .averaging_length = 3, .highpass_period = 48, .smoothing_period = 10.5 }, .value = fixture.expectedP010_P148_A3_HP48_LP10_5_VALUE(), .cycle = fixture.expectedP010_P148_A3_HP48_LP10_5_DOMINANT_CYCLE(), .lookback = fixture.expectedP010_P148_A3_HP48_LP10_5_LOOKBACK_LENGTH() },
        .{ .params = .{ .min_period = 10, .max_period = 48, .averaging_length = 3, .highpass_period = 80, .smoothing_period = 20 }, .value = fixture.expectedP010_P148_A3_HP80_LP20_VALUE(), .cycle = fixture.expectedP010_P148_A3_HP80_LP20_DOMINANT_CYCLE(), .lookback = fixture.expectedP010_P148_A3_HP80_LP20_LOOKBACK_LENGTH() },
        .{ .params = .{ .min_period = 6, .max_period = 24, .averaging_length = 3, .highpass_period = 24, .smoothing_period = 6 }, .value = fixture.expectedP06_P124_A3_HP24_LP6_VALUE(), .cycle = fixture.expectedP06_P124_A3_HP24_LP6_DOMINANT_CYCLE(), .lookback = fixture.expectedP06_P124_A3_HP24_LP6_LOOKBACK_LENGTH() },
        .{ .params = .{ .min_period = 20, .max_period = 20, .averaging_length = 3, .highpass_period = 48, .smoothing_period = 10 }, .value = fixture.expectedP020_P120_A3_HP48_LP10_VALUE(), .cycle = fixture.expectedP020_P120_A3_HP48_LP10_DOMINANT_CYCLE(), .lookback = fixture.expectedP020_P120_A3_HP48_LP10_LOOKBACK_LENGTH() },
        .{ .params = .{ .min_period = 10, .max_period = 48, .averaging_length = 204, .highpass_period = 48, .smoothing_period = 10 }, .value = fixture.expectedP010_P148_A204_HP48_LP10_VALUE(), .cycle = fixture.expectedP010_P148_A204_HP48_LP10_DOMINANT_CYCLE(), .lookback = fixture.expectedP010_P148_A204_HP48_LP10_LOOKBACK_LENGTH() },
        .{ .params = .{ .min_period = 24, .max_period = 60, .averaging_length = 3, .highpass_period = 60, .smoothing_period = 12 }, .value = fixture.expectedP024_P160_A3_HP60_LP12_VALUE(), .cycle = fixture.expectedP024_P160_A3_HP60_LP12_DOMINANT_CYCLE(), .lookback = fixture.expectedP024_P160_A3_HP60_LP12_LOOKBACK_LENGTH() },
    };
    const input = fixture.testInput();
    for (&cases, 0..) |*test_case, case_index| {
        var instance = try FisherAdaptiveRelativeStrengthIndex.init(testing.allocator, test_case.params);
        defer instance.deinit();
        for (input, 0..) |sample, i| {
            const expected = FisherOutput{
                .value = test_case.value[i],
                .dominant_cycle = test_case.cycle[i],
                .lookback_length = test_case.lookback[i],
            };
            expectOutput(expected, instance.update(sample)) catch |err| {
                std.debug.print("FARSI case {d}, bar {d}\n", .{ case_index, i });
                return err;
            };
            try testing.expectEqual(!math.isNan(expected.value), instance.isPrimed());
        }
        try testing.expectEqual(input.len, instance.samplesSeen());
    }
}

test "FARSI skips missing samples, rejects invalid arithmetic atomically, and replays" {
    var instance = try FisherAdaptiveRelativeStrengthIndex.init(testing.allocator, .{});
    defer instance.deinit();
    try testing.expectEqual(50, instance.warmupBars());
    const input = fixture.testInput();
    const values = fixture.expectedP010_P148_A3_HP48_LP10_VALUE();
    const cycles = fixture.expectedP010_P148_A3_HP48_LP10_DOMINANT_CYCLE();
    const lookbacks = fixture.expectedP010_P148_A3_HP48_LP10_LOOKBACK_LENGTH();
    for (0..2) |_| {
        for (input, 0..) |sample, i| {
            const before = instance.output();
            try expectOutput(unavailable, instance.update(math.nan(f64)));
            try testing.expectError(error.InvalidSample, instance.tryUpdate(math.inf(f64)));
            try testing.expectError(error.ArithmeticOverflow, instance.tryUpdate(-1e308));
            try expectOutput(before, instance.output());
            try testing.expectEqual(i, instance.samplesSeen());
            try expectOutput(.{ .value = values[i], .dominant_cycle = cycles[i], .lookback_length = lookbacks[i] }, instance.update(sample));
        }
        instance.reset();
        try testing.expect(!instance.isPrimed());
    }
    for (0..51) |_| _ = instance.update(0.0);
    try expectOutput(.{ .value = -0.5 * @log(1999.0), .dominant_cycle = 10.0, .lookback_length = 5.0 }, instance.output());
}

test "FARSI metadata and entity updates use the configured components and timestamps" {
    const cases = [_]struct { params: FisherAdaptiveRelativeStrengthIndexParams, suffix: []const u8 }{
        .{ .params = .{}, .suffix = "" },
        .{ .params = .{ .bar_component = .open }, .suffix = ", o" },
        .{ .params = .{ .quote_component = .bid }, .suffix = ", b" },
        .{ .params = .{ .trade_component = .volume }, .suffix = ", v" },
        .{ .params = .{ .bar_component = .open, .quote_component = .bid }, .suffix = ", o, b" },
        .{ .params = .{ .bar_component = .open, .trade_component = .volume }, .suffix = ", o, v" },
        .{ .params = .{ .quote_component = .bid, .trade_component = .volume }, .suffix = ", b, v" },
    };
    for (cases) |test_case| {
        var params = test_case.params;
        params.smoothing_period = 10.5;
        var instance = try FisherAdaptiveRelativeStrengthIndex.init(testing.allocator, params);
        defer instance.deinit();
        var meta: Metadata = undefined;
        instance.getMetadata(&meta);
        try testing.expectEqual(.fisher_adaptive_relative_strength_index, meta.identifier);
        try testing.expectEqual(3, meta.outputs_len);
        for ([_][]const u8{ "farsi", "farsi-dc", "farsi-lb" }, 0..) |prefix, i| {
            var storage: [80]u8 = undefined;
            const expected = try std.fmt.bufPrint(&storage, "{s}(10, 48, 3, 48, 10.5{s})", .{ prefix, test_case.suffix });
            try testing.expectEqualStrings(expected, meta.outputs_buf[i].mnemonic);
            try testing.expectEqual(.scalar, meta.outputs_buf[i].shape);
            try testing.expectEqual(@as(i32, @intCast(i + 1)), meta.outputs_buf[i].kind);
        }
        try testing.expectEqualStrings(meta.mnemonic, meta.outputs_buf[0].mnemonic);
    }

    var instance = try FisherAdaptiveRelativeStrengthIndex.init(testing.allocator, .{
        .bar_component = .open,
        .quote_component = .bid,
        .trade_component = .volume,
    });
    defer instance.deinit();
    var control = try FisherAdaptiveRelativeStrengthIndex.init(testing.allocator, .{});
    defer control.deinit();
    const time = 123;
    for (fixture.testInput(), 0..) |sample, i| {
        const result = switch (i % 4) {
            0 => instance.updateBar(&.{ .time = time, .open = sample, .high = sample, .low = -sample, .close = -sample, .volume = 0 }),
            1 => instance.updateQuote(&.{ .time = time, .bid_price = sample, .ask_price = sample + 2, .bid_size = 0, .ask_size = 0 }),
            2 => instance.updateTrade(&.{ .time = time, .price = -sample, .volume = sample }),
            else => instance.updateScalar(&.{ .time = time, .value = sample }),
        };
        try testing.expectEqual(3, result.len);
        for (result.slice()) |item| try testing.expectEqual(time, item.scalar.time);
        try expectOutput(control.update(sample), .{
            .value = result.values[0].scalar.value,
            .dominant_cycle = result.values[1].scalar.value,
            .lookback_length = result.values[2].scalar.value,
        });
    }
}
