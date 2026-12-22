//! John F. Ehlers' Adaptive SuperSmoother (ADASUS), TASC September 2026.
const std = @import("std");
const math = std.math;
const entities = @import("entities");
const Bar = entities.Bar;
const Quote = entities.Quote;
const Trade = entities.Trade;
const Scalar = entities.Scalar;
const bar_component = entities.bar_component;
const quote_component = entities.quote_component;
const trade_component = entities.trade_component;
const build_metadata = @import("../../core/build_metadata.zig");
const component_triple_mnemonic = @import("../../core/component_triple_mnemonic.zig");
const indicator_mod = @import("../../core/indicator.zig");
const Metadata = @import("../../core/metadata.zig").Metadata;
const OutputArray = indicator_mod.OutputArray;

// A fractional period in scientific notation and the full component suffix can exceed 64 bytes.
const mnemonic_capacity = 96;
const description_capacity = 160;

/// Output indices for the four scalar outputs.
pub const AdaptiveSuperSmootherOutput = enum(u8) {
    ss = 1,
    fixed_ss,
    osc,
    period,
};

/// Configure the base period, RMS window, and input components.
pub const AdaptiveSuperSmootherParams = struct {
    /// Positive finite base critical period.
    period0: f64 = 20.0,
    /// Positive RMS window length.
    rms_length: usize = 81,
    /// Defaults to Close.
    bar_component: ?bar_component.BarComponent = null,
    /// Defaults to Mid.
    quote_component: ?quote_component.QuoteComponent = null,
    /// Defaults to Price.
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Error = error{
    InvalidPeriod0,
    InvalidRmsLength,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
    OutOfMemory,
};

/// Adaptive line, fixed-period line, oscillator, and next-sample period.
pub const AdaptiveSuperSmootherResult = struct {
    ss: f64,
    fixed_ss: f64,
    osc: f64,
    period: f64,
};

const unavailable: AdaptiveSuperSmootherResult = .{
    .ss = math.nan(f64),
    .fixed_ss = math.nan(f64),
    .osc = math.nan(f64),
    .period = math.nan(f64),
};

/// Format the mnemonic, omitting default components.
pub fn mnemonic(buffer: []u8, params: AdaptiveSuperSmootherParams) Error![]const u8 {
    var suffix_buffer: [64]u8 = undefined;
    const suffix = component_triple_mnemonic.componentTripleMnemonic(
        &suffix_buffer,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    var period_buffer: [32]u8 = undefined;
    const period_text = if (params.period0 < 1e-4 or params.period0 >= 1e15)
        std.fmt.bufPrint(&period_buffer, "{e}", .{params.period0}) catch return error.MnemonicTooLong
    else
        std.fmt.bufPrint(&period_buffer, "{d}", .{params.period0}) catch return error.MnemonicTooLong;

    return std.fmt.bufPrint(buffer, "adasus({s}, {d}{s})", .{
        period_text, params.rms_length, suffix,
    }) catch error.MnemonicTooLong;
}

const Coefficients = struct {
    a0: f64,
    c1: f64,
    c2: f64,
};

fn computeCoefficients(period: f64) Coefficients {
    @setFloatMode(.strict);
    // Round the EasyLanguage literal products to binary64 before dividing.
    const exponent_numerator: f64 = -0x1.1c4d23dfae25ep+2; // -1.414 * 3.14159
    const angle_numerator: f64 = 0x1.fd0a3d70a3d70p+7; // 1.414 * 180.0
    const degrees_to_radians: f64 = 0x1.1df46a2529d39p-6; // pi / 180.0
    const radius = @exp(exponent_numerator / period);
    const c1 = if (radius == 0.0) 0.0 else 2.0 * radius * @cos((angle_numerator / period) * degrees_to_radians);
    const c2 = radius * radius;
    return .{ .a0 = ((1.0 - c1) + c2) / 2.0, .c1 = c1, .c2 = c2 };
}

const SuperSmoother = struct {
    period: f64,
    coefficients: Coefficients,
    startup_count: usize = 0,
    previous_input: f64 = 0.0,
    previous_output: f64 = 0.0,
    older_output: f64 = 0.0,

    fn init(period: f64) SuperSmoother {
        return .{ .period = period, .coefficients = computeCoefficients(period) };
    }

    fn advance(self: SuperSmoother, sample: f64, period: f64) SuperSmoother {
        @setFloatMode(.strict);
        var candidate = self;
        var output = sample;
        if (candidate.startup_count < 3) {
            candidate.startup_count += 1;
        } else {
            if (period != candidate.period) {
                candidate.period = period;
                candidate.coefficients = computeCoefficients(period);
            }
            const coefficients = candidate.coefficients;
            output = (coefficients.a0 * (sample + candidate.previous_input) +
                coefficients.c1 * candidate.previous_output) -
                coefficients.c2 * candidate.older_output;
        }
        candidate.previous_input = sample;
        candidate.older_output = candidate.previous_output;
        candidate.previous_output = output;
        return candidate;
    }
};

/// Streaming Adaptive SuperSmoother with a bounded RMS window.
pub const AdaptiveSuperSmoother = struct {
    allocator: std.mem.Allocator,
    params: AdaptiveSuperSmootherParams,
    bar_func: bar_component.BarFunc,
    quote_func: quote_component.QuoteFunc,
    trade_func: trade_component.TradeFunc,
    adaptive: SuperSmoother,
    fixed: SuperSmoother,
    next_period: f64,
    normalized_roc: f64 = 0.0,
    differences: []f64,
    next_slot: usize = 0,
    difference_count: usize = 0,
    last_output: AdaptiveSuperSmootherResult = unavailable,
    mnemonic_storage: [mnemonic_capacity]u8 = undefined,
    mnemonic_length: usize = 0,
    description_storage: [description_capacity]u8 = undefined,
    description_length: usize = 0,

    /// Construct a filter from validated parameters and allocate its RMS window.
    pub fn init(allocator: std.mem.Allocator, params: AdaptiveSuperSmootherParams) Error!AdaptiveSuperSmoother {
        if (!math.isFinite(params.period0) or params.period0 <= 0.0) return error.InvalidPeriod0;
        if (params.rms_length == 0) return error.InvalidRmsLength;

        const smoother = SuperSmoother.init(params.period0);
        var instance: AdaptiveSuperSmoother = .{
            .allocator = allocator,
            .params = params,
            .bar_func = bar_component.componentValue(params.bar_component orelse bar_component.default_bar_component),
            .quote_func = quote_component.componentValue(params.quote_component orelse quote_component.default_quote_component),
            .trade_func = trade_component.componentValue(params.trade_component orelse trade_component.default_trade_component),
            .adaptive = smoother,
            .fixed = smoother,
            .next_period = params.period0,
            .differences = undefined,
        };
        const mnemonic_text = try mnemonic(&instance.mnemonic_storage, params);
        instance.mnemonic_length = mnemonic_text.len;
        instance.description_length = (std.fmt.bufPrint(
            &instance.description_storage,
            "Adaptive SuperSmoother (ADASUS) {s}",
            .{mnemonic_text},
        ) catch return error.MnemonicTooLong).len;
        instance.differences = try allocator.alloc(f64, params.rms_length);
        return instance;
    }

    /// Construct a filter with the article defaults.
    pub fn initDefault(allocator: std.mem.Allocator) Error!AdaptiveSuperSmoother {
        return init(allocator, .{});
    }

    /// Release the RMS window.
    pub fn deinit(self: *AdaptiveSuperSmoother) void {
        self.allocator.free(self.differences);
    }

    /// Restart the filters and RMS warmup.
    pub fn reset(self: *AdaptiveSuperSmoother) void {
        const smoother = SuperSmoother.init(self.params.period0);
        self.adaptive = smoother;
        self.fixed = smoother;
        self.next_period = self.params.period0;
        self.normalized_roc = 0.0;
        self.next_slot = 0;
        self.difference_count = 0;
        self.last_output = unavailable;
    }

    pub fn period0(self: *const AdaptiveSuperSmoother) f64 {
        return self.params.period0;
    }

    pub fn rmsLength(self: *const AdaptiveSuperSmoother) usize {
        return self.params.rms_length;
    }

    pub fn warmupBars(self: *const AdaptiveSuperSmoother) usize {
        return self.params.rms_length;
    }

    pub fn lastOutput(self: *const AdaptiveSuperSmoother) AdaptiveSuperSmootherResult {
        return self.last_output;
    }

    pub fn ssValue(self: *const AdaptiveSuperSmoother) f64 {
        return self.last_output.ss;
    }

    pub fn fixedSsValue(self: *const AdaptiveSuperSmoother) f64 {
        return self.last_output.fixed_ss;
    }

    pub fn oscValue(self: *const AdaptiveSuperSmoother) f64 {
        return self.last_output.osc;
    }

    pub fn periodValue(self: *const AdaptiveSuperSmoother) f64 {
        return self.last_output.period;
    }

    pub fn isPrimed(self: *const AdaptiveSuperSmoother) bool {
        return self.difference_count == self.params.rms_length;
    }

    pub fn getMetadata(self: *const AdaptiveSuperSmoother, out: *Metadata) void {
        // Derive slices from the owned buffers after construction or movement.
        const mnemonic_text = self.mnemonic_storage[0..self.mnemonic_length];
        const description = self.description_storage[0..self.description_length];
        const suffix = mnemonic_text["adasus".len..];
        const prefixes = [_][]const u8{ "adasus-fixed", "adasus-osc", "adasus-period" };
        const descriptions = [_][]const u8{ "Fixed SuperSmoother", "Adaptive SuperSmoother oscillator", "Tuned critical period" };
        var mnemonic_storage: [3][mnemonic_capacity]u8 = undefined;
        var description_storage: [3][description_capacity]u8 = undefined;
        var texts: [4]build_metadata.OutputText = undefined;
        texts[0] = .{ .mnemonic = mnemonic_text, .description = description };
        for (prefixes, descriptions, 0..) |prefix, label, i| {
            const output_mnemonic = std.fmt.bufPrint(&mnemonic_storage[i], "{s}{s}", .{ prefix, suffix }) catch unreachable;
            const output_description = std.fmt.bufPrint(&description_storage[i], "{s} {s}", .{ label, output_mnemonic }) catch unreachable;
            texts[i + 1] = .{ .mnemonic = output_mnemonic, .description = output_description };
        }
        build_metadata.buildMetadata(out, .adaptive_super_smoother, mnemonic_text, description, &texts);
    }

    /// Advance by one sample. A NaN is skipped and returns four NaNs.
    pub fn tryUpdate(self: *AdaptiveSuperSmoother, sample: f64) Error!AdaptiveSuperSmootherResult {
        @setFloatMode(.strict);
        if (math.isNan(sample)) return unavailable;
        if (!math.isFinite(sample)) return error.InvalidSample;

        const adaptive = self.adaptive.advance(sample, self.next_period);
        const fixed = self.fixed.advance(sample, self.params.period0);
        const ss = adaptive.previous_output;
        const fixed_ss = fixed.previous_output;
        if (!math.isFinite(ss) or !math.isFinite(fixed_ss)) return error.NumericOverflow;
        if (self.adaptive.startup_count == 0) {
            self.adaptive = adaptive;
            self.fixed = fixed;
            return unavailable;
        }

        const difference = ss - self.adaptive.previous_output;
        if (!math.isFinite(difference)) return error.NumericOverflow;
        const length = self.params.rms_length;
        const difference_count = @min(self.difference_count + 1, length);

        // Check the candidate first and include the partial window during warmup.
        var sum_squared = 0.0 + difference * difference;
        var index = self.next_slot;
        for (1..difference_count) |_| {
            if (index == 0) index = length;
            index -= 1;
            const value = self.differences[index];
            sum_squared += value * value;
        }
        if (!math.isFinite(sum_squared)) return error.NumericOverflow;

        var output = unavailable;
        if (difference_count == length) {
            const rms = @sqrt(sum_squared / @as(f64, @floatFromInt(length)));
            const normalized_roc = if (rms == 0.0) self.normalized_roc else @min(@abs(difference / rms), 2.0);
            const factor = 1.0 - 0.5 * normalized_roc;
            const period = @max((self.params.period0 * factor) * factor, 2.0);
            const osc = ss - fixed_ss;
            if (!math.isFinite(osc)) return error.NumericOverflow;

            output = .{ .ss = ss, .fixed_ss = fixed_ss, .osc = osc, .period = period };
            self.next_period = period;
            self.normalized_roc = normalized_roc;
        }

        self.adaptive = adaptive;
        self.fixed = fixed;
        self.differences[self.next_slot] = difference;
        self.next_slot = (self.next_slot + 1) % length;
        self.difference_count = difference_count;
        self.last_output = output;
        return output;
    }

    /// Advance by one sample, panicking on rejection.
    pub fn update(self: *AdaptiveSuperSmoother, sample: f64) AdaptiveSuperSmootherResult {
        return self.tryUpdate(sample) catch |err| @panic(@errorName(err));
    }

    fn wrapEntity(time: i64, output: AdaptiveSuperSmootherResult) OutputArray {
        var wrapped: OutputArray = .{};
        for ([_]f64{ output.ss, output.fixed_ss, output.osc, output.period }) |value| {
            wrapped.append(.{ .scalar = .{ .time = time, .value = value } });
        }
        return wrapped;
    }

    pub fn updateScalar(self: *AdaptiveSuperSmoother, sample: *const Scalar) OutputArray {
        return wrapEntity(sample.time, self.update(sample.value));
    }

    pub fn updateBar(self: *AdaptiveSuperSmoother, sample: *const Bar) OutputArray {
        return wrapEntity(sample.time, self.update(self.bar_func(sample.*)));
    }

    pub fn updateQuote(self: *AdaptiveSuperSmoother, sample: *const Quote) OutputArray {
        return wrapEntity(sample.time, self.update(self.quote_func(sample.*)));
    }

    pub fn updateTrade(self: *AdaptiveSuperSmoother, sample: *const Trade) OutputArray {
        return wrapEntity(sample.time, self.update(self.trade_func(sample.*)));
    }

    const vtable = indicator_mod.Indicator.GenVTable(AdaptiveSuperSmoother);

    pub fn indicator(self: *AdaptiveSuperSmoother) indicator_mod.Indicator {
        return .{ .ptr = self, .vtable = &vtable };
    }
};

const fixtures = @import("testdata.zig");
const testing = std.testing;

fn values(output: AdaptiveSuperSmootherResult) [4]f64 {
    return .{ output.ss, output.fixed_ss, output.osc, output.period };
}

fn expectValues(actual: [4]f64, expected: [4]f64, tolerances: [4]f64, sample: usize) !void {
    for (actual, expected, tolerances, 0..) |value, reference, tolerance, i| {
        if (math.isNan(reference)) {
            try testing.expect(math.isNan(value));
        } else if (!math.isFinite(value) or @abs(value - reference) > tolerance) {
            std.debug.print("sample {d} output {d}: {d}, want {d}, absolute error {d}\n", .{
                sample, i, value, reference, @abs(value - reference),
            });
            return error.TestUnexpectedResult;
        }
    }
}

test "adaptive super smoother reference grid" {
    const input = fixtures.testInput();
    const FixtureCase = struct {
        period0: f64,
        rms_length: usize,
        expected: [4][252]f64,
    };
    const cases = [_]FixtureCase{
        .{ .period0 = 20, .rms_length = 81, .expected = .{ fixtures.expectedP20_R81_SS(), fixtures.expectedP20_R81_FIXED(), fixtures.expectedP20_R81_OSC(), fixtures.expectedP20_R81_PERIOD() } },
        .{ .period0 = 10, .rms_length = 81, .expected = .{ fixtures.expectedP10_R81_SS(), fixtures.expectedP10_R81_FIXED(), fixtures.expectedP10_R81_OSC(), fixtures.expectedP10_R81_PERIOD() } },
        .{ .period0 = 12, .rms_length = 81, .expected = .{ fixtures.expectedP12_R81_SS(), fixtures.expectedP12_R81_FIXED(), fixtures.expectedP12_R81_OSC(), fixtures.expectedP12_R81_PERIOD() } },
        .{ .period0 = 4, .rms_length = 81, .expected = .{ fixtures.expectedP4_R81_SS(), fixtures.expectedP4_R81_FIXED(), fixtures.expectedP4_R81_OSC(), fixtures.expectedP4_R81_PERIOD() } },
        .{ .period0 = 2, .rms_length = 81, .expected = .{ fixtures.expectedP2_R81_SS(), fixtures.expectedP2_R81_FIXED(), fixtures.expectedP2_R81_OSC(), fixtures.expectedP2_R81_PERIOD() } },
        .{ .period0 = 30, .rms_length = 81, .expected = .{ fixtures.expectedP30_R81_SS(), fixtures.expectedP30_R81_FIXED(), fixtures.expectedP30_R81_OSC(), fixtures.expectedP30_R81_PERIOD() } },
        .{ .period0 = 40, .rms_length = 81, .expected = .{ fixtures.expectedP40_R81_SS(), fixtures.expectedP40_R81_FIXED(), fixtures.expectedP40_R81_OSC(), fixtures.expectedP40_R81_PERIOD() } },
        .{ .period0 = 60, .rms_length = 81, .expected = .{ fixtures.expectedP60_R81_SS(), fixtures.expectedP60_R81_FIXED(), fixtures.expectedP60_R81_OSC(), fixtures.expectedP60_R81_PERIOD() } },
        .{ .period0 = 20, .rms_length = 2, .expected = .{ fixtures.expectedP20_R2_SS(), fixtures.expectedP20_R2_FIXED(), fixtures.expectedP20_R2_OSC(), fixtures.expectedP20_R2_PERIOD() } },
        .{ .period0 = 20, .rms_length = 10, .expected = .{ fixtures.expectedP20_R10_SS(), fixtures.expectedP20_R10_FIXED(), fixtures.expectedP20_R10_OSC(), fixtures.expectedP20_R10_PERIOD() } },
        .{ .period0 = 20, .rms_length = 20, .expected = .{ fixtures.expectedP20_R20_SS(), fixtures.expectedP20_R20_FIXED(), fixtures.expectedP20_R20_OSC(), fixtures.expectedP20_R20_PERIOD() } },
        .{ .period0 = 20, .rms_length = 50, .expected = .{ fixtures.expectedP20_R50_SS(), fixtures.expectedP20_R50_FIXED(), fixtures.expectedP20_R50_OSC(), fixtures.expectedP20_R50_PERIOD() } },
        .{ .period0 = 20, .rms_length = 120, .expected = .{ fixtures.expectedP20_R120_SS(), fixtures.expectedP20_R120_FIXED(), fixtures.expectedP20_R120_OSC(), fixtures.expectedP20_R120_PERIOD() } },
        .{ .period0 = 14, .rms_length = 20, .expected = .{ fixtures.expectedP14_R20_SS(), fixtures.expectedP14_R20_FIXED(), fixtures.expectedP14_R20_OSC(), fixtures.expectedP14_R20_PERIOD() } },
        .{ .period0 = 12.5, .rms_length = 81, .expected = .{ fixtures.expectedP12_5_R81_SS(), fixtures.expectedP12_5_R81_FIXED(), fixtures.expectedP12_5_R81_OSC(), fixtures.expectedP12_5_R81_PERIOD() } },
        .{ .period0 = 20, .rms_length = 251, .expected = .{ fixtures.expectedP20_R251_SS(), fixtures.expectedP20_R251_FIXED(), fixtures.expectedP20_R251_OSC(), fixtures.expectedP20_R251_PERIOD() } },
    };
    const tolerances = [4]f64{ 1e-9, 1e-12, 1e-9, 2e-8 };
    for (&cases) |*case| {
        var subject = try AdaptiveSuperSmoother.init(testing.allocator, .{
            .period0 = case.period0,
            .rms_length = case.rms_length,
        });
        defer subject.deinit();
        try testing.expectEqual(case.rms_length, subject.warmupBars());
        for (input, 0..) |sample, i| {
            const output = subject.update(sample);
            const expected = [4]f64{ case.expected[0][i], case.expected[1][i], case.expected[2][i], case.expected[3][i] };
            expectValues(values(output), expected, tolerances, i) catch |err| {
                std.debug.print("base period {d}, RMS length {d}\n", .{ case.period0, case.rms_length });
                return err;
            };
            try testing.expectEqual(i >= case.rms_length, subject.isPrimed());
            if (i == case.rms_length or (case.period0 == 2.0 and i > case.rms_length)) {
                try testing.expectEqual(output.ss, output.fixed_ss);
                try testing.expectEqual(0.0, output.osc);
            }
            if (case.period0 == 2.0 and i >= case.rms_length) try testing.expectEqual(2.0, output.period);
        }
    }
}

fn chronologicalSmoother(input: []const f64, history: []const f64, i: usize, period: f64) f64 {
    @setFloatMode(.strict);
    if (i < 3) return input[i];
    const coefficients = computeCoefficients(period);
    return (coefficients.a0 * (input[i] + input[i - 1]) + coefficients.c1 * history[i - 1]) -
        coefficients.c2 * history[i - 2];
}

test "adaptive super smoother chronological native math" {
    @setFloatMode(.strict);
    const period0 = 60.0;
    const rms_length = 81;
    const input = fixtures.testInput();
    var subject = try AdaptiveSuperSmoother.init(testing.allocator, .{ .period0 = period0, .rms_length = rms_length });
    defer subject.deinit();
    var adaptive: [input.len]f64 = undefined;
    var fixed: [input.len]f64 = undefined;
    var differences: [input.len]f64 = undefined;
    var next_period: f64 = period0;
    var normalized_roc: f64 = 0.0;

    for (input, 0..) |sample, i| {
        adaptive[i] = chronologicalSmoother(&input, &adaptive, i, next_period);
        fixed[i] = chronologicalSmoother(&input, &fixed, i, period0);
        if (i > 0) differences[i] = adaptive[i] - adaptive[i - 1];
        const result = subject.update(sample);
        if (i < rms_length) continue;

        var sum_squared: f64 = 0.0;
        for (0..rms_length) |offset| {
            const value = differences[i - offset];
            sum_squared += value * value;
        }
        const rms = @sqrt(sum_squared / rms_length);
        if (rms != 0.0) normalized_roc = @min(@abs(differences[i] / rms), 2.0);
        const factor = 1.0 - 0.5 * normalized_roc;
        next_period = @max((period0 * factor) * factor, 2.0);
        try expectValues(values(result), .{ adaptive[i], fixed[i], adaptive[i] - fixed[i], next_period }, @splat(1e-13), i);
    }
}

test "adaptive super smoother feedback and state rollback" {
    var subject = try AdaptiveSuperSmoother.init(testing.allocator, .{ .rms_length = 1 });
    defer subject.deinit();
    try expectValues(values(subject.update(100.0)), values(unavailable), @splat(0.0), 0);
    try expectValues(values(subject.update(math.nan(f64))), values(unavailable), @splat(0.0), 0);
    try testing.expectError(error.InvalidSample, subject.tryUpdate(math.inf(f64)));
    try testing.expectError(error.InvalidSample, subject.tryUpdate(-math.inf(f64)));
    try testing.expectError(error.NumericOverflow, subject.tryUpdate(1e200));
    try testing.expect(!subject.isPrimed());

    const expected = [4]f64{ 110.0, 110.0, 0.0, 5.0 };
    try testing.expectEqual(expected, values(subject.update(110.0)));
    try testing.expectEqual(expected, values(subject.update(110.0)));
    const result = subject.update(120.0);
    try testing.expect(result.ss != result.fixed_ss);
    _ = subject.update(math.nan(f64));
    try testing.expectEqual(values(result), values(subject.lastOutput()));
    try testing.expectEqual(values(result), [4]f64{ subject.ssValue(), subject.fixedSsValue(), subject.oscValue(), subject.periodValue() });
    subject.reset();
    try testing.expect(!subject.isPrimed());
    try expectValues(values(subject.lastOutput()), values(unavailable), @splat(0.0), 0);
    try expectValues(values(subject.update(100.0)), values(unavailable), @splat(0.0), 0);
    try testing.expectEqual(expected, values(subject.update(110.0)));
}

test "adaptive super smoother rejects overflow in partial window" {
    var subject = try AdaptiveSuperSmoother.init(testing.allocator, .{ .rms_length = 3 });
    defer subject.deinit();
    _ = subject.update(0.0);
    _ = subject.update(1e154);
    try testing.expectError(error.NumericOverflow, subject.tryUpdate(0.0));
    try testing.expect(!subject.isPrimed());
    _ = subject.update(1e154);
    for (values(subject.update(1e154))) |value| try testing.expect(math.isFinite(value));
    try testing.expect(subject.isPrimed());
}

test "adaptive super smoother subnormal base period and unprimed window" {
    var tiny = try AdaptiveSuperSmoother.init(testing.allocator, .{ .period0 = @bitCast(@as(u64, 1)), .rms_length = 1 });
    defer tiny.deinit();
    for ([_]f64{ 10.0, 12.0, 14.0 }) |sample| _ = tiny.update(sample);
    const output = tiny.update(16.0);
    try testing.expectEqual(15.0, output.fixed_ss);
    try testing.expectEqual(2.0, output.period);
    try testing.expect(math.isFinite(output.ss));

    const input = fixtures.testInput();
    var long_window = try AdaptiveSuperSmoother.init(testing.allocator, .{ .rms_length = input.len });
    defer long_window.deinit();
    for (input, 0..) |sample, i| {
        try expectValues(values(long_window.update(sample)), values(unavailable), @splat(0.0), i);
    }
    try testing.expect(!long_window.isPrimed());
}

test "adaptive super smoother components and metadata" {
    const ComponentCase = struct {
        bar: ?bar_component.BarComponent = null,
        quote: ?quote_component.QuoteComponent = null,
        trade: ?trade_component.TradeComponent = null,
        expected: []const u8,
    };
    for ([_]ComponentCase{
        .{ .expected = "adasus(12.5, 2)" },
        .{ .bar = .close, .quote = .mid, .trade = .price, .expected = "adasus(12.5, 2)" },
        .{ .bar = .open, .expected = "adasus(12.5, 2, o)" },
        .{ .quote = .bid, .expected = "adasus(12.5, 2, b)" },
        .{ .trade = .volume, .expected = "adasus(12.5, 2, v)" },
        .{ .bar = .open, .quote = .bid, .expected = "adasus(12.5, 2, o, b)" },
        .{ .bar = .open, .trade = .volume, .expected = "adasus(12.5, 2, o, v)" },
        .{ .quote = .bid, .trade = .volume, .expected = "adasus(12.5, 2, b, v)" },
    }) |case| {
        var buffer: [96]u8 = undefined;
        const text = try mnemonic(&buffer, .{
            .period0 = 12.5,
            .rms_length = 2,
            .bar_component = case.bar,
            .quote_component = case.quote,
            .trade_component = case.trade,
        });
        try testing.expectEqualStrings(case.expected, text);
    }

    var subject = try AdaptiveSuperSmoother.init(testing.allocator, .{
        .period0 = 12.5,
        .rms_length = 1,
        .bar_component = .open,
        .quote_component = .bid,
        .trade_component = .volume,
    });
    defer subject.deinit();
    var metadata: Metadata = undefined;
    subject.getMetadata(&metadata);
    try testing.expectEqual(.adaptive_super_smoother, metadata.identifier);
    try testing.expectEqualStrings("adasus(12.5, 1, o, b, v)", metadata.mnemonic);
    try testing.expectEqual(@as(usize, 4), metadata.outputs_len);
    const expected_mnemonics = [_][]const u8{
        "adasus(12.5, 1, o, b, v)",
        "adasus-fixed(12.5, 1, o, b, v)",
        "adasus-osc(12.5, 1, o, b, v)",
        "adasus-period(12.5, 1, o, b, v)",
    };
    for (metadata.outputs_buf[0..4], expected_mnemonics, 1..) |output, expected, i| {
        try testing.expectEqual(@as(i32, @intCast(i)), output.kind);
        try testing.expectEqual(.scalar, output.shape);
        try testing.expectEqualStrings(expected, output.mnemonic);
    }

    var numeric = try AdaptiveSuperSmoother.init(testing.allocator, .{ .period0 = 12.5, .rms_length = 1 });
    defer numeric.deinit();
    const timestamp = 100;
    const bar: Bar = .{
        .time = timestamp,
        .open = fixtures.testOpen()[1],
        .high = fixtures.testHigh()[1],
        .low = fixtures.testLow()[1],
        .close = fixtures.testInput()[1],
        .volume = 0.0,
    };
    const wrapped = [_]OutputArray{
        subject.updateScalar(&.{ .time = timestamp, .value = 10.0 }),
        subject.updateBar(&bar),
        subject.updateQuote(&.{ .time = timestamp, .bid_price = 14.0, .ask_price = 24.0, .bid_size = 0.0, .ask_size = 0.0 }),
        subject.updateTrade(&.{ .time = timestamp, .price = 35.0, .volume = 23.0 }),
    };
    for (wrapped, [_]f64{ 10.0, bar.open, 14.0, 23.0 }, 0..) |outputs, sample, i| {
        const output = outputs.slice();
        try testing.expectEqual(@as(usize, 4), output.len);
        var actual: [4]f64 = undefined;
        for (output, 0..) |item, j| {
            try testing.expectEqual(timestamp, item.scalar.time);
            actual[j] = item.scalar.value;
        }
        try expectValues(actual, values(numeric.update(sample)), @splat(0.0), i);
    }
}
