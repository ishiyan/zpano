//! Ehlers' 2012 TradeStation and 2013 book Swami RSI variants.
const std = @import("std");
const math = std.math;
const entities = @import("entities");
const buildMetadata = @import("../../core/build_metadata.zig").buildMetadata;
const componentTripleMnemonic = @import("../../core/component_triple_mnemonic.zig").componentTripleMnemonic;
const indicator_mod = @import("../../core/indicator.zig");
const Metadata = @import("../../core/metadata.zig").Metadata;
const output_metadata = @import("../../core/output_metadata.zig");
const heatmap_mod = @import("../../core/outputs/heatmap.zig");

const Bar = entities.Bar;
const Quote = entities.Quote;
const Scalar = entities.Scalar;
const Trade = entities.Trade;
const bar_component = entities.bar_component;
const quote_component = entities.quote_component;
const trade_component = entities.trade_component;
const Heatmap = heatmap_mod.Heatmap;
const OutputArray = indicator_mod.OutputArray;

pub const SwamiRelativeStrengthIndexVariant = enum {
    classic_2012,
    roofed_2013,
};

/// Configuration for Ehlers' Swami Relative Strength Index.
pub const SwamiRelativeStrengthIndexParams = struct {
    /// First period. Defaults to 5 for the roofed variant or 12 for classic.
    min_period: ?usize = null,
    /// Last period, inclusive. The range may hold at most 256 bins.
    max_period: usize = 48,
    variant: SwamiRelativeStrengthIndexVariant = .roofed_2013,
    alpha: f64 = 0.33,
    contrast: f64 = 4,
    shortest_cycle_period: f64 = 10,
    longest_cycle_period: f64 = 48,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,

    fn minimum(self: SwamiRelativeStrengthIndexParams) usize {
        return self.min_period orelse if (self.variant == .classic_2012) 12 else 5;
    }
};

/// Return the 2013 roofed defaults.
pub fn defaultParams() SwamiRelativeStrengthIndexParams {
    return .{};
}

pub const SwamiRelativeStrengthIndexOutput = enum(u8) {
    /// The normalized RSI heatmap column.
    value = 1,
};

pub const Error = error{
    InvalidParameters,
    PeriodRangeTooWide,
    InvalidSample,
    ArithmeticOverflow,
    MnemonicTooLong,
    OutOfMemory,
};

fn formatNumber(storage: []u8, value: f64) Error![]const u8 {
    const normalized = value + 0.0;
    return (if (normalized != 0 and (@abs(normalized) < 1e-6 or @abs(normalized) >= 1e21))
        std.fmt.bufPrint(storage, "{e}", .{normalized})
    else
        std.fmt.bufPrint(storage, "{d}", .{normalized})) catch error.MnemonicTooLong;
}

/// Format the active variant's parameters and component suffix.
pub fn mnemonic(storage: []u8, params: SwamiRelativeStrengthIndexParams) Error![]const u8 {
    var suffix_storage: [64]u8 = undefined;
    const suffix = componentTripleMnemonic(
        &suffix_storage,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    const classic = params.variant == .classic_2012;
    var first_storage: [48]u8 = undefined;
    var second_storage: [48]u8 = undefined;
    const first = try formatNumber(&first_storage, if (classic) params.alpha else params.shortest_cycle_period);
    const second = try formatNumber(&second_storage, if (classic) params.contrast else params.longest_cycle_period);
    return std.fmt.bufPrint(storage, "swarsi({s}, {d}, {d}, {s}, {s}{s})", .{
        if (classic) "2012" else "2013", params.minimum(), params.max_period, first, second, suffix,
    }) catch error.MnemonicTooLong;
}

const Bin = struct {
    net_change: f64 = 0,
    absolute_change: f64 = 0,
    ratio: f64 = 0,
    value: f64 = 0,
    previous_value: f64 = 0,
};

const Roofing = struct {
    gain: f64,
    pole: f64,
    c1: f64,
    c2: f64,
    c3: f64,
    highpass1: f64 = 0,
    highpass2: f64 = 0,
    filtered1: f64 = 0,
    filtered2: f64 = 0,
    history: []f64,

    fn init(allocator: std.mem.Allocator, shortest: f64, longest: f64, maximum: usize) Error!Roofing {
        @setFloatMode(.strict);
        const angle = math.sqrt2 * math.pi / longest;
        if (!(angle > 0 and angle < math.pi)) return error.InvalidParameters;
        const tangent = @tan(angle / 2);
        const highpass_alpha = 2 * tangent / (1 + tangent);
        const gain = 1 - highpass_alpha / 2;
        const pole = 1 - highpass_alpha;
        const smoother_angle = math.sqrt2 * math.pi / shortest;
        const decay = @exp(-smoother_angle);
        const c2 = 2 * decay * @cos(smoother_angle);
        const c3 = -decay * decay;
        const c1 = 1 - c2 - c3;
        if (!(@abs(pole) < 1 and decay > 0 and decay < 1 and c1 > 0)) return error.InvalidParameters;
        const history = try allocator.alloc(f64, maximum);
        @memset(history, 0);
        return .{ .gain = gain, .pole = pole, .c1 = c1, .c2 = c2, .c3 = c3, .history = history };
    }

    fn reset(self: *Roofing) void {
        self.highpass1 = 0;
        self.highpass2 = 0;
        self.filtered1 = 0;
        self.filtered2 = 0;
        @memset(self.history, 0);
    }
};

/// Streams a classic or roofed RSI bank over an inclusive range of periods.
pub const SwamiRelativeStrengthIndex = struct {
    allocator: std.mem.Allocator,
    params: SwamiRelativeStrengthIndexParams,
    minimum: usize,
    warmup: usize,
    bar_func: bar_component.BarFunc,
    quote_func: quote_component.QuoteFunc,
    trade_func: trade_component.TradeFunc,
    complement: f64,
    bins: []Bin,
    next_bins: []Bin,
    count: usize = 0,
    price1: f64 = 0,
    price2: f64 = 0,
    roof: ?Roofing,
    mnemonic_storage: [output_metadata.max_mnemonic_len]u8 = undefined,
    description_storage: [output_metadata.max_description_len]u8 = undefined,
    mnemonic_len: usize = 0,
    description_len: usize = 0,

    /// Create SWARSI with the supplied parameters.
    pub fn init(allocator: std.mem.Allocator, params: SwamiRelativeStrengthIndexParams) Error!SwamiRelativeStrengthIndex {
        const minimum = params.minimum();
        const maximum = params.max_period;
        if (minimum == 0 or maximum < minimum or maximum > math.maxInt(usize) - 5) return error.InvalidParameters;
        const width = maximum - minimum + 1;
        if (width > heatmap_mod.max_heatmap_values) return error.PeriodRangeTooWide;

        const alpha = params.alpha;
        const contrast = params.contrast;
        const shortest = params.shortest_cycle_period;
        const longest = params.longest_cycle_period;
        if (!(alpha > 0 and alpha <= 1 and math.isFinite(contrast) and contrast >= 0)) return error.InvalidParameters;
        if (!math.isFinite(shortest) or !math.isFinite(longest) or shortest < 2 or longest <= shortest) return error.InvalidParameters;
        const classic = params.variant == .classic_2012;
        if (classic and (shortest != 10 or longest != 48)) return error.InvalidParameters;
        if (!classic and (alpha != 0.33 or contrast != 4)) return error.InvalidParameters;
        const roof = if (classic) null else try Roofing.init(allocator, shortest, longest, maximum);
        errdefer if (roof) |filter| allocator.free(filter.history);

        const bins = try allocator.alloc(Bin, width);
        errdefer allocator.free(bins);
        const next_bins = try allocator.alloc(Bin, width);
        errdefer allocator.free(next_bins);
        @memset(bins, .{});
        @memset(next_bins, .{});

        var resolved = params;
        resolved.min_period = minimum;
        var self = SwamiRelativeStrengthIndex{
            .allocator = allocator,
            .params = resolved,
            .minimum = minimum,
            .warmup = if (classic) maximum else maximum + 4,
            .bar_func = bar_component.componentValue(params.bar_component orelse bar_component.default_bar_component),
            .quote_func = quote_component.componentValue(params.quote_component orelse quote_component.default_quote_component),
            .trade_func = trade_component.componentValue(params.trade_component orelse trade_component.default_trade_component),
            .complement = if (alpha == 0.33) 0.67 else 1 - alpha,
            .bins = bins,
            .next_bins = next_bins,
            .roof = roof,
        };
        const text = try mnemonic(&self.mnemonic_storage, resolved);
        self.mnemonic_len = text.len;
        const description = std.fmt.bufPrint(&self.description_storage, "Swami Relative Strength Index (SWARSI) {s}", .{text}) catch
            return error.MnemonicTooLong;
        self.description_len = description.len;
        return self;
    }

    /// Release owned history and bin buffers.
    pub fn deinit(self: *SwamiRelativeStrengthIndex) void {
        if (self.roof) |roof| self.allocator.free(roof.history);
        self.allocator.free(self.bins);
        self.allocator.free(self.next_bins);
    }

    pub fn parameters(self: *const SwamiRelativeStrengthIndex) SwamiRelativeStrengthIndexParams {
        return self.params;
    }

    pub fn warmupBars(self: *const SwamiRelativeStrengthIndex) usize {
        return self.warmup;
    }

    pub fn samplesSeen(self: *const SwamiRelativeStrengthIndex) usize {
        return self.count;
    }

    pub fn isPrimed(self: *const SwamiRelativeStrengthIndex) bool {
        return self.count > self.warmup;
    }

    /// Clear sample history and restore the zero-seeded recurrences.
    pub fn reset(self: *SwamiRelativeStrengthIndex) void {
        self.count = 0;
        self.price1 = 0;
        self.price2 = 0;
        @memset(self.bins, .{});
        @memset(self.next_bins, .{});
        if (self.roof) |*roof| roof.reset();
    }

    pub fn getMetadata(self: *const SwamiRelativeStrengthIndex, out: *Metadata) void {
        const text = self.mnemonic_storage[0..self.mnemonic_len];
        const description = self.description_storage[0..self.description_len];
        buildMetadata(out, .swami_relative_strength_index, text, description, &.{.{ .mnemonic = text, .description = description }});
    }

    fn updateClassic(self: *SwamiRelativeStrengthIndex, price: f64) Error!void {
        @setFloatMode(.strict);
        if (self.count == 0) return;
        const difference = price - self.price1;
        for (self.bins, self.next_bins, 0..) |state, *next_state, index| {
            const weight = 1 / @as(f64, @floatFromInt(self.minimum + index));
            const net_change = state.net_change + weight * (difference - state.net_change);
            const absolute_change = state.absolute_change + weight * (@abs(difference) - state.absolute_change);
            const ratio = if (absolute_change != 0) net_change / absolute_change else 0;
            const value = self.params.alpha * (self.params.contrast * ratio + 1) / 2 + self.complement * state.value;
            if (!math.isFinite(net_change) or !math.isFinite(absolute_change) or !math.isFinite(value)) return error.ArithmeticOverflow;
            next_state.* = .{ .net_change = net_change, .absolute_change = absolute_change, .value = math.clamp(value, 0, 1) };
        }
    }

    fn updateRoofed(self: *SwamiRelativeStrengthIndex, price: f64, roof: *Roofing) Error!void {
        @setFloatMode(.strict);
        if (self.count < 2) return;
        const difference = price - 2 * self.price1 + self.price2;
        const highpass = roof.gain * roof.gain * difference + 2 * roof.pole * roof.highpass1 - roof.pole * roof.pole * roof.highpass2;
        const filtered = roof.c1 * (highpass + roof.highpass1) / 2 + roof.c2 * roof.filtered1 + roof.c3 * roof.filtered2;
        if (!math.isFinite(highpass) or !math.isFinite(filtered)) return error.ArithmeticOverflow;

        // Each longer window extends the same newest-first sums by one change.
        var gains: f64 = 0;
        var losses: f64 = 0;
        var newer = filtered;
        const available = @min(self.count - 2, roof.history.len);
        for (roof.history[0..available], 1..) |older, period| {
            if (newer > older) {
                gains += newer - older;
            } else if (newer < older) {
                losses += older - newer;
            }
            newer = older;
            if (period < self.minimum) continue;
            const index = period - self.minimum;
            const state = self.bins[index];
            const change_sum = gains + losses;
            const ratio = if (change_sum != 0) gains / change_sum else state.ratio;
            const value = roof.c1 * (ratio + state.ratio) / 2 + roof.c2 * state.value + roof.c3 * state.previous_value;
            if (!math.isFinite(change_sum) or !math.isFinite(value)) return error.ArithmeticOverflow;
            self.next_bins[index] = .{ .ratio = ratio, .previous_value = state.value, .value = math.clamp(value, 0, 1) };
        }

        const retained = @min(available, roof.history.len - 1);
        std.mem.copyBackwards(f64, roof.history[1 .. retained + 1], roof.history[0..retained]);
        roof.history[0] = filtered;
        roof.highpass2 = roof.highpass1;
        roof.highpass1 = highpass;
        roof.filtered2 = roof.filtered1;
        roof.filtered1 = filtered;
    }

    /// Consume one price and report invalid input or arithmetic.
    pub fn tryUpdate(self: *SwamiRelativeStrengthIndex, sample: f64, time: i64) Error!Heatmap {
        const first: f64 = @floatFromInt(self.minimum);
        const last: f64 = @floatFromInt(self.params.max_period);
        if (math.isNan(sample)) return Heatmap.empty(time, first, last, 1);
        if (!math.isFinite(sample)) return error.InvalidSample;

        if (self.roof) |*roof| {
            try self.updateRoofed(sample, roof);
        } else {
            try self.updateClassic(sample);
        }
        std.mem.swap([]Bin, &self.bins, &self.next_bins);
        self.price2 = self.price1;
        self.price1 = sample;
        self.count += 1;

        if (!self.isPrimed()) return Heatmap.empty(time, first, last, 1);
        var values: [heatmap_mod.max_heatmap_values]f64 = undefined;
        var value_min = self.bins[0].value;
        var value_max = value_min;
        for (self.bins, values[0..self.bins.len]) |state, *value| {
            value.* = state.value;
            value_min = @min(value_min, state.value);
            value_max = @max(value_max, state.value);
        }
        return Heatmap.new(time, first, last, 1, value_min, value_max, values[0..self.bins.len]);
    }

    /// Consume one price and return its heatmap column.
    pub fn update(self: *SwamiRelativeStrengthIndex, sample: f64, time: i64) Heatmap {
        return self.tryUpdate(sample, time) catch |err| @panic(@errorName(err));
    }

    fn wrapColumn(column: Heatmap) OutputArray {
        var output = OutputArray{};
        output.append(.{ .heatmap = column });
        return output;
    }

    pub fn updateScalar(self: *SwamiRelativeStrengthIndex, sample: *const Scalar) OutputArray {
        return wrapColumn(self.update(sample.value, sample.time));
    }

    pub fn updateBar(self: *SwamiRelativeStrengthIndex, sample: *const Bar) OutputArray {
        return wrapColumn(self.update(self.bar_func(sample.*), sample.time));
    }

    pub fn updateQuote(self: *SwamiRelativeStrengthIndex, sample: *const Quote) OutputArray {
        return wrapColumn(self.update(self.quote_func(sample.*), sample.time));
    }

    pub fn updateTrade(self: *SwamiRelativeStrengthIndex, sample: *const Trade) OutputArray {
        return wrapColumn(self.update(self.trade_func(sample.*), sample.time));
    }

    pub fn indicator(self: *SwamiRelativeStrengthIndex) indicator_mod.Indicator {
        return .{ .ptr = @ptrCast(self), .vtable = &vtable };
    }

    const vtable = indicator_mod.Indicator.GenVTable(SwamiRelativeStrengthIndex);
};

const testing = std.testing;
const fixture = @import("testdata.zig");

fn expectFixture(
    name: []const u8,
    params: SwamiRelativeStrengthIndexParams,
    comptime width: usize,
    rows: *const [252][width]f64,
    minima: [252]f64,
    maxima: [252]f64,
) !void {
    var instance = try SwamiRelativeStrengthIndex.init(testing.allocator, params);
    defer instance.deinit();
    const minimum = instance.parameters().min_period.?;
    const maximum = params.max_period;
    const warmup = if (params.variant == .classic_2012) maximum else maximum + 4;
    try testing.expectEqual(warmup, instance.warmupBars());
    try testing.expectEqual(width, maximum - minimum + 1);
    const open = fixture.testOpen();
    const high = fixture.testHigh();
    const low = fixture.testLow();
    for (fixture.testInput(), 0..) |price, i| {
        errdefer std.debug.print("SWARSI fixture {s}, bar {d}\n", .{ name, i + 1 });
        const bar = Bar{ .time = 1234, .open = open[i], .high = high[i], .low = low[i], .close = price, .volume = 0 };
        const output = instance.updateBar(&bar);
        const column = output.values[0].heatmap;
        try testing.expectEqual(1, output.len);
        try testing.expectEqual(1234, column.time);
        try testing.expectEqual(@as(f64, @floatFromInt(minimum)), column.parameter_first);
        try testing.expectEqual(@as(f64, @floatFromInt(maximum)), column.parameter_last);
        try testing.expectEqual(1.0, column.parameter_resolution);
        try testing.expectEqual(i >= warmup, instance.isPrimed());
        if (i < warmup) {
            try testing.expect(column.isEmpty() and math.isNan(column.value_min) and math.isNan(column.value_max));
            try testing.expect(math.isNan(minima[i]) and math.isNan(maxima[i]));
            for (rows[i]) |value| try testing.expect(math.isNan(value));
            continue;
        }
        const values = column.valuesSlice();
        try testing.expectEqual(width, values.len);
        try testing.expectEqual(std.mem.min(f64, values), column.value_min);
        try testing.expectEqual(std.mem.max(f64, values), column.value_max);
        try testing.expectApproxEqAbs(minima[i], column.value_min, 1e-13);
        try testing.expectApproxEqAbs(maxima[i], column.value_max, 1e-13);
        for (rows[i], values) |expected, actual| {
            try testing.expectApproxEqAbs(expected, actual, 1e-13);
        }
    }
    try testing.expectEqual(252, instance.samplesSeen());
}

test "SWARSI matches all eight reference heatmaps" {
    try expectFixture("V2012_P012_P148", .{ .variant = .classic_2012, .min_period = 12 }, 37, &fixture.expectedV2012_P012_P148_HEATMAP(), fixture.expectedV2012_P012_P148_MIN(), fixture.expectedV2012_P012_P148_MAX());
    try expectFixture("V2012_P012_P148_C1", .{ .variant = .classic_2012, .contrast = 1 }, 37, &fixture.expectedV2012_P012_P148_C1_HEATMAP(), fixture.expectedV2012_P012_P148_C1_MIN(), fixture.expectedV2012_P012_P148_C1_MAX());
    try expectFixture("V2012_P012_P124_A0_1", .{ .variant = .classic_2012, .max_period = 24, .alpha = 0.1 }, 13, &fixture.expectedV2012_P012_P124_A0_1_HEATMAP(), fixture.expectedV2012_P012_P124_A0_1_MIN(), fixture.expectedV2012_P012_P124_A0_1_MAX());
    try expectFixture("V2012_P01_P11", .{ .variant = .classic_2012, .min_period = 1, .max_period = 1 }, 1, &fixture.expectedV2012_P01_P11_HEATMAP(), fixture.expectedV2012_P01_P11_MIN(), fixture.expectedV2012_P01_P11_MAX());
    try expectFixture("V2013_P05_P148", .{}, 44, &fixture.expectedV2013_P05_P148_HEATMAP(), fixture.expectedV2013_P05_P148_MIN(), fixture.expectedV2013_P05_P148_MAX());
    try expectFixture("V2013_P05_P124", .{ .max_period = 24 }, 20, &fixture.expectedV2013_P05_P124_HEATMAP(), fixture.expectedV2013_P05_P124_MIN(), fixture.expectedV2013_P05_P124_MAX());
    try expectFixture("V2013_P05_P148_LP10_5", .{ .shortest_cycle_period = 10.5 }, 44, &fixture.expectedV2013_P05_P148_LP10_5_HEATMAP(), fixture.expectedV2013_P05_P148_LP10_5_MIN(), fixture.expectedV2013_P05_P148_LP10_5_MAX());
    try expectFixture("V2013_P05_P148_LP20_HP80", .{ .shortest_cycle_period = 20, .longest_cycle_period = 80 }, 44, &fixture.expectedV2013_P05_P148_LP20_HP80_HEATMAP(), fixture.expectedV2013_P05_P148_LP20_HP80_MIN(), fixture.expectedV2013_P05_P148_LP20_HP80_MAX());
}

test "SWARSI skips missing samples, preserves outputs, and replays after reset" {
    for (std.meta.tags(SwamiRelativeStrengthIndexVariant)) |variant| {
        const options: SwamiRelativeStrengthIndexParams = .{ .variant = variant, .min_period = 1, .max_period = 2 };
        var subject = try SwamiRelativeStrengthIndex.init(testing.allocator, options);
        defer subject.deinit();
        var control = try SwamiRelativeStrengthIndex.init(testing.allocator, options);
        defer control.deinit();
        const prices = [_]f64{ 9, 8, 7, 11, 5, 12, 13, 9 };
        var column: Heatmap = undefined;
        for (prices) |price| {
            column = subject.update(price, 0);
            const expected = control.update(price, 0);
            try testing.expectEqualSlices(f64, expected.valuesSlice(), column.valuesSlice());
        }
        const saved = column.values[0..2].*;
        try testing.expect(subject.update(math.nan(f64), 0).isEmpty());
        try testing.expectError(error.InvalidSample, subject.tryUpdate(math.inf(f64), 0));
        try testing.expectEqual(prices.len, subject.samplesSeen());
        try testing.expect(subject.isPrimed());
        const next = subject.update(5, 0);
        const expected = control.update(5, 0);
        try testing.expectEqualSlices(f64, expected.valuesSlice(), next.valuesSlice());
        try testing.expectEqualSlices(f64, &saved, column.valuesSlice());

        subject.reset();
        try testing.expectEqual(0, subject.samplesSeen());
        for (prices) |price| column = subject.update(price, 0);
        try testing.expectEqualSlices(f64, &saved, column.valuesSlice());

        subject.reset();
        for (0..160) |_| column = subject.update(-10, 0);
        const neutral: f64 = if (variant == .classic_2012) 0.5 else 0;
        for (column.valuesSlice()) |value| try testing.expectApproxEqAbs(neutral, value, 1e-13);

        subject.reset();
        _ = subject.update(1e308, 0);
        if (variant == .roofed_2013) _ = subject.update(1e308, 0);
        const count = subject.samplesSeen();
        try testing.expectError(error.ArithmeticOverflow, subject.tryUpdate(-1e308, 0));
        try testing.expectEqual(count, subject.samplesSeen());
    }
}

test "SWARSI builds metadata and routes selected entity components" {
    for (0..8) |flags| {
        const options: SwamiRelativeStrengthIndexParams = .{
            .variant = .classic_2012,
            .min_period = 1,
            .max_period = 1,
            .bar_component = if (flags & 1 != 0) .high else null,
            .quote_component = if (flags & 2 != 0) .bid else null,
            .trade_component = if (flags & 4 != 0) .volume else null,
        };
        var subject = try SwamiRelativeStrengthIndex.init(testing.allocator, options);
        defer subject.deinit();
        var control = try SwamiRelativeStrengthIndex.init(testing.allocator, options);
        defer control.deinit();
        var storage: [64]u8 = undefined;
        const expected = try std.fmt.bufPrint(&storage, "swarsi(2012, 1, 1, 0.33, 4{s}{s}{s})", .{
            if (flags & 1 != 0) ", h" else "", if (flags & 2 != 0) ", b" else "", if (flags & 4 != 0) ", v" else "",
        });
        var metadata: Metadata = undefined;
        subject.getMetadata(&metadata);
        try testing.expectEqual(.swami_relative_strength_index, metadata.identifier);
        try testing.expectEqualStrings(expected, metadata.mnemonic);
        try testing.expectEqual(1, metadata.outputs_len);
        try testing.expectEqualStrings(expected, metadata.outputs_buf[0].mnemonic);
        try testing.expectEqual(.heatmap, metadata.outputs_buf[0].shape);
        try testing.expectEqual(@backingInt(SwamiRelativeStrengthIndexOutput.value), metadata.outputs_buf[0].kind);

        const bar = Bar{ .time = 1234, .close = 5, .high = 11, .low = 1, .open = 5, .volume = 2 };
        const quote = Quote{ .time = 1234, .bid_price = 9, .ask_price = 13, .bid_size = 1, .ask_size = 2 };
        const trade = Trade{ .time = 1234, .price = 8, .volume = 15 };
        const scalar = Scalar{ .time = 1234, .value = 4 };
        const outputs = [_]OutputArray{
            subject.updateBar(&bar), subject.updateQuote(&quote), subject.updateTrade(&trade), subject.updateScalar(&scalar),
        };
        const prices = [_]f64{
            if (flags & 1 != 0) 11 else 5, if (flags & 2 != 0) 9 else 11, if (flags & 4 != 0) 15 else 8, 4,
        };
        for (outputs, prices) |output, price| {
            const column = output.values[0].heatmap;
            const direct = control.update(price, 1234);
            try testing.expectEqual(1234, column.time);
            try testing.expectEqualSlices(f64, direct.valuesSlice(), column.valuesSlice());
        }
    }
}

test "SWARSI checks the existing Zig heatmap capacity" {
    const limit = heatmap_mod.max_heatmap_values;
    var subject = try SwamiRelativeStrengthIndex.init(testing.allocator, .{
        .variant = .classic_2012,
        .min_period = 1,
        .max_period = limit,
    });
    defer subject.deinit();
    for (0..limit) |_| try testing.expect(subject.update(10, 0).isEmpty());
    const column = subject.update(10, 0);
    try testing.expectEqual(limit, column.valuesSlice().len);
    try testing.expectError(error.PeriodRangeTooWide, SwamiRelativeStrengthIndex.init(testing.allocator, .{
        .min_period = 1,
        .max_period = limit + 1,
    }));
}
