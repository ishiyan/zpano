//! Ehlers' RSI with Noise Elimination Technology (TASC, December 2020).

const std = @import("std");
const entities = @import("entities");
const build_metadata = @import("../../core/build_metadata.zig");
const component_triple_mnemonic = @import("../../core/component_triple_mnemonic.zig").componentTripleMnemonic;
const indicator_mod = @import("../../core/indicator.zig");
const Metadata = @import("../../core/metadata.zig").Metadata;

const math = std.math;
const Indicator = indicator_mod.Indicator;
const OutputArray = indicator_mod.OutputArray;
const bar_component = entities.bar_component;
const quote_component = entities.quote_component;
const trade_component = entities.trade_component;

/// Parameters for Ehlers' RSI with Noise Elimination Technology.
pub const RsiNetParams = struct {
    /// Number of consecutive price changes, at least one.
    rsi_length: usize = 14,
    /// Number of valid MyRSIs ranked against time, from 2 through 100.
    net_length: usize = 14,
    /// Bar component, defaulting to Close.
    bar_component: ?bar_component.BarComponent = null,
    /// Quote component, defaulting to Mid.
    quote_component: ?quote_component.QuoteComponent = null,
    /// Trade component, defaulting to Price.
    trade_component: ?trade_component.TradeComponent = null,
};

/// Describes the RSI NET outputs in display order.
pub const RsiNetOutput = enum(u8) {
    /// Unsmoothed normalized gain/loss imbalance.
    myrsi = 1,
    /// Kendall tau-a of recent MyRSI values against time.
    net = 2,
};

/// The two RSI NET values, each NaN until its window is ready.
pub const RsiNetValues = struct {
    myrsi: f64 = math.nan(f64),
    net: f64 = math.nan(f64),
};

pub const Error = std.mem.Allocator.Error || error{
    InvalidRsiLength,
    InvalidNetLength,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
};

/// Returns the configured RSI NET mnemonic in the provided storage.
pub fn mnemonic(storage: []u8, params: RsiNetParams) Error![]const u8 {
    var suffix_buffer: [64]u8 = undefined;
    const suffix = component_triple_mnemonic(
        &suffix_buffer,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    return std.fmt.bufPrint(storage, "rsin({d}, {d}{s})", .{ params.rsi_length, params.net_length, suffix }) catch error.MnemonicTooLong;
}

fn previousIndex(index: usize, length: usize) usize {
    return if (index == 0) length - 1 else index - 1;
}

/// Ranks recent unsmoothed relative strength values against time.
pub const RsiNet = struct {
    allocator: std.mem.Allocator,
    bar_func: bar_component.BarFunc,
    quote_func: quote_component.QuoteFunc,
    trade_func: trade_component.TradeFunc,
    mnemonic_storage: [64]u8 = undefined,
    description_storage: [128]u8 = undefined,
    mnemonic_len: usize = 0,
    description_len: usize = 0,
    prices: std.ArrayList(f64) = .empty,
    rsi_history: []f64,
    rsi_length: usize,
    denominator: f64,
    rsi_count: usize = 0,
    next_price_index: usize = 0,
    next_rsi_index: usize = 0,
    last_values: RsiNetValues = .{},

    /// Creates an RSI NET instance using the supplied parameters.
    pub fn init(allocator: std.mem.Allocator, params: RsiNetParams) Error!RsiNet {
        if (params.net_length < 2 or params.net_length > 100) return error.InvalidNetLength;
        if (params.rsi_length == 0 or params.rsi_length > math.maxInt(usize) - (params.net_length - 1)) {
            return error.InvalidRsiLength;
        }

        const rsi_history = try allocator.alloc(f64, params.net_length);
        errdefer allocator.free(rsi_history);

        var subject: RsiNet = .{
            .allocator = allocator,
            .bar_func = bar_component.componentValue(params.bar_component orelse bar_component.default_bar_component),
            .quote_func = quote_component.componentValue(params.quote_component orelse quote_component.default_quote_component),
            .trade_func = trade_component.componentValue(params.trade_component orelse trade_component.default_trade_component),
            .rsi_history = rsi_history,
            .rsi_length = params.rsi_length,
            .denominator = @floatFromInt(params.net_length * (params.net_length - 1) / 2),
        };
        const label = try mnemonic(&subject.mnemonic_storage, params);
        subject.mnemonic_len = label.len;
        subject.description_len = (std.fmt.bufPrint(
            &subject.description_storage,
            "RSI with Noise Elimination Technology (RSIN) {s}",
            .{label},
        ) catch return error.MnemonicTooLong).len;
        return subject;
    }

    /// Frees the two history buffers.
    pub fn deinit(self: *RsiNet) void {
        self.prices.deinit(self.allocator);
        self.allocator.free(self.rsi_history);
    }

    /// Metadata slices are obtained from the buffers at their current address.
    pub fn fixSlices(self: *RsiNet) void {
        _ = self;
    }

    /// Returns the configured number of consecutive price changes.
    pub fn rsiLength(self: *const RsiNet) usize {
        return self.rsi_length;
    }

    /// Returns the configured number of MyRSI values to rank.
    pub fn netLength(self: *const RsiNet) usize {
        return self.rsi_history.len;
    }

    /// Returns the number of samples preceding the first MyRSI value.
    pub fn rsiWarmupBars(self: *const RsiNet) usize {
        return self.rsiLength();
    }

    /// Returns the number of samples preceding the first NET value.
    pub fn netWarmupBars(self: *const RsiNet) usize {
        return self.rsiLength() + (self.netLength() - 1);
    }

    /// Returns the number of samples preceding full priming.
    pub fn warmupBars(self: *const RsiNet) usize {
        return self.netWarmupBars();
    }

    /// Reports whether a complete NET window has been accepted.
    pub fn isPrimed(self: *const RsiNet) bool {
        return self.rsi_count == self.netLength();
    }

    /// Returns the latest MyRSI value.
    pub fn myrsi(self: *const RsiNet) f64 {
        return self.last_values.myrsi;
    }

    /// Returns the latest NET value.
    pub fn net(self: *const RsiNet) f64 {
        return self.last_values.net;
    }

    /// Discards accepted observations and restores the MyRSI seed.
    pub fn reset(self: *RsiNet) void {
        self.prices.clearRetainingCapacity();
        self.rsi_count = 0;
        self.next_price_index = 0;
        self.next_rsi_index = 0;
        self.last_values = .{};
    }

    fn calculateMyrsi(self: *const RsiNet, sample: f64) Error!f64 {
        var gains: f64 = 0.0;
        var losses: f64 = 0.0;
        var newer = sample;
        var index = self.next_price_index;
        for (0..self.rsiLength()) |_| {
            index = previousIndex(index, self.rsiLength());
            const older = self.prices.items[index];
            const difference = newer - older;
            if (!math.isFinite(difference)) return error.NumericOverflow;
            // Preserve the source's left association and newest-to-oldest order.
            if (difference > 0.0) {
                gains = (gains + newer) - older;
            } else if (difference < 0.0) {
                losses = (losses + older) - newer;
            }
            newer = older;
        }

        const movement = gains + losses;
        const imbalance = gains - losses;
        if (!math.isFinite(movement) or !math.isFinite(imbalance)) return error.NumericOverflow;
        if (movement == 0.0) return if (self.rsi_count == 0) 0.0 else self.myrsi();
        const result = imbalance / movement;
        if (!math.isFinite(result)) return error.NumericOverflow;
        return result;
    }

    fn calculateNet(self: *const RsiNet, myrsi_value: f64) Error!f64 {
        var numerator: i32 = 0;
        var older_index = self.next_rsi_index;
        // The candidate is at lag zero. Subtracting the sign of older minus
        // newer counts rising pairs positively and exact ties as zero.
        for (1..self.netLength()) |i| {
            older_index = previousIndex(older_index, self.netLength());
            const older = self.rsi_history[older_index];
            var newer = myrsi_value;
            var newer_index = self.next_rsi_index;
            for (0..i) |_| {
                const difference = older - newer;
                if (!math.isFinite(difference)) return error.NumericOverflow;
                if (difference > 0.0) {
                    numerator -= 1;
                } else if (difference < 0.0) {
                    numerator += 1;
                }
                newer_index = previousIndex(newer_index, self.netLength());
                newer = self.rsi_history[newer_index];
            }
        }
        return @as(f64, @floatFromInt(numerator)) / self.denominator;
    }

    /// Processes one sample without committing a failed update.
    pub fn tryUpdate(self: *RsiNet, sample: f64) Error!RsiNetValues {
        if (!math.isFinite(sample)) return error.InvalidSample;

        var values: RsiNetValues = .{};
        if (self.prices.items.len == self.rsiLength()) {
            values.myrsi = try self.calculateMyrsi(sample);
            if (self.rsi_count >= self.netLength() - 1) {
                values.net = try self.calculateNet(values.myrsi);
            }
            self.rsi_history[self.next_rsi_index] = values.myrsi;
            self.next_rsi_index = (self.next_rsi_index + 1) % self.netLength();
            self.rsi_count = @min(self.rsi_count + 1, self.netLength());
            self.prices.items[self.next_price_index] = sample;
            self.next_price_index = (self.next_price_index + 1) % self.rsiLength();
        } else {
            try self.prices.append(self.allocator, sample);
        }

        self.last_values = values;
        return values;
    }

    /// Processes one sample and panics on invalid input or arithmetic overflow.
    pub fn update(self: *RsiNet, sample: f64) RsiNetValues {
        return self.tryUpdate(sample) catch |err| @panic(@errorName(err));
    }

    /// Describes the MyRSI and NET scalar outputs.
    pub fn getMetadata(self: *const RsiNet, out: *Metadata) void {
        const label = self.mnemonic_storage[0..self.mnemonic_len];
        const description = self.description_storage[0..self.description_len];
        var myrsi_label: [70]u8 = undefined;
        var net_label: [68]u8 = undefined;
        var myrsi_description: [134]u8 = undefined;
        var net_description: [132]u8 = undefined;
        build_metadata.buildMetadata(out, .rsi_net, label, description, &.{
            .{
                .mnemonic = std.fmt.bufPrint(&myrsi_label, "{s} myrsi", .{label}) catch unreachable,
                .description = std.fmt.bufPrint(&myrsi_description, "{s} MyRSI", .{description}) catch unreachable,
            },
            .{
                .mnemonic = std.fmt.bufPrint(&net_label, "{s} net", .{label}) catch unreachable,
                .description = std.fmt.bufPrint(&net_description, "{s} NET", .{description}) catch unreachable,
            },
        });
    }

    fn updateSample(self: *RsiNet, time: i64, sample: f64) OutputArray {
        const values = self.update(sample);
        var outputs: OutputArray = .{};
        outputs.append(.{ .scalar = .{ .time = time, .value = values.myrsi } });
        outputs.append(.{ .scalar = .{ .time = time, .value = values.net } });
        return outputs;
    }

    /// Processes the next scalar sample.
    pub fn updateScalar(self: *RsiNet, sample: *const entities.Scalar) OutputArray {
        return self.updateSample(sample.time, sample.value);
    }

    /// Processes the configured component of the next bar.
    pub fn updateBar(self: *RsiNet, sample: *const entities.Bar) OutputArray {
        return self.updateSample(sample.time, self.bar_func(sample.*));
    }

    /// Processes the configured component of the next quote.
    pub fn updateQuote(self: *RsiNet, sample: *const entities.Quote) OutputArray {
        return self.updateSample(sample.time, self.quote_func(sample.*));
    }

    /// Processes the configured component of the next trade.
    pub fn updateTrade(self: *RsiNet, sample: *const entities.Trade) OutputArray {
        return self.updateSample(sample.time, self.trade_func(sample.*));
    }

    const vtable = Indicator.GenVTable(RsiNet);

    pub fn indicator(self: *RsiNet) Indicator {
        return .{ .ptr = self, .vtable = &vtable };
    }
};

const testing = std.testing;
const testdata = @import("testdata.zig");

fn compare(actual: f64, expected: f64) !void {
    if (math.isNan(expected)) {
        try testing.expect(math.isNan(actual));
    } else {
        try testing.expectApproxEqAbs(expected, actual, 1e-13);
    }
}

test "RSIN matches both outputs for all reference windows" {
    const input = testdata.testInput();
    const cases = [_]struct { rsi_length: usize, net_length: usize, myrsi: *const fn () [252]f64, net: *const fn () [252]f64 }{
        .{ .rsi_length = 14, .net_length = 14, .myrsi = testdata.expectedR14_N14_MYRSI, .net = testdata.expectedR14_N14_NET },
        .{ .rsi_length = 1, .net_length = 2, .myrsi = testdata.expectedR1_N2_MYRSI, .net = testdata.expectedR1_N2_NET },
        .{ .rsi_length = 2, .net_length = 2, .myrsi = testdata.expectedR2_N2_MYRSI, .net = testdata.expectedR2_N2_NET },
        .{ .rsi_length = 3, .net_length = 3, .myrsi = testdata.expectedR3_N3_MYRSI, .net = testdata.expectedR3_N3_NET },
        .{ .rsi_length = 5, .net_length = 5, .myrsi = testdata.expectedR5_N5_MYRSI, .net = testdata.expectedR5_N5_NET },
        .{ .rsi_length = 7, .net_length = 7, .myrsi = testdata.expectedR7_N7_MYRSI, .net = testdata.expectedR7_N7_NET },
        .{ .rsi_length = 10, .net_length = 10, .myrsi = testdata.expectedR10_N10_MYRSI, .net = testdata.expectedR10_N10_NET },
        .{ .rsi_length = 20, .net_length = 20, .myrsi = testdata.expectedR20_N20_MYRSI, .net = testdata.expectedR20_N20_NET },
        .{ .rsi_length = 30, .net_length = 30, .myrsi = testdata.expectedR30_N30_MYRSI, .net = testdata.expectedR30_N30_NET },
        .{ .rsi_length = 14, .net_length = 2, .myrsi = testdata.expectedR14_N2_MYRSI, .net = testdata.expectedR14_N2_NET },
        .{ .rsi_length = 14, .net_length = 5, .myrsi = testdata.expectedR14_N5_MYRSI, .net = testdata.expectedR14_N5_NET },
        .{ .rsi_length = 14, .net_length = 30, .myrsi = testdata.expectedR14_N30_MYRSI, .net = testdata.expectedR14_N30_NET },
        .{ .rsi_length = 14, .net_length = 100, .myrsi = testdata.expectedR14_N100_MYRSI, .net = testdata.expectedR14_N100_NET },
        .{ .rsi_length = 1, .net_length = 14, .myrsi = testdata.expectedR1_N14_MYRSI, .net = testdata.expectedR1_N14_NET },
        .{ .rsi_length = 5, .net_length = 14, .myrsi = testdata.expectedR5_N14_MYRSI, .net = testdata.expectedR5_N14_NET },
        .{ .rsi_length = 30, .net_length = 14, .myrsi = testdata.expectedR30_N14_MYRSI, .net = testdata.expectedR30_N14_NET },
        .{ .rsi_length = 100, .net_length = 100, .myrsi = testdata.expectedR100_N100_MYRSI, .net = testdata.expectedR100_N100_NET },
        .{ .rsi_length = 251, .net_length = 2, .myrsi = testdata.expectedR251_N2_MYRSI, .net = testdata.expectedR251_N2_NET },
        .{ .rsi_length = 252, .net_length = 14, .myrsi = testdata.expectedR252_N14_MYRSI, .net = testdata.expectedR252_N14_NET },
        .{ .rsi_length = 152, .net_length = 100, .myrsi = testdata.expectedR152_N100_MYRSI, .net = testdata.expectedR152_N100_NET },
    };
    for (cases) |case| {
        var subject = try RsiNet.init(testing.allocator, .{ .rsi_length = case.rsi_length, .net_length = case.net_length });
        defer subject.deinit();
        const warmup = case.rsi_length + case.net_length - 1;
        try testing.expectEqual(case.rsi_length, subject.rsiWarmupBars());
        try testing.expectEqual(warmup, subject.netWarmupBars());
        try testing.expectEqual(warmup, subject.warmupBars());
        for (input, case.myrsi(), case.net(), 0..) |sample, myrsi, net, i| {
            const values = subject.update(sample);
            try compare(values.myrsi, myrsi);
            try compare(values.net, net);
            try compare(subject.myrsi(), myrsi);
            try compare(subject.net(), net);
            try testing.expectEqual(i >= warmup, subject.isPrimed());
        }
    }
}

test "RSIN retains MyRSI on flats and replays after reset" {
    var subject = try RsiNet.init(testing.allocator, .{ .rsi_length = 1, .net_length = 3 });
    defer subject.deinit();
    for ([_]f64{ 0, 1, 0, 1 }) |sample| _ = subject.update(sample);
    try testing.expectEqual(RsiNetValues{ .myrsi = 1, .net = 2.0 / 3.0 }, subject.update(2));
    try testing.expectEqual(RsiNetValues{ .myrsi = 1, .net = 0 }, subject.update(2));
    subject.reset();
    try testing.expect(!subject.isPrimed());
    try testing.expect(math.isNan(subject.myrsi()));
    try testing.expect(math.isNan(subject.net()));
    for (0..3) |_| _ = subject.update(-1);
    try testing.expectEqual(RsiNetValues{ .myrsi = 0, .net = 0 }, subject.update(-1));
    try testing.expect(subject.isPrimed());

    var replay = try RsiNet.init(testing.allocator, .{});
    defer replay.deinit();
    const input = testdata.testInput();
    var first: [input.len]RsiNetValues = undefined;
    for (input, &first) |sample, *expected| expected.* = replay.update(sample);
    replay.reset();
    for (input, first) |sample, expected| {
        const values = replay.update(sample);
        try compare(values.myrsi, expected.myrsi);
        try compare(values.net, expected.net);
    }
}

test "RSIN accepts a short stream with a very long RSI window" {
    var subject = try RsiNet.init(testing.allocator, .{ .rsi_length = 1 << 30, .net_length = 2 });
    defer subject.deinit();
    try testing.expectEqual((1 << 30) + 1, subject.warmupBars());
    for (testdata.testInput()) |sample| {
        const values = subject.update(sample);
        try testing.expect(math.isNan(values.myrsi) and math.isNan(values.net));
    }
    try testing.expect(!subject.isPrimed());
}

test "RSIN distinguishes near ties and preserves source arithmetic order" {
    var near_tie = try RsiNet.init(testing.allocator, .{ .rsi_length = 2, .net_length = 2 });
    defer near_tie.deinit();
    for ([_]f64{ 0, 1, 0 }) |sample| _ = near_tie.update(sample);
    try testing.expectEqual(1.0, near_tie.update(1 + 1e-14).net);

    var subject = try RsiNet.init(testing.allocator, .{ .rsi_length = 3, .net_length = 2 });
    defer subject.deinit();
    for ([_]f64{ 9007199254740992, 1, 9007199254740992 }) |sample| _ = subject.update(sample);
    try testing.expectEqual(5.551115123125783e-17, subject.update(9007199254740994).myrsi);
    try testing.expectEqual(RsiNetValues{ .myrsi = 0, .net = -1 }, subject.update(1));
}

test "RSIN rejects nonfinite and overflowing updates without changing state" {
    var subject = try RsiNet.init(testing.allocator, .{ .rsi_length = 1, .net_length = 2 });
    defer subject.deinit();
    for ([_]f64{ 0, 1, -1e308 }) |sample| _ = subject.update(sample);
    for ([_]f64{ math.nan(f64), math.inf(f64), -math.inf(f64) }) |sample| {
        try testing.expectError(error.InvalidSample, subject.tryUpdate(sample));
    }
    try testing.expectError(error.NumericOverflow, subject.tryUpdate(1e308));
    try testing.expectEqual(-1.0, subject.myrsi());
    try testing.expectEqual(-1.0, subject.net());
    try testing.expect(subject.isPrimed());
    try testing.expectEqual(RsiNetValues{ .myrsi = -1, .net = 0 }, subject.update(-1e308));

    var warmup = try RsiNet.init(testing.allocator, .{ .rsi_length = 3, .net_length = 2 });
    defer warmup.deinit();
    for ([_]f64{ 8e307, 1.6e308, 9e307 }) |sample| _ = warmup.update(sample);
    try testing.expectError(error.NumericOverflow, warmup.tryUpdate(1.6e308));
    try testing.expect(math.isNan(warmup.myrsi()));
    try testing.expect(math.isFinite(warmup.update(9e307).myrsi));
}

fn checkOutputs(result: OutputArray, time: i64, expected: RsiNetValues) !void {
    try testing.expectEqual(2, result.len);
    try testing.expectEqual(time, result.values[0].scalar.time);
    try testing.expectEqual(time, result.values[1].scalar.time);
    try compare(result.values[0].scalar.value, expected.myrsi);
    try compare(result.values[1].scalar.value, expected.net);
}

test "RSIN routes bar fixtures and configured inputs with timestamps" {
    var subject = try RsiNet.init(testing.allocator, .{});
    defer subject.deinit();
    const input = testdata.testInput();
    const opens = testdata.testOpen();
    const highs = testdata.testHigh();
    const lows = testdata.testLow();
    const myrsis = testdata.expectedR14_N14_MYRSI();
    const nets = testdata.expectedR14_N14_NET();
    for (input, opens, highs, lows, myrsis, nets, 0..) |close, open, high, low, myrsi, net, i| {
        const time: i64 = @intCast(i);
        const result = subject.updateBar(&.{ .time = time, .open = open, .high = high, .low = low, .close = close, .volume = 0 });
        try checkOutputs(result, time, .{ .myrsi = myrsi, .net = net });
    }

    var configured = try RsiNet.init(testing.allocator, .{
        .rsi_length = 1,
        .net_length = 2,
        .bar_component = .open,
        .quote_component = .bid,
        .trade_component = .volume,
    });
    defer configured.deinit();
    const indicator_value = configured.indicator();
    const time: i64 = 10;
    try checkOutputs(indicator_value.updateScalar(&.{ .time = time, .value = 1 }), time, .{});
    try checkOutputs(indicator_value.updateBar(&.{ .time = time, .open = 2, .high = 0, .low = 0, .close = 0, .volume = 0 }), time, .{ .myrsi = 1 });
    try checkOutputs(indicator_value.updateQuote(&.{ .time = time, .bid_price = 1, .ask_price = 100, .bid_size = 0, .ask_size = 0 }), time, .{ .myrsi = -1, .net = -1 });
    try checkOutputs(indicator_value.updateTrade(&.{ .time = time, .price = 0, .volume = 2 }), time, .{ .myrsi = 1, .net = 1 });
}

test "RSIN metadata carries the component mnemonic and both scalar outputs" {
    for ([_]struct { params: RsiNetParams, expected: []const u8 }{
        .{ .params = .{}, .expected = "rsin(14, 14)" },
        .{ .params = .{ .bar_component = .open }, .expected = "rsin(14, 14, o)" },
        .{ .params = .{ .quote_component = .bid }, .expected = "rsin(14, 14, b)" },
        .{ .params = .{ .trade_component = .volume }, .expected = "rsin(14, 14, v)" },
        .{ .params = .{ .bar_component = .open, .quote_component = .bid }, .expected = "rsin(14, 14, o, b)" },
        .{ .params = .{ .bar_component = .open, .trade_component = .volume }, .expected = "rsin(14, 14, o, v)" },
        .{ .params = .{ .quote_component = .bid, .trade_component = .volume }, .expected = "rsin(14, 14, b, v)" },
    }) |case| {
        var subject = try RsiNet.init(testing.allocator, case.params);
        defer subject.deinit();
        var metadata: Metadata = undefined;
        subject.getMetadata(&metadata);
        try testing.expectEqual(.rsi_net, metadata.identifier);
        try testing.expectEqualStrings(case.expected, metadata.mnemonic);
        try testing.expectEqual(2, metadata.outputs_len);
        for ([_]RsiNetOutput{ .myrsi, .net }, 0..) |kind, i| {
            const output = metadata.outputs_buf[i];
            var storage: [70]u8 = undefined;
            const expected = try std.fmt.bufPrint(&storage, "{s} {s}", .{ case.expected, @tagName(kind) });
            try testing.expectEqualStrings(expected, output.mnemonic);
            try testing.expectEqual(.scalar, output.shape);
            try testing.expectEqual(@backingInt(kind), output.kind);
        }
    }
}
