//! John F. Ehlers' Modified Relative Strength Index (2013, Listing 7-5).

const std = @import("std");
const entities = @import("entities");
const buildMetadata = @import("../../core/build_metadata.zig").buildMetadata;
const componentTripleMnemonic = @import("../../core/component_triple_mnemonic.zig").componentTripleMnemonic;
const indicator_mod = @import("../../core/indicator.zig");
const LineIndicator = @import("../../core/line_indicator.zig").LineIndicator;
const Metadata = @import("../../core/metadata.zig").Metadata;
const output_metadata = @import("../../core/output_metadata.zig");
const roof_filter = @import("../roof_filter.zig");

const math = std.math;
const Indicator = indicator_mod.Indicator;
const OutputArray = indicator_mod.OutputArray;
const bar_component = entities.bar_component;
const quote_component = entities.quote_component;
const trade_component = entities.trade_component;

/// Parameters for Ehlers' Modified Relative Strength Index.
pub const ModifiedRelativeStrengthIndexParams = struct {
    /// Number of filtered changes, at least one.
    length: usize = 10,
    /// Real two-pole high-pass period, at least five.
    highpass_period: f64 = 48.0,
    /// Real SuperSmoother period shared by both stages, at least two.
    smoothing_period: f64 = 10.0,
    /// Bar component, defaulting to Close.
    bar_component: ?bar_component.BarComponent = null,
    /// Quote component, defaulting to Mid.
    quote_component: ?quote_component.QuoteComponent = null,
    /// Trade component, defaulting to Price.
    trade_component: ?trade_component.TradeComponent = null,
};

/// Describes the Modified Relative Strength Index output.
pub const ModifiedRelativeStrengthIndexOutput = enum(u8) {
    /// The unclipped SuperSmoother output of the fraction-scale RSI.
    value = 1,
};

/// Diagnostic values from the latest accepted sample.
pub const ModifiedRelativeStrengthIndexState = struct {
    high_pass: f64 = 0.0,
    filtered: f64 = 0.0,
    closes_up: f64 = 0.0,
    closes_down: f64 = 0.0,
    denominator: f64 = 0.0,
    raw_ratio: f64 = 0.0,
    value: f64 = 0.0,
    smoothing_updated: bool = false,
};

pub const Error = std.mem.Allocator.Error || roof_filter.Error || error{
    InvalidLength,
    InvalidSample,
    MnemonicTooLong,
};

/// Returns the configured Modified Relative Strength Index mnemonic in the provided storage.
pub fn mnemonic(storage: []u8, params: ModifiedRelativeStrengthIndexParams) Error![]const u8 {
    var suffix_buffer: [64]u8 = undefined;
    const suffix = componentTripleMnemonic(
        &suffix_buffer,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    return std.fmt.bufPrint(storage, "modrsi({d}, {d}, {d}{s})", .{
        params.length, params.highpass_period, params.smoothing_period, suffix,
    }) catch error.MnemonicTooLong;
}

/// Smooths the finite-window gain fraction of a two-pole roofing filter.
pub const ModifiedRelativeStrengthIndex = struct {
    allocator: std.mem.Allocator,
    line: LineIndicator,
    configuration: ModifiedRelativeStrengthIndexParams,
    roof: roof_filter.RoofFilter,
    history: []f64,
    next_index: usize = 0,
    sample_count: usize = 0,
    older_value: f64 = 0.0,
    last_state: ModifiedRelativeStrengthIndexState = .{},
    mnemonic_storage: [output_metadata.max_mnemonic_len]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [output_metadata.max_description_len]u8 = undefined,
    description_len: usize = 0,

    pub fn init(allocator: std.mem.Allocator, params: ModifiedRelativeStrengthIndexParams) Error!ModifiedRelativeStrengthIndex {
        const length = params.length;
        if (length == 0 or length > math.maxInt(usize) / @sizeOf(f64)) return error.InvalidLength;

        const roof = try roof_filter.RoofFilter.init(params.highpass_period, params.smoothing_period);
        const history = try allocator.alloc(f64, length);
        errdefer allocator.free(history);
        @memset(history, 0.0);

        var instance: ModifiedRelativeStrengthIndex = .{
            .allocator = allocator,
            .line = LineIndicator.new("", "", params.bar_component, params.quote_component, params.trade_component),
            .configuration = params,
            .roof = roof,
            .history = history,
        };
        const label = try mnemonic(&instance.mnemonic_storage, params);
        instance.mnemonic_len = label.len;
        instance.description_len = (std.fmt.bufPrint(
            &instance.description_storage,
            "Modified Relative Strength Index (MODRSI) {s}",
            .{label},
        ) catch return error.MnemonicTooLong).len;
        return instance;
    }

    pub fn deinit(self: *ModifiedRelativeStrengthIndex) void {
        self.allocator.free(self.history);
    }

    /// Rebinds the line's string slices after moving this indicator.
    pub fn fixSlices(self: *ModifiedRelativeStrengthIndex) void {
        self.line.mnemonic = self.mnemonic_storage[0..self.mnemonic_len];
        self.line.description = self.description_storage[0..self.description_len];
    }

    pub fn parameters(self: *const ModifiedRelativeStrengthIndex) ModifiedRelativeStrengthIndexParams {
        return self.configuration;
    }

    pub fn warmupBars(self: *const ModifiedRelativeStrengthIndex) usize {
        return self.configuration.length + 1;
    }

    pub fn samplesSeen(self: *const ModifiedRelativeStrengthIndex) usize {
        return self.sample_count;
    }

    pub fn isPrimed(self: *const ModifiedRelativeStrengthIndex) bool {
        return self.sample_count > self.warmupBars();
    }

    pub fn value(self: *const ModifiedRelativeStrengthIndex) f64 {
        return if (self.isPrimed()) self.last_state.value else math.nan(f64);
    }

    pub fn state(self: *const ModifiedRelativeStrengthIndex) ModifiedRelativeStrengthIndexState {
        return self.last_state;
    }

    /// Restores zero prehistory for the configured filters and lookback.
    pub fn reset(self: *ModifiedRelativeStrengthIndex) void {
        self.roof.reset();
        @memset(self.history, 0.0);
        self.next_index = 0;
        self.sample_count = 0;
        self.older_value = 0.0;
        self.last_state = .{};
    }

    /// Processes a finite sample or skips a missing NaN.
    pub fn tryUpdate(self: *ModifiedRelativeStrengthIndex, sample: f64) Error!f64 {
        if (math.isNan(sample)) return math.nan(f64);
        if (!math.isFinite(sample)) return error.InvalidSample;
        const candidate = try self.roof.candidate(sample);

        const length = self.history.len;
        var index = self.next_index;
        var newer = candidate.filtered;
        var closes_up: f64 = 0.0;
        var closes_down: f64 = 0.0;
        for (0..length) |_| {
            index = if (index == 0) length - 1 else index - 1;
            const older = self.history[index];
            if (newer > older) {
                closes_up += newer - older;
            } else if (newer < older) {
                closes_down += older - newer;
            }
            newer = older;
        }

        const denominator = closes_up + closes_down;
        const previous = self.last_state;
        const raw_ratio = if (denominator != 0.0) closes_up / denominator else previous.raw_ratio;
        const smoothing_updated = denominator != 0.0 and previous.denominator != 0.0;
        const result = if (smoothing_updated)
            self.roof.smooth(raw_ratio, previous.raw_ratio, previous.value, self.older_value)
        else
            previous.value;
        if (!math.isFinite(closes_up) or !math.isFinite(closes_down) or !math.isFinite(denominator) or
            !math.isFinite(raw_ratio) or !math.isFinite(result)) return error.NumericOverflow;

        self.roof.commit(sample, candidate.high, candidate.filtered);
        self.history[self.next_index] = candidate.filtered;
        self.next_index = (self.next_index + 1) % length;
        // The output lags advance even when the denominator guard holds the value.
        self.older_value = previous.value;
        self.last_state = .{
            .high_pass = candidate.high,
            .filtered = candidate.filtered,
            .closes_up = closes_up,
            .closes_down = closes_down,
            .denominator = denominator,
            .raw_ratio = raw_ratio,
            .value = result,
            .smoothing_updated = smoothing_updated,
        };
        self.sample_count += 1;
        return self.value();
    }

    /// Processes one sample and panics on invalid input or arithmetic overflow.
    pub fn update(self: *ModifiedRelativeStrengthIndex, sample: f64) f64 {
        return self.tryUpdate(sample) catch |err| @panic(@errorName(err));
    }

    pub fn getMetadata(self: *const ModifiedRelativeStrengthIndex, out: *Metadata) void {
        const label = self.mnemonic_storage[0..self.mnemonic_len];
        const description = self.description_storage[0..self.description_len];
        buildMetadata(out, .modified_relative_strength_index, label, description, &.{
            .{ .mnemonic = label, .description = description },
        });
    }

    pub fn updateScalar(self: *ModifiedRelativeStrengthIndex, sample: *const entities.Scalar) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(sample.value));
    }

    pub fn updateBar(self: *ModifiedRelativeStrengthIndex, sample: *const entities.Bar) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(self.line.extractBar(sample)));
    }

    pub fn updateQuote(self: *ModifiedRelativeStrengthIndex, sample: *const entities.Quote) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(self.line.extractQuote(sample)));
    }

    pub fn updateTrade(self: *ModifiedRelativeStrengthIndex, sample: *const entities.Trade) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(self.line.extractTrade(sample)));
    }

    const vtable = Indicator.GenVTable(ModifiedRelativeStrengthIndex);

    pub fn indicator(self: *ModifiedRelativeStrengthIndex) Indicator {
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

test "MODRSI matches all reference parameter combinations" {
    const input = data.testInput();
    const cases = [_]struct { params: ModifiedRelativeStrengthIndexParams, expected: [252]f64 }{
        .{ .params = .{ .length = 10, .highpass_period = 48, .smoothing_period = 10 }, .expected = data.expectedL10_HP48_LP10_VALUE() },
        .{ .params = .{ .length = 1, .highpass_period = 48, .smoothing_period = 10 }, .expected = data.expectedL1_HP48_LP10_VALUE() },
        .{ .params = .{ .length = 2, .highpass_period = 48, .smoothing_period = 10 }, .expected = data.expectedL2_HP48_LP10_VALUE() },
        .{ .params = .{ .length = 5, .highpass_period = 48, .smoothing_period = 10 }, .expected = data.expectedL5_HP48_LP10_VALUE() },
        .{ .params = .{ .length = 14, .highpass_period = 48, .smoothing_period = 10 }, .expected = data.expectedL14_HP48_LP10_VALUE() },
        .{ .params = .{ .length = 20, .highpass_period = 48, .smoothing_period = 10 }, .expected = data.expectedL20_HP48_LP10_VALUE() },
        .{ .params = .{ .length = 40, .highpass_period = 48, .smoothing_period = 10 }, .expected = data.expectedL40_HP48_LP10_VALUE() },
        .{ .params = .{ .length = 10, .highpass_period = 48, .smoothing_period = 10.5 }, .expected = data.expectedL10_HP48_LP10_5_VALUE() },
        .{ .params = .{ .length = 10, .highpass_period = 80, .smoothing_period = 20 }, .expected = data.expectedL10_HP80_LP20_VALUE() },
        .{ .params = .{ .length = 5, .highpass_period = 24, .smoothing_period = 6 }, .expected = data.expectedL5_HP24_LP6_VALUE() },
        .{ .params = .{ .length = 250, .highpass_period = 48, .smoothing_period = 10 }, .expected = data.expectedL250_HP48_LP10_VALUE() },
        .{ .params = .{ .length = 251, .highpass_period = 48, .smoothing_period = 10 }, .expected = data.expectedL251_HP48_LP10_VALUE() },
    };
    for (cases) |case| {
        var subject = try ModifiedRelativeStrengthIndex.init(testing.allocator, case.params);
        defer subject.deinit();
        try testing.expectEqual(case.params, subject.parameters());
        try testing.expectEqual(case.params.length + 1, subject.warmupBars());
        for (input, case.expected, 0..) |sample, expected, i| {
            try compare(subject.update(sample), expected);
            try compare(subject.value(), expected);
            try testing.expectEqual(i + 1, subject.samplesSeen());
            try testing.expectEqual(i >= subject.warmupBars(), subject.isPrimed());
        }
    }
}

test "MODRSI guards both denominators and advances held feedback" {
    var subject = try ModifiedRelativeStrengthIndex.init(testing.allocator, .{ .length = 1 });
    defer subject.deinit();
    try compare(subject.update(0), math.nan(f64));
    try compare(subject.update(1), math.nan(f64));
    try testing.expect(subject.state().high_pass > 0);
    try testing.expect(subject.state().filtered > 0);
    try testing.expectEqual(1.0, subject.state().raw_ratio);
    try testing.expectEqual(0.0, subject.state().value);
    try testing.expect(!subject.state().smoothing_updated);
    try testing.expect(subject.update(2) > 0);
    try testing.expect(subject.state().smoothing_updated);

    // Seed output feedback and feed an exactly flat roofing window.
    subject.reset();
    subject.last_state = .{ .denominator = 1, .raw_ratio = 0.6, .value = 0.4 };
    subject.older_value = 0.3;
    _ = subject.update(0);
    try testing.expectEqual(0.0, subject.state().denominator);
    try testing.expectEqual(0.6, subject.state().raw_ratio);
    try testing.expectEqual(0.4, subject.state().value);
    try testing.expectEqual(0.4, subject.older_value);
    try testing.expect(!subject.state().smoothing_updated);
}

test "MODRSI keeps overshoot and replays the same values after reset" {
    var subject = try ModifiedRelativeStrengthIndex.init(testing.allocator, .{ .length = 5 });
    defer subject.deinit();
    for (0..2) |_| {
        var below = false;
        var above = false;
        for (data.testInput(), data.expectedL5_HP48_LP10_VALUE()) |sample, expected| {
            const actual = subject.update(sample);
            try compare(actual, expected);
            below = below or actual < 0;
            above = above or actual > 1;
        }
        try testing.expect(below and above);
        subject.reset();
        try testing.expect(!subject.isPrimed());
        try testing.expectEqual(0, subject.samplesSeen());
        try compare(subject.value(), math.nan(f64));
        try testing.expectEqual(ModifiedRelativeStrengthIndexState{}, subject.state());
    }
}

test "MODRSI missing and rejected samples preserve accepted state" {
    var subject = try ModifiedRelativeStrengthIndex.init(testing.allocator, .{});
    defer subject.deinit();
    var control = try ModifiedRelativeStrengthIndex.init(testing.allocator, .{});
    defer control.deinit();
    for (data.testInput(), 0..) |sample, i| {
        if (i == 0 or i == 9 or i == 15) {
            const snapshot = subject.state();
            const old_value = subject.value();
            const count = subject.samplesSeen();
            try compare(subject.update(math.nan(f64)), math.nan(f64));
            try testing.expectError(error.InvalidSample, subject.tryUpdate(math.inf(f64)));
            try testing.expectError(error.InvalidSample, subject.tryUpdate(-math.inf(f64)));
            try testing.expectEqual(snapshot, subject.state());
            try testing.expectEqual(count, subject.samplesSeen());
            try compare(subject.value(), old_value);
        }
        try compare(subject.update(sample), control.update(sample));
    }
    try compare(subject.update(8e307), control.update(8e307));
    const snapshot = subject.state();
    try testing.expectError(error.NumericOverflow, subject.tryUpdate(-1.7e308));
    try testing.expectEqual(snapshot, subject.state());
    try compare(subject.update(90), control.update(90));
    try testing.expectEqual(subject.state(), control.state());
}

test "MODRSI downstream overflow leaves roofing history intact" {
    var subject = try ModifiedRelativeStrengthIndex.init(testing.allocator, .{ .length = 2 });
    defer subject.deinit();
    var control = try ModifiedRelativeStrengthIndex.init(testing.allocator, .{ .length = 2 });
    defer control.deinit();
    subject.history[0] = -1e308;
    subject.history[1] = 1e308;
    try testing.expectError(error.NumericOverflow, subject.tryUpdate(1));
    try testing.expectEqual(0, subject.samplesSeen());
    try testing.expectEqualSlices(f64, &.{ -1e308, 1e308 }, subject.history);
    @memset(subject.history, 0.0);
    _ = subject.update(1);
    _ = control.update(1);
    try testing.expectEqual(subject.state(), control.state());
}

test "MODRSI routes scalar and configured entity inputs with their timestamps" {
    var subject = try ModifiedRelativeStrengthIndex.init(testing.allocator, .{
        .bar_component = .open,
        .quote_component = .bid,
        .trade_component = .volume,
    });
    defer subject.deinit();
    for (0..4) |kind| {
        subject.reset();
        for (data.testInput(), data.expectedL10_HP48_LP10_VALUE(), 0..) |sample, expected, i| {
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

test "MODRSI metadata describes the scalar output and component mnemonics" {
    for ([_]struct { params: ModifiedRelativeStrengthIndexParams, expected: []const u8 }{
        .{ .params = .{}, .expected = "modrsi(10, 48, 10)" },
        .{ .params = .{ .smoothing_period = 10.5, .bar_component = .open }, .expected = "modrsi(10, 48, 10.5, o)" },
        .{ .params = .{ .quote_component = .bid }, .expected = "modrsi(10, 48, 10, b)" },
        .{ .params = .{ .trade_component = .volume }, .expected = "modrsi(10, 48, 10, v)" },
        .{ .params = .{ .bar_component = .open, .quote_component = .bid }, .expected = "modrsi(10, 48, 10, o, b)" },
        .{ .params = .{ .bar_component = .open, .trade_component = .volume }, .expected = "modrsi(10, 48, 10, o, v)" },
        .{ .params = .{ .quote_component = .bid, .trade_component = .volume }, .expected = "modrsi(10, 48, 10, b, v)" },
    }) |case| {
        var subject = try ModifiedRelativeStrengthIndex.init(testing.allocator, case.params);
        defer subject.deinit();
        var metadata: Metadata = undefined;
        subject.getMetadata(&metadata);
        try testing.expectEqual(.modified_relative_strength_index, metadata.identifier);
        try testing.expectEqualStrings(case.expected, metadata.mnemonic);
        try testing.expect(std.mem.startsWith(u8, metadata.description, "Modified Relative Strength Index (MODRSI) "));
        try testing.expectEqual(1, metadata.outputs_len);
        try testing.expectEqual(.scalar, metadata.outputs_buf[0].shape);
        try testing.expectEqual(@backingInt(ModifiedRelativeStrengthIndexOutput.value), metadata.outputs_buf[0].kind);
        try testing.expectEqualStrings(case.expected, metadata.outputs_buf[0].mnemonic);
    }
}
