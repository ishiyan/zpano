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

const sqrt_two_pi: f64 = @sqrt(2.0) * math.pi;
const ln_two: f64 = @log(2.0);
const min_smoothing_period: f64 = 2.0;
const mnemonic_buffer_size: usize = 64;
const description_buffer_size: usize = 128;

pub const HurstCoefficientOutput = enum(u8) {
    value = 1,
};

pub const HurstCoefficientParams = struct {
    length: i32 = 30,
    smoothing_period: f64 = 20.0,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = HurstCoefficientParams;

pub fn defaultParams() HurstCoefficientParams {
    return .{};
}

pub const Error = error{
    InvalidLength,
    InvalidSmoothingPeriod,
    UnstableCoefficients,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
    OutOfMemory,
};

pub const HurstCoefficientState = struct {
    accepted_samples: usize,
    n1: f64,
    n2: f64,
    n3: f64,
    dimension: f64,
    hurst: f64,
    value: f64,
    dimension_updated: bool,
};

pub const ResolvedParams = struct {
    length: usize,
    smoothing_period: f64,
};

const Coefficients = struct {
    c1: f64,
    c2: f64,
    c3: f64,
};

fn normalizeZero(number: f64) f64 {
    return if (number == 0.0) 0.0 else number;
}

fn superSmootherCoefficients(smoothing_period: f64) Error!Coefficients {
    const angle = sqrt_two_pi / smoothing_period;
    const a_factor = @exp(-angle);
    const c2 = 2.0 * a_factor * @cos(angle);
    const c3 = -a_factor * a_factor;
    const c1 = 1.0 - c2 - c3;
    if (!(a_factor > 0.0 and a_factor < 1.0 and c1 > 0.0 and math.isFinite(c1) and math.isFinite(c2) and math.isFinite(c3))) {
        return error.UnstableCoefficients;
    }
    return .{ .c1 = c1, .c2 = c2, .c3 = c3 };
}

pub fn mnemonic(buffer: []u8, params: HurstCoefficientParams) Error![]const u8 {
    var triple_storage: [64]u8 = undefined;
    const suffix = component_triple_mnemonic_mod.componentTripleMnemonic(
        &triple_storage,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    return std.fmt.bufPrint(buffer, "hurst({d}, {d}{s})", .{
        params.length,
        normalizeZero(params.smoothing_period),
        suffix,
    }) catch return error.MnemonicTooLong;
}

pub const formatMnemonic = mnemonic;

pub const HurstCoefficient = struct {
    allocator: std.mem.Allocator,
    line: LineIndicator,
    resolved: ResolvedParams,
    half_length: usize,
    c1: f64,
    c2: f64,
    c3: f64,

    history: []f64,
    samples_seen: usize = 0,
    n1: f64 = 0.0,
    n2: f64 = 0.0,
    n3: f64 = 0.0,
    dimension: f64 = 0.0,
    hurst: f64 = 0.0,
    y1: f64 = 0.0,
    y2: f64 = 0.0,
    dimension_updated: bool = false,
    current_value: f64 = math.nan(f64),

    mnemonic_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [description_buffer_size]u8 = undefined,
    description_len: usize = 0,

    pub fn init(allocator: std.mem.Allocator, params: HurstCoefficientParams) Error!HurstCoefficient {
        if (params.length < 2 or @rem(params.length, 2) != 0) {
            return error.InvalidLength;
        }
        if (!math.isFinite(params.smoothing_period) or params.smoothing_period < min_smoothing_period) {
            return error.InvalidSmoothingPeriod;
        }

        const coeffs = try superSmootherCoefficients(params.smoothing_period);
        const window_length: usize = @intCast(params.length);

        var mnemonic_storage: [mnemonic_buffer_size]u8 = undefined;
        const mnemonic_slice = try mnemonic(&mnemonic_storage, params);
        const mnemonic_len = mnemonic_slice.len;

        var description_storage: [description_buffer_size]u8 = undefined;
        const description_slice = std.fmt.bufPrint(
            &description_storage,
            "Hurst Coefficient {s}",
            .{mnemonic_slice},
        ) catch return error.MnemonicTooLong;
        const description_len = description_slice.len;

        const history = allocator.alloc(f64, window_length) catch return error.OutOfMemory;
        @memset(history, 0.0);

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
                .smoothing_period = params.smoothing_period,
            },
            .half_length = window_length / 2,
            .c1 = coeffs.c1,
            .c2 = coeffs.c2,
            .c3 = coeffs.c3,
            .history = history,
            .samples_seen = 0,
            .n1 = 0.0,
            .n2 = 0.0,
            .n3 = 0.0,
            .dimension = 0.0,
            .hurst = 0.0,
            .y1 = 0.0,
            .y2 = 0.0,
            .dimension_updated = false,
            .current_value = math.nan(f64),
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = mnemonic_len,
            .description_storage = description_storage,
            .description_len = description_len,
        };
    }

    pub fn initDefault(allocator: std.mem.Allocator) Error!HurstCoefficient {
        return init(allocator, defaultParams());
    }

    pub fn deinit(self: *HurstCoefficient) void {
        self.allocator.free(self.history);
    }

    pub fn fixSlices(self: *HurstCoefficient) void {
        self.line.mnemonic = self.mnemonic_storage[0..self.mnemonic_len];
        self.line.description = self.description_storage[0..self.description_len];
    }

    pub fn reset(self: *HurstCoefficient) void {
        @memset(self.history, 0.0);
        self.samples_seen = 0;
        self.n1 = 0.0;
        self.n2 = 0.0;
        self.n3 = 0.0;
        self.dimension = 0.0;
        self.hurst = 0.0;
        self.y1 = 0.0;
        self.y2 = 0.0;
        self.dimension_updated = false;
        self.current_value = math.nan(f64);
    }

    pub fn mnemonicText(self: *const HurstCoefficient) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    pub fn descriptionText(self: *const HurstCoefficient) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn parameters(self: *const HurstCoefficient) ResolvedParams {
        return self.resolved;
    }

    pub fn length(self: *const HurstCoefficient) usize {
        return self.resolved.length;
    }

    pub fn smoothingPeriod(self: *const HurstCoefficient) f64 {
        return self.resolved.smoothing_period;
    }

    pub fn warmupBars(self: *const HurstCoefficient) usize {
        return self.resolved.length;
    }

    pub fn samplesSeen(self: *const HurstCoefficient) usize {
        return self.samples_seen;
    }

    pub fn value(self: *const HurstCoefficient) f64 {
        return self.current_value;
    }

    pub fn isPrimed(self: *const HurstCoefficient) bool {
        return self.samples_seen > self.resolved.length;
    }

    pub fn state(self: *const HurstCoefficient) HurstCoefficientState {
        return .{
            .accepted_samples = self.samples_seen,
            .n1 = self.n1,
            .n2 = self.n2,
            .n3 = self.n3,
            .dimension = self.dimension,
            .hurst = self.hurst,
            .value = self.y1,
            .dimension_updated = self.dimension_updated,
        };
    }

    pub fn getMetadata(self: *const HurstCoefficient, out: *Metadata) void {
        const mnem = self.mnemonicText();
        const desc = self.descriptionText();
        build_metadata_mod.buildMetadata(
            out,
            .hurst_coefficient,
            mnem,
            desc,
            &[_]build_metadata_mod.OutputText{
                .{ .mnemonic = mnem, .description = desc },
            },
        );
    }

    pub fn tryUpdate(self: *HurstCoefficient, sample: f64) Error!f64 {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        if (math.isNan(sample)) {
            return math.nan(f64);
        }

        const window_length = self.resolved.length;
        const half = self.half_length;
        const half_float: f64 = @floatFromInt(half);
        const full_float: f64 = @floatFromInt(window_length);

        var recent_high = sample;
        var recent_low = sample;
        for (1..half) |index| {
            const entry = self.history[index - 1];
            if (entry > recent_high) {
                recent_high = entry;
            }
            if (entry < recent_low) {
                recent_low = entry;
            }
        }
        const n1 = (recent_high - recent_low) / half_float;

        var older_high = self.history[half - 1];
        var older_low = older_high;
        for (half + 1..window_length) |index| {
            const entry = self.history[index - 1];
            if (entry > older_high) {
                older_high = entry;
            }
            if (entry < older_low) {
                older_low = entry;
            }
        }
        const n2 = (older_high - older_low) / half_float;

        const full_high = if (older_high > recent_high) older_high else recent_high;
        const full_low = if (older_low < recent_low) older_low else recent_low;
        const n3 = (full_high - full_low) / full_float;

        var dimension = self.dimension;
        const updated = n1 > 0.0 and n2 > 0.0 and n3 > 0.0;
        if (updated) {
            dimension = 0.5 * ((@log(n1 + n2) - @log(n3)) / ln_two + self.dimension);
        }
        const hurst = 2.0 - dimension;
        const candidate_value = self.c1 * (hurst + self.hurst) / 2.0 + self.c2 * self.y1 + self.c3 * self.y2;

        if (!(math.isFinite(n1) and math.isFinite(n2) and math.isFinite(n3) and math.isFinite(dimension) and math.isFinite(hurst) and math.isFinite(candidate_value))) {
            return error.NumericOverflow;
        }

        std.mem.copyBackwards(f64, self.history[1..window_length], self.history[0 .. window_length - 1]);
        self.history[0] = sample;
        self.n1 = n1;
        self.n2 = n2;
        self.n3 = n3;
        self.dimension = dimension;
        self.hurst = hurst;
        self.dimension_updated = updated;
        self.y2 = self.y1;
        self.y1 = candidate_value;
        self.samples_seen += 1;

        if (self.samples_seen > window_length) {
            self.current_value = candidate_value;
            return candidate_value;
        }

        self.current_value = math.nan(f64);
        return math.nan(f64);
    }

    pub fn update(self: *HurstCoefficient, sample: f64) f64 {
        return self.tryUpdate(sample) catch @panic("HurstCoefficient.update: sample must be finite or NaN without overflow");
    }

    pub fn updateScalar(self: *HurstCoefficient, sample: *const Scalar) OutputArray {
        const computed = self.update(sample.value);
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateBar(self: *HurstCoefficient, sample: *const Bar) OutputArray {
        const computed = self.update(self.line.extractBar(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateQuote(self: *HurstCoefficient, sample: *const Quote) OutputArray {
        const computed = self.update(self.line.extractQuote(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateTrade(self: *HurstCoefficient, sample: *const Trade) OutputArray {
        const computed = self.update(self.line.extractTrade(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn indicator(self: *HurstCoefficient) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(HurstCoefficient);
};

const testing = std.testing;
const testdata = @import("testdata.zig");

const fixture_tolerance: f64 = 1e-13;
const exact_tolerance: f64 = 1e-14;

const ReferenceCase = struct {
    length: i32,
    smoothing_period: f64,
    expected: [252]f64,
};

fn buildReferenceCases() [12]ReferenceCase {
    return .{
        .{ .length = 30, .smoothing_period = 20.0, .expected = testdata.expectedL30_LP20_VALUE() },
        .{ .length = 20, .smoothing_period = 20.0, .expected = testdata.expectedL20_LP20_VALUE() },
        .{ .length = 200, .smoothing_period = 20.0, .expected = testdata.expectedL200_LP20_VALUE() },
        .{ .length = 2, .smoothing_period = 20.0, .expected = testdata.expectedL2_LP20_VALUE() },
        .{ .length = 4, .smoothing_period = 20.0, .expected = testdata.expectedL4_LP20_VALUE() },
        .{ .length = 10, .smoothing_period = 20.0, .expected = testdata.expectedL10_LP20_VALUE() },
        .{ .length = 60, .smoothing_period = 20.0, .expected = testdata.expectedL60_LP20_VALUE() },
        .{ .length = 100, .smoothing_period = 20.0, .expected = testdata.expectedL100_LP20_VALUE() },
        .{ .length = 250, .smoothing_period = 20.0, .expected = testdata.expectedL250_LP20_VALUE() },
        .{ .length = 252, .smoothing_period = 20.0, .expected = testdata.expectedL252_LP20_VALUE() },
        .{ .length = 30, .smoothing_period = 10.0, .expected = testdata.expectedL30_LP10_VALUE() },
        .{ .length = 30, .smoothing_period = 20.5, .expected = testdata.expectedL30_LP20_5_VALUE() },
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

test "HurstCoefficient: matches all 12 reference cases across 252 bars" {
    const input_close = testdata.testInput();
    const cases = buildReferenceCases();

    for (cases) |case_item| {
        var instance = try HurstCoefficient.init(testing.allocator, .{
            .length = case_item.length,
            .smoothing_period = case_item.smoothing_period,
        });
        defer instance.deinit();
        instance.fixSlices();

        const expected_warmup: usize = @intCast(case_item.length);
        try testing.expectEqual(expected_warmup, instance.warmupBars());
        try testing.expect(!instance.isPrimed());
        try testing.expect(math.isNan(instance.value()));

        for (input_close, 0..) |close_price, bar_index| {
            const actual = instance.update(close_price);
            try testing.expectEqual(bar_index >= expected_warmup, instance.isPrimed());
            try testing.expectEqual(bar_index + 1, instance.samplesSeen());
            try expectCloseOrNan(actual, case_item.expected[bar_index], fixture_tolerance);
            try expectCloseOrNan(instance.value(), case_item.expected[bar_index], fixture_tolerance);
        }
    }
}

test "HurstCoefficient: mnemonic, metadata, and descriptor" {
    var storage: [64]u8 = undefined;
    try testing.expectEqualStrings("hurst(30, 20)", try mnemonic(&storage, .{}));
    try testing.expectEqualStrings("hurst(30, 20.5)", try mnemonic(&storage, .{ .length = 30, .smoothing_period = 20.5 }));
    try testing.expectEqualStrings("hurst(30, 20, o)", try mnemonic(&storage, .{ .bar_component = .open }));
    try testing.expectEqualStrings("hurst(30, 20, b)", try mnemonic(&storage, .{ .quote_component = .bid }));
    try testing.expectEqualStrings("hurst(30, 20, v)", try mnemonic(&storage, .{ .trade_component = .volume }));
    try testing.expectEqualStrings(
        "hurst(30, 20, hl/2, b)",
        try mnemonic(&storage, .{ .bar_component = .median, .quote_component = .bid }),
    );
    try testing.expectEqualStrings(
        "hurst(30, 20, hlc/3, v)",
        try mnemonic(&storage, .{ .bar_component = .typical, .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "hurst(30, 20, a, v)",
        try mnemonic(&storage, .{ .quote_component = .ask, .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "hurst(30, 20, ohlc/4, a, v)",
        try mnemonic(&storage, .{ .bar_component = .average, .quote_component = .ask, .trade_component = .volume }),
    );

    var instance = try HurstCoefficient.initDefault(testing.allocator);
    defer instance.deinit();
    instance.fixSlices();

    try testing.expectEqual(@as(usize, 30), instance.length());
    try testing.expectEqual(@as(f64, 20.0), instance.smoothingPeriod());

    var meta: Metadata = undefined;
    instance.getMetadata(&meta);
    try testing.expectEqual(Identifier.hurst_coefficient, meta.identifier);
    try testing.expectEqualStrings("hurst(30, 20)", meta.mnemonic);
    try testing.expectEqualStrings("Hurst Coefficient hurst(30, 20)", meta.description);
    try testing.expectEqual(@as(usize, 1), meta.outputs_len);
    try testing.expectEqual(@intFromEnum(HurstCoefficientOutput.value), meta.outputs_buf[0].kind);
    try testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[0].shape);
    try testing.expectEqualStrings("hurst(30, 20)", meta.outputs_buf[0].mnemonic);

    const desc = descriptor_mod.descriptorOf(.hurst_coefficient) orelse return error.TestUnexpectedResult;
    try testing.expectEqualStrings("John Ehlers", desc.family);
    try testing.expectEqual(adaptivity_mod.Adaptivity.static_, desc.adaptivity);
    try testing.expectEqual(input_requirement_mod.InputRequirement.scalar_input, desc.input_requirement);
    try testing.expectEqual(volume_usage_mod.VolumeUsage.no_volume, desc.volume_usage);
    try testing.expectEqual(@as(usize, 1), desc.outputs.len);
    try testing.expectEqual(shape_mod.Shape.scalar, desc.outputs[0].shape);
    try testing.expectEqual(role_mod.Role.fractal_dimension, desc.outputs[0].role);
    try testing.expectEqual(pane_mod.Pane.own, desc.outputs[0].pane);
}

test "HurstCoefficient: entity adapters and vtable match scalar stream" {
    const input_open = testdata.testOpen();
    const input_high = testdata.testHigh();
    const input_low = testdata.testLow();
    const input_close = testdata.testInput();

    var via_bar = try HurstCoefficient.init(testing.allocator, .{ .bar_component = .open });
    defer via_bar.deinit();
    via_bar.fixSlices();

    var via_scalar = try HurstCoefficient.initDefault(testing.allocator);
    defer via_scalar.deinit();
    via_scalar.fixSlices();

    var via_quote = try HurstCoefficient.init(testing.allocator, .{ .quote_component = .mid });
    defer via_quote.deinit();
    via_quote.fixSlices();

    var via_trade = try HurstCoefficient.init(testing.allocator, .{ .trade_component = .price });
    defer via_trade.deinit();
    via_trade.fixSlices();

    const bar_iface = via_bar.indicator();

    for (0..64) |bar_index| {
        const sample = input_open[bar_index];
        const bar_entity = Bar{
            .time = @intCast(bar_index + 1),
            .open = sample,
            .high = input_high[bar_index],
            .low = input_low[bar_index],
            .close = input_close[bar_index],
            .volume = 1000.0,
        };
        const scalar_entity = Scalar{ .time = @intCast(bar_index + 1), .value = sample };
        const quote_entity = Quote{
            .time = @intCast(bar_index + 1),
            .bid_price = sample - 0.25,
            .ask_price = sample + 0.25,
            .bid_size = 10.0,
            .ask_size = 10.0,
        };
        const trade_entity = Trade{
            .time = @intCast(bar_index + 1),
            .price = sample,
            .volume = 25.0,
        };

        const bar_out = bar_iface.updateBar(&bar_entity);
        const scalar_out = via_scalar.updateScalar(&scalar_entity);
        const quote_out = via_quote.updateQuote(&quote_entity);
        const trade_out = via_trade.updateTrade(&trade_entity);

        try expectCloseOrNan(bar_out.values[0].scalar.value, scalar_out.values[0].scalar.value, exact_tolerance);
        try expectCloseOrNan(quote_out.values[0].scalar.value, scalar_out.values[0].scalar.value, exact_tolerance);
        try expectCloseOrNan(trade_out.values[0].scalar.value, scalar_out.values[0].scalar.value, exact_tolerance);
    }
}

test "HurstCoefficient: NaN, overflow transactionality, reset, scale invariance, and invalid params" {
    const input_close = testdata.testInput();

    var subject = try HurstCoefficient.initDefault(testing.allocator);
    defer subject.deinit();
    subject.fixSlices();

    var clean = try HurstCoefficient.initDefault(testing.allocator);
    defer clean.deinit();
    clean.fixSlices();

    for (0..60) |bar_index| {
        if (bar_index == 0 or bar_index == 15 or bar_index == 30 or bar_index == 45) {
            const before = subject.state();
            try testing.expect(math.isNan(subject.update(math.nan(f64))));
            try testing.expectEqual(before, subject.state());
        }
        try expectCloseOrNan(subject.update(input_close[bar_index]), clean.update(input_close[bar_index]), exact_tolerance);
    }

    const snapshot = subject.state();
    try testing.expectError(error.InvalidSample, subject.tryUpdate(math.inf(f64)));
    try testing.expectEqual(snapshot, subject.state());

    var overflow_probe = try HurstCoefficient.initDefault(testing.allocator);
    defer overflow_probe.deinit();
    overflow_probe.fixSlices();

    var overflow_control = try HurstCoefficient.initDefault(testing.allocator);
    defer overflow_control.deinit();
    overflow_control.fixSlices();

    for (0..60) |bar_index| {
        _ = overflow_probe.update(input_close[bar_index]);
        _ = overflow_control.update(input_close[bar_index]);
    }
    _ = overflow_probe.update(1e308);
    _ = overflow_control.update(1e308);
    const overflow_snapshot = overflow_probe.state();
    try testing.expectError(error.NumericOverflow, overflow_probe.tryUpdate(-1e308));
    try testing.expectEqual(overflow_snapshot, overflow_probe.state());
    try expectCloseOrNan(overflow_probe.update(input_close[60]), overflow_control.update(input_close[60]), exact_tolerance);

    subject.reset();
    var fresh = try HurstCoefficient.initDefault(testing.allocator);
    defer fresh.deinit();
    fresh.fixSlices();

    try testing.expectEqual(fresh.state(), subject.state());
    try testing.expect(!subject.isPrimed());
    for (0..45) |bar_index| {
        try expectCloseOrNan(subject.update(input_close[bar_index]), fresh.update(input_close[bar_index]), exact_tolerance);
    }

    var normal = try HurstCoefficient.initDefault(testing.allocator);
    defer normal.deinit();
    normal.fixSlices();

    var scaled = try HurstCoefficient.initDefault(testing.allocator);
    defer scaled.deinit();
    scaled.fixSlices();

    var short_window = try HurstCoefficient.init(testing.allocator, .{ .length = 2, .smoothing_period = 20.0 });
    defer short_window.deinit();
    short_window.fixSlices();

    for (input_close) |close_price| {
        const normal_out = normal.update(close_price);
        const scaled_out = scaled.update(8.0 * close_price);
        _ = short_window.update(close_price);
        try expectCloseOrNan(scaled.state().value, normal.state().value, 1e-11);
        try expectCloseOrNan(scaled_out, normal_out, 1e-11);
    }
    try testing.expectEqual(@as(f64, 0.0), short_window.state().dimension);
    try testing.expectEqual(@as(f64, 2.0), short_window.state().hurst);

    var long_window = try HurstCoefficient.init(testing.allocator, .{ .length = 252, .smoothing_period = 20.0 });
    defer long_window.deinit();
    long_window.fixSlices();
    for (input_close) |close_price| {
        try testing.expect(math.isNan(long_window.update(close_price)));
    }
    try testing.expect(!long_window.isPrimed());
    try testing.expect(math.isFinite(long_window.update(108.0)));
    try testing.expect(long_window.isPrimed());

    try testing.expectError(error.InvalidLength, HurstCoefficient.init(testing.allocator, .{ .length = 0 }));
    try testing.expectError(error.InvalidLength, HurstCoefficient.init(testing.allocator, .{ .length = 1 }));
    try testing.expectError(error.InvalidLength, HurstCoefficient.init(testing.allocator, .{ .length = 3 }));
    try testing.expectError(error.InvalidLength, HurstCoefficient.init(testing.allocator, .{ .length = -4 }));
    try testing.expectError(error.InvalidSmoothingPeriod, HurstCoefficient.init(testing.allocator, .{ .smoothing_period = 1.9 }));
    try testing.expectError(error.InvalidSmoothingPeriod, HurstCoefficient.init(testing.allocator, .{ .smoothing_period = math.nan(f64) }));
    try testing.expectError(error.InvalidSmoothingPeriod, HurstCoefficient.init(testing.allocator, .{ .smoothing_period = math.inf(f64) }));
    try testing.expectError(error.UnstableCoefficients, HurstCoefficient.init(testing.allocator, .{ .smoothing_period = 1e300 }));
}
