//! Ehlers' Fourier Series Analysis (FSA), TASC June 2019.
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
const indicator_mod = @import("../../core/indicator.zig");
const build_metadata_mod = @import("../../core/build_metadata.zig");
const component_triple_mnemonic_mod = @import("../../core/component_triple_mnemonic.zig");
const identifier_mod = @import("../../core/identifier.zig");
const metadata_mod = @import("../../core/metadata.zig");
const OutputArray = indicator_mod.OutputArray;
const Metadata = metadata_mod.Metadata;
const two_pi: f64 = 2.0 * math.pi;
const four_pi: f64 = 4.0 * math.pi;
const bandwidth_value: f64 = 0.1;

/// Describes the two Fourier Series Analysis outputs.
pub const FourierSeriesAnalysisOutput = enum(u8) { wave = 1, roc = 2 };
/// Configuration for Ehlers' three-harmonic Fourier series model.
pub const FourierSeriesAnalysisParams = struct {
    /// Integer fundamental period and power window >= 7. Default: 20.
    fundamental: usize = 20,
    /// Bar input component; null defaults to Close, omitted from the mnemonic.
    bar_component: ?bar_component.BarComponent = null,
    /// Quote input component; null defaults to Mid, omitted from the mnemonic.
    quote_component: ?quote_component.QuoteComponent = null,
    /// Trade input component; null defaults to Price, omitted from the mnemonic.
    trade_component: ?trade_component.TradeComponent = null,
};
pub const Params = FourierSeriesAnalysisParams;
/// Returns Ehlers' June 2019 defaults.
pub fn defaultParams() Params {
    return .{};
}
pub const Error = error{ InvalidFundamental, UnstableCoefficients, InvalidSample, NumericOverflow, MnemonicTooLong, OutOfMemory };
/// Wave and ROC in price units; unavailable components are NaN.
pub const FourierSeriesOutput = struct { wave: f64, roc: f64 };
fn unavailableOutput() FourierSeriesOutput {
    return .{ .wave = math.nan(f64), .roc = math.nan(f64) };
}
const HarmonicCoefficients = struct { l: f64, decay: f64 };
const Observation = struct { band_pass: [3]f64 = @splat(0.0), quadrature: [3]f64 = @splat(0.0) };

/// Builds the Wave mnemonic, omitting default components.
pub fn mnemonic(buffer: []u8, params: Params) Error![]const u8 {
    var suffix_buffer: [64]u8 = undefined;
    const suffix = component_triple_mnemonic_mod.componentTripleMnemonic(&suffix_buffer, params.bar_component orelse bar_component.default_bar_component, params.quote_component orelse quote_component.default_quote_component, params.trade_component orelse trade_component.default_trade_component);
    return std.fmt.bufPrint(buffer, "fsa({d}{s})", .{ params.fundamental, suffix }) catch error.MnemonicTooLong;
}

// Round coefficient cosines once to binary64, avoiding one-ulp backend
// differences amplified by the near-one bandwidth cosine's reciprocal square root.
// All supported angles are <= 6*pi/7. f128 Taylor evaluation is constructor-only.
fn coefficientCosine(angle: f64) f64 {
    @setFloatMode(.strict);
    const x: f128 = angle;
    const x_squared = x * x;
    var term: f128 = 1.0;
    var sum: f128 = 1.0;
    for (1..49) |i| {
        const divisor: f128 = @floatFromInt((2 * i - 1) * (2 * i));
        term = -term * x_squared / divisor;
        sum += term;
    }
    return @floatCast(sum);
}

/// A causal three-harmonic filter bank with O(F) storage and work per sample.
pub const FourierSeriesAnalysis = struct {
    allocator: std.mem.Allocator,
    params: Params,
    coefficients: [3]HarmonicCoefficients,
    quadrature_scale: f64,
    roc_scale: f64,
    bar_func: bar_component.BarFunc,
    quote_func: quote_component.QuoteFunc,
    trade_func: trade_component.TradeFunc,
    history: []Observation,
    history_index: usize = 0,
    samples_seen: usize = 0,
    price1: f64 = 0.0,
    price2: f64 = 0.0,
    bp1: [3]f64 = @splat(0.0),
    bp2: [3]f64 = @splat(0.0),
    wave1: f64 = 0.0,
    wave2: f64 = 0.0,
    last_output: FourierSeriesOutput = .{ .wave = math.nan(f64), .roc = math.nan(f64) },
    mnemonic_storage: [64]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [128]u8 = undefined,
    description_len: usize = 0,
    wave_description_storage: [128]u8 = undefined,
    wave_description_len: usize = 0,
    roc_mnemonic_storage: [64]u8 = undefined,
    roc_mnemonic_len: usize = 0,
    roc_description_storage: [128]u8 = undefined,
    roc_description_len: usize = 0,

    /// Constructs FSA from validated parameters and allocates its power window.
    pub fn init(allocator: std.mem.Allocator, params: Params) Error!FourierSeriesAnalysis {
        @setFloatMode(.strict);
        if (params.fundamental < 7) return error.InvalidFundamental;
        const real_fundamental: f64 = @floatFromInt(params.fundamental);
        var coefficients: [3]HarmonicCoefficients = undefined;
        for (0..3) |h| {
            const period = real_fundamental / @as(f64, @floatFromInt(h + 1));
            const l = coefficientCosine(two_pi / period);
            const g = coefficientCosine(bandwidth_value * two_pi / period);
            const decay = 1.0 / g - @sqrt(1.0 / (g * g) - 1.0);
            if (!(l > -1.0 and l < 1.0 and g > 0.0 and g < 1.0 and decay > 0.0 and decay < 1.0)) return error.UnstableCoefficients;
            coefficients[h] = .{ .l = l, .decay = decay };
        }
        // Build owned strings before allocating, so formatting failures cannot leak.
        var instance = FourierSeriesAnalysis{
            .allocator = allocator,
            .params = params,
            .coefficients = coefficients,
            .quadrature_scale = real_fundamental / two_pi,
            .roc_scale = real_fundamental / four_pi,
            .bar_func = bar_component.componentValue(params.bar_component orelse bar_component.default_bar_component),
            .quote_func = quote_component.componentValue(params.quote_component orelse quote_component.default_quote_component),
            .trade_func = trade_component.componentValue(params.trade_component orelse trade_component.default_trade_component),
            .history = undefined,
        };
        instance.mnemonic_len = (try mnemonic(&instance.mnemonic_storage, params)).len;
        const mnemonic_text = instance.mnemonic_storage[0..instance.mnemonic_len];
        instance.description_len = (std.fmt.bufPrint(&instance.description_storage, "Fourier series analysis (FSA) {s}", .{mnemonic_text}) catch return error.MnemonicTooLong).len;
        instance.wave_description_len = (std.fmt.bufPrint(&instance.wave_description_storage, "{s} Wave", .{instance.description_storage[0..instance.description_len]}) catch return error.MnemonicTooLong).len;
        instance.roc_mnemonic_len = (std.fmt.bufPrint(&instance.roc_mnemonic_storage, "fsa-roc{s}", .{mnemonic_text[3..]}) catch return error.MnemonicTooLong).len;
        instance.roc_description_len = (std.fmt.bufPrint(&instance.roc_description_storage, "Fourier series analysis (FSA) ROC {s}", .{instance.roc_mnemonic_storage[0..instance.roc_mnemonic_len]}) catch return error.MnemonicTooLong).len;
        instance.history = try allocator.alloc(Observation, params.fundamental);
        return instance;
    }
    /// Constructs FSA with Ehlers' defaults.
    pub fn initDefault(allocator: std.mem.Allocator) Error!FourierSeriesAnalysis {
        return init(allocator, .{});
    }
    /// Frees the power window.
    pub fn deinit(self: *FourierSeriesAnalysis) void {
        self.allocator.free(self.history);
    }
    /// All metadata slices are derived from owned buffers when requested.
    pub fn fixSlices(self: *FourierSeriesAnalysis) void {
        _ = self;
    }
    pub fn parameters(self: *const FourierSeriesAnalysis) Params {
        return self.params;
    }
    pub fn fundamental(self: *const FourierSeriesAnalysis) usize {
        return self.params.fundamental;
    }
    pub fn bandwidth(self: *const FourierSeriesAnalysis) f64 {
        _ = self;
        return bandwidth_value;
    }
    pub fn wave(self: *const FourierSeriesAnalysis) f64 {
        return self.last_output.wave;
    }
    pub fn roc(self: *const FourierSeriesAnalysis) f64 {
        return self.last_output.roc;
    }
    pub fn output(self: *const FourierSeriesAnalysis) FourierSeriesOutput {
        return self.last_output;
    }
    pub fn isPrimed(self: *const FourierSeriesAnalysis) bool {
        return self.samples_seen >= self.params.fundamental;
    }
    /// Restores the original seeds and clears accepted history.
    pub fn reset(self: *FourierSeriesAnalysis) void {
        self.samples_seen = 0;
        self.history_index = 0;
        self.price1 = 0.0;
        self.price2 = 0.0;
        self.bp1 = @splat(0.0);
        self.bp2 = @splat(0.0);
        self.wave1 = 0.0;
        self.wave2 = 0.0;
        self.last_output = unavailableOutput();
    }
    /// Accepts a sample; NaN skips it, and failures leave all state unchanged.
    pub fn tryUpdate(self: *FourierSeriesAnalysis, sample: f64) Error!FourierSeriesOutput {
        @setFloatMode(.strict);
        if (math.isNan(sample)) return unavailableOutput();
        if (!math.isFinite(sample)) return error.InvalidSample;
        const source_bar = self.samples_seen + 1;
        const difference = if (source_bar > 3) sample - self.price2 else 0.0;
        var candidate = Observation{};
        for (0..3) |h| {
            const l = self.coefficients[h].l;
            const decay = self.coefficients[h].decay;
            const bp = if (source_bar > 3) 0.5 * (1.0 - decay) * difference + l * (1.0 + decay) * self.bp1[h] - decay * self.bp2[h] else 0.0;
            const q = if (source_bar > 4) self.quadrature_scale * (bp - self.bp1[h]) else 0.0;
            candidate.band_pass[h] = bp;
            candidate.quadrature[h] = q;
        }
        var powers: [3]f64 = @splat(0.0);
        const count = @min(self.samples_seen, self.params.fundamental - 1);
        for (0..count + 1) |i| {
            const old = if (i == 0) candidate else self.history[(self.history_index + self.params.fundamental - i) % self.params.fundamental];
            for (0..3) |h| {
                // Preserve (P + BP*BP) + Q*Q, newest to oldest.
                powers[h] = powers[h] + old.band_pass[h] * old.band_pass[h] + old.quadrature[h] * old.quadrature[h];
            }
        }
        var next_wave = self.wave1;
        if (powers[0] != 0.0) next_wave = candidate.band_pass[0] + @sqrt(powers[1] / powers[0]) * candidate.band_pass[1] + @sqrt(powers[2] / powers[0]) * candidate.band_pass[2];
        const next_roc = self.roc_scale * (next_wave - self.wave2);
        if (!math.isFinite(difference) or !math.isFinite(next_wave) or !math.isFinite(next_roc)) return error.NumericOverflow;
        for (0..3) |h| {
            if (!math.isFinite(candidate.band_pass[h]) or !math.isFinite(candidate.quadrature[h]) or !math.isFinite(powers[h])) return error.NumericOverflow;
        }
        const computed = FourierSeriesOutput{
            .wave = if (source_bar >= self.params.fundamental) next_wave else math.nan(f64),
            .roc = if (source_bar >= self.params.fundamental + 2) next_roc else math.nan(f64),
        };
        self.history[self.history_index] = candidate;
        self.history_index = (self.history_index + 1) % self.params.fundamental;
        self.price2 = self.price1;
        self.price1 = sample;
        self.bp2 = self.bp1;
        self.bp1 = candidate.band_pass;
        self.wave2 = self.wave1;
        self.wave1 = next_wave;
        self.samples_seen = source_bar;
        self.last_output = computed;
        return computed;
    }
    /// Accepts a sample, panicking on invalid input or arithmetic overflow.
    pub fn update(self: *FourierSeriesAnalysis, sample: f64) FourierSeriesOutput {
        return self.tryUpdate(sample) catch @panic("FourierSeriesAnalysis.update failed");
    }
    fn wrapEntity(timestamp: i64, computed: FourierSeriesOutput) OutputArray {
        var outputs = OutputArray{};
        outputs.append(.{ .scalar = Scalar{ .time = timestamp, .value = computed.wave } });
        outputs.append(.{ .scalar = Scalar{ .time = timestamp, .value = computed.roc } });
        return outputs;
    }
    pub fn updateScalar(self: *FourierSeriesAnalysis, sample: *const Scalar) OutputArray {
        return wrapEntity(sample.time, self.update(sample.value));
    }
    pub fn updateBar(self: *FourierSeriesAnalysis, sample: *const Bar) OutputArray {
        return wrapEntity(sample.time, self.update(self.bar_func(sample.*)));
    }
    pub fn updateQuote(self: *FourierSeriesAnalysis, sample: *const Quote) OutputArray {
        return wrapEntity(sample.time, self.update(self.quote_func(sample.*)));
    }
    pub fn updateTrade(self: *FourierSeriesAnalysis, sample: *const Trade) OutputArray {
        return wrapEntity(sample.time, self.update(self.trade_func(sample.*)));
    }
    pub fn getMetadata(self: *const FourierSeriesAnalysis, out: *Metadata) void {
        build_metadata_mod.buildMetadata(out, .fourier_series_analysis, self.mnemonic_storage[0..self.mnemonic_len], self.description_storage[0..self.description_len], &.{
            .{ .mnemonic = self.mnemonic_storage[0..self.mnemonic_len], .description = self.wave_description_storage[0..self.wave_description_len] },
            .{ .mnemonic = self.roc_mnemonic_storage[0..self.roc_mnemonic_len], .description = self.roc_description_storage[0..self.roc_description_len] },
        });
    }
    const vtable = indicator_mod.Indicator.GenVTable(FourierSeriesAnalysis);
    pub fn indicator(self: *FourierSeriesAnalysis) indicator_mod.Indicator {
        return .{ .ptr = self, .vtable = &vtable };
    }
};

const testing = std.testing;
const data = @import("testdata.zig");
fn checkValue(actual: f64, expected: f64) !void {
    if (math.isNan(expected)) try testing.expect(math.isNan(actual)) else if (!math.isFinite(actual) or @abs(actual - expected) > 1e-13) {
        std.debug.print("expected {d}, got {d}, difference {d}\n", .{ expected, actual, actual - expected });
        return error.TestExpectedEqual;
    }
}
fn checkPair(actual: FourierSeriesOutput, expected: FourierSeriesOutput) !void {
    try checkValue(actual.wave, expected.wave);
    try checkValue(actual.roc, expected.roc);
}
test "FSA all fixture periods and reset replay" {
    const cases = [_]struct { fundamental: usize, wave: [252]f64, roc: [252]f64 }{
        .{ .fundamental = 20, .wave = data.expectedF20_WAVE(), .roc = data.expectedF20_ROC() },
        .{ .fundamental = 7, .wave = data.expectedF7_WAVE(), .roc = data.expectedF7_ROC() },
        .{ .fundamental = 8, .wave = data.expectedF8_WAVE(), .roc = data.expectedF8_ROC() },
        .{ .fundamental = 9, .wave = data.expectedF9_WAVE(), .roc = data.expectedF9_ROC() },
        .{ .fundamental = 10, .wave = data.expectedF10_WAVE(), .roc = data.expectedF10_ROC() },
        .{ .fundamental = 12, .wave = data.expectedF12_WAVE(), .roc = data.expectedF12_ROC() },
        .{ .fundamental = 14, .wave = data.expectedF14_WAVE(), .roc = data.expectedF14_ROC() },
        .{ .fundamental = 16, .wave = data.expectedF16_WAVE(), .roc = data.expectedF16_ROC() },
        .{ .fundamental = 19, .wave = data.expectedF19_WAVE(), .roc = data.expectedF19_ROC() },
        .{ .fundamental = 21, .wave = data.expectedF21_WAVE(), .roc = data.expectedF21_ROC() },
        .{ .fundamental = 24, .wave = data.expectedF24_WAVE(), .roc = data.expectedF24_ROC() },
        .{ .fundamental = 30, .wave = data.expectedF30_WAVE(), .roc = data.expectedF30_ROC() },
        .{ .fundamental = 40, .wave = data.expectedF40_WAVE(), .roc = data.expectedF40_ROC() },
        .{ .fundamental = 60, .wave = data.expectedF60_WAVE(), .roc = data.expectedF60_ROC() },
        .{ .fundamental = 80, .wave = data.expectedF80_WAVE(), .roc = data.expectedF80_ROC() },
        .{ .fundamental = 100, .wave = data.expectedF100_WAVE(), .roc = data.expectedF100_ROC() },
        .{ .fundamental = 200, .wave = data.expectedF200_WAVE(), .roc = data.expectedF200_ROC() },
        .{ .fundamental = 250, .wave = data.expectedF250_WAVE(), .roc = data.expectedF250_ROC() },
        .{ .fundamental = 252, .wave = data.expectedF252_WAVE(), .roc = data.expectedF252_ROC() },
        .{ .fundamental = 253, .wave = data.expectedF253_WAVE(), .roc = data.expectedF253_ROC() },
    };
    for (cases) |case| {
        var subject = try FourierSeriesAnalysis.init(testing.allocator, .{ .fundamental = case.fundamental });
        defer subject.deinit();
        for (0..2) |_| {
            subject.reset();
            try testing.expect(!subject.isPrimed());
            for (data.testInput(), 0..) |price, i| {
                if (i == 3 or i == case.fundamental - 1) {
                    const skipped = subject.update(math.nan(f64));
                    try testing.expect(math.isNan(skipped.wave) and math.isNan(skipped.roc));
                }
                const actual = subject.update(price);
                try checkValue(actual.wave, case.wave[i]);
                try checkValue(actual.roc, case.roc[i]);
                try testing.expectEqual(i + 1 >= case.fundamental, subject.isPrimed());
            }
        }
    }
}
test "FSA metadata and component mnemonics" {
    const choices = [_]struct { params: Params, text: []const u8 }{
        .{ .params = .{}, .text = "fsa(20)" },
        .{ .params = .{ .bar_component = .high }, .text = "fsa(20, h)" },
        .{ .params = .{ .quote_component = .bid }, .text = "fsa(20, b)" },
        .{ .params = .{ .trade_component = .volume }, .text = "fsa(20, v)" },
        .{ .params = .{ .bar_component = .high, .quote_component = .bid }, .text = "fsa(20, h, b)" },
        .{ .params = .{ .bar_component = .high, .trade_component = .volume }, .text = "fsa(20, h, v)" },
        .{ .params = .{ .quote_component = .bid, .trade_component = .volume }, .text = "fsa(20, b, v)" },
    };
    for (choices) |choice| {
        var subject = try FourierSeriesAnalysis.init(testing.allocator, choice.params);
        defer subject.deinit();
        var meta: Metadata = undefined;
        subject.getMetadata(&meta);
        try testing.expectEqual(.fourier_series_analysis, meta.identifier);
        try testing.expectEqualStrings(choice.text, meta.mnemonic);
        try testing.expectEqual(@as(usize, 2), meta.outputs_len);
        try testing.expectEqual(@as(i32, 1), meta.outputs_buf[0].kind);
        try testing.expectEqual(@as(i32, 2), meta.outputs_buf[1].kind);
        try testing.expectEqual(.scalar, meta.outputs_buf[0].shape);
    }
    var subject = try FourierSeriesAnalysis.initDefault(testing.allocator);
    defer subject.deinit();
    var copied = subject.parameters();
    copied.fundamental = 7;
    try testing.expectEqual(@as(usize, 20), subject.fundamental());
    try testing.expectEqual(@as(f64, 0.1), subject.bandwidth());
}
test "FSA entity routing and timestamps" {
    const expected_wave = data.expectedF20_WAVE();
    const expected_roc = data.expectedF20_ROC();
    for (0..4) |kind| {
        var subject = try FourierSeriesAnalysis.init(testing.allocator, .{ .bar_component = .high, .quote_component = .bid, .trade_component = .volume });
        defer subject.deinit();
        for (data.testInput(), 0..) |price, i| {
            const outputs = switch (kind) {
                0 => subject.updateScalar(&Scalar{ .time = 123, .value = price }),
                1 => subject.updateBar(&Bar{ .time = 123, .open = 1, .high = price, .low = 2, .close = 3, .volume = 4 }),
                2 => subject.updateQuote(&Quote{ .time = 123, .bid_price = price, .ask_price = 1, .bid_size = 2, .ask_size = 3 }),
                else => subject.updateTrade(&Trade{ .time = 123, .price = 1, .volume = price }),
            };
            try testing.expectEqual(@as(usize, 2), outputs.len);
            try testing.expectEqual(@as(i64, 123), outputs.values[0].scalar.time);
            try testing.expectEqual(@as(i64, 123), outputs.values[1].scalar.time);
            try checkValue(outputs.values[0].scalar.value, expected_wave[i]);
            try checkValue(outputs.values[1].scalar.value, expected_roc[i]);
        }
    }
}
test "FSA NaN skip and overflow rollback" {
    var subject = try FourierSeriesAnalysis.initDefault(testing.allocator);
    defer subject.deinit();
    var oracle = try FourierSeriesAnalysis.initDefault(testing.allocator);
    defer oracle.deinit();
    const input = data.testInput();
    for (input[0..30]) |price| {
        _ = subject.update(price);
        _ = oracle.update(price);
    }
    const previous = subject.output();
    const skipped = try subject.tryUpdate(math.nan(f64));
    try testing.expect(math.isNan(skipped.wave) and math.isNan(skipped.roc));
    try testing.expectError(error.InvalidSample, subject.tryUpdate(math.inf(f64)));
    try testing.expectError(error.InvalidSample, subject.tryUpdate(-math.inf(f64)));
    try testing.expectError(error.NumericOverflow, subject.tryUpdate(1e308));
    try checkPair(subject.output(), previous);
    for (input[30..]) |price| {
        try checkPair(subject.update(price), oracle.update(price));
    }
}
test "FSA constant streams zero-power persistence and validation" {
    var subject = try FourierSeriesAnalysis.init(testing.allocator, .{ .fundamental = 7 });
    defer subject.deinit();
    for (0..12) |i| {
        const actual = subject.update(100.0);
        if (i < 3) for (subject.bp1) |value| {
            try testing.expectEqual(@as(f64, 0), value);
        };
        if (i >= 6) try testing.expectEqual(@as(f64, 0), actual.wave);
        if (i >= 8) try testing.expectEqual(@as(f64, 0), actual.roc);
    }
    subject.reset();
    subject.wave1 = 3.0;
    for (0..7) |_| {
        _ = subject.update(100.0);
    }
    try testing.expectEqual(@as(f64, 3), subject.wave());
    try testing.expectError(error.InvalidFundamental, FourierSeriesAnalysis.init(testing.allocator, .{ .fundamental = 6 }));
    try testing.expectError(error.UnstableCoefficients, FourierSeriesAnalysis.init(testing.allocator, .{ .fundamental = std.math.maxInt(usize) }));
}
fn allocationScenario(allocator: std.mem.Allocator) !void {
    var subject = try FourierSeriesAnalysis.initDefault(allocator);
    defer subject.deinit();
    _ = subject.update(100);
}
test "FSA allocation failures are cleaned up" {
    try testing.checkAllAllocationFailures(testing.allocator, allocationScenario, .{});
}
