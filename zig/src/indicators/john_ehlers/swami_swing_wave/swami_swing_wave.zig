//! Ehlers' NinjaTrader Swami Swing Wave heatmap.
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

/// Configure the inclusive period bank, bandwidth, and input components.
pub const SwamiSwingWaveParams = struct {
    min_period: usize = 8,
    max_period: usize = 40,
    delta: f64 = 0.1,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

/// Return the NinjaTrader defaults.
pub fn defaultParams() SwamiSwingWaveParams {
    return .{};
}

/// Output kind for Ehlers' Swami Swing Wave.
pub const SwamiSwingWaveOutput = enum(u8) {
    /// The swing-position heatmap column.
    value = 1,
};

pub const Error = error{
    InvalidParameters,
    PeriodRangeTooWide,
    InvalidSample,
    MnemonicTooLong,
    OutOfMemory,
};

/// Format the SWASW mnemonic and its input component suffix.
pub fn mnemonic(storage: []u8, params: SwamiSwingWaveParams) Error![]const u8 {
    var suffix_storage: [output_metadata.max_mnemonic_len]u8 = undefined;
    const suffix = componentTripleMnemonic(
        &suffix_storage,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    const arguments = .{ params.min_period, params.max_period, params.delta, suffix };
    return std.fmt.bufPrint(storage, "swasw({d}, {d}, {d}{s})", arguments) catch
        std.fmt.bufPrint(storage, "swasw({d}, {d}, {e}{s})", arguments) catch error.MnemonicTooLong;
}

const PeriodState = struct {
    alpha: f64,
    gain: f64,
    feedback: f64,
    band_pass_previous: f64 = 0,
    band_pass_older: f64 = 0,
    band_pass_history: []f64,

    fn init(allocator: std.mem.Allocator, period: usize, delta: f64) Error!PeriodState {
        @setFloatMode(.strict);
        const period_float: f64 = @floatFromInt(period);
        const beta = @cos(2.0 * math.pi / period_float);
        const gamma = 1.0 / @cos(4.0 * math.pi * delta / period_float);
        const alpha = gamma - @sqrt(gamma * gamma - 1.0);
        if (!(0.0 < alpha and alpha < 1.0)) return error.InvalidParameters;
        return .{
            .alpha = alpha,
            .gain = 0.5 * (1.0 - alpha),
            .feedback = beta * (1.0 + alpha),
            .band_pass_history = try allocator.alloc(f64, period),
        };
    }

    fn deinit(self: PeriodState, allocator: std.mem.Allocator) void {
        allocator.free(self.band_pass_history);
    }

    fn reset(self: *PeriodState) void {
        // Each window is overwritten by actual observations before it is read.
        self.band_pass_previous = 0;
        self.band_pass_older = 0;
    }

    fn update(self: *PeriodState, difference: f64, filtered_index: usize) void {
        @setFloatMode(.strict);
        const previous = self.band_pass_previous;
        const older = self.band_pass_older;
        const band_pass = self.gain * difference + self.feedback * previous - self.alpha * older;
        self.band_pass_previous = band_pass;
        self.band_pass_older = previous;
        self.band_pass_history[filtered_index % self.band_pass_history.len] = band_pass;
    }

    fn value(self: *const PeriodState) f64 {
        @setFloatMode(.strict);
        var lower = self.band_pass_previous;
        var upper = self.band_pass_previous;
        for (self.band_pass_history) |band_pass| {
            lower = @min(lower, band_pass);
            upper = @max(upper, band_pass);
        }
        const spread = upper - lower;
        // The NinjaTrader BPF uses the previous raw filter value for a flat range.
        if (spread <= 1e-12) return self.band_pass_older;
        return @min(1.0, @max(0.0, (self.band_pass_previous - lower) / spread));
    }
};

/// Stream swing positions across an inclusive bank of cycle periods.
pub const SwamiSwingWave = struct {
    allocator: std.mem.Allocator,
    params: SwamiSwingWaveParams,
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

    /// Create SWASW with the supplied parameters.
    pub fn init(allocator: std.mem.Allocator, params: SwamiSwingWaveParams) Error!SwamiSwingWave {
        const minimum = params.min_period;
        const maximum = params.max_period;
        if (minimum < 3 or maximum < minimum or maximum > math.maxInt(usize) - 2) return error.InvalidParameters;
        const width = maximum - minimum + 1;
        if (width > max_heatmap_values) return error.PeriodRangeTooWide;
        const minimum_float: f64 = @floatFromInt(minimum);
        if (!(0.0 < params.delta and params.delta < minimum_float / 8.0)) return error.InvalidParameters;

        const periods = try allocator.alloc(PeriodState, width);
        errdefer allocator.free(periods);
        var initialized: usize = 0;
        errdefer for (periods[0..initialized]) |period| period.deinit(allocator);
        for (periods, 0..) |*period, i| {
            period.* = try PeriodState.init(allocator, minimum + i, params.delta);
            initialized += 1;
        }
        var self = SwamiSwingWave{
            .allocator = allocator,
            .params = params,
            .bar_func = bar_component.componentValue(params.bar_component orelse bar_component.default_bar_component),
            .quote_func = quote_component.componentValue(params.quote_component orelse quote_component.default_quote_component),
            .trade_func = trade_component.componentValue(params.trade_component orelse trade_component.default_trade_component),
            .periods = periods,
        };
        const text = try mnemonic(&self.mnemonic_storage, params);
        self.mnemonic_len = text.len;
        const description = std.fmt.bufPrint(&self.description_storage, "Swami Swing Wave (SWASW) {s}", .{text}) catch
            return error.MnemonicTooLong;
        self.description_len = description.len;
        return self;
    }

    /// Release the filter bank and its histories.
    pub fn deinit(self: *SwamiSwingWave) void {
        for (self.periods) |period| period.deinit(self.allocator);
        self.allocator.free(self.periods);
    }

    /// Return the configuration.
    pub fn parameters(self: *const SwamiSwingWave) SwamiSwingWaveParams {
        return self.params;
    }

    /// Return the number of accepted samples before the first full column.
    pub fn warmupBars(self: *const SwamiSwingWave) usize {
        return self.params.max_period + 1;
    }

    /// Return the number of accepted samples since reset.
    pub fn samplesSeen(self: *const SwamiSwingWave) usize {
        return self.count;
    }

    /// Report whether the full period bank is available.
    pub fn isPrimed(self: *const SwamiSwingWave) bool {
        return self.count > self.warmupBars();
    }

    /// Restore the input history and recursive seeds.
    pub fn reset(self: *SwamiSwingWave) void {
        self.count = 0;
        self.price_previous = 0;
        self.price_older = 0;
        for (self.periods) |*period| period.reset();
    }

    /// Describe the SWASW heatmap.
    pub fn getMetadata(self: *const SwamiSwingWave, out: *Metadata) void {
        const text = self.mnemonic_storage[0..self.mnemonic_len];
        const description = self.description_storage[0..self.description_len];
        buildMetadata(out, .swami_swing_wave, text, description, &.{.{ .mnemonic = text, .description = description }});
    }

    /// Consume one sample and return an independently owned heatmap column.
    pub fn tryUpdate(self: *SwamiSwingWave, sample: f64, time: i64) Error!Heatmap {
        @setFloatMode(.strict);
        var column = Heatmap.empty(time, @floatFromInt(self.params.min_period), @floatFromInt(self.params.max_period), 1);
        if (math.isNan(sample)) return column;
        if (!math.isFinite(sample)) return error.InvalidSample;

        if (self.count >= 2) {
            const filtered_index = self.count - 2;
            const difference = sample - self.price_older;
            for (self.periods) |*period| period.update(difference, filtered_index);
        }
        self.price_older = self.price_previous;
        self.price_previous = sample;
        self.count += 1;
        if (!self.isPrimed()) return column;

        var value_min = math.inf(f64);
        var value_max = -math.inf(f64);
        for (self.periods, 0..) |*period, i| {
            const value = period.value();
            column.values[i] = value;
            value_min = @min(value_min, value);
            value_max = @max(value_max, value);
        }
        column.values_len = self.periods.len;
        column.value_min = value_min;
        column.value_max = value_max;
        return column;
    }

    /// Consume one sample and panic if the input is invalid.
    pub fn update(self: *SwamiSwingWave, sample: f64, time: i64) Heatmap {
        return self.tryUpdate(sample, time) catch |err| @panic(@errorName(err));
    }

    fn wrapColumn(column: Heatmap) OutputArray {
        var output = OutputArray{};
        output.append(.{ .heatmap = column });
        return output;
    }

    pub fn updateScalar(self: *SwamiSwingWave, sample: *const Scalar) OutputArray {
        return wrapColumn(self.update(sample.value, sample.time));
    }

    pub fn updateBar(self: *SwamiSwingWave, sample: *const Bar) OutputArray {
        return wrapColumn(self.update(self.bar_func(sample.*), sample.time));
    }

    pub fn updateQuote(self: *SwamiSwingWave, sample: *const Quote) OutputArray {
        return wrapColumn(self.update(self.quote_func(sample.*), sample.time));
    }

    pub fn updateTrade(self: *SwamiSwingWave, sample: *const Trade) OutputArray {
        return wrapColumn(self.update(self.trade_func(sample.*), sample.time));
    }

    pub fn indicator(self: *SwamiSwingWave) indicator_mod.Indicator {
        return .{ .ptr = @ptrCast(self), .vtable = &vtable };
    }

    const vtable = indicator_mod.Indicator.GenVTable(SwamiSwingWave);
};

const testing = std.testing;
const fixtures = @import("testdata.zig");

fn expectFixture(
    params: SwamiSwingWaveParams,
    comptime width: usize,
    heatmaps: *const [252][width]f64,
    minima: *const [252]f64,
    maxima: *const [252]f64,
) !void {
    var instance = try SwamiSwingWave.init(testing.allocator, params);
    defer instance.deinit();
    const warmup = params.max_period + 1;
    try testing.expectEqual(warmup, instance.warmupBars());
    try testing.expectEqual(width, params.max_period - params.min_period + 1);
    for (fixtures.testInput(), 0..) |price, i| {
        errdefer std.debug.print("SWASW fixture {any}, bar {d}\n", .{ params, i });
        const time: i64 = @intCast(i);
        const column = instance.update(price, time);
        try testing.expectEqual(time, column.time);
        try testing.expectEqual(@as(f64, @floatFromInt(params.min_period)), column.parameter_first);
        try testing.expectEqual(@as(f64, @floatFromInt(params.max_period)), column.parameter_last);
        try testing.expectEqual(1.0, column.parameter_resolution);
        try testing.expectEqual(i >= warmup, instance.isPrimed());
        if (i < warmup) {
            try testing.expect(column.isEmpty());
            for ([_]f64{ column.value_min, column.value_max, minima[i], maxima[i] }) |value| {
                try testing.expect(math.isNan(value));
            }
            for (heatmaps[i]) |value| try testing.expect(math.isNan(value));
            continue;
        }
        try testing.expectEqual(width, column.values_len);
        try testing.expectApproxEqAbs(minima[i], column.value_min, 1e-13);
        try testing.expectApproxEqAbs(maxima[i], column.value_max, 1e-13);
        var lower = math.inf(f64);
        var upper = -math.inf(f64);
        for (heatmaps[i], column.valuesSlice(), 0..) |expected, actual, j| {
            errdefer std.debug.print("SWASW bin {d}\n", .{j});
            try testing.expectApproxEqAbs(expected, actual, 1e-13);
            lower = @min(lower, actual);
            upper = @max(upper, actual);
        }
        try testing.expectEqual(lower, column.value_min);
        try testing.expectEqual(upper, column.value_max);
    }
    try testing.expectEqual(252, instance.samplesSeen());
}

test "SWASW matches all eight reference cases" {
    try expectFixture(.{ .min_period = 8, .max_period = 40, .delta = 0.1 }, 33, &fixtures.expectedP08_P140_D0_1_HEATMAP(), &fixtures.expectedP08_P140_D0_1_MIN(), &fixtures.expectedP08_P140_D0_1_MAX());
    try expectFixture(.{ .min_period = 16, .max_period = 48, .delta = 0.1 }, 33, &fixtures.expectedP016_P148_D0_1_HEATMAP(), &fixtures.expectedP016_P148_D0_1_MIN(), &fixtures.expectedP016_P148_D0_1_MAX());
    try expectFixture(.{ .min_period = 3, .max_period = 12, .delta = 0.1 }, 10, &fixtures.expectedP03_P112_D0_1_HEATMAP(), &fixtures.expectedP03_P112_D0_1_MIN(), &fixtures.expectedP03_P112_D0_1_MAX());
    try expectFixture(.{ .min_period = 8, .max_period = 24, .delta = 0.1 }, 17, &fixtures.expectedP08_P124_D0_1_HEATMAP(), &fixtures.expectedP08_P124_D0_1_MIN(), &fixtures.expectedP08_P124_D0_1_MAX());
    try expectFixture(.{ .min_period = 8, .max_period = 40, .delta = 0.25 }, 33, &fixtures.expectedP08_P140_D0_25_HEATMAP(), &fixtures.expectedP08_P140_D0_25_MIN(), &fixtures.expectedP08_P140_D0_25_MAX());
    try expectFixture(.{ .min_period = 8, .max_period = 40, .delta = 0.5 }, 33, &fixtures.expectedP08_P140_D0_5_HEATMAP(), &fixtures.expectedP08_P140_D0_5_MIN(), &fixtures.expectedP08_P140_D0_5_MAX());
    try expectFixture(.{ .min_period = 40, .max_period = 40, .delta = 0.1 }, 1, &fixtures.expectedP040_P140_D0_1_HEATMAP(), &fixtures.expectedP040_P140_D0_1_MIN(), &fixtures.expectedP040_P140_D0_1_MAX());
    try expectFixture(.{ .min_period = 8, .max_period = 250, .delta = 0.1 }, 243, &fixtures.expectedP08_P1250_D0_1_HEATMAP(), &fixtures.expectedP08_P1250_D0_1_MIN(), &fixtures.expectedP08_P1250_D0_1_MAX());
}

test "SWASW skips invalid input, resets, and owns each column" {
    var instance = try SwamiSwingWave.init(testing.allocator, .{ .min_period = 3, .max_period = 5 });
    defer instance.deinit();
    const time = 1234;
    const samples = fixtures.testInput();
    const nan = math.nan(f64);
    try testing.expect(instance.update(nan, time).isEmpty());
    try testing.expect(instance.update(samples[0], time).isEmpty());
    try testing.expect(instance.update(nan, time).isEmpty());
    for (samples[1..6]) |price| try testing.expect(instance.update(price, time).isEmpty());
    const first = instance.update(samples[6], time);
    const saved = first;
    const missing = instance.update(nan, time + 1);
    try testing.expectEqual(time + 1, missing.time);
    try testing.expect(missing.isEmpty());
    try testing.expect(math.isNan(missing.value_min) and math.isNan(missing.value_max));
    for ([_]f64{ math.inf(f64), -math.inf(f64) }) |invalid| {
        try testing.expectError(error.InvalidSample, instance.tryUpdate(invalid, time));
    }
    try testing.expect(instance.isPrimed());
    try testing.expectEqual(7, instance.samplesSeen());
    var changed = instance.update(samples[7], time);
    changed.values[0] = nan;
    const following = instance.update(samples[8], time);
    try testing.expectEqualSlices(f64, saved.valuesSlice(), first.valuesSlice());
    instance.reset();
    try testing.expect(!instance.isPrimed());
    try testing.expectEqual(0, instance.samplesSeen());
    for (samples[0..6]) |price| try testing.expect(instance.update(price, time).isEmpty());
    const replay_first = instance.update(samples[6], time);
    try testing.expectEqualSlices(f64, saved.valuesSlice(), replay_first.valuesSlice());
    _ = instance.update(samples[7], time);
    const replay_following = instance.update(samples[8], time);
    try testing.expectEqualSlices(f64, following.valuesSlice(), replay_following.valuesSlice());
}

test "SWASW uses the previous raw filter when the range is nearly flat" {
    var instance = try SwamiSwingWave.init(testing.allocator, .{ .min_period = 8, .max_period = 8, .delta = 0.5 });
    defer instance.deinit();
    for (0..499) |i| _ = instance.update(20 * @as(f64, @floatFromInt(i)), 0);
    const column = instance.update(20 * 499, 0);
    try testing.expectEqual(1, column.values_len);
    try testing.expectApproxEqAbs(20 * @sqrt(2.0), column.values[0], 1e-10);
    try testing.expectEqual(column.values[0], column.value_min);
    try testing.expectEqual(column.values[0], column.value_max);
}

test "SWASW accepts the heatmap capacity and rejects wider banks" {
    var instance = try SwamiSwingWave.init(testing.allocator, .{
        .min_period = 3,
        .max_period = max_heatmap_values + 2,
    });
    defer instance.deinit();
    for (0..instance.warmupBars()) |_| _ = instance.update(-10, 0);
    const column = instance.update(-10, 0);
    try testing.expectEqual(max_heatmap_values, column.values_len);
    try testing.expectEqual(0.0, column.value_min);
    try testing.expectEqual(0.0, column.value_max);
    for (column.valuesSlice()) |value| try testing.expectEqual(0.0, value);
    try testing.expectError(error.PeriodRangeTooWide, SwamiSwingWave.init(testing.allocator, .{
        .min_period = 3,
        .max_period = max_heatmap_values + 3,
    }));
}

test "SWASW routes entity components to a single timestamped column" {
    const samples = fixtures.testInput();
    const time = 1234;
    for (0..5) |kind| {
        const params: SwamiSwingWaveParams = if (kind == 4) defaultParams() else .{
            .min_period = 3,
            .max_period = 5,
            .bar_component = .high,
            .quote_component = .bid,
            .trade_component = .volume,
        };
        var instance = try SwamiSwingWave.init(testing.allocator, params);
        defer instance.deinit();
        var control = try SwamiSwingWave.init(testing.allocator, params);
        defer control.deinit();
        const wrapped = instance.indicator();
        for (samples[0..50]) |price| {
            const output = switch (kind) {
                0 => wrapped.updateScalar(&.{ .time = time, .value = price }),
                1 => wrapped.updateBar(&.{ .time = time, .open = 10, .high = price, .low = 0, .close = 10, .volume = 0 }),
                2 => wrapped.updateQuote(&.{ .time = time, .bid_price = price, .ask_price = 200, .bid_size = 1, .ask_size = 1 }),
                3 => wrapped.updateTrade(&.{ .time = time, .price = 100, .volume = price }),
                else => wrapped.updateBar(&.{ .time = time, .open = 10, .high = 120, .low = 0, .close = price, .volume = 0 }),
            };
            try testing.expectEqual(1, output.len);
            const column = &output.values[0].heatmap;
            const expected = control.update(price, time);
            try testing.expectEqual(time, column.time);
            try testing.expectEqualSlices(f64, expected.valuesSlice(), column.valuesSlice());
        }
    }
}

test "SWASW metadata and component mnemonics" {
    const cases = [_]struct {
        bar_input: ?bar_component.BarComponent = null,
        quote_input: ?quote_component.QuoteComponent = null,
        trade_input: ?trade_component.TradeComponent = null,
        suffix: []const u8 = "",
    }{
        .{},
        .{ .bar_input = .close, .quote_input = .mid, .trade_input = .price },
        .{ .bar_input = .high, .suffix = ", h" },
        .{ .quote_input = .bid, .suffix = ", b" },
        .{ .trade_input = .volume, .suffix = ", v" },
        .{ .bar_input = .high, .quote_input = .bid, .suffix = ", h, b" },
        .{ .bar_input = .high, .trade_input = .volume, .suffix = ", h, v" },
        .{ .quote_input = .bid, .trade_input = .volume, .suffix = ", b, v" },
    };
    for (cases) |example| {
        var instance = try SwamiSwingWave.init(testing.allocator, .{
            .bar_component = example.bar_input,
            .quote_component = example.quote_input,
            .trade_component = example.trade_input,
        });
        defer instance.deinit();
        var metadata: Metadata = undefined;
        instance.getMetadata(&metadata);
        var storage: [64]u8 = undefined;
        const expected = try std.fmt.bufPrint(&storage, "swasw(8, 40, 0.1{s})", .{example.suffix});
        try testing.expectEqual(.swami_swing_wave, metadata.identifier);
        try testing.expectEqualStrings(expected, metadata.mnemonic);
        try testing.expect(std.mem.indexOf(u8, metadata.description, "SWASW") != null);
        try testing.expectEqual(1, metadata.outputs_len);
        try testing.expectEqual(@as(i32, @backingInt(SwamiSwingWaveOutput.value)), metadata.outputs_buf[0].kind);
        try testing.expectEqual(.heatmap, metadata.outputs_buf[0].shape);
        try testing.expectEqualStrings(expected, metadata.outputs_buf[0].mnemonic);
    }
}
