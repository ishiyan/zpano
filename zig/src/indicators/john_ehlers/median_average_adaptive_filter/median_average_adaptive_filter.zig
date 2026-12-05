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

const search_length: usize = 39;
const warmup_bars: usize = search_length - 1;
const minimum_output_length: usize = 3;
const initial_discrepancy: f64 = 0.2;
const default_threshold: f64 = 0.002;
const price_history_limit: usize = 4;
const mnemonic_buffer_size: usize = 64;
const description_buffer_size: usize = 128;

pub const MedianAverageAdaptiveFilterOutput = enum(u8) {
    value = 1,
};

pub const MedianAverageAdaptiveFilterParams = struct {
    threshold: f64 = default_threshold,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = MedianAverageAdaptiveFilterParams;

pub fn defaultParams() MedianAverageAdaptiveFilterParams {
    return .{};
}

pub const Error = error{
    InvalidThreshold,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
};

pub const MedianAverageAdaptiveFilterState = struct {
    samples_seen: usize,
    previous_prices: [price_history_limit]f64,
    price_count: usize,
    smoothed_history: [search_length]f64,
    smoothed_count: usize,
    candidate_ema: f64,
    filtered: f64,
    selected_length: ?usize,
    evaluated_length: ?usize,
    trial_count: usize,
    discrepancy: ?f64,
    alpha: ?f64,
};

pub const ResolvedParams = struct {
    threshold: f64,
};

fn normalizeZero(number: f64) f64 {
    return if (number == 0.0) 0.0 else number;
}

fn sortAscending(values: []f64) void {
    var outer: usize = 1;
    while (outer < values.len) : (outer += 1) {
        const current = values[outer];
        var inner: usize = outer;
        while (inner > 0 and values[inner - 1] > current) : (inner -= 1) {
            values[inner] = values[inner - 1];
        }
        values[inner] = current;
    }
}

pub fn mnemonic(storage: []u8, params: MedianAverageAdaptiveFilterParams) Error![]const u8 {
    var triple_storage: [64]u8 = undefined;
    const suffix = component_triple_mnemonic_mod.componentTripleMnemonic(
        &triple_storage,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    return std.fmt.bufPrint(storage, "maaf({d}{s})", .{
        normalizeZero(params.threshold),
        suffix,
    }) catch return error.MnemonicTooLong;
}

pub const formatMnemonic = mnemonic;

pub const MedianAverageAdaptiveFilter = struct {
    line: LineIndicator,
    resolved: ResolvedParams,

    prices: [price_history_limit]f64 = @splat(0.0),
    price_count: usize = 0,
    smoothed: [search_length]f64 = @splat(0.0),
    smoothed_count: usize = 0,
    samples_seen: usize = 0,
    candidate: f64 = 0.0,
    filtered: f64 = 0.0,
    primed: bool = false,
    current_value: f64 = math.nan(f64),
    selected_length: ?usize = null,
    evaluated_length: ?usize = null,
    trial_count: usize = 0,
    discrepancy: ?f64 = null,
    alpha: ?f64 = null,

    mnemonic_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [description_buffer_size]u8 = undefined,
    description_len: usize = 0,

    pub fn init(params: MedianAverageAdaptiveFilterParams) Error!MedianAverageAdaptiveFilter {
        if (!math.isFinite(params.threshold) or params.threshold < 0.0) {
            return error.InvalidThreshold;
        }

        var mnemonic_storage: [mnemonic_buffer_size]u8 = undefined;
        const mnemonic_slice = try mnemonic(&mnemonic_storage, params);
        const mnemonic_len = mnemonic_slice.len;

        var description_storage: [description_buffer_size]u8 = undefined;
        const description_slice = std.fmt.bufPrint(
            &description_storage,
            "Median-average adaptive filter {s}",
            .{mnemonic_slice},
        ) catch return error.MnemonicTooLong;
        const description_len = description_slice.len;

        return .{
            .line = LineIndicator.new(
                mnemonic_storage[0..mnemonic_len],
                description_storage[0..description_len],
                params.bar_component,
                params.quote_component,
                params.trade_component,
            ),
            .resolved = .{ .threshold = params.threshold },
            .prices = @splat(0.0),
            .price_count = 0,
            .smoothed = @splat(0.0),
            .smoothed_count = 0,
            .samples_seen = 0,
            .candidate = 0.0,
            .filtered = 0.0,
            .primed = false,
            .current_value = math.nan(f64),
            .selected_length = null,
            .evaluated_length = null,
            .trial_count = 0,
            .discrepancy = null,
            .alpha = null,
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = mnemonic_len,
            .description_storage = description_storage,
            .description_len = description_len,
        };
    }

    pub fn initDefault() Error!MedianAverageAdaptiveFilter {
        return init(defaultParams());
    }

    pub fn deinit(self: *MedianAverageAdaptiveFilter) void {
        _ = self;
    }

    pub fn fixSlices(self: *MedianAverageAdaptiveFilter) void {
        self.line.mnemonic = self.mnemonic_storage[0..self.mnemonic_len];
        self.line.description = self.description_storage[0..self.description_len];
    }

    pub fn reset(self: *MedianAverageAdaptiveFilter) void {
        self.prices = @splat(0.0);
        self.price_count = 0;
        self.smoothed = @splat(0.0);
        self.smoothed_count = 0;
        self.samples_seen = 0;
        self.candidate = 0.0;
        self.filtered = 0.0;
        self.primed = false;
        self.current_value = math.nan(f64);
        self.selected_length = null;
        self.evaluated_length = null;
        self.trial_count = 0;
        self.discrepancy = null;
        self.alpha = null;
    }

    pub fn mnemonicText(self: *const MedianAverageAdaptiveFilter) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    pub fn descriptionText(self: *const MedianAverageAdaptiveFilter) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn parameters(self: *const MedianAverageAdaptiveFilter) ResolvedParams {
        return self.resolved;
    }

    pub fn threshold(self: *const MedianAverageAdaptiveFilter) f64 {
        return self.resolved.threshold;
    }

    pub fn warmupBars(self: *const MedianAverageAdaptiveFilter) usize {
        _ = self;
        return warmup_bars;
    }

    pub fn samplesSeen(self: *const MedianAverageAdaptiveFilter) usize {
        return self.samples_seen;
    }

    pub fn value(self: *const MedianAverageAdaptiveFilter) f64 {
        return self.current_value;
    }

    pub fn isPrimed(self: *const MedianAverageAdaptiveFilter) bool {
        return self.primed;
    }

    pub fn state(self: *const MedianAverageAdaptiveFilter) MedianAverageAdaptiveFilterState {
        return .{
            .samples_seen = self.samples_seen,
            .previous_prices = self.prices,
            .price_count = self.price_count,
            .smoothed_history = self.smoothed,
            .smoothed_count = self.smoothed_count,
            .candidate_ema = self.candidate,
            .filtered = self.filtered,
            .selected_length = self.selected_length,
            .evaluated_length = self.evaluated_length,
            .trial_count = self.trial_count,
            .discrepancy = self.discrepancy,
            .alpha = self.alpha,
        };
    }

    pub fn getMetadata(self: *const MedianAverageAdaptiveFilter, out: *Metadata) void {
        const mnem = self.mnemonicText();
        const desc = self.descriptionText();
        build_metadata_mod.buildMetadata(
            out,
            .median_average_adaptive_filter,
            mnem,
            desc,
            &[_]build_metadata_mod.OutputText{
                .{ .mnemonic = mnem, .description = desc },
            },
        );
    }

    pub fn tryUpdate(self: *MedianAverageAdaptiveFilter, sample: f64) Error!f64 {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        if (math.isNan(sample)) {
            return math.nan(f64);
        }

        const bar_number = self.samples_seen + 1;
        var next_prices: [price_history_limit]f64 = @splat(0.0);
        next_prices[0] = sample;
        var price_slot: usize = 0;
        while (price_slot < price_history_limit - 1 and price_slot < self.price_count) : (price_slot += 1) {
            next_prices[price_slot + 1] = self.prices[price_slot];
        }
        const next_price_count: usize = if (self.price_count < price_history_limit)
            self.price_count + 1
        else
            price_history_limit;

        var smooth: f64 = 0.0;
        if (bar_number >= price_history_limit) {
            smooth = (next_prices[0] + 2.0 * next_prices[1] + 2.0 * next_prices[2] + next_prices[3]) / 6.0;
        }
        if (!math.isFinite(smooth)) {
            return error.NumericOverflow;
        }

        var next_smoothed: [search_length]f64 = @splat(0.0);
        next_smoothed[0] = smooth;
        var smooth_slot: usize = 0;
        while (smooth_slot < search_length - 1 and smooth_slot < self.smoothed_count) : (smooth_slot += 1) {
            next_smoothed[smooth_slot + 1] = self.smoothed[smooth_slot];
        }
        const next_smoothed_count: usize = if (self.smoothed_count < search_length)
            self.smoothed_count + 1
        else
            search_length;

        if (bar_number < search_length) {
            self.prices = next_prices;
            self.price_count = next_price_count;
            self.smoothed = next_smoothed;
            self.smoothed_count = next_smoothed_count;
            self.samples_seen = bar_number;
            self.primed = false;
            self.current_value = math.nan(f64);
            return math.nan(f64);
        }

        var length: isize = @intCast(search_length);
        var discrepancy: f64 = initial_discrepancy;
        const previous_candidate = self.candidate;
        var candidate = previous_candidate;
        var evaluated_length: ?usize = null;
        var trials: usize = 0;
        var scratch: [search_length]f64 = undefined;

        while (discrepancy > self.resolved.threshold) {
            const current_length: usize = @intCast(length);
            const trial_alpha = 2.0 / (@as(f64, @floatFromInt(current_length)) + 1.0);
            @memcpy(scratch[0..current_length], next_smoothed[0..current_length]);
            sortAscending(scratch[0..current_length]);
            const median_value = scratch[current_length / 2];

            candidate = trial_alpha * smooth + (1.0 - trial_alpha) * previous_candidate;
            if (!math.isFinite(candidate)) {
                return error.NumericOverflow;
            }

            if (median_value != 0.0) {
                discrepancy = @abs(median_value - candidate) / median_value;
                if (!math.isFinite(discrepancy)) {
                    return error.NumericOverflow;
                }
            }
            evaluated_length = current_length;
            trials += 1;
            length -= 2;
            if (length <= 0) {
                break;
            }
        }

        const selected_length: usize = if (length < @as(isize, @intCast(minimum_output_length)))
            minimum_output_length
        else
            @intCast(length);
        const output_alpha = 2.0 / (@as(f64, @floatFromInt(selected_length)) + 1.0);
        const filtered = output_alpha * smooth + (1.0 - output_alpha) * self.filtered;
        if (!math.isFinite(filtered)) {
            return error.NumericOverflow;
        }

        self.prices = next_prices;
        self.price_count = next_price_count;
        self.smoothed = next_smoothed;
        self.smoothed_count = next_smoothed_count;
        self.candidate = candidate;
        self.filtered = filtered;
        self.samples_seen = bar_number;
        self.primed = true;
        self.current_value = filtered;
        self.selected_length = selected_length;
        self.evaluated_length = evaluated_length;
        self.trial_count = trials;
        self.discrepancy = discrepancy;
        self.alpha = output_alpha;

        return filtered;
    }

    pub fn update(self: *MedianAverageAdaptiveFilter, sample: f64) f64 {
        return self.tryUpdate(sample) catch @panic("MedianAverageAdaptiveFilter.update: sample must be finite or NaN without overflow");
    }

    pub fn updateScalar(self: *MedianAverageAdaptiveFilter, sample: *const Scalar) OutputArray {
        const computed = self.update(sample.value);
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateBar(self: *MedianAverageAdaptiveFilter, sample: *const Bar) OutputArray {
        const computed = self.update(self.line.extractBar(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateQuote(self: *MedianAverageAdaptiveFilter, sample: *const Quote) OutputArray {
        const computed = self.update(self.line.extractQuote(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateTrade(self: *MedianAverageAdaptiveFilter, sample: *const Trade) OutputArray {
        const computed = self.update(self.line.extractTrade(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn indicator(self: *MedianAverageAdaptiveFilter) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(MedianAverageAdaptiveFilter);
};

const testing = std.testing;
const testdata = @import("testdata.zig");

const fixture_tolerance: f64 = 3e-12;
const exact_tolerance: f64 = 1e-13;

const ReferenceCase = struct {
    threshold: f64,
    expected: [252]f64,
};

fn chronologicalOracle(prices: [252]f64, threshold_value: f64) [252]f64 {
    var smooth: [252]f64 = @splat(0.0);
    var trial_history: [252]f64 = @splat(0.0);
    var filter_history: [252]f64 = @splat(0.0);
    var outputs: [252]f64 = @splat(math.nan(f64));
    var window: [search_length]f64 = undefined;

    var bar_index: usize = 0;
    while (bar_index < prices.len) : (bar_index += 1) {
        if (bar_index >= 3) {
            smooth[bar_index] = (prices[bar_index] + 2.0 * prices[bar_index - 1] + 2.0 * prices[bar_index - 2] + prices[bar_index - 3]) / 6.0;
        }
        if (bar_index < 38) {
            continue;
        }
        const previous_trial = trial_history[bar_index - 1];
        var length: isize = 39;
        var difference: f64 = 0.2;
        var trial = previous_trial;
        while (difference > threshold_value) {
            const current_len: usize = @intCast(length);
            @memcpy(window[0..current_len], smooth[bar_index + 1 - current_len .. bar_index + 1]);
            sortAscending(window[0..current_len]);
            const middle = window[(current_len - 1) / 2];
            const trial_alpha = 2.0 / (@as(f64, @floatFromInt(current_len)) + 1.0);
            trial = trial_alpha * smooth[bar_index] + (1.0 - trial_alpha) * previous_trial;
            if (middle != 0.0) {
                difference = @abs(middle - trial) / middle;
            }
            length -= 2;
            if (length <= 0) {
                break;
            }
        }
        const selected: usize = if (length < 3) 3 else @intCast(length);
        const out_alpha = 2.0 / (@as(f64, @floatFromInt(selected)) + 1.0);
        filter_history[bar_index] = out_alpha * smooth[bar_index] + (1.0 - out_alpha) * filter_history[bar_index - 1];
        trial_history[bar_index] = trial;
        outputs[bar_index] = filter_history[bar_index];
    }
    return outputs;
}

fn buildReferenceCases() [14]ReferenceCase {
    return .{
        .{ .threshold = 0.0, .expected = testdata.expectedT0() },
        .{ .threshold = 0.0001, .expected = testdata.expectedT0_0001() },
        .{ .threshold = 0.0005, .expected = testdata.expectedT0_0005() },
        .{ .threshold = 0.001, .expected = testdata.expectedT0_001() },
        .{ .threshold = 0.002, .expected = testdata.expectedT0_002() },
        .{ .threshold = 0.003, .expected = testdata.expectedT0_003() },
        .{ .threshold = 0.005, .expected = testdata.expectedT0_005() },
        .{ .threshold = 0.01, .expected = testdata.expectedT0_01() },
        .{ .threshold = 0.02, .expected = testdata.expectedT0_02() },
        .{ .threshold = 0.05, .expected = testdata.expectedT0_05() },
        .{ .threshold = 0.1, .expected = testdata.expectedT0_1() },
        .{ .threshold = 0.199, .expected = testdata.expectedT0_199() },
        .{ .threshold = 0.2, .expected = testdata.expectedT0_2() },
        .{ .threshold = 0.25, .expected = testdata.expectedT0_25() },
    };
}

fn expectCloseOrNan(actual: f64, expected: f64, tolerance: f64) !void {
    if (math.isNan(expected)) {
        try testing.expect(math.isNan(actual));
        return;
    }
    try testing.expect(!math.isNan(actual));
    const scale = @max(1.0, @abs(expected));
    try testing.expect(@abs(actual - expected) <= tolerance * scale);
}

test "MedianAverageAdaptiveFilter: matches all 14 reference cases across 252 bars" {
    const input_close = testdata.testInput();
    const cases = buildReferenceCases();

    for (cases) |case_item| {
        var instance = try MedianAverageAdaptiveFilter.init(.{ .threshold = case_item.threshold });
        defer instance.deinit();
        instance.fixSlices();

        try testing.expectEqual(@as(usize, 38), instance.warmupBars());
        try testing.expect(!instance.isPrimed());
        try testing.expect(math.isNan(instance.value()));

        const exact_expected = chronologicalOracle(input_close, case_item.threshold);
        for (input_close, 0..) |close_price, bar_index| {
            const actual = instance.update(close_price);
            try testing.expectEqual(bar_index + 1, instance.samplesSeen());
            if (bar_index < warmup_bars) {
                try testing.expect(!instance.isPrimed());
                try testing.expect(math.isNan(actual));
                try testing.expectEqual(@as(f64, 0.0), instance.state().candidate_ema);
                try testing.expectEqual(@as(f64, 0.0), instance.state().filtered);
            } else {
                try testing.expect(instance.isPrimed());
            }
            try expectCloseOrNan(actual, case_item.expected[bar_index], fixture_tolerance);
            try expectCloseOrNan(actual, exact_expected[bar_index], exact_tolerance);
            try expectCloseOrNan(instance.value(), case_item.expected[bar_index], fixture_tolerance);
        }
    }
}

test "MedianAverageAdaptiveFilter: mnemonic, metadata, and descriptor" {
    var storage: [64]u8 = undefined;
    try testing.expectEqualStrings("maaf(0.002)", try mnemonic(&storage, .{}));
    try testing.expectEqualStrings("maaf(0.0001)", try mnemonic(&storage, .{ .threshold = 0.0001 }));
    try testing.expectEqualStrings("maaf(0)", try mnemonic(&storage, .{ .threshold = -0.0 }));
    try testing.expectEqualStrings(
        "maaf(0.002)",
        try mnemonic(&storage, .{
            .threshold = 0.002,
            .bar_component = bar_component.default_bar_component,
            .quote_component = quote_component.default_quote_component,
            .trade_component = trade_component.default_trade_component,
        }),
    );
    try testing.expectEqualStrings("maaf(0.002, hl/2)", try mnemonic(&storage, .{ .threshold = 0.002, .bar_component = .median }));
    try testing.expectEqualStrings("maaf(0.002, b)", try mnemonic(&storage, .{ .threshold = 0.002, .quote_component = .bid }));
    try testing.expectEqualStrings("maaf(0.002, v)", try mnemonic(&storage, .{ .threshold = 0.002, .trade_component = .volume }));
    try testing.expectEqualStrings(
        "maaf(0.01, o, b)",
        try mnemonic(&storage, .{ .threshold = 0.01, .bar_component = .open, .quote_component = .bid }),
    );
    try testing.expectEqualStrings(
        "maaf(0.01, h, v)",
        try mnemonic(&storage, .{ .threshold = 0.01, .bar_component = .high, .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "maaf(0.01, a, v)",
        try mnemonic(&storage, .{ .threshold = 0.01, .quote_component = .ask, .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "maaf(0.01, ohlc/4, a, v)",
        try mnemonic(&storage, .{ .threshold = 0.01, .bar_component = .average, .quote_component = .ask, .trade_component = .volume }),
    );

    var instance = try MedianAverageAdaptiveFilter.initDefault();
    defer instance.deinit();
    instance.fixSlices();

    var meta: Metadata = undefined;
    instance.getMetadata(&meta);
    try testing.expectEqual(Identifier.median_average_adaptive_filter, meta.identifier);
    try testing.expectEqualStrings("maaf(0.002)", meta.mnemonic);
    try testing.expectEqualStrings("Median-average adaptive filter maaf(0.002)", meta.description);
    try testing.expectEqual(@as(usize, 1), meta.outputs_len);
    try testing.expectEqual(@intFromEnum(MedianAverageAdaptiveFilterOutput.value), meta.outputs_buf[0].kind);
    try testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[0].shape);
    try testing.expectEqualStrings("maaf(0.002)", meta.outputs_buf[0].mnemonic);

    const desc = descriptor_mod.descriptorOf(.median_average_adaptive_filter) orelse return error.TestUnexpectedResult;
    try testing.expectEqualStrings("John Ehlers", desc.family);
    try testing.expectEqual(adaptivity_mod.Adaptivity.adaptive, desc.adaptivity);
    try testing.expectEqual(input_requirement_mod.InputRequirement.scalar_input, desc.input_requirement);
    try testing.expectEqual(volume_usage_mod.VolumeUsage.no_volume, desc.volume_usage);
    try testing.expectEqual(@as(usize, 1), desc.outputs.len);
    try testing.expectEqual(role_mod.Role.smoother, desc.outputs[0].role);
    try testing.expectEqual(pane_mod.Pane.price, desc.outputs[0].pane);
    try testing.expectEqual(shape_mod.Shape.scalar, desc.outputs[0].shape);
}

test "MedianAverageAdaptiveFilter: entity adapters and vtable match scalar stream" {
    const input_open = testdata.testOpen();
    const input_high = testdata.testHigh();
    const input_low = testdata.testLow();
    const input_close = testdata.testInput();
    const expected_t0_002 = testdata.expectedT0_002();

    var via_bar_close = try MedianAverageAdaptiveFilter.initDefault();
    defer via_bar_close.deinit();
    via_bar_close.fixSlices();

    var via_bar_median = try MedianAverageAdaptiveFilter.init(.{ .threshold = 0.002, .bar_component = .median });
    defer via_bar_median.deinit();
    via_bar_median.fixSlices();

    var via_bar_median_ref = try MedianAverageAdaptiveFilter.initDefault();
    defer via_bar_median_ref.deinit();
    via_bar_median_ref.fixSlices();

    var via_scalar = try MedianAverageAdaptiveFilter.initDefault();
    defer via_scalar.deinit();
    via_scalar.fixSlices();

    var via_quote = try MedianAverageAdaptiveFilter.initDefault();
    defer via_quote.deinit();
    via_quote.fixSlices();

    var via_trade = try MedianAverageAdaptiveFilter.initDefault();
    defer via_trade.deinit();
    via_trade.fixSlices();

    const bar_iface = via_bar_close.indicator();

    for (0..input_close.len) |bar_index| {
        const close_price = input_close[bar_index];
        const high_price = input_high[bar_index];
        const low_price = input_low[bar_index];
        const open_price = input_open[bar_index];

        const bar_entity = Bar{
            .time = @intCast(bar_index + 1),
            .open = open_price,
            .high = high_price,
            .low = low_price,
            .close = close_price,
            .volume = 1000.0,
        };
        const scalar_entity = Scalar{ .time = @intCast(bar_index + 1), .value = close_price };
        const quote_entity = Quote{
            .time = @intCast(bar_index + 1),
            .bid_price = close_price,
            .ask_price = close_price,
            .bid_size = 10.0,
            .ask_size = 10.0,
        };
        const trade_entity = Trade{
            .time = @intCast(bar_index + 1),
            .price = close_price,
            .volume = 50.0,
        };

        const bar_out = bar_iface.updateBar(&bar_entity).values[0].scalar;
        const scalar_out = via_scalar.updateScalar(&scalar_entity).values[0].scalar;
        const quote_out = via_quote.updateQuote(&quote_entity).values[0].scalar;
        const trade_out = via_trade.updateTrade(&trade_entity).values[0].scalar;

        try expectCloseOrNan(bar_out.value, expected_t0_002[bar_index], fixture_tolerance);
        try expectCloseOrNan(bar_out.value, scalar_out.value, exact_tolerance);
        try expectCloseOrNan(quote_out.value, scalar_out.value, exact_tolerance);
        try expectCloseOrNan(trade_out.value, scalar_out.value, exact_tolerance);

        const bar_med_out = via_bar_median.updateBar(&bar_entity).values[0].scalar;
        const expected_med = via_bar_median_ref.update(0.5 * (high_price + low_price));
        try expectCloseOrNan(bar_med_out.value, expected_med, exact_tolerance);
    }
}

test "MedianAverageAdaptiveFilter: edge branches, NaN/Inf atomicity, reset, and validation" {
    const input_close = testdata.testInput();
    const expected_t0_005 = testdata.expectedT0_005();

    try testing.expectError(error.InvalidThreshold, MedianAverageAdaptiveFilter.init(.{ .threshold = -0.001 }));
    try testing.expectError(error.InvalidThreshold, MedianAverageAdaptiveFilter.init(.{ .threshold = -5.0 }));
    try testing.expectError(error.InvalidThreshold, MedianAverageAdaptiveFilter.init(.{ .threshold = math.nan(f64) }));
    try testing.expectError(error.InvalidThreshold, MedianAverageAdaptiveFilter.init(.{ .threshold = math.inf(f64) }));
    try testing.expectError(error.InvalidThreshold, MedianAverageAdaptiveFilter.init(.{ .threshold = -math.inf(f64) }));

    var zero_stream = try MedianAverageAdaptiveFilter.init(.{ .threshold = 0.0 });
    defer zero_stream.deinit();
    zero_stream.fixSlices();
    for (0..45) |_| {
        const computed = zero_stream.update(0.0);
        if (zero_stream.isPrimed()) {
            try testing.expectEqual(@as(f64, 0.0), computed);
            try testing.expectEqual(@as(usize, 20), zero_stream.state().trial_count);
            try testing.expectEqual(@as(?usize, 3), zero_stream.state().selected_length);
        }
    }

    var sentinel_stream = try MedianAverageAdaptiveFilter.init(.{ .threshold = 0.2 });
    defer sentinel_stream.deinit();
    sentinel_stream.fixSlices();
    for (input_close[0..50]) |close_price| {
        _ = sentinel_stream.update(close_price);
    }
    try testing.expectEqual(@as(?usize, null), sentinel_stream.state().evaluated_length);
    try testing.expectEqual(@as(usize, 0), sentinel_stream.state().trial_count);
    try testing.expectEqual(@as(?usize, 39), sentinel_stream.state().selected_length);

    var subject = try MedianAverageAdaptiveFilter.init(.{ .threshold = 0.005 });
    defer subject.deinit();
    subject.fixSlices();

    for (input_close, 0..) |close_price, bar_index| {
        if (bar_index == 0 or bar_index == 3 or bar_index == 38 or bar_index == 80) {
            const before_state = subject.state();
            const nan_out = subject.update(math.nan(f64));
            try testing.expect(math.isNan(nan_out));
            try testing.expectEqual(before_state, subject.state());
        }
        const snapshot = subject.state();
        try testing.expectError(error.InvalidSample, subject.tryUpdate(math.inf(f64)));
        try testing.expectError(error.InvalidSample, subject.tryUpdate(-math.inf(f64)));
        try testing.expectEqual(snapshot, subject.state());

        try expectCloseOrNan(subject.update(close_price), expected_t0_005[bar_index], fixture_tolerance);
    }

    var overflowing = try MedianAverageAdaptiveFilter.initDefault();
    defer overflowing.deinit();
    overflowing.fixSlices();
    for (0..3) |_| {
        _ = overflowing.update(1e308);
    }
    const overflow_snapshot = overflowing.state();
    try testing.expectError(error.NumericOverflow, overflowing.tryUpdate(1e308));
    try testing.expectEqual(overflow_snapshot, overflowing.state());

    subject.reset();
    var fresh = try MedianAverageAdaptiveFilter.init(.{ .threshold = 0.005 });
    defer fresh.deinit();
    fresh.fixSlices();

    try testing.expectEqual(fresh.state(), subject.state());
    try testing.expect(!subject.isPrimed());
    try testing.expect(math.isNan(subject.value()));
    for (input_close, 0..) |close_price, bar_index| {
        try expectCloseOrNan(subject.update(close_price), expected_t0_005[bar_index], fixture_tolerance);
    }
}
