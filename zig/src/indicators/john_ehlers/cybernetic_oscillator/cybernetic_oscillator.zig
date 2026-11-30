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

const min_period: f64 = 1.0;
const startup_bars: usize = 3;
const rms_length: usize = 100;
const warmup_bars: usize = 99;
const mnemonic_buffer_size: usize = 64;
const description_buffer_size: usize = 128;

pub const CyberneticOscillatorOutput = enum(u8) {
    value = 1,
};

pub const CyberneticOscillatorParams = struct {
    highpass_length: f64 = 30.0,
    lowpass_length: f64 = 20.0,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = CyberneticOscillatorParams;

pub fn defaultParams() CyberneticOscillatorParams {
    return .{};
}

pub const Error = error{
    InvalidHighpassLength,
    InvalidLowpassLength,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
};

pub const CyberneticOscillatorState = struct {
    accepted_samples: usize,
    price_1: f64,
    price_2: f64,
    hp_1: f64,
    hp_2: f64,
    lp_1: f64,
    lp_2: f64,
    rms_count: usize,
    rms_next: usize,
    squares: [rms_length]f64,
    rms_state: f64,
    output_state: f64,
    highpass: f64,
    smoothed: f64,
    rms: f64,
};

pub const ResolvedParams = struct {
    highpass_length: f64,
    lowpass_length: f64,
};

const Coefficients = struct {
    coeff1: f64,
    coeff2: f64,
    coeff3: f64,
};

fn normalizeZero(number: f64) f64 {
    return if (number == 0.0) 0.0 else number;
}

fn filterCoefficients(period: f64, is_highpass: bool) ?Coefficients {
    const angle = @sqrt(@as(f64, 2.0)) * math.pi / period;
    const attenuation = @exp(-angle);
    const coeff2 = 2.0 * attenuation * @cos(angle);
    const coeff3 = -attenuation * attenuation;
    const coeff1 = if (is_highpass)
        (1.0 + coeff2 - coeff3) / 4.0
    else
        1.0 - coeff2 - coeff3;
    if (!math.isFinite(coeff1) or !math.isFinite(coeff2) or !math.isFinite(coeff3)) {
        return null;
    }
    return .{ .coeff1 = coeff1, .coeff2 = coeff2, .coeff3 = coeff3 };
}

pub fn mnemonic(storage: []u8, params: CyberneticOscillatorParams) Error![]const u8 {
    var triple_storage: [64]u8 = undefined;
    const suffix = component_triple_mnemonic_mod.componentTripleMnemonic(
        &triple_storage,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    return std.fmt.bufPrint(storage, "cyosc({d}, {d}{s})", .{
        normalizeZero(params.highpass_length),
        normalizeZero(params.lowpass_length),
        suffix,
    }) catch return error.MnemonicTooLong;
}

pub const formatMnemonic = mnemonic;

pub const CyberneticOscillator = struct {
    line: LineIndicator,
    resolved: ResolvedParams,
    hp_coeff1: f64,
    hp_coeff2: f64,
    hp_coeff3: f64,
    lp_coeff1: f64,
    lp_coeff2: f64,
    lp_coeff3: f64,

    samples_seen: usize = 0,
    price_1: f64 = 0.0,
    price_2: f64 = 0.0,
    hp_1: f64 = 0.0,
    hp_2: f64 = 0.0,
    lp_1: f64 = 0.0,
    lp_2: f64 = 0.0,
    squares: [rms_length]f64 = @splat(0.0),
    rms_count: usize = 0,
    rms_next: usize = 0,
    rms_state: f64 = 0.0,
    output_state: f64 = 0.0,
    highpass_value: f64 = 0.0,
    smoothed_value: f64 = 0.0,
    rms_value: f64 = math.nan(f64),
    current_value: f64 = math.nan(f64),

    mnemonic_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [description_buffer_size]u8 = undefined,
    description_len: usize = 0,

    pub fn init(params: CyberneticOscillatorParams) Error!CyberneticOscillator {
        if (!math.isFinite(params.highpass_length) or params.highpass_length < min_period) {
            return error.InvalidHighpassLength;
        }
        if (!math.isFinite(params.lowpass_length) or params.lowpass_length < min_period) {
            return error.InvalidLowpassLength;
        }

        const hp_coeffs = filterCoefficients(params.highpass_length, true) orelse return error.InvalidHighpassLength;
        const lp_coeffs = filterCoefficients(params.lowpass_length, false) orelse return error.InvalidLowpassLength;

        var mnemonic_storage: [mnemonic_buffer_size]u8 = undefined;
        const mnemonic_slice = try mnemonic(&mnemonic_storage, params);
        const mnemonic_len = mnemonic_slice.len;

        var description_storage: [description_buffer_size]u8 = undefined;
        const description_slice = std.fmt.bufPrint(
            &description_storage,
            "Cybernetic Oscillator {s}",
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
                .highpass_length = params.highpass_length,
                .lowpass_length = params.lowpass_length,
            },
            .hp_coeff1 = hp_coeffs.coeff1,
            .hp_coeff2 = hp_coeffs.coeff2,
            .hp_coeff3 = hp_coeffs.coeff3,
            .lp_coeff1 = lp_coeffs.coeff1,
            .lp_coeff2 = lp_coeffs.coeff2,
            .lp_coeff3 = lp_coeffs.coeff3,
            .samples_seen = 0,
            .price_1 = 0.0,
            .price_2 = 0.0,
            .hp_1 = 0.0,
            .hp_2 = 0.0,
            .lp_1 = 0.0,
            .lp_2 = 0.0,
            .squares = @splat(0.0),
            .rms_count = 0,
            .rms_next = 0,
            .rms_state = 0.0,
            .output_state = 0.0,
            .highpass_value = 0.0,
            .smoothed_value = 0.0,
            .rms_value = math.nan(f64),
            .current_value = math.nan(f64),
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = mnemonic_len,
            .description_storage = description_storage,
            .description_len = description_len,
        };
    }

    pub fn initDefault() Error!CyberneticOscillator {
        return init(defaultParams());
    }

    pub fn deinit(self: *CyberneticOscillator) void {
        _ = self;
    }

    pub fn fixSlices(self: *CyberneticOscillator) void {
        self.line.mnemonic = self.mnemonic_storage[0..self.mnemonic_len];
        self.line.description = self.description_storage[0..self.description_len];
    }

    pub fn reset(self: *CyberneticOscillator) void {
        self.samples_seen = 0;
        self.price_1 = 0.0;
        self.price_2 = 0.0;
        self.hp_1 = 0.0;
        self.hp_2 = 0.0;
        self.lp_1 = 0.0;
        self.lp_2 = 0.0;
        self.squares = @splat(0.0);
        self.rms_count = 0;
        self.rms_next = 0;
        self.rms_state = 0.0;
        self.output_state = 0.0;
        self.highpass_value = 0.0;
        self.smoothed_value = 0.0;
        self.rms_value = math.nan(f64);
        self.current_value = math.nan(f64);
    }

    pub fn mnemonicText(self: *const CyberneticOscillator) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    pub fn descriptionText(self: *const CyberneticOscillator) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn parameters(self: *const CyberneticOscillator) ResolvedParams {
        return self.resolved;
    }

    pub fn highpassLength(self: *const CyberneticOscillator) f64 {
        return self.resolved.highpass_length;
    }

    pub fn lowpassLength(self: *const CyberneticOscillator) f64 {
        return self.resolved.lowpass_length;
    }

    pub fn warmupBars(self: *const CyberneticOscillator) usize {
        _ = self;
        return warmup_bars;
    }

    pub fn samplesSeen(self: *const CyberneticOscillator) usize {
        return self.samples_seen;
    }

    pub fn value(self: *const CyberneticOscillator) f64 {
        return self.current_value;
    }

    pub fn highpass(self: *const CyberneticOscillator) f64 {
        return self.highpass_value;
    }

    pub fn smoothed(self: *const CyberneticOscillator) f64 {
        return self.smoothed_value;
    }

    pub fn rms(self: *const CyberneticOscillator) f64 {
        return self.rms_value;
    }

    pub fn isPrimed(self: *const CyberneticOscillator) bool {
        return self.samples_seen > warmup_bars;
    }

    pub fn state(self: *const CyberneticOscillator) CyberneticOscillatorState {
        return .{
            .accepted_samples = self.samples_seen,
            .price_1 = self.price_1,
            .price_2 = self.price_2,
            .hp_1 = self.hp_1,
            .hp_2 = self.hp_2,
            .lp_1 = self.lp_1,
            .lp_2 = self.lp_2,
            .rms_count = self.rms_count,
            .rms_next = self.rms_next,
            .squares = self.squares,
            .rms_state = self.rms_state,
            .output_state = self.output_state,
            .highpass = self.highpass_value,
            .smoothed = self.smoothed_value,
            .rms = self.rms_value,
        };
    }

    pub fn getMetadata(self: *const CyberneticOscillator, out: *Metadata) void {
        const mnem = self.mnemonicText();
        const desc = self.descriptionText();
        build_metadata_mod.buildMetadata(
            out,
            .cybernetic_oscillator,
            mnem,
            desc,
            &[_]build_metadata_mod.OutputText{
                .{ .mnemonic = mnem, .description = desc },
            },
        );
    }

    pub fn tryUpdate(self: *CyberneticOscillator, sample: f64) Error!f64 {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        if (math.isNan(sample)) {
            return math.nan(f64);
        }

        var highpass_output: f64 = 0.0;
        if (self.samples_seen >= startup_bars) {
            const second_difference = sample - 2.0 * self.price_1 + self.price_2;
            if (!math.isFinite(second_difference)) {
                return error.NumericOverflow;
            }
            highpass_output = self.hp_coeff1 * second_difference + self.hp_coeff2 * self.hp_1 + self.hp_coeff3 * self.hp_2;
            if (!math.isFinite(highpass_output)) {
                return error.NumericOverflow;
            }
        }

        var lowpass_output: f64 = 0.0;
        if (self.samples_seen < startup_bars) {
            lowpass_output = highpass_output;
        } else {
            const highpass_sum = highpass_output + self.hp_1;
            if (!math.isFinite(highpass_sum)) {
                return error.NumericOverflow;
            }
            lowpass_output = self.lp_coeff1 * highpass_sum / 2.0 + self.lp_coeff2 * self.lp_1 + self.lp_coeff3 * self.lp_2;
            if (!math.isFinite(lowpass_output)) {
                return error.NumericOverflow;
            }
        }

        const square = lowpass_output * lowpass_output;
        if (!math.isFinite(square)) {
            return error.NumericOverflow;
        }

        const write_index = self.rms_next;
        const updated_rms_count = if (self.rms_count >= rms_length) rms_length else self.rms_count + 1;
        const updated_rms_next = (write_index + 1) % rms_length;

        var next_rms_state = self.rms_state;
        var next_output_state = self.output_state;
        var rms_output: f64 = math.nan(f64);
        var published: f64 = math.nan(f64);

        if (updated_rms_count == rms_length) {
            var sum_squares: f64 = 0.0 + square;
            for (1..rms_length) |lag| {
                const ring_index = (write_index + rms_length - lag) % rms_length;
                sum_squares = sum_squares + self.squares[ring_index];
            }
            if (!math.isFinite(sum_squares)) {
                return error.NumericOverflow;
            }

            if (sum_squares != 0.0) {
                next_rms_state = @sqrt(sum_squares / @as(f64, @floatFromInt(rms_length)));
            }
            rms_output = next_rms_state;

            if (next_rms_state != 0.0) {
                next_output_state = lowpass_output / next_rms_state;
                if (!math.isFinite(next_output_state)) {
                    return error.NumericOverflow;
                }
            }
            published = next_output_state;
        }

        self.squares[write_index] = square;
        self.rms_count = updated_rms_count;
        self.rms_next = updated_rms_next;
        self.rms_state = next_rms_state;
        self.output_state = next_output_state;
        self.price_2 = self.price_1;
        self.price_1 = sample;
        self.hp_2 = self.hp_1;
        self.hp_1 = highpass_output;
        self.lp_2 = self.lp_1;
        self.lp_1 = lowpass_output;
        self.samples_seen += 1;
        self.highpass_value = highpass_output;
        self.smoothed_value = lowpass_output;
        self.rms_value = rms_output;
        self.current_value = published;
        return published;
    }

    pub fn update(self: *CyberneticOscillator, sample: f64) f64 {
        return self.tryUpdate(sample) catch @panic("CyberneticOscillator.update: sample must be finite or NaN without overflow");
    }

    pub fn updateScalar(self: *CyberneticOscillator, sample: *const Scalar) OutputArray {
        const computed = self.update(sample.value);
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateBar(self: *CyberneticOscillator, sample: *const Bar) OutputArray {
        const computed = self.update(self.line.extractBar(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateQuote(self: *CyberneticOscillator, sample: *const Quote) OutputArray {
        const computed = self.update(self.line.extractQuote(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateTrade(self: *CyberneticOscillator, sample: *const Trade) OutputArray {
        const computed = self.update(self.line.extractTrade(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn indicator(self: *CyberneticOscillator) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(CyberneticOscillator);
};

const testing = std.testing;
const testdata = @import("testdata.zig");

const fixture_tolerance: f64 = 5e-13;
const exact_tolerance: f64 = 1e-13;

const ReferenceCase = struct {
    highpass_length: f64,
    lowpass_length: f64,
    expected: [252]f64,
};

fn buildReferenceCases() [16]ReferenceCase {
    return .{
        .{ .highpass_length = 30.0, .lowpass_length = 20.0, .expected = testdata.expectedHP30_LP20() },
        .{ .highpass_length = 250.0, .lowpass_length = 20.0, .expected = testdata.expectedHP250_LP20() },
        .{ .highpass_length = 55.0, .lowpass_length = 20.0, .expected = testdata.expectedHP55_LP20() },
        .{ .highpass_length = 156.0, .lowpass_length = 20.0, .expected = testdata.expectedHP156_LP20() },
        .{ .highpass_length = 1.0, .lowpass_length = 1.0, .expected = testdata.expectedHP1_LP1() },
        .{ .highpass_length = 3.0, .lowpass_length = 2.0, .expected = testdata.expectedHP3_LP2() },
        .{ .highpass_length = 12.0, .lowpass_length = 8.0, .expected = testdata.expectedHP12_LP8() },
        .{ .highpass_length = 15.0, .lowpass_length = 10.0, .expected = testdata.expectedHP15_LP10() },
        .{ .highpass_length = 20.0, .lowpass_length = 14.0, .expected = testdata.expectedHP20_LP14() },
        .{ .highpass_length = 28.0, .lowpass_length = 20.0, .expected = testdata.expectedHP28_LP20() },
        .{ .highpass_length = 30.5, .lowpass_length = 20.0, .expected = testdata.expectedHP30_5_LP20() },
        .{ .highpass_length = 30.0, .lowpass_length = 20.5, .expected = testdata.expectedHP30_LP20_5() },
        .{ .highpass_length = 60.0, .lowpass_length = 40.0, .expected = testdata.expectedHP60_LP40() },
        .{ .highpass_length = 150.0, .lowpass_length = 100.0, .expected = testdata.expectedHP150_LP100() },
        .{ .highpass_length = 252.0, .lowpass_length = 180.0, .expected = testdata.expectedHP252_LP180() },
        .{ .highpass_length = 500.0, .lowpass_length = 20.0, .expected = testdata.expectedHP500_LP20() },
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

fn sameFloatOrNan(left: f64, right: f64) bool {
    if (math.isNan(left) and math.isNan(right)) {
        return true;
    }
    return left == right;
}

fn expectStatesEqual(actual: CyberneticOscillatorState, expected: CyberneticOscillatorState) !void {
    try testing.expectEqual(expected.accepted_samples, actual.accepted_samples);
    try testing.expect(sameFloatOrNan(actual.price_1, expected.price_1));
    try testing.expect(sameFloatOrNan(actual.price_2, expected.price_2));
    try testing.expect(sameFloatOrNan(actual.hp_1, expected.hp_1));
    try testing.expect(sameFloatOrNan(actual.hp_2, expected.hp_2));
    try testing.expect(sameFloatOrNan(actual.lp_1, expected.lp_1));
    try testing.expect(sameFloatOrNan(actual.lp_2, expected.lp_2));
    try testing.expectEqual(expected.rms_count, actual.rms_count);
    try testing.expectEqual(expected.rms_next, actual.rms_next);
    for (0..rms_length) |slot| {
        try testing.expect(sameFloatOrNan(actual.squares[slot], expected.squares[slot]));
    }
    try testing.expect(sameFloatOrNan(actual.rms_state, expected.rms_state));
    try testing.expect(sameFloatOrNan(actual.output_state, expected.output_state));
    try testing.expect(sameFloatOrNan(actual.highpass, expected.highpass));
    try testing.expect(sameFloatOrNan(actual.smoothed, expected.smoothed));
    try testing.expect(sameFloatOrNan(actual.rms, expected.rms));
}

test "CyberneticOscillator: matches all 16 reference cases across 252 bars" {
    const input_close = testdata.testInput();
    const cases = buildReferenceCases();

    for (cases) |case_item| {
        var instance = try CyberneticOscillator.init(.{
            .highpass_length = case_item.highpass_length,
            .lowpass_length = case_item.lowpass_length,
        });
        defer instance.deinit();
        instance.fixSlices();

        try testing.expectEqual(@as(usize, 99), instance.warmupBars());
        try testing.expect(!instance.isPrimed());
        try testing.expect(math.isNan(instance.value()));
        try testing.expect(math.isNan(instance.rms()));

        for (input_close, 0..) |close_price, bar_index| {
            const actual = instance.update(close_price);
            try testing.expectEqual(bar_index + 1, instance.samplesSeen());
            if (bar_index < 3) {
                try testing.expectEqual(@as(f64, 0.0), instance.highpass());
                try testing.expectEqual(@as(f64, 0.0), instance.smoothed());
            }
            if (bar_index < 99) {
                try testing.expect(!instance.isPrimed());
                try testing.expect(math.isNan(actual));
                try testing.expect(math.isNan(instance.rms()));
            } else {
                try testing.expect(instance.isPrimed());
                try testing.expect(math.isFinite(actual));
                try testing.expect(math.isFinite(instance.rms()));
            }
            try expectCloseOrNan(actual, case_item.expected[bar_index], fixture_tolerance);
            try expectCloseOrNan(instance.value(), case_item.expected[bar_index], fixture_tolerance);
        }
    }
}

test "CyberneticOscillator: mnemonic, metadata, and descriptor" {
    var storage: [64]u8 = undefined;
    try testing.expectEqualStrings("cyosc(30, 20)", try mnemonic(&storage, .{}));
    try testing.expectEqualStrings(
        "cyosc(30.5, 20.5)",
        try mnemonic(&storage, .{ .highpass_length = 30.5, .lowpass_length = 20.5 }),
    );
    try testing.expectEqualStrings(
        "cyosc(30, 20, o)",
        try mnemonic(&storage, .{ .bar_component = .open }),
    );
    try testing.expectEqualStrings(
        "cyosc(30, 20, b)",
        try mnemonic(&storage, .{ .quote_component = .bid }),
    );
    try testing.expectEqualStrings(
        "cyosc(30, 20, v)",
        try mnemonic(&storage, .{ .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "cyosc(55, 20, hl/2, b)",
        try mnemonic(&storage, .{ .highpass_length = 55.0, .lowpass_length = 20.0, .bar_component = .median, .quote_component = .bid }),
    );
    try testing.expectEqualStrings(
        "cyosc(55, 20, hlc/3, v)",
        try mnemonic(&storage, .{ .highpass_length = 55.0, .lowpass_length = 20.0, .bar_component = .typical, .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "cyosc(55, 20, a, v)",
        try mnemonic(&storage, .{ .highpass_length = 55.0, .lowpass_length = 20.0, .quote_component = .ask, .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "cyosc(55, 20, ohlc/4, a, v)",
        try mnemonic(&storage, .{ .highpass_length = 55.0, .lowpass_length = 20.0, .bar_component = .average, .quote_component = .ask, .trade_component = .volume }),
    );

    var instance = try CyberneticOscillator.initDefault();
    defer instance.deinit();
    instance.fixSlices();

    try testing.expectEqual(@as(f64, 30.0), instance.highpassLength());
    try testing.expectEqual(@as(f64, 20.0), instance.lowpassLength());

    var meta: Metadata = undefined;
    instance.getMetadata(&meta);
    try testing.expectEqual(Identifier.cybernetic_oscillator, meta.identifier);
    try testing.expectEqualStrings("cyosc(30, 20)", meta.mnemonic);
    try testing.expectEqualStrings("Cybernetic Oscillator cyosc(30, 20)", meta.description);
    try testing.expectEqual(@as(usize, 1), meta.outputs_len);
    try testing.expectEqual(@intFromEnum(CyberneticOscillatorOutput.value), meta.outputs_buf[0].kind);
    try testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[0].shape);
    try testing.expectEqualStrings("cyosc(30, 20)", meta.outputs_buf[0].mnemonic);

    const desc = descriptor_mod.descriptorOf(.cybernetic_oscillator) orelse return error.TestUnexpectedResult;
    try testing.expectEqualStrings("John Ehlers", desc.family);
    try testing.expectEqual(adaptivity_mod.Adaptivity.static_, desc.adaptivity);
    try testing.expectEqual(input_requirement_mod.InputRequirement.scalar_input, desc.input_requirement);
    try testing.expectEqual(volume_usage_mod.VolumeUsage.no_volume, desc.volume_usage);
    try testing.expectEqual(@as(usize, 1), desc.outputs.len);
    try testing.expectEqual(role_mod.Role.oscillator, desc.outputs[0].role);
    try testing.expectEqual(pane_mod.Pane.own, desc.outputs[0].pane);
    try testing.expectEqual(shape_mod.Shape.scalar, desc.outputs[0].shape);
}

test "CyberneticOscillator: entity adapters and vtable match scalar stream" {
    const input_open = testdata.testOpen();
    const input_high = testdata.testHigh();
    const input_low = testdata.testLow();
    const input_close = testdata.testInput();

    var via_bar = try CyberneticOscillator.init(.{ .bar_component = .open });
    defer via_bar.deinit();
    via_bar.fixSlices();

    var via_scalar = try CyberneticOscillator.init(.{});
    defer via_scalar.deinit();
    via_scalar.fixSlices();

    var via_quote = try CyberneticOscillator.init(.{ .quote_component = .mid });
    defer via_quote.deinit();
    via_quote.fixSlices();

    var via_trade = try CyberneticOscillator.init(.{ .trade_component = .price });
    defer via_trade.deinit();
    via_trade.fixSlices();

    const bar_iface = via_bar.indicator();

    for (0..140) |bar_index| {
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

        const bar_out = bar_iface.updateBar(&bar_entity).values[0].scalar;
        const scalar_out = via_scalar.updateScalar(&scalar_entity).values[0].scalar;
        const quote_out = via_quote.updateQuote(&quote_entity).values[0].scalar;
        const trade_out = via_trade.updateTrade(&trade_entity).values[0].scalar;

        try testing.expectEqual(@as(i64, @intCast(bar_index + 1)), bar_out.time);
        try expectCloseOrNan(bar_out.value, scalar_out.value, exact_tolerance);
        try expectCloseOrNan(quote_out.value, scalar_out.value, exact_tolerance);
        try expectCloseOrNan(trade_out.value, scalar_out.value, exact_tolerance);
    }
}

test "CyberneticOscillator: warmup invariants, symmetries, NaN/Inf/overflow, and reset" {
    const input_close = testdata.testInput();

    var flat_ind = try CyberneticOscillator.initDefault();
    defer flat_ind.deinit();
    flat_ind.fixSlices();
    for (0..120) |step| {
        const flat_out = flat_ind.update(100.0);
        if (step < 99) {
            try testing.expect(math.isNan(flat_out));
        } else {
            try testing.expectEqual(@as(f64, 0.0), flat_out);
            try testing.expectEqual(@as(f64, 0.0), flat_ind.rms());
        }
    }

    var base_ind = try CyberneticOscillator.initDefault();
    defer base_ind.deinit();
    base_ind.fixSlices();
    var shifted_ind = try CyberneticOscillator.initDefault();
    defer shifted_ind.deinit();
    shifted_ind.fixSlices();
    var scaled_ind = try CyberneticOscillator.initDefault();
    defer scaled_ind.deinit();
    scaled_ind.fixSlices();
    var negated_ind = try CyberneticOscillator.initDefault();
    defer negated_ind.deinit();
    negated_ind.fixSlices();

    for (input_close) |price| {
        const base_out = base_ind.update(price);
        const shifted_out = shifted_ind.update(price + 128.0);
        const scaled_out = scaled_ind.update(8.0 * price);
        const negated_out = negated_ind.update(-price);
        try expectCloseOrNan(shifted_out, base_out, 1e-10);
        try expectCloseOrNan(scaled_out, base_out, 1e-11);
        try expectCloseOrNan(negated_out, -base_out, exact_tolerance);
    }

    var subject = try CyberneticOscillator.initDefault();
    defer subject.deinit();
    subject.fixSlices();
    var clean = try CyberneticOscillator.initDefault();
    defer clean.deinit();
    clean.fixSlices();

    for (0..120) |bar_index| {
        if (bar_index == 0 or bar_index == 2 or bar_index == 50 or bar_index == 99 or bar_index == 105) {
            const before_state = subject.state();
            const nan_out = subject.update(math.nan(f64));
            try testing.expect(math.isNan(nan_out));
            try expectStatesEqual(subject.state(), before_state);
        }
        try expectCloseOrNan(subject.update(input_close[bar_index]), clean.update(input_close[bar_index]), exact_tolerance);
    }

    const snapshot = subject.state();
    try testing.expectError(error.InvalidSample, subject.tryUpdate(math.inf(f64)));
    try expectStatesEqual(subject.state(), snapshot);
    try testing.expectError(error.InvalidSample, subject.tryUpdate(-math.inf(f64)));
    try expectStatesEqual(subject.state(), snapshot);

    var hp_overflow = try CyberneticOscillator.initDefault();
    defer hp_overflow.deinit();
    hp_overflow.fixSlices();
    _ = hp_overflow.update(0.0);
    _ = hp_overflow.update(0.0);
    _ = hp_overflow.update(-1e308);
    const hp_before = hp_overflow.state();
    try testing.expectError(error.NumericOverflow, hp_overflow.tryUpdate(1e308));
    try expectStatesEqual(hp_overflow.state(), hp_before);

    var square_overflow = try CyberneticOscillator.initDefault();
    defer square_overflow.deinit();
    square_overflow.fixSlices();
    _ = square_overflow.update(0.0);
    _ = square_overflow.update(0.0);
    _ = square_overflow.update(0.0);
    const square_before = square_overflow.state();
    try testing.expectError(error.NumericOverflow, square_overflow.tryUpdate(1e200));
    try expectStatesEqual(square_overflow.state(), square_before);

    subject.reset();
    var fresh = try CyberneticOscillator.initDefault();
    defer fresh.deinit();
    fresh.fixSlices();
    try expectStatesEqual(subject.state(), fresh.state());
    try testing.expect(!subject.isPrimed());
    try testing.expect(math.isNan(subject.value()));

    try testing.expectError(error.InvalidHighpassLength, CyberneticOscillator.init(.{ .highpass_length = 0.0 }));
    try testing.expectError(error.InvalidHighpassLength, CyberneticOscillator.init(.{ .highpass_length = 0.5 }));
    try testing.expectError(error.InvalidHighpassLength, CyberneticOscillator.init(.{ .highpass_length = math.nan(f64) }));
    try testing.expectError(error.InvalidHighpassLength, CyberneticOscillator.init(.{ .highpass_length = math.inf(f64) }));
    try testing.expectError(error.InvalidLowpassLength, CyberneticOscillator.init(.{ .lowpass_length = 0.0 }));
    try testing.expectError(error.InvalidLowpassLength, CyberneticOscillator.init(.{ .lowpass_length = 0.5 }));
    try testing.expectError(error.InvalidLowpassLength, CyberneticOscillator.init(.{ .lowpass_length = math.nan(f64) }));
    try testing.expectError(error.InvalidLowpassLength, CyberneticOscillator.init(.{ .lowpass_length = -math.inf(f64) }));
}
