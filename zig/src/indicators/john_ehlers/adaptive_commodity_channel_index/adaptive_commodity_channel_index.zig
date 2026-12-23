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

const cycle_estimator = @import("../roofed_autocorrelation.zig");
const RoofedAutocorrelation = cycle_estimator.RoofedAutocorrelation;
pub const CycleState = cycle_estimator.CycleState;

const periodogram_decay = 0.991;
const unavailable: AdaptiveOutput = .{
    .value = math.nan(f64),
    .dominant_cycle = math.nan(f64),
    .lookback_length = math.nan(f64),
};

pub const Error = error{ InvalidParameters, UnstableCoefficients, InvalidSample, ArithmeticOverflow, OutOfMemory, MnemonicTooLong };

/// The three output kinds in their stream order.
pub const AdaptiveCommodityChannelIndexOutput = enum(u8) {
    value = 1,
    dominant_cycle,
    lookback_length,
};

/// The three values published on a single update.
pub const AdaptiveOutput = struct {
    value: f64,
    dominant_cycle: f64,
    lookback_length: f64,
};

/// Configuration for Ehlers' Adaptive Commodity Channel Index (ADACCI).
pub const AdaptiveCommodityChannelIndexParams = struct {
    /// Shortest trial cycle in bars, at least six.
    min_period: usize = 10,
    /// Longest trial cycle in bars, at least min_period.
    max_period: usize = 48,
    /// Pearson window length, at least two or zero to use the lag.
    averaging_length: usize = 3,
    /// High-pass cutoff in bars, at least five.
    highpass_period: f64 = 48.0,
    /// Roofing and output SuperSmoother cutoff in bars, at least two.
    smoothing_period: f64 = 10.0,
    /// Bar input component, defaulting to Close.
    bar_component: ?bar_component.BarComponent = null,
    /// Quote input component, defaulting to Mid.
    quote_component: ?quote_component.QuoteComponent = null,
    /// Trade input component, defaulting to Price.
    trade_component: ?trade_component.TradeComponent = null,
};

/// Returns the reference defaults.
pub fn defaultParams() AdaptiveCommodityChannelIndexParams {
    return .{};
}

/// Formats the configured ADACCI mnemonic.
pub fn mnemonic(storage: []u8, params: AdaptiveCommodityChannelIndexParams) Error![]const u8 {
    var triple_storage: [64]u8 = undefined;
    const suffix = componentTripleMnemonic(
        &triple_storage,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    return std.fmt.bufPrint(storage, "adacci({d}, {d}, {d}, {d}, {d}{s})", .{
        params.min_period,      params.max_period,       params.averaging_length,
        params.highpass_period, params.smoothing_period, suffix,
    }) catch error.MnemonicTooLong;
}

/// Committed diagnostics, including during warmup.
pub const AdaptiveState = struct {
    cycle: CycleState,
    lookback_length: usize,
    raw_ratio: f64,
    value: f64,
    denominator: f64,
    mean: f64,
    rms: f64,

    pub fn deinit(self: *AdaptiveState) void {
        self.cycle.deinit();
    }
};

/// Smooths the historical-residual RMS CCI of roofed prices over the full dominant cycle.
/// See Ehlers' Cycle Analytics for Traders, Listing 11-3.
pub const AdaptiveCommodityChannelIndex = struct {
    params: AdaptiveCommodityChannelIndexParams,
    required: usize,
    bar_func: bar_component.BarFunc,
    quote_func: quote_component.QuoteFunc,
    trade_func: trade_component.TradeFunc,
    cycle: RoofedAutocorrelation,
    mean_history: []f64,
    rms: f64 = 0.0,
    ratio: f64 = 0.0,
    denominator: f64 = 0.0,
    value1: f64 = 0.0,
    value2: f64 = 0.0,
    lookback_length: usize,
    count: usize = 0,
    last_output: AdaptiveOutput = unavailable,
    mnemonic_storage: [output_metadata.max_mnemonic_len - 3]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [output_metadata.max_description_len]u8 = undefined,
    description_len: usize = 0,

    /// Creates ADACCI and allocates the history and periodogram buffers.
    pub fn init(allocator: std.mem.Allocator, params: AdaptiveCommodityChannelIndexParams) Error!AdaptiveCommodityChannelIndex {
        var cycle = try RoofedAutocorrelation.init(allocator, params.min_period, params.max_period, params.averaging_length, params.highpass_period, params.smoothing_period, periodogram_decay);
        errdefer cycle.deinit();
        const mean_history = try allocator.alloc(f64, params.max_period);
        errdefer allocator.free(mean_history);
        @memset(mean_history, 0.0);

        var self = AdaptiveCommodityChannelIndex{
            .params = params,
            .required = @max(cycle.required, 2 * params.max_period - 1),
            .bar_func = bar_component.componentValue(params.bar_component orelse bar_component.default_bar_component),
            .quote_func = quote_component.componentValue(params.quote_component orelse quote_component.default_quote_component),
            .trade_func = trade_component.componentValue(params.trade_component orelse trade_component.default_trade_component),
            .cycle = cycle,
            .mean_history = mean_history,
            .lookback_length = params.min_period,
        };
        const text = try mnemonic(&self.mnemonic_storage, params);
        self.mnemonic_len = text.len;
        const description = std.fmt.bufPrint(&self.description_storage, "Adaptive Commodity Channel Index (ADACCI) {s}", .{text}) catch
            return error.MnemonicTooLong;
        self.description_len = description.len;
        return self;
    }

    /// Releases all owned buffers.
    pub fn deinit(self: *AdaptiveCommodityChannelIndex) void {
        self.cycle.allocator.free(self.mean_history);
        self.cycle.deinit();
    }

    pub fn parameters(self: *const AdaptiveCommodityChannelIndex) AdaptiveCommodityChannelIndexParams {
        return self.params;
    }

    pub fn warmupBars(self: *const AdaptiveCommodityChannelIndex) usize {
        return self.required - 1;
    }

    pub fn samplesSeen(self: *const AdaptiveCommodityChannelIndex) usize {
        return self.count;
    }

    pub fn isPrimed(self: *const AdaptiveCommodityChannelIndex) bool {
        return self.count >= self.required;
    }

    pub fn output(self: *const AdaptiveCommodityChannelIndex) AdaptiveOutput {
        return self.last_output;
    }

    /// Returns independent diagnostics. The caller must deinit the snapshot.
    pub fn state(self: *const AdaptiveCommodityChannelIndex, allocator: std.mem.Allocator) std.mem.Allocator.Error!AdaptiveState {
        return .{
            .cycle = try self.cycle.state(allocator),
            .lookback_length = self.lookback_length,
            .raw_ratio = self.ratio,
            .value = self.value1,
            .denominator = self.denominator,
            .mean = self.mean_history[0],
            .rms = self.rms,
        };
    }

    /// Restores zero prehistory while retaining the configuration.
    pub fn reset(self: *AdaptiveCommodityChannelIndex) void {
        self.cycle.reset();
        @memset(self.mean_history, 0.0);
        self.rms = 0.0;
        self.ratio = 0.0;
        self.denominator = 0.0;
        self.value1 = 0.0;
        self.value2 = 0.0;
        self.lookback_length = self.params.min_period;
        self.count = 0;
        self.last_output = unavailable;
    }

    /// Processes one observation and reports invalid input or arithmetic.
    pub fn tryUpdate(self: *AdaptiveCommodityChannelIndex, sample: f64) Error!AdaptiveOutput {
        @setFloatMode(.strict);
        if (math.isNan(sample)) return unavailable;
        if (!math.isFinite(sample)) return error.InvalidSample;

        const candidate = try self.cycle.prepare(sample);
        const history = candidate.history;
        const dominant_cycle = candidate.dominant_cycle;
        const lookback_length = @as(usize, @intFromFloat(@floor(dominant_cycle - 1.0))) + 1;
        var mean: f64 = 0.0;
        for (history[0..lookback_length]) |filtered| mean += filtered;
        // The listing uses the real period as the divisor.
        mean /= dominant_cycle;

        const deviation = history[0] - mean;
        var energy = deviation * deviation;
        for (1..lookback_length) |index| {
            // Earlier prices are paired with the means computed on those bars.
            const residual = history[index] - self.mean_history[index - 1];
            energy += residual * residual;
        }
        const rms = @sqrt(energy / dominant_cycle);
        const denominator = 0.015 * rms;
        const ratio = if (denominator != 0.0) deviation / denominator else self.ratio;
        const value = self.cycle.smooth(ratio, self.ratio, self.value1, self.value2);
        if (!math.isFinite(mean) or !math.isFinite(rms) or !math.isFinite(denominator) or
            !math.isFinite(ratio) or !math.isFinite(value))
        {
            return error.ArithmeticOverflow;
        }

        self.cycle.commit(sample, candidate);
        std.mem.copyBackwards(f64, self.mean_history[1..], self.mean_history[0 .. self.mean_history.len - 1]);
        self.mean_history[0] = mean;
        self.rms = rms;
        self.denominator = denominator;
        self.ratio = ratio;
        self.value2 = self.value1;
        self.value1 = value;
        self.lookback_length = lookback_length;
        self.count += 1;
        if (self.isPrimed()) self.last_output = .{
            .value = value,
            .dominant_cycle = dominant_cycle,
            .lookback_length = @floatFromInt(lookback_length),
        };
        return self.last_output;
    }

    /// Processes one observation, panicking on invalid input or arithmetic.
    pub fn update(self: *AdaptiveCommodityChannelIndex, sample: f64) AdaptiveOutput {
        return self.tryUpdate(sample) catch |err| @panic(@errorName(err));
    }

    /// Describes the oscillator and its two adaptive lengths.
    pub fn getMetadata(self: *const AdaptiveCommodityChannelIndex, out: *Metadata) void {
        const text = self.mnemonic_storage[0..self.mnemonic_len];
        const description = self.description_storage[0..self.description_len];
        const suffix = text["adacci".len..];
        var cycle_storage: [output_metadata.max_mnemonic_len]u8 = undefined;
        var lookback_storage: [output_metadata.max_mnemonic_len]u8 = undefined;
        const cycle_text = std.fmt.bufPrint(&cycle_storage, "adacci-dc{s}", .{suffix}) catch unreachable;
        const lookback_text = std.fmt.bufPrint(&lookback_storage, "adacci-lb{s}", .{suffix}) catch unreachable;
        buildMetadata(out, .adaptive_commodity_channel_index, text, description, &.{
            .{ .mnemonic = text, .description = description },
            .{ .mnemonic = cycle_text, .description = "Dominant cycle in bars" },
            .{ .mnemonic = lookback_text, .description = "CCI lookback length in bars" },
        });
    }

    fn updateEntity(self: *AdaptiveCommodityChannelIndex, time: i64, sample: f64) OutputArray {
        const result = self.update(sample);
        var values = OutputArray{};
        values.append(.{ .scalar = .{ .time = time, .value = result.value } });
        values.append(.{ .scalar = .{ .time = time, .value = result.dominant_cycle } });
        values.append(.{ .scalar = .{ .time = time, .value = result.lookback_length } });
        return values;
    }

    pub fn updateScalar(self: *AdaptiveCommodityChannelIndex, sample: *const Scalar) OutputArray {
        return self.updateEntity(sample.time, sample.value);
    }

    pub fn updateBar(self: *AdaptiveCommodityChannelIndex, sample: *const Bar) OutputArray {
        return self.updateEntity(sample.time, self.bar_func(sample.*));
    }

    pub fn updateQuote(self: *AdaptiveCommodityChannelIndex, sample: *const Quote) OutputArray {
        return self.updateEntity(sample.time, self.quote_func(sample.*));
    }

    pub fn updateTrade(self: *AdaptiveCommodityChannelIndex, sample: *const Trade) OutputArray {
        return self.updateEntity(sample.time, self.trade_func(sample.*));
    }

    pub fn indicator(self: *AdaptiveCommodityChannelIndex) indicator_mod.Indicator {
        return .{ .ptr = @ptrCast(self), .vtable = &vtable };
    }

    const vtable = indicator_mod.Indicator.GenVTable(AdaptiveCommodityChannelIndex);
};

const testing = std.testing;
const fixture = @import("testdata.zig");

fn expectOutput(expected: AdaptiveOutput, actual: AdaptiveOutput) !void {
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

test "ADACCI streams all twelve reference cases including exact adaptive lookbacks" {
    const cases = [_]struct {
        params: AdaptiveCommodityChannelIndexParams,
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
        var instance = try AdaptiveCommodityChannelIndex.init(testing.allocator, test_case.params);
        defer instance.deinit();
        for (input, 0..) |sample, i| {
            const expected = AdaptiveOutput{
                .value = test_case.value[i],
                .dominant_cycle = test_case.cycle[i],
                .lookback_length = test_case.lookback[i],
            };
            expectOutput(expected, instance.update(sample)) catch |err| {
                std.debug.print("ADACCI case {d}, bar {d}\n", .{ case_index, i });
                return err;
            };
            try testing.expectEqual(!math.isNan(expected.value), instance.isPrimed());
        }
        try testing.expectEqual(input.len, instance.samplesSeen());
    }
}

test "ADACCI skips missing samples, rejects invalid arithmetic atomically, and replays" {
    var instance = try AdaptiveCommodityChannelIndex.init(testing.allocator, .{});
    defer instance.deinit();
    try testing.expectEqual(94, instance.warmupBars());
    const input = fixture.testInput();
    const values = fixture.expectedP010_P148_A3_HP48_LP10_VALUE();
    const cycles = fixture.expectedP010_P148_A3_HP48_LP10_DOMINANT_CYCLE();
    const lookbacks = fixture.expectedP010_P148_A3_HP48_LP10_LOOKBACK_LENGTH();
    var initial_state = try instance.state(testing.allocator);
    defer initial_state.deinit();
    for (0..2) |_| {
        for (input, 0..) |sample, i| {
            const before = instance.output();
            var state_before = try instance.state(testing.allocator);
            defer state_before.deinit();
            try expectOutput(unavailable, instance.update(math.nan(f64)));
            try testing.expectError(error.InvalidSample, instance.tryUpdate(math.inf(f64)));
            try testing.expectError(error.ArithmeticOverflow, instance.tryUpdate(-1e308));
            try expectOutput(before, instance.output());
            try testing.expectEqual(i, instance.samplesSeen());
            var state_after = try instance.state(testing.allocator);
            defer state_after.deinit();
            try testing.expectEqualDeep(state_before, state_after);
            try expectOutput(.{ .value = values[i], .dominant_cycle = cycles[i], .lookback_length = lookbacks[i] }, instance.update(sample));
        }
        instance.reset();
        try testing.expect(!instance.isPrimed());
        var reset_state = try instance.state(testing.allocator);
        defer reset_state.deinit();
        try testing.expectEqualDeep(initial_state, reset_state);
    }
    for (0..instance.warmupBars() + 1) |_| _ = instance.update(0.0);
    try expectOutput(.{ .value = 0.0, .dominant_cycle = 10.0, .lookback_length = 10.0 }, instance.output());
}

test "ADACCI smooths its first nonflat ratio from zero and snapshots diagnostics" {
    var instance = try AdaptiveCommodityChannelIndex.init(testing.allocator, .{});
    defer instance.deinit();
    _ = instance.update(1.0);
    var first = try instance.state(testing.allocator);
    defer first.deinit();
    try testing.expect(!first.cycle.has_cycle);
    try testing.expect(first.denominator > 0.0);
    try testing.expectEqual(first.cycle.filtered / 10.0, first.mean);
    const deviation = first.cycle.filtered - first.mean;
    try testing.expectEqual(@sqrt(deviation * deviation / 10.0), first.rms);
    try testing.expectEqual(deviation / (0.015 * first.rms), first.raw_ratio);
    try testing.expectEqual(instance.cycle.smooth(first.raw_ratio, 0.0, 0.0, 0.0), first.value);
    _ = instance.update(2.0);
    var second = try instance.state(testing.allocator);
    defer second.deinit();
    try testing.expect(second.value > 0.0);
    for (fixture.testInput()) |sample| _ = instance.update(sample);
    var state = try instance.state(testing.allocator);
    defer state.deinit();
    try testing.expect(state.cycle.has_cycle);
    try testing.expectEqual(@as(f64, @floatFromInt(state.lookback_length)), instance.output().lookback_length);
    state.cycle.correlations[0] = 10.0;
    state.cycle.smoothed_power[0] = -1.0;
    state.cycle.normalized_power[0] = -1.0;
    var current = try instance.state(testing.allocator);
    defer current.deinit();
    try testing.expect(current.cycle.correlations[0] != 10.0);
    try testing.expect(current.cycle.smoothed_power[0] >= 0.0);
    try testing.expect(current.cycle.normalized_power[0] >= 0.0);
    try testing.expectEqual(0.0, first.cycle.smoothed_power[0]);
}

test "ADACCI retains the previous ratio on zero RMS and advances the smoother" {
    var instance = try AdaptiveCommodityChannelIndex.init(testing.allocator, .{});
    defer instance.deinit();
    instance.ratio = 0.75;
    _ = instance.update(0.0);

    var state = try instance.state(testing.allocator);
    defer state.deinit();
    try testing.expectEqual(0.0, state.denominator);
    try testing.expectEqual(0.75, state.raw_ratio);
    try testing.expectEqual(instance.cycle.smooth(0.75, 0.75, 0.0, 0.0), state.value);
}

test "ADACCI metadata and entity updates use the configured components and timestamps" {
    const cases = [_]struct { params: AdaptiveCommodityChannelIndexParams, suffix: []const u8 }{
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
        var instance = try AdaptiveCommodityChannelIndex.init(testing.allocator, params);
        defer instance.deinit();
        var meta: Metadata = undefined;
        instance.getMetadata(&meta);
        try testing.expectEqual(.adaptive_commodity_channel_index, meta.identifier);
        try testing.expectEqual(3, meta.outputs_len);
        for ([_][]const u8{ "adacci", "adacci-dc", "adacci-lb" }, 0..) |prefix, i| {
            var storage: [80]u8 = undefined;
            const expected = try std.fmt.bufPrint(&storage, "{s}(10, 48, 3, 48, 10.5{s})", .{ prefix, test_case.suffix });
            try testing.expectEqualStrings(expected, meta.outputs_buf[i].mnemonic);
            try testing.expectEqual(.scalar, meta.outputs_buf[i].shape);
            try testing.expectEqual(@as(i32, @intCast(i + 1)), meta.outputs_buf[i].kind);
        }
        try testing.expectEqualStrings(meta.mnemonic, meta.outputs_buf[0].mnemonic);
    }

    var instance = try AdaptiveCommodityChannelIndex.init(testing.allocator, .{
        .bar_component = .open,
        .quote_component = .bid,
        .trade_component = .volume,
    });
    defer instance.deinit();
    var control = try AdaptiveCommodityChannelIndex.init(testing.allocator, .{});
    defer control.deinit();
    const time = 123;
    const open = fixture.testOpen();
    const high = fixture.testHigh();
    const low = fixture.testLow();
    for (fixture.testInput(), 0..) |sample, i| {
        const result = switch (i % 4) {
            0 => instance.updateBar(&.{ .time = time, .open = open[i], .high = high[i], .low = low[i], .close = sample, .volume = 0 }),
            1 => instance.updateQuote(&.{ .time = time, .bid_price = sample, .ask_price = sample + 2, .bid_size = 0, .ask_size = 0 }),
            2 => instance.updateTrade(&.{ .time = time, .price = -sample, .volume = sample }),
            else => instance.updateScalar(&.{ .time = time, .value = sample }),
        };
        try testing.expectEqual(3, result.len);
        for (result.slice()) |item| try testing.expectEqual(time, item.scalar.time);
        try expectOutput(control.update(if (i % 4 == 0) open[i] else sample), .{
            .value = result.values[0].scalar.value,
            .dominant_cycle = result.values[1].scalar.value,
            .lookback_length = result.values[2].scalar.value,
        });
    }
}
