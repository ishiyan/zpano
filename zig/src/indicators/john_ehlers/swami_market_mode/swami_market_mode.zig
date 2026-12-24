//! Ehlers' OmniTrader Swami Market Mode heatmap.
const std = @import("std");
const entities = @import("entities");
const buildMetadata = @import("../../core/build_metadata.zig").buildMetadata;
const componentTripleMnemonic = @import("../../core/component_triple_mnemonic.zig").componentTripleMnemonic;
const indicator_mod = @import("../../core/indicator.zig");
const Metadata = @import("../../core/metadata.zig").Metadata;
const output_metadata = @import("../../core/output_metadata.zig");
const heatmap_mod = @import("../../core/outputs/heatmap.zig");

const math = std.math;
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

/// Configure the inclusive period bank, bandwidth, thresholds, and inputs.
pub const SwamiMarketModeParams = struct {
    min_period: usize = 4,
    max_period: usize = 48,
    delta: f64 = 0.25,
    fraction: f64 = 0.25,
    peak_average_length: usize = 50,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

/// Return the OmniTrader defaults.
pub fn defaultParams() SwamiMarketModeParams {
    return .{};
}

/// Output kind for Ehlers' Swami Market Mode.
pub const SwamiMarketModeOutput = enum(u8) {
    /// The categorical market-mode heatmap column.
    value = 1,
};

pub const Error = error{
    InvalidParameters,
    PeriodRangeTooWide,
    InvalidSample,
    MnemonicTooLong,
    OutOfMemory,
};

/// Format the SWAMAM mnemonic and its input component suffix.
pub fn mnemonic(storage: []u8, params: SwamiMarketModeParams) Error![]const u8 {
    var suffix_storage: [64]u8 = undefined;
    const suffix = componentTripleMnemonic(
        &suffix_storage,
        params.bar_component orelse .median,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    const arguments = .{
        params.min_period,          params.max_period, params.delta, params.fraction,
        params.peak_average_length, suffix,
    };
    return std.fmt.bufPrint(storage, "swamam({d}, {d}, {d}, {d}, {d}{s})", arguments) catch
        std.fmt.bufPrint(storage, "swamam({d}, {d}, {e}, {e}, {d}{s})", arguments) catch error.MnemonicTooLong;
}

/// One owned column and its diagnostics in ascending period order.
pub const SwamiMarketModeResult = struct {
    heatmap: Heatmap,
    mean_storage: [max_heatmap_values]f64 = undefined,
    upper_storage: [max_heatmap_values]f64 = undefined,
    lower_storage: [max_heatmap_values]f64 = undefined,

    pub fn mean(self: *const SwamiMarketModeResult) []const f64 {
        return self.mean_storage[0..self.heatmap.values_len];
    }

    pub fn upper(self: *const SwamiMarketModeResult) []const f64 {
        return self.upper_storage[0..self.heatmap.values_len];
    }

    pub fn lower(self: *const SwamiMarketModeResult) []const f64 {
        return self.lower_storage[0..self.heatmap.values_len];
    }
};

/// Sum newest to oldest, preserving the reference's rounding order.
fn windowAverage(history: []const f64, newest: usize) f64 {
    var sum: f64 = 0;
    var index = newest + 1;
    while (index > 0) {
        index -= 1;
        sum += history[index];
    }
    index = history.len;
    while (index > newest + 1) {
        index -= 1;
        sum += history[index];
    }
    return sum / @as(f64, @floatFromInt(history.len));
}

const PeriodState = struct {
    alpha: f64,
    gain: f64,
    feedback: f64,
    band_pass_previous: f64 = 0,
    band_pass_older: f64 = 0,
    peak: f64 = 0,
    valley: f64 = 0,
    band_pass_history: []f64,
    peak_history: []f64,
    valley_history: []f64,

    fn init(allocator: std.mem.Allocator, period: usize, delta: f64, peak_average_length: usize) Error!PeriodState {
        @setFloatMode(.strict);
        const period_float: f64 = @floatFromInt(period);
        const beta = @cos(2.0 * math.pi / period_float);
        const gamma = 1.0 / @cos(4.0 * math.pi * delta / period_float);
        const alpha = gamma - @sqrt(gamma * gamma - 1.0);
        if (!(0.0 < alpha and alpha < 1.0)) return error.InvalidParameters;

        const band_pass_history = try allocator.alloc(f64, 2 * period);
        errdefer allocator.free(band_pass_history);
        const peak_history = try allocator.alloc(f64, peak_average_length);
        errdefer allocator.free(peak_history);
        const valley_history = try allocator.alloc(f64, peak_average_length);
        return .{
            .alpha = alpha,
            .gain = 0.5 * (1.0 - alpha),
            .feedback = beta * (1.0 + alpha),
            .band_pass_history = band_pass_history,
            .peak_history = peak_history,
            .valley_history = valley_history,
        };
    }

    fn deinit(self: PeriodState, allocator: std.mem.Allocator) void {
        allocator.free(self.band_pass_history);
        allocator.free(self.peak_history);
        allocator.free(self.valley_history);
    }

    fn reset(self: *PeriodState) void {
        // Fresh observations overwrite every window element before publication.
        self.band_pass_previous = 0;
        self.band_pass_older = 0;
        self.peak = 0;
        self.valley = 0;
    }

    fn update(self: *PeriodState, difference: f64, filtered_index: usize, extremum_index: usize) void {
        @setFloatMode(.strict);
        const previous = self.band_pass_previous;
        const older = self.band_pass_older;
        const band_pass = self.gain * difference + self.feedback * previous - self.alpha * older;
        // Today's value confirms yesterday's strict extremum.
        if (previous > band_pass and previous > older) self.peak = previous;
        if (previous < band_pass and previous < older) self.valley = previous;
        self.band_pass_older = previous;
        self.band_pass_previous = band_pass;
        self.band_pass_history[filtered_index % self.band_pass_history.len] = band_pass;
        self.peak_history[extremum_index] = self.peak;
        self.valley_history[extremum_index] = self.valley;
    }
};

/// Streams the market regime for each period in an inclusive bank.
pub const SwamiMarketMode = struct {
    allocator: std.mem.Allocator,
    params: SwamiMarketModeParams,
    bar_func: bar_component.BarFunc,
    quote_func: quote_component.QuoteFunc,
    trade_func: trade_component.TradeFunc,
    periods: []PeriodState,
    price_previous: f64 = 0,
    price_older: f64 = 0,
    count: usize = 0,
    mnemonic_storage: [output_metadata.max_mnemonic_len]u8 = undefined,
    description_storage: [output_metadata.max_description_len]u8 = undefined,
    mnemonic_len: usize = 0,
    description_len: usize = 0,

    /// Create SWAMAM with the supplied parameters.
    pub fn init(allocator: std.mem.Allocator, params: SwamiMarketModeParams) Error!SwamiMarketMode {
        const minimum = params.min_period;
        const maximum = params.max_period;
        const length = params.peak_average_length;
        if (minimum < 3 or maximum < minimum or maximum > (math.maxInt(usize) - 2) / 2 or
            length == 0 or length > math.maxInt(usize) - 2) return error.InvalidParameters;
        const width = maximum - minimum + 1;
        if (width > max_heatmap_values) return error.PeriodRangeTooWide;
        const minimum_float: f64 = @floatFromInt(minimum);
        if (!(0.0 < params.delta and params.delta < minimum_float / 8.0) or
            !math.isFinite(params.fraction) or params.fraction <= 0.0) return error.InvalidParameters;

        const periods = try allocator.alloc(PeriodState, width);
        errdefer allocator.free(periods);
        var initialized: usize = 0;
        errdefer for (periods[0..initialized]) |period| period.deinit(allocator);
        for (periods, 0..) |*period, i| {
            period.* = try PeriodState.init(allocator, minimum + i, params.delta, length);
            initialized += 1;
        }

        var self = SwamiMarketMode{
            .allocator = allocator,
            .params = params,
            .bar_func = bar_component.componentValue(params.bar_component orelse .median),
            .quote_func = quote_component.componentValue(params.quote_component orelse quote_component.default_quote_component),
            .trade_func = trade_component.componentValue(params.trade_component orelse trade_component.default_trade_component),
            .periods = periods,
        };
        const text = try mnemonic(&self.mnemonic_storage, params);
        self.mnemonic_len = text.len;
        const description = std.fmt.bufPrint(&self.description_storage, "Swami Market Mode (SWAMAM) {s}", .{text}) catch
            return error.MnemonicTooLong;
        self.description_len = description.len;
        return self;
    }

    /// Release the filter bank and its histories.
    pub fn deinit(self: *SwamiMarketMode) void {
        for (self.periods) |period| period.deinit(self.allocator);
        self.allocator.free(self.periods);
    }

    pub fn parameters(self: *const SwamiMarketMode) SwamiMarketModeParams {
        return self.params;
    }

    pub fn warmupBars(self: *const SwamiMarketMode) usize {
        return @max(2 * self.params.max_period, self.params.peak_average_length) + 1;
    }

    pub fn samplesSeen(self: *const SwamiMarketMode) usize {
        return self.count;
    }

    pub fn isPrimed(self: *const SwamiMarketMode) bool {
        return self.count > self.warmupBars();
    }

    /// Restore the input history and recursive seeds.
    pub fn reset(self: *SwamiMarketMode) void {
        self.count = 0;
        self.price_previous = 0;
        self.price_older = 0;
        for (self.periods) |*period| period.reset();
    }

    pub fn getMetadata(self: *const SwamiMarketMode, out: *Metadata) void {
        const text = self.mnemonic_storage[0..self.mnemonic_len];
        const description = self.description_storage[0..self.description_len];
        buildMetadata(out, .swami_market_mode, text, description, &.{.{ .mnemonic = text, .description = description }});
    }

    /// Consume one sample and return the heatmap and its diagnostics.
    pub fn tryUpdate(self: *SwamiMarketMode, sample: f64, time: i64) Error!SwamiMarketModeResult {
        @setFloatMode(.strict);
        var result = SwamiMarketModeResult{
            .heatmap = Heatmap.empty(time, @floatFromInt(self.params.min_period), @floatFromInt(self.params.max_period), 1),
        };
        if (math.isNan(sample)) return result;
        if (!math.isFinite(sample)) return error.InvalidSample;

        const filtered_index = self.count -| 2;
        const extremum_index = filtered_index % self.params.peak_average_length;
        if (self.count >= 2) {
            const difference = sample - self.price_older;
            for (self.periods) |*period| period.update(difference, filtered_index, extremum_index);
        }
        self.price_older = self.price_previous;
        self.price_previous = sample;
        self.count += 1;
        if (!self.isPrimed()) return result;

        var value_min: f64 = 1;
        var value_max: f64 = 0;
        for (self.periods, 0..) |*period, i| {
            const mean = windowAverage(period.band_pass_history, filtered_index % period.band_pass_history.len);
            const upper = self.params.fraction * windowAverage(period.peak_history, extremum_index);
            const lower = self.params.fraction * windowAverage(period.valley_history, extremum_index);
            const value: f64 = if (mean > upper) 1 else if (mean < lower) 0 else 0.5;
            result.mean_storage[i] = mean;
            result.upper_storage[i] = upper;
            result.lower_storage[i] = lower;
            result.heatmap.values[i] = value;
            value_min = @min(value_min, value);
            value_max = @max(value_max, value);
        }
        result.heatmap.values_len = self.periods.len;
        result.heatmap.value_min = value_min;
        result.heatmap.value_max = value_max;
        return result;
    }

    /// Consume one sample and panic if the input is invalid.
    pub fn update(self: *SwamiMarketMode, sample: f64, time: i64) SwamiMarketModeResult {
        return self.tryUpdate(sample, time) catch |err| @panic(@errorName(err));
    }

    fn wrapColumn(column: Heatmap) OutputArray {
        var output = OutputArray{};
        output.append(.{ .heatmap = column });
        return output;
    }

    pub fn updateScalar(self: *SwamiMarketMode, sample: *const Scalar) OutputArray {
        return wrapColumn(self.update(sample.value, sample.time).heatmap);
    }

    pub fn updateBar(self: *SwamiMarketMode, sample: *const Bar) OutputArray {
        return wrapColumn(self.update(self.bar_func(sample.*), sample.time).heatmap);
    }

    pub fn updateQuote(self: *SwamiMarketMode, sample: *const Quote) OutputArray {
        return wrapColumn(self.update(self.quote_func(sample.*), sample.time).heatmap);
    }

    pub fn updateTrade(self: *SwamiMarketMode, sample: *const Trade) OutputArray {
        return wrapColumn(self.update(self.trade_func(sample.*), sample.time).heatmap);
    }

    pub fn indicator(self: *SwamiMarketMode) indicator_mod.Indicator {
        return .{ .ptr = @ptrCast(self), .vtable = &vtable };
    }

    const vtable = indicator_mod.Indicator.GenVTable(SwamiMarketMode);
};

const testing = std.testing;
const fixtures = @import("testdata.zig");

fn resultValues(result: *const SwamiMarketModeResult) [4][]const f64 {
    return .{ result.heatmap.valuesSlice(), result.mean(), result.upper(), result.lower() };
}

fn expectFixture(
    params: SwamiMarketModeParams,
    comptime width: usize,
    heatmaps: *const [252][width]f64,
    minima: *const [252]f64,
    maxima: *const [252]f64,
    means: *const [252][width]f64,
    uppers: *const [252][width]f64,
    lowers: *const [252][width]f64,
) !void {
    var instance = try SwamiMarketMode.init(testing.allocator, params);
    defer instance.deinit();
    const warmup = @max(2 * params.max_period, params.peak_average_length) + 1;
    try testing.expectEqual(warmup, instance.warmupBars());
    try testing.expectEqual(width, params.max_period - params.min_period + 1);
    for (fixtures.testHigh(), fixtures.testLow(), 0..) |high, low, i| {
        errdefer std.debug.print("SWAMAM fixture {any}, bar {d}\n", .{ params, i });
        const time: i64 = @intCast(i);
        const result = instance.update((high + low) / 2.0, time);
        const column = &result.heatmap;
        try testing.expectEqual(time, column.time);
        try testing.expectEqual(@as(f64, @floatFromInt(params.min_period)), column.parameter_first);
        try testing.expectEqual(@as(f64, @floatFromInt(params.max_period)), column.parameter_last);
        try testing.expectEqual(1.0, column.parameter_resolution);
        try testing.expectEqual(i >= warmup, instance.isPrimed());

        const expected: [4][]const f64 = .{ &heatmaps[i], &means[i], &uppers[i], &lowers[i] };
        const rows = resultValues(&result);
        if (i < warmup) {
            try testing.expect(math.isNan(column.value_min) and math.isNan(column.value_max));
            try testing.expect(math.isNan(minima[i]) and math.isNan(maxima[i]));
            for (rows, expected) |row, target| {
                try testing.expectEqual(0, row.len);
                for (target) |value| try testing.expect(math.isNan(value));
            }
            continue;
        }
        try testing.expectEqual(minima[i], column.value_min);
        try testing.expectEqual(maxima[i], column.value_max);
        try testing.expectEqualSlices(f64, expected[0], rows[0]);
        for (rows[1..], expected[1..]) |row, target| {
            try testing.expectEqual(width, row.len);
            for (target, row) |reference, actual| {
                try testing.expectApproxEqAbs(reference, actual, 1e-13);
            }
        }
    }
    try testing.expectEqual(252, instance.samplesSeen());
}

test "SWAMAM matches all eight reference cases" {
    try expectFixture(.{ .min_period = 4, .max_period = 48, .delta = 0.25, .fraction = 0.25, .peak_average_length = 50 }, 45, &fixtures.expectedP04_P148_D0_25_F0_25_PA50_HEATMAP(), &fixtures.expectedP04_P148_D0_25_F0_25_PA50_MIN(), &fixtures.expectedP04_P148_D0_25_F0_25_PA50_MAX(), &fixtures.expectedP04_P148_D0_25_F0_25_PA50_MEAN(), &fixtures.expectedP04_P148_D0_25_F0_25_PA50_UPPER(), &fixtures.expectedP04_P148_D0_25_F0_25_PA50_LOWER());
    try expectFixture(.{ .min_period = 12, .max_period = 48, .delta = 0.5, .fraction = 0.1, .peak_average_length = 50 }, 37, &fixtures.expectedP012_P148_D0_5_F0_1_PA50_HEATMAP(), &fixtures.expectedP012_P148_D0_5_F0_1_PA50_MIN(), &fixtures.expectedP012_P148_D0_5_F0_1_PA50_MAX(), &fixtures.expectedP012_P148_D0_5_F0_1_PA50_MEAN(), &fixtures.expectedP012_P148_D0_5_F0_1_PA50_UPPER(), &fixtures.expectedP012_P148_D0_5_F0_1_PA50_LOWER());
    try expectFixture(.{ .min_period = 4, .max_period = 24, .delta = 0.25, .fraction = 0.25, .peak_average_length = 50 }, 21, &fixtures.expectedP04_P124_D0_25_F0_25_PA50_HEATMAP(), &fixtures.expectedP04_P124_D0_25_F0_25_PA50_MIN(), &fixtures.expectedP04_P124_D0_25_F0_25_PA50_MAX(), &fixtures.expectedP04_P124_D0_25_F0_25_PA50_MEAN(), &fixtures.expectedP04_P124_D0_25_F0_25_PA50_UPPER(), &fixtures.expectedP04_P124_D0_25_F0_25_PA50_LOWER());
    try expectFixture(.{ .min_period = 4, .max_period = 48, .delta = 0.1, .fraction = 0.25, .peak_average_length = 50 }, 45, &fixtures.expectedP04_P148_D0_1_F0_25_PA50_HEATMAP(), &fixtures.expectedP04_P148_D0_1_F0_25_PA50_MIN(), &fixtures.expectedP04_P148_D0_1_F0_25_PA50_MAX(), &fixtures.expectedP04_P148_D0_1_F0_25_PA50_MEAN(), &fixtures.expectedP04_P148_D0_1_F0_25_PA50_UPPER(), &fixtures.expectedP04_P148_D0_1_F0_25_PA50_LOWER());
    try expectFixture(.{ .min_period = 4, .max_period = 48, .delta = 0.25, .fraction = 0.1, .peak_average_length = 50 }, 45, &fixtures.expectedP04_P148_D0_25_F0_1_PA50_HEATMAP(), &fixtures.expectedP04_P148_D0_25_F0_1_PA50_MIN(), &fixtures.expectedP04_P148_D0_25_F0_1_PA50_MAX(), &fixtures.expectedP04_P148_D0_25_F0_1_PA50_MEAN(), &fixtures.expectedP04_P148_D0_25_F0_1_PA50_UPPER(), &fixtures.expectedP04_P148_D0_25_F0_1_PA50_LOWER());
    try expectFixture(.{ .min_period = 4, .max_period = 48, .delta = 0.25, .fraction = 0.5, .peak_average_length = 50 }, 45, &fixtures.expectedP04_P148_D0_25_F0_5_PA50_HEATMAP(), &fixtures.expectedP04_P148_D0_25_F0_5_PA50_MIN(), &fixtures.expectedP04_P148_D0_25_F0_5_PA50_MAX(), &fixtures.expectedP04_P148_D0_25_F0_5_PA50_MEAN(), &fixtures.expectedP04_P148_D0_25_F0_5_PA50_UPPER(), &fixtures.expectedP04_P148_D0_25_F0_5_PA50_LOWER());
    try expectFixture(.{ .min_period = 4, .max_period = 48, .delta = 0.25, .fraction = 0.25, .peak_average_length = 20 }, 45, &fixtures.expectedP04_P148_D0_25_F0_25_PA20_HEATMAP(), &fixtures.expectedP04_P148_D0_25_F0_25_PA20_MIN(), &fixtures.expectedP04_P148_D0_25_F0_25_PA20_MAX(), &fixtures.expectedP04_P148_D0_25_F0_25_PA20_MEAN(), &fixtures.expectedP04_P148_D0_25_F0_25_PA20_UPPER(), &fixtures.expectedP04_P148_D0_25_F0_25_PA20_LOWER());
    try expectFixture(.{ .min_period = 4, .max_period = 48, .delta = 0.25, .fraction = 0.25, .peak_average_length = 251 }, 45, &fixtures.expectedP04_P148_D0_25_F0_25_PA251_HEATMAP(), &fixtures.expectedP04_P148_D0_25_F0_25_PA251_MIN(), &fixtures.expectedP04_P148_D0_25_F0_25_PA251_MAX(), &fixtures.expectedP04_P148_D0_25_F0_25_PA251_MEAN(), &fixtures.expectedP04_P148_D0_25_F0_25_PA251_UPPER(), &fixtures.expectedP04_P148_D0_25_F0_25_PA251_LOWER());
}

test "SWAMAM skips input and resets without altering past results" {
    const params = SwamiMarketModeParams{ .min_period = 3, .max_period = 3, .peak_average_length = 1 };
    var instance = try SwamiMarketMode.init(testing.allocator, params);
    defer instance.deinit();
    const time = 1234;
    const samples = fixtures.testHigh();
    try testing.expect(instance.update(math.nan(f64), time).heatmap.isEmpty());
    try testing.expectEqual(0, instance.samplesSeen());
    for (samples[0..7]) |price| try testing.expect(instance.update(price, time).heatmap.isEmpty());
    const first = instance.update(samples[7], time);
    const saved = first;
    const missing = instance.update(math.nan(f64), time + 1);
    try testing.expectEqual(time + 1, missing.heatmap.time);
    try testing.expect(math.isNan(missing.heatmap.value_min) and math.isNan(missing.heatmap.value_max));
    for (resultValues(&missing)) |row| try testing.expectEqual(0, row.len);
    try testing.expectError(error.InvalidSample, instance.tryUpdate(math.inf(f64), time));
    try testing.expectError(error.InvalidSample, instance.tryUpdate(-math.inf(f64), time));
    try testing.expect(instance.isPrimed());
    try testing.expectEqual(8, instance.samplesSeen());
    var next = instance.update(samples[8], time);
    next.heatmap.values[0] = math.nan(f64);
    next.mean_storage[0] = math.nan(f64);
    next.upper_storage[0] = math.nan(f64);
    next.lower_storage[0] = math.nan(f64);
    const following = instance.update(samples[9], time);
    for (resultValues(&saved), resultValues(&first)) |expected, row| {
        try testing.expectEqualSlices(f64, expected, row);
    }
    instance.reset();
    try testing.expect(!instance.isPrimed());
    try testing.expectEqual(0, instance.samplesSeen());
    for (samples[0..10], 0..) |price, i| {
        const replay = instance.update(price, time);
        if (i == 7 or i == 9) {
            const expected = if (i == 7) &saved else &following;
            for (resultValues(expected), resultValues(&replay)) |target, actual| {
                try testing.expectEqualSlices(f64, target, actual);
            }
        }
    }
}

test "SWAMAM handles flat prices and validates Zig heatmap width" {
    var full = try SwamiMarketMode.init(testing.allocator, .{
        .min_period = 3,
        .max_period = max_heatmap_values + 2,
        .peak_average_length = 1,
    });
    defer full.deinit();
    for (0..full.warmupBars()) |_| _ = full.update(-10, 1234);
    const result = full.update(-10, 1234);
    try testing.expectEqual(max_heatmap_values, result.heatmap.values_len);
    try testing.expectEqual(0.5, result.heatmap.value_min);
    try testing.expectEqual(0.5, result.heatmap.value_max);
    for (result.heatmap.valuesSlice()) |value| try testing.expectEqual(0.5, value);
    for (resultValues(&result)[1..]) |row| {
        for (row) |value| try testing.expectEqual(0.0, value);
    }
    try testing.expectError(error.PeriodRangeTooWide, SwamiMarketMode.init(testing.allocator, .{
        .min_period = 3,
        .max_period = max_heatmap_values + 3,
        .peak_average_length = 1,
    }));
}

test "SWAMAM routes configured entity components" {
    const params = SwamiMarketModeParams{
        .min_period = 3,
        .max_period = 5,
        .peak_average_length = 5,
        .bar_component = .high,
        .quote_component = .bid,
        .trade_component = .volume,
    };
    var instance = try SwamiMarketMode.init(testing.allocator, params);
    defer instance.deinit();
    var control = try SwamiMarketMode.init(testing.allocator, params);
    defer control.deinit();
    const wrapped = instance.indicator();
    const time = 1234;
    for (0..4) |kind| {
        instance.reset();
        control.reset();
        for (fixtures.testHigh(), 0..) |price, i| {
            const output = switch (kind) {
                0 => wrapped.updateScalar(&.{ .time = time, .value = price }),
                1 => wrapped.updateBar(&.{
                    .time = time,
                    .open = 10,
                    .high = price,
                    .low = 0,
                    .close = 10 + @as(f64, @floatFromInt(i % 3)),
                    .volume = 0,
                }),
                2 => wrapped.updateQuote(&.{
                    .time = time,
                    .bid_price = price,
                    .ask_price = 200 + 10 * @as(f64, @floatFromInt(i % 4)),
                    .bid_size = 1,
                    .ask_size = 1,
                }),
                else => wrapped.updateTrade(&.{
                    .time = time,
                    .price = 100 + 20 * @as(f64, @floatFromInt(i % 3)),
                    .volume = price,
                }),
            };
            try testing.expectEqual(1, output.len);
            const column = &output.values[0].heatmap;
            const expected = control.update(price, time);
            try testing.expectEqual(time, column.time);
            try testing.expectEqualSlices(f64, expected.heatmap.valuesSlice(), column.valuesSlice());
        }
    }
}

test "SWAMAM metadata and component mnemonics" {
    const cases = [_]struct {
        bar_input: ?bar_component.BarComponent = null,
        quote_input: ?quote_component.QuoteComponent = null,
        trade_input: ?trade_component.TradeComponent = null,
        suffix: []const u8 = ", hl/2",
    }{
        .{},
        .{ .bar_input = .high, .suffix = ", h" },
        .{ .quote_input = .bid, .suffix = ", hl/2, b" },
        .{ .trade_input = .volume, .suffix = ", hl/2, v" },
        .{ .bar_input = .high, .quote_input = .bid, .suffix = ", h, b" },
        .{ .bar_input = .high, .trade_input = .volume, .suffix = ", h, v" },
        .{ .quote_input = .bid, .trade_input = .volume, .suffix = ", hl/2, b, v" },
    };
    for (cases) |example| {
        var instance = try SwamiMarketMode.init(testing.allocator, .{
            .bar_component = example.bar_input,
            .quote_component = example.quote_input,
            .trade_component = example.trade_input,
        });
        defer instance.deinit();
        var metadata: Metadata = undefined;
        instance.getMetadata(&metadata);
        var storage: [64]u8 = undefined;
        const expected = try std.fmt.bufPrint(&storage, "swamam(4, 48, 0.25, 0.25, 50{s})", .{example.suffix});
        try testing.expectEqual(.swami_market_mode, metadata.identifier);
        try testing.expectEqualStrings(expected, metadata.mnemonic);
        try testing.expect(std.mem.indexOf(u8, metadata.description, "SWAMAM") != null);
        try testing.expectEqual(1, metadata.outputs_len);
        try testing.expectEqual(@as(i32, @backingInt(SwamiMarketModeOutput.value)), metadata.outputs_buf[0].kind);
        try testing.expectEqual(.heatmap, metadata.outputs_buf[0].shape);
        try testing.expectEqualStrings(expected, metadata.outputs_buf[0].mnemonic);
    }
}
