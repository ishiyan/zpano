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
const Identifier = identifier_mod.Identifier;
const Metadata = metadata_mod.Metadata;

pub const passthrough_count: usize = 3;
const mnemonic_buffer_size: usize = 96;
const description_buffer_size: usize = 160;

/// Output indices for Ehlers' Ultimate Bands.
pub const UltimateBandsOutput = enum(u8) {
    center = 1,
    standard_deviation = 2,
    upper = 3,
    lower = 4,
    band = 5,
};

/// Parameters to create an `UltimateBands` instance.
///
/// Defaults correspond to Ehlers' May 2024 Ultimate Bands settings.
pub const UltimateBandsParams = struct {
    length: i32 = 20,
    num_standard_deviations: f64 = 1.0,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = UltimateBandsParams;

pub fn defaultParams() UltimateBandsParams {
    return .{};
}

pub const Error = error{
    InvalidLength,
    InvalidNumStandardDeviations,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
    OutOfMemory,
};

fn normalizeZero(number: f64) f64 {
    return if (number == 0.0) 0.0 else number;
}

fn formatMnemonicInternal(
    buffer: []u8,
    prefix: []const u8,
    params: UltimateBandsParams,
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

    return std.fmt.bufPrint(buffer, "{s}({d}, {d}{s})", .{
        prefix,
        params.length,
        normalizeZero(params.num_standard_deviations),
        comp_suffix,
    }) catch return error.MnemonicTooLong;
}

/// Builds the primary center mnemonic into `buffer`.
pub fn mnemonic(buffer: []u8, params: UltimateBandsParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "ulb", params);
}

/// Builds the residual RMS (standard deviation) mnemonic into `buffer`.
pub fn standardDeviationMnemonic(buffer: []u8, params: UltimateBandsParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "ulb-sd", params);
}

/// Builds the upper-band scalar mnemonic into `buffer`.
pub fn upperMnemonic(buffer: []u8, params: UltimateBandsParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "ulb-upper", params);
}

/// Builds the lower-band scalar mnemonic into `buffer`.
pub fn lowerMnemonic(buffer: []u8, params: UltimateBandsParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "ulb-lower", params);
}

/// Builds the composite band mnemonic into `buffer`.
pub fn bandMnemonic(buffer: []u8, params: UltimateBandsParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "ulb-band", params);
}

/// Four scalar outputs emitted per sample by `UltimateBands`.
pub const BandsOutput = struct {
    center: f64,
    standard_deviation: f64,
    upper: f64,
    lower: f64,
};

/// Immutable snapshot of committed internal `UltimateBands` state.
pub const UltimateBandsState = struct {
    accepted_samples: usize,
    price_1: f64,
    price_2: f64,
    output_1: f64,
    output_2: f64,
    persistent_standard_deviation: f64,
};

pub const ResolvedParams = struct {
    length: usize,
    num_standard_deviations: f64,
};

fn unavailableOutput() BandsOutput {
    const nan = math.nan(f64);
    return .{
        .center = nan,
        .standard_deviation = nan,
        .upper = nan,
        .lower = nan,
    };
}

/// John F. Ehlers' Ultimate Bands indicator (TASC May 2024).
pub const UltimateBands = struct {
    allocator: std.mem.Allocator,
    resolved: ResolvedParams,
    c1: f64,
    c2: f64,
    c3: f64,

    samples_seen: usize = 0,
    price_1: f64 = 0.0,
    price_2: f64 = 0.0,
    output_1: f64 = 0.0,
    output_2: f64 = 0.0,
    squares_ring: []f64,
    ring_head: usize = 0,
    persistent_sd: f64 = 0.0,
    last_output: BandsOutput,

    bar_func: bar_component.BarFunc,
    quote_func: quote_component.QuoteFunc,
    trade_func: trade_component.TradeFunc,

    mnemonic_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [description_buffer_size]u8 = undefined,
    description_len: usize = 0,

    mnemonic_sd_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_sd_len: usize = 0,
    description_sd_storage: [description_buffer_size]u8 = undefined,
    description_sd_len: usize = 0,

    mnemonic_upper_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_upper_len: usize = 0,
    description_upper_storage: [description_buffer_size]u8 = undefined,
    description_upper_len: usize = 0,

    mnemonic_lower_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_lower_len: usize = 0,
    description_lower_storage: [description_buffer_size]u8 = undefined,
    description_lower_len: usize = 0,

    mnemonic_band_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_band_len: usize = 0,
    description_band_storage: [description_buffer_size]u8 = undefined,
    description_band_len: usize = 0,

    pub fn init(
        allocator: std.mem.Allocator,
        params: UltimateBandsParams,
    ) Error!UltimateBands {
        if (params.length < 1) {
            return error.InvalidLength;
        }
        if (!math.isFinite(params.num_standard_deviations) or params.num_standard_deviations < 0.0) {
            return error.InvalidNumStandardDeviations;
        }

        const length_usize: usize = @intCast(params.length);
        const period: f64 = @floatFromInt(params.length);
        const angle = (@sqrt(2.0) * math.pi) / period;
        const a1 = @exp(-angle);
        const b1 = 2.0 * a1 * @cos(angle);
        const c2 = b1;
        const c3 = -a1 * a1;
        const c1 = (1.0 + c2 - c3) / 4.0;

        const bar_comp = params.bar_component orelse bar_component.default_bar_component;
        const quote_comp = params.quote_component orelse quote_component.default_quote_component;
        const trade_comp = params.trade_component orelse trade_component.default_trade_component;

        var mnemonic_storage: [mnemonic_buffer_size]u8 = undefined;
        const primary_mnemonic = try mnemonic(&mnemonic_storage, params);
        var description_storage: [description_buffer_size]u8 = undefined;
        const primary_description = std.fmt.bufPrint(
            &description_storage,
            "Ultimate Bands {s}",
            .{primary_mnemonic},
        ) catch return error.MnemonicTooLong;

        var mnemonic_sd_storage: [mnemonic_buffer_size]u8 = undefined;
        const sd_mnemonic = try standardDeviationMnemonic(&mnemonic_sd_storage, params);
        var description_sd_storage: [description_buffer_size]u8 = undefined;
        const sd_description = std.fmt.bufPrint(
            &description_sd_storage,
            "Ultimate Bands standard deviation {s}",
            .{sd_mnemonic},
        ) catch return error.MnemonicTooLong;

        var mnemonic_upper_storage: [mnemonic_buffer_size]u8 = undefined;
        const upper_mnemonic = try upperMnemonic(&mnemonic_upper_storage, params);
        var description_upper_storage: [description_buffer_size]u8 = undefined;
        const upper_description = std.fmt.bufPrint(
            &description_upper_storage,
            "Ultimate Bands upper {s}",
            .{upper_mnemonic},
        ) catch return error.MnemonicTooLong;

        var mnemonic_lower_storage: [mnemonic_buffer_size]u8 = undefined;
        const lower_mnemonic = try lowerMnemonic(&mnemonic_lower_storage, params);
        var description_lower_storage: [description_buffer_size]u8 = undefined;
        const lower_description = std.fmt.bufPrint(
            &description_lower_storage,
            "Ultimate Bands lower {s}",
            .{lower_mnemonic},
        ) catch return error.MnemonicTooLong;

        var mnemonic_band_storage: [mnemonic_buffer_size]u8 = undefined;
        const band_mnemonic = try bandMnemonic(&mnemonic_band_storage, params);
        var description_band_storage: [description_buffer_size]u8 = undefined;
        const band_description = std.fmt.bufPrint(
            &description_band_storage,
            "Ultimate Bands band {s}",
            .{band_mnemonic},
        ) catch return error.MnemonicTooLong;

        const squares_ring = allocator.alloc(f64, length_usize) catch return error.OutOfMemory;
        @memset(squares_ring, 0.0);

        return .{
            .allocator = allocator,
            .resolved = .{
                .length = length_usize,
                .num_standard_deviations = params.num_standard_deviations,
            },
            .c1 = c1,
            .c2 = c2,
            .c3 = c3,
            .squares_ring = squares_ring,
            .last_output = unavailableOutput(),
            .bar_func = bar_component.componentValue(bar_comp),
            .quote_func = quote_component.componentValue(quote_comp),
            .trade_func = trade_component.componentValue(trade_comp),
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = primary_mnemonic.len,
            .description_storage = description_storage,
            .description_len = primary_description.len,
            .mnemonic_sd_storage = mnemonic_sd_storage,
            .mnemonic_sd_len = sd_mnemonic.len,
            .description_sd_storage = description_sd_storage,
            .description_sd_len = sd_description.len,
            .mnemonic_upper_storage = mnemonic_upper_storage,
            .mnemonic_upper_len = upper_mnemonic.len,
            .description_upper_storage = description_upper_storage,
            .description_upper_len = upper_description.len,
            .mnemonic_lower_storage = mnemonic_lower_storage,
            .mnemonic_lower_len = lower_mnemonic.len,
            .description_lower_storage = description_lower_storage,
            .description_lower_len = lower_description.len,
            .mnemonic_band_storage = mnemonic_band_storage,
            .mnemonic_band_len = band_mnemonic.len,
            .description_band_storage = description_band_storage,
            .description_band_len = band_description.len,
        };
    }

    pub fn initDefault(allocator: std.mem.Allocator) Error!UltimateBands {
        return init(allocator, defaultParams());
    }

    pub fn deinit(self: *UltimateBands) void {
        self.allocator.free(self.squares_ring);
    }

    pub fn fixSlices(self: *UltimateBands) void {
        _ = self;
    }

    pub fn reset(self: *UltimateBands) void {
        self.samples_seen = 0;
        self.price_1 = 0.0;
        self.price_2 = 0.0;
        self.output_1 = 0.0;
        self.output_2 = 0.0;
        @memset(self.squares_ring, 0.0);
        self.ring_head = 0;
        self.persistent_sd = 0.0;
        self.last_output = unavailableOutput();
    }

    pub fn mnemonicText(self: *const UltimateBands) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    pub fn descriptionText(self: *const UltimateBands) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn parameters(self: *const UltimateBands) ResolvedParams {
        return self.resolved;
    }

    pub fn length(self: *const UltimateBands) usize {
        return self.resolved.length;
    }

    pub fn numStandardDeviations(self: *const UltimateBands) f64 {
        return self.resolved.num_standard_deviations;
    }

    pub fn warmupBars(self: *const UltimateBands) usize {
        return self.resolved.length - 1;
    }

    pub fn samplesSeen(self: *const UltimateBands) usize {
        return self.samples_seen;
    }

    pub fn center(self: *const UltimateBands) f64 {
        return self.last_output.center;
    }

    pub fn standardDeviation(self: *const UltimateBands) f64 {
        return self.last_output.standard_deviation;
    }

    pub fn upper(self: *const UltimateBands) f64 {
        return self.last_output.upper;
    }

    pub fn lower(self: *const UltimateBands) f64 {
        return self.last_output.lower;
    }

    pub fn output(self: *const UltimateBands) BandsOutput {
        return self.last_output;
    }

    pub fn state(self: *const UltimateBands) UltimateBandsState {
        return .{
            .accepted_samples = self.samples_seen,
            .price_1 = self.price_1,
            .price_2 = self.price_2,
            .output_1 = self.output_1,
            .output_2 = self.output_2,
            .persistent_standard_deviation = self.persistent_sd,
        };
    }

    pub fn isPrimed(self: *const UltimateBands) bool {
        return self.samples_seen >= self.resolved.length;
    }

    pub fn getMetadata(self: *const UltimateBands, out: *Metadata) void {
        const primary_mnemonic = self.mnemonicText();
        const primary_description = self.descriptionText();
        const texts = [_]build_metadata_mod.OutputText{
            .{ .mnemonic = primary_mnemonic, .description = primary_description },
            .{
                .mnemonic = self.mnemonic_sd_storage[0..self.mnemonic_sd_len],
                .description = self.description_sd_storage[0..self.description_sd_len],
            },
            .{
                .mnemonic = self.mnemonic_upper_storage[0..self.mnemonic_upper_len],
                .description = self.description_upper_storage[0..self.description_upper_len],
            },
            .{
                .mnemonic = self.mnemonic_lower_storage[0..self.mnemonic_lower_len],
                .description = self.description_lower_storage[0..self.description_lower_len],
            },
            .{
                .mnemonic = self.mnemonic_band_storage[0..self.mnemonic_band_len],
                .description = self.description_band_storage[0..self.description_band_len],
            },
        };
        build_metadata_mod.buildMetadata(
            out,
            .ultimate_bands,
            primary_mnemonic,
            primary_description,
            &texts,
        );
    }

    pub fn tryUpdate(self: *UltimateBands, sample: f64) Error!BandsOutput {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        if (math.isNan(sample)) {
            return unavailableOutput();
        }

        const center_value: f64 = if (self.samples_seen < passthrough_count)
            sample
        else
            (1.0 - self.c1) * sample +
                (2.0 * self.c1 - self.c2) * self.price_1 -
                (self.c1 + self.c3) * self.price_2 +
                self.c2 * self.output_1 +
                self.c3 * self.output_2;

        if (!math.isFinite(center_value)) {
            return error.NumericOverflow;
        }

        const residual = sample - center_value;
        const square = residual * residual;
        if (!math.isFinite(square)) {
            return error.NumericOverflow;
        }

        const prospective_count = self.samples_seen + 1;
        var next_sd = self.persistent_sd;
        var computed: BandsOutput = undefined;

        if (prospective_count < self.resolved.length) {
            const nan = math.nan(f64);
            computed = .{
                .center = center_value,
                .standard_deviation = nan,
                .upper = nan,
                .lower = nan,
            };
        } else {
            var sum_squares: f64 = 0.0;
            sum_squares += square;
            var cursor = self.ring_head;
            for (1..self.resolved.length) |_| {
                cursor = if (cursor == 0) self.resolved.length - 1 else cursor - 1;
                sum_squares += self.squares_ring[cursor];
            }
            if (!math.isFinite(sum_squares)) {
                return error.NumericOverflow;
            }

            if (sum_squares != 0.0) {
                const denom: f64 = @floatFromInt(self.resolved.length);
                next_sd = @sqrt(sum_squares / denom);
            }

            const displacement = self.resolved.num_standard_deviations * next_sd;
            const upper_value = center_value + displacement;
            const lower_value = center_value - displacement;
            if (!math.isFinite(upper_value) or !math.isFinite(lower_value)) {
                return error.NumericOverflow;
            }
            computed = .{
                .center = center_value,
                .standard_deviation = next_sd,
                .upper = upper_value,
                .lower = lower_value,
            };
        }

        self.price_2 = self.price_1;
        self.price_1 = sample;
        self.output_2 = self.output_1;
        self.output_1 = center_value;
        self.squares_ring[self.ring_head] = square;
        self.ring_head = if (self.ring_head + 1 == self.resolved.length) 0 else self.ring_head + 1;
        self.persistent_sd = next_sd;
        self.samples_seen = prospective_count;
        self.last_output = computed;
        return computed;
    }

    pub fn update(self: *UltimateBands, sample: f64) BandsOutput {
        return self.tryUpdate(sample) catch @panic("UltimateBands.update failed");
    }

    pub const updateSample = update;

    fn wrapEntity(time: i64, computed: BandsOutput) OutputArray {
        var arr = OutputArray{};
        arr.append(.{ .scalar = .{ .time = time, .value = computed.center } });
        arr.append(.{ .scalar = .{ .time = time, .value = computed.standard_deviation } });
        arr.append(.{ .scalar = .{ .time = time, .value = computed.upper } });
        arr.append(.{ .scalar = .{ .time = time, .value = computed.lower } });
        if (math.isNan(computed.lower) or math.isNan(computed.upper)) {
            arr.append(.{ .band = Band.empty(time) });
        } else {
            arr.append(.{ .band = Band.new(time, computed.lower, computed.upper) });
        }
        return arr;
    }

    pub fn updateScalar(self: *UltimateBands, sample: *const Scalar) OutputArray {
        return wrapEntity(sample.time, self.update(sample.value));
    }

    pub fn updateBar(self: *UltimateBands, sample: *const Bar) OutputArray {
        return wrapEntity(sample.time, self.update(self.bar_func(sample.*)));
    }

    pub fn updateQuote(self: *UltimateBands, sample: *const Quote) OutputArray {
        return wrapEntity(sample.time, self.update(self.quote_func(sample.*)));
    }

    pub fn updateTrade(self: *UltimateBands, sample: *const Trade) OutputArray {
        return wrapEntity(sample.time, self.update(self.trade_func(sample.*)));
    }

    pub fn indicator(self: *UltimateBands) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(UltimateBands);
};

const testing = std.testing;
const testdata = @import("testdata.zig");

const fixture_tolerance: f64 = 5e-12;

fn expectCloseOrNan(actual: f64, expected: f64, tolerance: f64) !void {
    if (math.isNan(expected)) {
        try testing.expect(math.isNan(actual));
        return;
    }
    try testing.expect(math.isFinite(actual));
    try testing.expect(@abs(actual - expected) <= tolerance);
}

fn verifyReferenceCase(
    params: Params,
    input_close: *const [252]f64,
    expected_center: *const [252]f64,
    expected_sd: *const [252]f64,
    expected_upper: *const [252]f64,
    expected_lower: *const [252]f64,
) !void {
    var instance = try UltimateBands.init(testing.allocator, params);
    defer instance.deinit();

    const expected_warmup: usize = @intCast(params.length - 1);
    try testing.expectEqual(expected_warmup, instance.warmupBars());

    for (input_close, 0..) |close_price, bar_index| {
        const computed = instance.update(close_price);
        try testing.expectEqual(bar_index >= expected_warmup, instance.isPrimed());
        try expectCloseOrNan(computed.center, expected_center[bar_index], fixture_tolerance);
        try expectCloseOrNan(computed.standard_deviation, expected_sd[bar_index], fixture_tolerance);
        try expectCloseOrNan(computed.upper, expected_upper[bar_index], fixture_tolerance);
        try expectCloseOrNan(computed.lower, expected_lower[bar_index], fixture_tolerance);
    }
}

test "ultimate bands all twelve reference fixtures" {
    const input_close = testdata.testInput();

    try verifyReferenceCase(.{ .length = 20, .num_standard_deviations = 1.0 }, &input_close, &testdata.expectedL20_M1_CENTER(), &testdata.expectedL20_M1_SD(), &testdata.expectedL20_M1_UPPER(), &testdata.expectedL20_M1_LOWER());
    try verifyReferenceCase(.{ .length = 1, .num_standard_deviations = 1.0 }, &input_close, &testdata.expectedL1_M1_CENTER(), &testdata.expectedL1_M1_SD(), &testdata.expectedL1_M1_UPPER(), &testdata.expectedL1_M1_LOWER());
    try verifyReferenceCase(.{ .length = 2, .num_standard_deviations = 1.0 }, &input_close, &testdata.expectedL2_M1_CENTER(), &testdata.expectedL2_M1_SD(), &testdata.expectedL2_M1_UPPER(), &testdata.expectedL2_M1_LOWER());
    try verifyReferenceCase(.{ .length = 3, .num_standard_deviations = 1.0 }, &input_close, &testdata.expectedL3_M1_CENTER(), &testdata.expectedL3_M1_SD(), &testdata.expectedL3_M1_UPPER(), &testdata.expectedL3_M1_LOWER());
    try verifyReferenceCase(.{ .length = 5, .num_standard_deviations = 1.0 }, &input_close, &testdata.expectedL5_M1_CENTER(), &testdata.expectedL5_M1_SD(), &testdata.expectedL5_M1_UPPER(), &testdata.expectedL5_M1_LOWER());
    try verifyReferenceCase(.{ .length = 8, .num_standard_deviations = 1.0 }, &input_close, &testdata.expectedL8_M1_CENTER(), &testdata.expectedL8_M1_SD(), &testdata.expectedL8_M1_UPPER(), &testdata.expectedL8_M1_LOWER());
    try verifyReferenceCase(.{ .length = 40, .num_standard_deviations = 1.0 }, &input_close, &testdata.expectedL40_M1_CENTER(), &testdata.expectedL40_M1_SD(), &testdata.expectedL40_M1_UPPER(), &testdata.expectedL40_M1_LOWER());
    try verifyReferenceCase(.{ .length = 60, .num_standard_deviations = 1.0 }, &input_close, &testdata.expectedL60_M1_CENTER(), &testdata.expectedL60_M1_SD(), &testdata.expectedL60_M1_UPPER(), &testdata.expectedL60_M1_LOWER());
    try verifyReferenceCase(.{ .length = 252, .num_standard_deviations = 1.0 }, &input_close, &testdata.expectedL252_M1_CENTER(), &testdata.expectedL252_M1_SD(), &testdata.expectedL252_M1_UPPER(), &testdata.expectedL252_M1_LOWER());
    try verifyReferenceCase(.{ .length = 20, .num_standard_deviations = 0.0 }, &input_close, &testdata.expectedL20_M0_CENTER(), &testdata.expectedL20_M0_SD(), &testdata.expectedL20_M0_UPPER(), &testdata.expectedL20_M0_LOWER());
    try verifyReferenceCase(.{ .length = 20, .num_standard_deviations = 0.5 }, &input_close, &testdata.expectedL20_M0_5_CENTER(), &testdata.expectedL20_M0_5_SD(), &testdata.expectedL20_M0_5_UPPER(), &testdata.expectedL20_M0_5_LOWER());
    try verifyReferenceCase(.{ .length = 20, .num_standard_deviations = 2.0 }, &input_close, &testdata.expectedL20_M2_CENTER(), &testdata.expectedL20_M2_SD(), &testdata.expectedL20_M2_UPPER(), &testdata.expectedL20_M2_LOWER());
}

test "ultimate bands mnemonics metadata and descriptor" {
    var buffer: [96]u8 = undefined;
    try testing.expectEqualStrings("ulb(20, 1)", try mnemonic(&buffer, defaultParams()));
    try testing.expectEqualStrings("ulb-sd(20, 1)", try standardDeviationMnemonic(&buffer, defaultParams()));
    try testing.expectEqualStrings("ulb-upper(20, 1)", try upperMnemonic(&buffer, defaultParams()));
    try testing.expectEqualStrings("ulb-lower(20, 1)", try lowerMnemonic(&buffer, defaultParams()));
    try testing.expectEqualStrings("ulb-band(20, 1)", try bandMnemonic(&buffer, defaultParams()));

    try testing.expectEqualStrings("ulb(20, 0.5)", try mnemonic(&buffer, .{ .length = 20, .num_standard_deviations = 0.5 }));
    try testing.expectEqualStrings("ulb(20, 0)", try mnemonic(&buffer, .{ .length = 20, .num_standard_deviations = -0.0 }));
    try testing.expectEqualStrings("ulb(20, 1, hl/2)", try mnemonic(&buffer, .{ .bar_component = .median }));
    try testing.expectEqualStrings("ulb(20, 1, b)", try mnemonic(&buffer, .{ .quote_component = .bid }));
    try testing.expectEqualStrings("ulb(20, 1, v)", try mnemonic(&buffer, .{ .trade_component = .volume }));
    try testing.expectEqualStrings("ulb(20, 1, h, a)", try mnemonic(&buffer, .{ .bar_component = .high, .quote_component = .ask }));
    try testing.expectEqualStrings("ulb(20, 1, l, v)", try mnemonic(&buffer, .{ .bar_component = .low, .trade_component = .volume }));
    try testing.expectEqualStrings("ulb(20, 1, (bas+abs)/(bs+as), v)", try mnemonic(&buffer, .{ .quote_component = .weighted_mid, .trade_component = .volume }));

    var instance = try UltimateBands.initDefault(testing.allocator);
    defer instance.deinit();

    var meta: Metadata = undefined;
    instance.getMetadata(&meta);
    try testing.expectEqual(Identifier.ultimate_bands, meta.identifier);
    try testing.expectEqual(@as(usize, 5), meta.outputs_len);
    try testing.expectEqual(@as(u16, @intFromEnum(UltimateBandsOutput.center)), meta.outputs_buf[0].kind);
    try testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[0].shape);
    try testing.expectEqual(@as(u16, @intFromEnum(UltimateBandsOutput.band)), meta.outputs_buf[4].kind);
    try testing.expectEqual(shape_mod.Shape.band, meta.outputs_buf[4].shape);

    const desc_ptr = descriptor_mod.descriptorOf(.ultimate_bands);
    try testing.expect(desc_ptr != null);
    try testing.expectEqualStrings("John Ehlers", desc_ptr.?.family);
    try testing.expectEqual(adaptivity_mod.Adaptivity.static_, desc_ptr.?.adaptivity);
    try testing.expectEqual(input_requirement_mod.InputRequirement.scalar_input, desc_ptr.?.input_requirement);
    try testing.expectEqual(volume_usage_mod.VolumeUsage.no_volume, desc_ptr.?.volume_usage);
    try testing.expectEqual(role_mod.Role.smoother, desc_ptr.?.outputs[0].role);
    try testing.expectEqual(pane_mod.Pane.own, desc_ptr.?.outputs[1].pane);
    try testing.expectEqual(shape_mod.Shape.band, desc_ptr.?.outputs[4].shape);
}

test "ultimate bands validation nan reset and entities" {
    try testing.expectError(error.InvalidLength, UltimateBands.init(testing.allocator, .{ .length = 0 }));
    try testing.expectError(error.InvalidNumStandardDeviations, UltimateBands.init(testing.allocator, .{ .num_standard_deviations = -0.5 }));
    try testing.expectError(error.InvalidNumStandardDeviations, UltimateBands.init(testing.allocator, .{ .num_standard_deviations = math.nan(f64) }));
    try testing.expectError(error.InvalidNumStandardDeviations, UltimateBands.init(testing.allocator, .{ .num_standard_deviations = math.inf(f64) }));

    const input_close = testdata.testInput();
    const input_open = testdata.testOpen();
    const input_high = testdata.testHigh();
    const input_low = testdata.testLow();

    var first = try UltimateBands.initDefault(testing.allocator);
    defer first.deinit();
    var second = try UltimateBands.initDefault(testing.allocator);
    defer second.deinit();

    for (0..25) |bar_index| {
        _ = first.update(input_close[bar_index]);
        _ = second.update(input_close[bar_index]);
    }

    const missing = first.update(math.nan(f64));
    try testing.expect(math.isNan(missing.center));
    try testing.expect(math.isNan(missing.standard_deviation));
    try testing.expectError(error.InvalidSample, first.tryUpdate(math.inf(f64)));

    const next_first = first.update(input_close[25]);
    const next_second = second.update(input_close[25]);
    try testing.expectEqual(next_second.center, next_first.center);
    try testing.expectEqual(next_second.standard_deviation, next_first.standard_deviation);

    first.reset();
    try testing.expect(!first.isPrimed());
    try testing.expectEqual(@as(usize, 0), first.samplesSeen());

    var fresh = try UltimateBands.initDefault(testing.allocator);
    defer fresh.deinit();
    for (input_close) |close_price| {
        const replayed = first.update(close_price);
        const expected = fresh.update(close_price);
        try expectCloseOrNan(replayed.center, expected.center, 0.0);
        try expectCloseOrNan(replayed.standard_deviation, expected.standard_deviation, 0.0);
        try expectCloseOrNan(replayed.upper, expected.upper, 0.0);
        try expectCloseOrNan(replayed.lower, expected.lower, 0.0);
    }

    var entity_indicator = try UltimateBands.init(testing.allocator, .{
        .length = 3,
        .num_standard_deviations = 1.0,
        .bar_component = .median,
    });
    defer entity_indicator.deinit();

    const timestamp: i64 = 1714521600;
    const out0 = entity_indicator.updateBar(&.{
        .time = timestamp,
        .open = input_open[0],
        .high = input_high[0],
        .low = input_low[0],
        .close = input_close[0],
        .volume = 100.0,
    });
    try testing.expectEqual(@as(usize, 5), out0.slice().len);
    try testing.expect(out0.slice()[4].band.isEmpty());

    _ = entity_indicator.updateQuote(&.{ .time = timestamp, .bid_price = 99.0, .ask_price = 101.0, .bid_size = 10.0, .ask_size = 10.0 });
    const out2 = entity_indicator.updateTrade(&.{ .time = timestamp, .price = 102.0, .volume = 25.0 });
    try testing.expect(!out2.slice()[4].band.isEmpty());
    try testing.expectEqual(out2.slice()[3].scalar.value, out2.slice()[4].band.lower);
    try testing.expectEqual(out2.slice()[2].scalar.value, out2.slice()[4].band.upper);

    const out3 = entity_indicator.updateScalar(&.{ .time = timestamp, .value = 105.0 });
    try testing.expect(!out3.slice()[4].band.isEmpty());
}
