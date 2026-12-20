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

const RoofedAutocorrelation = @import("../roofed_autocorrelation.zig").RoofedAutocorrelation;

const periodogram_decay = 0.995;
const unavailable: InverseFisherOutput = .{
    .value = math.nan(f64),
    .trigger = math.nan(f64),
    .dominant_cycle = math.nan(f64),
    .lookback_length = math.nan(f64),
};

pub const Error = error{ InvalidParameters, UnstableCoefficients, InvalidSample, ArithmeticOverflow, OutOfMemory, MnemonicTooLong };

/// The four output kinds in their stream order.
pub const InverseFisherAdaptiveStochasticOutput = enum(u8) {
    value = 1,
    trigger,
    dominant_cycle,
    lookback_length,
};

/// The four values published on a single update.
pub const InverseFisherOutput = struct {
    value: f64,
    trigger: f64,
    dominant_cycle: f64,
    lookback_length: f64,
};

/// Configuration for Ehlers' Inverse Fisher Adaptive Stochastic (IFAST).
pub const InverseFisherAdaptiveStochasticParams = struct {
    /// Shortest trial cycle in bars, at least six.
    min_period: usize = 10,
    /// Longest trial cycle in bars, at least min_period.
    max_period: usize = 48,
    /// Pearson window length, at least two or zero to use the lag.
    averaging_length: usize = 3,
    /// High-pass cutoff in bars, at least five.
    highpass_period: f64 = 48.0,
    /// Roofing and Stochastic SuperSmoother cutoff in bars, at least two.
    smoothing_period: f64 = 10.0,
    /// Bar input component, defaulting to Close.
    bar_component: ?bar_component.BarComponent = null,
    /// Quote input component, defaulting to Mid.
    quote_component: ?quote_component.QuoteComponent = null,
    /// Trade input component, defaulting to Price.
    trade_component: ?trade_component.TradeComponent = null,
};

/// Returns the reference defaults.
pub fn defaultParams() InverseFisherAdaptiveStochasticParams {
    return .{};
}

/// Formats the configured IFAST mnemonic.
pub fn mnemonic(storage: []u8, params: InverseFisherAdaptiveStochasticParams) Error![]const u8 {
    var triple_storage: [64]u8 = undefined;
    const suffix = componentTripleMnemonic(
        &triple_storage,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    return std.fmt.bufPrint(storage, "ifast({d}, {d}, {d}, {d}, {d}{s})", .{
        params.min_period,      params.max_period,       params.averaging_length,
        params.highpass_period, params.smoothing_period, suffix,
    }) catch error.MnemonicTooLong;
}

/// Applies the inverse Fisher transform to the roofed, full-cycle adaptive Stochastic.
/// See Ehlers' Cycle Analytics for Traders, listings 11-2 and 15-2.
pub const InverseFisherAdaptiveStochastic = struct {
    params: InverseFisherAdaptiveStochasticParams,
    required: usize,
    bar_func: bar_component.BarFunc,
    quote_func: quote_component.QuoteFunc,
    trade_func: trade_component.TradeFunc,
    cycle: RoofedAutocorrelation,
    ratio: f64 = 0.0,
    previous_value: f64 = 0.0,
    base1: f64 = 0.0,
    base2: f64 = 0.0,
    count: usize = 0,
    last_output: InverseFisherOutput = unavailable,
    mnemonic_storage: [output_metadata.max_mnemonic_len - "-trig".len]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [output_metadata.max_description_len]u8 = undefined,
    description_len: usize = 0,

    /// Creates IFAST and allocates the history and periodogram buffers.
    pub fn init(allocator: std.mem.Allocator, params: InverseFisherAdaptiveStochasticParams) Error!InverseFisherAdaptiveStochastic {
        var cycle = try RoofedAutocorrelation.init(allocator, params.min_period, params.max_period, params.averaging_length, params.highpass_period, params.smoothing_period, periodogram_decay);
        errdefer cycle.deinit();

        var self = InverseFisherAdaptiveStochastic{
            .params = params,
            .required = cycle.required,
            .bar_func = bar_component.componentValue(params.bar_component orelse bar_component.default_bar_component),
            .quote_func = quote_component.componentValue(params.quote_component orelse quote_component.default_quote_component),
            .trade_func = trade_component.componentValue(params.trade_component orelse trade_component.default_trade_component),
            .cycle = cycle,
        };
        const text = try mnemonic(&self.mnemonic_storage, params);
        self.mnemonic_len = text.len;
        const description = std.fmt.bufPrint(&self.description_storage, "Inverse Fisher Adaptive Stochastic (IFAST) {s}", .{text}) catch
            return error.MnemonicTooLong;
        self.description_len = description.len;
        return self;
    }

    /// Releases all owned buffers.
    pub fn deinit(self: *InverseFisherAdaptiveStochastic) void {
        self.cycle.deinit();
    }

    pub fn parameters(self: *const InverseFisherAdaptiveStochastic) InverseFisherAdaptiveStochasticParams {
        return self.params;
    }

    pub fn warmupBars(self: *const InverseFisherAdaptiveStochastic) usize {
        return self.required - 1;
    }

    pub fn samplesSeen(self: *const InverseFisherAdaptiveStochastic) usize {
        return self.count;
    }

    pub fn isPrimed(self: *const InverseFisherAdaptiveStochastic) bool {
        return self.count >= self.required;
    }

    pub fn output(self: *const InverseFisherAdaptiveStochastic) InverseFisherOutput {
        return self.last_output;
    }

    /// Restores zero prehistory while retaining the configuration.
    pub fn reset(self: *InverseFisherAdaptiveStochastic) void {
        self.cycle.reset();
        self.ratio = 0.0;
        self.previous_value = 0.0;
        self.base1 = 0.0;
        self.base2 = 0.0;
        self.count = 0;
        self.last_output = unavailable;
    }

    /// Processes one observation and reports invalid input or arithmetic.
    pub fn tryUpdate(self: *InverseFisherAdaptiveStochastic, sample: f64) Error!InverseFisherOutput {
        @setFloatMode(.strict);
        if (math.isNan(sample)) return unavailable;
        if (!math.isFinite(sample)) return error.InvalidSample;

        const candidate = try self.cycle.prepare(sample);
        const history = candidate.history;
        const dominant_cycle = candidate.dominant_cycle;
        const lookback_length = @as(usize, @intFromFloat(@floor(dominant_cycle - 1.0))) + 1;
        var highest = history[0];
        var lowest = history[0];
        for (history[0..lookback_length]) |filtered| {
            highest = @max(highest, filtered);
            lowest = @min(lowest, filtered);
        }
        const denominator = highest - lowest;
        const ratio = if (denominator != 0.0) (history[0] - lowest) / denominator else self.ratio;
        const base = self.cycle.smooth(ratio, self.ratio, self.base1, self.base2);
        if (!math.isFinite(denominator) or !math.isFinite(ratio) or !math.isFinite(base)) return error.ArithmeticOverflow;

        const exponent = 2.0 * 3.0 * (2.0 * (base - 0.5));
        if (!math.isFinite(exponent)) return error.ArithmeticOverflow;
        const value = if (exponent > 700.0) 1.0 else transformed: {
            const exponential = @exp(exponent);
            break :transformed (exponential - 1.0) / (exponential + 1.0);
        };
        // The trigger uses the prior transform even when that bar was still warming up.
        const trigger = 0.9 * self.previous_value;

        self.cycle.commit(sample, candidate);
        self.ratio = ratio;
        self.previous_value = value;
        self.base2 = self.base1;
        self.base1 = base;
        self.count += 1;
        if (self.isPrimed()) self.last_output = .{
            .value = value,
            .trigger = trigger,
            .dominant_cycle = dominant_cycle,
            .lookback_length = @floatFromInt(lookback_length),
        };
        return self.last_output;
    }

    /// Processes one observation, panicking on invalid input or arithmetic.
    pub fn update(self: *InverseFisherAdaptiveStochastic, sample: f64) InverseFisherOutput {
        return self.tryUpdate(sample) catch |err| @panic(@errorName(err));
    }

    /// Describes the oscillator, trigger, and adaptive lengths.
    pub fn getMetadata(self: *const InverseFisherAdaptiveStochastic, out: *Metadata) void {
        const text = self.mnemonic_storage[0..self.mnemonic_len];
        const description = self.description_storage[0..self.description_len];
        const suffix = text["ifast".len..];
        var trigger_storage: [output_metadata.max_mnemonic_len]u8 = undefined;
        var cycle_storage: [output_metadata.max_mnemonic_len]u8 = undefined;
        var lookback_storage: [output_metadata.max_mnemonic_len]u8 = undefined;
        const trigger_text = std.fmt.bufPrint(&trigger_storage, "ifast-trig{s}", .{suffix}) catch unreachable;
        const cycle_text = std.fmt.bufPrint(&cycle_storage, "ifast-dc{s}", .{suffix}) catch unreachable;
        const lookback_text = std.fmt.bufPrint(&lookback_storage, "ifast-lb{s}", .{suffix}) catch unreachable;
        buildMetadata(out, .inverse_fisher_adaptive_stochastic, text, description, &.{
            .{ .mnemonic = text, .description = description },
            .{ .mnemonic = trigger_text, .description = "Delayed inverse Fisher trigger" },
            .{ .mnemonic = cycle_text, .description = "Dominant cycle in bars" },
            .{ .mnemonic = lookback_text, .description = "Stochastic lookback length in bars" },
        });
    }

    fn updateEntity(self: *InverseFisherAdaptiveStochastic, time: i64, sample: f64) OutputArray {
        const result = self.update(sample);
        var values = OutputArray{};
        values.append(.{ .scalar = .{ .time = time, .value = result.value } });
        values.append(.{ .scalar = .{ .time = time, .value = result.trigger } });
        values.append(.{ .scalar = .{ .time = time, .value = result.dominant_cycle } });
        values.append(.{ .scalar = .{ .time = time, .value = result.lookback_length } });
        return values;
    }

    pub fn updateScalar(self: *InverseFisherAdaptiveStochastic, sample: *const Scalar) OutputArray {
        return self.updateEntity(sample.time, sample.value);
    }

    pub fn updateBar(self: *InverseFisherAdaptiveStochastic, sample: *const Bar) OutputArray {
        return self.updateEntity(sample.time, self.bar_func(sample.*));
    }

    pub fn updateQuote(self: *InverseFisherAdaptiveStochastic, sample: *const Quote) OutputArray {
        return self.updateEntity(sample.time, self.quote_func(sample.*));
    }

    pub fn updateTrade(self: *InverseFisherAdaptiveStochastic, sample: *const Trade) OutputArray {
        return self.updateEntity(sample.time, self.trade_func(sample.*));
    }

    pub fn indicator(self: *InverseFisherAdaptiveStochastic) indicator_mod.Indicator {
        return .{ .ptr = @ptrCast(self), .vtable = &vtable };
    }

    const vtable = indicator_mod.Indicator.GenVTable(InverseFisherAdaptiveStochastic);
};

const testing = std.testing;
const fixture = @import("testdata.zig");

fn expectOutput(expected: InverseFisherOutput, actual: InverseFisherOutput) !void {
    const expected_values = [_]f64{ expected.value, expected.trigger, expected.dominant_cycle, expected.lookback_length };
    const actual_values = [_]f64{ actual.value, actual.trigger, actual.dominant_cycle, actual.lookback_length };
    for (expected_values, actual_values, 0..) |target, value, i| {
        if (math.isNan(target)) {
            try testing.expect(math.isNan(value));
        } else if (i == 3) {
            try testing.expectEqual(target, value);
        } else {
            try testing.expectApproxEqAbs(target, value, 1e-13 * @max(1.0, @abs(target)));
        }
    }
}

test "IFAST streams all twelve reference cases including exact adaptive lookbacks" {
    const cases = [_]struct {
        params: InverseFisherAdaptiveStochasticParams,
        value: [252]f64,
        trigger: [252]f64,
        cycle: [252]f64,
        lookback: [252]f64,
    }{
        .{
            .params = .{ .min_period = 10, .max_period = 48, .averaging_length = 3, .highpass_period = 48, .smoothing_period = 10 },
            .value = fixture.expectedP010_P148_A3_HP48_LP10_VALUE(),
            .trigger = fixture.expectedP010_P148_A3_HP48_LP10_TRIGGER(),
            .cycle = fixture.expectedP010_P148_A3_HP48_LP10_DOMINANT_CYCLE(),
            .lookback = fixture.expectedP010_P148_A3_HP48_LP10_LOOKBACK_LENGTH(),
        },
        .{
            .params = .{ .min_period = 10, .max_period = 48, .averaging_length = 0, .highpass_period = 48, .smoothing_period = 10 },
            .value = fixture.expectedP010_P148_A0_HP48_LP10_VALUE(),
            .trigger = fixture.expectedP010_P148_A0_HP48_LP10_TRIGGER(),
            .cycle = fixture.expectedP010_P148_A0_HP48_LP10_DOMINANT_CYCLE(),
            .lookback = fixture.expectedP010_P148_A0_HP48_LP10_LOOKBACK_LENGTH(),
        },
        .{
            .params = .{ .min_period = 10, .max_period = 48, .averaging_length = 2, .highpass_period = 48, .smoothing_period = 10 },
            .value = fixture.expectedP010_P148_A2_HP48_LP10_VALUE(),
            .trigger = fixture.expectedP010_P148_A2_HP48_LP10_TRIGGER(),
            .cycle = fixture.expectedP010_P148_A2_HP48_LP10_DOMINANT_CYCLE(),
            .lookback = fixture.expectedP010_P148_A2_HP48_LP10_LOOKBACK_LENGTH(),
        },
        .{
            .params = .{ .min_period = 10, .max_period = 48, .averaging_length = 5, .highpass_period = 48, .smoothing_period = 10 },
            .value = fixture.expectedP010_P148_A5_HP48_LP10_VALUE(),
            .trigger = fixture.expectedP010_P148_A5_HP48_LP10_TRIGGER(),
            .cycle = fixture.expectedP010_P148_A5_HP48_LP10_DOMINANT_CYCLE(),
            .lookback = fixture.expectedP010_P148_A5_HP48_LP10_LOOKBACK_LENGTH(),
        },
        .{
            .params = .{ .min_period = 10, .max_period = 48, .averaging_length = 20, .highpass_period = 48, .smoothing_period = 10 },
            .value = fixture.expectedP010_P148_A20_HP48_LP10_VALUE(),
            .trigger = fixture.expectedP010_P148_A20_HP48_LP10_TRIGGER(),
            .cycle = fixture.expectedP010_P148_A20_HP48_LP10_DOMINANT_CYCLE(),
            .lookback = fixture.expectedP010_P148_A20_HP48_LP10_LOOKBACK_LENGTH(),
        },
        .{
            .params = .{ .min_period = 10, .max_period = 48, .averaging_length = 100, .highpass_period = 48, .smoothing_period = 10 },
            .value = fixture.expectedP010_P148_A100_HP48_LP10_VALUE(),
            .trigger = fixture.expectedP010_P148_A100_HP48_LP10_TRIGGER(),
            .cycle = fixture.expectedP010_P148_A100_HP48_LP10_DOMINANT_CYCLE(),
            .lookback = fixture.expectedP010_P148_A100_HP48_LP10_LOOKBACK_LENGTH(),
        },
        .{
            .params = .{ .min_period = 10, .max_period = 48, .averaging_length = 3, .highpass_period = 48, .smoothing_period = 10.5 },
            .value = fixture.expectedP010_P148_A3_HP48_LP10_5_VALUE(),
            .trigger = fixture.expectedP010_P148_A3_HP48_LP10_5_TRIGGER(),
            .cycle = fixture.expectedP010_P148_A3_HP48_LP10_5_DOMINANT_CYCLE(),
            .lookback = fixture.expectedP010_P148_A3_HP48_LP10_5_LOOKBACK_LENGTH(),
        },
        .{
            .params = .{ .min_period = 10, .max_period = 48, .averaging_length = 3, .highpass_period = 80, .smoothing_period = 20 },
            .value = fixture.expectedP010_P148_A3_HP80_LP20_VALUE(),
            .trigger = fixture.expectedP010_P148_A3_HP80_LP20_TRIGGER(),
            .cycle = fixture.expectedP010_P148_A3_HP80_LP20_DOMINANT_CYCLE(),
            .lookback = fixture.expectedP010_P148_A3_HP80_LP20_LOOKBACK_LENGTH(),
        },
        .{
            .params = .{ .min_period = 6, .max_period = 24, .averaging_length = 3, .highpass_period = 24, .smoothing_period = 6 },
            .value = fixture.expectedP06_P124_A3_HP24_LP6_VALUE(),
            .trigger = fixture.expectedP06_P124_A3_HP24_LP6_TRIGGER(),
            .cycle = fixture.expectedP06_P124_A3_HP24_LP6_DOMINANT_CYCLE(),
            .lookback = fixture.expectedP06_P124_A3_HP24_LP6_LOOKBACK_LENGTH(),
        },
        .{
            .params = .{ .min_period = 20, .max_period = 20, .averaging_length = 3, .highpass_period = 48, .smoothing_period = 10 },
            .value = fixture.expectedP020_P120_A3_HP48_LP10_VALUE(),
            .trigger = fixture.expectedP020_P120_A3_HP48_LP10_TRIGGER(),
            .cycle = fixture.expectedP020_P120_A3_HP48_LP10_DOMINANT_CYCLE(),
            .lookback = fixture.expectedP020_P120_A3_HP48_LP10_LOOKBACK_LENGTH(),
        },
        .{
            .params = .{ .min_period = 10, .max_period = 48, .averaging_length = 204, .highpass_period = 48, .smoothing_period = 10 },
            .value = fixture.expectedP010_P148_A204_HP48_LP10_VALUE(),
            .trigger = fixture.expectedP010_P148_A204_HP48_LP10_TRIGGER(),
            .cycle = fixture.expectedP010_P148_A204_HP48_LP10_DOMINANT_CYCLE(),
            .lookback = fixture.expectedP010_P148_A204_HP48_LP10_LOOKBACK_LENGTH(),
        },
        .{
            .params = .{ .min_period = 24, .max_period = 60, .averaging_length = 3, .highpass_period = 60, .smoothing_period = 12 },
            .value = fixture.expectedP024_P160_A3_HP60_LP12_VALUE(),
            .trigger = fixture.expectedP024_P160_A3_HP60_LP12_TRIGGER(),
            .cycle = fixture.expectedP024_P160_A3_HP60_LP12_DOMINANT_CYCLE(),
            .lookback = fixture.expectedP024_P160_A3_HP60_LP12_LOOKBACK_LENGTH(),
        },
    };
    const input = fixture.testInput();
    for (&cases, 0..) |*test_case, case_index| {
        var instance = try InverseFisherAdaptiveStochastic.init(testing.allocator, test_case.params);
        defer instance.deinit();
        for (input, 0..) |sample, i| {
            const expected = InverseFisherOutput{
                .value = test_case.value[i],
                .trigger = test_case.trigger[i],
                .dominant_cycle = test_case.cycle[i],
                .lookback_length = test_case.lookback[i],
            };
            expectOutput(expected, instance.update(sample)) catch |err| {
                std.debug.print("IFAST case {d}, bar {d}\n", .{ case_index, i });
                return err;
            };
            try testing.expectEqual(!math.isNan(expected.value), instance.isPrimed());
            try testing.expectEqual(i >= instance.warmupBars(), instance.isPrimed());
        }
        try testing.expectEqual(input.len, instance.samplesSeen());
    }
}

test "IFAST skips missing samples, rejects invalid arithmetic atomically, and replays" {
    var instance = try InverseFisherAdaptiveStochastic.init(testing.allocator, .{});
    defer instance.deinit();
    try testing.expectEqual(50, instance.warmupBars());
    const input = fixture.testInput();
    const values = fixture.expectedP010_P148_A3_HP48_LP10_VALUE();
    const triggers = fixture.expectedP010_P148_A3_HP48_LP10_TRIGGER();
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
            try expectOutput(.{ .value = values[i], .trigger = triggers[i], .dominant_cycle = cycles[i], .lookback_length = lookbacks[i] }, instance.update(sample));
        }
        instance.reset();
        try testing.expect(!instance.isPrimed());
    }
    for (0..51) |_| _ = instance.update(0.0);
    const flat_value = -math.tanh(@as(f64, 3.0));
    try expectOutput(.{ .value = flat_value, .trigger = 0.9 * flat_value, .dominant_cycle = 10.0, .lookback_length = 10.0 }, instance.output());
}

test "IFAST metadata and entity updates use the configured components and timestamps" {
    const cases = [_]struct { params: InverseFisherAdaptiveStochasticParams, suffix: []const u8 }{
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
        var instance = try InverseFisherAdaptiveStochastic.init(testing.allocator, params);
        defer instance.deinit();
        var meta: Metadata = undefined;
        instance.getMetadata(&meta);
        try testing.expectEqual(.inverse_fisher_adaptive_stochastic, meta.identifier);
        try testing.expectEqual(4, meta.outputs_len);
        for ([_][]const u8{ "ifast", "ifast-trig", "ifast-dc", "ifast-lb" }, 0..) |prefix, i| {
            var storage: [80]u8 = undefined;
            const expected = try std.fmt.bufPrint(&storage, "{s}(10, 48, 3, 48, 10.5{s})", .{ prefix, test_case.suffix });
            try testing.expectEqualStrings(expected, meta.outputs_buf[i].mnemonic);
            try testing.expectEqual(.scalar, meta.outputs_buf[i].shape);
            try testing.expectEqual(@as(i32, @intCast(i + 1)), meta.outputs_buf[i].kind);
        }
        try testing.expectEqualStrings(meta.mnemonic, meta.outputs_buf[0].mnemonic);
    }

    var instance = try InverseFisherAdaptiveStochastic.init(testing.allocator, .{
        .bar_component = .open,
        .quote_component = .bid,
        .trade_component = .volume,
    });
    defer instance.deinit();
    var control = try InverseFisherAdaptiveStochastic.init(testing.allocator, .{});
    defer control.deinit();
    const time = 123;
    for (fixture.testInput(), 0..) |sample, i| {
        const result = switch (i % 4) {
            0 => instance.updateBar(&.{ .time = time, .open = sample, .high = sample, .low = -sample, .close = -sample, .volume = 0 }),
            1 => instance.updateQuote(&.{ .time = time, .bid_price = sample, .ask_price = sample + 2, .bid_size = 0, .ask_size = 0 }),
            2 => instance.updateTrade(&.{ .time = time, .price = -sample, .volume = sample }),
            else => instance.updateScalar(&.{ .time = time, .value = sample }),
        };
        try testing.expectEqual(4, result.len);
        for (result.slice()) |item| try testing.expectEqual(time, item.scalar.time);
        try expectOutput(control.update(sample), .{
            .value = result.values[0].scalar.value,
            .trigger = result.values[1].scalar.value,
            .dominant_cycle = result.values[2].scalar.value,
            .lookback_length = result.values[3].scalar.value,
        });
    }
}

test "IFAST matches the default fixture through OHLC bars" {
    var instance = try InverseFisherAdaptiveStochastic.init(testing.allocator, .{});
    defer instance.deinit();
    const open = fixture.testOpen();
    const high = fixture.testHigh();
    const low = fixture.testLow();
    const values = fixture.expectedP010_P148_A3_HP48_LP10_VALUE();
    const triggers = fixture.expectedP010_P148_A3_HP48_LP10_TRIGGER();
    const cycles = fixture.expectedP010_P148_A3_HP48_LP10_DOMINANT_CYCLE();
    const lookbacks = fixture.expectedP010_P148_A3_HP48_LP10_LOOKBACK_LENGTH();
    for (fixture.testInput(), 0..) |close, i| {
        const result = instance.updateBar(&.{ .time = 123, .open = open[i], .high = high[i], .low = low[i], .close = close, .volume = 0 });
        try expectOutput(.{
            .value = values[i],
            .trigger = triggers[i],
            .dominant_cycle = cycles[i],
            .lookback_length = lookbacks[i],
        }, .{
            .value = result.values[0].scalar.value,
            .trigger = result.values[1].scalar.value,
            .dominant_cycle = result.values[2].scalar.value,
            .lookback_length = result.values[3].scalar.value,
        });
    }
}
