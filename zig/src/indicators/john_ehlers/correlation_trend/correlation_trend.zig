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

/// Output series identifiers for Ehlers' Correlation Trend (CORT) indicator.
pub const CorrelationTrendOutput = enum(u8) {
    value = 1,
};

pub const Output = CorrelationTrendOutput;

/// Parameters for Ehlers' Correlation Trend (CORT) indicator (TASC May 2020).
pub const CorrelationTrendParams = struct {
    length: i32 = 20,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = CorrelationTrendParams;

/// Returns Ehlers' May 2020 TASC default parameters (`length = 20`).
pub fn defaultParams() CorrelationTrendParams {
    return .{};
}

/// Error set returned by fallible CorrelationTrend constructors and streaming updates.
pub const Error = error{
    InvalidLength,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
    OutOfMemory,
};

/// Diagnostic snapshot of committed internal CorrelationTrend state.
pub const CorrelationTrendState = struct {
    sum_x: f64,
    sum_y: f64,
    sum_xx: f64,
    sum_xy: f64,
    sum_yy: f64,
    numerator: f64,
    price_variance_term: f64,
    time_variance_term: f64,
    correlation: f64,
    variance_valid: bool,
};

/// Validated runtime configuration for CorrelationTrend.
pub const ResolvedParams = struct {
    length: usize,
};

fn emptyState() CorrelationTrendState {
    const nan_value = math.nan(f64);
    return .{
        .sum_x = nan_value,
        .sum_y = nan_value,
        .sum_xx = nan_value,
        .sum_xy = nan_value,
        .sum_yy = nan_value,
        .numerator = nan_value,
        .price_variance_term = nan_value,
        .time_variance_term = nan_value,
        .correlation = nan_value,
        .variance_valid = false,
    };
}

/// Formats the canonical mnemonic for Correlation Trend into `storage`.
pub fn mnemonic(storage: []u8, params: CorrelationTrendParams) Error![]const u8 {
    var triple_storage: [64]u8 = undefined;
    const suffix = component_triple_mnemonic_mod.componentTripleMnemonic(
        &triple_storage,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    return std.fmt.bufPrint(storage, "cort({d}{s})", .{
        params.length,
        suffix,
    }) catch return error.MnemonicTooLong;
}

pub const formatMnemonic = mnemonic;

/// Ehlers' Correlation Trend (CORT) Pearson price-versus-time correlation indicator (TASC May 2020).
pub const CorrelationTrend = struct {
    allocator: std.mem.Allocator,
    line: LineIndicator,
    resolved: ResolvedParams,

    prices: []f64,
    price_count: usize = 0,
    next_slot: usize = 0,
    samples_seen: usize = 0,
    primed: bool = false,
    stored_correlation: f64 = 0.0,
    current_value: f64 = math.nan(f64),
    state_snapshot: CorrelationTrendState = emptyState(),

    mnemonic_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [description_buffer_size]u8 = undefined,
    description_len: usize = 0,

    /// Constructs a validated CorrelationTrend instance using `allocator` for the circular history.
    pub fn init(
        allocator: std.mem.Allocator,
        params: CorrelationTrendParams,
    ) Error!CorrelationTrend {
        if (params.length < 1) {
            return error.InvalidLength;
        }
        const window_length: usize = @intCast(params.length);

        var mnemonic_storage: [mnemonic_buffer_size]u8 = undefined;
        const mnemonic_slice = try mnemonic(&mnemonic_storage, params);
        const mnemonic_len = mnemonic_slice.len;

        var description_storage: [description_buffer_size]u8 = undefined;
        const description_slice = std.fmt.bufPrint(
            &description_storage,
            "Correlation trend {s}",
            .{mnemonic_slice},
        ) catch return error.MnemonicTooLong;
        const description_len = description_slice.len;

        const prices = allocator.alloc(f64, window_length) catch return error.OutOfMemory;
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
                .length = window_length,
            },
            .prices = prices,
            .price_count = 0,
            .next_slot = 0,
            .samples_seen = 0,
            .primed = false,
            .stored_correlation = 0.0,
            .current_value = math.nan(f64),
            .state_snapshot = emptyState(),
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = mnemonic_len,
            .description_storage = description_storage,
            .description_len = description_len,
        };
    }

    /// Constructs a CorrelationTrend instance with default parameters (`length = 20`).
    pub fn initDefault(allocator: std.mem.Allocator) Error!CorrelationTrend {
        return init(allocator, defaultParams());
    }

    /// Frees heap memory owned by this indicator.
    pub fn deinit(self: *CorrelationTrend) void {
        self.allocator.free(self.prices);
    }

    /// Rebinds internal string slices after moving `CorrelationTrend` in memory.
    pub fn fixSlices(self: *CorrelationTrend) void {
        self.line.mnemonic = self.mnemonic_storage[0..self.mnemonic_len];
        self.line.description = self.description_storage[0..self.description_len];
    }

    /// Clears streaming state while preserving configuration.
    pub fn reset(self: *CorrelationTrend) void {
        @memset(self.prices, 0.0);
        self.price_count = 0;
        self.next_slot = 0;
        self.samples_seen = 0;
        self.primed = false;
        self.stored_correlation = 0.0;
        self.current_value = math.nan(f64);
        self.state_snapshot = emptyState();
    }

    pub fn mnemonicText(self: *const CorrelationTrend) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    pub fn descriptionText(self: *const CorrelationTrend) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn parameters(self: *const CorrelationTrend) ResolvedParams {
        return self.resolved;
    }

    pub fn length(self: *const CorrelationTrend) usize {
        return self.resolved.length;
    }

    pub fn warmupBars(self: *const CorrelationTrend) usize {
        return self.resolved.length - 1;
    }

    pub fn samplesSeen(self: *const CorrelationTrend) usize {
        return self.samples_seen;
    }

    pub fn value(self: *const CorrelationTrend) f64 {
        return self.current_value;
    }

    pub fn isPrimed(self: *const CorrelationTrend) bool {
        return self.primed;
    }

    pub fn state(self: *const CorrelationTrend) CorrelationTrendState {
        return self.state_snapshot;
    }

    /// Populates `out` with indicator metadata from the descriptor registry.
    pub fn getMetadata(self: *const CorrelationTrend, out: *Metadata) void {
        const mnem = self.mnemonicText();
        const desc = self.descriptionText();
        build_metadata_mod.buildMetadata(
            out,
            .correlation_trend,
            mnem,
            desc,
            &[_]build_metadata_mod.OutputText{
                .{ .mnemonic = mnem, .description = desc },
            },
        );
    }

    /// Consumes one scalar sample with transactional validation and returns the Pearson correlation value.
    pub fn tryUpdate(self: *CorrelationTrend, sample: f64) Error!f64 {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        if (math.isNan(sample)) {
            return math.nan(f64);
        }

        const window_length = self.resolved.length;
        const write_slot = self.next_slot;
        const new_count = if (self.price_count < window_length) self.price_count + 1 else window_length;
        const new_next = (write_slot + 1) % window_length;

        if (new_count < window_length) {
            self.prices[write_slot] = sample;
            self.price_count = new_count;
            self.next_slot = new_next;
            self.samples_seen += 1;
            self.primed = false;
            self.current_value = math.nan(f64);
            return math.nan(f64);
        }

        var sum_x: f64 = 0.0;
        var sum_y: f64 = 0.0;
        var sum_xx: f64 = 0.0;
        var sum_xy: f64 = 0.0;
        var sum_yy: f64 = 0.0;
        var lag: usize = 0;
        while (lag < window_length) : (lag += 1) {
            const sample_x = if (lag == 0)
                sample
            else
                self.prices[(write_slot + window_length - lag) % window_length];
            const lag_float: f64 = @floatFromInt(lag);
            const sample_y: f64 = -lag_float;
            sum_x = sum_x + sample_x;
            sum_y = sum_y + sample_y;
            sum_xx = sum_xx + sample_x * sample_x;
            sum_xy = sum_xy + sample_x * sample_y;
            sum_yy = sum_yy + sample_y * sample_y;
        }

        const real_length: f64 = @floatFromInt(window_length);
        const price_variance = real_length * sum_xx - sum_x * sum_x;
        const time_variance = real_length * sum_yy - sum_y * sum_y;
        const numerator = real_length * sum_xy - sum_x * sum_y;
        if (!math.isFinite(sum_x) or
            !math.isFinite(sum_y) or
            !math.isFinite(sum_xx) or
            !math.isFinite(sum_xy) or
            !math.isFinite(sum_yy) or
            !math.isFinite(price_variance) or
            !math.isFinite(time_variance) or
            !math.isFinite(numerator))
        {
            return error.NumericOverflow;
        }

        var correlation = self.stored_correlation;
        const variance_valid = price_variance > 0.0 and time_variance > 0.0;
        if (variance_valid) {
            const product = price_variance * time_variance;
            if (!math.isFinite(product) or product <= 0.0) {
                return error.NumericOverflow;
            }
            correlation = numerator / @sqrt(product);
            if (!math.isFinite(correlation)) {
                return error.NumericOverflow;
            }
        }

        self.prices[write_slot] = sample;
        self.price_count = new_count;
        self.next_slot = new_next;
        self.samples_seen += 1;
        self.primed = true;
        self.stored_correlation = correlation;
        self.current_value = correlation;
        self.state_snapshot = .{
            .sum_x = sum_x,
            .sum_y = sum_y,
            .sum_xx = sum_xx,
            .sum_xy = sum_xy,
            .sum_yy = sum_yy,
            .numerator = numerator,
            .price_variance_term = price_variance,
            .time_variance_term = time_variance,
            .correlation = correlation,
            .variance_valid = variance_valid,
        };

        return correlation;
    }

    /// Consumes one scalar sample and returns the Pearson correlation value.
    pub fn update(self: *CorrelationTrend, sample: f64) f64 {
        return self.tryUpdate(sample) catch @panic("CorrelationTrend.update: sample must be finite or NaN without overflow");
    }

    pub fn updateScalar(self: *CorrelationTrend, sample: *const Scalar) OutputArray {
        const computed = self.update(sample.value);
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateBar(self: *CorrelationTrend, sample: *const Bar) OutputArray {
        const computed = self.update(self.line.extractBar(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateQuote(self: *CorrelationTrend, sample: *const Quote) OutputArray {
        const computed = self.update(self.line.extractQuote(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateTrade(self: *CorrelationTrend, sample: *const Trade) OutputArray {
        const computed = self.update(self.line.extractTrade(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn indicator(self: *CorrelationTrend) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(CorrelationTrend);
};

const testing = std.testing;
const testdata = @import("testdata.zig");

const fixture_tolerance: f64 = 5e-13;
const exact_tolerance: f64 = 1e-14;

const ReferenceCase = struct {
    length: i32,
    expected: [252]f64,
};

fn buildReferenceCases() [12]ReferenceCase {
    return .{
        .{ .length = 20, .expected = testdata.expectedL20() },
        .{ .length = 1, .expected = testdata.expectedL1() },
        .{ .length = 2, .expected = testdata.expectedL2() },
        .{ .length = 3, .expected = testdata.expectedL3() },
        .{ .length = 5, .expected = testdata.expectedL5() },
        .{ .length = 10, .expected = testdata.expectedL10() },
        .{ .length = 40, .expected = testdata.expectedL40() },
        .{ .length = 60, .expected = testdata.expectedL60() },
        .{ .length = 126, .expected = testdata.expectedL126() },
        .{ .length = 251, .expected = testdata.expectedL251() },
        .{ .length = 252, .expected = testdata.expectedL252() },
        .{ .length = 253, .expected = testdata.expectedL253() },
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

fn expectStateEqual(actual: CorrelationTrendState, expected: CorrelationTrendState) !void {
    try expectCloseOrNan(actual.sum_x, expected.sum_x, 0.0);
    try expectCloseOrNan(actual.sum_y, expected.sum_y, 0.0);
    try expectCloseOrNan(actual.sum_xx, expected.sum_xx, 0.0);
    try expectCloseOrNan(actual.sum_xy, expected.sum_xy, 0.0);
    try expectCloseOrNan(actual.sum_yy, expected.sum_yy, 0.0);
    try expectCloseOrNan(actual.numerator, expected.numerator, 0.0);
    try expectCloseOrNan(actual.price_variance_term, expected.price_variance_term, 0.0);
    try expectCloseOrNan(actual.time_variance_term, expected.time_variance_term, 0.0);
    try expectCloseOrNan(actual.correlation, expected.correlation, 0.0);
    try testing.expectEqual(expected.variance_valid, actual.variance_valid);
}

test "CorrelationTrend matches all 12 reference fixtures" {
    const closes = testdata.testInput();
    const cases = buildReferenceCases();

    for (cases) |reference_case| {
        var subject = try CorrelationTrend.init(testing.allocator, .{
            .length = reference_case.length,
        });
        defer subject.deinit();
        subject.fixSlices();

        const warmup: usize = @as(usize, @intCast(reference_case.length)) - 1;
        try testing.expectEqual(warmup, subject.warmupBars());

        for (closes, 0..) |close_price, index| {
            const computed = subject.update(close_price);
            try testing.expectEqual(index >= warmup, subject.isPrimed());
            try testing.expectEqual(index < warmup, math.isNan(computed));
            try expectCloseOrNan(subject.value(), computed, exact_tolerance);
            try expectCloseOrNan(computed, reference_case.expected[index], fixture_tolerance);
        }
    }
}

test "CorrelationTrend metadata, descriptor, and component mnemonics" {
    var subject = try CorrelationTrend.initDefault(testing.allocator);
    defer subject.deinit();
    subject.fixSlices();

    var meta: Metadata = undefined;
    subject.getMetadata(&meta);
    try testing.expectEqual(Identifier.correlation_trend, meta.identifier);
    try testing.expectEqualStrings("cort(20)", meta.mnemonic);
    try testing.expectEqualStrings("Correlation trend cort(20)", meta.description);
    try testing.expectEqual(@as(usize, 1), meta.outputs_len);
    try testing.expectEqual(@intFromEnum(CorrelationTrendOutput.value), meta.outputs_buf[0].kind);
    try testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[0].shape);
    try testing.expectEqualStrings("cort(20)", meta.outputs_buf[0].mnemonic);
    try testing.expectEqualStrings("Correlation trend cort(20)", meta.outputs_buf[0].description);

    const descriptor = descriptor_mod.descriptorOf(.correlation_trend) orelse return error.TestUnexpectedResult;
    try testing.expectEqualStrings("John Ehlers", descriptor.family);
    try testing.expectEqual(adaptivity_mod.Adaptivity.static_, descriptor.adaptivity);
    try testing.expectEqual(input_requirement_mod.InputRequirement.scalar_input, descriptor.input_requirement);
    try testing.expectEqual(volume_usage_mod.VolumeUsage.no_volume, descriptor.volume_usage);
    try testing.expectEqual(@as(usize, 1), descriptor.outputs.len);
    try testing.expectEqual(role_mod.Role.correlation, descriptor.outputs[0].role);
    try testing.expectEqual(pane_mod.Pane.own, descriptor.outputs[0].pane);

    const MnemonicCase = struct {
        params: CorrelationTrendParams,
        expected: []const u8,
    };
    const cases = [_]MnemonicCase{
        .{ .params = .{ .length = 20 }, .expected = "cort(20)" },
        .{ .params = .{ .length = 14, .bar_component = .median }, .expected = "cort(14, hl/2)" },
        .{ .params = .{ .length = 14, .quote_component = .bid }, .expected = "cort(14, b)" },
        .{ .params = .{ .length = 14, .trade_component = .volume }, .expected = "cort(14, v)" },
        .{ .params = .{ .length = 14, .bar_component = .open, .quote_component = .bid }, .expected = "cort(14, o, b)" },
        .{ .params = .{ .length = 14, .bar_component = .high, .trade_component = .volume }, .expected = "cort(14, h, v)" },
        .{ .params = .{ .length = 14, .quote_component = .ask, .trade_component = .volume }, .expected = "cort(14, a, v)" },
    };

    var text_storage: [64]u8 = undefined;
    for (cases) |mnemonic_case| {
        const formatted = try mnemonic(&text_storage, mnemonic_case.params);
        try testing.expectEqualStrings(mnemonic_case.expected, formatted);
        var instance = try CorrelationTrend.init(testing.allocator, mnemonic_case.params);
        defer instance.deinit();
        instance.fixSlices();
        try testing.expectEqualStrings(mnemonic_case.expected, instance.mnemonicText());
    }
}

test "CorrelationTrend routes Scalar, Bar, Quote, and Trade identically" {
    const opens = testdata.testOpen();
    const highs = testdata.testHigh();
    const lows = testdata.testLow();
    const closes = testdata.testInput();

    var direct_indicator = try CorrelationTrend.initDefault(testing.allocator);
    defer direct_indicator.deinit();
    direct_indicator.fixSlices();

    var scalar_indicator = try CorrelationTrend.initDefault(testing.allocator);
    defer scalar_indicator.deinit();
    scalar_indicator.fixSlices();

    var bar_close_indicator = try CorrelationTrend.initDefault(testing.allocator);
    defer bar_close_indicator.deinit();
    bar_close_indicator.fixSlices();

    var quote_indicator = try CorrelationTrend.initDefault(testing.allocator);
    defer quote_indicator.deinit();
    quote_indicator.fixSlices();

    var trade_indicator = try CorrelationTrend.initDefault(testing.allocator);
    defer trade_indicator.deinit();
    trade_indicator.fixSlices();

    var bar_median_indicator = try CorrelationTrend.init(testing.allocator, .{ .bar_component = .median });
    defer bar_median_indicator.deinit();
    bar_median_indicator.fixSlices();

    var median_direct_indicator = try CorrelationTrend.initDefault(testing.allocator);
    defer median_direct_indicator.deinit();
    median_direct_indicator.fixSlices();

    for (closes, 0..) |close_price, index| {
        const direct_out = direct_indicator.update(close_price);

        const scalar_sample = Scalar{ .time = @intCast(index), .value = close_price };
        const scalar_out = scalar_indicator.updateScalar(&scalar_sample).slice()[0].scalar.value;

        const bar_sample = Bar{
            .time = @intCast(index),
            .open = opens[index],
            .high = highs[index],
            .low = lows[index],
            .close = close_price,
            .volume = 1000.0,
        };
        const bar_close_out = bar_close_indicator.updateBar(&bar_sample).slice()[0].scalar.value;

        const quote_sample = Quote{
            .time = @intCast(index),
            .bid_price = close_price,
            .ask_price = close_price,
            .bid_size = 10.0,
            .ask_size = 10.0,
        };
        const quote_out = quote_indicator.updateQuote(&quote_sample).slice()[0].scalar.value;

        const trade_sample = Trade{
            .time = @intCast(index),
            .price = close_price,
            .volume = 10.0,
        };
        const trade_out = trade_indicator.updateTrade(&trade_sample).slice()[0].scalar.value;

        try expectCloseOrNan(scalar_out, direct_out, exact_tolerance);
        try expectCloseOrNan(bar_close_out, direct_out, exact_tolerance);
        try expectCloseOrNan(quote_out, direct_out, exact_tolerance);
        try expectCloseOrNan(trade_out, direct_out, exact_tolerance);

        const median_bar_out = bar_median_indicator.updateBar(&bar_sample).slice()[0].scalar.value;
        const median_direct = median_direct_indicator.update(0.5 * (highs[index] + lows[index]));
        try expectCloseOrNan(median_bar_out, median_direct, exact_tolerance);
    }
}

test "CorrelationTrend invariants, NaN handling, transactional overflow, and reset" {
    var pearson_probe = try CorrelationTrend.init(testing.allocator, .{ .length = 3 });
    defer pearson_probe.deinit();
    try testing.expect(math.isNan(pearson_probe.update(1.0)));
    try testing.expect(math.isNan(pearson_probe.update(2.0)));
    try expectCloseOrNan(pearson_probe.update(10.0), 27.0 / @sqrt(876.0), exact_tolerance);

    var tie_hold = try CorrelationTrend.init(testing.allocator, .{ .length = 2 });
    defer tie_hold.deinit();
    try testing.expect(math.isNan(tie_hold.update(1.0)));
    try expectCloseOrNan(tie_hold.update(2.0), 1.0, exact_tolerance);
    try expectCloseOrNan(tie_hold.update(2.0), 1.0, exact_tolerance);
    try testing.expect(!tie_hold.state().variance_valid);

    const closes = testdata.testInput();
    const expected_ten = testdata.expectedL10();
    var subject = try CorrelationTrend.init(testing.allocator, .{ .length = 10 });
    defer subject.deinit();

    for (closes, 0..) |close_price, index| {
        if (index == 0 or index == 4 or index == 9 or index == 50) {
            const before_state = subject.state();
            const before_seen = subject.samplesSeen();
            try testing.expect(math.isNan(subject.update(math.nan(f64))));
            try testing.expectEqual(before_seen, subject.samplesSeen());
            try expectStateEqual(subject.state(), before_state);
        }
        try expectCloseOrNan(subject.update(close_price), expected_ten[index], fixture_tolerance);
    }

    const snapshot = subject.state();
    const seen_before = subject.samplesSeen();
    try testing.expectError(error.InvalidSample, subject.tryUpdate(math.inf(f64)));
    try testing.expectError(error.InvalidSample, subject.tryUpdate(-math.inf(f64)));
    try testing.expectEqual(seen_before, subject.samplesSeen());
    try expectStateEqual(subject.state(), snapshot);

    var overflow_probe = try CorrelationTrend.init(testing.allocator, .{ .length = 3 });
    defer overflow_probe.deinit();
    _ = overflow_probe.update(3e153);
    _ = overflow_probe.update(-3e153);
    try testing.expectError(error.NumericOverflow, overflow_probe.tryUpdate(3e153));
    try testing.expectEqual(@as(usize, 2), overflow_probe.samplesSeen());
    try testing.expect(!overflow_probe.isPrimed());

    subject.reset();
    try testing.expect(!subject.isPrimed());
    try testing.expectEqual(@as(usize, 0), subject.samplesSeen());
    try testing.expect(math.isNan(subject.value()));
    for (closes, 0..) |close_price, index| {
        try expectCloseOrNan(subject.update(close_price), expected_ten[index], fixture_tolerance);
    }

    try testing.expectError(error.InvalidLength, CorrelationTrend.init(testing.allocator, .{ .length = 0 }));
    try testing.expectError(error.InvalidLength, CorrelationTrend.init(testing.allocator, .{ .length = -3 }));
}
