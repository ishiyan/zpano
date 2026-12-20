const std = @import("std");
const entities = @import("entities");
const build_metadata = @import("../../core/build_metadata.zig");
const indicator_mod = @import("../../core/indicator.zig");
const Metadata = @import("../../core/metadata.zig").Metadata;
const hann_mod = @import("../moving_average_difference_hann/moving_average_difference_hann.zig");

const Indicator = indicator_mod.Indicator;
const OutputArray = indicator_mod.OutputArray;
const nan = std.math.nan(f64);

/// Configuration for Ehlers' Directional Movement Hann (DMH).
pub const DirectionalMovementHannParams = struct {
    /// Number of Hann taps and inverse EMA gain, at least 1.
    length: usize = 14,
};

/// Returns Ehlers' default length of 14.
pub fn defaultParams() DirectionalMovementHannParams {
    return .{};
}

/// Identifies the scalar DMH value.
pub const DirectionalMovementHannOutput = enum(u8) {
    value = 1,
};

/// Latest accepted movements, EMA, and DMH. Unavailable values are NaN.
pub const DirectionalMovementHannState = struct {
    upper_move: f64,
    lower_move: f64,
    plus_dm: f64,
    minus_dm: f64,
    ema: f64,
    dmh: f64,
};

const initial_state: DirectionalMovementHannState = .{
    .upper_move = nan,
    .lower_move = nan,
    .plus_dm = nan,
    .minus_dm = nan,
    .ema = 0,
    .dmh = nan,
};

pub const Error = std.mem.Allocator.Error || error{ InvalidLength, InvalidSample, NumericOverflow, MnemonicTooLong };

/// Builds the DMH mnemonic into caller-owned storage.
pub fn mnemonic(storage: []u8, params: DirectionalMovementHannParams) Error![]const u8 {
    return std.fmt.bufPrint(storage, "dmh({d})", .{params.length}) catch error.MnemonicTooLong;
}

/// Ehlers' Directional Movement using Hann Windowing (TASC, December 2021).
pub const DirectionalMovementHann = struct {
    allocator: std.mem.Allocator,
    mnemonic_storage: [64]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [128]u8 = undefined,
    description_len: usize = 0,
    smoothing_factor: f64,
    retention: f64,
    weights: []const f64,
    coefficient: f64,
    ema_history: []f64,
    has_previous: bool = false,
    previous_high: f64 = 0,
    previous_low: f64 = 0,
    history_count: usize = 0,
    next_index: usize = 0,
    state_snapshot: DirectionalMovementHannState = initial_state,

    const Self = @This();
    const vtable = Indicator.GenVTable(Self);

    /// Constructs a DMH instance with empty streaming history.
    pub fn init(allocator: std.mem.Allocator, params: DirectionalMovementHannParams) Error!Self {
        if (params.length < 1) return error.InvalidLength;
        const kernel = hann_mod.buildHannKernel(allocator, params.length) catch return error.OutOfMemory;
        errdefer allocator.free(kernel.weights);
        const ema_history = try allocator.alloc(f64, params.length);
        errdefer allocator.free(ema_history);
        const smoothing_factor = 1.0 / @as(f64, @floatFromInt(params.length));
        var self: Self = .{
            .allocator = allocator,
            .smoothing_factor = smoothing_factor,
            .retention = 1.0 - smoothing_factor,
            .weights = kernel.weights,
            .coefficient = kernel.coefficient,
            .ema_history = ema_history,
        };
        const label = try mnemonic(&self.mnemonic_storage, params);
        self.mnemonic_len = label.len;
        const description = std.fmt.bufPrint(&self.description_storage, "Directional Movement using Hann Windowing (DMH) {s}", .{label}) catch return error.MnemonicTooLong;
        self.description_len = description.len;
        return self;
    }

    /// Frees the Hann kernel and EMA history.
    pub fn deinit(self: *Self) void {
        self.allocator.free(self.weights);
        self.allocator.free(self.ema_history);
    }

    /// Returns the configured Hann window length.
    pub fn length(self: *const Self) usize {
        return self.weights.len;
    }

    /// Returns the number of leading unavailable outputs on accepted bars.
    pub fn warmupBars(self: *const Self) usize {
        return self.length();
    }

    /// Reports whether a full window of EMA observations exists.
    pub fn isPrimed(self: *const Self) bool {
        return self.history_count == self.length();
    }

    /// Returns the latest accepted DMH value, or NaN during warmup.
    pub fn value(self: *const Self) f64 {
        return self.state_snapshot.dmh;
    }

    /// Returns the most recent accepted diagnostic snapshot.
    pub fn state(self: *const Self) DirectionalMovementHannState {
        return self.state_snapshot;
    }

    /// Restores the zero EMA seed and discards accepted history.
    pub fn reset(self: *Self) void {
        self.has_previous = false;
        self.previous_high = 0;
        self.previous_low = 0;
        self.history_count = 0;
        self.next_index = 0;
        self.state_snapshot = initial_state;
    }

    /// Describes the single scalar DMH output.
    pub fn getMetadata(self: *const Self, out: *Metadata) void {
        const label = self.mnemonic_storage[0..self.mnemonic_len];
        const description = self.description_storage[0..self.description_len];
        build_metadata.buildMetadata(out, .directional_movement_hann, label, description, &.{
            .{ .mnemonic = label, .description = description },
        });
    }

    /// Consumes a high/low pair, skipping NaN and rejecting invalid arithmetic.
    pub fn tryUpdate(self: *Self, high: f64, low: f64) Error!f64 {
        if (std.math.isNan(high) or std.math.isNan(low)) return nan;
        if (!std.math.isFinite(high) or !std.math.isFinite(low) or high < low) return error.InvalidSample;
        if (!self.has_previous) {
            self.previous_high = high;
            self.previous_low = low;
            self.has_previous = true;
            return nan;
        }

        const upper_move = high - self.previous_high;
        const lower_move = self.previous_low - low;
        if (!std.math.isFinite(upper_move) or !std.math.isFinite(lower_move)) return error.NumericOverflow;
        var plus_dm: f64 = 0;
        var minus_dm: f64 = 0;
        if (upper_move > lower_move and upper_move > 0) {
            plus_dm = upper_move;
        } else if (lower_move > upper_move and lower_move > 0) {
            minus_dm = lower_move;
        }

        const ema = self.smoothing_factor * (plus_dm - minus_dm) + self.retention * self.state_snapshot.ema;
        if (!std.math.isFinite(ema)) return error.NumericOverflow;

        const window_length = self.length();
        var dmh = nan;
        if (self.history_count >= window_length - 1) {
            // Evaluate the prospective window before replacing its oldest observation.
            var sum: f64 = 0;
            sum += self.weights[0] * ema;
            var index = self.next_index;
            for (self.weights[1..]) |weight| {
                if (index == 0) index = window_length;
                index -= 1;
                sum += weight * self.ema_history[index];
            }
            if (!std.math.isFinite(sum)) return error.NumericOverflow;
            dmh = if (self.coefficient != 0) sum / self.coefficient else 0;
            if (!std.math.isFinite(dmh)) return error.NumericOverflow;
        }

        self.ema_history[self.next_index] = ema;
        self.next_index = (self.next_index + 1) % window_length;
        self.history_count = @min(self.history_count + 1, window_length);
        self.previous_high = high;
        self.previous_low = low;
        self.state_snapshot = .{
            .upper_move = upper_move,
            .lower_move = lower_move,
            .plus_dm = plus_dm,
            .minus_dm = minus_dm,
            .ema = ema,
            .dmh = dmh,
        };
        return dmh;
    }

    /// Consumes a high/low pair and panics on invalid input or arithmetic.
    pub fn update(self: *Self, high: f64, low: f64) f64 {
        return self.tryUpdate(high, low) catch |err| @panic(@errorName(err));
    }

    fn updateEntity(self: *Self, time: i64, high: f64, low: f64) OutputArray {
        return OutputArray.fromScalar(.{ .time = time, .value = self.update(high, low) });
    }

    /// Consumes the bar's high and low prices.
    pub fn updateBar(self: *Self, sample: *const entities.Bar) OutputArray {
        return self.updateEntity(sample.time, sample.high, sample.low);
    }

    /// Consumes the quote's ask as high and bid as low.
    pub fn updateQuote(self: *Self, sample: *const entities.Quote) OutputArray {
        return self.updateEntity(sample.time, sample.ask_price, sample.bid_price);
    }

    /// Uses the scalar's value for both high and low.
    pub fn updateScalar(self: *Self, sample: *const entities.Scalar) OutputArray {
        return self.updateEntity(sample.time, sample.value, sample.value);
    }

    /// Uses the trade price for both high and low.
    pub fn updateTrade(self: *Self, sample: *const entities.Trade) OutputArray {
        return self.updateEntity(sample.time, sample.price, sample.price);
    }

    /// Returns the type-erased indicator interface.
    pub fn indicator(self: *Self) Indicator {
        return .{ .ptr = self, .vtable = &vtable };
    }
};

test "directional movement hann reference cases" {
    const testing = std.testing;
    const testdata = @import("testdata.zig");
    const open = testdata.testOpen();
    const high = testdata.testHigh();
    const low = testdata.testLow();
    const close = testdata.testInput();
    const cases = [_]struct { length: usize, expected: *const fn () [252]f64 }{
        .{ .length = 1, .expected = testdata.expectedL1 },
        .{ .length = 2, .expected = testdata.expectedL2 },
        .{ .length = 3, .expected = testdata.expectedL3 },
        .{ .length = 5, .expected = testdata.expectedL5 },
        .{ .length = 8, .expected = testdata.expectedL8 },
        .{ .length = 10, .expected = testdata.expectedL10 },
        .{ .length = 14, .expected = testdata.expectedL14 },
        .{ .length = 20, .expected = testdata.expectedL20 },
        .{ .length = 30, .expected = testdata.expectedL30 },
        .{ .length = 126, .expected = testdata.expectedL126 },
        .{ .length = 251, .expected = testdata.expectedL251 },
        .{ .length = 252, .expected = testdata.expectedL252 },
    };
    for (cases) |case| {
        var subject = try DirectionalMovementHann.init(testing.allocator, .{ .length = case.length });
        defer subject.deinit();
        try testing.expectEqual(case.length, subject.warmupBars());
        try testing.expect(!subject.isPrimed() and std.math.isNan(subject.value()));
        const expected = case.expected();
        for (expected, 0..) |target, i| {
            const bar: entities.Bar = .{
                .time = @intCast(i),
                .open = open[i],
                .high = high[i],
                .low = low[i],
                .close = close[i],
                .volume = 0,
            };
            const output = subject.updateBar(&bar);
            try testing.expectEqual(1, output.len);
            const scalar = output.values[0].scalar;
            try testing.expectEqual(bar.time, scalar.time);
            try testing.expectEqual(i >= case.length, subject.isPrimed());
            try testing.expectEqual(i < case.length, std.math.isNan(target));
            if (i < case.length) {
                try testing.expect(std.math.isNan(scalar.value) and std.math.isNan(subject.value()));
            } else {
                if (!std.math.isFinite(scalar.value) or @abs(scalar.value - target) > 1e-13) {
                    std.debug.print("length {d}, bar {d}: got {e}, want {e}\n", .{ case.length, i, scalar.value, target });
                    return error.TestUnexpectedResult;
                }
                try testing.expectEqual(scalar.value, subject.value());
            }
        }
        if (case.length == expected.len) {
            try testing.expect(std.math.isFinite(subject.update(high[251], low[251])));
            try testing.expect(subject.isPrimed());
        }
    }
}

test "directional movement hann movement selection and reset" {
    const testing = std.testing;
    var subject = try DirectionalMovementHann.init(testing.allocator, .{ .length = 1 });
    defer subject.deinit();
    for (0..2) |_| {
        try testing.expect(!subject.isPrimed());
        try testing.expect(std.math.isNan(subject.update(10, 8)));
        try testing.expectEqual(3.0, subject.update(13, 6));
        try testing.expectEqual(3.0, subject.state().plus_dm);
        try testing.expectEqual(0.0, subject.update(14, 5));
        try testing.expectEqual(0.0, subject.update(13, 6));
        try testing.expectEqual(-3.0, subject.update(14, 3));
        try testing.expectEqual(DirectionalMovementHannState{
            .upper_move = 1,
            .lower_move = 3,
            .plus_dm = 0,
            .minus_dm = 3,
            .ema = -3,
            .dmh = -3,
        }, subject.state());
        subject.reset();
        try testing.expectEqual(0.0, subject.state().ema);
        try testing.expect(std.math.isNan(subject.value()));
    }
}

test "directional movement hann skipped and rejected updates are atomic" {
    const testing = std.testing;
    var subject = try DirectionalMovementHann.init(testing.allocator, .{ .length = 1 });
    defer subject.deinit();
    try testing.expect(std.math.isNan(subject.update(nan, 0)));
    try testing.expect(std.math.isNan(subject.update(0, 0)));
    try testing.expectEqual(1.0, subject.update(1, 0));
    const before = subject.state();
    try testing.expect(std.math.isNan(subject.update(0, nan)));
    try testing.expectEqual(before, subject.state());
    const infinity = std.math.inf(f64);
    for ([_][2]f64{ .{ infinity, 0 }, .{ 0, -infinity }, .{ 1, 2 } }) |prices| {
        try testing.expectError(error.InvalidSample, subject.tryUpdate(prices[0], prices[1]));
        try testing.expectEqual(before, subject.state());
    }
    try testing.expectError(error.NumericOverflow, subject.tryUpdate(1e308, 0));
    try testing.expectEqual(before, subject.state());
    try testing.expectEqual(1.0, subject.update(2, 0));

    subject.reset();
    try testing.expect(std.math.isNan(subject.update(-1e308, -1e308)));
    try testing.expectError(error.NumericOverflow, subject.tryUpdate(1e308, 1e308));
    try testing.expect(!subject.isPrimed());
    try testing.expectEqual(0.0, subject.update(-1e308, -1e308));
}

test "directional movement hann entity adapters" {
    const testing = std.testing;
    var subject = try DirectionalMovementHann.init(testing.allocator, .{ .length = 1 });
    defer subject.deinit();
    const interface = subject.indicator();
    const time = 123;

    _ = interface.updateBar(&.{ .time = 0, .open = 0, .high = 10, .low = 8, .close = 0, .volume = 0 });
    const bar = interface.updateBar(&.{ .time = time, .open = 0, .high = 13, .low = 6, .close = 0, .volume = 0 });
    subject.reset();
    _ = interface.updateQuote(&.{ .time = 0, .ask_price = 10, .bid_price = 8, .ask_size = 0, .bid_size = 0 });
    const quote = interface.updateQuote(&.{ .time = time, .ask_price = 13, .bid_price = 6, .ask_size = 0, .bid_size = 0 });
    subject.reset();
    _ = interface.updateScalar(&.{ .time = 0, .value = 10 });
    const scalar = interface.updateScalar(&.{ .time = time, .value = 13 });
    subject.reset();
    _ = interface.updateTrade(&.{ .time = 0, .price = 10, .volume = 0 });
    const trade = interface.updateTrade(&.{ .time = time, .price = 7, .volume = 0 });

    for ([_]OutputArray{ bar, quote, scalar, trade }, [_]f64{ 3, 3, 3, -3 }) |output, expected| {
        try testing.expectEqual(1, output.len);
        try testing.expectEqual(entities.Scalar{ .time = time, .value = expected }, output.values[0].scalar);
    }
}
