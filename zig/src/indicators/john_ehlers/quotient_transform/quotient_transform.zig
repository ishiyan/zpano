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

const highpass_period: f64 = 100.0;
const peak_decay: f64 = 0.991;
const min_lowpass_period: f64 = 2.0;
const warmup_bars: usize = 4;
pub const default_lowpass_period: f64 = 30.0;
pub const default_k: f64 = 0.85;
const mnemonic_buffer_size: usize = 64;
const description_buffer_size: usize = 128;

pub const QuotientTransformOutput = enum(u8) {
    value = 1,
};

pub const QuotientTransformParams = struct {
    lowpass_period: f64 = default_lowpass_period,
    k: f64 = default_k,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = QuotientTransformParams;

pub fn defaultParams() QuotientTransformParams {
    return .{};
}

pub const Error = error{
    InvalidLowpassPeriod,
    InvalidK,
    InvalidSample,
    InvalidNormalizedInput,
    NumericOverflow,
    MnemonicTooLong,
};

pub const QuotientTransformState = struct {
    samples_seen: usize,
    price1: f64,
    price2: f64,
    hp1: f64,
    hp2: f64,
    filt1: f64,
    filt2: f64,
    peak: f64,
    normalized: f64,
};

pub const ResolvedParams = struct {
    lowpass_period: f64,
    k: f64,
};

fn normalizeZero(number: f64) f64 {
    return if (number == 0.0) 0.0 else number;
}

pub fn quotientTransform(normalized_input: f64, k: f64) Error!f64 {
    if (!math.isFinite(k) or k <= -1.0 or k >= 1.0) {
        return error.InvalidK;
    }
    const validated_k = normalizeZero(k);
    if (math.isNan(normalized_input)) {
        return math.nan(f64);
    }
    if (!math.isFinite(normalized_input) or normalized_input < -1.0 or normalized_input > 1.0) {
        return error.InvalidNormalizedInput;
    }
    return (normalized_input + validated_k) / (validated_k * normalized_input + 1.0);
}

pub const applyQuotientTransform = quotientTransform;

pub fn mnemonic(storage: []u8, params: QuotientTransformParams) Error![]const u8 {
    var triple_storage: [64]u8 = undefined;
    const suffix = component_triple_mnemonic_mod.componentTripleMnemonic(
        &triple_storage,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    return std.fmt.bufPrint(storage, "quotr({d}, {d}{s})", .{
        normalizeZero(params.lowpass_period),
        normalizeZero(params.k),
        suffix,
    }) catch return error.MnemonicTooLong;
}

pub const formatMnemonic = mnemonic;

pub const QuotientTransform = struct {
    line: LineIndicator,
    resolved: ResolvedParams,
    hp_gain: f64,
    hp_decay: f64,
    c1: f64,
    c2: f64,
    c3: f64,

    samples_seen: usize = 0,
    price1: f64 = 0.0,
    price2: f64 = 0.0,
    hp1: f64 = 0.0,
    hp2: f64 = 0.0,
    filt1: f64 = 0.0,
    filt2: f64 = 0.0,
    peak: f64 = 0.0,
    normalized: f64 = 0.0,
    current_value: f64 = math.nan(f64),

    mnemonic_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [description_buffer_size]u8 = undefined,
    description_len: usize = 0,

    pub fn init(params: QuotientTransformParams) Error!QuotientTransform {
        if (!math.isFinite(params.lowpass_period) or params.lowpass_period < min_lowpass_period) {
            return error.InvalidLowpassPeriod;
        }
        if (!math.isFinite(params.k) or params.k <= -1.0 or params.k >= 1.0) {
            return error.InvalidK;
        }

        const lowpass_period = normalizeZero(params.lowpass_period);
        const k_value = normalizeZero(params.k);

        const hp_angle = @sqrt(2.0) * math.pi / highpass_period;
        const tangent = @tan(hp_angle / 2.0);
        const alpha1 = 2.0 * tangent / (1.0 + tangent);
        const hp_gain = 1.0 - alpha1 / 2.0;
        const hp_decay = 1.0 - alpha1;

        const angle = @sqrt(2.0) * math.pi / lowpass_period;
        const a1 = @exp(-angle);
        const c2 = 2.0 * a1 * @cos(angle);
        const c3 = -a1 * a1;
        const c1 = 1.0 - c2 - c3;
        if (!math.isFinite(hp_gain) or !math.isFinite(hp_decay) or !math.isFinite(c1) or !math.isFinite(c2) or !math.isFinite(c3)) {
            return error.NumericOverflow;
        }

        var mnemonic_storage: [mnemonic_buffer_size]u8 = undefined;
        const mnemonic_slice = try mnemonic(&mnemonic_storage, params);
        const mnemonic_len = mnemonic_slice.len;

        var description_storage: [description_buffer_size]u8 = undefined;
        const description_slice = std.fmt.bufPrint(
            &description_storage,
            "Quotient Transform {s}",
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
            .resolved = .{
                .lowpass_period = lowpass_period,
                .k = k_value,
            },
            .hp_gain = hp_gain,
            .hp_decay = hp_decay,
            .c1 = c1,
            .c2 = c2,
            .c3 = c3,
            .samples_seen = 0,
            .price1 = 0.0,
            .price2 = 0.0,
            .hp1 = 0.0,
            .hp2 = 0.0,
            .filt1 = 0.0,
            .filt2 = 0.0,
            .peak = 0.0,
            .normalized = 0.0,
            .current_value = math.nan(f64),
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = mnemonic_len,
            .description_storage = description_storage,
            .description_len = description_len,
        };
    }

    pub fn initDefault() Error!QuotientTransform {
        return init(defaultParams());
    }

    pub fn deinit(self: *QuotientTransform) void {
        _ = self;
    }

    pub fn fixSlices(self: *QuotientTransform) void {
        self.line.mnemonic = self.mnemonic_storage[0..self.mnemonic_len];
        self.line.description = self.description_storage[0..self.description_len];
    }

    pub fn reset(self: *QuotientTransform) void {
        self.samples_seen = 0;
        self.price1 = 0.0;
        self.price2 = 0.0;
        self.hp1 = 0.0;
        self.hp2 = 0.0;
        self.filt1 = 0.0;
        self.filt2 = 0.0;
        self.peak = 0.0;
        self.normalized = 0.0;
        self.current_value = math.nan(f64);
    }

    pub fn mnemonicText(self: *const QuotientTransform) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    pub fn descriptionText(self: *const QuotientTransform) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn parameters(self: *const QuotientTransform) ResolvedParams {
        return self.resolved;
    }

    pub fn lowpassPeriod(self: *const QuotientTransform) f64 {
        return self.resolved.lowpass_period;
    }

    pub fn k(self: *const QuotientTransform) f64 {
        return self.resolved.k;
    }

    pub fn warmupBars(self: *const QuotientTransform) usize {
        _ = self;
        return warmup_bars;
    }

    pub fn samplesSeen(self: *const QuotientTransform) usize {
        return self.samples_seen;
    }

    pub fn value(self: *const QuotientTransform) f64 {
        return self.current_value;
    }

    pub fn isPrimed(self: *const QuotientTransform) bool {
        return self.samples_seen > warmup_bars;
    }

    pub fn state(self: *const QuotientTransform) QuotientTransformState {
        return .{
            .samples_seen = self.samples_seen,
            .price1 = self.price1,
            .price2 = self.price2,
            .hp1 = self.hp1,
            .hp2 = self.hp2,
            .filt1 = self.filt1,
            .filt2 = self.filt2,
            .peak = self.peak,
            .normalized = self.normalized,
        };
    }

    pub fn getMetadata(self: *const QuotientTransform, out: *Metadata) void {
        const mnem = self.mnemonicText();
        const desc = self.descriptionText();
        build_metadata_mod.buildMetadata(
            out,
            .quotient_transform,
            mnem,
            desc,
            &[_]build_metadata_mod.OutputText{
                .{ .mnemonic = mnem, .description = desc },
            },
        );
    }

    pub fn tryUpdate(self: *QuotientTransform, sample: f64) Error!f64 {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        if (math.isNan(sample)) {
            return math.nan(f64);
        }

        var hp: f64 = 0.0;
        var filt: f64 = 0.0;
        var peak: f64 = 0.0;
        var normalized: f64 = self.normalized;

        if (self.samples_seen >= 2) {
            const second_difference = sample - 2.0 * self.price1 + self.price2;
            if (!math.isFinite(second_difference)) {
                return error.NumericOverflow;
            }
            hp = self.hp_gain * self.hp_gain * second_difference +
                2.0 * self.hp_decay * self.hp1 -
                self.hp_decay * self.hp_decay * self.hp2;
            if (!math.isFinite(hp)) {
                return error.NumericOverflow;
            }

            const hp_sum = hp + self.hp1;
            if (!math.isFinite(hp_sum)) {
                return error.NumericOverflow;
            }
            filt = self.c1 * hp_sum / 2.0 + self.c2 * self.filt1 + self.c3 * self.filt2;
            if (!math.isFinite(filt)) {
                return error.NumericOverflow;
            }

            peak = @max(peak_decay * self.peak, @abs(filt));
            if (peak != 0.0) {
                normalized = filt / peak;
            }
        }

        const quotient = (normalized + self.resolved.k) / (self.resolved.k * normalized + 1.0);
        if (!math.isFinite(quotient)) {
            return error.NumericOverflow;
        }

        self.price2 = self.price1;
        self.price1 = sample;
        self.hp2 = self.hp1;
        self.hp1 = hp;
        self.filt2 = self.filt1;
        self.filt1 = filt;
        self.peak = peak;
        self.normalized = normalized;
        self.samples_seen += 1;

        if (self.samples_seen > warmup_bars) {
            self.current_value = quotient;
            return quotient;
        }
        self.current_value = math.nan(f64);
        return math.nan(f64);
    }

    pub fn update(self: *QuotientTransform, sample: f64) f64 {
        return self.tryUpdate(sample) catch @panic("QuotientTransform.update: sample must be finite or NaN");
    }

    pub fn updateScalar(self: *QuotientTransform, sample: *const Scalar) OutputArray {
        const computed = self.update(sample.value);
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateBar(self: *QuotientTransform, sample: *const Bar) OutputArray {
        const computed = self.update(self.line.extractBar(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateQuote(self: *QuotientTransform, sample: *const Quote) OutputArray {
        const computed = self.update(self.line.extractQuote(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateTrade(self: *QuotientTransform, sample: *const Trade) OutputArray {
        const computed = self.update(self.line.extractTrade(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn indicator(self: *QuotientTransform) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(QuotientTransform);
};

const testing = std.testing;
const testdata = @import("testdata.zig");

const fixture_tolerance: f64 = 5e-14;
const exact_tolerance: f64 = 1e-14;

const ReferenceCase = struct {
    lowpass_period: f64,
    k: f64,
    expected: [252]f64,
};

fn chronologicalOracle(prices: []const f64, lowpass_period: f64, k_value: f64, outputs: *[252]f64) void {
    const hp_angle = @sqrt(2.0) * math.pi / 100.0;
    const alpha1 = (@cos(hp_angle) + @sin(hp_angle) - 1.0) / @cos(hp_angle);
    const hp_gain = 1.0 - alpha1 / 2.0;
    const hp_decay = 1.0 - alpha1;

    const ss_angle = @sqrt(2.0) * math.pi / lowpass_period;
    const a1 = @exp(-ss_angle);
    const c2 = 2.0 * a1 * @cos(ss_angle);
    const c3 = -a1 * a1;
    const c1 = 1.0 - c2 - c3;

    var hp_series = @as([252]f64, @splat(0.0));
    var filt_series = @as([252]f64, @splat(0.0));
    var peak_series = @as([252]f64, @splat(0.0));
    var norm_series = @as([252]f64, @splat(0.0));

    var bar_index: usize = 0;
    while (bar_index < prices.len) : (bar_index += 1) {
        if (bar_index >= 2) {
            const second_difference = prices[bar_index] - 2.0 * prices[bar_index - 1] + prices[bar_index - 2];
            hp_series[bar_index] = hp_gain * hp_gain * second_difference +
                2.0 * hp_decay * hp_series[bar_index - 1] -
                hp_decay * hp_decay * hp_series[bar_index - 2];
            filt_series[bar_index] = c1 * (hp_series[bar_index] + hp_series[bar_index - 1]) / 2.0 +
                c2 * filt_series[bar_index - 1] +
                c3 * filt_series[bar_index - 2];
            peak_series[bar_index] = @max(0.991 * peak_series[bar_index - 1], @abs(filt_series[bar_index]));
            norm_series[bar_index] = if (peak_series[bar_index] != 0.0)
                filt_series[bar_index] / peak_series[bar_index]
            else
                norm_series[bar_index - 1];
        }
        if (bar_index < 4) {
            outputs[bar_index] = math.nan(f64);
        } else {
            const x_value = norm_series[bar_index];
            outputs[bar_index] = (x_value + k_value) / (k_value * x_value + 1.0);
        }
    }
}

fn expectCloseOrNan(actual: f64, expected: f64, tolerance: f64) !void {
    if (math.isNan(expected)) {
        try testing.expect(math.isNan(actual));
        return;
    }
    try testing.expect(math.isFinite(actual));
    const scale = @max(1.0, @abs(expected));
    try testing.expect(@abs(actual - expected) <= tolerance * scale);
}

fn expectStatesEqual(left: QuotientTransformState, right: QuotientTransformState) !void {
    try testing.expectEqual(left.samples_seen, right.samples_seen);
    try testing.expectEqual(left.price1, right.price1);
    try testing.expectEqual(left.price2, right.price2);
    try testing.expectEqual(left.hp1, right.hp1);
    try testing.expectEqual(left.hp2, right.hp2);
    try testing.expectEqual(left.filt1, right.filt1);
    try testing.expectEqual(left.filt2, right.filt2);
    try testing.expectEqual(left.peak, right.peak);
    try testing.expectEqual(left.normalized, right.normalized);
}

test "QuotientTransform: all 24 reference fixtures and chronological oracle" {
    const input_close = testdata.testInput();
    const reference_cases = [_]ReferenceCase{
        .{ .lowpass_period = 30.0, .k = -0.999, .expected = testdata.expectedLP30_Km0_999() },
        .{ .lowpass_period = 30.0, .k = -0.85, .expected = testdata.expectedLP30_Km0_85() },
        .{ .lowpass_period = 30.0, .k = -0.4, .expected = testdata.expectedLP30_Km0_4() },
        .{ .lowpass_period = 30.0, .k = 0.0, .expected = testdata.expectedLP30_K0() },
        .{ .lowpass_period = 30.0, .k = 0.4, .expected = testdata.expectedLP30_K0_4() },
        .{ .lowpass_period = 30.0, .k = 0.8, .expected = testdata.expectedLP30_K0_8() },
        .{ .lowpass_period = 30.0, .k = 0.85, .expected = testdata.expectedLP30_K0_85() },
        .{ .lowpass_period = 30.0, .k = 0.9, .expected = testdata.expectedLP30_K0_9() },
        .{ .lowpass_period = 30.0, .k = 0.999, .expected = testdata.expectedLP30_K0_999() },
        .{ .lowpass_period = 2.0, .k = 0.85, .expected = testdata.expectedLP2_K0_85() },
        .{ .lowpass_period = 2.0, .k = 0.4, .expected = testdata.expectedLP2_K0_4() },
        .{ .lowpass_period = 5.0, .k = 0.85, .expected = testdata.expectedLP5_K0_85() },
        .{ .lowpass_period = 5.0, .k = 0.4, .expected = testdata.expectedLP5_K0_4() },
        .{ .lowpass_period = 10.0, .k = 0.85, .expected = testdata.expectedLP10_K0_85() },
        .{ .lowpass_period = 10.0, .k = 0.4, .expected = testdata.expectedLP10_K0_4() },
        .{ .lowpass_period = 20.0, .k = 0.85, .expected = testdata.expectedLP20_K0_85() },
        .{ .lowpass_period = 20.0, .k = 0.4, .expected = testdata.expectedLP20_K0_4() },
        .{ .lowpass_period = 30.5, .k = 0.85, .expected = testdata.expectedLP30_5_K0_85() },
        .{ .lowpass_period = 30.5, .k = 0.4, .expected = testdata.expectedLP30_5_K0_4() },
        .{ .lowpass_period = 60.0, .k = 0.85, .expected = testdata.expectedLP60_K0_85() },
        .{ .lowpass_period = 60.0, .k = 0.4, .expected = testdata.expectedLP60_K0_4() },
        .{ .lowpass_period = 100.0, .k = 0.85, .expected = testdata.expectedLP100_K0_85() },
        .{ .lowpass_period = 100.0, .k = 0.4, .expected = testdata.expectedLP100_K0_4() },
        .{ .lowpass_period = 252.0, .k = 0.85, .expected = testdata.expectedLP252_K0_85() },
    };

    for (reference_cases) |rc| {
        var ind = try QuotientTransform.init(.{
            .lowpass_period = rc.lowpass_period,
            .k = rc.k,
        });
        defer ind.deinit();
        ind.fixSlices();

        try testing.expectEqual(@as(usize, 4), ind.warmupBars());
        try testing.expect(!ind.isPrimed());
        try testing.expect(math.isNan(ind.value()));

        var oracle: [252]f64 = undefined;
        chronologicalOracle(&input_close, rc.lowpass_period, rc.k, &oracle);

        for (input_close, 0..) |close_price, bar_index| {
            const actual = ind.update(close_price);
            try testing.expectEqual(bar_index >= 4, ind.isPrimed());
            if (bar_index >= 4) {
                try testing.expect(actual >= -1.0 and actual <= 1.0);
            }
            try expectCloseOrNan(actual, rc.expected[bar_index], fixture_tolerance);
            try expectCloseOrNan(actual, oracle[bar_index], 1e-11);
        }
    }
}

test "QuotientTransform: mnemonics, metadata, and descriptor" {
    const MnemonicCase = struct {
        params: QuotientTransformParams,
        want: []const u8,
    };
    const mnemonic_cases = [_]MnemonicCase{
        .{ .params = .{}, .want = "quotr(30, 0.85)" },
        .{ .params = .{ .lowpass_period = 30.0, .k = -0.0 }, .want = "quotr(30, 0)" },
        .{ .params = .{ .lowpass_period = 30.5, .k = -0.4 }, .want = "quotr(30.5, -0.4)" },
        .{ .params = .{ .bar_component = .median }, .want = "quotr(30, 0.85, hl/2)" },
        .{ .params = .{ .quote_component = .bid }, .want = "quotr(30, 0.85, b)" },
        .{ .params = .{ .trade_component = .volume }, .want = "quotr(30, 0.85, v)" },
        .{ .params = .{ .bar_component = .open, .quote_component = .ask }, .want = "quotr(30, 0.85, o, a)" },
        .{ .params = .{ .bar_component = .typical, .trade_component = .volume }, .want = "quotr(30, 0.85, hlc/3, v)" },
        .{ .params = .{ .quote_component = .ask, .trade_component = .volume }, .want = "quotr(30, 0.85, a, v)" },
        .{
            .params = .{
                .lowpass_period = 10.0,
                .k = -0.85,
                .bar_component = .average,
                .quote_component = .ask,
                .trade_component = .volume,
            },
            .want = "quotr(10, -0.85, ohlc/4, a, v)",
        },
    };

    var storage: [64]u8 = undefined;
    for (mnemonic_cases) |mc| {
        const mnem = try mnemonic(&storage, mc.params);
        try testing.expectEqualStrings(mc.want, mnem);

        var ind = try QuotientTransform.init(mc.params);
        defer ind.deinit();
        ind.fixSlices();
        var meta: Metadata = undefined;
        ind.getMetadata(&meta);
        try testing.expectEqualStrings(mc.want, meta.mnemonic);
    }

    var default_ind = try QuotientTransform.initDefault();
    defer default_ind.deinit();
    default_ind.fixSlices();
    var meta: Metadata = undefined;
    default_ind.getMetadata(&meta);
    try testing.expectEqual(Identifier.quotient_transform, meta.identifier);
    try testing.expectEqualStrings("quotr(30, 0.85)", meta.mnemonic);
    try testing.expectEqualStrings("Quotient Transform quotr(30, 0.85)", meta.description);
    try testing.expectEqual(@as(usize, 1), meta.outputs_len);
    try testing.expectEqual(@intFromEnum(QuotientTransformOutput.value), meta.outputs_buf[0].kind);
    try testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[0].shape);
    try testing.expectEqualStrings("quotr(30, 0.85)", meta.outputs_buf[0].mnemonic);
    try testing.expectEqualStrings("Quotient Transform quotr(30, 0.85)", meta.outputs_buf[0].description);

    const descriptor = descriptor_mod.descriptorOf(.quotient_transform) orelse return error.TestUnexpectedResult;
    try testing.expectEqualStrings("John Ehlers", descriptor.family);
    try testing.expectEqual(adaptivity_mod.Adaptivity.static_, descriptor.adaptivity);
    try testing.expectEqual(input_requirement_mod.InputRequirement.scalar_input, descriptor.input_requirement);
    try testing.expectEqual(volume_usage_mod.VolumeUsage.no_volume, descriptor.volume_usage);
    try testing.expectEqual(@as(usize, 1), descriptor.outputs.len);
    try testing.expectEqual(role_mod.Role.bounded_oscillator, descriptor.outputs[0].role);
    try testing.expectEqual(pane_mod.Pane.own, descriptor.outputs[0].pane);
}

test "QuotientTransform: entity routing parity" {
    const input_close = testdata.testInput();
    const input_high = testdata.testHigh();
    const input_low = testdata.testLow();
    const input_open = testdata.testOpen();
    const expected_default = testdata.expectedLP30_K0_85();

    var via_bar_close = try QuotientTransform.initDefault();
    defer via_bar_close.deinit();
    via_bar_close.fixSlices();
    const bar_iface = via_bar_close.indicator();

    var via_bar_median = try QuotientTransform.init(.{ .bar_component = .median });
    defer via_bar_median.deinit();
    via_bar_median.fixSlices();

    var via_bar_median_ref = try QuotientTransform.initDefault();
    defer via_bar_median_ref.deinit();
    via_bar_median_ref.fixSlices();

    var via_scalar = try QuotientTransform.initDefault();
    defer via_scalar.deinit();
    via_scalar.fixSlices();

    var via_quote = try QuotientTransform.initDefault();
    defer via_quote.deinit();
    via_quote.fixSlices();

    var via_trade = try QuotientTransform.initDefault();
    defer via_trade.deinit();
    via_trade.fixSlices();

    for (0..60) |bar_index| {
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
            .bid_price = close_price - 0.5,
            .ask_price = close_price + 0.5,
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

        try expectCloseOrNan(scalar_out.value, expected_default[bar_index], fixture_tolerance);
        try expectCloseOrNan(bar_out.value, scalar_out.value, exact_tolerance);
        try expectCloseOrNan(quote_out.value, scalar_out.value, exact_tolerance);
        try expectCloseOrNan(trade_out.value, scalar_out.value, exact_tolerance);

        const bar_med_out = via_bar_median.updateBar(&bar_entity).values[0].scalar;
        const expected_med = via_bar_median_ref.update(0.5 * (high_price + low_price));
        try expectCloseOrNan(bar_med_out.value, expected_med, exact_tolerance);
    }
}

test "QuotientTransform: helper invariants, validation, NaN/Inf atomicity, reset, and scale invariance" {
    const input_close = testdata.testInput();
    const expected_default = testdata.expectedLP30_K0_85();

    try testing.expectError(error.InvalidLowpassPeriod, QuotientTransform.init(.{ .lowpass_period = 0.0 }));
    try testing.expectError(error.InvalidLowpassPeriod, QuotientTransform.init(.{ .lowpass_period = 1.999999 }));
    try testing.expectError(error.InvalidLowpassPeriod, QuotientTransform.init(.{ .lowpass_period = -30.0 }));
    try testing.expectError(error.InvalidLowpassPeriod, QuotientTransform.init(.{ .lowpass_period = math.nan(f64) }));
    try testing.expectError(error.InvalidLowpassPeriod, QuotientTransform.init(.{ .lowpass_period = math.inf(f64) }));

    try testing.expectError(error.InvalidK, QuotientTransform.init(.{ .k = -1.0 }));
    try testing.expectError(error.InvalidK, QuotientTransform.init(.{ .k = 1.0 }));
    try testing.expectError(error.InvalidK, QuotientTransform.init(.{ .k = 1.5 }));
    try testing.expectError(error.InvalidK, QuotientTransform.init(.{ .k = math.nan(f64) }));
    try testing.expectError(error.InvalidK, QuotientTransform.init(.{ .k = -math.inf(f64) }));

    var zero_k_ind = try QuotientTransform.init(.{ .k = 0.0 });
    defer zero_k_ind.deinit();
    try testing.expectEqual(@as(f64, 0.0), zero_k_ind.k());

    for ([_]f64{ -0.999, -0.85, -0.4, 0.0, 0.4, 0.85, 0.999 }) |k_value| {
        try expectCloseOrNan(try quotientTransform(-1.0, k_value), -1.0, exact_tolerance);
        try expectCloseOrNan(try quotientTransform(0.0, k_value), k_value, exact_tolerance);
        try expectCloseOrNan(try quotientTransform(1.0, k_value), 1.0, exact_tolerance);
    }
    try testing.expect(math.isNan(try quotientTransform(math.nan(f64), 0.85)));
    try expectCloseOrNan(try quotientTransform(-0.37, -0.85), -(try quotientTransform(0.37, 0.85)), exact_tolerance);
    try testing.expectError(error.InvalidNormalizedInput, quotientTransform(-1.001, 0.85));
    try testing.expectError(error.InvalidNormalizedInput, quotientTransform(1.001, 0.85));
    try testing.expectError(error.InvalidK, quotientTransform(0.5, 1.0));
    try testing.expectError(error.InvalidK, quotientTransform(0.5, -1.0));

    var clean_ind = try QuotientTransform.initDefault();
    defer clean_ind.deinit();
    clean_ind.fixSlices();

    var noisy_ind = try QuotientTransform.initDefault();
    defer noisy_ind.deinit();
    noisy_ind.fixSlices();

    var scaled_ind = try QuotientTransform.initDefault();
    defer scaled_ind.deinit();
    scaled_ind.fixSlices();

    for (input_close[0..80], 0..) |close_price, bar_index| {
        if (bar_index == 2 or bar_index == 4 or bar_index == 17 or bar_index == 45) {
            const before_state = noisy_ind.state();
            const nan_out = noisy_ind.update(math.nan(f64));
            try testing.expect(math.isNan(nan_out));
            try expectStatesEqual(before_state, noisy_ind.state());
        }
        const snapshot = clean_ind.state();
        try testing.expectError(error.InvalidSample, clean_ind.tryUpdate(math.inf(f64)));
        try testing.expectError(error.InvalidSample, clean_ind.tryUpdate(-math.inf(f64)));
        try expectStatesEqual(snapshot, clean_ind.state());

        const clean_value = clean_ind.update(close_price);
        const noisy_value = noisy_ind.update(close_price);
        const scaled_value = scaled_ind.update(close_price * 89.5);
        try expectCloseOrNan(noisy_value, clean_value, exact_tolerance);
        try expectCloseOrNan(scaled_value, clean_value, 1e-12);
    }

    clean_ind.reset();
    try testing.expect(!clean_ind.isPrimed());
    try testing.expectEqual(@as(usize, 0), clean_ind.samplesSeen());
    try testing.expect(math.isNan(clean_ind.value()));
    for (input_close[0..30], 0..) |close_price, bar_index| {
        try expectCloseOrNan(clean_ind.update(close_price), expected_default[bar_index], fixture_tolerance);
    }
}
