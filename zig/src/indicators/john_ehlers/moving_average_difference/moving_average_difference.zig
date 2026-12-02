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
const adaptivity_mod = @import("../../core/adaptivity.zig");
const build_metadata_mod = @import("../../core/build_metadata.zig");
const component_triple_mnemonic_mod = @import("../../core/component_triple_mnemonic.zig");
const descriptor_mod = @import("../../core/descriptor.zig");
const identifier_mod = @import("../../core/identifier.zig");
const indicator_mod = @import("../../core/indicator.zig");
const input_requirement_mod = @import("../../core/input_requirement.zig");
const line_indicator_mod = @import("../../core/line_indicator.zig");
const metadata_mod = @import("../../core/metadata.zig");
const shape_mod = @import("../../core/outputs/shape.zig");
const pane_mod = @import("../../core/pane.zig");
const role_mod = @import("../../core/role.zig");
const volume_usage_mod = @import("../../core/volume_usage.zig");

const OutputArray = indicator_mod.OutputArray;
const LineIndicator = line_indicator_mod.LineIndicator;
const Identifier = identifier_mod.Identifier;
const Metadata = metadata_mod.Metadata;

const mnemonic_buffer_size: usize = 64;
const description_buffer_size: usize = 128;

/// Output series identifiers for Ehlers' Moving Average Difference (MAD) indicator.
pub const MovingAverageDifferenceOutput = enum(u8) {
    value = 1,
};

/// Parameters for Ehlers' Moving Average Difference (MAD) indicator (TASC October 2021).
pub const MovingAverageDifferenceParams = struct {
    short_length: i32 = 8,
    long_length: i32 = 23,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = MovingAverageDifferenceParams;

/// Returns Ehlers' October 2021 TASC default parameters (`short_length = 8, long_length = 23`).
pub fn defaultParams() MovingAverageDifferenceParams {
    return .{};
}

/// Error set returned by fallible MovingAverageDifference constructors and streaming updates.
pub const Error = error{
    InvalidLength,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
    OutOfMemory,
};

/// Diagnostic snapshot of committed internal MAD state.
pub const MovingAverageDifferenceState = struct {
    short_average: f64,
    long_average: f64,
    difference: f64,
    mad: f64,
};

/// Validated runtime configuration for MovingAverageDifference.
pub const ResolvedParams = struct {
    short_length: usize,
    long_length: usize,
};

fn emptyState() MovingAverageDifferenceState {
    const nan_value = math.nan(f64);
    return .{
        .short_average = nan_value,
        .long_average = nan_value,
        .difference = nan_value,
        .mad = nan_value,
    };
}

/// Formats the canonical mnemonic for Moving Average Difference into `buffer`.
pub fn mnemonic(buffer: []u8, params: MovingAverageDifferenceParams) Error![]const u8 {
    var triple_storage: [64]u8 = undefined;
    const suffix = component_triple_mnemonic_mod.componentTripleMnemonic(
        &triple_storage,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    return std.fmt.bufPrint(buffer, "mad({d}, {d}{s})", .{
        params.short_length,
        params.long_length,
        suffix,
    }) catch return error.MnemonicTooLong;
}

pub const formatMnemonic = mnemonic;

/// Ehlers' Moving Average Difference (MAD) percentage SMA spread oscillator.
pub const MovingAverageDifference = struct {
    allocator: std.mem.Allocator,
    line: LineIndicator,
    resolved: ResolvedParams,
    capacity: usize,

    prices: []f64,
    price_count: usize = 0,
    next_index: usize = 0,
    samples_seen: usize = 0,
    primed: bool = false,
    current_value: f64 = math.nan(f64),
    state_snapshot: MovingAverageDifferenceState = emptyState(),

    mnemonic_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [description_buffer_size]u8 = undefined,
    description_len: usize = 0,

    /// Constructs a validated MovingAverageDifference instance using `allocator` for the circular history.
    pub fn init(
        allocator: std.mem.Allocator,
        params: MovingAverageDifferenceParams,
    ) Error!MovingAverageDifference {
        if (params.short_length < 1 or params.long_length < 1) {
            return error.InvalidLength;
        }
        const short_len: usize = @intCast(params.short_length);
        const long_len: usize = @intCast(params.long_length);
        const capacity: usize = @max(short_len, long_len);

        var mnemonic_storage: [mnemonic_buffer_size]u8 = undefined;
        const mnemonic_slice = try mnemonic(&mnemonic_storage, params);
        const mnemonic_len = mnemonic_slice.len;

        var description_storage: [description_buffer_size]u8 = undefined;
        const description_slice = std.fmt.bufPrint(
            &description_storage,
            "Moving Average Difference {s}",
            .{mnemonic_slice},
        ) catch return error.MnemonicTooLong;
        const description_len = description_slice.len;

        const prices = allocator.alloc(f64, capacity) catch return error.OutOfMemory;
        @memset(prices, 0.0);

        return .{
            .allocator = allocator,
            .line = LineIndicator.new(
                mnemonic_storage[0..mnemonic_len],
                description_storage[0..description_len],
                params.bar_component,
                params.quote_component,
                params.trade_component,
            ),
            .resolved = .{
                .short_length = short_len,
                .long_length = long_len,
            },
            .capacity = capacity,
            .prices = prices,
            .price_count = 0,
            .next_index = 0,
            .samples_seen = 0,
            .primed = false,
            .current_value = math.nan(f64),
            .state_snapshot = emptyState(),
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = mnemonic_len,
            .description_storage = description_storage,
            .description_len = description_len,
        };
    }

    /// Constructs a MovingAverageDifference instance with default parameters (`short_length = 8, long_length = 23`).
    pub fn initDefault(allocator: std.mem.Allocator) Error!MovingAverageDifference {
        return init(allocator, defaultParams());
    }

    /// Frees heap memory owned by this indicator.
    pub fn deinit(self: *MovingAverageDifference) void {
        self.allocator.free(self.prices);
    }

    /// Rebinds internal string slices after moving `MovingAverageDifference` in memory.
    pub fn fixSlices(self: *MovingAverageDifference) void {
        self.line.mnemonic = self.mnemonic_storage[0..self.mnemonic_len];
        self.line.description = self.description_storage[0..self.description_len];
    }

    /// Clears streaming state while preserving configuration.
    pub fn reset(self: *MovingAverageDifference) void {
        @memset(self.prices, 0.0);
        self.price_count = 0;
        self.next_index = 0;
        self.samples_seen = 0;
        self.primed = false;
        self.current_value = math.nan(f64);
        self.state_snapshot = emptyState();
    }

    pub fn mnemonicText(self: *const MovingAverageDifference) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    pub fn descriptionText(self: *const MovingAverageDifference) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn parameters(self: *const MovingAverageDifference) ResolvedParams {
        return self.resolved;
    }

    pub fn shortLength(self: *const MovingAverageDifference) usize {
        return self.resolved.short_length;
    }

    pub fn longLength(self: *const MovingAverageDifference) usize {
        return self.resolved.long_length;
    }

    pub fn warmupBars(self: *const MovingAverageDifference) usize {
        return self.capacity - 1;
    }

    pub fn samplesSeen(self: *const MovingAverageDifference) usize {
        return self.samples_seen;
    }

    pub fn value(self: *const MovingAverageDifference) f64 {
        return self.current_value;
    }

    pub fn shortAverage(self: *const MovingAverageDifference) f64 {
        return self.state_snapshot.short_average;
    }

    pub fn longAverage(self: *const MovingAverageDifference) f64 {
        return self.state_snapshot.long_average;
    }

    pub fn difference(self: *const MovingAverageDifference) f64 {
        return self.state_snapshot.difference;
    }

    pub fn isPrimed(self: *const MovingAverageDifference) bool {
        return self.primed;
    }

    pub fn state(self: *const MovingAverageDifference) MovingAverageDifferenceState {
        return self.state_snapshot;
    }

    /// Populates `out` with indicator metadata from the descriptor registry.
    pub fn getMetadata(self: *const MovingAverageDifference, out: *Metadata) void {
        const mnem = self.mnemonicText();
        const desc = self.descriptionText();
        build_metadata_mod.buildMetadata(
            out,
            .moving_average_difference,
            mnem,
            desc,
            &[_]build_metadata_mod.OutputText{
                .{ .mnemonic = mnem, .description = desc },
            },
        );
    }

    fn computeAverage(
        self: *const MovingAverageDifference,
        newest_price: f64,
        new_count: usize,
        write_index: usize,
        window_length: usize,
    ) Error!f64 {
        if (new_count < window_length) {
            return math.nan(f64);
        }
        var sum: f64 = 0.0 + newest_price;
        const capacity = self.capacity;
        var lag: usize = 1;
        while (lag < window_length) : (lag += 1) {
            const ring_index = (write_index + capacity - lag) % capacity;
            sum = sum + self.prices[ring_index];
        }
        if (!math.isFinite(sum)) {
            return error.NumericOverflow;
        }
        return sum / @as(f64, @floatFromInt(window_length));
    }

    /// Consumes one scalar sample with transactional validation and returns the percentage MAD value.
    pub fn tryUpdate(self: *MovingAverageDifference, sample: f64) Error!f64 {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        if (math.isNan(sample)) {
            return math.nan(f64);
        }

        const capacity = self.capacity;
        const write_index = self.next_index;
        const new_count: usize = if (self.price_count < capacity) self.price_count + 1 else capacity;
        const new_next: usize = (write_index + 1) % capacity;
        const now_primed = new_count == capacity;

        const short_average = try self.computeAverage(
            sample,
            new_count,
            write_index,
            self.resolved.short_length,
        );
        const long_average = try self.computeAverage(
            sample,
            new_count,
            write_index,
            self.resolved.long_length,
        );

        var difference_value: f64 = math.nan(f64);
        var mad_value: f64 = math.nan(f64);
        if (now_primed) {
            difference_value = short_average - long_average;
            if (!math.isFinite(difference_value)) {
                return error.NumericOverflow;
            }
            if (long_average != 0.0) {
                mad_value = 100.0 * difference_value / long_average;
                if (!math.isFinite(mad_value)) {
                    return error.NumericOverflow;
                }
            }
        }

        self.prices[write_index] = sample;
        self.price_count = new_count;
        self.next_index = new_next;
        self.samples_seen += 1;
        self.primed = now_primed;
        self.current_value = mad_value;
        self.state_snapshot = .{
            .short_average = short_average,
            .long_average = long_average,
            .difference = difference_value,
            .mad = mad_value,
        };
        return mad_value;
    }

    /// Consumes one scalar sample and returns the percentage MAD value.
    pub fn update(self: *MovingAverageDifference, sample: f64) f64 {
        return self.tryUpdate(sample) catch @panic("MovingAverageDifference.update: sample must be finite or NaN without overflow");
    }

    pub fn updateScalar(self: *MovingAverageDifference, sample: *const Scalar) OutputArray {
        const computed = self.update(sample.value);
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateBar(self: *MovingAverageDifference, sample: *const Bar) OutputArray {
        const computed = self.update(self.line.extractBar(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateQuote(self: *MovingAverageDifference, sample: *const Quote) OutputArray {
        const computed = self.update(self.line.extractQuote(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateTrade(self: *MovingAverageDifference, sample: *const Trade) OutputArray {
        const computed = self.update(self.line.extractTrade(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn indicator(self: *MovingAverageDifference) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(MovingAverageDifference);
};

const testing = std.testing;
const testdata = @import("testdata.zig");

const fixture_tolerance: f64 = 5e-13;
const exact_tolerance: f64 = 1e-14;

const ReferenceCase = struct {
    short_length: i32,
    long_length: i32,
    expected: [252]f64,
};

fn buildReferenceCases() [16]ReferenceCase {
    return .{
        .{ .short_length = 8, .long_length = 23, .expected = testdata.expectedSL8_LL23() },
        .{ .short_length = 5, .long_length = 20, .expected = testdata.expectedSL5_LL20() },
        .{ .short_length = 5, .long_length = 30, .expected = testdata.expectedSL5_LL30() },
        .{ .short_length = 8, .long_length = 16, .expected = testdata.expectedSL8_LL16() },
        .{ .short_length = 1, .long_length = 2, .expected = testdata.expectedSL1_LL2() },
        .{ .short_length = 1, .long_length = 23, .expected = testdata.expectedSL1_LL23() },
        .{ .short_length = 2, .long_length = 3, .expected = testdata.expectedSL2_LL3() },
        .{ .short_length = 23, .long_length = 8, .expected = testdata.expectedSL23_LL8() },
        .{ .short_length = 5, .long_length = 10, .expected = testdata.expectedSL5_LL10() },
        .{ .short_length = 10, .long_length = 25, .expected = testdata.expectedSL10_LL25() },
        .{ .short_length = 15, .long_length = 30, .expected = testdata.expectedSL15_LL30() },
        .{ .short_length = 20, .long_length = 40, .expected = testdata.expectedSL20_LL40() },
        .{ .short_length = 30, .long_length = 60, .expected = testdata.expectedSL30_LL60() },
        .{ .short_length = 60, .long_length = 120, .expected = testdata.expectedSL60_LL120() },
        .{ .short_length = 126, .long_length = 252, .expected = testdata.expectedSL126_LL252() },
        .{ .short_length = 8, .long_length = 8, .expected = testdata.expectedSL8_LL8() },
    };
}

fn expectCloseOrNan(actual: f64, expected: f64, tolerance: f64) !void {
    if (math.isNan(expected)) {
        try testing.expect(math.isNan(actual));
        return;
    }
    try testing.expect(!math.isNan(actual));
    const scale = @max(@abs(actual), @abs(expected));
    const allowed = @max(tolerance, tolerance * scale);
    try testing.expect(@abs(actual - expected) <= allowed);
}

fn expectStateEqual(actual: MovingAverageDifferenceState, expected: MovingAverageDifferenceState) !void {
    try expectCloseOrNan(actual.short_average, expected.short_average, 0.0);
    try expectCloseOrNan(actual.long_average, expected.long_average, 0.0);
    try expectCloseOrNan(actual.difference, expected.difference, 0.0);
    try expectCloseOrNan(actual.mad, expected.mad, 0.0);
}

test "MovingAverageDifference: all 16 reference fixtures and partial diagnostics" {
    const input_close = testdata.testInput();
    const cases = buildReferenceCases();

    for (cases) |reference_case| {
        var subject = try MovingAverageDifference.init(testing.allocator, .{
            .short_length = reference_case.short_length,
            .long_length = reference_case.long_length,
        });
        defer subject.deinit();
        subject.fixSlices();

        const short_len: usize = @intCast(reference_case.short_length);
        const long_len: usize = @intCast(reference_case.long_length);
        const warmup: usize = @max(short_len, long_len) - 1;
        try testing.expectEqual(warmup, subject.warmupBars());

        for (input_close, 0..) |close_price, bar_index| {
            const computed = subject.update(close_price);
            try testing.expectEqual(bar_index >= warmup, subject.isPrimed());
            try testing.expectEqual(bar_index < warmup, math.isNan(computed));
            try testing.expectEqual(bar_index < short_len - 1, math.isNan(subject.shortAverage()));
            try testing.expectEqual(bar_index < long_len - 1, math.isNan(subject.longAverage()));
            try expectCloseOrNan(computed, reference_case.expected[bar_index], fixture_tolerance);
        }
    }
}

test "MovingAverageDifference: metadata, descriptor, and component mnemonics" {
    var default_indicator = try MovingAverageDifference.initDefault(testing.allocator);
    defer default_indicator.deinit();
    default_indicator.fixSlices();

    var meta: Metadata = undefined;
    default_indicator.getMetadata(&meta);
    try testing.expectEqual(Identifier.moving_average_difference, meta.identifier);
    try testing.expectEqualStrings("mad(8, 23)", meta.mnemonic);
    try testing.expectEqualStrings("Moving Average Difference mad(8, 23)", meta.description);
    try testing.expectEqual(@as(usize, 1), meta.outputs_len);
    try testing.expectEqual(@as(i32, @intFromEnum(MovingAverageDifferenceOutput.value)), meta.outputs_buf[0].kind);
    try testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[0].shape);
    try testing.expectEqualStrings("mad(8, 23)", meta.outputs_buf[0].mnemonic);
    try testing.expectEqualStrings("Moving Average Difference mad(8, 23)", meta.outputs_buf[0].description);

    const descriptor = descriptor_mod.descriptorOf(.moving_average_difference).?;
    try testing.expectEqualStrings("John Ehlers", descriptor.family);
    try testing.expectEqual(adaptivity_mod.Adaptivity.static_, descriptor.adaptivity);
    try testing.expectEqual(input_requirement_mod.InputRequirement.scalar_input, descriptor.input_requirement);
    try testing.expectEqual(volume_usage_mod.VolumeUsage.no_volume, descriptor.volume_usage);
    try testing.expectEqual(@as(usize, 1), descriptor.outputs.len);
    try testing.expectEqual(role_mod.Role.oscillator, descriptor.outputs[0].role);
    try testing.expectEqual(pane_mod.Pane.own, descriptor.outputs[0].pane);

    const MnemonicCase = struct {
        params: MovingAverageDifferenceParams,
        expected: []const u8,
    };
    const mnemonic_cases = [_]MnemonicCase{
        .{ .params = .{ .short_length = 5, .long_length = 20 }, .expected = "mad(5, 20)" },
        .{ .params = .{ .short_length = 5, .long_length = 20, .bar_component = .median }, .expected = "mad(5, 20, hl/2)" },
        .{ .params = .{ .short_length = 5, .long_length = 20, .quote_component = .bid }, .expected = "mad(5, 20, b)" },
        .{ .params = .{ .short_length = 5, .long_length = 20, .trade_component = .volume }, .expected = "mad(5, 20, v)" },
        .{ .params = .{ .short_length = 5, .long_length = 20, .bar_component = .open, .quote_component = .bid }, .expected = "mad(5, 20, o, b)" },
        .{ .params = .{ .short_length = 5, .long_length = 20, .bar_component = .high, .trade_component = .volume }, .expected = "mad(5, 20, h, v)" },
        .{ .params = .{ .short_length = 5, .long_length = 20, .quote_component = .ask, .trade_component = .volume }, .expected = "mad(5, 20, a, v)" },
    };

    for (mnemonic_cases) |mnemonic_case| {
        var storage: [64]u8 = undefined;
        const formatted = try mnemonic(&storage, mnemonic_case.params);
        try testing.expectEqualStrings(mnemonic_case.expected, formatted);

        var instance = try MovingAverageDifference.init(testing.allocator, mnemonic_case.params);
        defer instance.deinit();
        instance.fixSlices();
        try testing.expectEqualStrings(mnemonic_case.expected, instance.mnemonicText());
    }
}

test "MovingAverageDifference: entity routing parity" {
    const input_open = testdata.testOpen();
    const input_high = testdata.testHigh();
    const input_low = testdata.testLow();
    const input_close = testdata.testInput();

    var direct_indicator = try MovingAverageDifference.initDefault(testing.allocator);
    defer direct_indicator.deinit();
    direct_indicator.fixSlices();

    var scalar_indicator = try MovingAverageDifference.initDefault(testing.allocator);
    defer scalar_indicator.deinit();
    scalar_indicator.fixSlices();

    var quote_indicator = try MovingAverageDifference.initDefault(testing.allocator);
    defer quote_indicator.deinit();
    quote_indicator.fixSlices();

    var trade_indicator = try MovingAverageDifference.initDefault(testing.allocator);
    defer trade_indicator.deinit();
    trade_indicator.fixSlices();

    var median_bar_indicator = try MovingAverageDifference.init(testing.allocator, .{
        .bar_component = .median,
    });
    defer median_bar_indicator.deinit();
    median_bar_indicator.fixSlices();

    var median_scalar_indicator = try MovingAverageDifference.initDefault(testing.allocator);
    defer median_scalar_indicator.deinit();
    median_scalar_indicator.fixSlices();

    for (input_close, 0..) |close_price, bar_index| {
        const timestamp: i64 = @intCast(bar_index);
        const direct = direct_indicator.update(close_price);

        const scalar_sample = Scalar{ .time = timestamp, .value = close_price };
        const quote_sample = Quote{
            .time = timestamp,
            .bid_price = close_price,
            .ask_price = close_price,
            .bid_size = 10.0,
            .ask_size = 10.0,
        };
        const trade_sample = Trade{ .time = timestamp, .price = close_price, .volume = 10.0 };
        const bar_sample = Bar{
            .time = timestamp,
            .open = input_open[bar_index],
            .high = input_high[bar_index],
            .low = input_low[bar_index],
            .close = close_price,
            .volume = 1000.0,
        };

        const scalar_out = scalar_indicator.updateScalar(&scalar_sample);
        const quote_out = quote_indicator.updateQuote(&quote_sample);
        const trade_out = trade_indicator.updateTrade(&trade_sample);
        const median_bar_out = median_bar_indicator.updateBar(&bar_sample);
        const median_direct = median_scalar_indicator.update(0.5 * (input_high[bar_index] + input_low[bar_index]));

        try expectCloseOrNan(scalar_out.values[0].scalar.value, direct, exact_tolerance);
        try expectCloseOrNan(quote_out.values[0].scalar.value, direct, exact_tolerance);
        try expectCloseOrNan(trade_out.values[0].scalar.value, direct, exact_tolerance);
        try expectCloseOrNan(median_bar_out.values[0].scalar.value, median_direct, exact_tolerance);
    }
}

test "MovingAverageDifference: zero denominator, reversed windows, linear trend, NaN skip, overflow, reset, and invalid params" {
    const input_close = testdata.testInput();
    const expected_default = testdata.expectedSL8_LL23();
    const expected_5_10 = testdata.expectedSL5_LL10();

    var zero_denom = try MovingAverageDifference.init(testing.allocator, .{
        .short_length = 1,
        .long_length = 2,
    });
    defer zero_denom.deinit();
    zero_denom.fixSlices();
    try testing.expect(math.isNan(zero_denom.update(1.0)));
    try testing.expect(math.isNan(zero_denom.update(-1.0)));
    try testing.expect(zero_denom.isPrimed());
    try testing.expectEqual(@as(f64, 0.0), zero_denom.longAverage());
    try testing.expectEqual(@as(f64, -1.0), zero_denom.difference());
    try expectCloseOrNan(zero_denom.update(3.0), 200.0, exact_tolerance);

    var forward = try MovingAverageDifference.init(testing.allocator, .{ .short_length = 8, .long_length = 23 });
    defer forward.deinit();
    forward.fixSlices();
    var reverse = try MovingAverageDifference.init(testing.allocator, .{ .short_length = 23, .long_length = 8 });
    defer reverse.deinit();
    reverse.fixSlices();
    for (input_close) |close_price| {
        const forward_value = forward.update(close_price);
        const reverse_value = reverse.update(close_price);
        if (forward.isPrimed()) {
            try testing.expectEqual(forward.shortAverage(), reverse.longAverage());
            try expectCloseOrNan(reverse_value, -100.0 * forward_value / (100.0 + forward_value), 1e-12);
        }
    }

    const factors = [_]f64{ 8.0, -1.0 };
    for (factors) |factor| {
        var scaled = try MovingAverageDifference.initDefault(testing.allocator);
        defer scaled.deinit();
        scaled.fixSlices();
        for (input_close, 0..) |close_price, bar_index| {
            try expectCloseOrNan(scaled.update(factor * close_price), expected_default[bar_index], exact_tolerance);
        }
    }

    var subject = try MovingAverageDifference.init(testing.allocator, .{ .short_length = 5, .long_length = 10 });
    defer subject.deinit();
    subject.fixSlices();
    for (input_close, 0..) |close_price, bar_index| {
        if (bar_index == 0 or bar_index == 3 or bar_index == 9 or bar_index == 50) {
            const before = subject.state();
            const seen_before = subject.samplesSeen();
            try testing.expect(math.isNan(subject.update(math.nan(f64))));
            try expectStateEqual(subject.state(), before);
            try testing.expectEqual(seen_before, subject.samplesSeen());
        }
        try expectCloseOrNan(subject.update(close_price), expected_5_10[bar_index], fixture_tolerance);
    }

    const snapshot = subject.state();
    try testing.expectError(error.InvalidSample, subject.tryUpdate(math.inf(f64)));
    try testing.expectError(error.InvalidSample, subject.tryUpdate(-math.inf(f64)));
    try expectStateEqual(subject.state(), snapshot);

    var overflow_probe = try MovingAverageDifference.init(testing.allocator, .{ .short_length = 1, .long_length = 2 });
    defer overflow_probe.deinit();
    overflow_probe.fixSlices();
    _ = overflow_probe.update(1e308);
    const overflow_snapshot = overflow_probe.state();
    try testing.expectError(error.NumericOverflow, overflow_probe.tryUpdate(1e308));
    try testing.expectEqual(@as(usize, 1), overflow_probe.samplesSeen());
    try expectStateEqual(overflow_probe.state(), overflow_snapshot);

    subject.reset();
    try testing.expect(!subject.isPrimed());
    try testing.expectEqual(@as(usize, 0), subject.samplesSeen());
    for (input_close, 0..) |close_price, bar_index| {
        try expectCloseOrNan(subject.update(close_price), expected_5_10[bar_index], fixture_tolerance);
    }

    try testing.expectError(error.InvalidLength, MovingAverageDifference.init(testing.allocator, .{ .short_length = 0, .long_length = 23 }));
    try testing.expectError(error.InvalidLength, MovingAverageDifference.init(testing.allocator, .{ .short_length = -1, .long_length = 23 }));
    try testing.expectError(error.InvalidLength, MovingAverageDifference.init(testing.allocator, .{ .short_length = 8, .long_length = 0 }));
    try testing.expectError(error.InvalidLength, MovingAverageDifference.init(testing.allocator, .{ .short_length = 8, .long_length = -5 }));
}
