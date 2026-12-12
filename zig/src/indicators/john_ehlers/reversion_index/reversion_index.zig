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
const band_mod = @import("../../core/outputs/band.zig");
const build_metadata_mod = @import("../../core/build_metadata.zig");
const component_triple_mnemonic_mod = @import("../../core/component_triple_mnemonic.zig");
const descriptor_mod = @import("../../core/descriptor.zig");
const identifier_mod = @import("../../core/identifier.zig");
const indicator_mod = @import("../../core/indicator.zig");
const input_requirement_mod = @import("../../core/input_requirement.zig");
const metadata_mod = @import("../../core/metadata.zig");
const shape_mod = @import("../../core/outputs/shape.zig");
const pane_mod = @import("../../core/pane.zig");
const role_mod = @import("../../core/role.zig");
const volume_usage_mod = @import("../../core/volume_usage.zig");

const Band = band_mod.Band;
const OutputArray = indicator_mod.OutputArray;
const Metadata = metadata_mod.Metadata;

pub const default_length: i32 = 20;
pub const default_smooth_period: f64 = 8.0;
pub const default_trigger_period: f64 = 4.0;

const min_length: i32 = 1;
const article_sqrt_two: f64 = 1.414;
const article_pi_literal: f64 = 3.14159;
const deg_to_rad: f64 = math.pi / 180.0;
const mnemonic_buffer_size: usize = 128;
const description_buffer_size: usize = 192;

/// Output kinds for Ehlers' Reversion Index (REVI) indicator.
pub const ReversionIndexOutput = enum(u8) {
    ratio = 1,
    smooth = 2,
    trigger = 3,
    band = 4,

    pub fn asStr(self: ReversionIndexOutput) []const u8 {
        return switch (self) {
            .ratio => "ratio",
            .smooth => "smooth",
            .trigger => "trigger",
            .band => "band",
        };
    }
};

pub const Output = ReversionIndexOutput;

/// Parameters to create an instance of Ehlers' Reversion Index (REVI) indicator.
pub const ReversionIndexParams = struct {
    length: i32 = default_length,
    smooth_period: f64 = default_smooth_period,
    trigger_period: f64 = default_trigger_period,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = ReversionIndexParams;

pub fn defaultParams() ReversionIndexParams {
    return .{};
}

pub const Error = error{
    InvalidLength,
    InvalidSmoothPeriod,
    InvalidTriggerPeriod,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
    OutOfMemory,
};

fn formatNumber(buffer: []u8, number: f64) Error![]const u8 {
    const normalized = if (number == 0.0) 0.0 else number;
    const magnitude = @abs(normalized);
    if (normalized != 0.0 and (magnitude < 1e-4 or magnitude >= 1e15)) {
        return std.fmt.bufPrint(buffer, "{e}", .{normalized}) catch return error.MnemonicTooLong;
    }
    return std.fmt.bufPrint(buffer, "{d}", .{normalized}) catch return error.MnemonicTooLong;
}

fn formatMnemonicInternal(
    buffer: []u8,
    prefix: []const u8,
    params: ReversionIndexParams,
) Error![]const u8 {
    const bar_comp = params.bar_component orelse bar_component.default_bar_component;
    const quote_comp = params.quote_component orelse quote_component.default_quote_component;
    const trade_comp = params.trade_component orelse trade_component.default_trade_component;

    var triple_storage: [64]u8 = undefined;
    const comp_suffix = component_triple_mnemonic_mod.componentTripleMnemonic(
        &triple_storage,
        bar_comp,
        quote_comp,
        trade_comp,
    );

    var smooth_buf: [48]u8 = undefined;
    const smooth_text = try formatNumber(&smooth_buf, params.smooth_period);
    var trigger_buf: [48]u8 = undefined;
    const trigger_text = try formatNumber(&trigger_buf, params.trigger_period);

    return std.fmt.bufPrint(buffer, "{s}({d}, {s}, {s}{s})", .{
        prefix,
        params.length,
        smooth_text,
        trigger_text,
        comp_suffix,
    }) catch return error.MnemonicTooLong;
}

/// Builds the primary ratio mnemonic into `buffer`.
pub fn mnemonic(buffer: []u8, params: ReversionIndexParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "revi", params);
}

/// Builds the primary SuperSmoother mnemonic into `buffer`.
pub fn smoothMnemonic(buffer: []u8, params: ReversionIndexParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "revi-smooth", params);
}

/// Builds the faster trigger SuperSmoother mnemonic into `buffer`.
pub fn triggerMnemonic(buffer: []u8, params: ReversionIndexParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "revi-trigger", params);
}

/// Builds the composite (Smooth, Trigger) band mnemonic into `buffer`.
pub fn bandMnemonic(buffer: []u8, params: ReversionIndexParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "revi-band", params);
}

const SmootherCoefficients = struct {
    coeff_a0: f64,
    coeff_c1: f64,
    coeff_c2: f64,
};

fn superSmootherCoefficients(period: f64) SmootherCoefficients {
    const pole_radius = @exp((-article_sqrt_two * article_pi_literal) / period);
    const coeff_c1 = if (pole_radius == 0.0)
        0.0
    else blk: {
        const angle = ((article_sqrt_two * 180.0) / period) * deg_to_rad;
        break :blk (2.0 * pole_radius) * @cos(angle);
    };
    const coeff_c2 = pole_radius * pole_radius;
    const coeff_a0 = (1.0 - coeff_c1 + coeff_c2) / 2.0;
    return .{
        .coeff_a0 = coeff_a0,
        .coeff_c1 = coeff_c1,
        .coeff_c2 = coeff_c2,
    };
}

const SuperSmoother = struct {
    coeff_a0: f64,
    coeff_c1: f64,
    coeff_c2: f64,
    valid_bars: usize = 0,
    previous_input: f64 = 0.0,
    previous_output_1: f64 = 0.0,
    previous_output_2: f64 = 0.0,

    fn init(period: f64) SuperSmoother {
        const coeffs = superSmootherCoefficients(period);
        return .{
            .coeff_a0 = coeffs.coeff_a0,
            .coeff_c1 = coeffs.coeff_c1,
            .coeff_c2 = coeffs.coeff_c2,
        };
    }

    fn reset(self: *SuperSmoother) void {
        self.valid_bars = 0;
        self.previous_input = 0.0;
        self.previous_output_1 = 0.0;
        self.previous_output_2 = 0.0;
    }

    fn preview(self: *const SuperSmoother, value: f64) f64 {
        if (self.valid_bars + 1 < 4) {
            return value;
        }
        return (self.coeff_a0 * (value + self.previous_input) +
            self.coeff_c1 * self.previous_output_1) -
            self.coeff_c2 * self.previous_output_2;
    }

    fn commit(self: *SuperSmoother, value: f64, output_value: f64) void {
        self.valid_bars += 1;
        self.previous_input = value;
        self.previous_output_2 = self.previous_output_1;
        self.previous_output_1 = output_value;
    }
};

/// Three scalar outputs emitted per sample by `ReversionIndex`.
pub const ReversionIndexResult = struct {
    ratio: f64,
    smooth: f64,
    trigger: f64,
};

/// Immutable snapshot of committed internal `ReversionIndex` state.
pub const ReversionIndexState = struct {
    accepted_samples: usize,
    window_count: usize,
    retained_ratio: f64,
    smooth_valid_bars: usize,
    trigger_valid_bars: usize,
};

pub const ResolvedParams = struct {
    length: usize,
    smooth_period: f64,
    trigger_period: f64,
};

fn unavailableOutput() ReversionIndexResult {
    const nan_value = math.nan(f64);
    return .{
        .ratio = nan_value,
        .smooth = nan_value,
        .trigger = nan_value,
    };
}

/// John F. Ehlers' Reversion Index (REVI, TASC January 2026) streaming indicator.
pub const ReversionIndex = struct {
    allocator: std.mem.Allocator,
    resolved: ResolvedParams,
    smooth_smoother: SuperSmoother,
    trigger_smoother: SuperSmoother,
    prices: []f64,
    next_slot: usize = 0,
    count: usize = 0,
    samples_seen: usize = 0,
    retained_ratio: f64 = 0.0,
    last_output: ReversionIndexResult,

    bar_func: bar_component.BarFunc,
    quote_func: quote_component.QuoteFunc,
    trade_func: trade_component.TradeFunc,

    mnemonic_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [description_buffer_size]u8 = undefined,
    description_len: usize = 0,
    mnemonic_smooth_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_smooth_len: usize = 0,
    description_smooth_storage: [description_buffer_size]u8 = undefined,
    description_smooth_len: usize = 0,
    mnemonic_trigger_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_trigger_len: usize = 0,
    description_trigger_storage: [description_buffer_size]u8 = undefined,
    description_trigger_len: usize = 0,
    mnemonic_band_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_band_len: usize = 0,
    description_band_storage: [description_buffer_size]u8 = undefined,
    description_band_len: usize = 0,

    pub fn init(
        allocator: std.mem.Allocator,
        params: ReversionIndexParams,
    ) Error!ReversionIndex {
        if (params.length < min_length) {
            return error.InvalidLength;
        }
        if (!math.isFinite(params.smooth_period) or params.smooth_period <= 0.0) {
            return error.InvalidSmoothPeriod;
        }
        if (!math.isFinite(params.trigger_period) or params.trigger_period <= 0.0) {
            return error.InvalidTriggerPeriod;
        }

        const length_usize: usize = @intCast(params.length);
        const capacity = std.math.add(usize, length_usize, 1) catch return error.InvalidLength;

        const bar_comp = params.bar_component orelse bar_component.default_bar_component;
        const quote_comp = params.quote_component orelse quote_component.default_quote_component;
        const trade_comp = params.trade_component orelse trade_component.default_trade_component;

        var mnemonic_storage: [mnemonic_buffer_size]u8 = undefined;
        const primary_mnemonic = try mnemonic(&mnemonic_storage, params);
        var description_storage: [description_buffer_size]u8 = undefined;
        const primary_description = std.fmt.bufPrint(
            &description_storage,
            "Reversion Index {s}",
            .{primary_mnemonic},
        ) catch return error.MnemonicTooLong;

        var mnemonic_smooth_storage: [mnemonic_buffer_size]u8 = undefined;
        const smooth_mnemonic_text = try smoothMnemonic(&mnemonic_smooth_storage, params);
        var description_smooth_storage: [description_buffer_size]u8 = undefined;
        const smooth_description = std.fmt.bufPrint(
            &description_smooth_storage,
            "Reversion Index smooth {s}",
            .{smooth_mnemonic_text},
        ) catch return error.MnemonicTooLong;

        var mnemonic_trigger_storage: [mnemonic_buffer_size]u8 = undefined;
        const trigger_mnemonic_text = try triggerMnemonic(&mnemonic_trigger_storage, params);
        var description_trigger_storage: [description_buffer_size]u8 = undefined;
        const trigger_description = std.fmt.bufPrint(
            &description_trigger_storage,
            "Reversion Index trigger {s}",
            .{trigger_mnemonic_text},
        ) catch return error.MnemonicTooLong;

        var mnemonic_band_storage: [mnemonic_buffer_size]u8 = undefined;
        const band_mnemonic_text = try bandMnemonic(&mnemonic_band_storage, params);
        var description_band_storage: [description_buffer_size]u8 = undefined;
        const band_description = std.fmt.bufPrint(
            &description_band_storage,
            "Reversion Index band {s}",
            .{band_mnemonic_text},
        ) catch return error.MnemonicTooLong;

        const prices = allocator.alloc(f64, capacity) catch return error.OutOfMemory;
        @memset(prices, 0.0);

        return .{
            .allocator = allocator,
            .resolved = .{
                .length = length_usize,
                .smooth_period = params.smooth_period,
                .trigger_period = params.trigger_period,
            },
            .smooth_smoother = SuperSmoother.init(params.smooth_period),
            .trigger_smoother = SuperSmoother.init(params.trigger_period),
            .prices = prices,
            .last_output = unavailableOutput(),
            .bar_func = bar_component.componentValue(bar_comp),
            .quote_func = quote_component.componentValue(quote_comp),
            .trade_func = trade_component.componentValue(trade_comp),
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = primary_mnemonic.len,
            .description_storage = description_storage,
            .description_len = primary_description.len,
            .mnemonic_smooth_storage = mnemonic_smooth_storage,
            .mnemonic_smooth_len = smooth_mnemonic_text.len,
            .description_smooth_storage = description_smooth_storage,
            .description_smooth_len = smooth_description.len,
            .mnemonic_trigger_storage = mnemonic_trigger_storage,
            .mnemonic_trigger_len = trigger_mnemonic_text.len,
            .description_trigger_storage = description_trigger_storage,
            .description_trigger_len = trigger_description.len,
            .mnemonic_band_storage = mnemonic_band_storage,
            .mnemonic_band_len = band_mnemonic_text.len,
            .description_band_storage = description_band_storage,
            .description_band_len = band_description.len,
        };
    }

    pub fn initDefault(allocator: std.mem.Allocator) Error!ReversionIndex {
        return init(allocator, defaultParams());
    }

    pub fn deinit(self: *ReversionIndex) void {
        self.allocator.free(self.prices);
    }

    pub fn fixSlices(self: *ReversionIndex) void {
        _ = self;
    }

    pub fn reset(self: *ReversionIndex) void {
        self.smooth_smoother.reset();
        self.trigger_smoother.reset();
        @memset(self.prices, 0.0);
        self.next_slot = 0;
        self.count = 0;
        self.samples_seen = 0;
        self.retained_ratio = 0.0;
        self.last_output = unavailableOutput();
    }

    pub fn mnemonicText(self: *const ReversionIndex) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    pub fn descriptionText(self: *const ReversionIndex) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn parameters(self: *const ReversionIndex) ResolvedParams {
        return self.resolved;
    }

    pub fn length(self: *const ReversionIndex) usize {
        return self.resolved.length;
    }

    pub fn smoothPeriod(self: *const ReversionIndex) f64 {
        return self.resolved.smooth_period;
    }

    pub fn triggerPeriod(self: *const ReversionIndex) f64 {
        return self.resolved.trigger_period;
    }

    pub fn warmupBars(self: *const ReversionIndex) usize {
        return self.resolved.length;
    }

    pub fn samplesSeen(self: *const ReversionIndex) usize {
        return self.samples_seen;
    }

    pub fn ratio(self: *const ReversionIndex) f64 {
        return self.last_output.ratio;
    }

    pub fn smooth(self: *const ReversionIndex) f64 {
        return self.last_output.smooth;
    }

    pub fn trigger(self: *const ReversionIndex) f64 {
        return self.last_output.trigger;
    }

    pub fn output(self: *const ReversionIndex) ReversionIndexResult {
        return self.last_output;
    }

    pub fn state(self: *const ReversionIndex) ReversionIndexState {
        return .{
            .accepted_samples = self.samples_seen,
            .window_count = self.count,
            .retained_ratio = self.retained_ratio,
            .smooth_valid_bars = self.smooth_smoother.valid_bars,
            .trigger_valid_bars = self.trigger_smoother.valid_bars,
        };
    }

    pub fn isPrimed(self: *const ReversionIndex) bool {
        return self.count >= self.prices.len;
    }

    pub fn getMetadata(self: *const ReversionIndex, out: *Metadata) void {
        const primary_mnemonic = self.mnemonicText();
        const primary_description = self.descriptionText();
        const texts = [_]build_metadata_mod.OutputText{
            .{ .mnemonic = primary_mnemonic, .description = primary_description },
            .{
                .mnemonic = self.mnemonic_smooth_storage[0..self.mnemonic_smooth_len],
                .description = self.description_smooth_storage[0..self.description_smooth_len],
            },
            .{
                .mnemonic = self.mnemonic_trigger_storage[0..self.mnemonic_trigger_len],
                .description = self.description_trigger_storage[0..self.description_trigger_len],
            },
            .{
                .mnemonic = self.mnemonic_band_storage[0..self.mnemonic_band_len],
                .description = self.description_band_storage[0..self.description_band_len],
            },
        };
        build_metadata_mod.buildMetadata(
            out,
            .reversion_index,
            primary_mnemonic,
            primary_description,
            &texts,
        );
    }

    pub fn tryUpdate(self: *ReversionIndex, sample: f64) Error!ReversionIndexResult {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        if (math.isNan(sample)) {
            return unavailableOutput();
        }

        const capacity = self.prices.len;
        const slot = self.next_slot;

        if (self.count < self.resolved.length) {
            self.prices[slot] = sample;
            self.next_slot = (slot + 1) % capacity;
            self.count += 1;
            self.samples_seen += 1;
            const unprimed = unavailableOutput();
            self.last_output = unprimed;
            return unprimed;
        }

        var delta_sum: f64 = 0.0;
        var abs_delta_sum: f64 = 0.0;
        var offset: usize = 0;
        while (offset < self.resolved.length) : (offset += 1) {
            const current = if (offset == 0)
                sample
            else
                self.prices[(slot + capacity - offset) % capacity];
            const previous = self.prices[(slot + capacity - offset - 1) % capacity];

            // Preserve exact published parenthesization: (delta_sum + current) - previous.
            delta_sum = (delta_sum + current) - previous;
            abs_delta_sum = abs_delta_sum + @abs(current - previous);
        }

        if (!math.isFinite(delta_sum) or !math.isFinite(abs_delta_sum)) {
            return error.NumericOverflow;
        }

        const next_ratio = if (abs_delta_sum != 0.0)
            delta_sum / abs_delta_sum
        else
            self.retained_ratio;
        if (!math.isFinite(next_ratio)) {
            return error.NumericOverflow;
        }

        const smooth_value = self.smooth_smoother.preview(next_ratio);
        const trigger_value = self.trigger_smoother.preview(next_ratio);
        if (!math.isFinite(smooth_value) or !math.isFinite(trigger_value)) {
            return error.NumericOverflow;
        }

        self.prices[slot] = sample;
        self.next_slot = (slot + 1) % capacity;
        self.count = capacity;
        self.samples_seen += 1;
        self.retained_ratio = next_ratio;
        self.smooth_smoother.commit(next_ratio, smooth_value);
        self.trigger_smoother.commit(next_ratio, trigger_value);

        const computed = ReversionIndexResult{
            .ratio = next_ratio,
            .smooth = smooth_value,
            .trigger = trigger_value,
        };
        self.last_output = computed;
        return computed;
    }

    pub fn update(self: *ReversionIndex, sample: f64) ReversionIndexResult {
        return self.tryUpdate(sample) catch @panic("ReversionIndex.update failed");
    }

    pub const updateSample = update;

    fn wrapEntity(time: i64, computed: ReversionIndexResult) OutputArray {
        var arr = OutputArray{};
        arr.append(.{ .scalar = .{ .time = time, .value = computed.ratio } });
        arr.append(.{ .scalar = .{ .time = time, .value = computed.smooth } });
        arr.append(.{ .scalar = .{ .time = time, .value = computed.trigger } });
        if (math.isNan(computed.smooth) or math.isNan(computed.trigger)) {
            arr.append(.{ .band = Band.empty(time) });
        } else {
            arr.append(.{ .band = Band.new(time, computed.smooth, computed.trigger) });
        }
        return arr;
    }

    pub fn updateScalar(self: *ReversionIndex, sample: *const Scalar) OutputArray {
        return wrapEntity(sample.time, self.update(sample.value));
    }

    pub fn updateBar(self: *ReversionIndex, sample: *const Bar) OutputArray {
        return wrapEntity(sample.time, self.update(self.bar_func(sample.*)));
    }

    pub fn updateQuote(self: *ReversionIndex, sample: *const Quote) OutputArray {
        return wrapEntity(sample.time, self.update(self.quote_func(sample.*)));
    }

    pub fn updateTrade(self: *ReversionIndex, sample: *const Trade) OutputArray {
        return wrapEntity(sample.time, self.update(self.trade_func(sample.*)));
    }

    pub fn indicator(self: *ReversionIndex) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(ReversionIndex);
};

const testing = std.testing;
const testdata = @import("testdata.zig");

const epsilon: f64 = 1e-13;

fn expectCloseOrNan(actual: f64, expected: f64) !void {
    if (math.isNan(expected)) {
        try testing.expect(math.isNan(actual));
        return;
    }
    try testing.expect(!math.isNan(actual));
    try testing.expectApproxEqAbs(expected, actual, epsilon);
}

test "reversion index reference grid parity" {
    const allocator = testing.allocator;
    const closes = testdata.testInput();
    const opens = testdata.testOpen();
    const highs = testdata.testHigh();
    const lows = testdata.testLow();
    try testing.expectEqual(@as(usize, 252), closes.len);
    try testing.expectEqual(@as(usize, 252), opens.len);
    try testing.expectEqual(@as(usize, 252), highs.len);
    try testing.expectEqual(@as(usize, 252), lows.len);

    const Case = struct {
        length: i32,
        smooth_period: f64,
        trigger_period: f64,
        ratio: [252]f64,
        smooth: [252]f64,
        trigger: [252]f64,
    };

    const cases = [_]Case{
        .{ .length = 20, .smooth_period = 8, .trigger_period = 4, .ratio = testdata.expectedL20_S8_T4_RATIO(), .smooth = testdata.expectedL20_S8_T4_SMOOTH(), .trigger = testdata.expectedL20_S8_T4_TRIGGER() },
        .{ .length = 10, .smooth_period = 8, .trigger_period = 4, .ratio = testdata.expectedL10_S8_T4_RATIO(), .smooth = testdata.expectedL10_S8_T4_SMOOTH(), .trigger = testdata.expectedL10_S8_T4_TRIGGER() },
        .{ .length = 1, .smooth_period = 8, .trigger_period = 4, .ratio = testdata.expectedL1_S8_T4_RATIO(), .smooth = testdata.expectedL1_S8_T4_SMOOTH(), .trigger = testdata.expectedL1_S8_T4_TRIGGER() },
        .{ .length = 2, .smooth_period = 8, .trigger_period = 4, .ratio = testdata.expectedL2_S8_T4_RATIO(), .smooth = testdata.expectedL2_S8_T4_SMOOTH(), .trigger = testdata.expectedL2_S8_T4_TRIGGER() },
        .{ .length = 5, .smooth_period = 8, .trigger_period = 4, .ratio = testdata.expectedL5_S8_T4_RATIO(), .smooth = testdata.expectedL5_S8_T4_SMOOTH(), .trigger = testdata.expectedL5_S8_T4_TRIGGER() },
        .{ .length = 14, .smooth_period = 8, .trigger_period = 4, .ratio = testdata.expectedL14_S8_T4_RATIO(), .smooth = testdata.expectedL14_S8_T4_SMOOTH(), .trigger = testdata.expectedL14_S8_T4_TRIGGER() },
        .{ .length = 40, .smooth_period = 8, .trigger_period = 4, .ratio = testdata.expectedL40_S8_T4_RATIO(), .smooth = testdata.expectedL40_S8_T4_SMOOTH(), .trigger = testdata.expectedL40_S8_T4_TRIGGER() },
        .{ .length = 251, .smooth_period = 8, .trigger_period = 4, .ratio = testdata.expectedL251_S8_T4_RATIO(), .smooth = testdata.expectedL251_S8_T4_SMOOTH(), .trigger = testdata.expectedL251_S8_T4_TRIGGER() },
        .{ .length = 252, .smooth_period = 8, .trigger_period = 4, .ratio = testdata.expectedL252_S8_T4_RATIO(), .smooth = testdata.expectedL252_S8_T4_SMOOTH(), .trigger = testdata.expectedL252_S8_T4_TRIGGER() },
        .{ .length = 10, .smooth_period = 4, .trigger_period = 2, .ratio = testdata.expectedL10_S4_T2_RATIO(), .smooth = testdata.expectedL10_S4_T2_SMOOTH(), .trigger = testdata.expectedL10_S4_T2_TRIGGER() },
        .{ .length = 10, .smooth_period = 12, .trigger_period = 6, .ratio = testdata.expectedL10_S12_T6_RATIO(), .smooth = testdata.expectedL10_S12_T6_SMOOTH(), .trigger = testdata.expectedL10_S12_T6_TRIGGER() },
        .{ .length = 10, .smooth_period = 16, .trigger_period = 8, .ratio = testdata.expectedL10_S16_T8_RATIO(), .smooth = testdata.expectedL10_S16_T8_SMOOTH(), .trigger = testdata.expectedL10_S16_T8_TRIGGER() },
        .{ .length = 20, .smooth_period = 16, .trigger_period = 8, .ratio = testdata.expectedL20_S16_T8_RATIO(), .smooth = testdata.expectedL20_S16_T8_SMOOTH(), .trigger = testdata.expectedL20_S16_T8_TRIGGER() },
        .{ .length = 10, .smooth_period = 8, .trigger_period = 8, .ratio = testdata.expectedL10_S8_T8_RATIO(), .smooth = testdata.expectedL10_S8_T8_SMOOTH(), .trigger = testdata.expectedL10_S8_T8_TRIGGER() },
        .{ .length = 10, .smooth_period = 4, .trigger_period = 8, .ratio = testdata.expectedL10_S4_T8_RATIO(), .smooth = testdata.expectedL10_S4_T8_SMOOTH(), .trigger = testdata.expectedL10_S4_T8_TRIGGER() },
        .{ .length = 10, .smooth_period = 8.5, .trigger_period = 4.5, .ratio = testdata.expectedL10_S8_5_T4_5_RATIO(), .smooth = testdata.expectedL10_S8_5_T4_5_SMOOTH(), .trigger = testdata.expectedL10_S8_5_T4_5_TRIGGER() },
    };

    for (cases) |tc| {
        var ind = try ReversionIndex.init(allocator, .{
            .length = tc.length,
            .smooth_period = tc.smooth_period,
            .trigger_period = tc.trigger_period,
        });
        defer ind.deinit();

        const warm: usize = @intCast(tc.length);
        try testing.expectEqual(warm, ind.warmupBars());

        for (closes, 0..) |price, index| {
            const result = ind.update(price);
            try expectCloseOrNan(result.ratio, tc.ratio[index]);
            try expectCloseOrNan(result.smooth, tc.smooth[index]);
            try expectCloseOrNan(result.trigger, tc.trigger[index]);
            try testing.expectEqual(index >= warm, ind.isPrimed());
        }
    }
}

test "reversion index metadata descriptor and mnemonics" {
    const allocator = testing.allocator;
    var ind = try ReversionIndex.initDefault(allocator);
    defer ind.deinit();

    var meta: Metadata = undefined;
    ind.getMetadata(&meta);
    try testing.expectEqual(identifier_mod.Identifier.reversion_index, meta.identifier);
    try testing.expectEqualStrings("revi(20, 8, 4)", meta.mnemonic);
    try testing.expectEqualStrings("Reversion Index revi(20, 8, 4)", meta.description);
    try testing.expectEqual(@as(usize, 4), meta.outputs_len);
    try testing.expectEqualStrings("revi(20, 8, 4)", meta.outputs_buf[0].mnemonic);
    try testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[0].shape);
    try testing.expectEqualStrings("revi-smooth(20, 8, 4)", meta.outputs_buf[1].mnemonic);
    try testing.expectEqualStrings("revi-trigger(20, 8, 4)", meta.outputs_buf[2].mnemonic);
    try testing.expectEqualStrings("revi-band(20, 8, 4)", meta.outputs_buf[3].mnemonic);
    try testing.expectEqual(shape_mod.Shape.band, meta.outputs_buf[3].shape);

    const desc = descriptor_mod.descriptorOf(.reversion_index).?;
    try testing.expectEqualStrings("John Ehlers", desc.family);
    try testing.expectEqual(adaptivity_mod.Adaptivity.static_, desc.adaptivity);
    try testing.expectEqual(input_requirement_mod.InputRequirement.scalar_input, desc.input_requirement);
    try testing.expectEqual(volume_usage_mod.VolumeUsage.no_volume, desc.volume_usage);
    try testing.expectEqual(role_mod.Role.bounded_oscillator, desc.outputs[0].role);
    try testing.expectEqual(pane_mod.Pane.own, desc.outputs[0].pane);
    try testing.expectEqual(role_mod.Role.oscillator, desc.outputs[1].role);
    try testing.expectEqual(role_mod.Role.signal, desc.outputs[2].role);
    try testing.expectEqual(role_mod.Role.envelope, desc.outputs[3].role);

    var buffer: [128]u8 = undefined;
    try testing.expectEqualStrings("revi(20, 8, 4)", try mnemonic(&buffer, .{}));
    try testing.expectEqualStrings("revi(20, 8, 4)", try mnemonic(&buffer, .{
        .bar_component = .close,
        .quote_component = .mid,
        .trade_component = .price,
    }));
    try testing.expectEqualStrings("revi(20, 8, 4, hl/2)", try mnemonic(&buffer, .{ .bar_component = .median }));
    try testing.expectEqualStrings("revi(20, 8, 4, b)", try mnemonic(&buffer, .{ .quote_component = .bid }));
    try testing.expectEqualStrings("revi(20, 8, 4, v)", try mnemonic(&buffer, .{ .trade_component = .volume }));
    try testing.expectEqualStrings("revi(20, 8, 4, hl/2, b)", try mnemonic(&buffer, .{
        .bar_component = .median,
        .quote_component = .bid,
    }));
    try testing.expectEqualStrings("revi(20, 8, 4, hl/2, v)", try mnemonic(&buffer, .{
        .bar_component = .median,
        .trade_component = .volume,
    }));
    try testing.expectEqualStrings("revi(20, 8, 4, b, v)", try mnemonic(&buffer, .{
        .quote_component = .bid,
        .trade_component = .volume,
    }));
    try testing.expectEqualStrings("revi(20, 8, 4, hl/2, b, v)", try mnemonic(&buffer, .{
        .bar_component = .median,
        .quote_component = .bid,
        .trade_component = .volume,
    }));
}

test "reversion index literal expression order retained ratio subnormal nan overflow and entities" {
    const allocator = testing.allocator;

    var order_ind = try ReversionIndex.init(allocator, .{ .length = 2 });
    defer order_ind.deinit();
    _ = order_ind.update(1e16);
    _ = order_ind.update(1.0);
    const order_res = order_ind.update(2.0);
    try testing.expectEqual(@as(f64, -0.9999999999999998), order_res.ratio);

    for ([_]f64{ -1.0, 1.0 }) |dir| {
        var retainer = try ReversionIndex.init(allocator, .{ .length = 1 });
        defer retainer.deinit();
        _ = retainer.update(10.0);
        try testing.expectEqual(dir, retainer.update(10.0 + dir).ratio);
        for (0..8) |_| {
            try testing.expectEqual(dir, retainer.update(10.0 + dir).ratio);
        }
    }

    var tiny = try ReversionIndex.init(allocator, .{
        .length = 1,
        .smooth_period = 5e-324,
        .trigger_period = 5e-324,
    });
    defer tiny.deinit();
    for ([_]f64{ 1.0, 2.0, 3.0, 1.0 }) |v| _ = tiny.update(v);
    const tiny_last = tiny.update(4.0);
    try testing.expectEqual(@as(f64, 1.0), tiny_last.ratio);
    try testing.expectEqual(@as(f64, 0.0), tiny_last.smooth);
    try testing.expectEqual(@as(f64, 0.0), tiny_last.trigger);

    try testing.expectError(error.InvalidLength, ReversionIndex.init(allocator, .{ .length = 0 }));
    try testing.expectError(error.InvalidSmoothPeriod, ReversionIndex.init(allocator, .{ .smooth_period = 0.0 }));
    try testing.expectError(error.InvalidTriggerPeriod, ReversionIndex.init(allocator, .{ .trigger_period = -1.0 }));

    const closes = testdata.testInput();
    var a = try ReversionIndex.initDefault(allocator);
    defer a.deinit();
    var b = try ReversionIndex.initDefault(allocator);
    defer b.deinit();
    for (closes[0..40], 0..) |price, index| {
        if (index == 0 or index == 5 or index == 20 or index == 25) {
            const nan_res = a.update(math.nan(f64));
            try testing.expect(math.isNan(nan_res.ratio));
        }
        try testing.expectError(error.InvalidSample, a.tryUpdate(math.inf(f64)));
        const ra = a.update(price);
        const rb = b.update(price);
        try expectCloseOrNan(ra.smooth, rb.smooth);
    }

    var overflow_ind = try ReversionIndex.init(allocator, .{ .length = 1 });
    defer overflow_ind.deinit();
    _ = overflow_ind.update(1e308);
    const before = overflow_ind.state();
    try testing.expectError(error.NumericOverflow, overflow_ind.tryUpdate(-1e308));
    try testing.expectEqual(before, overflow_ind.state());

    a.reset();
    try testing.expect(!a.isPrimed());
    try testing.expectEqual(@as(usize, 0), a.samplesSeen());

    const opens = testdata.testOpen();
    const highs = testdata.testHigh();
    const lows = testdata.testLow();
    var entity_ind = try ReversionIndex.init(allocator, .{
        .length = 5,
        .bar_component = .median,
    });
    defer entity_ind.deinit();
    for (0..15) |index| {
        const bar = Bar{
            .time = @intCast(index),
            .open = opens[index],
            .high = highs[index],
            .low = lows[index],
            .close = closes[index],
            .volume = 1000.0,
        };
        const out = entity_ind.updateBar(&bar);
        try testing.expectEqual(@as(usize, 4), out.len);
        if (index < 5) {
            try testing.expect(out.values[3].band.isEmpty());
        } else {
            const s1 = out.values[1].scalar.value;
            const s2 = out.values[2].scalar.value;
            try testing.expectEqual(@min(s1, s2), out.values[3].band.lower);
            try testing.expectEqual(@max(s1, s2), out.values[3].band.upper);
        }
    }
}
