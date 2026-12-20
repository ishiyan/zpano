//! Ehlers' RSI with Hann windowing (TASC, January 2022).

const std = @import("std");
const entities = @import("entities");
const build_metadata = @import("../../core/build_metadata.zig");
const component_triple_mnemonic = @import("../../core/component_triple_mnemonic.zig").componentTripleMnemonic;
const indicator_mod = @import("../../core/indicator.zig");
const LineIndicator = @import("../../core/line_indicator.zig").LineIndicator;
const Metadata = @import("../../core/metadata.zig").Metadata;

const math = std.math;
const Indicator = indicator_mod.Indicator;
const OutputArray = indicator_mod.OutputArray;
const bar_component = entities.bar_component;
const quote_component = entities.quote_component;
const trade_component = entities.trade_component;

/// Parameters for Ehlers' RSI with Hann windowing.
pub const RsiHannParams = struct {
    /// Number of consecutive price differences to weigh, at least one.
    length: usize = 14,
    /// Bar component, defaulting to Close.
    bar_component: ?bar_component.BarComponent = null,
    /// Quote component, defaulting to Mid.
    quote_component: ?quote_component.QuoteComponent = null,
    /// Trade component, defaulting to Price.
    trade_component: ?trade_component.TradeComponent = null,
};

/// Describes the RSI Hann output.
pub const RsiHannOutput = enum(u8) {
    /// The Hann-weighted directional ratio in [-1, 1].
    value = 1,
};

pub const Error = std.mem.Allocator.Error || error{ InvalidLength, InvalidSample, NumericOverflow, MnemonicTooLong };

/// Returns the configured RSI Hann mnemonic in the provided storage.
pub fn mnemonic(storage: []u8, params: RsiHannParams) Error![]const u8 {
    var suffix_buffer: [64]u8 = undefined;
    const suffix = component_triple_mnemonic(
        &suffix_buffer,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    return std.fmt.bufPrint(storage, "rsih({d}{s})", .{ params.length, suffix }) catch error.MnemonicTooLong;
}

fn previousIndex(index: usize, length: usize) usize {
    return if (index == 0) length else index - 1;
}

/// Compares Hann-weighted gains and losses over consecutive price differences.
pub const RsiHann = struct {
    allocator: std.mem.Allocator,
    line: LineIndicator,
    weights: []f64,
    prices: []f64,
    price_count: usize = 0,
    next_index: usize = 0,
    last_output: f64 = 0.0,
    mnemonic_storage: [64]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [128]u8 = undefined,
    description_len: usize = 0,

    pub fn init(allocator: std.mem.Allocator, params: RsiHannParams) Error!RsiHann {
        const length_value = params.length;
        if (length_value == 0 or length_value >= math.maxInt(usize) / @sizeOf(f64)) return error.InvalidLength;

        const weights = try allocator.alloc(f64, length_value);
        errdefer allocator.free(weights);
        const prices = try allocator.alloc(f64, length_value + 1);
        errdefer allocator.free(prices);
        const denominator: f64 = @floatFromInt(length_value + 1);
        for (weights, 1..) |*weight, i| {
            const angle_degrees = 360.0 * @as(f64, @floatFromInt(i)) / denominator;
            weight.* = 1.0 - @cos(angle_degrees * (math.pi / 180.0));
        }

        var subject: RsiHann = .{
            .allocator = allocator,
            .line = LineIndicator.new("", "", params.bar_component, params.quote_component, params.trade_component),
            .weights = weights,
            .prices = prices,
        };
        const label = try mnemonic(&subject.mnemonic_storage, params);
        subject.mnemonic_len = label.len;
        subject.description_len = (std.fmt.bufPrint(
            &subject.description_storage,
            "RSI with Hann windowing (RSIH) {s}",
            .{label},
        ) catch return error.MnemonicTooLong).len;
        return subject;
    }

    pub fn deinit(self: *RsiHann) void {
        self.allocator.free(self.weights);
        self.allocator.free(self.prices);
    }

    /// Rebinds the line's string slices after moving this indicator.
    pub fn fixSlices(self: *RsiHann) void {
        self.line.mnemonic = self.mnemonic_storage[0..self.mnemonic_len];
        self.line.description = self.description_storage[0..self.description_len];
    }

    pub fn length(self: *const RsiHann) usize {
        return self.weights.len;
    }

    pub fn warmupBars(self: *const RsiHann) usize {
        return self.length();
    }

    pub fn isPrimed(self: *const RsiHann) bool {
        return self.price_count == self.prices.len;
    }

    pub fn value(self: *const RsiHann) f64 {
        return if (self.isPrimed()) self.last_output else math.nan(f64);
    }

    /// Discards accepted history and restores the initial ratio of zero.
    pub fn reset(self: *RsiHann) void {
        self.price_count = 0;
        self.next_index = 0;
        self.last_output = 0.0;
    }

    /// Processes one finite sample without committing a failed update.
    pub fn tryUpdate(self: *RsiHann, sample: f64) Error!f64 {
        if (!math.isFinite(sample)) return error.InvalidSample;
        const length_value = self.length();
        var index = previousIndex(self.next_index, length_value);
        if (self.price_count > 0 and !math.isFinite(sample - self.prices[index])) return error.NumericOverflow;

        var result = self.last_output;
        if (self.price_count >= length_value) {
            // All earlier differences were checked when their newer price arrived.
            var newer = sample;
            var gains: f64 = 0.0;
            var losses: f64 = 0.0;
            for (self.weights) |weight| {
                const older = self.prices[index];
                const up_change = newer - older;
                const down_change = older - newer;
                if (up_change > 0.0) gains += weight * up_change;
                if (down_change > 0.0) losses += weight * down_change;
                newer = older;
                index = previousIndex(index, length_value);
            }
            const movement = gains + losses;
            if (!math.isFinite(movement)) return error.NumericOverflow;
            if (movement != 0.0) result = (gains - losses) / movement;
        }

        self.prices[self.next_index] = sample;
        self.next_index = (self.next_index + 1) % self.prices.len;
        if (self.price_count < self.prices.len) self.price_count += 1;
        self.last_output = result;
        return self.value();
    }

    /// Processes one sample and panics on invalid input or arithmetic overflow.
    pub fn update(self: *RsiHann, sample: f64) f64 {
        return self.tryUpdate(sample) catch |err| @panic(@errorName(err));
    }

    pub fn getMetadata(self: *const RsiHann, out: *Metadata) void {
        const label = self.mnemonic_storage[0..self.mnemonic_len];
        const description = self.description_storage[0..self.description_len];
        build_metadata.buildMetadata(out, .rsi_hann, label, description, &.{
            .{ .mnemonic = label, .description = description },
        });
    }

    pub fn updateScalar(self: *RsiHann, sample: *const entities.Scalar) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(sample.value));
    }

    pub fn updateBar(self: *RsiHann, sample: *const entities.Bar) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(self.line.extractBar(sample)));
    }

    pub fn updateQuote(self: *RsiHann, sample: *const entities.Quote) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(self.line.extractQuote(sample)));
    }

    pub fn updateTrade(self: *RsiHann, sample: *const entities.Trade) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(self.line.extractTrade(sample)));
    }

    const vtable = Indicator.GenVTable(RsiHann);

    pub fn indicator(self: *RsiHann) Indicator {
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
        try testing.expect(@abs(actual) <= 1.0);
    }
}

test "RSIH matches all reference lengths" {
    const input = testdata.testInput();
    const cases = [_]struct { length: usize, expected: [252]f64 }{
        .{ .length = 1, .expected = testdata.expectedL1() },
        .{ .length = 2, .expected = testdata.expectedL2() },
        .{ .length = 3, .expected = testdata.expectedL3() },
        .{ .length = 5, .expected = testdata.expectedL5() },
        .{ .length = 8, .expected = testdata.expectedL8() },
        .{ .length = 10, .expected = testdata.expectedL10() },
        .{ .length = 14, .expected = testdata.expectedL14() },
        .{ .length = 20, .expected = testdata.expectedL20() },
        .{ .length = 30, .expected = testdata.expectedL30() },
        .{ .length = 126, .expected = testdata.expectedL126() },
        .{ .length = 251, .expected = testdata.expectedL251() },
        .{ .length = 252, .expected = testdata.expectedL252() },
    };
    for (cases) |case| {
        var subject = try RsiHann.init(testing.allocator, .{ .length = case.length });
        defer subject.deinit();
        try testing.expectEqual(case.length, subject.warmupBars());
        for (input, case.expected, 0..) |sample, expected, i| {
            try compare(subject.update(sample), expected);
            try compare(subject.value(), expected);
            try testing.expectEqual(i >= case.length, subject.isPrimed());
        }
    }
}

test "RSIH retains the ratio on flat windows and resets to zero" {
    var subject = try RsiHann.init(testing.allocator, .{ .length = 3 });
    defer subject.deinit();
    for ([_]f64{ -2, -1, 0 }) |sample| try testing.expect(math.isNan(subject.update(sample)));
    for (0..4) |_| try testing.expectEqual(1.0, subject.update(1));
    subject.reset();
    try testing.expect(!subject.isPrimed());
    try testing.expect(math.isNan(subject.value()));
    for (0..3) |_| try testing.expect(math.isNan(subject.update(1)));
    try testing.expectEqual(0.0, subject.update(1));

    var replay = try RsiHann.init(testing.allocator, .{});
    defer replay.deinit();
    const input = testdata.testInput();
    var first: [input.len]f64 = undefined;
    for (input, &first) |sample, *expected| expected.* = replay.update(sample);
    replay.reset();
    for (input, first) |sample, expected| try compare(replay.update(sample), expected);
}

test "RSIH rejects nonfinite and overflowing updates without advancing the window" {
    var warmup = try RsiHann.init(testing.allocator, .{ .length = 2 });
    defer warmup.deinit();
    try testing.expect(math.isNan(warmup.update(-1e308)));
    for ([_]f64{ math.nan(f64), math.inf(f64), -math.inf(f64) }) |sample| {
        try testing.expectError(error.InvalidSample, warmup.tryUpdate(sample));
    }
    try testing.expectError(error.NumericOverflow, warmup.tryUpdate(1e308));
    try testing.expect(math.isNan(warmup.update(-1e308)));
    try testing.expectEqual(0.0, warmup.update(-1e308));

    var primed = try RsiHann.init(testing.allocator, .{ .length = 1 });
    defer primed.deinit();
    _ = primed.update(0);
    try testing.expectEqual(1.0, primed.update(1));
    try testing.expectError(error.NumericOverflow, primed.tryUpdate(1e308));
    try testing.expect(primed.isPrimed());
    try testing.expectEqual(1.0, primed.value());
    try testing.expectEqual(1.0, primed.update(1));
}

test "RSIH matches the bar fixture and preserves timestamps" {
    var subject = try RsiHann.init(testing.allocator, .{});
    defer subject.deinit();
    const input = testdata.testInput();
    const opens = testdata.testOpen();
    const highs = testdata.testHigh();
    const lows = testdata.testLow();
    const expected = testdata.expectedL14();
    for (input, opens, highs, lows, expected, 0..) |close, open, high, low, want, i| {
        const time: i64 = @intCast(i);
        const result = subject.updateBar(&.{ .time = time, .open = open, .high = high, .low = low, .close = close, .volume = 0 });
        try testing.expectEqual(1, result.len);
        const scalar = result.values[0].scalar;
        try testing.expectEqual(time, scalar.time);
        try compare(scalar.value, want);
    }
}

test "RSIH routes scalar and configured entity inputs" {
    var subject = try RsiHann.init(testing.allocator, .{
        .length = 1,
        .bar_component = .open,
        .quote_component = .bid,
        .trade_component = .volume,
    });
    defer subject.deinit();
    const time: i64 = 10;

    try testing.expect(math.isNan(subject.updateBar(&.{ .time = time, .open = 1, .high = 5, .low = 0, .close = 4, .volume = 0 }).values[0].scalar.value));
    const bar_result = subject.updateBar(&.{ .time = time, .open = 2, .high = 5, .low = 0, .close = 3, .volume = 0 });
    subject.reset();
    try testing.expect(math.isNan(subject.updateQuote(&.{ .time = time, .bid_price = 1, .ask_price = 9, .bid_size = 0, .ask_size = 0 }).values[0].scalar.value));
    const quote_result = subject.updateQuote(&.{ .time = time, .bid_price = 2, .ask_price = 5, .bid_size = 0, .ask_size = 0 });
    subject.reset();
    try testing.expect(math.isNan(subject.updateTrade(&.{ .time = time, .price = 4, .volume = 1 }).values[0].scalar.value));
    const trade_result = subject.updateTrade(&.{ .time = time, .price = 3, .volume = 2 });
    subject.reset();
    try testing.expect(math.isNan(subject.updateScalar(&.{ .time = time, .value = 1 }).values[0].scalar.value));
    const scalar_result = subject.updateScalar(&.{ .time = time, .value = 2 });

    for ([_]OutputArray{ bar_result, quote_result, trade_result, scalar_result }) |result| {
        try testing.expectEqual(1, result.len);
        try testing.expectEqual(time, result.values[0].scalar.time);
        try testing.expectEqual(1.0, result.values[0].scalar.value);
    }
}

test "RSIH metadata carries the component mnemonic and scalar output" {
    for ([_]struct { params: RsiHannParams, expected: []const u8 }{
        .{ .params = .{}, .expected = "rsih(14)" },
        .{ .params = .{ .bar_component = .open }, .expected = "rsih(14, o)" },
        .{ .params = .{ .quote_component = .bid }, .expected = "rsih(14, b)" },
        .{ .params = .{ .trade_component = .volume }, .expected = "rsih(14, v)" },
        .{ .params = .{ .bar_component = .open, .quote_component = .bid }, .expected = "rsih(14, o, b)" },
        .{ .params = .{ .bar_component = .open, .trade_component = .volume }, .expected = "rsih(14, o, v)" },
        .{ .params = .{ .quote_component = .bid, .trade_component = .volume }, .expected = "rsih(14, b, v)" },
    }) |case| {
        var subject = try RsiHann.init(testing.allocator, case.params);
        defer subject.deinit();
        var metadata: Metadata = undefined;
        subject.getMetadata(&metadata);
        try testing.expectEqual(.rsi_hann, metadata.identifier);
        try testing.expectEqualStrings(case.expected, metadata.mnemonic);
        try testing.expectEqual(1, metadata.outputs_len);
        try testing.expectEqual(.scalar, metadata.outputs_buf[0].shape);
        try testing.expectEqual(@backingInt(RsiHannOutput.value), metadata.outputs_buf[0].kind);
        try testing.expectEqualStrings(case.expected, metadata.outputs_buf[0].mnemonic);
    }
}
