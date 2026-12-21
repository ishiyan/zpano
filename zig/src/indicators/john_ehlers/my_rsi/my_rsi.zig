//! John F. Ehlers' My RSI (TASC, May 2018).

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

/// Parameters for Ehlers' My RSI.
pub const MyRsiParams = struct {
    /// Real SuperSmoother period, at least three.
    smooth_length: f64 = 8.0,
    /// Number of filtered changes, at least one.
    rsi_length: usize = 10,
    /// Bar component, defaulting to Close.
    bar_component: ?bar_component.BarComponent = null,
    /// Quote component, defaulting to Mid.
    quote_component: ?quote_component.QuoteComponent = null,
    /// Trade component, defaulting to Price.
    trade_component: ?trade_component.TradeComponent = null,
};

/// Describes the My RSI output.
pub const MyRsiOutput = enum(u8) {
    /// The centered gain/loss ratio of SuperSmoother-filtered prices.
    value = 1,
};

pub const Error = std.mem.Allocator.Error || error{
    InvalidSmoothLength,
    InvalidRsiLength,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
};

/// Returns the configured My RSI mnemonic in the provided storage.
pub fn mnemonic(storage: []u8, params: MyRsiParams) Error![]const u8 {
    var suffix_buffer: [64]u8 = undefined;
    const suffix = componentTripleMnemonic(
        &suffix_buffer,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    return std.fmt.bufPrint(storage, "myrsi({d}, {d}{s})", .{
        params.smooth_length, params.rsi_length, suffix,
    }) catch error.MnemonicTooLong;
}

/// Calculates the centered gain/loss ratio of SuperSmoother-filtered prices.
pub const MyRsi = struct {
    allocator: std.mem.Allocator,
    line: LineIndicator,
    smooth_length: f64,
    c1: f64,
    c2: f64,
    c3: f64,
    filtered_history: []f64,
    previous_sample: ?f64 = null,
    previous_filtered: f64 = 0.0,
    older_filtered: f64 = 0.0,
    filtered_count: usize = 0,
    filtered_index: usize = 0,
    last_output: f64 = math.nan(f64),
    mnemonic_storage: [64]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [128]u8 = undefined,
    description_len: usize = 0,

    pub fn init(allocator: std.mem.Allocator, params: MyRsiParams) Error!MyRsi {
        if (!math.isFinite(params.smooth_length) or params.smooth_length < 3.0) return error.InvalidSmoothLength;
        const length = params.rsi_length;
        if (length == 0 or length > math.maxInt(usize) / @sizeOf(f64)) return error.InvalidRsiLength;

        const angle = (@sqrt(@as(f64, 2.0)) * @as(f64, math.pi)) / params.smooth_length;
        const pole = @exp(-angle);
        const c2 = 2.0 * pole * @cos(angle);
        const c3 = -pole * pole;
        const c1 = 1.0 - c2 - c3;
        if (!(0.0 < pole and pole < 1.0 and c1 > 0.0)) return error.InvalidSmoothLength;

        const filtered_history = try allocator.alloc(f64, length);
        errdefer allocator.free(filtered_history);

        var instance: MyRsi = .{
            .allocator = allocator,
            .line = LineIndicator.new("", "", params.bar_component, params.quote_component, params.trade_component),
            .smooth_length = params.smooth_length,
            .c1 = c1,
            .c2 = c2,
            .c3 = c3,
            .filtered_history = filtered_history,
        };
        const label = try mnemonic(&instance.mnemonic_storage, params);
        instance.mnemonic_len = label.len;
        instance.description_len = (std.fmt.bufPrint(
            &instance.description_storage,
            "My RSI (MYRSI) {s}",
            .{label},
        ) catch return error.MnemonicTooLong).len;
        return instance;
    }

    pub fn deinit(self: *MyRsi) void {
        self.allocator.free(self.filtered_history);
    }

    /// Rebinds the line's string slices after moving this indicator.
    pub fn fixSlices(self: *MyRsi) void {
        self.line.mnemonic = self.mnemonic_storage[0..self.mnemonic_len];
        self.line.description = self.description_storage[0..self.description_len];
    }

    pub fn smoothLength(self: *const MyRsi) f64 {
        return self.smooth_length;
    }

    pub fn rsiLength(self: *const MyRsi) usize {
        return self.filtered_history.len;
    }

    pub fn warmupBars(self: *const MyRsi) usize {
        return self.rsiLength() + 1;
    }

    pub fn isPrimed(self: *const MyRsi) bool {
        return !math.isNan(self.last_output);
    }

    pub fn value(self: *const MyRsi) f64 {
        return self.last_output;
    }

    /// Returns the latest actual SuperSmoother output, or NaN before the first pair.
    pub fn filteredValue(self: *const MyRsi) f64 {
        return if (self.filtered_count > 0) self.previous_filtered else math.nan(f64);
    }

    /// Discards accepted history and restores the initial filter and ratio seeds.
    pub fn reset(self: *MyRsi) void {
        self.previous_sample = null;
        self.previous_filtered = 0.0;
        self.older_filtered = 0.0;
        self.filtered_count = 0;
        self.filtered_index = 0;
        self.last_output = math.nan(f64);
    }

    /// Processes one sample and rejects invalid input or overflow without changing state.
    pub fn tryUpdate(self: *MyRsi, sample: f64) Error!f64 {
        if (!math.isFinite(sample)) return error.InvalidSample;
        const previous_sample = self.previous_sample orelse {
            self.previous_sample = sample;
            return math.nan(f64);
        };

        const pair = sample + previous_sample;
        const filtered = self.c1 * pair / 2.0 + self.c2 * self.previous_filtered + self.c3 * self.older_filtered;
        if (!math.isFinite(pair) or !math.isFinite(filtered)) return error.NumericOverflow;
        const result = if (self.filtered_count == self.rsiLength()) try self.calculateRatio(filtered) else math.nan(f64);

        // Commit the candidate only after all its arithmetic has succeeded.
        self.previous_sample = sample;
        self.older_filtered = self.previous_filtered;
        self.previous_filtered = filtered;
        self.filtered_history[self.filtered_index] = filtered;
        self.filtered_index = (self.filtered_index + 1) % self.rsiLength();
        self.filtered_count = @min(self.filtered_count + 1, self.rsiLength());
        self.last_output = result;
        return result;
    }

    fn calculateRatio(self: *const MyRsi, filtered: f64) Error!f64 {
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
        if (total == 0.0) return if (self.isPrimed()) self.last_output else 0.0;
        const ratio = numerator / total;
        if (!math.isFinite(ratio)) return error.NumericOverflow;
        return ratio;
    }

    /// Processes one sample and panics on invalid input or arithmetic overflow.
    pub fn update(self: *MyRsi, sample: f64) f64 {
        return self.tryUpdate(sample) catch |err| @panic(@errorName(err));
    }

    pub fn getMetadata(self: *const MyRsi, out: *Metadata) void {
        const label = self.mnemonic_storage[0..self.mnemonic_len];
        const description = self.description_storage[0..self.description_len];
        buildMetadata(out, .my_rsi, label, description, &.{
            .{ .mnemonic = label, .description = description },
        });
    }

    pub fn updateScalar(self: *MyRsi, sample: *const entities.Scalar) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(sample.value));
    }

    pub fn updateBar(self: *MyRsi, sample: *const entities.Bar) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(self.line.extractBar(sample)));
    }

    pub fn updateQuote(self: *MyRsi, sample: *const entities.Quote) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(self.line.extractQuote(sample)));
    }

    pub fn updateTrade(self: *MyRsi, sample: *const entities.Trade) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(self.line.extractTrade(sample)));
    }

    const vtable = Indicator.GenVTable(MyRsi);

    pub fn indicator(self: *MyRsi) Indicator {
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

test "MYRSI matches all reference parameter combinations" {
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
        .{ .smooth_length = 8, .rsi_length = 250, .expected = data.expectedS8_R250() },
        .{ .smooth_length = 8, .rsi_length = 251, .expected = data.expectedS8_R251() },
        .{ .smooth_length = 252, .rsi_length = 10, .expected = data.expectedS252_R10() },
    };
    for (cases) |case| {
        var subject = try MyRsi.init(testing.allocator, .{
            .smooth_length = case.smooth_length,
            .rsi_length = case.rsi_length,
        });
        defer subject.deinit();
        try testing.expectEqual(case.smooth_length, subject.smoothLength());
        try testing.expectEqual(case.rsi_length + 1, subject.warmupBars());
        for (input, case.expected, 0..) |sample, expected, i| {
            try compare(subject.update(sample), expected);
            try compare(subject.value(), expected);
            try testing.expectEqual(i >= case.rsi_length + 1, subject.isPrimed());
        }
    }
}

test "MYRSI reaches full swing, retains the flat-window ratio, and resets for replay" {
    for ([_]f64{ 1, -1 }) |sign| {
        var subject = try MyRsi.init(testing.allocator, .{});
        defer subject.deinit();
        for (0..80) |i| {
            const actual = subject.update(sign * @as(f64, @floatFromInt(i)));
            if (i >= 70) try compare(actual, sign);
        }
    }

    var subject = try MyRsi.init(testing.allocator, .{ .smooth_length = 3, .rsi_length = 1 });
    defer subject.deinit();
    var previous_filtered = math.nan(f64);
    var previous_value = math.nan(f64);
    var retained_ties: usize = 0;
    for (0..321) |i| {
        const value = subject.update(@floatFromInt(@min(i, 20)));
        const filtered = subject.filteredValue();
        if (i > 2 and filtered == previous_filtered) {
            try testing.expectEqual(previous_value, value);
            try testing.expectEqual(1.0, @abs(value));
            retained_ties += 1;
        }
        previous_filtered = filtered;
        previous_value = value;
    }
    try testing.expect(retained_ties > 0);
    subject.reset();
    try testing.expect(!subject.isPrimed());
    try compare(subject.value(), math.nan(f64));
    try compare(subject.filteredValue(), math.nan(f64));
    try compare(subject.update(0), math.nan(f64));
    try compare(subject.filteredValue(), math.nan(f64));
    try compare(subject.update(0), math.nan(f64));
    try compare(subject.filteredValue(), 0);
    try compare(subject.update(0), 0);

    var replay = try MyRsi.init(testing.allocator, .{ .smooth_length = 8.5 });
    defer replay.deinit();
    for (0..2) |_| {
        for (data.testInput(), data.expectedS8_5_R10()) |sample, expected| {
            try compare(replay.update(sample), expected);
        }
        replay.reset();
    }
}

test "MYRSI rejected updates preserve accepted state" {
    var subject = try MyRsi.init(testing.allocator, .{ .rsi_length = 2 });
    defer subject.deinit();
    var control = try MyRsi.init(testing.allocator, .{ .rsi_length = 2 });
    defer control.deinit();
    try compare(subject.update(1e308), control.update(1e308));
    try testing.expectError(error.NumericOverflow, subject.tryUpdate(1e308));
    try compare(subject.filteredValue(), math.nan(f64));
    for ([_]f64{ -1e308, 0, 0, 0, 0 }) |sample| {
        try compare(subject.update(sample), control.update(sample));
        try compare(subject.filteredValue(), control.filteredValue());
    }

    var replay = try MyRsi.init(testing.allocator, .{});
    defer replay.deinit();
    for (data.testInput(), data.expectedS8_R10(), 0..) |sample, expected, i| {
        if (i == 0 or i == 9 or i == 15) {
            const old_value = replay.value();
            const old_filtered = replay.filteredValue();
            for ([_]f64{ math.nan(f64), math.inf(f64), -math.inf(f64) }) |invalid| {
                try testing.expectError(error.InvalidSample, replay.tryUpdate(invalid));
                try compare(replay.value(), old_value);
                try compare(replay.filteredValue(), old_filtered);
            }
        }
        try compare(replay.update(sample), expected);
    }
}

test "MYRSI routes scalar and configured entity inputs with their timestamps" {
    var subject = try MyRsi.init(testing.allocator, .{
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

test "MYRSI metadata describes the scalar output and component mnemonics" {
    for ([_]struct { params: MyRsiParams, expected: []const u8 }{
        .{ .params = .{}, .expected = "myrsi(8, 10)" },
        .{ .params = .{ .smooth_length = 8.5, .bar_component = .open }, .expected = "myrsi(8.5, 10, o)" },
        .{ .params = .{ .quote_component = .bid }, .expected = "myrsi(8, 10, b)" },
        .{ .params = .{ .trade_component = .volume }, .expected = "myrsi(8, 10, v)" },
        .{ .params = .{ .bar_component = .open, .quote_component = .bid }, .expected = "myrsi(8, 10, o, b)" },
        .{ .params = .{ .bar_component = .open, .trade_component = .volume }, .expected = "myrsi(8, 10, o, v)" },
        .{ .params = .{ .quote_component = .bid, .trade_component = .volume }, .expected = "myrsi(8, 10, b, v)" },
    }) |case| {
        var subject = try MyRsi.init(testing.allocator, case.params);
        defer subject.deinit();
        var metadata: Metadata = undefined;
        subject.getMetadata(&metadata);
        try testing.expectEqual(.my_rsi, metadata.identifier);
        try testing.expectEqualStrings(case.expected, metadata.mnemonic);
        try testing.expect(std.mem.startsWith(u8, metadata.description, "My RSI (MYRSI) "));
        try testing.expectEqual(1, metadata.outputs_len);
        try testing.expectEqual(.scalar, metadata.outputs_buf[0].shape);
        try testing.expectEqual(@backingInt(MyRsiOutput.value), metadata.outputs_buf[0].kind);
        try testing.expectEqualStrings(case.expected, metadata.outputs_buf[0].mnemonic);
    }
}
