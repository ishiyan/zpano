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
const build_metadata_mod = @import("../../core/build_metadata.zig");
const component_triple_mnemonic_mod = @import("../../core/component_triple_mnemonic.zig");
const descriptor_mod = @import("../../core/descriptor.zig");
const identifier_mod = @import("../../core/identifier.zig");
const indicator_mod = @import("../../core/indicator.zig");
const metadata_mod = @import("../../core/metadata.zig");
const shape_mod = @import("../../core/outputs/shape.zig");
const pane_mod = @import("../../core/pane.zig");
const role_mod = @import("../../core/role.zig");

const OutputArray = indicator_mod.OutputArray;
const Identifier = identifier_mod.Identifier;
const Metadata = metadata_mod.Metadata;

const slope_history_capacity: usize = 4;
const mnemonic_buffer_size: usize = 64;
const description_buffer_size: usize = 128;

/// Output indices for Ehlers' Projected Moving Average (PMA).
pub const ProjectedMovingAverageOutput = enum(u8) {
    value = 1,
    slope = 2,
    prediction = 3,
    slope_prediction = 4,
    sma = 5,
};

/// Parameters to create a `ProjectedMovingAverage`.
///
/// Defaults correspond to Ehlers' March 2025 TASC settings (`length = 20`).
pub const ProjectedMovingAverageParams = struct {
    length: i32 = 20,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = ProjectedMovingAverageParams;

pub fn defaultParams() ProjectedMovingAverageParams {
    return .{};
}

pub const Error = error{
    InvalidLength,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
    OutOfMemory,
};

fn formatMnemonicInternal(
    buffer: []u8,
    prefix: []const u8,
    params: ProjectedMovingAverageParams,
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

    return std.fmt.bufPrint(buffer, "{s}({d}{s})", .{
        prefix,
        params.length,
        comp_suffix,
    }) catch return error.MnemonicTooLong;
}

/// Builds the primary PMA mnemonic into `buffer`.
pub fn mnemonic(buffer: []u8, params: ProjectedMovingAverageParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "pma", params);
}

/// Builds the regression slope mnemonic into `buffer`.
pub fn slopeMnemonic(buffer: []u8, params: ProjectedMovingAverageParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "pma-slope", params);
}

/// Builds the PMA prediction mnemonic into `buffer`.
pub fn predictionMnemonic(buffer: []u8, params: ProjectedMovingAverageParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "pma-pred", params);
}

/// Builds the slope prediction mnemonic into `buffer`.
pub fn slopePredictionMnemonic(buffer: []u8, params: ProjectedMovingAverageParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "pma-slope-pred", params);
}

/// Builds the companion SMA mnemonic into `buffer`.
pub fn smaMnemonic(buffer: []u8, params: ProjectedMovingAverageParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "pma-sma", params);
}

/// Five scalar outputs emitted per sample by `ProjectedMovingAverage`.
pub const ProjectedMovingAverageResult = struct {
    pma: f64,
    slope: f64,
    prediction: f64,
    slope_prediction: f64,
    sma: f64,
};

/// Snapshot of committed internal PMA state.
pub const ProjectedMovingAverageState = struct {
    accepted_samples: usize,
    valid_slopes: usize,
    pma: f64,
    slope: f64,
    prediction: f64,
    slope_prediction: f64,
    sma: f64,
};

pub const ResolvedParams = struct {
    length: usize,
};

fn unavailableOutput() ProjectedMovingAverageResult {
    const nan_value = math.nan(f64);
    return .{
        .pma = nan_value,
        .slope = nan_value,
        .prediction = nan_value,
        .slope_prediction = nan_value,
        .sma = nan_value,
    };
}

/// Ehlers' March 2025 Projected Moving Average (PMA) indicator.
pub const ProjectedMovingAverage = struct {
    allocator: std.mem.Allocator,
    resolved: ResolvedParams,
    price_ring: []f64,
    next_slot: usize = 0,
    sample_count: usize = 0,
    slope_ring: [slope_history_capacity]f64 = @splat(0.0),
    slope_head: usize = 0,
    valid_slopes: usize = 0,
    last_output: ProjectedMovingAverageResult,
    bar_func: bar_component.BarFunc,
    quote_func: quote_component.QuoteFunc,
    trade_func: trade_component.TradeFunc,

    mnemonic_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_len: usize = 0,
    mnemonic_slice: []const u8 = "",
    description_storage: [description_buffer_size]u8 = undefined,
    description_len: usize = 0,
    description_slice: []const u8 = "",

    mnemonic_slope_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_slope_len: usize = 0,
    mnemonic_slope_slice: []const u8 = "",
    description_slope_storage: [description_buffer_size]u8 = undefined,
    description_slope_len: usize = 0,
    description_slope_slice: []const u8 = "",

    mnemonic_prediction_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_prediction_len: usize = 0,
    mnemonic_prediction_slice: []const u8 = "",
    description_prediction_storage: [description_buffer_size]u8 = undefined,
    description_prediction_len: usize = 0,
    description_prediction_slice: []const u8 = "",

    mnemonic_slope_prediction_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_slope_prediction_len: usize = 0,
    mnemonic_slope_prediction_slice: []const u8 = "",
    description_slope_prediction_storage: [description_buffer_size]u8 = undefined,
    description_slope_prediction_len: usize = 0,
    description_slope_prediction_slice: []const u8 = "",

    mnemonic_sma_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_sma_len: usize = 0,
    mnemonic_sma_slice: []const u8 = "",
    description_sma_storage: [description_buffer_size]u8 = undefined,
    description_sma_len: usize = 0,
    description_sma_slice: []const u8 = "",

    pub fn init(allocator: std.mem.Allocator, params: ProjectedMovingAverageParams) Error!ProjectedMovingAverage {
        if (params.length < 2) {
            return error.InvalidLength;
        }
        const length_usize: usize = @intCast(params.length);

        const bar_comp = params.bar_component orelse bar_component.default_bar_component;
        const quote_comp = params.quote_component orelse quote_component.default_quote_component;
        const trade_comp = params.trade_component orelse trade_component.default_trade_component;

        var mnemonic_storage: [mnemonic_buffer_size]u8 = undefined;
        const primary_mnemonic = try mnemonic(&mnemonic_storage, params);
        var description_storage: [description_buffer_size]u8 = undefined;
        const primary_description = std.fmt.bufPrint(
            &description_storage,
            "Projected moving average {s}",
            .{primary_mnemonic},
        ) catch return error.MnemonicTooLong;

        var mnemonic_slope_storage: [mnemonic_buffer_size]u8 = undefined;
        const slope_mn = try slopeMnemonic(&mnemonic_slope_storage, params);
        var description_slope_storage: [description_buffer_size]u8 = undefined;
        const slope_desc = std.fmt.bufPrint(
            &description_slope_storage,
            "Projected moving average slope {s}",
            .{slope_mn},
        ) catch return error.MnemonicTooLong;

        var mnemonic_prediction_storage: [mnemonic_buffer_size]u8 = undefined;
        const pred_mn = try predictionMnemonic(&mnemonic_prediction_storage, params);
        var description_prediction_storage: [description_buffer_size]u8 = undefined;
        const pred_desc = std.fmt.bufPrint(
            &description_prediction_storage,
            "Projected moving average prediction {s}",
            .{pred_mn},
        ) catch return error.MnemonicTooLong;

        var mnemonic_slope_prediction_storage: [mnemonic_buffer_size]u8 = undefined;
        const slope_pred_mn = try slopePredictionMnemonic(&mnemonic_slope_prediction_storage, params);
        var description_slope_prediction_storage: [description_buffer_size]u8 = undefined;
        const slope_pred_desc = std.fmt.bufPrint(
            &description_slope_prediction_storage,
            "Projected moving average slope prediction {s}",
            .{slope_pred_mn},
        ) catch return error.MnemonicTooLong;

        var mnemonic_sma_storage: [mnemonic_buffer_size]u8 = undefined;
        const sma_mn = try smaMnemonic(&mnemonic_sma_storage, params);
        var description_sma_storage: [description_buffer_size]u8 = undefined;
        const sma_desc = std.fmt.bufPrint(
            &description_sma_storage,
            "Projected moving average SMA {s}",
            .{sma_mn},
        ) catch return error.MnemonicTooLong;

        const price_ring = allocator.alloc(f64, length_usize) catch return error.OutOfMemory;
        @memset(price_ring, 0.0);

        var instance = ProjectedMovingAverage{
            .allocator = allocator,
            .resolved = .{ .length = length_usize },
            .price_ring = price_ring,
            .last_output = unavailableOutput(),
            .bar_func = bar_component.componentValue(bar_comp),
            .quote_func = quote_component.componentValue(quote_comp),
            .trade_func = trade_component.componentValue(trade_comp),
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = primary_mnemonic.len,
            .description_storage = description_storage,
            .description_len = primary_description.len,
            .mnemonic_slope_storage = mnemonic_slope_storage,
            .mnemonic_slope_len = slope_mn.len,
            .description_slope_storage = description_slope_storage,
            .description_slope_len = slope_desc.len,
            .mnemonic_prediction_storage = mnemonic_prediction_storage,
            .mnemonic_prediction_len = pred_mn.len,
            .description_prediction_storage = description_prediction_storage,
            .description_prediction_len = pred_desc.len,
            .mnemonic_slope_prediction_storage = mnemonic_slope_prediction_storage,
            .mnemonic_slope_prediction_len = slope_pred_mn.len,
            .description_slope_prediction_storage = description_slope_prediction_storage,
            .description_slope_prediction_len = slope_pred_desc.len,
            .mnemonic_sma_storage = mnemonic_sma_storage,
            .mnemonic_sma_len = sma_mn.len,
            .description_sma_storage = description_sma_storage,
            .description_sma_len = sma_desc.len,
        };
        instance.fixSlices();
        return instance;
    }

    pub fn initDefault(allocator: std.mem.Allocator) Error!ProjectedMovingAverage {
        return init(allocator, defaultParams());
    }

    pub fn deinit(self: *ProjectedMovingAverage) void {
        self.allocator.free(self.price_ring);
    }

    pub fn reset(self: *ProjectedMovingAverage) void {
        @memset(self.price_ring, 0.0);
        self.next_slot = 0;
        self.sample_count = 0;
        @memset(&self.slope_ring, 0.0);
        self.slope_head = 0;
        self.valid_slopes = 0;
        self.last_output = unavailableOutput();
    }

    pub fn fixSlices(self: *ProjectedMovingAverage) void {
        self.mnemonic_slice = self.mnemonic_storage[0..self.mnemonic_len];
        self.description_slice = self.description_storage[0..self.description_len];
        self.mnemonic_slope_slice = self.mnemonic_slope_storage[0..self.mnemonic_slope_len];
        self.description_slope_slice = self.description_slope_storage[0..self.description_slope_len];
        self.mnemonic_prediction_slice = self.mnemonic_prediction_storage[0..self.mnemonic_prediction_len];
        self.description_prediction_slice = self.description_prediction_storage[0..self.description_prediction_len];
        self.mnemonic_slope_prediction_slice = self.mnemonic_slope_prediction_storage[0..self.mnemonic_slope_prediction_len];
        self.description_slope_prediction_slice = self.description_slope_prediction_storage[0..self.description_slope_prediction_len];
        self.mnemonic_sma_slice = self.mnemonic_sma_storage[0..self.mnemonic_sma_len];
        self.description_sma_slice = self.description_sma_storage[0..self.description_sma_len];
    }

    pub fn mnemonicText(self: *const ProjectedMovingAverage) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    pub fn descriptionText(self: *const ProjectedMovingAverage) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn parameters(self: *const ProjectedMovingAverage) ResolvedParams {
        return self.resolved;
    }

    pub fn length(self: *const ProjectedMovingAverage) usize {
        return self.resolved.length;
    }

    pub fn warmupBars(self: *const ProjectedMovingAverage) usize {
        return self.resolved.length - 1;
    }

    pub fn predictionWarmupBars(self: *const ProjectedMovingAverage) usize {
        return self.resolved.length + 1;
    }

    pub fn slopePredictionWarmupBars(self: *const ProjectedMovingAverage) usize {
        return self.resolved.length + 3;
    }

    pub fn samplesSeen(self: *const ProjectedMovingAverage) usize {
        return self.sample_count;
    }

    pub fn value(self: *const ProjectedMovingAverage) f64 {
        return self.last_output.pma;
    }

    pub fn pma(self: *const ProjectedMovingAverage) f64 {
        return self.last_output.pma;
    }

    pub fn slope(self: *const ProjectedMovingAverage) f64 {
        return self.last_output.slope;
    }

    pub fn prediction(self: *const ProjectedMovingAverage) f64 {
        return self.last_output.prediction;
    }

    pub fn slopePrediction(self: *const ProjectedMovingAverage) f64 {
        return self.last_output.slope_prediction;
    }

    pub fn sma(self: *const ProjectedMovingAverage) f64 {
        return self.last_output.sma;
    }

    pub fn output(self: *const ProjectedMovingAverage) ProjectedMovingAverageResult {
        return self.last_output;
    }

    pub fn state(self: *const ProjectedMovingAverage) ProjectedMovingAverageState {
        return .{
            .accepted_samples = self.sample_count,
            .valid_slopes = self.valid_slopes,
            .pma = self.last_output.pma,
            .slope = self.last_output.slope,
            .prediction = self.last_output.prediction,
            .slope_prediction = self.last_output.slope_prediction,
            .sma = self.last_output.sma,
        };
    }

    pub fn isPrimed(self: *const ProjectedMovingAverage) bool {
        return self.sample_count >= self.resolved.length;
    }

    pub fn isPredictionPrimed(self: *const ProjectedMovingAverage) bool {
        return self.valid_slopes >= 3;
    }

    pub fn isSlopePredictionPrimed(self: *const ProjectedMovingAverage) bool {
        return self.valid_slopes >= 5;
    }

    pub fn tryUpdate(self: *ProjectedMovingAverage, sample: f64) Error!ProjectedMovingAverageResult {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        if (math.isNan(sample)) {
            return unavailableOutput();
        }

        const window_len = self.resolved.length;
        const prospective_next = (self.next_slot + 1) % window_len;
        const prospective_count = self.sample_count + 1;
        if (prospective_count < window_len) {
            self.price_ring[self.next_slot] = sample;
            self.next_slot = prospective_next;
            self.sample_count = prospective_count;
            self.last_output = unavailableOutput();
            return self.last_output;
        }

        const real_length: f64 = @floatFromInt(window_len);
        var sx: f64 = 0.0;
        var sy: f64 = 0.0;
        var sxx: f64 = 0.0;
        var sxy: f64 = 0.0;

        for (1..window_len + 1) |count| {
            const observed = if (count == 1)
                sample
            else
                self.price_ring[(prospective_next + window_len - count) % window_len];
            const real_count: f64 = @floatFromInt(count);
            sx = sx + real_count;
            sy = sy + observed;
            sxx = sxx + real_count * real_count;
            sxy = sxy + real_count * observed;
        }

        const numerator = real_length * sxy - sx * sy;
        const denominator = real_length * sxx - sx * sx;
        const slope_value = -numerator / denominator;
        const sma_value = sy / real_length;
        const pma_value = sma_value + (slope_value * real_length) / 2.0;

        if (!math.isFinite(slope_value) or !math.isFinite(sma_value) or !math.isFinite(pma_value)) {
            return error.NumericOverflow;
        }

        var prediction_value = math.nan(f64);
        if (self.valid_slopes >= 2) {
            const slope_lag_two = self.slope_ring[(self.slope_head + 2) % slope_history_capacity];
            prediction_value = pma_value + 0.5 * (slope_value - slope_lag_two) * real_length;
            if (!math.isFinite(prediction_value)) {
                return error.NumericOverflow;
            }
        }

        var slope_prediction_value = math.nan(f64);
        if (self.valid_slopes >= 4) {
            const slope_lag_four = self.slope_ring[self.slope_head];
            slope_prediction_value = 1.5 * slope_value - 0.5 * slope_lag_four;
            if (!math.isFinite(slope_prediction_value)) {
                return error.NumericOverflow;
            }
        }

        const computed: ProjectedMovingAverageResult = .{
            .pma = pma_value,
            .slope = slope_value,
            .prediction = prediction_value,
            .slope_prediction = slope_prediction_value,
            .sma = sma_value,
        };

        self.price_ring[self.next_slot] = sample;
        self.next_slot = prospective_next;
        self.sample_count = prospective_count;
        self.slope_ring[self.slope_head] = slope_value;
        self.slope_head = (self.slope_head + 1) % slope_history_capacity;
        self.valid_slopes += 1;
        self.last_output = computed;
        return computed;
    }

    pub fn update(self: *ProjectedMovingAverage, sample: f64) ProjectedMovingAverageResult {
        return self.tryUpdate(sample) catch @panic("ProjectedMovingAverage.update failed");
    }

    pub const updateSample = update;

    fn wrapEntity(time: i64, out_value: ProjectedMovingAverageResult) OutputArray {
        var output_array = OutputArray{};
        output_array.append(.{ .scalar = .{ .time = time, .value = out_value.pma } });
        output_array.append(.{ .scalar = .{ .time = time, .value = out_value.slope } });
        output_array.append(.{ .scalar = .{ .time = time, .value = out_value.prediction } });
        output_array.append(.{ .scalar = .{ .time = time, .value = out_value.slope_prediction } });
        output_array.append(.{ .scalar = .{ .time = time, .value = out_value.sma } });
        return output_array;
    }

    pub fn updateScalar(self: *ProjectedMovingAverage, sample: *const Scalar) OutputArray {
        return wrapEntity(sample.time, self.update(sample.value));
    }

    pub fn updateBar(self: *ProjectedMovingAverage, sample: *const Bar) OutputArray {
        return wrapEntity(sample.time, self.update(self.bar_func(sample.*)));
    }

    pub fn updateQuote(self: *ProjectedMovingAverage, sample: *const Quote) OutputArray {
        return wrapEntity(sample.time, self.update(self.quote_func(sample.*)));
    }

    pub fn updateTrade(self: *ProjectedMovingAverage, sample: *const Trade) OutputArray {
        return wrapEntity(sample.time, self.update(self.trade_func(sample.*)));
    }

    pub fn getMetadata(self: *const ProjectedMovingAverage, out: *Metadata) void {
        const primary_mnemonic = self.mnemonicText();
        const primary_description = self.descriptionText();
        const texts = [_]build_metadata_mod.OutputText{
            .{ .mnemonic = primary_mnemonic, .description = primary_description },
            .{
                .mnemonic = self.mnemonic_slope_storage[0..self.mnemonic_slope_len],
                .description = self.description_slope_storage[0..self.description_slope_len],
            },
            .{
                .mnemonic = self.mnemonic_prediction_storage[0..self.mnemonic_prediction_len],
                .description = self.description_prediction_storage[0..self.description_prediction_len],
            },
            .{
                .mnemonic = self.mnemonic_slope_prediction_storage[0..self.mnemonic_slope_prediction_len],
                .description = self.description_slope_prediction_storage[0..self.description_slope_prediction_len],
            },
            .{
                .mnemonic = self.mnemonic_sma_storage[0..self.mnemonic_sma_len],
                .description = self.description_sma_storage[0..self.description_sma_len],
            },
        };
        build_metadata_mod.buildMetadata(
            out,
            .projected_moving_average,
            primary_mnemonic,
            primary_description,
            &texts,
        );
    }

    pub fn indicator(self: *ProjectedMovingAverage) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(ProjectedMovingAverage);
};

const testing = std.testing;
const testdata = @import("testdata.zig");

const fixture_tolerance: f64 = 5e-13;

fn expectCloseOrNan(actual: f64, expected: f64) !void {
    if (math.isNan(expected)) {
        try testing.expect(math.isNan(actual));
        return;
    }
    try testing.expect(math.isFinite(actual));
    const scale = @max(1.0, @abs(expected));
    try testing.expect(@abs(actual - expected) <= fixture_tolerance * scale);
}

fn verifyReferenceCase(
    window_length: i32,
    input_close: *const [252]f64,
    expected_pma: *const [252]f64,
    expected_slope: *const [252]f64,
    expected_prediction: *const [252]f64,
    expected_slope_prediction: *const [252]f64,
    expected_sma: *const [252]f64,
) !void {
    var instance = try ProjectedMovingAverage.init(testing.allocator, .{ .length = window_length });
    defer instance.deinit();
    const len_usize: usize = @intCast(window_length);
    try testing.expectEqual(len_usize - 1, instance.warmupBars());
    try testing.expectEqual(len_usize + 1, instance.predictionWarmupBars());
    try testing.expectEqual(len_usize + 3, instance.slopePredictionWarmupBars());

    for (0..252) |bar_index| {
        const computed = instance.update(input_close[bar_index]);
        try expectCloseOrNan(computed.pma, expected_pma[bar_index]);
        try expectCloseOrNan(computed.slope, expected_slope[bar_index]);
        try expectCloseOrNan(computed.prediction, expected_prediction[bar_index]);
        try expectCloseOrNan(computed.slope_prediction, expected_slope_prediction[bar_index]);
        try expectCloseOrNan(computed.sma, expected_sma[bar_index]);
        try testing.expectEqual(bar_index + 1 >= len_usize, instance.isPrimed());
        try testing.expectEqual(bar_index + 1 >= len_usize + 2, instance.isPredictionPrimed());
        try testing.expectEqual(bar_index + 1 >= len_usize + 4, instance.isSlopePredictionPrimed());
    }
}

test "ProjectedMovingAverage matches all 12 reference lengths (60 arrays)" {
    const input_close = testdata.testInput();

    try verifyReferenceCase(2, &input_close, &testdata.expectedL2_PMA(), &testdata.expectedL2_SLOPE(), &testdata.expectedL2_PREDICTION(), &testdata.expectedL2_SLOPE_PREDICTION(), &testdata.expectedL2_SMA());
    try verifyReferenceCase(3, &input_close, &testdata.expectedL3_PMA(), &testdata.expectedL3_SLOPE(), &testdata.expectedL3_PREDICTION(), &testdata.expectedL3_SLOPE_PREDICTION(), &testdata.expectedL3_SMA());
    try verifyReferenceCase(4, &input_close, &testdata.expectedL4_PMA(), &testdata.expectedL4_SLOPE(), &testdata.expectedL4_PREDICTION(), &testdata.expectedL4_SLOPE_PREDICTION(), &testdata.expectedL4_SMA());
    try verifyReferenceCase(5, &input_close, &testdata.expectedL5_PMA(), &testdata.expectedL5_SLOPE(), &testdata.expectedL5_PREDICTION(), &testdata.expectedL5_SLOPE_PREDICTION(), &testdata.expectedL5_SMA());
    try verifyReferenceCase(8, &input_close, &testdata.expectedL8_PMA(), &testdata.expectedL8_SLOPE(), &testdata.expectedL8_PREDICTION(), &testdata.expectedL8_SLOPE_PREDICTION(), &testdata.expectedL8_SMA());
    try verifyReferenceCase(14, &input_close, &testdata.expectedL14_PMA(), &testdata.expectedL14_SLOPE(), &testdata.expectedL14_PREDICTION(), &testdata.expectedL14_SLOPE_PREDICTION(), &testdata.expectedL14_SMA());
    try verifyReferenceCase(20, &input_close, &testdata.expectedL20_PMA(), &testdata.expectedL20_SLOPE(), &testdata.expectedL20_PREDICTION(), &testdata.expectedL20_SLOPE_PREDICTION(), &testdata.expectedL20_SMA());
    try verifyReferenceCase(30, &input_close, &testdata.expectedL30_PMA(), &testdata.expectedL30_SLOPE(), &testdata.expectedL30_PREDICTION(), &testdata.expectedL30_SLOPE_PREDICTION(), &testdata.expectedL30_SMA());
    try verifyReferenceCase(60, &input_close, &testdata.expectedL60_PMA(), &testdata.expectedL60_SLOPE(), &testdata.expectedL60_PREDICTION(), &testdata.expectedL60_SLOPE_PREDICTION(), &testdata.expectedL60_SMA());
    try verifyReferenceCase(100, &input_close, &testdata.expectedL100_PMA(), &testdata.expectedL100_SLOPE(), &testdata.expectedL100_PREDICTION(), &testdata.expectedL100_SLOPE_PREDICTION(), &testdata.expectedL100_SMA());
    try verifyReferenceCase(200, &input_close, &testdata.expectedL200_PMA(), &testdata.expectedL200_SLOPE(), &testdata.expectedL200_PREDICTION(), &testdata.expectedL200_SLOPE_PREDICTION(), &testdata.expectedL200_SMA());
    try verifyReferenceCase(252, &input_close, &testdata.expectedL252_PMA(), &testdata.expectedL252_SLOPE(), &testdata.expectedL252_PREDICTION(), &testdata.expectedL252_SLOPE_PREDICTION(), &testdata.expectedL252_SMA());
}

test "ProjectedMovingAverage mnemonics, metadata, and descriptor" {
    var storage: [64]u8 = undefined;
    try testing.expectEqualStrings("pma(20)", try mnemonic(&storage, defaultParams()));
    try testing.expectEqualStrings("pma-slope(20)", try slopeMnemonic(&storage, defaultParams()));
    try testing.expectEqualStrings("pma-pred(20)", try predictionMnemonic(&storage, defaultParams()));
    try testing.expectEqualStrings("pma-slope-pred(20)", try slopePredictionMnemonic(&storage, defaultParams()));
    try testing.expectEqualStrings("pma-sma(20)", try smaMnemonic(&storage, defaultParams()));

    try testing.expectEqualStrings(
        "pma(14, hl/2)",
        try mnemonic(&storage, .{ .length = 14, .bar_component = .median }),
    );
    try testing.expectEqualStrings(
        "pma(14, (bbs+aas)/(bs+as))",
        try mnemonic(&storage, .{ .length = 14, .quote_component = .weighted }),
    );
    try testing.expectEqualStrings(
        "pma(14, v)",
        try mnemonic(&storage, .{ .length = 14, .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "pma(14, hlc/3, a)",
        try mnemonic(&storage, .{ .length = 14, .bar_component = .typical, .quote_component = .ask }),
    );
    try testing.expectEqualStrings(
        "pma(14, o, b, v)",
        try mnemonic(&storage, .{
            .length = 14,
            .bar_component = .open,
            .quote_component = .bid,
            .trade_component = .volume,
        }),
    );

    var instance = try ProjectedMovingAverage.initDefault(testing.allocator);
    defer instance.deinit();
    var meta: Metadata = undefined;
    instance.getMetadata(&meta);
    try testing.expectEqual(Identifier.projected_moving_average, meta.identifier);
    try testing.expectEqualStrings("pma(20)", meta.mnemonic);
    try testing.expectEqualStrings("Projected moving average pma(20)", meta.description);
    try testing.expectEqual(@as(usize, 5), meta.outputs_len);
    try testing.expectEqualStrings("pma(20)", meta.outputs_buf[0].mnemonic);
    try testing.expectEqualStrings("pma-slope(20)", meta.outputs_buf[1].mnemonic);
    try testing.expectEqualStrings("pma-pred(20)", meta.outputs_buf[2].mnemonic);
    try testing.expectEqualStrings("pma-slope-pred(20)", meta.outputs_buf[3].mnemonic);
    try testing.expectEqualStrings("pma-sma(20)", meta.outputs_buf[4].mnemonic);
    try testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[0].shape);

    const desc = descriptor_mod.descriptorOf(.projected_moving_average).?;
    try testing.expectEqualStrings("John Ehlers", desc.family);
    try testing.expectEqual(@as(usize, 5), desc.outputs.len);
    try testing.expectEqual(role_mod.Role.smoother, desc.outputs[0].role);
    try testing.expectEqual(pane_mod.Pane.price, desc.outputs[0].pane);
    try testing.expectEqual(role_mod.Role.oscillator, desc.outputs[1].role);
    try testing.expectEqual(pane_mod.Pane.own, desc.outputs[1].pane);
    try testing.expectEqual(role_mod.Role.forecast, desc.outputs[2].role);
    try testing.expectEqual(pane_mod.Pane.price, desc.outputs[2].pane);
    try testing.expectEqual(role_mod.Role.signal, desc.outputs[3].role);
    try testing.expectEqual(pane_mod.Pane.own, desc.outputs[3].pane);
    try testing.expectEqual(role_mod.Role.smoother, desc.outputs[4].role);
    try testing.expectEqual(pane_mod.Pane.price, desc.outputs[4].pane);
}

test "ProjectedMovingAverage entity updates, reset, NaN handling, and validation" {
    try testing.expectError(error.InvalidLength, ProjectedMovingAverage.init(testing.allocator, .{ .length = 0 }));
    try testing.expectError(error.InvalidLength, ProjectedMovingAverage.init(testing.allocator, .{ .length = 1 }));
    try testing.expectError(error.InvalidLength, ProjectedMovingAverage.init(testing.allocator, .{ .length = -3 }));

    const input_close = testdata.testInput();
    const input_open = testdata.testOpen();
    const input_high = testdata.testHigh();
    const input_low = testdata.testLow();

    var reference = try ProjectedMovingAverage.initDefault(testing.allocator);
    defer reference.deinit();
    var candidate = try ProjectedMovingAverage.initDefault(testing.allocator);
    defer candidate.deinit();

    for (input_close[0..80]) |price| {
        _ = reference.update(price);
        _ = candidate.update(price);
    }

    const missing = candidate.update(math.nan(f64));
    try testing.expect(math.isNan(missing.pma));
    try testing.expect(math.isNan(missing.slope));
    try testing.expect(math.isNan(missing.prediction));
    try testing.expect(math.isNan(missing.slope_prediction));
    try testing.expect(math.isNan(missing.sma));

    try testing.expectError(error.InvalidSample, candidate.tryUpdate(math.inf(f64)));
    try testing.expectError(error.InvalidSample, candidate.tryUpdate(-math.inf(f64)));

    for (input_close[80..]) |price| {
        const want = reference.update(price);
        const got = candidate.update(price);
        try expectCloseOrNan(got.pma, want.pma);
    }

    candidate.reset();
    try testing.expect(!candidate.isPrimed());
    try testing.expect(!candidate.isPredictionPrimed());
    try testing.expect(!candidate.isSlopePredictionPrimed());
    try testing.expectEqual(@as(usize, 0), candidate.samplesSeen());

    const expected_l20_pma = testdata.expectedL20_PMA();
    for (0..252) |bar_index| {
        const replayed = candidate.update(input_close[bar_index]);
        try expectCloseOrNan(replayed.pma, expected_l20_pma[bar_index]);
    }

    var bar_indicator = try ProjectedMovingAverage.init(testing.allocator, .{
        .length = 5,
        .bar_component = .median,
    });
    defer bar_indicator.deinit();
    var direct_indicator = try ProjectedMovingAverage.init(testing.allocator, .{ .length = 5 });
    defer direct_indicator.deinit();

    for (0..12) |bar_index| {
        const bar_sample = Bar{
            .time = 1000 + @as(i64, @intCast(bar_index)),
            .open = input_open[bar_index],
            .high = input_high[bar_index],
            .low = input_low[bar_index],
            .close = input_close[bar_index],
            .volume = 1000.0,
        };
        const bar_out = bar_indicator.updateBar(&bar_sample);
        const direct_out = direct_indicator.update(bar_sample.median());
        try testing.expectEqual(@as(usize, 5), bar_out.len);
        try expectCloseOrNan(bar_out.values[0].scalar.value, direct_out.pma);
    }

    var entity_indicator = try ProjectedMovingAverage.init(testing.allocator, .{ .length = 2 });
    defer entity_indicator.deinit();
    const scalar_sample = Scalar{ .time = 1, .value = 100.0 };
    const quote_sample = Quote{ .time = 2, .bid_price = 101.0, .ask_price = 103.0, .bid_size = 10.0, .ask_size = 10.0 };
    const trade_sample = Trade{ .time = 3, .price = 104.0, .volume = 5.0 };
    try testing.expectEqual(@as(usize, 5), entity_indicator.updateScalar(&scalar_sample).len);
    try testing.expectEqual(@as(usize, 5), entity_indicator.updateQuote(&quote_sample).len);
    try testing.expectEqual(@as(usize, 5), entity_indicator.updateTrade(&trade_sample).len);
}
