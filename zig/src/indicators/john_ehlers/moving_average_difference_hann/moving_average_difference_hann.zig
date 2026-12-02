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

const max_window_length: usize = 1_000_000;
const degrees_to_radians: f64 = math.pi / 180.0;
const mnemonic_buffer_size: usize = 64;
const description_buffer_size: usize = 128;

/// Output series identifiers for Ehlers' Moving Average Difference-Hann (MADH) indicator.
pub const MovingAverageDifferenceHannOutput = enum(u8) {
    value = 1,
};

/// Parameters for Ehlers' Moving Average Difference-Hann (MADH) indicator (TASC November 2021).
pub const MovingAverageDifferenceHannParams = struct {
    short_length: i32 = 8,
    dominant_cycle: f64 = 27.0,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = MovingAverageDifferenceHannParams;

/// Returns Ehlers' November 2021 TASC default parameters (`short_length = 8, dominant_cycle = 27.0`).
pub fn defaultParams() MovingAverageDifferenceHannParams {
    return .{};
}

/// Error set returned by fallible MovingAverageDifferenceHann constructors and streaming updates.
pub const Error = error{
    InvalidLength,
    InvalidDominantCycle,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
    OutOfMemory,
};

/// Diagnostic snapshot of committed internal MADH state.
pub const MovingAverageDifferenceHannState = struct {
    short_filter: f64,
    long_filter: f64,
    difference: f64,
    madh: f64,
};

/// Validated runtime configuration for MovingAverageDifferenceHann.
pub const ResolvedParams = struct {
    short_length: usize,
    dominant_cycle: f64,
    long_length: usize,
};

pub const HannKernel = struct {
    weights: []f64,
    coefficient: f64,
};

fn emptyState() MovingAverageDifferenceHannState {
    const nan_value = math.nan(f64);
    return .{
        .short_filter = nan_value,
        .long_filter = nan_value,
        .difference = nan_value,
        .madh = 0.0,
    };
}

fn normalizeZero(number: f64) f64 {
    return if (number == 0.0) 0.0 else number;
}

/// Builds the 1-based interior Hann FIR weights and normalization coefficient.
pub fn buildHannKernel(allocator: std.mem.Allocator, window_length: usize) Error!HannKernel {
    const weights = allocator.alloc(f64, window_length) catch return error.OutOfMemory;
    var coefficient: f64 = 0.0;
    const denominator: f64 = @floatFromInt(window_length + 1);
    var count: usize = 1;
    while (count <= window_length) : (count += 1) {
        const angle_radians = (360.0 * @as(f64, @floatFromInt(count)) / denominator) * degrees_to_radians;
        const weight = 1.0 - @cos(angle_radians);
        weights[count - 1] = weight;
        coefficient = coefficient + weight;
    }
    return .{
        .weights = weights,
        .coefficient = coefficient,
    };
}

/// Formats the canonical mnemonic for Moving Average Difference-Hann into `storage`.
pub fn mnemonic(storage: []u8, params: MovingAverageDifferenceHannParams) Error![]const u8 {
    var triple_storage: [64]u8 = undefined;
    const suffix = component_triple_mnemonic_mod.componentTripleMnemonic(
        &triple_storage,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    return std.fmt.bufPrint(storage, "madh({d}, {d}{s})", .{
        params.short_length,
        normalizeZero(params.dominant_cycle),
        suffix,
    }) catch return error.MnemonicTooLong;
}

pub const formatMnemonic = mnemonic;

/// Ehlers' Moving Average Difference-Hann (MADH) percentage Hann-FIR oscillator.
pub const MovingAverageDifferenceHann = struct {
    allocator: std.mem.Allocator,
    line: LineIndicator,
    resolved: ResolvedParams,

    short_weights: []f64,
    short_coefficient: f64,
    long_weights: []f64,
    long_coefficient: f64,

    prices: []f64,
    price_count: usize = 0,
    next_index: usize = 0,
    samples_seen: usize = 0,
    primed: bool = false,
    persisted_madh: f64 = 0.0,
    current_value: f64 = math.nan(f64),
    state_snapshot: MovingAverageDifferenceHannState = emptyState(),

    mnemonic_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [description_buffer_size]u8 = undefined,
    description_len: usize = 0,

    /// Constructs a validated MovingAverageDifferenceHann instance using `allocator` for kernels and history.
    pub fn init(
        allocator: std.mem.Allocator,
        params: MovingAverageDifferenceHannParams,
    ) Error!MovingAverageDifferenceHann {
        if (params.short_length < 1 or params.short_length > @as(i32, @intCast(max_window_length))) {
            return error.InvalidLength;
        }
        if (!math.isFinite(params.dominant_cycle) or params.dominant_cycle < 1.0) {
            return error.InvalidDominantCycle;
        }

        const combined_length = @as(f64, @floatFromInt(params.short_length)) + params.dominant_cycle / 2.0;
        if (!math.isFinite(combined_length) or combined_length > @as(f64, @floatFromInt(max_window_length))) {
            return error.InvalidDominantCycle;
        }
        const short_len: usize = @intCast(params.short_length);
        const long_len: usize = @intFromFloat(@trunc(combined_length));

        var mnemonic_storage: [mnemonic_buffer_size]u8 = undefined;
        const mnemonic_slice = try mnemonic(&mnemonic_storage, params);
        const mnemonic_len = mnemonic_slice.len;

        var description_storage: [description_buffer_size]u8 = undefined;
        const description_slice = std.fmt.bufPrint(
            &description_storage,
            "Moving Average Difference Hann {s}",
            .{mnemonic_slice},
        ) catch return error.MnemonicTooLong;
        const description_len = description_slice.len;

        const short_kernel = try buildHannKernel(allocator, short_len);
        errdefer allocator.free(short_kernel.weights);

        const long_kernel = try buildHannKernel(allocator, long_len);
        errdefer allocator.free(long_kernel.weights);

        const prices = allocator.alloc(f64, long_len) catch return error.OutOfMemory;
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
                .dominant_cycle = params.dominant_cycle,
                .long_length = long_len,
            },
            .short_weights = short_kernel.weights,
            .short_coefficient = short_kernel.coefficient,
            .long_weights = long_kernel.weights,
            .long_coefficient = long_kernel.coefficient,
            .prices = prices,
            .price_count = 0,
            .next_index = 0,
            .samples_seen = 0,
            .primed = false,
            .persisted_madh = 0.0,
            .current_value = math.nan(f64),
            .state_snapshot = emptyState(),
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = mnemonic_len,
            .description_storage = description_storage,
            .description_len = description_len,
        };
    }

    /// Constructs a MovingAverageDifferenceHann instance with default parameters (`short_length = 8, dominant_cycle = 27.0`).
    pub fn initDefault(allocator: std.mem.Allocator) Error!MovingAverageDifferenceHann {
        return init(allocator, defaultParams());
    }

    /// Frees heap memory owned by this indicator.
    pub fn deinit(self: *MovingAverageDifferenceHann) void {
        self.allocator.free(self.short_weights);
        self.allocator.free(self.long_weights);
        self.allocator.free(self.prices);
    }

    /// Rebinds internal string slices after moving `MovingAverageDifferenceHann` in memory.
    pub fn fixSlices(self: *MovingAverageDifferenceHann) void {
        self.line.mnemonic = self.mnemonic_storage[0..self.mnemonic_len];
        self.line.description = self.description_storage[0..self.description_len];
    }

    /// Clears streaming state while preserving configuration and initial MADH(0).
    pub fn reset(self: *MovingAverageDifferenceHann) void {
        @memset(self.prices, 0.0);
        self.price_count = 0;
        self.next_index = 0;
        self.samples_seen = 0;
        self.primed = false;
        self.persisted_madh = 0.0;
        self.current_value = math.nan(f64);
        self.state_snapshot = emptyState();
    }

    pub fn mnemonicText(self: *const MovingAverageDifferenceHann) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    pub fn descriptionText(self: *const MovingAverageDifferenceHann) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn parameters(self: *const MovingAverageDifferenceHann) ResolvedParams {
        return self.resolved;
    }

    pub fn shortLength(self: *const MovingAverageDifferenceHann) usize {
        return self.resolved.short_length;
    }

    pub fn dominantCycle(self: *const MovingAverageDifferenceHann) f64 {
        return self.resolved.dominant_cycle;
    }

    pub fn longLength(self: *const MovingAverageDifferenceHann) usize {
        return self.resolved.long_length;
    }

    pub fn warmupBars(self: *const MovingAverageDifferenceHann) usize {
        return self.resolved.long_length - 1;
    }

    pub fn samplesSeen(self: *const MovingAverageDifferenceHann) usize {
        return self.samples_seen;
    }

    pub fn value(self: *const MovingAverageDifferenceHann) f64 {
        return self.current_value;
    }

    pub fn shortFilter(self: *const MovingAverageDifferenceHann) f64 {
        return self.state_snapshot.short_filter;
    }

    pub fn longFilter(self: *const MovingAverageDifferenceHann) f64 {
        return self.state_snapshot.long_filter;
    }

    pub fn difference(self: *const MovingAverageDifferenceHann) f64 {
        return self.state_snapshot.difference;
    }

    pub fn isPrimed(self: *const MovingAverageDifferenceHann) bool {
        return self.primed;
    }

    pub fn state(self: *const MovingAverageDifferenceHann) MovingAverageDifferenceHannState {
        return self.state_snapshot;
    }

    /// Populates `out` with indicator metadata from the descriptor registry.
    pub fn getMetadata(self: *const MovingAverageDifferenceHann, out: *Metadata) void {
        const mnem = self.mnemonicText();
        const desc = self.descriptionText();
        build_metadata_mod.buildMetadata(
            out,
            .moving_average_difference_hann,
            mnem,
            desc,
            &[_]build_metadata_mod.OutputText{
                .{ .mnemonic = mnem, .description = desc },
            },
        );
    }

    fn computeFilter(
        self: *const MovingAverageDifferenceHann,
        newest_price: f64,
        new_count: usize,
        write_index: usize,
        weights: []const f64,
        coefficient: f64,
    ) Error!f64 {
        const window_length = weights.len;
        if (new_count < window_length) {
            return math.nan(f64);
        }
        var total: f64 = 0.0 + weights[0] * newest_price;
        const capacity = self.resolved.long_length;
        var lag: usize = 1;
        while (lag < window_length) : (lag += 1) {
            const ring_index = (write_index + capacity - lag) % capacity;
            total = total + weights[lag] * self.prices[ring_index];
        }
        if (!math.isFinite(total)) {
            return error.NumericOverflow;
        }
        const normalized = if (coefficient != 0.0) total / coefficient else total;
        if (!math.isFinite(normalized)) {
            return error.NumericOverflow;
        }
        return normalized;
    }

    /// Consumes one scalar sample with transactional validation and returns the percentage MADH value.
    pub fn tryUpdate(self: *MovingAverageDifferenceHann, sample: f64) Error!f64 {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        if (math.isNan(sample)) {
            return math.nan(f64);
        }

        const capacity = self.resolved.long_length;
        const write_index = self.next_index;
        const new_count: usize = if (self.price_count < capacity) self.price_count + 1 else capacity;
        const new_next: usize = (write_index + 1) % capacity;
        const now_primed = new_count == capacity;

        const short_filter_value = try self.computeFilter(
            sample,
            new_count,
            write_index,
            self.short_weights,
            self.short_coefficient,
        );
        const long_filter_value = try self.computeFilter(
            sample,
            new_count,
            write_index,
            self.long_weights,
            self.long_coefficient,
        );

        var difference_value: f64 = math.nan(f64);
        var next_madh: f64 = self.persisted_madh;
        var published: f64 = math.nan(f64);
        if (now_primed) {
            difference_value = short_filter_value - long_filter_value;
            if (!math.isFinite(difference_value)) {
                return error.NumericOverflow;
            }
            if (long_filter_value != 0.0) {
                const candidate = 100.0 * difference_value / long_filter_value;
                if (!math.isFinite(candidate)) {
                    return error.NumericOverflow;
                }
                next_madh = candidate;
            }
            published = next_madh;
        }

        self.prices[write_index] = sample;
        self.price_count = new_count;
        self.next_index = new_next;
        self.samples_seen += 1;
        self.primed = now_primed;
        self.persisted_madh = next_madh;
        self.current_value = published;
        self.state_snapshot = .{
            .short_filter = short_filter_value,
            .long_filter = long_filter_value,
            .difference = difference_value,
            .madh = next_madh,
        };
        return published;
    }

    /// Consumes one scalar sample and returns the percentage MADH value.
    pub fn update(self: *MovingAverageDifferenceHann, sample: f64) f64 {
        return self.tryUpdate(sample) catch @panic("MovingAverageDifferenceHann.update: sample must be finite or NaN without overflow");
    }

    pub fn updateScalar(self: *MovingAverageDifferenceHann, sample: *const Scalar) OutputArray {
        const computed = self.update(sample.value);
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateBar(self: *MovingAverageDifferenceHann, sample: *const Bar) OutputArray {
        const computed = self.update(self.line.extractBar(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateQuote(self: *MovingAverageDifferenceHann, sample: *const Quote) OutputArray {
        const computed = self.update(self.line.extractQuote(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateTrade(self: *MovingAverageDifferenceHann, sample: *const Trade) OutputArray {
        const computed = self.update(self.line.extractTrade(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn indicator(self: *MovingAverageDifferenceHann) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(MovingAverageDifferenceHann);
};

const testing = std.testing;
const testdata = @import("testdata.zig");

const fixture_tolerance: f64 = 5e-13;
const exact_tolerance: f64 = 1e-14;

const ReferenceCase = struct {
    short_length: i32,
    dominant_cycle: f64,
    long_length: usize,
    expected: [252]f64,
};

fn buildReferenceCases() [16]ReferenceCase {
    return .{
        .{ .short_length = 8, .dominant_cycle = 27.0, .long_length = 21, .expected = testdata.expectedSL8_DC27() },
        .{ .short_length = 8, .dominant_cycle = 26.0, .long_length = 21, .expected = testdata.expectedSL8_DC26() },
        .{ .short_length = 8, .dominant_cycle = 28.0, .long_length = 22, .expected = testdata.expectedSL8_DC28() },
        .{ .short_length = 8, .dominant_cycle = 27.5, .long_length = 21, .expected = testdata.expectedSL8_DC27_5() },
        .{ .short_length = 1, .dominant_cycle = 1.0, .long_length = 1, .expected = testdata.expectedSL1_DC1() },
        .{ .short_length = 1, .dominant_cycle = 2.0, .long_length = 2, .expected = testdata.expectedSL1_DC2() },
        .{ .short_length = 2, .dominant_cycle = 4.0, .long_length = 4, .expected = testdata.expectedSL2_DC4() },
        .{ .short_length = 5, .dominant_cycle = 30.0, .long_length = 20, .expected = testdata.expectedSL5_DC30() },
        .{ .short_length = 8, .dominant_cycle = 16.0, .long_length = 16, .expected = testdata.expectedSL8_DC16() },
        .{ .short_length = 10, .dominant_cycle = 30.0, .long_length = 25, .expected = testdata.expectedSL10_DC30() },
        .{ .short_length = 15, .dominant_cycle = 30.0, .long_length = 30, .expected = testdata.expectedSL15_DC30() },
        .{ .short_length = 20, .dominant_cycle = 40.0, .long_length = 40, .expected = testdata.expectedSL20_DC40() },
        .{ .short_length = 30, .dominant_cycle = 60.0, .long_length = 60, .expected = testdata.expectedSL30_DC60() },
        .{ .short_length = 60, .dominant_cycle = 120.0, .long_length = 120, .expected = testdata.expectedSL60_DC120() },
        .{ .short_length = 126, .dominant_cycle = 252.0, .long_length = 252, .expected = testdata.expectedSL126_DC252() },
        .{ .short_length = 8, .dominant_cycle = 1.0, .long_length = 8, .expected = testdata.expectedSL8_DC1() },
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

fn expectStateEqual(actual: MovingAverageDifferenceHannState, expected: MovingAverageDifferenceHannState) !void {
    try expectCloseOrNan(actual.short_filter, expected.short_filter, 0.0);
    try expectCloseOrNan(actual.long_filter, expected.long_filter, 0.0);
    try expectCloseOrNan(actual.difference, expected.difference, 0.0);
    try expectCloseOrNan(actual.madh, expected.madh, 0.0);
}

test "MovingAverageDifferenceHann: all 16 reference fixtures and partial diagnostics" {
    const input_close = testdata.testInput();
    const cases = buildReferenceCases();

    for (cases) |reference_case| {
        var subject = try MovingAverageDifferenceHann.init(testing.allocator, .{
            .short_length = reference_case.short_length,
            .dominant_cycle = reference_case.dominant_cycle,
        });
        defer subject.deinit();
        subject.fixSlices();

        const short_len: usize = @intCast(reference_case.short_length);
        const long_len: usize = reference_case.long_length;
        try testing.expectEqual(long_len, subject.longLength());
        const warmup: usize = long_len - 1;
        try testing.expectEqual(warmup, subject.warmupBars());

        for (input_close, 0..) |close_price, bar_index| {
            const computed = subject.update(close_price);
            try testing.expectEqual(bar_index >= warmup, subject.isPrimed());
            try testing.expectEqual(bar_index < warmup, math.isNan(computed));
            try testing.expectEqual(bar_index < short_len - 1, math.isNan(subject.shortFilter()));
            try testing.expectEqual(bar_index < long_len - 1, math.isNan(subject.longFilter()));
            if (bar_index < warmup) {
                try testing.expectEqual(@as(f64, 0.0), subject.state().madh);
            }
            try expectCloseOrNan(computed, reference_case.expected[bar_index], fixture_tolerance);
        }
    }
}

test "MovingAverageDifferenceHann: metadata, descriptor, and component mnemonics" {
    var default_indicator = try MovingAverageDifferenceHann.initDefault(testing.allocator);
    defer default_indicator.deinit();
    default_indicator.fixSlices();

    try testing.expectEqual(@as(usize, 8), default_indicator.shortLength());
    try testing.expectEqual(@as(f64, 27.0), default_indicator.dominantCycle());
    try testing.expectEqual(@as(usize, 21), default_indicator.longLength());
    try testing.expectEqual(@as(usize, 20), default_indicator.warmupBars());

    var meta: Metadata = undefined;
    default_indicator.getMetadata(&meta);
    try testing.expectEqual(Identifier.moving_average_difference_hann, meta.identifier);
    try testing.expectEqualStrings("madh(8, 27)", meta.mnemonic);
    try testing.expectEqualStrings("Moving Average Difference Hann madh(8, 27)", meta.description);
    try testing.expectEqual(@as(usize, 1), meta.outputs_len);
    try testing.expectEqual(@as(i32, @intFromEnum(MovingAverageDifferenceHannOutput.value)), meta.outputs_buf[0].kind);
    try testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[0].shape);
    try testing.expectEqualStrings("madh(8, 27)", meta.outputs_buf[0].mnemonic);
    try testing.expectEqualStrings("Moving Average Difference Hann madh(8, 27)", meta.outputs_buf[0].description);

    const descriptor = descriptor_mod.descriptorOf(.moving_average_difference_hann).?;
    try testing.expectEqualStrings("John Ehlers", descriptor.family);
    try testing.expectEqual(adaptivity_mod.Adaptivity.static_, descriptor.adaptivity);
    try testing.expectEqual(input_requirement_mod.InputRequirement.scalar_input, descriptor.input_requirement);
    try testing.expectEqual(volume_usage_mod.VolumeUsage.no_volume, descriptor.volume_usage);
    try testing.expectEqual(@as(usize, 1), descriptor.outputs.len);
    try testing.expectEqual(role_mod.Role.oscillator, descriptor.outputs[0].role);
    try testing.expectEqual(pane_mod.Pane.own, descriptor.outputs[0].pane);

    const MnemonicCase = struct {
        params: MovingAverageDifferenceHannParams,
        expected: []const u8,
    };
    const mnemonic_cases = [_]MnemonicCase{
        .{ .params = .{ .short_length = 8, .dominant_cycle = 27.0 }, .expected = "madh(8, 27)" },
        .{ .params = .{ .short_length = 8, .dominant_cycle = 27.5 }, .expected = "madh(8, 27.5)" },
        .{ .params = .{ .short_length = 5, .dominant_cycle = 30.0, .bar_component = .median }, .expected = "madh(5, 30, hl/2)" },
        .{ .params = .{ .short_length = 5, .dominant_cycle = 30.0, .quote_component = .bid }, .expected = "madh(5, 30, b)" },
        .{ .params = .{ .short_length = 5, .dominant_cycle = 30.0, .trade_component = .volume }, .expected = "madh(5, 30, v)" },
        .{ .params = .{ .short_length = 5, .dominant_cycle = 30.0, .bar_component = .open, .quote_component = .bid }, .expected = "madh(5, 30, o, b)" },
        .{ .params = .{ .short_length = 5, .dominant_cycle = 30.0, .bar_component = .high, .trade_component = .volume }, .expected = "madh(5, 30, h, v)" },
        .{ .params = .{ .short_length = 5, .dominant_cycle = 30.0, .quote_component = .ask, .trade_component = .volume }, .expected = "madh(5, 30, a, v)" },
    };

    for (mnemonic_cases) |mnemonic_case| {
        var storage: [64]u8 = undefined;
        const formatted = try mnemonic(&storage, mnemonic_case.params);
        try testing.expectEqualStrings(mnemonic_case.expected, formatted);

        var instance = try MovingAverageDifferenceHann.init(testing.allocator, mnemonic_case.params);
        defer instance.deinit();
        instance.fixSlices();
        try testing.expectEqualStrings(mnemonic_case.expected, instance.mnemonicText());
    }
}

test "MovingAverageDifferenceHann: entity routing parity" {
    const input_open = testdata.testOpen();
    const input_high = testdata.testHigh();
    const input_low = testdata.testLow();
    const input_close = testdata.testInput();

    var direct_indicator = try MovingAverageDifferenceHann.initDefault(testing.allocator);
    defer direct_indicator.deinit();
    direct_indicator.fixSlices();

    var scalar_indicator = try MovingAverageDifferenceHann.initDefault(testing.allocator);
    defer scalar_indicator.deinit();
    scalar_indicator.fixSlices();

    var default_bar_indicator = try MovingAverageDifferenceHann.initDefault(testing.allocator);
    defer default_bar_indicator.deinit();
    default_bar_indicator.fixSlices();

    var quote_indicator = try MovingAverageDifferenceHann.initDefault(testing.allocator);
    defer quote_indicator.deinit();
    quote_indicator.fixSlices();

    var trade_indicator = try MovingAverageDifferenceHann.initDefault(testing.allocator);
    defer trade_indicator.deinit();
    trade_indicator.fixSlices();

    var median_bar_indicator = try MovingAverageDifferenceHann.init(testing.allocator, .{
        .bar_component = .median,
    });
    defer median_bar_indicator.deinit();
    median_bar_indicator.fixSlices();

    var median_scalar_indicator = try MovingAverageDifferenceHann.initDefault(testing.allocator);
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
        const default_bar_out = default_bar_indicator.updateBar(&bar_sample);
        const quote_out = quote_indicator.updateQuote(&quote_sample);
        const trade_out = trade_indicator.updateTrade(&trade_sample);
        const median_bar_out = median_bar_indicator.updateBar(&bar_sample);
        const median_direct = median_scalar_indicator.update(0.5 * (input_high[bar_index] + input_low[bar_index]));

        try expectCloseOrNan(scalar_out.values[0].scalar.value, direct, exact_tolerance);
        try expectCloseOrNan(default_bar_out.values[0].scalar.value, direct, exact_tolerance);
        try expectCloseOrNan(quote_out.values[0].scalar.value, direct, exact_tolerance);
        try expectCloseOrNan(trade_out.values[0].scalar.value, direct, exact_tolerance);
        try expectCloseOrNan(median_bar_out.values[0].scalar.value, median_direct, exact_tolerance);
    }
}

test "MovingAverageDifferenceHann: kernel symmetry, zero-denominator hold, linear trend, NaN skip, overflow, reset, and invalid params" {
    const input_close = testdata.testInput();
    const expected_default = testdata.expectedSL8_DC27();
    const expected_5_30 = testdata.expectedSL5_DC30();

    const window_lengths = [_]usize{ 1, 2, 3, 8, 21, 252 };
    for (window_lengths) |window_length| {
        const kernel = try buildHannKernel(testing.allocator, window_length);
        defer testing.allocator.free(kernel.weights);
        try testing.expect(kernel.weights[0] > 0.0);
        try testing.expect(kernel.weights[window_length - 1] > 0.0);
        try testing.expect(@abs(kernel.coefficient - @as(f64, @floatFromInt(window_length + 1))) < 1e-11);
        var weighted_lag_sum: f64 = 0.0;
        for (kernel.weights, 0..) |weight, lag| {
            try testing.expect(@abs(weight - kernel.weights[window_length - 1 - lag]) < 1e-13);
            weighted_lag_sum += @as(f64, @floatFromInt(lag)) * weight;
        }
        try expectCloseOrNan(weighted_lag_sum / kernel.coefficient, @as(f64, @floatFromInt(window_length - 1)) / 2.0, 1e-12);
    }

    var zero_hold = try MovingAverageDifferenceHann.init(testing.allocator, .{
        .short_length = 1,
        .dominant_cycle = 2.0,
    });
    defer zero_hold.deinit();
    zero_hold.fixSlices();
    try testing.expect(math.isNan(zero_hold.update(1.0)));
    const prior_value = zero_hold.update(3.0);
    try testing.expect(prior_value != 0.0);
    const active_before_zero = zero_hold.update(0.0);
    try expectCloseOrNan(active_before_zero, -100.0, exact_tolerance);
    const held_value = zero_hold.update(0.0);
    try testing.expect(zero_hold.isPrimed());
    try testing.expectEqual(@as(f64, 0.0), zero_hold.longFilter());
    try testing.expectEqual(@as(f64, 0.0), zero_hold.difference());
    try testing.expectEqual(active_before_zero, held_value);
    try testing.expect(zero_hold.update(2.0) != held_value);

    var flat_zero = try MovingAverageDifferenceHann.initDefault(testing.allocator);
    defer flat_zero.deinit();
    flat_zero.fixSlices();
    var step_index: usize = 0;
    while (step_index < 60) : (step_index += 1) {
        const computed = flat_zero.update(0.0);
        if (step_index < 20) {
            try testing.expect(math.isNan(computed));
        } else {
            try testing.expectEqual(@as(f64, 0.0), computed);
        }
    }

    const step: f64 = 0.5;
    var trend = try MovingAverageDifferenceHann.initDefault(testing.allocator);
    defer trend.deinit();
    trend.fixSlices();
    var bar_step: usize = 0;
    while (bar_step < 100) : (bar_step += 1) {
        const price = 100.0 + step * @as(f64, @floatFromInt(bar_step));
        const madh_value = trend.update(price);
        if (trend.isPrimed()) {
            const short_expected = price - step * (8.0 - 1.0) / 2.0;
            const long_expected = price - step * (21.0 - 1.0) / 2.0;
            try expectCloseOrNan(trend.shortFilter(), short_expected, 1e-12);
            try expectCloseOrNan(trend.longFilter(), long_expected, 1e-12);
            try expectCloseOrNan(trend.difference(), step * (21.0 - 8.0) / 2.0, 1e-12);
            try expectCloseOrNan(madh_value, 100.0 * (short_expected - long_expected) / long_expected, 1e-12);
        }
    }

    const factors = [_]f64{ 8.0, -1.0 };
    for (factors) |factor| {
        var scaled = try MovingAverageDifferenceHann.initDefault(testing.allocator);
        defer scaled.deinit();
        scaled.fixSlices();
        for (input_close, 0..) |close_price, bar_index| {
            try expectCloseOrNan(scaled.update(factor * close_price), expected_default[bar_index], 1e-12);
        }
    }

    var subject = try MovingAverageDifferenceHann.init(testing.allocator, .{ .short_length = 5, .dominant_cycle = 30.0 });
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
        try expectCloseOrNan(subject.update(close_price), expected_5_30[bar_index], fixture_tolerance);
    }

    const snapshot = subject.state();
    try testing.expectError(error.InvalidSample, subject.tryUpdate(math.inf(f64)));
    try testing.expectError(error.InvalidSample, subject.tryUpdate(-math.inf(f64)));
    try expectStateEqual(subject.state(), snapshot);

    var overflow_probe = try MovingAverageDifferenceHann.init(testing.allocator, .{ .short_length = 1, .dominant_cycle = 2.0 });
    defer overflow_probe.deinit();
    overflow_probe.fixSlices();
    _ = overflow_probe.update(8e307);
    const overflow_snapshot = overflow_probe.state();
    try testing.expectError(error.NumericOverflow, overflow_probe.tryUpdate(8e307));
    try testing.expectEqual(@as(usize, 1), overflow_probe.samplesSeen());
    try expectStateEqual(overflow_probe.state(), overflow_snapshot);

    subject.reset();
    try testing.expect(!subject.isPrimed());
    try testing.expectEqual(@as(usize, 0), subject.samplesSeen());
    try testing.expectEqual(@as(f64, 0.0), subject.state().madh);
    for (input_close, 0..) |close_price, bar_index| {
        try expectCloseOrNan(subject.update(close_price), expected_5_30[bar_index], fixture_tolerance);
    }

    try testing.expectError(error.InvalidLength, MovingAverageDifferenceHann.init(testing.allocator, .{ .short_length = 0, .dominant_cycle = 27.0 }));
    try testing.expectError(error.InvalidLength, MovingAverageDifferenceHann.init(testing.allocator, .{ .short_length = -1, .dominant_cycle = 27.0 }));
    try testing.expectError(error.InvalidDominantCycle, MovingAverageDifferenceHann.init(testing.allocator, .{ .short_length = 8, .dominant_cycle = 0.0 }));
    try testing.expectError(error.InvalidDominantCycle, MovingAverageDifferenceHann.init(testing.allocator, .{ .short_length = 8, .dominant_cycle = 0.999 }));
    try testing.expectError(error.InvalidDominantCycle, MovingAverageDifferenceHann.init(testing.allocator, .{ .short_length = 8, .dominant_cycle = math.nan(f64) }));
    try testing.expectError(error.InvalidDominantCycle, MovingAverageDifferenceHann.init(testing.allocator, .{ .short_length = 8, .dominant_cycle = math.inf(f64) }));
}
