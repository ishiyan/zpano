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

const min_length: f64 = 1.0;
const passthrough_count: usize = 3;
const rms_length: usize = 100;
const warmup_bars: usize = 99;
const mnemonic_buffer_size: usize = 64;
const description_buffer_size: usize = 128;

pub const LaguerreOscillatorOutput = enum(u8) {
    value = 1,
};

pub const LaguerreOscillatorParams = struct {
    length: f64 = 30.0,
    gamma: f64 = 0.5,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = LaguerreOscillatorParams;

pub fn defaultParams() LaguerreOscillatorParams {
    return .{};
}

pub const Error = error{
    InvalidLength,
    InvalidGamma,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
};

pub const LaguerreOscillatorState = struct {
    accepted_samples: usize,
    price_1: f64,
    price_2: f64,
    output_1: f64,
    output_2: f64,
    l0: f64,
    l1: f64,
    signal: f64,
    rms_count: usize,
    rms_next: usize,
    squares: [rms_length]f64,
    rms_state: f64,
    output_state: f64,
    rms: f64,
};

pub const ResolvedParams = struct {
    length: f64,
    gamma: f64,
};

const Coefficients = struct {
    coeff1: f64,
    coeff2: f64,
    coeff3: f64,
};

fn normalizeZero(number: f64) f64 {
    return if (number == 0.0) 0.0 else number;
}

fn smootherCoefficients(length: f64) ?Coefficients {
    const angle = @sqrt(@as(f64, 2.0)) * math.pi / length;
    const attenuation = @exp(-angle);
    const coeff2 = 2.0 * attenuation * @cos(angle);
    const coeff3 = -attenuation * attenuation;
    const coeff1 = (1.0 + coeff2 - coeff3) / 4.0;
    if (!math.isFinite(coeff1) or !math.isFinite(coeff2) or !math.isFinite(coeff3)) {
        return null;
    }
    return .{ .coeff1 = coeff1, .coeff2 = coeff2, .coeff3 = coeff3 };
}

pub fn mnemonic(storage: []u8, params: LaguerreOscillatorParams) Error![]const u8 {
    var triple_storage: [64]u8 = undefined;
    const suffix = component_triple_mnemonic_mod.componentTripleMnemonic(
        &triple_storage,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    return std.fmt.bufPrint(storage, "lgosc({d}, {d}{s})", .{
        normalizeZero(params.length),
        normalizeZero(params.gamma),
        suffix,
    }) catch return error.MnemonicTooLong;
}

pub const formatMnemonic = mnemonic;

pub const LaguerreOscillator = struct {
    line: LineIndicator,
    resolved: ResolvedParams,
    coeff1: f64,
    coeff2: f64,
    coeff3: f64,

    samples_seen: usize = 0,
    price_1: f64 = 0.0,
    price_2: f64 = 0.0,
    output_1: f64 = 0.0,
    output_2: f64 = 0.0,
    l0_value: f64 = 0.0,
    l1_value: f64 = 0.0,
    signal_value: f64 = 0.0,
    squares: [rms_length]f64 = @splat(0.0),
    rms_count: usize = 0,
    rms_next: usize = 0,
    rms_state: f64 = 0.0,
    output_state: f64 = 0.0,
    rms_value: f64 = math.nan(f64),
    current_value: f64 = math.nan(f64),

    mnemonic_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [description_buffer_size]u8 = undefined,
    description_len: usize = 0,

    pub fn init(params: LaguerreOscillatorParams) Error!LaguerreOscillator {
        if (!math.isFinite(params.length) or params.length < min_length) {
            return error.InvalidLength;
        }
        if (!math.isFinite(params.gamma) or params.gamma < 0.0 or params.gamma >= 1.0) {
            return error.InvalidGamma;
        }

        const coeffs = smootherCoefficients(params.length) orelse return error.InvalidLength;

        var mnemonic_storage: [mnemonic_buffer_size]u8 = undefined;
        const mnemonic_slice = try mnemonic(&mnemonic_storage, params);
        const mnemonic_len = mnemonic_slice.len;

        var description_storage: [description_buffer_size]u8 = undefined;
        const description_slice = std.fmt.bufPrint(
            &description_storage,
            "Laguerre Oscillator {s}",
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
                .length = params.length,
                .gamma = params.gamma,
            },
            .coeff1 = coeffs.coeff1,
            .coeff2 = coeffs.coeff2,
            .coeff3 = coeffs.coeff3,
            .samples_seen = 0,
            .price_1 = 0.0,
            .price_2 = 0.0,
            .output_1 = 0.0,
            .output_2 = 0.0,
            .l0_value = 0.0,
            .l1_value = 0.0,
            .signal_value = 0.0,
            .squares = @splat(0.0),
            .rms_count = 0,
            .rms_next = 0,
            .rms_state = 0.0,
            .output_state = 0.0,
            .rms_value = math.nan(f64),
            .current_value = math.nan(f64),
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = mnemonic_len,
            .description_storage = description_storage,
            .description_len = description_len,
        };
    }

    pub fn initDefault() Error!LaguerreOscillator {
        return init(defaultParams());
    }

    pub fn deinit(self: *LaguerreOscillator) void {
        _ = self;
    }

    pub fn fixSlices(self: *LaguerreOscillator) void {
        self.line.mnemonic = self.mnemonic_storage[0..self.mnemonic_len];
        self.line.description = self.description_storage[0..self.description_len];
    }

    pub fn reset(self: *LaguerreOscillator) void {
        self.samples_seen = 0;
        self.price_1 = 0.0;
        self.price_2 = 0.0;
        self.output_1 = 0.0;
        self.output_2 = 0.0;
        self.l0_value = 0.0;
        self.l1_value = 0.0;
        self.signal_value = 0.0;
        self.squares = @splat(0.0);
        self.rms_count = 0;
        self.rms_next = 0;
        self.rms_state = 0.0;
        self.output_state = 0.0;
        self.rms_value = math.nan(f64);
        self.current_value = math.nan(f64);
    }

    pub fn mnemonicText(self: *const LaguerreOscillator) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    pub fn descriptionText(self: *const LaguerreOscillator) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn parameters(self: *const LaguerreOscillator) ResolvedParams {
        return self.resolved;
    }

    pub fn length(self: *const LaguerreOscillator) f64 {
        return self.resolved.length;
    }

    pub fn gamma(self: *const LaguerreOscillator) f64 {
        return self.resolved.gamma;
    }

    pub fn warmupBars(self: *const LaguerreOscillator) usize {
        _ = self;
        return warmup_bars;
    }

    pub fn samplesSeen(self: *const LaguerreOscillator) usize {
        return self.samples_seen;
    }

    pub fn value(self: *const LaguerreOscillator) f64 {
        return self.current_value;
    }

    pub fn l0(self: *const LaguerreOscillator) f64 {
        return self.l0_value;
    }

    pub fn l1(self: *const LaguerreOscillator) f64 {
        return self.l1_value;
    }

    pub fn signal(self: *const LaguerreOscillator) f64 {
        return self.signal_value;
    }

    pub fn rms(self: *const LaguerreOscillator) f64 {
        return self.rms_value;
    }

    pub fn isPrimed(self: *const LaguerreOscillator) bool {
        return self.samples_seen > warmup_bars;
    }

    pub fn state(self: *const LaguerreOscillator) LaguerreOscillatorState {
        return .{
            .accepted_samples = self.samples_seen,
            .price_1 = self.price_1,
            .price_2 = self.price_2,
            .output_1 = self.output_1,
            .output_2 = self.output_2,
            .l0 = self.l0_value,
            .l1 = self.l1_value,
            .signal = self.signal_value,
            .rms_count = self.rms_count,
            .rms_next = self.rms_next,
            .squares = self.squares,
            .rms_state = self.rms_state,
            .output_state = self.output_state,
            .rms = self.rms_value,
        };
    }

    pub fn getMetadata(self: *const LaguerreOscillator, out: *Metadata) void {
        const mnem = self.mnemonicText();
        const desc = self.descriptionText();
        build_metadata_mod.buildMetadata(
            out,
            .laguerre_oscillator,
            mnem,
            desc,
            &[_]build_metadata_mod.OutputText{
                .{ .mnemonic = mnem, .description = desc },
            },
        );
    }

    pub fn tryUpdate(self: *LaguerreOscillator, sample: f64) Error!f64 {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        if (math.isNan(sample)) {
            return math.nan(f64);
        }

        const next_l0 = if (self.samples_seen < passthrough_count)
            sample
        else blk: {
            const smoother_out = (1.0 - self.coeff1) * sample +
                (2.0 * self.coeff1 - self.coeff2) * self.price_1 -
                (self.coeff1 + self.coeff3) * self.price_2 +
                self.coeff2 * self.output_1 +
                self.coeff3 * self.output_2;
            if (!math.isFinite(smoother_out)) {
                return error.NumericOverflow;
            }
            break :blk smoother_out;
        };

        const gamma_factor = self.resolved.gamma;
        const next_l1 = -gamma_factor * next_l0 + self.l0_value + gamma_factor * self.l1_value;
        if (!math.isFinite(next_l1)) {
            return error.NumericOverflow;
        }

        const next_signal = next_l0 - next_l1;
        if (!math.isFinite(next_signal)) {
            return error.NumericOverflow;
        }

        const square = next_signal * next_signal;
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
                const candidate_output = next_signal / next_rms_state;
                if (!math.isFinite(candidate_output)) {
                    return error.NumericOverflow;
                }
                next_output_state = candidate_output;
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
        self.output_2 = self.output_1;
        self.output_1 = next_l0;
        self.l0_value = next_l0;
        self.l1_value = next_l1;
        self.signal_value = next_signal;
        self.rms_value = rms_output;
        self.samples_seen += 1;
        self.current_value = published;
        return published;
    }

    pub fn update(self: *LaguerreOscillator, sample: f64) f64 {
        return self.tryUpdate(sample) catch @panic("LaguerreOscillator.update: sample must be finite or NaN without overflow");
    }

    pub fn updateScalar(self: *LaguerreOscillator, sample: *const Scalar) OutputArray {
        const computed = self.update(sample.value);
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateBar(self: *LaguerreOscillator, sample: *const Bar) OutputArray {
        const computed = self.update(self.line.extractBar(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateQuote(self: *LaguerreOscillator, sample: *const Quote) OutputArray {
        const computed = self.update(self.line.extractQuote(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateTrade(self: *LaguerreOscillator, sample: *const Trade) OutputArray {
        const computed = self.update(self.line.extractTrade(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn indicator(self: *LaguerreOscillator) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(LaguerreOscillator);
};

const testing = std.testing;
const testdata = @import("testdata.zig");

const fixture_tolerance: f64 = 5e-13;
const exact_tolerance: f64 = 1e-13;

const ReferenceCase = struct {
    length: f64,
    gamma: f64,
    expected: [252]f64,
};

fn buildReferenceCases() [16]ReferenceCase {
    return .{
        .{ .length = 40.0, .gamma = 0.8, .expected = testdata.expectedL40_G0_8() },
        .{ .length = 30.0, .gamma = 0.5, .expected = testdata.expectedL30_G0_5() },
        .{ .length = 30.0, .gamma = 0.8, .expected = testdata.expectedL30_G0_8() },
        .{ .length = 60.0, .gamma = 0.2, .expected = testdata.expectedL60_G0_2() },
        .{ .length = 20.0, .gamma = 0.8, .expected = testdata.expectedL20_G0_8() },
        .{ .length = 1.0, .gamma = 0.0, .expected = testdata.expectedL1_G0() },
        .{ .length = 2.0, .gamma = 0.2, .expected = testdata.expectedL2_G0_2() },
        .{ .length = 5.0, .gamma = 0.5, .expected = testdata.expectedL5_G0_5() },
        .{ .length = 10.0, .gamma = 0.8, .expected = testdata.expectedL10_G0_8() },
        .{ .length = 20.0, .gamma = 0.0, .expected = testdata.expectedL20_G0() },
        .{ .length = 20.0, .gamma = 0.2, .expected = testdata.expectedL20_G0_2() },
        .{ .length = 20.0, .gamma = 0.5, .expected = testdata.expectedL20_G0_5() },
        .{ .length = 20.0, .gamma = 0.95, .expected = testdata.expectedL20_G0_95() },
        .{ .length = 20.0, .gamma = 0.99, .expected = testdata.expectedL20_G0_99() },
        .{ .length = 20.5, .gamma = 0.8, .expected = testdata.expectedL20_5_G0_8() },
        .{ .length = 252.0, .gamma = 0.8, .expected = testdata.expectedL252_G0_8() },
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

fn expectStatesEqual(actual: LaguerreOscillatorState, expected: LaguerreOscillatorState) !void {
    try testing.expectEqual(expected.accepted_samples, actual.accepted_samples);
    try testing.expect(sameFloatOrNan(actual.price_1, expected.price_1));
    try testing.expect(sameFloatOrNan(actual.price_2, expected.price_2));
    try testing.expect(sameFloatOrNan(actual.output_1, expected.output_1));
    try testing.expect(sameFloatOrNan(actual.output_2, expected.output_2));
    try testing.expect(sameFloatOrNan(actual.l0, expected.l0));
    try testing.expect(sameFloatOrNan(actual.l1, expected.l1));
    try testing.expect(sameFloatOrNan(actual.signal, expected.signal));
    try testing.expectEqual(expected.rms_count, actual.rms_count);
    try testing.expectEqual(expected.rms_next, actual.rms_next);
    for (0..rms_length) |slot| {
        try testing.expect(sameFloatOrNan(actual.squares[slot], expected.squares[slot]));
    }
    try testing.expect(sameFloatOrNan(actual.rms_state, expected.rms_state));
    try testing.expect(sameFloatOrNan(actual.output_state, expected.output_state));
    try testing.expect(sameFloatOrNan(actual.rms, expected.rms));
}

test "LaguerreOscillator: 16 reference fixtures match within 5e-13" {
    const input_close = testdata.testInput();
    const cases = buildReferenceCases();

    for (cases) |reference| {
        var instance = try LaguerreOscillator.init(.{
            .length = reference.length,
            .gamma = reference.gamma,
        });
        defer instance.deinit();
        instance.fixSlices();

        try testing.expectEqual(@as(usize, 99), instance.warmupBars());
        try testing.expect(!instance.isPrimed());
        try testing.expect(math.isNan(instance.value()));
        try testing.expect(math.isNan(instance.rms()));

        for (0..input_close.len) |bar_index| {
            const price = input_close[bar_index];
            const actual = instance.update(price);
            try testing.expectEqual(bar_index + 1, instance.samplesSeen());
            if (bar_index < 3) {
                try testing.expectEqual(price, instance.l0());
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
            try expectCloseOrNan(actual, reference.expected[bar_index], fixture_tolerance);
            try expectCloseOrNan(instance.value(), reference.expected[bar_index], fixture_tolerance);
        }
    }

    var default_instance = try LaguerreOscillator.initDefault();
    defer default_instance.deinit();
    default_instance.fixSlices();
    const expected_default = testdata.expectedL30_G0_5();
    for (0..input_close.len) |bar_index| {
        try expectCloseOrNan(default_instance.update(input_close[bar_index]), expected_default[bar_index], fixture_tolerance);
    }
}

test "LaguerreOscillator: mnemonics, metadata, and descriptor" {
    var storage: [64]u8 = undefined;
    try testing.expectEqualStrings("lgosc(30, 0.5)", try mnemonic(&storage, defaultParams()));
    try testing.expectEqualStrings(
        "lgosc(30, 0.5)",
        try mnemonic(&storage, .{
            .bar_component = .close,
            .quote_component = .mid,
            .trade_component = .price,
        }),
    );
    try testing.expectEqualStrings(
        "lgosc(20.5, 0)",
        try mnemonic(&storage, .{ .length = 20.5, .gamma = -0.0 }),
    );
    try testing.expectEqualStrings(
        "lgosc(30, 0.5, o)",
        try mnemonic(&storage, .{ .bar_component = .open }),
    );
    try testing.expectEqualStrings(
        "lgosc(30, 0.5, b)",
        try mnemonic(&storage, .{ .quote_component = .bid }),
    );
    try testing.expectEqualStrings(
        "lgosc(30, 0.5, v)",
        try mnemonic(&storage, .{ .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "lgosc(40, 0.8, hl/2, b)",
        try mnemonic(&storage, .{ .length = 40.0, .gamma = 0.8, .bar_component = .median, .quote_component = .bid }),
    );
    try testing.expectEqualStrings(
        "lgosc(40, 0.8, hlc/3, v)",
        try mnemonic(&storage, .{ .length = 40.0, .gamma = 0.8, .bar_component = .typical, .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "lgosc(40, 0.8, a, v)",
        try mnemonic(&storage, .{ .length = 40.0, .gamma = 0.8, .quote_component = .ask, .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "lgosc(40, 0.8, ohlc/4, a, v)",
        try mnemonic(&storage, .{ .length = 40.0, .gamma = 0.8, .bar_component = .average, .quote_component = .ask, .trade_component = .volume }),
    );

    var instance = try LaguerreOscillator.initDefault();
    defer instance.deinit();
    instance.fixSlices();

    try testing.expectEqual(@as(f64, 30.0), instance.length());
    try testing.expectEqual(@as(f64, 0.5), instance.gamma());

    var meta: Metadata = undefined;
    instance.getMetadata(&meta);
    try testing.expectEqual(Identifier.laguerre_oscillator, meta.identifier);
    try testing.expectEqualStrings("lgosc(30, 0.5)", meta.mnemonic);
    try testing.expectEqualStrings("Laguerre Oscillator lgosc(30, 0.5)", meta.description);
    try testing.expectEqual(@as(usize, 1), meta.outputs_len);
    try testing.expectEqual(@intFromEnum(LaguerreOscillatorOutput.value), meta.outputs_buf[0].kind);
    try testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[0].shape);
    try testing.expectEqualStrings("lgosc(30, 0.5)", meta.outputs_buf[0].mnemonic);

    const desc = descriptor_mod.descriptorOf(.laguerre_oscillator) orelse return error.TestUnexpectedResult;
    try testing.expectEqualStrings("John Ehlers", desc.family);
    try testing.expectEqual(adaptivity_mod.Adaptivity.static_, desc.adaptivity);
    try testing.expectEqual(input_requirement_mod.InputRequirement.scalar_input, desc.input_requirement);
    try testing.expectEqual(volume_usage_mod.VolumeUsage.no_volume, desc.volume_usage);
    try testing.expectEqual(@as(usize, 1), desc.outputs.len);
    try testing.expectEqual(role_mod.Role.oscillator, desc.outputs[0].role);
    try testing.expectEqual(pane_mod.Pane.own, desc.outputs[0].pane);
    try testing.expectEqual(shape_mod.Shape.scalar, desc.outputs[0].shape);
}

test "LaguerreOscillator: entity adapters and vtable match scalar stream" {
    const input_open = testdata.testOpen();
    const input_high = testdata.testHigh();
    const input_low = testdata.testLow();
    const input_close = testdata.testInput();

    var via_bar = try LaguerreOscillator.init(.{ .bar_component = .open });
    defer via_bar.deinit();
    via_bar.fixSlices();

    var via_scalar = try LaguerreOscillator.init(.{});
    defer via_scalar.deinit();
    via_scalar.fixSlices();

    var via_quote = try LaguerreOscillator.init(.{ .quote_component = .mid });
    defer via_quote.deinit();
    via_quote.fixSlices();

    var via_trade = try LaguerreOscillator.init(.{ .trade_component = .price });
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

test "LaguerreOscillator: invariants, zero-RMS retention, NaN/Inf/overflow, and reset" {
    const input_close = testdata.testInput();

    var zero_gamma = try LaguerreOscillator.init(.{ .length = 20.0, .gamma = 0.0 });
    defer zero_gamma.deinit();
    zero_gamma.fixSlices();
    var prior_l0: f64 = 0.0;
    for (input_close[0..30]) |price| {
        _ = zero_gamma.update(price);
        try expectCloseOrNan(zero_gamma.l1(), prior_l0, exact_tolerance);
        try expectCloseOrNan(zero_gamma.signal(), zero_gamma.l0() - prior_l0, exact_tolerance);
        prior_l0 = zero_gamma.l0();
    }

    var zero_stream = try LaguerreOscillator.initDefault();
    defer zero_stream.deinit();
    zero_stream.fixSlices();
    for (0..105) |step| {
        const zero_out = zero_stream.update(0.0);
        if (step < 99) {
            try testing.expect(math.isNan(zero_out));
        } else {
            try testing.expectEqual(@as(f64, 0.0), zero_out);
            try testing.expectEqual(@as(f64, 0.0), zero_stream.rms());
        }
    }

    var retained_rms = try LaguerreOscillator.init(.{ .length = 10.0, .gamma = 0.0 });
    defer retained_rms.deinit();
    retained_rms.fixSlices();
    for (0..100) |_| {
        _ = retained_rms.update(50.0);
    }
    const prior_nonzero_rms = retained_rms.rms();
    try expectCloseOrNan(prior_nonzero_rms, 5.0, exact_tolerance);
    for (0..25) |_| {
        _ = retained_rms.update(50.0);
    }
    try testing.expectEqual(prior_nonzero_rms, retained_rms.rms());
    try testing.expectEqual(@as(f64, 0.0), retained_rms.value());

    var base_ind = try LaguerreOscillator.initDefault();
    defer base_ind.deinit();
    base_ind.fixSlices();
    var scaled_ind = try LaguerreOscillator.initDefault();
    defer scaled_ind.deinit();
    scaled_ind.fixSlices();
    var negated_ind = try LaguerreOscillator.initDefault();
    defer negated_ind.deinit();
    negated_ind.fixSlices();

    for (input_close) |price| {
        const base_out = base_ind.update(price);
        const scaled_out = scaled_ind.update(8.0 * price);
        const negated_out = negated_ind.update(-price);
        try expectCloseOrNan(scaled_out, base_out, 1e-12);
        try expectCloseOrNan(negated_out, -base_out, exact_tolerance);
    }

    var subject = try LaguerreOscillator.initDefault();
    defer subject.deinit();
    subject.fixSlices();
    var clean = try LaguerreOscillator.initDefault();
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

    var square_overflow = try LaguerreOscillator.initDefault();
    defer square_overflow.deinit();
    square_overflow.fixSlices();
    const square_before = square_overflow.state();
    try testing.expectError(error.NumericOverflow, square_overflow.tryUpdate(1e200));
    try expectStatesEqual(square_overflow.state(), square_before);

    subject.reset();
    var fresh = try LaguerreOscillator.initDefault();
    defer fresh.deinit();
    fresh.fixSlices();
    try expectStatesEqual(subject.state(), fresh.state());
    try testing.expect(!subject.isPrimed());
    try testing.expect(math.isNan(subject.value()));

    try testing.expectError(error.InvalidLength, LaguerreOscillator.init(.{ .length = 0.0 }));
    try testing.expectError(error.InvalidLength, LaguerreOscillator.init(.{ .length = 0.5 }));
    try testing.expectError(error.InvalidLength, LaguerreOscillator.init(.{ .length = math.nan(f64) }));
    try testing.expectError(error.InvalidLength, LaguerreOscillator.init(.{ .length = math.inf(f64) }));
    try testing.expectError(error.InvalidGamma, LaguerreOscillator.init(.{ .gamma = -0.001 }));
    try testing.expectError(error.InvalidGamma, LaguerreOscillator.init(.{ .gamma = 1.0 }));
    try testing.expectError(error.InvalidGamma, LaguerreOscillator.init(.{ .gamma = 1.5 }));
    try testing.expectError(error.InvalidGamma, LaguerreOscillator.init(.{ .gamma = math.nan(f64) }));
    try testing.expectError(error.InvalidGamma, LaguerreOscillator.init(.{ .gamma = -math.inf(f64) }));
}
