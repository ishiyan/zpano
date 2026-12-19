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
const build_metadata = @import("../../core/build_metadata.zig");
const componentTripleMnemonic = @import("../../core/component_triple_mnemonic.zig").componentTripleMnemonic;
const indicator_mod = @import("../../core/indicator.zig");
const LineIndicator = @import("../../core/line_indicator.zig").LineIndicator;
const Metadata = @import("../../core/metadata.zig").Metadata;
const output_metadata = @import("../../core/output_metadata.zig");
const roofing_filter = @import("../roofing_filter/roofing_filter.zig");
const OutputArray = indicator_mod.OutputArray;

pub const Error = roofing_filter.Error || error{ InvalidLength, OutOfMemory };

/// MESA Stochastic output kinds.
pub const MesaStochasticOutput = enum(u8) {
    /// The smoothed stochastic value.
    value = 1,
};

/// Parameters for Ehlers' MESA Stochastic (MESTO).
pub const MesaStochasticParams = struct {
    /// Number of Roofing observations in the window (at least 2).
    length: usize = 20,
    /// Period of both SuperSmoother stages (at least 2).
    shortest_cycle_period: f64 = 10.0,
    /// High-pass period (greater than the shortest period).
    longest_cycle_period: f64 = 48.0,
    /// Input from a bar. Defaults to Close.
    bar_component: ?bar_component.BarComponent = null,
    /// Input from a quote. Defaults to Mid.
    quote_component: ?quote_component.QuoteComponent = null,
    /// Input from a trade. Defaults to Price.
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = MesaStochasticParams;

/// Returns the MESA Stochastic reference defaults.
pub fn defaultParams() MesaStochasticParams {
    return .{};
}

/// Returns the configured indicator mnemonic.
pub fn mnemonic(storage: []u8, params: MesaStochasticParams) Error![]const u8 {
    var triple_storage: [64]u8 = undefined;
    const suffix = componentTripleMnemonic(
        &triple_storage,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    const arguments = .{ params.length, params.shortest_cycle_period, params.longest_cycle_period, suffix };
    return std.fmt.bufPrint(storage, "mesto({d}, {d}, {d}{s})", arguments) catch
        std.fmt.bufPrint(storage, "mesto({d}, {e}, {e}{s})", arguments) catch error.MnemonicTooLong;
}

/// Streams Ehlers' Roofing Filter, rolling stochastic, and final SuperSmoother
/// from Cycle Analytics for Traders, listing 7-4.
pub const MesaStochastic = struct {
    line: LineIndicator,
    roofing: roofing_filter.RoofingFilter,
    allocator: std.mem.Allocator,
    window: []f64,
    write_index: usize = 0,
    window_count: usize = 0,
    normalized_count: usize = 0,
    previous_stochastic: f64 = 0.0,
    output1: f64 = 0.0,
    output2: f64 = 0.0,
    current_value: f64 = math.nan(f64),

    mnemonic_storage: [output_metadata.max_mnemonic_len]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [output_metadata.max_description_len]u8 = undefined,
    description_len: usize = 0,

    /// Creates an indicator with an owned rolling window.
    pub fn init(allocator: std.mem.Allocator, params: MesaStochasticParams) Error!MesaStochastic {
        if (params.length < 2) return error.InvalidLength;

        var self = MesaStochastic{
            .line = LineIndicator.new("", "", params.bar_component, params.quote_component, params.trade_component),
            .roofing = try roofing_filter.RoofingFilter.init(.{
                .shortest_cycle_period = params.shortest_cycle_period,
                .longest_cycle_period = params.longest_cycle_period,
            }),
            .allocator = allocator,
            .window = undefined,
        };
        const text = try mnemonic(&self.mnemonic_storage, params);
        self.mnemonic_len = text.len;
        const description = std.fmt.bufPrint(&self.description_storage, "MESA Stochastic (MESTO) {s}", .{text}) catch
            return error.MnemonicTooLong;
        self.description_len = description.len;
        self.window = try allocator.alloc(f64, params.length);
        @memset(self.window, 0.0);
        return self;
    }

    /// Releases the rolling window.
    pub fn deinit(self: *MesaStochastic) void {
        self.allocator.free(self.window);
    }

    /// Rebinds the owned text slices after moving the indicator.
    pub fn fixSlices(self: *MesaStochastic) void {
        self.line.mnemonic = self.mnemonic_storage[0..self.mnemonic_len];
        self.line.description = self.description_storage[0..self.description_len];
        self.roofing.fixSlices();
    }

    /// Clears the rolling window and all filter histories.
    pub fn reset(self: *MesaStochastic) void {
        self.roofing.reset();
        @memset(self.window, 0.0);
        self.write_index = 0;
        self.window_count = 0;
        self.normalized_count = 0;
        self.previous_stochastic = 0.0;
        self.output1 = 0.0;
        self.output2 = 0.0;
        self.current_value = math.nan(f64);
    }

    /// Returns the number of observations before the first visible output.
    pub fn warmupBars(self: *const MesaStochastic) usize {
        return self.window.len + 5;
    }

    /// Returns the latest visible output, or NaN before priming.
    pub fn value(self: *const MesaStochastic) f64 {
        return self.current_value;
    }

    /// Reports whether the final smoother has processed three observations.
    pub fn isPrimed(self: *const MesaStochastic) bool {
        return self.normalized_count == 3;
    }

    /// Describes the indicator and its scalar output.
    pub fn getMetadata(self: *const MesaStochastic, out: *Metadata) void {
        const text = self.mnemonic_storage[0..self.mnemonic_len];
        const description = self.description_storage[0..self.description_len];
        build_metadata.buildMetadata(out, .mesa_stochastic, text, description, &.{
            .{ .mnemonic = text, .description = description },
        });
    }

    /// Consumes a scalar observation and returns an error for infinite input.
    pub fn tryUpdate(self: *MesaStochastic, sample: f64) Error!f64 {
        const roofing = try self.roofing.tryUpdate(sample);
        if (math.isNan(roofing)) return math.nan(f64);

        const length = self.window.len;
        self.window[self.write_index] = roofing;
        self.write_index = (self.write_index + 1) % length;
        if (self.window_count < length) {
            self.window_count += 1;
            if (self.window_count < length) return math.nan(f64);
        }

        var highest = roofing;
        var lowest = roofing;
        for (self.window) |observation| {
            if (observation > highest) highest = observation;
            if (observation < lowest) lowest = observation;
        }
        const span = highest - lowest;
        const stochastic = if (span != 0.0) (roofing - lowest) / span else 0.5;

        // Both SuperSmoother stages use the same coefficients, with separate histories.
        const output = self.roofing.c1 * (stochastic + self.previous_stochastic) / 2.0 +
            self.roofing.c2 * self.output1 + self.roofing.c3 * self.output2;
        self.previous_stochastic = stochastic;
        self.output2 = self.output1;
        self.output1 = output;
        if (self.normalized_count < 3) {
            self.normalized_count += 1;
            if (self.normalized_count < 3) return math.nan(f64);
        }
        self.current_value = output;
        return output;
    }

    /// Consumes a scalar observation and panics for infinite input.
    pub fn update(self: *MesaStochastic, sample: f64) f64 {
        return self.tryUpdate(sample) catch @panic("MesaStochastic.update: sample must be finite or NaN");
    }

    pub fn updateScalar(self: *MesaStochastic, sample: *const Scalar) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(sample.value));
    }

    pub fn updateBar(self: *MesaStochastic, sample: *const Bar) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(self.line.extractBar(sample)));
    }

    pub fn updateQuote(self: *MesaStochastic, sample: *const Quote) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(self.line.extractQuote(sample)));
    }

    pub fn updateTrade(self: *MesaStochastic, sample: *const Trade) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(self.line.extractTrade(sample)));
    }

    pub fn indicator(self: *MesaStochastic) indicator_mod.Indicator {
        return .{ .ptr = @ptrCast(self), .vtable = &vtable };
    }

    const vtable = indicator_mod.Indicator.GenVTable(MesaStochastic);
};

const testing = std.testing;
const testdata = @import("testdata.zig");

fn expectValue(expected: f64, actual: f64) !void {
    if (math.isNan(expected)) {
        try testing.expect(math.isNan(actual));
    } else {
        try testing.expectApproxEqAbs(expected, actual, 1e-13);
    }
}

test "MesaStochastic matches all twelve reference series including warmup and unclipped overshoot" {
    const cases = [_]struct { params: MesaStochasticParams, expected: [252]f64 }{
        .{ .params = .{ .length = 2 }, .expected = testdata.expectedN2_LP10_HP48() },
        .{ .params = .{ .length = 5 }, .expected = testdata.expectedN5_LP10_HP48() },
        .{ .params = .{ .length = 10 }, .expected = testdata.expectedN10_LP10_HP48() },
        .{ .params = .{ .length = 14 }, .expected = testdata.expectedN14_LP10_HP48() },
        .{ .params = .{}, .expected = testdata.expectedN20_LP10_HP48() },
        .{ .params = .{ .length = 30 }, .expected = testdata.expectedN30_LP10_HP48() },
        .{ .params = .{ .length = 48 }, .expected = testdata.expectedN48_LP10_HP48() },
        .{ .params = .{ .length = 100 }, .expected = testdata.expectedN100_LP10_HP48() },
        .{ .params = .{ .shortest_cycle_period = 5, .longest_cycle_period = 24 }, .expected = testdata.expectedN20_LP5_HP24() },
        .{ .params = .{ .shortest_cycle_period = 10.5 }, .expected = testdata.expectedN20_LP10_5_HP48() },
        .{ .params = .{ .shortest_cycle_period = 20, .longest_cycle_period = 80 }, .expected = testdata.expectedN20_LP20_HP80() },
        .{ .params = .{ .length = 40, .shortest_cycle_period = 40, .longest_cycle_period = 80 }, .expected = testdata.expectedN40_LP40_HP80() },
    };
    const inputs = testdata.testInput();
    var minimum: f64 = 1;
    var maximum: f64 = 0;
    for (cases) |case| {
        var instance = try MesaStochastic.init(testing.allocator, case.params);
        defer instance.deinit();
        const warmup = case.params.length + 5;
        try testing.expectEqual(warmup, instance.warmupBars());
        try testing.expect(!instance.isPrimed());
        try testing.expect(math.isNan(instance.value()));
        for (inputs, case.expected, 0..) |sample, expected, index| {
            const actual = instance.update(sample);
            try expectValue(expected, actual);
            try expectValue(actual, instance.value());
            try testing.expectEqual(index >= warmup, instance.isPrimed());
            if (!math.isNan(actual)) {
                minimum = @min(minimum, actual);
                maximum = @max(maximum, actual);
            }
        }
    }
    try testing.expect(minimum < 0 and maximum > 1);
}

test "MesaStochastic skips NaNs, rejects infinities, and replays after reset" {
    var instance = try MesaStochastic.init(testing.allocator, defaultParams());
    defer instance.deinit();
    const inputs = testdata.testInput();
    const expected = testdata.expectedN20_LP10_HP48();
    for (0..2) |_| {
        try testing.expect(!instance.isPrimed());
        try testing.expect(math.isNan(instance.value()));
        for (inputs, expected) |sample, target| {
            const latest = instance.value();
            const primed = instance.isPrimed();
            try testing.expect(math.isNan(instance.update(math.nan(f64))));
            try testing.expectError(error.InvalidSample, instance.tryUpdate(math.inf(f64)));
            try testing.expectError(error.InvalidSample, instance.tryUpdate(-math.inf(f64)));
            try expectValue(latest, instance.value());
            try testing.expectEqual(primed, instance.isPrimed());
            try expectValue(target, instance.update(sample));
        }
        instance.reset();
    }
}

test "MesaStochastic validates parameters and converges to 0.5 for a flat window" {
    const allocator = testing.allocator;
    try testing.expectError(error.InvalidLength, MesaStochastic.init(allocator, .{ .length = 1 }));
    for ([_]f64{ 1.5, math.nan(f64), math.inf(f64) }) |period| {
        try testing.expectError(error.InvalidShortestPeriod, MesaStochastic.init(allocator, .{ .shortest_cycle_period = period }));
    }
    for ([_]f64{ 10, math.nan(f64), math.inf(f64) }) |period| {
        try testing.expectError(error.InvalidLongestPeriod, MesaStochastic.init(allocator, .{ .longest_cycle_period = period }));
    }
    var instance = try MesaStochastic.init(allocator, defaultParams());
    defer instance.deinit();
    for (0..252) |_| _ = instance.update(-7.0);
    try expectValue(0.5, instance.value());
}

test "MesaStochastic renders very large periods with compact mnemonics" {
    var instance = try MesaStochastic.init(testing.allocator, .{
        .shortest_cycle_period = 1e200,
        .longest_cycle_period = 1e300,
    });
    defer instance.deinit();
    instance.fixSlices();
    var metadata: Metadata = undefined;
    instance.getMetadata(&metadata);
    try testing.expectEqualStrings("mesto(20, 1e200, 1e300)", metadata.mnemonic);
    try testing.expectEqualStrings("roof2hp(1e200, 1e300)", instance.roofing.line.mnemonic);
}

test "MesaStochastic publishes scalar metadata and component mnemonics" {
    const Shape = @import("../../core/outputs/shape.zig").Shape;
    const cases = [_]struct { params: MesaStochasticParams, suffix: []const u8 }{
        .{ .params = .{}, .suffix = "" },
        .{ .params = .{ .bar_component = .open }, .suffix = ", o" },
        .{ .params = .{ .quote_component = .bid }, .suffix = ", b" },
        .{ .params = .{ .trade_component = .volume }, .suffix = ", v" },
        .{ .params = .{ .bar_component = .open, .quote_component = .bid }, .suffix = ", o, b" },
        .{ .params = .{ .bar_component = .open, .trade_component = .volume }, .suffix = ", o, v" },
        .{ .params = .{ .quote_component = .bid, .trade_component = .volume }, .suffix = ", b, v" },
    };
    for (cases) |case| {
        var params = case.params;
        params.shortest_cycle_period = 10.5;
        var instance = try MesaStochastic.init(testing.allocator, params);
        defer instance.deinit();
        instance.fixSlices();
        var metadata: Metadata = undefined;
        instance.getMetadata(&metadata);
        var expected_storage: [64]u8 = undefined;
        const expected = try std.fmt.bufPrint(&expected_storage, "mesto(20, 10.5, 48{s})", .{case.suffix});
        var description_storage: [128]u8 = undefined;
        const description = try std.fmt.bufPrint(&description_storage, "MESA Stochastic (MESTO) {s}", .{expected});
        var mnemonic_storage: [64]u8 = undefined;
        try testing.expectEqualStrings(expected, try mnemonic(&mnemonic_storage, params));
        try testing.expectEqual(.mesa_stochastic, metadata.identifier);
        try testing.expectEqualStrings(expected, metadata.mnemonic);
        try testing.expectEqualStrings(description, metadata.description);
        try testing.expectEqual(@as(usize, 1), metadata.outputs_len);
        try testing.expectEqual(@backingInt(MesaStochasticOutput.value), metadata.outputs_buf[0].kind);
        try testing.expectEqual(Shape.scalar, metadata.outputs_buf[0].shape);
        try testing.expectEqualStrings(expected, metadata.outputs_buf[0].mnemonic);
    }
}

test "MesaStochastic routes entity components and timestamps" {
    const allocator = testing.allocator;
    const params = MesaStochasticParams{ .bar_component = .open, .quote_component = .bid, .trade_component = .volume };
    var reference = try MesaStochastic.init(allocator, params);
    defer reference.deinit();
    var bar_instance = try MesaStochastic.init(allocator, params);
    defer bar_instance.deinit();
    var quote_instance = try MesaStochastic.init(allocator, params);
    defer quote_instance.deinit();
    var trade_instance = try MesaStochastic.init(allocator, params);
    defer trade_instance.deinit();

    const closes = testdata.testInput();
    const opens = testdata.testOpen();
    const highs = testdata.testHigh();
    const lows = testdata.testLow();
    for (closes, opens, highs, lows, 0..) |close, open, high, low, index| {
        const time: i64 = @intCast(1000 + index);
        const target = reference.updateScalar(&.{ .time = time, .value = open }).values[0].scalar.value;
        const outputs = [_]OutputArray{
            bar_instance.updateBar(&.{ .time = time, .open = open, .high = high, .low = low, .close = close, .volume = 1000 }),
            quote_instance.updateQuote(&.{ .time = time, .bid_price = open, .ask_price = high, .bid_size = 1, .ask_size = 1 }),
            trade_instance.updateTrade(&.{ .time = time, .price = close, .volume = open }),
        };
        for (outputs) |output| {
            try testing.expectEqual(@as(usize, 1), output.len);
            try testing.expectEqual(time, output.values[0].scalar.time);
            try expectValue(target, output.values[0].scalar.value);
        }
    }
}
