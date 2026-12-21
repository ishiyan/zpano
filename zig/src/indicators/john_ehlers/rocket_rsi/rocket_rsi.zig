//! John F. Ehlers' Rocket RSI (TASC, May 2018).

const std = @import("std");
const entities = @import("entities");
const buildMetadata = @import("../../core/build_metadata.zig").buildMetadata;
const componentTripleMnemonic = @import("../../core/component_triple_mnemonic.zig").componentTripleMnemonic;
const indicator_mod = @import("../../core/indicator.zig");
const LineIndicator = @import("../../core/line_indicator.zig").LineIndicator;
const Metadata = @import("../../core/metadata.zig").Metadata;

const math = std.math;
const Indicator = indicator_mod.Indicator;
const OutputArray = indicator_mod.OutputArray;
const bar_component = entities.bar_component;
const quote_component = entities.quote_component;
const trade_component = entities.trade_component;
const ratio_limit = 0.999;

/// Parameters for Ehlers' Rocket RSI.
pub const RocketRsiParams = struct {
    /// Real SuperSmoother period, at least three.
    smooth_length: f64 = 8.0,
    /// Number of filtered changes, at least one. Momentum uses this length minus one.
    rsi_length: usize = 10,
    /// Bar component, defaulting to Close.
    bar_component: ?bar_component.BarComponent = null,
    /// Quote component, defaulting to Mid.
    quote_component: ?quote_component.QuoteComponent = null,
    /// Trade component, defaulting to Price.
    trade_component: ?trade_component.TradeComponent = null,
};

/// Describes the Rocket RSI output.
pub const RocketRsiOutput = enum(u8) {
    /// The Fisher-transformed gain/loss ratio of smoothed momentum.
    value = 1,
};

pub const Error = std.mem.Allocator.Error || error{
    InvalidSmoothLength,
    InvalidRsiLength,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
};

/// Returns the configured Rocket RSI mnemonic in the provided storage.
pub fn mnemonic(storage: []u8, params: RocketRsiParams) Error![]const u8 {
    var suffix_buffer: [64]u8 = undefined;
    const suffix = componentTripleMnemonic(
        &suffix_buffer,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    return std.fmt.bufPrint(storage, "rorsi({d}, {d}{s})", .{
        params.smooth_length, params.rsi_length, suffix,
    }) catch error.MnemonicTooLong;
}

/// Fisher-transforms the centered RSI of SuperSmoother-filtered momentum.
pub const RocketRsi = struct {
    allocator: std.mem.Allocator,
    line: LineIndicator,
    smooth_length: f64,
    c1: f64,
    c2: f64,
    c3: f64,
    prices: []f64,
    filtered_history: []f64,
    price_count: usize = 0,
    price_index: usize = 0,
    previous_momentum: ?f64 = null,
    previous_filtered: f64 = 0.0,
    older_filtered: f64 = 0.0,
    filtered_count: usize = 0,
    filtered_index: usize = 0,
    ratio: f64 = 0.0,
    last_output: f64 = math.nan(f64),
    mnemonic_storage: [64]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [128]u8 = undefined,
    description_len: usize = 0,

    pub fn init(allocator: std.mem.Allocator, params: RocketRsiParams) Error!RocketRsi {
        if (!math.isFinite(params.smooth_length) or params.smooth_length < 3.0) return error.InvalidSmoothLength;
        const length = params.rsi_length;
        if (length == 0 or length > math.maxInt(usize) / @sizeOf(f64)) return error.InvalidRsiLength;

        const angle = (@sqrt(@as(f64, 2.0)) * @as(f64, math.pi)) / params.smooth_length;
        const pole = @exp(-angle);
        const c2 = 2.0 * pole * @cos(angle);
        const c3 = -pole * pole;
        const c1 = 1.0 - c2 - c3;
        if (!(0.0 < pole and pole < 1.0 and c1 > 0.0)) return error.InvalidSmoothLength;

        const prices = try allocator.alloc(f64, length - 1);
        errdefer allocator.free(prices);
        const filtered_history = try allocator.alloc(f64, length);
        errdefer allocator.free(filtered_history);

        var instance: RocketRsi = .{
            .allocator = allocator,
            .line = LineIndicator.new("", "", params.bar_component, params.quote_component, params.trade_component),
            .smooth_length = params.smooth_length,
            .c1 = c1,
            .c2 = c2,
            .c3 = c3,
            .prices = prices,
            .filtered_history = filtered_history,
        };
        const label = try mnemonic(&instance.mnemonic_storage, params);
        instance.mnemonic_len = label.len;
        instance.description_len = (std.fmt.bufPrint(
            &instance.description_storage,
            "Rocket RSI (RORSI) {s}",
            .{label},
        ) catch return error.MnemonicTooLong).len;
        return instance;
    }

    pub fn deinit(self: *RocketRsi) void {
        self.allocator.free(self.prices);
        self.allocator.free(self.filtered_history);
    }

    /// Rebinds the line's string slices after moving this indicator.
    pub fn fixSlices(self: *RocketRsi) void {
        self.line.mnemonic = self.mnemonic_storage[0..self.mnemonic_len];
        self.line.description = self.description_storage[0..self.description_len];
    }

    pub fn smoothLength(self: *const RocketRsi) f64 {
        return self.smooth_length;
    }

    pub fn rsiLength(self: *const RocketRsi) usize {
        return self.filtered_history.len;
    }

    pub fn warmupBars(self: *const RocketRsi) usize {
        return 2 * self.rsiLength();
    }

    pub fn isPrimed(self: *const RocketRsi) bool {
        return !math.isNan(self.last_output);
    }

    pub fn value(self: *const RocketRsi) f64 {
        return self.last_output;
    }

    /// Discards accepted history and restores the initial filter and ratio seeds.
    pub fn reset(self: *RocketRsi) void {
        self.price_count = 0;
        self.price_index = 0;
        self.previous_momentum = null;
        self.previous_filtered = 0.0;
        self.older_filtered = 0.0;
        self.filtered_count = 0;
        self.filtered_index = 0;
        self.ratio = 0.0;
        self.last_output = math.nan(f64);
    }

    /// Processes one sample and rejects invalid input or overflow without changing state.
    pub fn tryUpdate(self: *RocketRsi, sample: f64) Error!f64 {
        if (!math.isFinite(sample)) return error.InvalidSample;
        if (self.price_count < self.prices.len) {
            self.prices[self.price_count] = sample;
            self.price_count += 1;
            return math.nan(f64);
        }

        const momentum = if (self.prices.len > 0) sample - self.prices[self.price_index] else 0.0;
        if (!math.isFinite(momentum)) return error.NumericOverflow;

        var filtered: ?f64 = null;
        var ratio = self.ratio;
        var result = math.nan(f64);
        if (self.previous_momentum) |previous_momentum| {
            const pair = momentum + previous_momentum;
            const current = self.c1 * pair / 2.0 + self.c2 * self.previous_filtered + self.c3 * self.older_filtered;
            if (!math.isFinite(pair) or !math.isFinite(current)) return error.NumericOverflow;
            filtered = current;
            if (self.filtered_count == self.rsiLength()) {
                ratio = try self.calculateRatio(current);
                result = 0.5 * @log((1.0 + ratio) / (1.0 - ratio));
            }
        }

        // Commit the candidate only after all its arithmetic has succeeded.
        if (self.prices.len > 0) {
            self.prices[self.price_index] = sample;
            self.price_index = (self.price_index + 1) % self.prices.len;
        }
        self.previous_momentum = momentum;
        if (filtered) |current| {
            self.older_filtered = self.previous_filtered;
            self.previous_filtered = current;
            self.filtered_history[self.filtered_index] = current;
            self.filtered_index = (self.filtered_index + 1) % self.rsiLength();
            self.filtered_count = @min(self.filtered_count + 1, self.rsiLength());
        }
        self.ratio = ratio;
        self.last_output = result;
        return result;
    }

    fn calculateRatio(self: *const RocketRsi, filtered: f64) Error!f64 {
        // Treat the candidate as newest, then read the stored filter values backwards.
        var index = self.filtered_index;
        var newer = filtered;
        var gains: f64 = 0.0;
        var losses: f64 = 0.0;
        for (self.filtered_history) |_| {
            index = if (index == 0) self.rsiLength() - 1 else index - 1;
            const older = self.filtered_history[index];
            const difference = newer - older;
            if (!math.isFinite(difference)) return error.NumericOverflow;
            // Preserve the source's left-associated accumulation.
            if (difference > 0.0) {
                gains = (gains + newer) - older;
            } else if (difference < 0.0) {
                losses = (losses + older) - newer;
            }
            if (!math.isFinite(gains) or !math.isFinite(losses)) return error.NumericOverflow;
            newer = older;
        }
        const total = gains + losses;
        const numerator = gains - losses;
        if (!math.isFinite(total) or !math.isFinite(numerator)) return error.NumericOverflow;
        if (total == 0.0) return self.ratio;
        const ratio = numerator / total;
        if (!math.isFinite(ratio)) return error.NumericOverflow;
        return math.clamp(ratio, -ratio_limit, ratio_limit);
    }

    /// Processes one sample and panics on invalid input or arithmetic overflow.
    pub fn update(self: *RocketRsi, sample: f64) f64 {
        return self.tryUpdate(sample) catch |err| @panic(@errorName(err));
    }

    pub fn getMetadata(self: *const RocketRsi, out: *Metadata) void {
        const label = self.mnemonic_storage[0..self.mnemonic_len];
        const description = self.description_storage[0..self.description_len];
        buildMetadata(out, .rocket_rsi, label, description, &.{
            .{ .mnemonic = label, .description = description },
        });
    }

    pub fn updateScalar(self: *RocketRsi, sample: *const entities.Scalar) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(sample.value));
    }

    pub fn updateBar(self: *RocketRsi, sample: *const entities.Bar) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(self.line.extractBar(sample)));
    }

    pub fn updateQuote(self: *RocketRsi, sample: *const entities.Quote) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(self.line.extractQuote(sample)));
    }

    pub fn updateTrade(self: *RocketRsi, sample: *const entities.Trade) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(self.line.extractTrade(sample)));
    }

    const vtable = Indicator.GenVTable(RocketRsi);

    pub fn indicator(self: *RocketRsi) Indicator {
        return .{ .ptr = self, .vtable = &vtable };
    }
};

const testing = std.testing;
const data = @import("testdata.zig");

fn compare(actual: f64, expected: f64) !void {
    if (math.isNan(expected)) {
        try testing.expect(math.isNan(actual));
    } else {
        try testing.expectApproxEqAbs(expected, actual, 1e-13);
    }
}

test "RORSI matches all reference parameter combinations" {
    const input = data.testInput();
    const cases = [_]struct { smooth_length: f64, rsi_length: usize, expected: [252]f64 }{
        .{ .smooth_length = 8, .rsi_length = 10, .expected = data.expectedS8_R10() },
        .{ .smooth_length = 3, .rsi_length = 1, .expected = data.expectedS3_R1() },
        .{ .smooth_length = 3, .rsi_length = 2, .expected = data.expectedS3_R2() },
        .{ .smooth_length = 3, .rsi_length = 5, .expected = data.expectedS3_R5() },
        .{ .smooth_length = 3, .rsi_length = 10, .expected = data.expectedS3_R10() },
        .{ .smooth_length = 5, .rsi_length = 10, .expected = data.expectedS5_R10() },
        .{ .smooth_length = 10, .rsi_length = 10, .expected = data.expectedS10_R10() },
        .{ .smooth_length = 8.5, .rsi_length = 10, .expected = data.expectedS8_5_R10() },
        .{ .smooth_length = 20, .rsi_length = 10, .expected = data.expectedS20_R10() },
        .{ .smooth_length = 8, .rsi_length = 5, .expected = data.expectedS8_R5() },
        .{ .smooth_length = 8, .rsi_length = 8, .expected = data.expectedS8_R8() },
        .{ .smooth_length = 8, .rsi_length = 14, .expected = data.expectedS8_R14() },
        .{ .smooth_length = 8, .rsi_length = 20, .expected = data.expectedS8_R20() },
        .{ .smooth_length = 8, .rsi_length = 30, .expected = data.expectedS8_R30() },
        .{ .smooth_length = 10, .rsi_length = 20, .expected = data.expectedS10_R20() },
        .{ .smooth_length = 20, .rsi_length = 40, .expected = data.expectedS20_R40() },
        .{ .smooth_length = 40, .rsi_length = 80, .expected = data.expectedS40_R80() },
        .{ .smooth_length = 8, .rsi_length = 125, .expected = data.expectedS8_R125() },
        .{ .smooth_length = 8, .rsi_length = 126, .expected = data.expectedS8_R126() },
        .{ .smooth_length = 252, .rsi_length = 10, .expected = data.expectedS252_R10() },
    };
    for (cases) |case| {
        var subject = try RocketRsi.init(testing.allocator, .{
            .smooth_length = case.smooth_length,
            .rsi_length = case.rsi_length,
        });
        defer subject.deinit();
        try testing.expectEqual(case.smooth_length, subject.smoothLength());
        try testing.expectEqual(2 * case.rsi_length, subject.warmupBars());
        for (input, case.expected, 0..) |sample, expected, i| {
            try compare(subject.update(sample), expected);
            try compare(subject.value(), expected);
            try testing.expectEqual(i >= 2 * case.rsi_length, subject.isPrimed());
        }
    }
}

test "RORSI clips both extremes, retains the flat-window ratio, and resets for replay" {
    var subject = try RocketRsi.init(testing.allocator, .{ .smooth_length = 3, .rsi_length = 2 });
    defer subject.deinit();
    const limit = 0.5 * @log(1.999 / (1.0 - @as(f64, 0.999)));
    for ([_]f64{ 1, -1 }) |sign| {
        subject.reset();
        try testing.expect(!subject.isPrimed());
        try testing.expect(math.isNan(subject.value()));
        for (0..80) |i| {
            const actual = subject.update(sign * @as(f64, @floatFromInt(i * i)));
            if (i >= 70) try compare(actual, sign * limit);
        }
    }
    subject.reset();
    for (0..500) |i| {
        const actual = subject.update(@floatFromInt(i));
        if (i >= 490) try compare(actual, limit);
    }

    var replay = try RocketRsi.init(testing.allocator, .{ .smooth_length = 8.5 });
    defer replay.deinit();
    for (0..2) |_| {
        for (data.testInput(), data.expectedS8_5_R10()) |sample, expected| {
            try compare(replay.update(sample), expected);
        }
        replay.reset();
    }
}

test "RORSI rejected updates preserve accepted state" {
    var subject = try RocketRsi.init(testing.allocator, .{ .rsi_length = 2 });
    defer subject.deinit();
    var control = try RocketRsi.init(testing.allocator, .{ .rsi_length = 2 });
    defer control.deinit();
    for ([_]f64{ -1e308, 0 }) |sample| {
        try compare(subject.update(sample), control.update(sample));
        try testing.expectError(error.NumericOverflow, subject.tryUpdate(1e308));
        try compare(subject.value(), control.value());
    }
    for (0..5) |_| try compare(subject.update(0), control.update(0));

    var replay = try RocketRsi.init(testing.allocator, .{});
    defer replay.deinit();
    for (data.testInput(), data.expectedS8_R10(), 0..) |sample, expected, i| {
        if (i == 0 or i == 9 or i == 15 or i == 21) {
            const old_value = replay.value();
            for ([_]f64{ math.nan(f64), math.inf(f64), -math.inf(f64) }) |invalid| {
                try testing.expectError(error.InvalidSample, replay.tryUpdate(invalid));
                try compare(replay.value(), old_value);
            }
        }
        try compare(replay.update(sample), expected);
    }
}

test "RORSI routes scalar and configured entity inputs with their timestamps" {
    var subject = try RocketRsi.init(testing.allocator, .{
        .bar_component = .open,
        .quote_component = .bid,
        .trade_component = .volume,
    });
    defer subject.deinit();
    for (0..4) |kind| {
        subject.reset();
        for (data.testInput(), data.expectedS8_R10(), 0..) |sample, expected, i| {
            const time: i64 = @intCast(i);
            const result = switch (kind) {
                0 => subject.updateScalar(&.{ .time = time, .value = sample }),
                1 => subject.updateBar(&.{ .time = time, .open = sample, .high = 0, .low = 0, .close = 0, .volume = 0 }),
                2 => subject.updateQuote(&.{ .time = time, .bid_price = sample, .ask_price = 0, .bid_size = 0, .ask_size = 0 }),
                3 => subject.updateTrade(&.{ .time = time, .price = 0, .volume = sample }),
                else => unreachable,
            };
            try testing.expectEqual(1, result.len);
            try testing.expectEqual(time, result.values[0].scalar.time);
            try compare(result.values[0].scalar.value, expected);
        }
    }
}

test "RORSI metadata describes the scalar output and component mnemonics" {
    for ([_]struct { params: RocketRsiParams, expected: []const u8 }{
        .{ .params = .{}, .expected = "rorsi(8, 10)" },
        .{ .params = .{ .smooth_length = 8.5, .bar_component = .open }, .expected = "rorsi(8.5, 10, o)" },
        .{ .params = .{ .quote_component = .bid }, .expected = "rorsi(8, 10, b)" },
        .{ .params = .{ .trade_component = .volume }, .expected = "rorsi(8, 10, v)" },
        .{ .params = .{ .bar_component = .open, .quote_component = .bid }, .expected = "rorsi(8, 10, o, b)" },
        .{ .params = .{ .bar_component = .open, .trade_component = .volume }, .expected = "rorsi(8, 10, o, v)" },
        .{ .params = .{ .quote_component = .bid, .trade_component = .volume }, .expected = "rorsi(8, 10, b, v)" },
    }) |case| {
        var subject = try RocketRsi.init(testing.allocator, case.params);
        defer subject.deinit();
        var metadata: Metadata = undefined;
        subject.getMetadata(&metadata);
        try testing.expectEqual(.rocket_rsi, metadata.identifier);
        try testing.expectEqualStrings(case.expected, metadata.mnemonic);
        try testing.expect(std.mem.startsWith(u8, metadata.description, "Rocket RSI (RORSI) "));
        try testing.expectEqual(1, metadata.outputs_len);
        try testing.expectEqual(.scalar, metadata.outputs_buf[0].shape);
        try testing.expectEqual(@backingInt(RocketRsiOutput.value), metadata.outputs_buf[0].kind);
        try testing.expectEqualStrings(case.expected, metadata.outputs_buf[0].mnemonic);
    }
}
