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

const median_length: usize = 5;
const warmup_bars: usize = median_length - 1;
const min_lowpass_period: f64 = 4.0;
const mnemonic_buffer_size: usize = 64;
const description_buffer_size: usize = 128;

pub const RecursiveMedianFilterOutput = enum(u8) {
    value = 1,
};

pub const RecursiveMedianFilterParams = struct {
    lowpass_period: f64 = 12.0,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = RecursiveMedianFilterParams;

pub fn defaultParams() RecursiveMedianFilterParams {
    return .{};
}

pub const Error = error{
    InvalidLowpassPeriod,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
};

pub const RecursiveMedianFilterState = struct {
    accepted_samples: usize,
    window_count: usize,
    recursive_median: f64,
};

pub const ResolvedParams = struct {
    lowpass_period: f64,
};

fn normalizeZero(number: f64) f64 {
    return if (number == 0.0) 0.0 else number;
}

fn sort5(values: *[median_length]f64) void {
    var outer: usize = 1;
    while (outer < median_length) : (outer += 1) {
        const current = values[outer];
        var inner: usize = outer;
        while (inner > 0 and values[inner - 1] > current) : (inner -= 1) {
            values[inner] = values[inner - 1];
        }
        values[inner] = current;
    }
}

pub fn mnemonic(storage: []u8, params: RecursiveMedianFilterParams) Error![]const u8 {
    var triple_storage: [64]u8 = undefined;
    const suffix = component_triple_mnemonic_mod.componentTripleMnemonic(
        &triple_storage,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    return std.fmt.bufPrint(storage, "rmf({d}{s})", .{
        normalizeZero(params.lowpass_period),
        suffix,
    }) catch return error.MnemonicTooLong;
}

pub const formatMnemonic = mnemonic;

pub const RecursiveMedianFilter = struct {
    line: LineIndicator,
    resolved: ResolvedParams,
    alpha: f64,

    prices: [median_length]f64 = @splat(0.0),
    window_count: usize = 0,
    write_index: usize = 0,
    samples_seen: usize = 0,
    recursive_median: f64 = 0.0,
    primed: bool = false,
    current_value: f64 = math.nan(f64),

    mnemonic_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [description_buffer_size]u8 = undefined,
    description_len: usize = 0,

    pub fn init(params: RecursiveMedianFilterParams) Error!RecursiveMedianFilter {
        if (!math.isFinite(params.lowpass_period) or params.lowpass_period <= min_lowpass_period) {
            return error.InvalidLowpassPeriod;
        }

        const angle = 2.0 * math.pi / params.lowpass_period;
        const cosine = @cos(angle);
        const alpha = (cosine + @sin(angle) - 1.0) / cosine;
        if (!math.isFinite(alpha) or !(alpha > 0.0 and alpha < 1.0)) {
            return error.InvalidLowpassPeriod;
        }

        var mnemonic_storage: [mnemonic_buffer_size]u8 = undefined;
        const mnemonic_slice = try mnemonic(&mnemonic_storage, params);
        const mnemonic_len = mnemonic_slice.len;

        var description_storage: [description_buffer_size]u8 = undefined;
        const description_slice = std.fmt.bufPrint(
            &description_storage,
            "Recursive median filter {s}",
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
            .resolved = .{ .lowpass_period = params.lowpass_period },
            .alpha = alpha,
            .prices = @splat(0.0),
            .window_count = 0,
            .write_index = 0,
            .samples_seen = 0,
            .recursive_median = 0.0,
            .primed = false,
            .current_value = math.nan(f64),
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = mnemonic_len,
            .description_storage = description_storage,
            .description_len = description_len,
        };
    }

    pub fn initDefault() Error!RecursiveMedianFilter {
        return init(defaultParams());
    }

    pub fn deinit(self: *RecursiveMedianFilter) void {
        _ = self;
    }

    pub fn fixSlices(self: *RecursiveMedianFilter) void {
        self.line.mnemonic = self.mnemonic_storage[0..self.mnemonic_len];
        self.line.description = self.description_storage[0..self.description_len];
    }

    pub fn reset(self: *RecursiveMedianFilter) void {
        self.prices = @splat(0.0);
        self.window_count = 0;
        self.write_index = 0;
        self.samples_seen = 0;
        self.recursive_median = 0.0;
        self.primed = false;
        self.current_value = math.nan(f64);
    }

    pub fn mnemonicText(self: *const RecursiveMedianFilter) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    pub fn descriptionText(self: *const RecursiveMedianFilter) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn parameters(self: *const RecursiveMedianFilter) ResolvedParams {
        return self.resolved;
    }

    pub fn lowpassPeriod(self: *const RecursiveMedianFilter) f64 {
        return self.resolved.lowpass_period;
    }

    pub fn warmupBars(self: *const RecursiveMedianFilter) usize {
        _ = self;
        return warmup_bars;
    }

    pub fn samplesSeen(self: *const RecursiveMedianFilter) usize {
        return self.samples_seen;
    }

    pub fn value(self: *const RecursiveMedianFilter) f64 {
        return self.current_value;
    }

    pub fn isPrimed(self: *const RecursiveMedianFilter) bool {
        return self.primed;
    }

    pub fn state(self: *const RecursiveMedianFilter) RecursiveMedianFilterState {
        return .{
            .accepted_samples = self.samples_seen,
            .window_count = self.window_count,
            .recursive_median = self.recursive_median,
        };
    }

    pub fn getMetadata(self: *const RecursiveMedianFilter, out: *Metadata) void {
        const mnem = self.mnemonicText();
        const desc = self.descriptionText();
        build_metadata_mod.buildMetadata(
            out,
            .recursive_median_filter,
            mnem,
            desc,
            &[_]build_metadata_mod.OutputText{
                .{ .mnemonic = mnem, .description = desc },
            },
        );
    }

    pub fn tryUpdate(self: *RecursiveMedianFilter, sample: f64) Error!f64 {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        if (math.isNan(sample)) {
            return math.nan(f64);
        }

        const write_slot = self.write_index;
        const next_write = (write_slot + 1) % median_length;
        const next_count: usize = if (self.window_count < median_length)
            self.window_count + 1
        else
            median_length;

        if (next_count < median_length) {
            self.prices[write_slot] = sample;
            self.write_index = next_write;
            self.window_count = next_count;
            self.samples_seen += 1;
            self.recursive_median = 0.0;
            self.primed = false;
            self.current_value = math.nan(f64);
            return math.nan(f64);
        }

        var ordered = self.prices;
        ordered[write_slot] = sample;
        sort5(&ordered);
        const median_price = ordered[2];

        const next_rm = self.alpha * median_price + (1.0 - self.alpha) * self.recursive_median;
        if (!math.isFinite(next_rm)) {
            return error.NumericOverflow;
        }

        self.prices[write_slot] = sample;
        self.write_index = next_write;
        self.window_count = next_count;
        self.samples_seen += 1;
        self.recursive_median = next_rm;
        self.primed = true;
        self.current_value = next_rm;

        return next_rm;
    }

    pub fn update(self: *RecursiveMedianFilter, sample: f64) f64 {
        return self.tryUpdate(sample) catch @panic("RecursiveMedianFilter.update: sample must be finite or NaN without overflow");
    }

    pub fn updateScalar(self: *RecursiveMedianFilter, sample: *const Scalar) OutputArray {
        const computed = self.update(sample.value);
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateBar(self: *RecursiveMedianFilter, sample: *const Bar) OutputArray {
        const computed = self.update(self.line.extractBar(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateQuote(self: *RecursiveMedianFilter, sample: *const Quote) OutputArray {
        const computed = self.update(self.line.extractQuote(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateTrade(self: *RecursiveMedianFilter, sample: *const Trade) OutputArray {
        const computed = self.update(self.line.extractTrade(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn indicator(self: *RecursiveMedianFilter) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(RecursiveMedianFilter);
};

const testing = std.testing;
const testdata = @import("testdata.zig");

const fixture_tolerance: f64 = 5e-12;
const exact_tolerance: f64 = 1e-13;

const ReferenceCase = struct {
    lowpass_period: f64,
    expected: [252]f64,
};

fn articleReference(prices: [252]f64, lowpass_period: f64) [252]f64 {
    const angle = 2.0 * math.pi / lowpass_period;
    const cosine = @cos(angle);
    const alpha = (cosine + @sin(angle) - 1.0) / cosine;
    var outputs: [252]f64 = @splat(math.nan(f64));
    var recursive_median: f64 = 0.0;
    var step: usize = 4;
    while (step < prices.len) : (step += 1) {
        var window: [5]f64 = prices[step - 4 ..][0..5].*;
        sort5(&window);
        recursive_median = alpha * window[2] + (1.0 - alpha) * recursive_median;
        outputs[step] = recursive_median;
    }
    return outputs;
}

fn buildReferenceCases() [12]ReferenceCase {
    return .{
        .{ .lowpass_period = 4.5, .expected = testdata.expectedLP4_5() },
        .{ .lowpass_period = 5.0, .expected = testdata.expectedLP5() },
        .{ .lowpass_period = 6.0, .expected = testdata.expectedLP6() },
        .{ .lowpass_period = 8.0, .expected = testdata.expectedLP8() },
        .{ .lowpass_period = 12.0, .expected = testdata.expectedLP12() },
        .{ .lowpass_period = 16.0, .expected = testdata.expectedLP16() },
        .{ .lowpass_period = 24.0, .expected = testdata.expectedLP24() },
        .{ .lowpass_period = 30.0, .expected = testdata.expectedLP30() },
        .{ .lowpass_period = 40.0, .expected = testdata.expectedLP40() },
        .{ .lowpass_period = 100.0, .expected = testdata.expectedLP100() },
        .{ .lowpass_period = 252.0, .expected = testdata.expectedLP252() },
        .{ .lowpass_period = 500.0, .expected = testdata.expectedLP500() },
    };
}

fn expectCloseOrNan(actual: f64, expected: f64, tolerance: f64) !void {
    if (math.isNan(expected)) {
        try testing.expect(math.isNan(actual));
        return;
    }
    try testing.expect(!math.isNan(actual));
    try testing.expect(@abs(actual - expected) <= tolerance);
}

test "RecursiveMedianFilter: matches all 12 reference cases across 252 bars" {
    const input_close = testdata.testInput();
    const cases = buildReferenceCases();

    for (cases) |case_item| {
        var instance = try RecursiveMedianFilter.init(.{ .lowpass_period = case_item.lowpass_period });
        defer instance.deinit();
        instance.fixSlices();

        try testing.expectEqual(@as(usize, 4), instance.warmupBars());
        try testing.expect(!instance.isPrimed());
        try testing.expect(math.isNan(instance.value()));

        const exact_expected = articleReference(input_close, case_item.lowpass_period);
        for (input_close, 0..) |close_price, bar_index| {
            const actual = instance.update(close_price);
            try testing.expectEqual(bar_index + 1, instance.samplesSeen());
            if (bar_index < warmup_bars) {
                try testing.expect(!instance.isPrimed());
                try testing.expect(math.isNan(actual));
                try testing.expectEqual(@as(f64, 0.0), instance.state().recursive_median);
            } else {
                try testing.expect(instance.isPrimed());
            }
            try expectCloseOrNan(actual, case_item.expected[bar_index], fixture_tolerance);
            try expectCloseOrNan(actual, exact_expected[bar_index], exact_tolerance);
            try expectCloseOrNan(instance.value(), case_item.expected[bar_index], fixture_tolerance);
        }
    }
}

test "RecursiveMedianFilter: mnemonic, metadata, and descriptor" {
    var storage: [64]u8 = undefined;
    try testing.expectEqualStrings("rmf(12)", try mnemonic(&storage, .{}));
    try testing.expectEqualStrings("rmf(4.5)", try mnemonic(&storage, .{ .lowpass_period = 4.5 }));
    try testing.expectEqualStrings("rmf(0)", try mnemonic(&storage, .{ .lowpass_period = -0.0 }));
    try testing.expectEqualStrings("rmf(16, o)", try mnemonic(&storage, .{ .lowpass_period = 16.0, .bar_component = .open }));
    try testing.expectEqualStrings("rmf(16, b)", try mnemonic(&storage, .{ .lowpass_period = 16.0, .quote_component = .bid }));
    try testing.expectEqualStrings("rmf(16, v)", try mnemonic(&storage, .{ .lowpass_period = 16.0, .trade_component = .volume }));
    try testing.expectEqualStrings(
        "rmf(16, hl/2, b)",
        try mnemonic(&storage, .{ .lowpass_period = 16.0, .bar_component = .median, .quote_component = .bid }),
    );
    try testing.expectEqualStrings(
        "rmf(16, hlc/3, v)",
        try mnemonic(&storage, .{ .lowpass_period = 16.0, .bar_component = .typical, .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "rmf(16, a, v)",
        try mnemonic(&storage, .{ .lowpass_period = 16.0, .quote_component = .ask, .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "rmf(16, ohlc/4, a, v)",
        try mnemonic(&storage, .{ .lowpass_period = 16.0, .bar_component = .average, .quote_component = .ask, .trade_component = .volume }),
    );

    var instance = try RecursiveMedianFilter.initDefault();
    defer instance.deinit();
    instance.fixSlices();

    var meta: Metadata = undefined;
    instance.getMetadata(&meta);
    try testing.expectEqual(Identifier.recursive_median_filter, meta.identifier);
    try testing.expectEqualStrings("rmf(12)", meta.mnemonic);
    try testing.expectEqualStrings("Recursive median filter rmf(12)", meta.description);
    try testing.expectEqual(@as(usize, 1), meta.outputs_len);
    try testing.expectEqual(@intFromEnum(RecursiveMedianFilterOutput.value), meta.outputs_buf[0].kind);
    try testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[0].shape);
    try testing.expectEqualStrings("rmf(12)", meta.outputs_buf[0].mnemonic);

    const desc = descriptor_mod.descriptorOf(.recursive_median_filter) orelse return error.TestUnexpectedResult;
    try testing.expectEqualStrings("John Ehlers", desc.family);
    try testing.expectEqual(adaptivity_mod.Adaptivity.static_, desc.adaptivity);
    try testing.expectEqual(input_requirement_mod.InputRequirement.scalar_input, desc.input_requirement);
    try testing.expectEqual(volume_usage_mod.VolumeUsage.no_volume, desc.volume_usage);
    try testing.expectEqual(@as(usize, 1), desc.outputs.len);
    try testing.expectEqual(role_mod.Role.smoother, desc.outputs[0].role);
    try testing.expectEqual(pane_mod.Pane.price, desc.outputs[0].pane);
    try testing.expectEqual(shape_mod.Shape.scalar, desc.outputs[0].shape);
}

test "RecursiveMedianFilter: entity adapters and vtable match scalar stream" {
    const input_open = testdata.testOpen();
    const input_high = testdata.testHigh();
    const input_low = testdata.testLow();
    const input_close = testdata.testInput();
    const expected_lp12 = testdata.expectedLP12();

    var via_bar_close = try RecursiveMedianFilter.initDefault();
    defer via_bar_close.deinit();
    via_bar_close.fixSlices();

    var via_bar_median = try RecursiveMedianFilter.init(.{ .lowpass_period = 12.0, .bar_component = .median });
    defer via_bar_median.deinit();
    via_bar_median.fixSlices();

    var via_bar_median_ref = try RecursiveMedianFilter.initDefault();
    defer via_bar_median_ref.deinit();
    via_bar_median_ref.fixSlices();

    var via_scalar = try RecursiveMedianFilter.initDefault();
    defer via_scalar.deinit();
    via_scalar.fixSlices();

    var via_quote = try RecursiveMedianFilter.initDefault();
    defer via_quote.deinit();
    via_quote.fixSlices();

    var via_trade = try RecursiveMedianFilter.initDefault();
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

        try expectCloseOrNan(bar_out.value, expected_lp12[bar_index], fixture_tolerance);
        try expectCloseOrNan(bar_out.value, scalar_out.value, exact_tolerance);
        try expectCloseOrNan(quote_out.value, scalar_out.value, exact_tolerance);
        try expectCloseOrNan(trade_out.value, scalar_out.value, exact_tolerance);

        const bar_med_out = via_bar_median.updateBar(&bar_entity).values[0].scalar;
        const expected_med = via_bar_median_ref.update(0.5 * (high_price + low_price));
        try expectCloseOrNan(bar_med_out.value, expected_med, exact_tolerance);
    }
}

test "RecursiveMedianFilter: NaN skip, Inf rejection, reset, and parameter validation" {
    const input_close = testdata.testInput();
    const expected_lp16 = testdata.expectedLP16();

    try testing.expectError(error.InvalidLowpassPeriod, RecursiveMedianFilter.init(.{ .lowpass_period = 4.0 }));
    try testing.expectError(error.InvalidLowpassPeriod, RecursiveMedianFilter.init(.{ .lowpass_period = 3.0 }));
    try testing.expectError(error.InvalidLowpassPeriod, RecursiveMedianFilter.init(.{ .lowpass_period = 0.0 }));
    try testing.expectError(error.InvalidLowpassPeriod, RecursiveMedianFilter.init(.{ .lowpass_period = -5.0 }));
    try testing.expectError(error.InvalidLowpassPeriod, RecursiveMedianFilter.init(.{ .lowpass_period = math.nan(f64) }));
    try testing.expectError(error.InvalidLowpassPeriod, RecursiveMedianFilter.init(.{ .lowpass_period = math.inf(f64) }));
    try testing.expectError(error.InvalidLowpassPeriod, RecursiveMedianFilter.init(.{ .lowpass_period = -math.inf(f64) }));
    try testing.expectError(error.InvalidLowpassPeriod, RecursiveMedianFilter.init(.{ .lowpass_period = 1e300 }));

    var subject = try RecursiveMedianFilter.init(.{ .lowpass_period = 16.0 });
    defer subject.deinit();
    subject.fixSlices();

    for (input_close, 0..) |close_price, bar_index| {
        if (bar_index == 0 or bar_index == 3 or bar_index == 4 or bar_index == 25) {
            const before_state = subject.state();
            const nan_out = subject.update(math.nan(f64));
            try testing.expect(math.isNan(nan_out));
            try testing.expectEqual(before_state, subject.state());
        }
        const snapshot = subject.state();
        try testing.expectError(error.InvalidSample, subject.tryUpdate(math.inf(f64)));
        try testing.expectError(error.InvalidSample, subject.tryUpdate(-math.inf(f64)));
        try testing.expectEqual(snapshot, subject.state());

        try expectCloseOrNan(subject.update(close_price), expected_lp16[bar_index], fixture_tolerance);
    }

    subject.reset();
    var fresh = try RecursiveMedianFilter.init(.{ .lowpass_period = 16.0 });
    defer fresh.deinit();
    fresh.fixSlices();

    try testing.expectEqual(fresh.state(), subject.state());
    try testing.expect(!subject.isPrimed());
    try testing.expect(math.isNan(subject.value()));
    for (input_close, 0..) |close_price, bar_index| {
        try expectCloseOrNan(subject.update(close_price), expected_lp16[bar_index], fixture_tolerance);
    }
}
