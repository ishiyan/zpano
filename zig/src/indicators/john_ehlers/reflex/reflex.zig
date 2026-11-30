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

const sqrt_two: f64 = @sqrt(2.0);
const mnemonic_buffer_size: usize = 64;
const description_buffer_size: usize = 128;

/// Output series identifiers for Ehlers' Reflex (REFL) indicator.
pub const ReflexOutput = enum(u8) {
    value = 1,
};

/// Parameters for Ehlers' Reflex (REFL) indicator (TASC February 2020).
pub const ReflexParams = struct {
    length: i32 = 20,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = ReflexParams;

/// Returns Ehlers' February 2020 TASC default parameters (`length = 20`).
pub fn defaultParams() ReflexParams {
    return .{};
}

/// Error set returned by fallible Reflex constructors and streaming updates.
pub const Error = error{
    InvalidLength,
    UnstableCoefficients,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
    OutOfMemory,
};

/// Diagnostic snapshot of committed internal Reflex state.
pub const ReflexState = struct {
    filtered: f64,
    slope: f64,
    raw_average: f64,
    mean_square: f64,
    reflex: f64,
};

/// Validated runtime configuration for Reflex.
pub const ResolvedParams = struct {
    length: usize,
};

const Coefficients = struct {
    c1: f64,
    c2: f64,
    c3: f64,
};

fn emptyState() ReflexState {
    const nan_value = math.nan(f64);
    return .{
        .filtered = nan_value,
        .slope = nan_value,
        .raw_average = nan_value,
        .mean_square = 0.0,
        .reflex = nan_value,
    };
}

fn superSmootherCoefficients(window_len: usize) Error!Coefficients {
    const real_length: f64 = @floatFromInt(window_len);
    const smoothing_period = 0.5 * real_length;
    const angle = sqrt_two * math.pi / smoothing_period;
    const a1 = @exp(-angle);
    const b1 = 2.0 * a1 * @cos(angle);
    const c2 = b1;
    const c3 = -a1 * a1;
    const c1 = 1.0 - c2 - c3;
    if (!(a1 > 0.0 and a1 < 1.0 and c1 > 0.0 and math.isFinite(c1) and math.isFinite(c2) and math.isFinite(c3))) {
        return error.UnstableCoefficients;
    }
    return .{ .c1 = c1, .c2 = c2, .c3 = c3 };
}

/// Formats the canonical mnemonic for Reflex into `buffer`.
pub fn mnemonic(buffer: []u8, params: ReflexParams) Error![]const u8 {
    var triple_storage: [64]u8 = undefined;
    const suffix = component_triple_mnemonic_mod.componentTripleMnemonic(
        &triple_storage,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    return std.fmt.bufPrint(buffer, "refl({d}{s})", .{
        params.length,
        suffix,
    }) catch return error.MnemonicTooLong;
}

pub const formatMnemonic = mnemonic;

/// Ehlers' Reflex (REFL) chord-detrended, RMS-normalized oscillator.
pub const Reflex = struct {
    allocator: std.mem.Allocator,
    line: LineIndicator,
    resolved: ResolvedParams,
    c1: f64,
    c2: f64,
    c3: f64,

    filter_ring: []f64,
    filter_head: usize = 0,
    filter_count: usize = 0,
    samples_seen: usize = 0,
    previous_price: f64 = 0.0,
    filt1: f64 = 0.0,
    filt2: f64 = 0.0,
    mean_square: f64 = 0.0,
    last_output: f64 = 0.0,
    current_value: f64 = math.nan(f64),
    primed: bool = false,
    state_snapshot: ReflexState = emptyState(),

    mnemonic_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [description_buffer_size]u8 = undefined,
    description_len: usize = 0,

    /// Constructs a validated Reflex instance using `allocator` for the filtered ring buffer.
    pub fn init(allocator: std.mem.Allocator, params: ReflexParams) Error!Reflex {
        if (params.length < 1) {
            return error.InvalidLength;
        }
        const window_len: usize = @intCast(params.length);
        const coeffs = try superSmootherCoefficients(window_len);

        var mnemonic_storage: [mnemonic_buffer_size]u8 = undefined;
        const mnemonic_slice = try mnemonic(&mnemonic_storage, params);
        const mnemonic_len = mnemonic_slice.len;

        var description_storage: [description_buffer_size]u8 = undefined;
        const description_slice = std.fmt.bufPrint(
            &description_storage,
            "Reflex {s}",
            .{mnemonic_slice},
        ) catch return error.MnemonicTooLong;
        const description_len = description_slice.len;

        const filter_ring = allocator.alloc(f64, window_len) catch return error.OutOfMemory;
        @memset(filter_ring, 0.0);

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
                .length = window_len,
            },
            .c1 = coeffs.c1,
            .c2 = coeffs.c2,
            .c3 = coeffs.c3,
            .filter_ring = filter_ring,
            .filter_head = 0,
            .filter_count = 0,
            .samples_seen = 0,
            .previous_price = 0.0,
            .filt1 = 0.0,
            .filt2 = 0.0,
            .mean_square = 0.0,
            .last_output = 0.0,
            .current_value = math.nan(f64),
            .primed = false,
            .state_snapshot = emptyState(),
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = mnemonic_len,
            .description_storage = description_storage,
            .description_len = description_len,
        };
    }

    /// Constructs a Reflex instance with default parameters (`length = 20`).
    pub fn initDefault(allocator: std.mem.Allocator) Error!Reflex {
        return init(allocator, defaultParams());
    }

    /// Frees heap memory owned by this indicator.
    pub fn deinit(self: *Reflex) void {
        self.allocator.free(self.filter_ring);
    }

    /// Rebinds internal string slices after moving `Reflex` in memory.
    pub fn fixSlices(self: *Reflex) void {
        self.line.mnemonic = self.mnemonic_storage[0..self.mnemonic_len];
        self.line.description = self.description_storage[0..self.description_len];
    }

    /// Clears streaming state while preserving configuration and filter coefficients.
    pub fn reset(self: *Reflex) void {
        @memset(self.filter_ring, 0.0);
        self.filter_head = 0;
        self.filter_count = 0;
        self.samples_seen = 0;
        self.previous_price = 0.0;
        self.filt1 = 0.0;
        self.filt2 = 0.0;
        self.mean_square = 0.0;
        self.last_output = 0.0;
        self.current_value = math.nan(f64);
        self.primed = false;
        self.state_snapshot = emptyState();
    }

    pub fn mnemonicText(self: *const Reflex) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    pub fn descriptionText(self: *const Reflex) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn parameters(self: *const Reflex) ResolvedParams {
        return self.resolved;
    }

    pub fn length(self: *const Reflex) usize {
        return self.resolved.length;
    }

    pub fn smoothingPeriod(self: *const Reflex) f64 {
        const real_length: f64 = @floatFromInt(self.resolved.length);
        return 0.5 * real_length;
    }

    pub fn warmupBars(self: *const Reflex) usize {
        return self.resolved.length + 1;
    }

    pub fn samplesSeen(self: *const Reflex) usize {
        return self.samples_seen;
    }

    pub fn value(self: *const Reflex) f64 {
        return self.current_value;
    }

    pub fn isPrimed(self: *const Reflex) bool {
        return self.primed;
    }

    pub fn state(self: *const Reflex) ReflexState {
        return self.state_snapshot;
    }

    /// Populates `out` with indicator metadata from the descriptor registry.
    pub fn getMetadata(self: *const Reflex, out: *Metadata) void {
        const mnem = self.mnemonicText();
        const desc = self.descriptionText();
        build_metadata_mod.buildMetadata(
            out,
            .reflex,
            mnem,
            desc,
            &[_]build_metadata_mod.OutputText{
                .{ .mnemonic = mnem, .description = desc },
            },
        );
    }

    /// Consumes one scalar sample with transactional validation and returns the published value.
    pub fn tryUpdate(self: *Reflex, sample: f64) Error!f64 {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        if (math.isNan(sample)) {
            return math.nan(f64);
        }

        if (self.samples_seen == 0) {
            self.previous_price = sample;
            self.samples_seen = 1;
            self.current_value = math.nan(f64);
            return math.nan(f64);
        }

        const price_pair = sample + self.previous_price;
        const filtered = self.c1 * price_pair / 2.0 + self.c2 * self.filt1 + self.c3 * self.filt2;
        if (!(math.isFinite(price_pair) and math.isFinite(filtered))) {
            return error.NumericOverflow;
        }

        const window_len = self.resolved.length;
        const real_length: f64 = @floatFromInt(window_len);
        var slope: f64 = math.nan(f64);
        var raw_average: f64 = math.nan(f64);
        var mean_square: f64 = self.mean_square;
        var published_value: f64 = math.nan(f64);
        var stored_output: f64 = self.last_output;
        var primed_now: bool = self.primed;

        if (self.filter_count == window_len) {
            const oldest_index = (self.filter_head + 1) % window_len;
            slope = (self.filter_ring[oldest_index] - filtered) / real_length;
            var total: f64 = 0.0;
            var cursor: usize = self.filter_head;
            var count: usize = 1;
            while (count <= window_len) : (count += 1) {
                const lag_filtered = self.filter_ring[cursor];
                const count_real: f64 = @floatFromInt(count);
                total = total + (filtered + count_real * slope) - lag_filtered;
                cursor = if (cursor == 0) window_len - 1 else cursor - 1;
            }
            raw_average = total / real_length;
            mean_square = 0.04 * raw_average * raw_average + 0.96 * self.mean_square;
            if (!(math.isFinite(slope) and math.isFinite(raw_average) and math.isFinite(mean_square))) {
                return error.NumericOverflow;
            }
            if (mean_square != 0.0) {
                stored_output = raw_average / @sqrt(mean_square);
            }
            published_value = stored_output;
            if (!math.isFinite(published_value)) {
                return error.NumericOverflow;
            }
            primed_now = true;
        }

        const next_head: usize = if (self.filter_count == 0) 0 else (self.filter_head + 1) % window_len;
        const next_count: usize = if (self.filter_count < window_len) self.filter_count + 1 else window_len;

        self.filter_ring[next_head] = filtered;
        self.filter_head = next_head;
        self.filter_count = next_count;
        self.primed = primed_now;
        self.previous_price = sample;
        self.samples_seen += 1;
        self.filt2 = self.filt1;
        self.filt1 = filtered;
        self.mean_square = mean_square;
        self.last_output = stored_output;
        self.current_value = published_value;
        self.state_snapshot = .{
            .filtered = filtered,
            .slope = slope,
            .raw_average = raw_average,
            .mean_square = mean_square,
            .reflex = published_value,
        };

        return published_value;
    }

    /// Consumes one scalar sample and returns the published Reflex value.
    pub fn update(self: *Reflex, sample: f64) f64 {
        return self.tryUpdate(sample) catch @panic("Reflex.update: sample must be finite or NaN without overflow");
    }

    pub fn updateScalar(self: *Reflex, sample: *const Scalar) OutputArray {
        const computed = self.update(sample.value);
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateBar(self: *Reflex, sample: *const Bar) OutputArray {
        const computed = self.update(self.line.extractBar(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateQuote(self: *Reflex, sample: *const Quote) OutputArray {
        const computed = self.update(self.line.extractQuote(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateTrade(self: *Reflex, sample: *const Trade) OutputArray {
        const computed = self.update(self.line.extractTrade(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn indicator(self: *Reflex) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(Reflex);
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
        .{ .length = 2, .expected = testdata.expectedL2() },
        .{ .length = 3, .expected = testdata.expectedL3() },
        .{ .length = 5, .expected = testdata.expectedL5() },
        .{ .length = 8, .expected = testdata.expectedL8() },
        .{ .length = 10, .expected = testdata.expectedL10() },
        .{ .length = 14, .expected = testdata.expectedL14() },
        .{ .length = 30, .expected = testdata.expectedL30() },
        .{ .length = 50, .expected = testdata.expectedL50() },
        .{ .length = 126, .expected = testdata.expectedL126() },
        .{ .length = 250, .expected = testdata.expectedL250() },
        .{ .length = 251, .expected = testdata.expectedL251() },
    };
}

fn expectCloseOrNan(actual: f64, expected: f64, tolerance: f64) !void {
    if (math.isNan(expected)) {
        try testing.expect(math.isNan(actual));
        return;
    }
    try testing.expect(math.isFinite(actual));
    const scale = @max(@abs(actual), @abs(expected));
    const allowed = @max(tolerance, tolerance * scale);
    try testing.expect(@abs(actual - expected) <= allowed);
}

fn expectExactOrNan(actual: f64, expected: f64) !void {
    if (math.isNan(expected)) {
        try testing.expect(math.isNan(actual));
    } else {
        try testing.expectEqual(expected, actual);
    }
}

fn expectStateEqual(actual: ReflexState, expected: ReflexState) !void {
    try expectExactOrNan(actual.filtered, expected.filtered);
    try expectExactOrNan(actual.slope, expected.slope);
    try expectExactOrNan(actual.raw_average, expected.raw_average);
    try expectExactOrNan(actual.mean_square, expected.mean_square);
    try expectExactOrNan(actual.reflex, expected.reflex);
}

test "Reflex: all twelve reference fixtures and L251 priming boundary" {
    const input_close = testdata.testInput();
    const reference_cases = buildReferenceCases();

    for (reference_cases) |reference_case| {
        var subject = try Reflex.init(testing.allocator, .{ .length = reference_case.length });
        defer subject.deinit();
        subject.fixSlices();

        const expected_warmup: usize = @intCast(reference_case.length + 1);
        try testing.expectEqual(expected_warmup, subject.warmupBars());

        for (input_close, 0..) |close_price, bar_index| {
            const computed = subject.update(close_price);
            const want_primed = bar_index >= expected_warmup;
            try testing.expectEqual(want_primed, subject.isPrimed());
            if (!want_primed) {
                try testing.expect(math.isNan(computed));
                try testing.expectEqual(@as(f64, 0.0), subject.state().mean_square);
            }
            try expectCloseOrNan(computed, reference_case.expected[bar_index], fixture_tolerance);
        }
    }

    var boundary = try Reflex.init(testing.allocator, .{ .length = 251 });
    defer boundary.deinit();
    boundary.fixSlices();
    for (input_close) |close_price| {
        try testing.expect(math.isNan(boundary.update(close_price)));
    }
    try testing.expect(!boundary.isPrimed());
    try testing.expect(math.isFinite(boundary.update(input_close[input_close.len - 1])));
    try testing.expect(boundary.isPrimed());
}

test "Reflex: metadata, descriptor, and mnemonic combinations" {
    var default_subject = try Reflex.initDefault(testing.allocator);
    defer default_subject.deinit();
    default_subject.fixSlices();

    try testing.expectEqual(@as(usize, 20), default_subject.length());
    try testing.expectEqual(@as(f64, 10.0), default_subject.smoothingPeriod());
    try testing.expectEqual(@as(usize, 21), default_subject.warmupBars());
    try testing.expectEqualStrings("refl(20)", default_subject.mnemonicText());
    try testing.expectEqualStrings("Reflex refl(20)", default_subject.descriptionText());
    try testing.expectEqual(@as(u8, 1), @intFromEnum(ReflexOutput.value));

    var meta: Metadata = undefined;
    default_subject.getMetadata(&meta);
    try testing.expectEqual(Identifier.reflex, meta.identifier);
    try testing.expectEqualStrings("refl(20)", meta.mnemonic);
    try testing.expectEqualStrings("Reflex refl(20)", meta.description);
    try testing.expectEqual(@as(usize, 1), meta.outputs_len);
    try testing.expectEqual(@as(i32, 1), meta.outputs_buf[0].kind);
    try testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[0].shape);
    try testing.expectEqualStrings("refl(20)", meta.outputs_buf[0].mnemonic);
    try testing.expectEqualStrings("Reflex refl(20)", meta.outputs_buf[0].description);

    const descriptor = descriptor_mod.descriptorOf(.reflex) orelse return error.TestUnexpectedResult;
    try testing.expectEqualStrings("John Ehlers", descriptor.family);
    try testing.expectEqual(adaptivity_mod.Adaptivity.static_, descriptor.adaptivity);
    try testing.expectEqual(input_requirement_mod.InputRequirement.scalar_input, descriptor.input_requirement);
    try testing.expectEqual(volume_usage_mod.VolumeUsage.no_volume, descriptor.volume_usage);
    try testing.expectEqual(@as(usize, 1), descriptor.outputs.len);
    try testing.expectEqual(role_mod.Role.oscillator, descriptor.outputs[0].role);
    try testing.expectEqual(pane_mod.Pane.own, descriptor.outputs[0].pane);

    const MnemonicCase = struct {
        params: ReflexParams,
        want_mnemonic: []const u8,
        want_description: []const u8,
    };
    const mnemonic_cases = [_]MnemonicCase{
        .{ .params = .{ .length = 14 }, .want_mnemonic = "refl(14)", .want_description = "Reflex refl(14)" },
        .{ .params = .{ .length = 14, .bar_component = .median }, .want_mnemonic = "refl(14, hl/2)", .want_description = "Reflex refl(14, hl/2)" },
        .{ .params = .{ .length = 14, .quote_component = .bid }, .want_mnemonic = "refl(14, b)", .want_description = "Reflex refl(14, b)" },
        .{ .params = .{ .length = 14, .trade_component = .volume }, .want_mnemonic = "refl(14, v)", .want_description = "Reflex refl(14, v)" },
        .{ .params = .{ .length = 14, .bar_component = .open, .quote_component = .bid }, .want_mnemonic = "refl(14, o, b)", .want_description = "Reflex refl(14, o, b)" },
        .{ .params = .{ .length = 14, .bar_component = .high, .trade_component = .volume }, .want_mnemonic = "refl(14, h, v)", .want_description = "Reflex refl(14, h, v)" },
        .{ .params = .{ .length = 14, .quote_component = .ask, .trade_component = .volume }, .want_mnemonic = "refl(14, a, v)", .want_description = "Reflex refl(14, a, v)" },
    };

    var mnemonic_buffer: [64]u8 = undefined;
    for (mnemonic_cases) |mnemonic_case| {
        const formatted = try mnemonic(&mnemonic_buffer, mnemonic_case.params);
        try testing.expectEqualStrings(mnemonic_case.want_mnemonic, formatted);

        var subject = try Reflex.init(testing.allocator, mnemonic_case.params);
        defer subject.deinit();
        subject.fixSlices();
        try testing.expectEqualStrings(mnemonic_case.want_mnemonic, subject.mnemonicText());
        try testing.expectEqualStrings(mnemonic_case.want_description, subject.descriptionText());
    }
}

test "Reflex: entity update routing parity across Bar, Scalar, Quote, and Trade" {
    const input_open = testdata.testOpen();
    const input_high = testdata.testHigh();
    const input_low = testdata.testLow();
    const input_close = testdata.testInput();

    var via_bar = try Reflex.init(testing.allocator, .{ .length = 14, .bar_component = .open });
    defer via_bar.deinit();
    via_bar.fixSlices();

    var via_scalar = try Reflex.init(testing.allocator, .{ .length = 14 });
    defer via_scalar.deinit();
    via_scalar.fixSlices();

    var via_quote = try Reflex.init(testing.allocator, .{ .length = 14, .quote_component = .mid });
    defer via_quote.deinit();
    via_quote.fixSlices();

    var via_trade = try Reflex.init(testing.allocator, .{ .length = 14, .trade_component = .price });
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
            .volume = 50.0,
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

test "Reflex: NaN skip, overflow transactionality, reset, zero-MS guard, and invalid params" {
    const input_close = testdata.testInput();
    const expected_l10 = testdata.expectedL10();

    var subject = try Reflex.init(testing.allocator, .{ .length = 10 });
    defer subject.deinit();
    subject.fixSlices();

    for (input_close, 0..) |close_price, bar_index| {
        if (bar_index == 0 or bar_index == 2 or bar_index == 11 or bar_index == 50) {
            const before = subject.state();
            const seen_before = subject.samplesSeen();
            try testing.expect(math.isNan(subject.update(math.nan(f64))));
            try expectStateEqual(subject.state(), before);
            try testing.expectEqual(seen_before, subject.samplesSeen());
        }
        try expectCloseOrNan(subject.update(close_price), expected_l10[bar_index], fixture_tolerance);
    }

    const snapshot = subject.state();
    try testing.expectError(error.InvalidSample, subject.tryUpdate(math.inf(f64)));
    try testing.expectError(error.InvalidSample, subject.tryUpdate(-math.inf(f64)));
    try expectStateEqual(subject.state(), snapshot);

    var overflow_probe = try Reflex.init(testing.allocator, .{ .length = 2 });
    defer overflow_probe.deinit();
    overflow_probe.fixSlices();
    _ = overflow_probe.update(1e308);
    const overflow_snapshot = overflow_probe.state();
    try testing.expectError(error.NumericOverflow, overflow_probe.tryUpdate(1e308));
    try testing.expectEqual(@as(usize, 1), overflow_probe.samplesSeen());
    try expectStateEqual(overflow_probe.state(), overflow_snapshot);

    subject.reset();
    var fresh = try Reflex.init(testing.allocator, .{ .length = 10 });
    defer fresh.deinit();
    fresh.fixSlices();
    try expectStateEqual(subject.state(), fresh.state());
    try testing.expect(!subject.isPrimed());
    try testing.expectEqual(@as(usize, 0), subject.samplesSeen());
    for (input_close, 0..) |close_price, bar_index| {
        try expectCloseOrNan(subject.update(close_price), expected_l10[bar_index], fixture_tolerance);
    }

    var zero_stream = try Reflex.init(testing.allocator, .{ .length = 2 });
    defer zero_stream.deinit();
    zero_stream.fixSlices();
    try testing.expect(math.isNan(zero_stream.update(0.0)));
    try testing.expect(math.isNan(zero_stream.update(0.0)));
    try testing.expect(math.isNan(zero_stream.update(0.0)));
    try testing.expectEqual(@as(f64, 0.0), zero_stream.update(0.0));
    try testing.expectEqual(@as(f64, 0.0), zero_stream.state().mean_square);
    zero_stream.last_output = -0.625;
    try testing.expectEqual(@as(f64, -0.625), zero_stream.update(0.0));

    var degenerate = try Reflex.init(testing.allocator, .{ .length = 1 });
    defer degenerate.deinit();
    degenerate.fixSlices();
    try testing.expectEqual(@as(usize, 2), degenerate.warmupBars());
    try testing.expect(math.isNan(degenerate.update(10.0)));
    try testing.expect(math.isNan(degenerate.update(12.0)));
    try testing.expectEqual(@as(f64, 0.0), degenerate.update(15.0));

    try testing.expectError(error.InvalidLength, Reflex.init(testing.allocator, .{ .length = 0 }));
    try testing.expectError(error.InvalidLength, Reflex.init(testing.allocator, .{ .length = -1 }));
    try testing.expectError(error.UnstableCoefficients, Reflex.init(testing.allocator, .{ .length = math.maxInt(i32) }));
}
