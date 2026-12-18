const std = @import("std");
const entities = @import("entities");
const buildMetadata = @import("../../core/build_metadata.zig").buildMetadata;
const componentTripleMnemonic = @import("../../core/component_triple_mnemonic.zig").componentTripleMnemonic;
const indicator_mod = @import("../../core/indicator.zig");
const Metadata = @import("../../core/metadata.zig").Metadata;
const output_metadata = @import("../../core/output_metadata.zig");

const math = std.math;
const Bar = entities.Bar;
const Quote = entities.Quote;
const Scalar = entities.Scalar;
const Trade = entities.Trade;
const bar_component = entities.bar_component;
const quote_component = entities.quote_component;
const trade_component = entities.trade_component;
const OutputArray = indicator_mod.OutputArray;

const peak_decay = 0.991;
const sqrt_two: f64 = @sqrt(2.0);
const pi: f64 = math.pi;
const name = "Hilbert Transformer Indicator (HTI)";

/// Identifies the HTI scalar outputs in their streaming order.
pub const HilbertTransformerIndicatorOutput = enum(u8) {
    /// The peak-normalized roofing filter output.
    real = 1,
    /// The normalized quadrature, optionally smoothed.
    imaginary = 2,
};

/// Parameters for Ehlers' Hilbert Transformer Indicator (HTI).
pub const HilbertTransformerIndicatorParams = struct {
    /// High-pass cutoff in bars, at least 5.
    highpass_period: f64 = 48,
    /// Roofing SuperSmoother period in bars, at least 2.
    smoothing_period: f64 = 20,
    /// Final SuperSmoother period in bars, at least 2.
    quadrature_period: f64 = 10,
    /// Apply the final SuperSmoother to normalized quadrature.
    smooth_imaginary: bool = true,
    /// Bar input, defaulting to Close.
    bar_component: ?bar_component.BarComponent = null,
    /// Quote input, defaulting to Mid.
    quote_component: ?quote_component.QuoteComponent = null,
    /// Trade input, defaulting to Price.
    trade_component: ?trade_component.TradeComponent = null,
};

/// Returns the defaults from Chapter 14, Listing 14-3.
pub fn defaultParams() HilbertTransformerIndicatorParams {
    return .{};
}

/// Real and Imaginary outputs from one observation.
pub const HilbertTransformerIndicatorResult = struct {
    real: f64,
    imaginary: f64,
};

/// Snapshot of the committed filter and normalization state.
pub const HilbertTransformerIndicatorState = struct {
    high_pass: f64 = 0,
    filtered: f64 = 0,
    in_phase_peak: f64 = 0,
    real: f64 = 0,
    raw_difference: f64 = 0,
    quadrature_peak: f64 = 0,
    normalized_quadrature: f64 = 0,
    imaginary: f64 = 0,
};

pub const Error = error{
    InvalidHighpassPeriod,
    InvalidSmoothingPeriod,
    InvalidQuadraturePeriod,
    UnresolvableCoefficients,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
};

const unavailable_output = HilbertTransformerIndicatorResult{ .real = math.nan(f64), .imaginary = math.nan(f64) };

const Coefficients = struct {
    c1: f64,
    c2: f64,
    c3: f64,

    fn apply(self: Coefficients, input: f64, previous_input: f64, previous_output: f64, older_output: f64) f64 {
        return self.c1 * (input + previous_input) / 2.0 + self.c2 * previous_output + self.c3 * older_output;
    }
};

fn smootherCoefficients(period: f64) Error!Coefficients {
    const angle = sqrt_two * pi / period;
    const damping = @exp(-angle);
    const c2 = 2.0 * damping * @cos(angle);
    const c3 = -damping * damping;
    const c1 = 1.0 - c2 - c3;
    if (!(0 < damping and damping < 1 and c1 > 0)) return error.UnresolvableCoefficients;
    return .{ .c1 = c1, .c2 = c2, .c3 = c3 };
}

/// Builds the indicator mnemonic into caller-provided storage.
pub fn mnemonic(storage: []u8, params: HilbertTransformerIndicatorParams) Error![]const u8 {
    var suffix_storage: [64]u8 = undefined;
    const suffix = componentTripleMnemonic(
        &suffix_storage,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    return std.fmt.bufPrint(storage, "hti({d}, {d}, {d}, {}{s})", .{
        params.highpass_period, params.smoothing_period, params.quadrature_period, params.smooth_imaginary, suffix,
    }) catch error.MnemonicTooLong;
}

/// Streams Ehlers' in-phase and quadrature series (Cycle Analytics for Traders, Chapter 14).
pub const HilbertTransformerIndicator = struct {
    resolved: HilbertTransformerIndicatorParams,
    bar_func: bar_component.BarFunc,
    quote_func: quote_component.QuoteFunc,
    trade_func: trade_component.TradeFunc,

    // Keep lengths with the owned text so moving the indicator never leaves dangling slices.
    mnemonic_storage: [output_metadata.max_mnemonic_len]u8 = undefined,
    description_storage: [output_metadata.max_description_len]u8 = undefined,
    real_mnemonic_storage: [output_metadata.max_mnemonic_len]u8 = undefined,
    imaginary_mnemonic_storage: [output_metadata.max_mnemonic_len]u8 = undefined,
    mnemonic_length: usize = 0,
    description_length: usize = 0,
    real_mnemonic_length: usize = 0,
    imaginary_mnemonic_length: usize = 0,

    high_pass0: f64,
    high_pass1: f64,
    high_pass2: f64,
    roof_coefficients: Coefficients,
    quadrature_coefficients: Coefficients,

    accepted_samples: usize = 0,
    previous_sample: f64 = 0,
    older_sample: f64 = 0,
    older_high_pass: f64 = 0,
    older_filtered: f64 = 0,
    older_imaginary: f64 = 0,
    current_state: HilbertTransformerIndicatorState = .{},

    const vtable = indicator_mod.Indicator.GenVTable(HilbertTransformerIndicator);

    /// Constructs an HTI from validated parameters.
    pub fn init(params: HilbertTransformerIndicatorParams) Error!HilbertTransformerIndicator {
        if (!math.isFinite(params.highpass_period) or params.highpass_period < 5) return error.InvalidHighpassPeriod;
        if (!math.isFinite(params.smoothing_period) or params.smoothing_period < 2) return error.InvalidSmoothingPeriod;
        if (!math.isFinite(params.quadrature_period) or params.quadrature_period < 2) return error.InvalidQuadraturePeriod;

        const angle = (2.0 * pi) / (sqrt_two * params.highpass_period);
        const cosine = @cos(angle);
        const alpha = (cosine + @sin(angle) - 1.0) / cosine;
        const pole = 1.0 - alpha;
        if (!(0 < pole and pole < 1)) return error.UnresolvableCoefficients;
        const gain = 1.0 - alpha / 2.0;

        const bar_component_value = params.bar_component orelse bar_component.default_bar_component;
        const quote_component_value = params.quote_component orelse quote_component.default_quote_component;
        const trade_component_value = params.trade_component orelse trade_component.default_trade_component;
        var resolved = params;
        resolved.bar_component = bar_component_value;
        resolved.quote_component = quote_component_value;
        resolved.trade_component = trade_component_value;
        var self = HilbertTransformerIndicator{
            .resolved = resolved,
            .bar_func = bar_component.componentValue(bar_component_value),
            .quote_func = quote_component.componentValue(quote_component_value),
            .trade_func = trade_component.componentValue(trade_component_value),
            .high_pass0 = gain * gain,
            .high_pass1 = 2.0 * pole,
            .high_pass2 = pole * pole,
            .roof_coefficients = try smootherCoefficients(params.smoothing_period),
            .quadrature_coefficients = try smootherCoefficients(params.quadrature_period),
        };
        const text = try mnemonic(&self.mnemonic_storage, resolved);
        const arguments = text["hti".len..];
        const description = std.fmt.bufPrint(&self.description_storage, name ++ " {s}", .{text}) catch return error.MnemonicTooLong;
        const real_text = std.fmt.bufPrint(&self.real_mnemonic_storage, "hti-real{s}", .{arguments}) catch return error.MnemonicTooLong;
        const imaginary_text = std.fmt.bufPrint(&self.imaginary_mnemonic_storage, "hti-imaginary{s}", .{arguments}) catch return error.MnemonicTooLong;
        self.mnemonic_length = text.len;
        self.description_length = description.len;
        self.real_mnemonic_length = real_text.len;
        self.imaginary_mnemonic_length = imaginary_text.len;
        return self;
    }

    /// The resolved initialization parameters.
    pub fn parameters(self: *const HilbertTransformerIndicator) HilbertTransformerIndicatorParams {
        return self.resolved;
    }

    /// The number of accepted observations with unavailable public outputs.
    pub fn warmupBars(self: *const HilbertTransformerIndicator) usize {
        return if (self.resolved.smooth_imaginary) 4 else 3;
    }

    /// The number of accepted observations since initialization or reset.
    pub fn samplesSeen(self: *const HilbertTransformerIndicator) usize {
        return self.accepted_samples;
    }

    pub fn isPrimed(self: *const HilbertTransformerIndicator) bool {
        return self.accepted_samples > self.warmupBars();
    }

    /// The committed diagnostic snapshot, including during warm-up.
    pub fn state(self: *const HilbertTransformerIndicator) HilbertTransformerIndicatorState {
        return self.current_state;
    }

    /// The last accepted public output.
    pub fn output(self: *const HilbertTransformerIndicator) HilbertTransformerIndicatorResult {
        if (!self.isPrimed()) return unavailable_output;
        return .{ .real = self.current_state.real, .imaginary = self.current_state.imaginary };
    }

    /// The last accepted public Real value.
    pub fn real(self: *const HilbertTransformerIndicator) f64 {
        return self.output().real;
    }

    /// The last accepted public Imaginary value.
    pub fn imaginary(self: *const HilbertTransformerIndicator) f64 {
        return self.output().imaginary;
    }

    /// Clears the histories and restarts the warm-up.
    pub fn reset(self: *HilbertTransformerIndicator) void {
        self.accepted_samples = 0;
        self.previous_sample = 0;
        self.older_sample = 0;
        self.older_high_pass = 0;
        self.older_filtered = 0;
        self.older_imaginary = 0;
        self.current_state = .{};
    }

    pub fn getMetadata(self: *const HilbertTransformerIndicator, out: *Metadata) void {
        buildMetadata(out, .hilbert_transformer_indicator, self.mnemonic_storage[0..self.mnemonic_length], self.description_storage[0..self.description_length], &.{
            .{ .mnemonic = self.real_mnemonic_storage[0..self.real_mnemonic_length], .description = name ++ " Real" },
            .{ .mnemonic = self.imaginary_mnemonic_storage[0..self.imaginary_mnemonic_length], .description = name ++ " Imaginary" },
        });
    }

    /// Advances one observation, or returns two NaNs for a missing observation.
    /// Invalid samples and arithmetic overflow leave the stream untouched.
    pub fn tryUpdate(self: *HilbertTransformerIndicator, sample: f64) Error!HilbertTransformerIndicatorResult {
        if (math.isNan(sample)) return unavailable_output;
        if (math.isInf(sample)) return error.InvalidSample;

        const previous = self.current_state;
        const high_pass = self.high_pass0 * (sample - 2.0 * self.previous_sample + self.older_sample) +
            self.high_pass1 * previous.high_pass - self.high_pass2 * self.older_high_pass;
        const filtered = self.roof_coefficients.apply(high_pass, previous.high_pass, previous.filtered, self.older_filtered);
        if (!math.isFinite(high_pass) or !math.isFinite(filtered)) return error.NumericOverflow;

        const in_phase_peak = @max(peak_decay * previous.in_phase_peak, @abs(filtered));
        const real_value = if (in_phase_peak != 0) filtered / in_phase_peak else previous.real;
        const raw_difference = real_value - previous.real;
        const quadrature_peak = @max(peak_decay * previous.quadrature_peak, @abs(raw_difference));
        const normalized_quadrature = if (quadrature_peak != 0) raw_difference / quadrature_peak else previous.normalized_quadrature;
        const imaginary_value = if (self.resolved.smooth_imaginary)
            self.quadrature_coefficients.apply(normalized_quadrature, previous.normalized_quadrature, previous.imaginary, self.older_imaginary)
        else
            normalized_quadrature;
        if (!math.isFinite(in_phase_peak) or !math.isFinite(real_value) or !math.isFinite(raw_difference) or
            !math.isFinite(quadrature_peak) or !math.isFinite(normalized_quadrature) or !math.isFinite(imaginary_value)) return error.NumericOverflow;

        self.older_sample = self.previous_sample;
        self.previous_sample = sample;
        self.older_high_pass = previous.high_pass;
        self.older_filtered = previous.filtered;
        self.older_imaginary = previous.imaginary;
        self.current_state = .{
            .high_pass = high_pass,
            .filtered = filtered,
            .in_phase_peak = in_phase_peak,
            .real = real_value,
            .raw_difference = raw_difference,
            .quadrature_peak = quadrature_peak,
            .normalized_quadrature = normalized_quadrature,
            .imaginary = imaginary_value,
        };
        self.accepted_samples += 1;
        return self.output();
    }

    /// Advances one observation and panics on an invalid sample or arithmetic overflow.
    pub fn update(self: *HilbertTransformerIndicator, sample: f64) HilbertTransformerIndicatorResult {
        return self.tryUpdate(sample) catch |err| @panic(@errorName(err));
    }

    pub fn updateScalar(self: *HilbertTransformerIndicator, sample: *const Scalar) OutputArray {
        return self.updateEntity(sample.time, sample.value);
    }

    pub fn updateBar(self: *HilbertTransformerIndicator, sample: *const Bar) OutputArray {
        return self.updateEntity(sample.time, self.bar_func(sample.*));
    }

    pub fn updateQuote(self: *HilbertTransformerIndicator, sample: *const Quote) OutputArray {
        return self.updateEntity(sample.time, self.quote_func(sample.*));
    }

    pub fn updateTrade(self: *HilbertTransformerIndicator, sample: *const Trade) OutputArray {
        return self.updateEntity(sample.time, self.trade_func(sample.*));
    }

    fn updateEntity(self: *HilbertTransformerIndicator, time: i64, sample: f64) OutputArray {
        const result = self.update(sample);
        var outputs = OutputArray{};
        outputs.append(.{ .scalar = .{ .time = time, .value = result.real } });
        outputs.append(.{ .scalar = .{ .time = time, .value = result.imaginary } });
        return outputs;
    }

    pub fn indicator(self: *HilbertTransformerIndicator) indicator_mod.Indicator {
        return .{ .ptr = @ptrCast(self), .vtable = &vtable };
    }
};

const testing = std.testing;
const data = @import("testdata.zig");

fn expectValue(actual: f64, expected: f64) !void {
    if (math.isNan(expected)) {
        try testing.expect(math.isNan(actual));
    } else {
        try testing.expectApproxEqAbs(expected, actual, 1e-13);
    }
}

fn expectResult(actual: HilbertTransformerIndicatorResult, expected: HilbertTransformerIndicatorResult) !void {
    try expectValue(actual.real, expected.real);
    try expectValue(actual.imaginary, expected.imaginary);
}

test "HilbertTransformerIndicator matches every fixture configuration" {
    const Fixture = *const fn () [252]f64;
    const cases = [_]struct { params: HilbertTransformerIndicatorParams, real: Fixture, imaginary: Fixture }{
        .{ .params = .{ .highpass_period = 48, .smoothing_period = 20, .quadrature_period = 10, .smooth_imaginary = true }, .real = data.expectedHP48_LP20_QP10_SI1_REAL, .imaginary = data.expectedHP48_LP20_QP10_SI1_IMAGINARY },
        .{ .params = .{ .highpass_period = 48, .smoothing_period = 20, .quadrature_period = 10, .smooth_imaginary = false }, .real = data.expectedHP48_LP20_QP10_SI0_REAL, .imaginary = data.expectedHP48_LP20_QP10_SI0_IMAGINARY },
        .{ .params = .{ .highpass_period = 48, .smoothing_period = 10, .quadrature_period = 10, .smooth_imaginary = true }, .real = data.expectedHP48_LP10_QP10_SI1_REAL, .imaginary = data.expectedHP48_LP10_QP10_SI1_IMAGINARY },
        .{ .params = .{ .highpass_period = 48, .smoothing_period = 40, .quadrature_period = 10, .smooth_imaginary = true }, .real = data.expectedHP48_LP40_QP10_SI1_REAL, .imaginary = data.expectedHP48_LP40_QP10_SI1_IMAGINARY },
        .{ .params = .{ .highpass_period = 48, .smoothing_period = 20.5, .quadrature_period = 10, .smooth_imaginary = true }, .real = data.expectedHP48_LP20_5_QP10_SI1_REAL, .imaginary = data.expectedHP48_LP20_5_QP10_SI1_IMAGINARY },
        .{ .params = .{ .highpass_period = 48, .smoothing_period = 20, .quadrature_period = 10.5, .smooth_imaginary = true }, .real = data.expectedHP48_LP20_QP10_5_SI1_REAL, .imaginary = data.expectedHP48_LP20_QP10_5_SI1_IMAGINARY },
        .{ .params = .{ .highpass_period = 48, .smoothing_period = 20, .quadrature_period = 2, .smooth_imaginary = true }, .real = data.expectedHP48_LP20_QP2_SI1_REAL, .imaginary = data.expectedHP48_LP20_QP2_SI1_IMAGINARY },
        .{ .params = .{ .highpass_period = 48, .smoothing_period = 20, .quadrature_period = 20, .smooth_imaginary = true }, .real = data.expectedHP48_LP20_QP20_SI1_REAL, .imaginary = data.expectedHP48_LP20_QP20_SI1_IMAGINARY },
        .{ .params = .{ .highpass_period = 24, .smoothing_period = 6, .quadrature_period = 6, .smooth_imaginary = true }, .real = data.expectedHP24_LP6_QP6_SI1_REAL, .imaginary = data.expectedHP24_LP6_QP6_SI1_IMAGINARY },
        .{ .params = .{ .highpass_period = 80, .smoothing_period = 20, .quadrature_period = 10, .smooth_imaginary = true }, .real = data.expectedHP80_LP20_QP10_SI1_REAL, .imaginary = data.expectedHP80_LP20_QP10_SI1_IMAGINARY },
        .{ .params = .{ .highpass_period = 48, .smoothing_period = 2, .quadrature_period = 10, .smooth_imaginary = false }, .real = data.expectedHP48_LP2_QP10_SI0_REAL, .imaginary = data.expectedHP48_LP2_QP10_SI0_IMAGINARY },
        .{ .params = .{ .highpass_period = 48, .smoothing_period = 252, .quadrature_period = 10, .smooth_imaginary = true }, .real = data.expectedHP48_LP252_QP10_SI1_REAL, .imaginary = data.expectedHP48_LP252_QP10_SI1_IMAGINARY },
    };
    const input = data.testInput();
    for (cases) |case| {
        const real_series = case.real();
        const imaginary_series = case.imaginary();
        const warmup: usize = if (case.params.smooth_imaginary) 4 else 3;
        var subject = try HilbertTransformerIndicator.init(case.params);
        try testing.expectEqual(warmup, subject.warmupBars());
        for (input, real_series, imaginary_series, 0..) |sample, real_value, imaginary_value, i| {
            try testing.expectEqual(i < warmup, math.isNan(real_value));
            try testing.expectEqual(i < warmup, math.isNan(imaginary_value));
            try expectResult(subject.update(sample), .{ .real = real_value, .imaginary = imaginary_value });
            try expectValue(subject.real(), real_value);
            try expectValue(subject.imaginary(), imaginary_value);
            try testing.expectEqual(i >= warmup, subject.isPrimed());
            try testing.expectEqual(i + 1, subject.samplesSeen());
        }
    }
}

test "HilbertTransformerIndicator reset and atomic rejection" {
    var subject = try HilbertTransformerIndicator.init(.{});
    var control = try HilbertTransformerIndicator.init(.{});
    const input = data.testInput();
    for (0..2) |_| {
        try testing.expectEqual(HilbertTransformerIndicatorState{}, subject.state());
        try testing.expectEqual(@as(usize, 0), subject.samplesSeen());
        try testing.expect(!subject.isPrimed());
        try expectResult(subject.output(), unavailable_output);
        try expectResult(subject.update(math.nan(f64)), unavailable_output);
        for (input[0..10]) |sample| try expectResult(subject.update(sample), control.update(sample));
        try expectResult(subject.update(7e307), control.update(7e307));
        const previous = subject.state();
        const count = subject.samplesSeen();
        const output_value = subject.output();
        try expectResult(subject.update(math.nan(f64)), unavailable_output);
        try testing.expectError(error.InvalidSample, subject.tryUpdate(math.inf(f64)));
        try testing.expectError(error.InvalidSample, subject.tryUpdate(-math.inf(f64)));
        try testing.expectError(error.NumericOverflow, subject.tryUpdate(-7e307));
        try testing.expectEqual(previous, subject.state());
        try testing.expectEqual(count, subject.samplesSeen());
        try testing.expectEqual(output_value, subject.output());
        try testing.expectEqual(control.update(0), subject.update(0));
        subject.reset();
        control.reset();
    }
}

test "HilbertTransformerIndicator zero stream and invalid periods" {
    for ([_]bool{ true, false }) |smooth_imaginary| {
        var subject = try HilbertTransformerIndicator.init(.{ .smooth_imaginary = smooth_imaginary });
        for (0..subject.warmupBars()) |_| try expectResult(subject.update(0), unavailable_output);
        try expectResult(subject.update(0), .{ .real = 0, .imaginary = 0 });
    }
    for ([_]f64{ 1.9, math.nan(f64), math.inf(f64) }) |period| {
        try testing.expectError(error.InvalidHighpassPeriod, HilbertTransformerIndicator.init(.{ .highpass_period = period }));
        try testing.expectError(error.InvalidSmoothingPeriod, HilbertTransformerIndicator.init(.{ .smoothing_period = period }));
        try testing.expectError(error.InvalidQuadraturePeriod, HilbertTransformerIndicator.init(.{ .quadrature_period = period, .smooth_imaginary = false }));
    }
    try testing.expectError(error.UnresolvableCoefficients, HilbertTransformerIndicator.init(.{ .highpass_period = 1e300 }));
    try testing.expectError(error.UnresolvableCoefficients, HilbertTransformerIndicator.init(.{ .smoothing_period = 1e300 }));
    try testing.expectError(error.UnresolvableCoefficients, HilbertTransformerIndicator.init(.{ .quadrature_period = 1e300, .smooth_imaginary = false }));
}

test "HilbertTransformerIndicator entity routing" {
    const time: i64 = 12345;
    const input = data.testInput();
    const high = data.testHigh();
    const low = data.testLow();
    const open = data.testOpen();
    const real_series = data.expectedHP48_LP20_QP10_SI1_REAL();
    const imaginary_series = data.expectedHP48_LP20_QP10_SI1_IMAGINARY();
    for ([_]bool{ false, true }) |custom| {
        const params = HilbertTransformerIndicatorParams{
            .bar_component = if (custom) .high else null,
            .quote_component = if (custom) .bid else null,
            .trade_component = if (custom) .volume else null,
        };
        var scalar = try HilbertTransformerIndicator.init(params);
        var bar = try HilbertTransformerIndicator.init(params);
        var quote = try HilbertTransformerIndicator.init(params);
        var trade = try HilbertTransformerIndicator.init(params);
        for (input[0..10], 0..) |sample, i| {
            const outputs = [_]OutputArray{
                scalar.updateScalar(&.{ .time = time, .value = sample }),
                bar.updateBar(&.{
                    .time = time,
                    .open = open[i],
                    .high = if (custom) sample else high[i],
                    .low = low[i],
                    .close = if (custom) sample - 1 else sample,
                    .volume = 100,
                }),
                quote.updateQuote(&.{
                    .time = time,
                    .bid_price = if (custom) sample else sample - 1,
                    .ask_price = if (custom) sample + 2 else sample + 1,
                    .bid_size = 100,
                    .ask_size = 100,
                }),
                trade.updateTrade(&.{
                    .time = time,
                    .price = if (custom) sample + 1 else sample,
                    .volume = if (custom) sample else sample + 1,
                }),
            };
            for (outputs) |output_value| {
                try testing.expectEqual(@as(usize, 2), output_value.len);
                for (output_value.slice(), [_]f64{ real_series[i], imaginary_series[i] }) |value, expected| {
                    try testing.expect(value == .scalar);
                    try testing.expectEqual(time, value.scalar.time);
                    try expectValue(value.scalar.value, expected);
                }
            }
            for ([_]*const HilbertTransformerIndicator{ &scalar, &bar, &quote, &trade }) |subject| {
                try testing.expectEqual(i + 1, subject.samplesSeen());
            }
        }
    }
}

test "HilbertTransformerIndicator metadata, output kinds, and mnemonic suffixes" {
    const descriptor = @import("../../core/descriptor.zig").descriptorOf(.hilbert_transformer_indicator).?;
    try testing.expectEqual(.bounded_oscillator, descriptor.outputs[0].role);
    try testing.expectEqual(.oscillator, descriptor.outputs[1].role);
    for (descriptor.outputs) |item| try testing.expectEqual(.own, item.pane);
    const arguments = [_][]const u8{
        "(48, 20, 10, true)",    "(48, 20, 10, true, h)",    "(48, 20, 10, true, b)",    "(48, 20, 10, true, h, b)",
        "(48, 20, 10, true, v)", "(48, 20, 10, true, h, v)", "(48, 20, 10, true, b, v)", "(48, 20, 10, true, h, b, v)",
    };
    for (arguments, 0..) |argument, mask| {
        const subject = try HilbertTransformerIndicator.init(.{
            .bar_component = if (mask & 1 != 0) .high else null,
            .quote_component = if (mask & 2 != 0) .bid else null,
            .trade_component = if (mask & 4 != 0) .volume else null,
        });
        var metadata: Metadata = undefined;
        subject.getMetadata(&metadata);
        try testing.expectEqual(.hilbert_transformer_indicator, metadata.identifier);
        try testing.expectEqual(@as(usize, 2), metadata.outputs_len);
        try testing.expectEqualStrings("hti", metadata.mnemonic[0.."hti".len]);
        try testing.expectEqualStrings(argument, metadata.mnemonic["hti".len..]);
        try testing.expect(std.mem.startsWith(u8, metadata.description, name));
        for (metadata.outputs_buf[0..metadata.outputs_len], [_]HilbertTransformerIndicatorOutput{ .real, .imaginary }) |item, kind| {
            try testing.expectEqual(@as(i32, @backingInt(kind)), item.kind);
            try testing.expectEqual(.scalar, item.shape);
            var storage: [64]u8 = undefined;
            const label = try std.fmt.bufPrint(&storage, "hti-{s}{s}", .{ @tagName(kind), argument });
            try testing.expectEqualStrings(label, item.mnemonic);
        }
    }
}

test "HilbertTransformerIndicator retains long mnemonics after copying" {
    const original = try HilbertTransformerIndicator.init(.{
        .highpass_period = 48.12345678901234,
        .smoothing_period = 20.12345678901234,
        .quadrature_period = 10.12345678901234,
        .bar_component = .average,
        .quote_component = .weighted,
        .trade_component = .volume,
    });
    const copy = original;
    var metadata: Metadata = undefined;
    copy.getMetadata(&metadata);
    const arguments = "(48.12345678901234, 20.12345678901234, 10.12345678901234, true, ohlc/4, (bbs+aas)/(bs+as), v)";
    try testing.expectEqualStrings("hti" ++ arguments, metadata.mnemonic);
    try testing.expectEqualStrings("hti-real" ++ arguments, metadata.outputs_buf[0].mnemonic);
    try testing.expectEqualStrings("hti-imaginary" ++ arguments, metadata.outputs_buf[1].mnemonic);
}
