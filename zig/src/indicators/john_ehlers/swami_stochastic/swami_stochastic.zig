//! Ehlers' 2012 TradeStation and 2013 book Swami Stochastic variants.
const std = @import("std");
const math = std.math;
const entities = @import("entities");
const buildMetadata = @import("../../core/build_metadata.zig").buildMetadata;
const componentTripleMnemonic = @import("../../core/component_triple_mnemonic.zig").componentTripleMnemonic;
const indicator_mod = @import("../../core/indicator.zig");
const Metadata = @import("../../core/metadata.zig").Metadata;
const output_metadata = @import("../../core/output_metadata.zig");
const heatmap_mod = @import("../../core/outputs/heatmap.zig");
const RoofFilter = @import("../roof_filter.zig").RoofFilter;

const Bar = entities.Bar;
const Quote = entities.Quote;
const Scalar = entities.Scalar;
const Trade = entities.Trade;
const bar_component = entities.bar_component;
const quote_component = entities.quote_component;
const trade_component = entities.trade_component;
const Heatmap = heatmap_mod.Heatmap;
const OutputArray = indicator_mod.OutputArray;

pub const SwamiStochasticVariant = enum {
    classic_2012,
    roofed_2013,
};

/// Configuration for Ehlers' Swami Stochastic.
pub const SwamiStochasticParams = struct {
    /// First period. Defaults to 5 for the roofed variant or 6 for classic.
    min_period: ?usize = null,
    /// Last period, inclusive. The range may hold at most 256 bins.
    max_period: usize = 48,
    variant: SwamiStochasticVariant = .roofed_2013,
    range_alpha: f64 = 0.5,
    output_alpha: f64 = 0.2,
    shortest_cycle_period: f64 = 10,
    longest_cycle_period: f64 = 48,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,

    fn minimum(self: SwamiStochasticParams) usize {
        return self.min_period orelse if (self.variant == .classic_2012) 6 else 5;
    }
};

/// Return the 2013 roofed defaults.
pub fn defaultParams() SwamiStochasticParams {
    return .{};
}

pub const SwamiStochasticOutput = enum(u8) {
    /// The normalized stochastic heatmap column.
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
pub fn mnemonic(storage: []u8, params: SwamiStochasticParams) Error![]const u8 {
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
    const first = try formatNumber(&first_storage, if (classic) params.range_alpha else params.shortest_cycle_period);
    const second = try formatNumber(&second_storage, if (classic) params.output_alpha else params.longest_cycle_period);
    return std.fmt.bufPrint(storage, "swasto({s}, {d}, {d}, {s}, {s}{s})", .{
        if (classic) "2012" else "2013", params.minimum(), params.max_period, first, second, suffix,
    }) catch error.MnemonicTooLong;
}

const Bin = struct {
    numerator: f64 = 0,
    denominator: f64 = 0,
    ratio: f64 = 0,
    value: f64 = 0,
    previous_value: f64 = 0,
};

/// Streams a classic or roofed stochastic bank over an inclusive range of periods.
pub const SwamiStochastic = struct {
    allocator: std.mem.Allocator,
    params: SwamiStochasticParams,
    minimum: usize,
    warmup: usize,
    bar_func: bar_component.BarFunc,
    quote_func: quote_component.QuoteFunc,
    trade_func: trade_component.TradeFunc,
    history: []f64,
    bins: []Bin,
    next_bins: []Bin,
    count: usize = 0,
    roof: ?RoofFilter,
    mnemonic_storage: [output_metadata.max_mnemonic_len]u8 = undefined,
    description_storage: [output_metadata.max_description_len]u8 = undefined,
    mnemonic_len: usize = 0,
    description_len: usize = 0,

    /// Create SWASTO with the supplied parameters.
    pub fn init(allocator: std.mem.Allocator, params: SwamiStochasticParams) Error!SwamiStochastic {
        const minimum = params.minimum();
        const maximum = params.max_period;
        if (minimum < 2 or maximum < minimum or maximum > math.maxInt(usize) - 4) return error.InvalidParameters;
        const width = maximum - minimum + 1;
        if (width > heatmap_mod.max_heatmap_values) return error.PeriodRangeTooWide;

        const range_alpha = params.range_alpha;
        const output_alpha = params.output_alpha;
        const shortest = params.shortest_cycle_period;
        const longest = params.longest_cycle_period;
        if (!(range_alpha > 0 and range_alpha <= 1 and output_alpha > 0 and output_alpha <= 1)) return error.InvalidParameters;
        if (!math.isFinite(shortest) or !math.isFinite(longest) or shortest < 2 or longest <= shortest) return error.InvalidParameters;
        const classic = params.variant == .classic_2012;
        if (classic and (shortest != 10 or longest != 48)) return error.InvalidParameters;
        if (!classic and (range_alpha != 0.5 or output_alpha != 0.2)) return error.InvalidParameters;
        const roof = if (classic) null else RoofFilter.initSwami(longest, shortest) catch return error.InvalidParameters;

        const history = try allocator.alloc(f64, maximum - 1);
        errdefer allocator.free(history);
        @memset(history, 0);

        const bins = try allocator.alloc(Bin, width);
        errdefer allocator.free(bins);
        const next_bins = try allocator.alloc(Bin, width);
        errdefer allocator.free(next_bins);
        @memset(bins, .{});
        @memset(next_bins, .{});

        var resolved = params;
        resolved.min_period = minimum;
        var self = SwamiStochastic{
            .allocator = allocator,
            .params = resolved,
            .minimum = minimum,
            .warmup = if (classic) maximum - 1 else maximum + 3,
            .bar_func = bar_component.componentValue(params.bar_component orelse bar_component.default_bar_component),
            .quote_func = quote_component.componentValue(params.quote_component orelse quote_component.default_quote_component),
            .trade_func = trade_component.componentValue(params.trade_component orelse trade_component.default_trade_component),
            .history = history,
            .bins = bins,
            .next_bins = next_bins,
            .roof = roof,
        };
        const text = try mnemonic(&self.mnemonic_storage, resolved);
        self.mnemonic_len = text.len;
        const description = std.fmt.bufPrint(&self.description_storage, "Swami Stochastic (SWASTO) {s}", .{text}) catch
            return error.MnemonicTooLong;
        self.description_len = description.len;
        return self;
    }

    /// Release owned history and bin buffers.
    pub fn deinit(self: *SwamiStochastic) void {
        self.allocator.free(self.history);
        self.allocator.free(self.bins);
        self.allocator.free(self.next_bins);
    }

    pub fn parameters(self: *const SwamiStochastic) SwamiStochasticParams {
        return self.params;
    }

    pub fn warmupBars(self: *const SwamiStochastic) usize {
        return self.warmup;
    }

    pub fn samplesSeen(self: *const SwamiStochastic) usize {
        return self.count;
    }

    pub fn isPrimed(self: *const SwamiStochastic) bool {
        return self.count > self.warmup;
    }

    /// Clear sample history and restore the zero-seeded recurrences.
    pub fn reset(self: *SwamiStochastic) void {
        self.count = 0;
        @memset(self.history, 0);
        @memset(self.bins, .{});
        @memset(self.next_bins, .{});
        if (self.roof) |*roof| roof.reset();
    }

    pub fn getMetadata(self: *const SwamiStochastic, out: *Metadata) void {
        const text = self.mnemonic_storage[0..self.mnemonic_len];
        const description = self.description_storage[0..self.description_len];
        buildMetadata(out, .swami_stochastic, text, description, &.{.{ .mnemonic = text, .description = description }});
    }

    fn updateClassic(self: *const SwamiStochastic, state: Bin, distance: f64, span: f64) Error!Bin {
        @setFloatMode(.strict);
        const range_alpha = self.params.range_alpha;
        const output_alpha = self.params.output_alpha;
        const numerator = range_alpha * distance + (1 - range_alpha) * state.numerator;
        const denominator = range_alpha * span + (1 - range_alpha) * state.denominator;
        const value = if (denominator != 0)
            output_alpha * (numerator / denominator) + (1 - output_alpha) * state.value
        else
            state.value;
        if (!math.isFinite(numerator) or !math.isFinite(denominator) or !math.isFinite(value)) return error.ArithmeticOverflow;
        return .{ .numerator = numerator, .denominator = denominator, .value = value };
    }

    fn updateBank(self: *SwamiStochastic, current: f64, history_count: usize) Error!void {
        @setFloatMode(.strict);
        // Extending the window by one observation gives the extrema for the next period.
        var high = current;
        var low = current;
        const available = @min(history_count, self.history.len);
        for (self.history[0..available], 2..) |older, period| {
            high = @max(high, older);
            low = @min(low, older);
            if (period < self.minimum) continue;
            const index = period - self.minimum;
            const state = self.bins[index];
            const distance = current - low;
            const span = high - low;
            if (!math.isFinite(distance) or !math.isFinite(span)) return error.ArithmeticOverflow;
            if (self.roof) |*roof| {
                const ratio = if (span != 0) distance / span else 0.5;
                const value = roof.smooth(ratio, state.ratio, state.value, state.previous_value);
                if (!math.isFinite(value)) return error.ArithmeticOverflow;
                self.next_bins[index] = .{ .ratio = ratio, .previous_value = state.value, .value = math.clamp(value, 0, 1) };
            } else {
                self.next_bins[index] = try self.updateClassic(state, distance, span);
            }
        }

        const retained = @min(available, self.history.len - 1);
        std.mem.copyBackwards(f64, self.history[1 .. retained + 1], self.history[0..retained]);
        self.history[0] = current;
        std.mem.swap([]Bin, &self.bins, &self.next_bins);
    }

    /// Consume one price and report invalid input or arithmetic.
    pub fn tryUpdate(self: *SwamiStochastic, sample: f64, time: i64) Error!Heatmap {
        const first: f64 = @floatFromInt(self.minimum);
        const last: f64 = @floatFromInt(self.params.max_period);
        if (math.isNan(sample)) return Heatmap.empty(time, first, last, 1);
        if (!math.isFinite(sample)) return error.InvalidSample;

        if (self.roof) |*roof| {
            if (self.count < 2) {
                roof.commit(sample, 0, 0);
            } else {
                const candidate = roof.candidate(sample) catch return error.ArithmeticOverflow;
                try self.updateBank(candidate.filtered, self.count - 2);
                roof.commit(sample, candidate.high, candidate.filtered);
            }
        } else {
            try self.updateBank(sample, self.count);
        }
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
    pub fn update(self: *SwamiStochastic, sample: f64, time: i64) Heatmap {
        return self.tryUpdate(sample, time) catch |err| @panic(@errorName(err));
    }

    fn wrapColumn(column: Heatmap) OutputArray {
        var output = OutputArray{};
        output.append(.{ .heatmap = column });
        return output;
    }

    pub fn updateScalar(self: *SwamiStochastic, sample: *const Scalar) OutputArray {
        return wrapColumn(self.update(sample.value, sample.time));
    }

    pub fn updateBar(self: *SwamiStochastic, sample: *const Bar) OutputArray {
        return wrapColumn(self.update(self.bar_func(sample.*), sample.time));
    }

    pub fn updateQuote(self: *SwamiStochastic, sample: *const Quote) OutputArray {
        return wrapColumn(self.update(self.quote_func(sample.*), sample.time));
    }

    pub fn updateTrade(self: *SwamiStochastic, sample: *const Trade) OutputArray {
        return wrapColumn(self.update(self.trade_func(sample.*), sample.time));
    }

    pub fn indicator(self: *SwamiStochastic) indicator_mod.Indicator {
        return .{ .ptr = @ptrCast(self), .vtable = &vtable };
    }

    const vtable = indicator_mod.Indicator.GenVTable(SwamiStochastic);
};

const testing = std.testing;
const fixture = @import("testdata.zig");

fn expectFixture(
    name: []const u8,
    params: SwamiStochasticParams,
    comptime width: usize,
    rows: *const [252][width]f64,
    minima: [252]f64,
    maxima: [252]f64,
) !void {
    var instance = try SwamiStochastic.init(testing.allocator, params);
    defer instance.deinit();
    const minimum = instance.parameters().min_period.?;
    const maximum = params.max_period;
    const warmup = if (params.variant == .classic_2012) maximum - 1 else maximum + 3;
    try testing.expectEqual(warmup, instance.warmupBars());
    try testing.expectEqual(width, maximum - minimum + 1);
    const open = fixture.testOpen();
    const high = fixture.testHigh();
    const low = fixture.testLow();
    for (fixture.testInput(), 0..) |price, i| {
        errdefer std.debug.print("SWASTO fixture {s}, bar {d}\n", .{ name, i + 1 });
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

test "SWASTO matches all eight reference heatmaps" {
    try expectFixture("V2012_P06_P148", .{ .variant = .classic_2012, .min_period = 6 }, 43, &fixture.expectedV2012_P06_P148_HEATMAP(), fixture.expectedV2012_P06_P148_MIN(), fixture.expectedV2012_P06_P148_MAX());
    try expectFixture("V2012_P06_P124", .{ .variant = .classic_2012, .max_period = 24 }, 19, &fixture.expectedV2012_P06_P124_HEATMAP(), fixture.expectedV2012_P06_P124_MIN(), fixture.expectedV2012_P06_P124_MAX());
    try expectFixture("V2012_P06_P148_RA1_OA0_5", .{ .variant = .classic_2012, .range_alpha = 1, .output_alpha = 0.5 }, 43, &fixture.expectedV2012_P06_P148_RA1_OA0_5_HEATMAP(), fixture.expectedV2012_P06_P148_RA1_OA0_5_MIN(), fixture.expectedV2012_P06_P148_RA1_OA0_5_MAX());
    try expectFixture("V2012_P02_P12", .{ .variant = .classic_2012, .min_period = 2, .max_period = 2 }, 1, &fixture.expectedV2012_P02_P12_HEATMAP(), fixture.expectedV2012_P02_P12_MIN(), fixture.expectedV2012_P02_P12_MAX());
    try expectFixture("V2013_P05_P148", .{}, 44, &fixture.expectedV2013_P05_P148_HEATMAP(), fixture.expectedV2013_P05_P148_MIN(), fixture.expectedV2013_P05_P148_MAX());
    try expectFixture("V2013_P05_P124", .{ .max_period = 24 }, 20, &fixture.expectedV2013_P05_P124_HEATMAP(), fixture.expectedV2013_P05_P124_MIN(), fixture.expectedV2013_P05_P124_MAX());
    try expectFixture("V2013_P05_P148_LP10_5", .{ .shortest_cycle_period = 10.5 }, 44, &fixture.expectedV2013_P05_P148_LP10_5_HEATMAP(), fixture.expectedV2013_P05_P148_LP10_5_MIN(), fixture.expectedV2013_P05_P148_LP10_5_MAX());
    try expectFixture("V2013_P05_P148_LP20_HP80", .{ .shortest_cycle_period = 20, .longest_cycle_period = 80 }, 44, &fixture.expectedV2013_P05_P148_LP20_HP80_HEATMAP(), fixture.expectedV2013_P05_P148_LP20_HP80_MIN(), fixture.expectedV2013_P05_P148_LP20_HP80_MAX());
}

test "SWASTO skips missing samples, preserves outputs, and replays after reset" {
    for (std.meta.tags(SwamiStochasticVariant)) |variant| {
        const options: SwamiStochasticParams = .{ .variant = variant, .min_period = 2, .max_period = 3 };
        var subject = try SwamiStochastic.init(testing.allocator, options);
        defer subject.deinit();
        var control = try SwamiStochastic.init(testing.allocator, options);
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
        const neutral: f64 = if (variant == .roofed_2013) 0.5 else 0;
        for (column.valuesSlice()) |value| try testing.expectApproxEqAbs(neutral, value, 1e-13);

        const roofed = variant == .roofed_2013;
        var overflow_options = options;
        if (roofed) {
            overflow_options.shortest_cycle_period = 2;
            overflow_options.longest_cycle_period = 2.5;
        }
        var probe = try SwamiStochastic.init(testing.allocator, overflow_options);
        defer probe.deinit();
        var comparison = try SwamiStochastic.init(testing.allocator, overflow_options);
        defer comparison.deinit();
        const prefix: []const f64 = if (roofed) &.{ 8e307, 1 } else &.{8e307};
        for (prefix) |price| {
            _ = probe.update(price, 0);
            _ = comparison.update(price, 0);
        }
        try testing.expectError(error.ArithmeticOverflow, probe.tryUpdate(if (roofed) 1e308 else -1.1e308, 0));
        try testing.expectEqual(prefix.len, probe.samplesSeen());
        for (2..9) |price| {
            const sample: f64 = @floatFromInt(price);
            const recovered = probe.update(sample, 0);
            const expected_recovery = comparison.update(sample, 0);
            try testing.expectEqualSlices(f64, expected_recovery.valuesSlice(), recovered.valuesSlice());
        }
    }
}

test "SWASTO builds metadata and routes selected entity components" {
    for (0..8) |flags| {
        const options: SwamiStochasticParams = .{
            .variant = .classic_2012,
            .min_period = 2,
            .max_period = 2,
            .bar_component = if (flags & 1 != 0) .high else null,
            .quote_component = if (flags & 2 != 0) .bid else null,
            .trade_component = if (flags & 4 != 0) .volume else null,
        };
        var subject = try SwamiStochastic.init(testing.allocator, options);
        defer subject.deinit();
        var control = try SwamiStochastic.init(testing.allocator, options);
        defer control.deinit();
        var storage: [64]u8 = undefined;
        const expected = try std.fmt.bufPrint(&storage, "swasto(2012, 2, 2, 0.5, 0.2{s}{s}{s})", .{
            if (flags & 1 != 0) ", h" else "", if (flags & 2 != 0) ", b" else "", if (flags & 4 != 0) ", v" else "",
        });
        var metadata: Metadata = undefined;
        subject.getMetadata(&metadata);
        try testing.expectEqual(.swami_stochastic, metadata.identifier);
        try testing.expectEqualStrings(expected, metadata.mnemonic);
        try testing.expectEqual(1, metadata.outputs_len);
        try testing.expectEqualStrings(expected, metadata.outputs_buf[0].mnemonic);
        try testing.expectEqual(.heatmap, metadata.outputs_buf[0].shape);
        try testing.expectEqual(@backingInt(SwamiStochasticOutput.value), metadata.outputs_buf[0].kind);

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

test "SWASTO checks the existing Zig heatmap capacity" {
    const limit = heatmap_mod.max_heatmap_values;
    var subject = try SwamiStochastic.init(testing.allocator, .{
        .variant = .classic_2012,
        .min_period = 2,
        .max_period = limit + 1,
    });
    defer subject.deinit();
    for (0..limit) |_| try testing.expect(subject.update(10, 0).isEmpty());
    const column = subject.update(10, 0);
    try testing.expectEqual(limit, column.valuesSlice().len);
    try testing.expectError(error.PeriodRangeTooWide, SwamiStochastic.init(testing.allocator, .{
        .min_period = 2,
        .max_period = limit + 2,
    }));
}
