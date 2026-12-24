//! Ehlers' Listing 13-1 folded-window correlation heatmap.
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
const max_heatmap_values = heatmap_mod.max_heatmap_values;

/// Optional chart displacement from calculation time.
pub const display_offset_bars = -4;

/// Configure the inclusive period bank, roofing cutoffs, and input components.
pub const SwamiConvolutionParams = struct {
    min_period: usize = 3,
    max_period: usize = 48,
    shortest_cycle_period: f64 = 40,
    longest_cycle_period: f64 = 80,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

/// Return the Listing 13-1 defaults.
pub fn defaultParams() SwamiConvolutionParams {
    return .{};
}

/// Output kind for the Swami Convolution.
pub const SwamiConvolutionOutput = enum(u8) {
    /// The signed convolution heatmap column.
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

/// Format the SWACON mnemonic and its input component suffix.
pub fn mnemonic(storage: []u8, params: SwamiConvolutionParams) Error![]const u8 {
    var suffix_storage: [64]u8 = undefined;
    const suffix = componentTripleMnemonic(
        &suffix_storage,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    return std.fmt.bufPrint(storage, "swacon({d}, {d}, {d}, {d}{s})", .{
        params.min_period, params.max_period, params.shortest_cycle_period, params.longest_cycle_period, suffix,
    }) catch error.MnemonicTooLong;
}

/// One owned column and its per-period diagnostics in ascending period order.
pub const SwamiConvolutionResult = struct {
    heatmap: Heatmap,
    correlation_storage: [max_heatmap_values]f64 = undefined,
    strength_storage: [max_heatmap_values]f64 = undefined,
    direction_storage: [max_heatmap_values]f64 = undefined,

    pub fn correlation(self: *const SwamiConvolutionResult) []const f64 {
        return self.correlation_storage[0..self.heatmap.values_len];
    }

    pub fn strength(self: *const SwamiConvolutionResult) []const f64 {
        return self.strength_storage[0..self.heatmap.values_len];
    }

    pub fn direction(self: *const SwamiConvolutionResult) []const f64 {
        return self.direction_storage[0..self.heatmap.values_len];
    }
};

/// Streams a signed correlation heatmap over an inclusive period range.
pub const SwamiConvolution = struct {
    allocator: std.mem.Allocator,
    params: SwamiConvolutionParams,
    bar_func: bar_component.BarFunc,
    quote_func: quote_component.QuoteFunc,
    trade_func: trade_component.TradeFunc,
    roof: RoofFilter,
    history: []f64,
    correlation: []f64,
    count: usize = 0,
    mnemonic_storage: [output_metadata.max_mnemonic_len]u8 = undefined,
    description_storage: [output_metadata.max_description_len]u8 = undefined,
    mnemonic_len: usize = 0,
    description_len: usize = 0,

    /// Create SWACON with the supplied parameters.
    pub fn init(allocator: std.mem.Allocator, params: SwamiConvolutionParams) Error!SwamiConvolution {
        const minimum = params.min_period;
        const maximum = params.max_period;
        if (minimum < 3 or maximum < minimum or maximum > math.maxInt(usize) - 2) {
            return error.InvalidParameters;
        }
        const width = maximum - minimum + 1;
        if (width > max_heatmap_values) return error.PeriodRangeTooWide;
        const roof = RoofFilter.initSwamiConvolution(params.longest_cycle_period, params.shortest_cycle_period) catch
            return error.InvalidParameters;

        const history = try allocator.alloc(f64, maximum);
        errdefer allocator.free(history);
        const correlation = try allocator.alloc(f64, width);
        errdefer allocator.free(correlation);
        @memset(history, 0.0);
        @memset(correlation, 0.0);
        var self = SwamiConvolution{
            .allocator = allocator,
            .params = params,
            .bar_func = bar_component.componentValue(params.bar_component orelse bar_component.default_bar_component),
            .quote_func = quote_component.componentValue(params.quote_component orelse quote_component.default_quote_component),
            .trade_func = trade_component.componentValue(params.trade_component orelse trade_component.default_trade_component),
            .roof = roof,
            .history = history,
            .correlation = correlation,
        };
        const text = try mnemonic(&self.mnemonic_storage, params);
        self.mnemonic_len = text.len;
        const description = std.fmt.bufPrint(&self.description_storage, "Swami Convolution (SWACON) {s}", .{text}) catch
            return error.MnemonicTooLong;
        self.description_len = description.len;
        return self;
    }

    /// Release owned filter history and correlations.
    pub fn deinit(self: *SwamiConvolution) void {
        self.allocator.free(self.history);
        self.allocator.free(self.correlation);
    }

    pub fn parameters(self: *const SwamiConvolution) SwamiConvolutionParams {
        return self.params;
    }

    pub fn warmupBars(self: *const SwamiConvolution) usize {
        return self.params.max_period + 1;
    }

    pub fn samplesSeen(self: *const SwamiConvolution) usize {
        return self.count;
    }

    pub fn isPrimed(self: *const SwamiConvolution) bool {
        return self.count > self.warmupBars();
    }

    /// Restore zero-seeded filter and correlation histories.
    pub fn reset(self: *SwamiConvolution) void {
        self.roof.reset();
        @memset(self.history, 0.0);
        @memset(self.correlation, 0.0);
        self.count = 0;
    }

    pub fn getMetadata(self: *const SwamiConvolution, out: *Metadata) void {
        const text = self.mnemonic_storage[0..self.mnemonic_len];
        const description = self.description_storage[0..self.description_len];
        buildMetadata(out, .swami_convolution, text, description, &.{.{ .mnemonic = text, .description = description }});
    }

    fn updateCorrelation(self: *SwamiConvolution, filtered: f64) void {
        @setFloatMode(.strict);
        const history = self.history;
        const retained = @min(self.count - 2, history.len - 1);
        std.mem.copyBackwards(f64, history[1 .. retained + 1], history[0..retained]);
        history[0] = filtered;

        const minimum = self.params.min_period;
        var period = minimum;
        while (period <= retained + 1) : (period += 1) {
            var sum_x: f64 = 0;
            var sum_y: f64 = 0;
            var sum_xx: f64 = 0;
            var sum_xy: f64 = 0;
            var sum_yy: f64 = 0;
            for (0..period) |j| {
                const x = history[j];
                const y = history[period - 1 - j];
                sum_x += x;
                sum_y += y;
                sum_xx += x * x;
                sum_xy += x * y;
                sum_yy += y * y;
            }
            const width: f64 = @floatFromInt(period);
            const product = (width * sum_xx - sum_x * sum_x) * (width * sum_yy - sum_y * sum_y);
            // The listing retains the previous correlation for a degenerate window.
            if (product > 0.0) {
                self.correlation[period - minimum] = (width * sum_xy - sum_x * sum_y) / @sqrt(product);
            }
        }
    }

    fn emptyResult(self: *const SwamiConvolution, time: i64) SwamiConvolutionResult {
        return .{ .heatmap = Heatmap.empty(time, @floatFromInt(self.params.min_period), @floatFromInt(self.params.max_period), 1) };
    }

    /// Consume one sample and return the heatmap and its diagnostics.
    pub fn tryUpdate(self: *SwamiConvolution, sample: f64, time: i64) Error!SwamiConvolutionResult {
        @setFloatMode(.strict);
        if (math.isNan(sample)) return self.emptyResult(time);
        if (!math.isFinite(sample)) return error.InvalidSample;

        var highpass: f64 = 0;
        var filtered: f64 = 0;
        if (self.count >= 2) {
            const candidate = self.roof.candidate(sample) catch return error.ArithmeticOverflow;
            highpass = candidate.high;
            filtered = candidate.filtered;
            self.updateCorrelation(filtered);
        }
        self.roof.commit(sample, highpass, filtered);
        self.count += 1;
        var result = self.emptyResult(time);
        if (!self.isPrimed()) return result;

        var value_min = math.inf(f64);
        var value_max = -math.inf(f64);
        for (self.correlation, 0..) |correlation, i| {
            const period = self.params.min_period + i;
            const exponential = @exp(3.0 * correlation);
            const magnitude = (1.0 + (exponential - 1.0) / (exponential + 1.0)) / 2.0;
            const sign: f64 = if (self.history[period / 2] < filtered) 1.0 else -1.0;
            const value = sign * magnitude;
            result.correlation_storage[i] = correlation;
            result.strength_storage[i] = magnitude;
            result.direction_storage[i] = sign;
            result.heatmap.values[i] = value;
            value_min = @min(value_min, value);
            value_max = @max(value_max, value);
        }
        result.heatmap.values_len = self.correlation.len;
        result.heatmap.value_min = value_min;
        result.heatmap.value_max = value_max;
        return result;
    }

    /// Consume one sample and panic if the input is invalid.
    pub fn update(self: *SwamiConvolution, sample: f64, time: i64) SwamiConvolutionResult {
        return self.tryUpdate(sample, time) catch |err| @panic(@errorName(err));
    }

    fn wrapColumn(column: Heatmap) OutputArray {
        var output = OutputArray{};
        output.append(.{ .heatmap = column });
        return output;
    }

    pub fn updateScalar(self: *SwamiConvolution, sample: *const Scalar) OutputArray {
        return wrapColumn(self.update(sample.value, sample.time).heatmap);
    }

    pub fn updateBar(self: *SwamiConvolution, sample: *const Bar) OutputArray {
        return wrapColumn(self.update(self.bar_func(sample.*), sample.time).heatmap);
    }

    pub fn updateQuote(self: *SwamiConvolution, sample: *const Quote) OutputArray {
        return wrapColumn(self.update(self.quote_func(sample.*), sample.time).heatmap);
    }

    pub fn updateTrade(self: *SwamiConvolution, sample: *const Trade) OutputArray {
        return wrapColumn(self.update(self.trade_func(sample.*), sample.time).heatmap);
    }

    pub fn indicator(self: *SwamiConvolution) indicator_mod.Indicator {
        return .{ .ptr = @ptrCast(self), .vtable = &vtable };
    }

    const vtable = indicator_mod.Indicator.GenVTable(SwamiConvolution);
};

const testing = std.testing;
const fixtures = @import("testdata.zig");

fn resultValues(result: *const SwamiConvolutionResult) [4][]const f64 {
    return .{ result.heatmap.valuesSlice(), result.correlation(), result.strength(), result.direction() };
}

fn expectFixture(
    name: []const u8,
    params: SwamiConvolutionParams,
    comptime width: usize,
    heatmaps: *const [252][width]f64,
    minima: *const [252]f64,
    maxima: *const [252]f64,
    correlations: *const [252][width]f64,
    strengths: *const [252][width]f64,
    directions: *const [252][width]f64,
) !void {
    var instance = try SwamiConvolution.init(testing.allocator, params);
    defer instance.deinit();
    const warmup = params.max_period + 1;
    try testing.expectEqual(warmup, instance.warmupBars());
    try testing.expectEqual(width, params.max_period - params.min_period + 1);
    for (fixtures.testInput(), 0..) |price, i| {
        errdefer std.debug.print("SWACON fixture {s}, bar {d}\n", .{ name, i });
        const stamp: i64 = 1234 + @as(i64, @intCast(i));
        const result = instance.update(price, stamp);
        const column = &result.heatmap;
        try testing.expectEqual(stamp, column.time);
        try testing.expectEqual(@as(f64, @floatFromInt(params.min_period)), column.parameter_first);
        try testing.expectEqual(@as(f64, @floatFromInt(params.max_period)), column.parameter_last);
        try testing.expectEqual(1.0, column.parameter_resolution);
        try testing.expectEqual(i >= warmup, instance.isPrimed());

        const expected: [4][]const f64 = .{ &heatmaps[i], &correlations[i], &strengths[i], &directions[i] };
        if (i < warmup) {
            try testing.expect(math.isNan(column.value_min) and math.isNan(column.value_max));
            try testing.expect(math.isNan(minima[i]) and math.isNan(maxima[i]));
            for (resultValues(&result), expected) |actual, target| {
                try testing.expectEqual(0, actual.len);
                for (target) |value| try testing.expect(math.isNan(value));
            }
        } else {
            try testing.expectApproxEqAbs(minima[i], column.value_min, 1e-13);
            try testing.expectApproxEqAbs(maxima[i], column.value_max, 1e-13);
            try testing.expectEqualSlices(f64, &directions[i], result.direction());
            for (resultValues(&result), expected) |actual, target| {
                try testing.expectEqual(width, actual.len);
                for (target, actual) |expected_value, actual_value| {
                    try testing.expectApproxEqAbs(expected_value, actual_value, 1e-13);
                }
            }
        }
    }
    try testing.expectEqual(252, instance.samplesSeen());
}

test "SWACON matches all eight reference columns and diagnostics" {
    try expectFixture("P03_P148_LP40_HP80", .{
        .min_period = 3,
        .max_period = 48,
        .shortest_cycle_period = 40,
        .longest_cycle_period = 80,
    }, 46, &fixtures.expectedP03_P148_LP40_HP80_HEATMAP(), &fixtures.expectedP03_P148_LP40_HP80_MIN(), &fixtures.expectedP03_P148_LP40_HP80_MAX(), &fixtures.expectedP03_P148_LP40_HP80_CORRELATION(), &fixtures.expectedP03_P148_LP40_HP80_STRENGTH(), &fixtures.expectedP03_P148_LP40_HP80_DIRECTION());
    try expectFixture("P03_P148_LP10_HP48", .{
        .min_period = 3,
        .max_period = 48,
        .shortest_cycle_period = 10,
        .longest_cycle_period = 48,
    }, 46, &fixtures.expectedP03_P148_LP10_HP48_HEATMAP(), &fixtures.expectedP03_P148_LP10_HP48_MIN(), &fixtures.expectedP03_P148_LP10_HP48_MAX(), &fixtures.expectedP03_P148_LP10_HP48_CORRELATION(), &fixtures.expectedP03_P148_LP10_HP48_STRENGTH(), &fixtures.expectedP03_P148_LP10_HP48_DIRECTION());
    try expectFixture("P03_P148_LP20_HP80", .{
        .min_period = 3,
        .max_period = 48,
        .shortest_cycle_period = 20,
        .longest_cycle_period = 80,
    }, 46, &fixtures.expectedP03_P148_LP20_HP80_HEATMAP(), &fixtures.expectedP03_P148_LP20_HP80_MIN(), &fixtures.expectedP03_P148_LP20_HP80_MAX(), &fixtures.expectedP03_P148_LP20_HP80_CORRELATION(), &fixtures.expectedP03_P148_LP20_HP80_STRENGTH(), &fixtures.expectedP03_P148_LP20_HP80_DIRECTION());
    try expectFixture("P03_P148_LP40_5_HP80", .{
        .min_period = 3,
        .max_period = 48,
        .shortest_cycle_period = 40.5,
        .longest_cycle_period = 80,
    }, 46, &fixtures.expectedP03_P148_LP40_5_HP80_HEATMAP(), &fixtures.expectedP03_P148_LP40_5_HP80_MIN(), &fixtures.expectedP03_P148_LP40_5_HP80_MAX(), &fixtures.expectedP03_P148_LP40_5_HP80_CORRELATION(), &fixtures.expectedP03_P148_LP40_5_HP80_STRENGTH(), &fixtures.expectedP03_P148_LP40_5_HP80_DIRECTION());
    try expectFixture("P03_P124_LP40_HP80", .{
        .min_period = 3,
        .max_period = 24,
        .shortest_cycle_period = 40,
        .longest_cycle_period = 80,
    }, 22, &fixtures.expectedP03_P124_LP40_HP80_HEATMAP(), &fixtures.expectedP03_P124_LP40_HP80_MIN(), &fixtures.expectedP03_P124_LP40_HP80_MAX(), &fixtures.expectedP03_P124_LP40_HP80_CORRELATION(), &fixtures.expectedP03_P124_LP40_HP80_STRENGTH(), &fixtures.expectedP03_P124_LP40_HP80_DIRECTION());
    try expectFixture("P03_P13_LP10_HP48", .{
        .min_period = 3,
        .max_period = 3,
        .shortest_cycle_period = 10,
        .longest_cycle_period = 48,
    }, 1, &fixtures.expectedP03_P13_LP10_HP48_HEATMAP(), &fixtures.expectedP03_P13_LP10_HP48_MIN(), &fixtures.expectedP03_P13_LP10_HP48_MAX(), &fixtures.expectedP03_P13_LP10_HP48_CORRELATION(), &fixtures.expectedP03_P13_LP10_HP48_STRENGTH(), &fixtures.expectedP03_P13_LP10_HP48_DIRECTION());
    try expectFixture("P024_P148_LP40_HP80", .{
        .min_period = 24,
        .max_period = 48,
        .shortest_cycle_period = 40,
        .longest_cycle_period = 80,
    }, 25, &fixtures.expectedP024_P148_LP40_HP80_HEATMAP(), &fixtures.expectedP024_P148_LP40_HP80_MIN(), &fixtures.expectedP024_P148_LP40_HP80_MAX(), &fixtures.expectedP024_P148_LP40_HP80_CORRELATION(), &fixtures.expectedP024_P148_LP40_HP80_STRENGTH(), &fixtures.expectedP024_P148_LP40_HP80_DIRECTION());
    try expectFixture("P03_P148_LP40_HP160", .{
        .min_period = 3,
        .max_period = 48,
        .shortest_cycle_period = 40,
        .longest_cycle_period = 160,
    }, 46, &fixtures.expectedP03_P148_LP40_HP160_HEATMAP(), &fixtures.expectedP03_P148_LP40_HP160_MIN(), &fixtures.expectedP03_P148_LP40_HP160_MAX(), &fixtures.expectedP03_P148_LP40_HP160_CORRELATION(), &fixtures.expectedP03_P148_LP40_HP160_STRENGTH(), &fixtures.expectedP03_P148_LP40_HP160_DIRECTION());
}

test "SWACON handles missing samples, reset and owned output" {
    var instance = try SwamiConvolution.init(testing.allocator, .{ .max_period = 3 });
    defer instance.deinit();
    const prices = fixtures.testInput();
    try testing.expect(instance.update(math.nan(f64), 1234).heatmap.isEmpty());
    try testing.expectEqual(0, instance.samplesSeen());
    for (prices[0..4]) |price| try testing.expect(instance.update(price, 1234).heatmap.isEmpty());
    const first = instance.update(prices[4], 1234);
    const saved = first;
    const missing = instance.update(math.nan(f64), 1235);
    try testing.expectEqual(1235, missing.heatmap.time);
    try testing.expect(math.isNan(missing.heatmap.value_min) and math.isNan(missing.heatmap.value_max));
    for (resultValues(&missing)) |row| try testing.expectEqual(0, row.len);
    try testing.expectError(error.InvalidSample, instance.tryUpdate(math.inf(f64), 1234));
    try testing.expectError(error.InvalidSample, instance.tryUpdate(-math.inf(f64), 1234));
    try testing.expect(instance.isPrimed());
    try testing.expectEqual(5, instance.samplesSeen());
    var next = instance.update(prices[5], 1234);
    for (resultValues(&first), resultValues(&saved)) |actual, target| {
        try testing.expectEqualSlices(f64, target, actual);
    }
    next.heatmap.values[0] = math.nan(f64);
    next.correlation_storage[0] = math.nan(f64);
    next.strength_storage[0] = math.nan(f64);
    next.direction_storage[0] = math.nan(f64);
    const following = instance.update(prices[6], 1234);
    instance.reset();
    try testing.expect(!instance.isPrimed());
    try testing.expectEqual(0, instance.samplesSeen());
    var replay: SwamiConvolutionResult = undefined;
    for (prices[0..7], 0..) |price, i| {
        replay = instance.update(price, 1234);
        if (i == 4) {
            for (resultValues(&replay), resultValues(&saved)) |actual, target| {
                try testing.expectEqualSlices(f64, target, actual);
            }
        }
    }
    for (resultValues(&replay), resultValues(&following)) |actual, target| {
        try testing.expectEqualSlices(f64, target, actual);
    }
    try testing.expectEqual(-4, display_offset_bars);
}

test "SWACON follows the flat-window and tie rules" {
    var instance = try SwamiConvolution.init(testing.allocator, .{ .max_period = 4 });
    defer instance.deinit();
    for (0..7) |_| _ = instance.update(-10, 1234);
    const result = instance.update(-10, 1234);
    try testing.expectEqualSlices(f64, &.{ -0.5, -0.5 }, result.heatmap.valuesSlice());
    try testing.expectEqual(-0.5, result.heatmap.value_min);
    try testing.expectEqual(-0.5, result.heatmap.value_max);
    try testing.expectEqualSlices(f64, &.{ 0, 0 }, result.correlation());
    try testing.expectEqualSlices(f64, &.{ 0.5, 0.5 }, result.strength());
    try testing.expectEqualSlices(f64, &.{ -1, -1 }, result.direction());
}

test "SWACON routes entity components to the registered heatmap" {
    const params = SwamiConvolutionParams{
        .max_period = 3,
        .bar_component = .high,
        .quote_component = .bid,
        .trade_component = .volume,
    };
    var instance = try SwamiConvolution.init(testing.allocator, params);
    defer instance.deinit();
    var control = try SwamiConvolution.init(testing.allocator, params);
    defer control.deinit();
    const stamp = 1234;
    for ([_]f64{ 1, 2, 1, 4 }) |price| {
        _ = instance.update(price, stamp);
        _ = control.update(price, stamp);
    }
    const wrapped = instance.indicator();
    for ([_]OutputArray{
        wrapped.updateScalar(&.{ .time = stamp, .value = 8 }),
        wrapped.updateBar(&.{ .time = stamp, .open = 4, .high = 9, .low = 2, .close = 4, .volume = 0 }),
        wrapped.updateQuote(&.{ .time = stamp, .bid_price = 10, .ask_price = 12, .bid_size = 1, .ask_size = 1 }),
        wrapped.updateTrade(&.{ .time = stamp, .price = 4, .volume = 11 }),
    }, [_]f64{ 8, 9, 10, 11 }) |output, price| {
        try testing.expectEqual(1, output.len);
        const column = &output.values[0].heatmap;
        const expected = control.update(price, stamp);
        try testing.expectEqual(stamp, column.time);
        try testing.expectEqualSlices(f64, expected.heatmap.valuesSlice(), column.valuesSlice());
    }
}

test "SWACON metadata and component mnemonics" {
    const cases = [_]struct {
        bar_input: ?bar_component.BarComponent = null,
        quote_input: ?quote_component.QuoteComponent = null,
        trade_input: ?trade_component.TradeComponent = null,
        suffix: []const u8 = "",
    }{
        .{},
        .{ .bar_input = .high, .suffix = ", h" },
        .{ .quote_input = .bid, .suffix = ", b" },
        .{ .trade_input = .volume, .suffix = ", v" },
        .{ .bar_input = .high, .quote_input = .bid, .suffix = ", h, b" },
        .{ .bar_input = .high, .trade_input = .volume, .suffix = ", h, v" },
        .{ .quote_input = .bid, .trade_input = .volume, .suffix = ", b, v" },
    };
    for (cases) |example| {
        var instance = try SwamiConvolution.init(testing.allocator, .{
            .shortest_cycle_period = 40.5,
            .bar_component = example.bar_input,
            .quote_component = example.quote_input,
            .trade_component = example.trade_input,
        });
        defer instance.deinit();
        var metadata: Metadata = undefined;
        instance.getMetadata(&metadata);
        var storage: [64]u8 = undefined;
        const expected = try std.fmt.bufPrint(&storage, "swacon(3, 48, 40.5, 80{s})", .{example.suffix});
        try testing.expectEqual(.swami_convolution, metadata.identifier);
        try testing.expectEqualStrings(expected, metadata.mnemonic);
        try testing.expect(std.mem.indexOf(u8, metadata.description, "SWACON") != null);
        try testing.expectEqual(1, metadata.outputs_len);
        try testing.expectEqual(@as(i32, @backingInt(SwamiConvolutionOutput.value)), metadata.outputs_buf[0].kind);
        try testing.expectEqual(.heatmap, metadata.outputs_buf[0].shape);
        try testing.expectEqualStrings(expected, metadata.outputs_buf[0].mnemonic);
    }
}

test "SWACON validates the Zig heatmap capacity" {
    var full = try SwamiConvolution.init(testing.allocator, .{ .max_period = max_heatmap_values + 2 });
    defer full.deinit();
    for (0..full.warmupBars()) |_| _ = full.update(10, 1234);
    const column = full.update(10, 1234).heatmap;
    try testing.expectEqual(max_heatmap_values, column.values_len);
    try testing.expectError(
        error.PeriodRangeTooWide,
        SwamiConvolution.init(testing.allocator, .{ .max_period = max_heatmap_values + 3 }),
    );
}
