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

pub const default_period1: f64 = 40.0;
pub const default_period2: f64 = 60.0;
pub const default_rms_window: i32 = 50;
const min_period_exclusive: f64 = 2.5;
const min_rms_window: i32 = 1;
const heuristic_alpha_factor: f64 = 5.0;
const mnemonic_buffer_size: usize = 96;
const description_buffer_size: usize = 160;

/// Output indices for Ehlers' Super Passband Filter (SPBF).
pub const SuperPassbandFilterOutput = enum(u8) {
    passband = 1,
    rms = 2,
    negative_rms = 3,
    band = 4,
};

/// Parameters to create a `SuperPassbandFilter` instance.
///
/// Defaults correspond to Ehlers' July 2016 Super Passband Filter settings.
pub const SuperPassbandFilterParams = struct {
    period1: f64 = default_period1,
    period2: f64 = default_period2,
    rms_window: i32 = default_rms_window,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = SuperPassbandFilterParams;

pub fn defaultParams() SuperPassbandFilterParams {
    return .{};
}

pub const Error = error{
    InvalidPeriod1,
    InvalidPeriod2,
    InvalidRmsWindow,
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
    params: SuperPassbandFilterParams,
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

    return std.fmt.bufPrint(buffer, "{s}({d}, {d}, {d}{s})", .{
        prefix,
        normalizeZero(params.period1),
        normalizeZero(params.period2),
        params.rms_window,
        comp_suffix,
    }) catch return error.MnemonicTooLong;
}

/// Builds the primary passband mnemonic into `buffer`.
pub fn mnemonic(buffer: []u8, params: SuperPassbandFilterParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "spbf", params);
}

/// Builds the positive RMS (+RMS) mnemonic into `buffer`.
pub fn rmsMnemonic(buffer: []u8, params: SuperPassbandFilterParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "spbf-rms", params);
}

/// Builds the negative RMS (-RMS) mnemonic into `buffer`.
pub fn negativeRmsMnemonic(buffer: []u8, params: SuperPassbandFilterParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "spbf-neg-rms", params);
}

/// Builds the composite (-RMS, +RMS) band mnemonic into `buffer`.
pub fn bandMnemonic(buffer: []u8, params: SuperPassbandFilterParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "spbf-band", params);
}

/// Three scalar outputs emitted per sample by `SuperPassbandFilter`.
pub const PassbandOutput = struct {
    passband: f64,
    rms: f64,
    negative_rms: f64,
};

/// Immutable snapshot of committed internal `SuperPassbandFilter` state.
pub const SuperPassbandFilterState = struct {
    accepted_samples: usize,
    price1: f64,
    pb1: f64,
    pb2: f64,
};

pub const ResolvedParams = struct {
    period1: f64,
    period2: f64,
    rms_window: usize,
};

fn unavailableOutput() PassbandOutput {
    const nan = math.nan(f64);
    return .{
        .passband = nan,
        .rms = nan,
        .negative_rms = nan,
    };
}

/// John F. Ehlers' Super Passband Filter (SPBF) indicator (TASC July 2016).
pub const SuperPassbandFilter = struct {
    allocator: std.mem.Allocator,
    resolved: ResolvedParams,
    prime_count: usize,
    q1: f64,
    q2: f64,
    input0: f64,
    input1: f64,
    feedback1: f64,
    feedback2: f64,

    samples_seen: usize = 0,
    price1: f64 = 0.0,
    pb1: f64 = 0.0,
    pb2: f64 = 0.0,
    rms_ring: []f64,
    ring_head: usize = 0,
    last_output: PassbandOutput,

    bar_func: bar_component.BarFunc,
    quote_func: quote_component.QuoteFunc,
    trade_func: trade_component.TradeFunc,

    mnemonic_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [description_buffer_size]u8 = undefined,
    description_len: usize = 0,

    mnemonic_rms_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_rms_len: usize = 0,
    description_rms_storage: [description_buffer_size]u8 = undefined,
    description_rms_len: usize = 0,

    mnemonic_negative_rms_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_negative_rms_len: usize = 0,
    description_negative_rms_storage: [description_buffer_size]u8 = undefined,
    description_negative_rms_len: usize = 0,

    mnemonic_band_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_band_len: usize = 0,
    description_band_storage: [description_buffer_size]u8 = undefined,
    description_band_len: usize = 0,

    pub fn init(
        allocator: std.mem.Allocator,
        params: SuperPassbandFilterParams,
    ) Error!SuperPassbandFilter {
        if (!math.isFinite(params.period1) or params.period1 <= min_period_exclusive) {
            return error.InvalidPeriod1;
        }
        if (!math.isFinite(params.period2) or params.period2 <= min_period_exclusive) {
            return error.InvalidPeriod2;
        }
        if (params.rms_window < min_rms_window) {
            return error.InvalidRmsWindow;
        }

        const window_usize: usize = @intCast(params.rms_window);
        const prime_count: usize = @max(2, window_usize);

        const a1 = heuristic_alpha_factor / params.period1;
        const a2 = heuristic_alpha_factor / params.period2;
        const q1 = 1.0 - a1;
        const q2 = 1.0 - a2;
        const input0 = a1 - a2;
        const input1 = a2 * q1 - a1 * q2;
        const feedback1 = q1 + q2;
        const feedback2 = q1 * q2;

        const bar_comp = params.bar_component orelse bar_component.default_bar_component;
        const quote_comp = params.quote_component orelse quote_component.default_quote_component;
        const trade_comp = params.trade_component orelse trade_component.default_trade_component;

        var mnemonic_storage: [mnemonic_buffer_size]u8 = undefined;
        const primary_mnemonic = try mnemonic(&mnemonic_storage, params);
        var description_storage: [description_buffer_size]u8 = undefined;
        const primary_description = std.fmt.bufPrint(
            &description_storage,
            "Super Passband Filter {s}",
            .{primary_mnemonic},
        ) catch return error.MnemonicTooLong;

        var mnemonic_rms_storage: [mnemonic_buffer_size]u8 = undefined;
        const rms_mnemonic = try rmsMnemonic(&mnemonic_rms_storage, params);
        var description_rms_storage: [description_buffer_size]u8 = undefined;
        const rms_description = std.fmt.bufPrint(
            &description_rms_storage,
            "Super Passband Filter RMS {s}",
            .{rms_mnemonic},
        ) catch return error.MnemonicTooLong;

        var mnemonic_negative_rms_storage: [mnemonic_buffer_size]u8 = undefined;
        const negative_rms_mnemonic = try negativeRmsMnemonic(&mnemonic_negative_rms_storage, params);
        var description_negative_rms_storage: [description_buffer_size]u8 = undefined;
        const negative_rms_description = std.fmt.bufPrint(
            &description_negative_rms_storage,
            "Super Passband Filter negative RMS {s}",
            .{negative_rms_mnemonic},
        ) catch return error.MnemonicTooLong;

        var mnemonic_band_storage: [mnemonic_buffer_size]u8 = undefined;
        const band_mnemonic = try bandMnemonic(&mnemonic_band_storage, params);
        var description_band_storage: [description_buffer_size]u8 = undefined;
        const band_description = std.fmt.bufPrint(
            &description_band_storage,
            "Super Passband Filter band {s}",
            .{band_mnemonic},
        ) catch return error.MnemonicTooLong;

        const rms_ring = allocator.alloc(f64, window_usize) catch return error.OutOfMemory;
        @memset(rms_ring, 0.0);

        return .{
            .allocator = allocator,
            .resolved = .{
                .period1 = params.period1,
                .period2 = params.period2,
                .rms_window = window_usize,
            },
            .prime_count = prime_count,
            .q1 = q1,
            .q2 = q2,
            .input0 = input0,
            .input1 = input1,
            .feedback1 = feedback1,
            .feedback2 = feedback2,
            .rms_ring = rms_ring,
            .last_output = unavailableOutput(),
            .bar_func = bar_component.componentValue(bar_comp),
            .quote_func = quote_component.componentValue(quote_comp),
            .trade_func = trade_component.componentValue(trade_comp),
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = primary_mnemonic.len,
            .description_storage = description_storage,
            .description_len = primary_description.len,
            .mnemonic_rms_storage = mnemonic_rms_storage,
            .mnemonic_rms_len = rms_mnemonic.len,
            .description_rms_storage = description_rms_storage,
            .description_rms_len = rms_description.len,
            .mnemonic_negative_rms_storage = mnemonic_negative_rms_storage,
            .mnemonic_negative_rms_len = negative_rms_mnemonic.len,
            .description_negative_rms_storage = description_negative_rms_storage,
            .description_negative_rms_len = negative_rms_description.len,
            .mnemonic_band_storage = mnemonic_band_storage,
            .mnemonic_band_len = band_mnemonic.len,
            .description_band_storage = description_band_storage,
            .description_band_len = band_description.len,
        };
    }

    pub fn initDefault(allocator: std.mem.Allocator) Error!SuperPassbandFilter {
        return init(allocator, defaultParams());
    }

    pub fn deinit(self: *SuperPassbandFilter) void {
        self.allocator.free(self.rms_ring);
    }

    pub fn fixSlices(self: *SuperPassbandFilter) void {
        _ = self;
    }

    pub fn reset(self: *SuperPassbandFilter) void {
        self.samples_seen = 0;
        self.price1 = 0.0;
        self.pb1 = 0.0;
        self.pb2 = 0.0;
        @memset(self.rms_ring, 0.0);
        self.ring_head = 0;
        self.last_output = unavailableOutput();
    }

    pub fn mnemonicText(self: *const SuperPassbandFilter) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    pub fn descriptionText(self: *const SuperPassbandFilter) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn parameters(self: *const SuperPassbandFilter) ResolvedParams {
        return self.resolved;
    }

    pub fn period1(self: *const SuperPassbandFilter) f64 {
        return self.resolved.period1;
    }

    pub fn period2(self: *const SuperPassbandFilter) f64 {
        return self.resolved.period2;
    }

    pub fn rmsWindow(self: *const SuperPassbandFilter) usize {
        return self.resolved.rms_window;
    }

    pub fn passbandWarmupBars(self: *const SuperPassbandFilter) usize {
        _ = self;
        return 1;
    }

    pub fn rmsWarmupBars(self: *const SuperPassbandFilter) usize {
        return if (self.resolved.rms_window <= 2) 1 else self.resolved.rms_window - 1;
    }

    pub fn warmupBars(self: *const SuperPassbandFilter) usize {
        return self.rmsWarmupBars();
    }

    pub fn samplesSeen(self: *const SuperPassbandFilter) usize {
        return self.samples_seen;
    }

    pub fn passband(self: *const SuperPassbandFilter) f64 {
        return self.last_output.passband;
    }

    pub fn rms(self: *const SuperPassbandFilter) f64 {
        return self.last_output.rms;
    }

    pub fn negativeRms(self: *const SuperPassbandFilter) f64 {
        return self.last_output.negative_rms;
    }

    pub fn output(self: *const SuperPassbandFilter) PassbandOutput {
        return self.last_output;
    }

    pub fn state(self: *const SuperPassbandFilter) SuperPassbandFilterState {
        return .{
            .accepted_samples = self.samples_seen,
            .price1 = self.price1,
            .pb1 = self.pb1,
            .pb2 = self.pb2,
        };
    }

    pub fn isPassbandPrimed(self: *const SuperPassbandFilter) bool {
        return self.samples_seen >= 2;
    }

    pub fn isPrimed(self: *const SuperPassbandFilter) bool {
        return self.samples_seen >= self.prime_count;
    }

    pub fn getMetadata(self: *const SuperPassbandFilter, out: *Metadata) void {
        const primary_mnemonic = self.mnemonicText();
        const primary_description = self.descriptionText();
        const texts = [_]build_metadata_mod.OutputText{
            .{ .mnemonic = primary_mnemonic, .description = primary_description },
            .{
                .mnemonic = self.mnemonic_rms_storage[0..self.mnemonic_rms_len],
                .description = self.description_rms_storage[0..self.description_rms_len],
            },
            .{
                .mnemonic = self.mnemonic_negative_rms_storage[0..self.mnemonic_negative_rms_len],
                .description = self.description_negative_rms_storage[0..self.description_negative_rms_len],
            },
            .{
                .mnemonic = self.mnemonic_band_storage[0..self.mnemonic_band_len],
                .description = self.description_band_storage[0..self.description_band_len],
            },
        };
        build_metadata_mod.buildMetadata(
            out,
            .super_passband_filter,
            primary_mnemonic,
            primary_description,
            &texts,
        );
    }

    pub fn tryUpdate(self: *SuperPassbandFilter, sample: f64) Error!PassbandOutput {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        if (math.isNan(sample)) {
            return unavailableOutput();
        }

        const pb: f64 = if (self.samples_seen == 0)
            0.0
        else
            self.input0 * sample +
                self.input1 * self.price1 +
                self.feedback1 * self.pb1 -
                self.feedback2 * self.pb2;

        if (!math.isFinite(pb)) {
            return error.NumericOverflow;
        }

        const prospective_count = self.samples_seen + 1;
        var rms_value: f64 = math.nan(f64);
        if (prospective_count >= self.prime_count) {
            var sum_squares: f64 = 0.0 + pb * pb;
            var cursor = self.ring_head;
            for (1..self.resolved.rms_window) |_| {
                cursor = if (cursor == 0) self.resolved.rms_window - 1 else cursor - 1;
                const entry = self.rms_ring[cursor];
                sum_squares = sum_squares + entry * entry;
            }
            if (!math.isFinite(sum_squares)) {
                return error.NumericOverflow;
            }
            const denom: f64 = @floatFromInt(self.resolved.rms_window);
            rms_value = @sqrt(sum_squares / denom);
        }

        self.rms_ring[self.ring_head] = pb;
        self.ring_head = if (self.ring_head + 1 == self.resolved.rms_window) 0 else self.ring_head + 1;
        self.price1 = sample;
        self.pb2 = self.pb1;
        self.pb1 = pb;
        self.samples_seen = prospective_count;

        const computed = PassbandOutput{
            .passband = if (prospective_count >= 2) pb else math.nan(f64),
            .rms = rms_value,
            .negative_rms = -rms_value,
        };
        self.last_output = computed;
        return computed;
    }

    pub fn update(self: *SuperPassbandFilter, sample: f64) PassbandOutput {
        return self.tryUpdate(sample) catch @panic("SuperPassbandFilter.update failed");
    }

    pub const updateSample = update;

    fn wrapEntity(time: i64, computed: PassbandOutput) OutputArray {
        var arr = OutputArray{};
        arr.append(.{ .scalar = .{ .time = time, .value = computed.passband } });
        arr.append(.{ .scalar = .{ .time = time, .value = computed.rms } });
        arr.append(.{ .scalar = .{ .time = time, .value = computed.negative_rms } });
        if (math.isNan(computed.negative_rms) or math.isNan(computed.rms)) {
            arr.append(.{ .band = Band.empty(time) });
        } else {
            arr.append(.{ .band = Band.new(time, computed.negative_rms, computed.rms) });
        }
        return arr;
    }

    pub fn updateScalar(self: *SuperPassbandFilter, sample: *const Scalar) OutputArray {
        return wrapEntity(sample.time, self.update(sample.value));
    }

    pub fn updateBar(self: *SuperPassbandFilter, sample: *const Bar) OutputArray {
        return wrapEntity(sample.time, self.update(self.bar_func(sample.*)));
    }

    pub fn updateQuote(self: *SuperPassbandFilter, sample: *const Quote) OutputArray {
        return wrapEntity(sample.time, self.update(self.quote_func(sample.*)));
    }

    pub fn updateTrade(self: *SuperPassbandFilter, sample: *const Trade) OutputArray {
        return wrapEntity(sample.time, self.update(self.trade_func(sample.*)));
    }

    pub fn indicator(self: *SuperPassbandFilter) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(SuperPassbandFilter);
};

const testing = std.testing;
const testdata = @import("testdata.zig");

const fixture_tolerance: f64 = 1e-13;

fn expectCloseOrNan(actual: f64, expected: f64, tolerance: f64) !void {
    if (math.isNan(expected)) {
        try testing.expect(math.isNan(actual));
        return;
    }
    try testing.expect(!math.isNan(actual));
    try testing.expectApproxEqAbs(expected, actual, tolerance);
}

const ReferenceCase = struct {
    params: SuperPassbandFilterParams,
    expected_pb: [252]f64,
    expected_rms: [252]f64,
    expected_neg_rms: [252]f64,
};

test "super passband filter matches all twenty reference cases" {
    const closes = testdata.testInput();
    const cases = [_]ReferenceCase{
        .{ .params = .{ .period1 = 2.6, .period2 = 10, .rms_window = 50 }, .expected_pb = testdata.expectedP12_6_P210_W50_PB(), .expected_rms = testdata.expectedP12_6_P210_W50_RMS(), .expected_neg_rms = testdata.expectedP12_6_P210_W50_NEG_RMS() },
        .{ .params = .{ .period1 = 3, .period2 = 4, .rms_window = 50 }, .expected_pb = testdata.expectedP13_P24_W50_PB(), .expected_rms = testdata.expectedP13_P24_W50_RMS(), .expected_neg_rms = testdata.expectedP13_P24_W50_NEG_RMS() },
        .{ .params = .{ .period1 = 4, .period2 = 3, .rms_window = 50 }, .expected_pb = testdata.expectedP14_P23_W50_PB(), .expected_rms = testdata.expectedP14_P23_W50_RMS(), .expected_neg_rms = testdata.expectedP14_P23_W50_NEG_RMS() },
        .{ .params = .{ .period1 = 5, .period2 = 10, .rms_window = 50 }, .expected_pb = testdata.expectedP15_P210_W50_PB(), .expected_rms = testdata.expectedP15_P210_W50_RMS(), .expected_neg_rms = testdata.expectedP15_P210_W50_NEG_RMS() },
        .{ .params = .{ .period1 = 10, .period2 = 20, .rms_window = 50 }, .expected_pb = testdata.expectedP110_P220_W50_PB(), .expected_rms = testdata.expectedP110_P220_W50_RMS(), .expected_neg_rms = testdata.expectedP110_P220_W50_NEG_RMS() },
        .{ .params = .{ .period1 = 20, .period2 = 40, .rms_window = 50 }, .expected_pb = testdata.expectedP120_P240_W50_PB(), .expected_rms = testdata.expectedP120_P240_W50_RMS(), .expected_neg_rms = testdata.expectedP120_P240_W50_NEG_RMS() },
        .{ .params = .{ .period1 = 40, .period2 = 60, .rms_window = 50 }, .expected_pb = testdata.expectedP140_P260_W50_PB(), .expected_rms = testdata.expectedP140_P260_W50_RMS(), .expected_neg_rms = testdata.expectedP140_P260_W50_NEG_RMS() },
        .{ .params = .{ .period1 = 60, .period2 = 40, .rms_window = 50 }, .expected_pb = testdata.expectedP160_P240_W50_PB(), .expected_rms = testdata.expectedP160_P240_W50_RMS(), .expected_neg_rms = testdata.expectedP160_P240_W50_NEG_RMS() },
        .{ .params = .{ .period1 = 40, .period2 = 40, .rms_window = 50 }, .expected_pb = testdata.expectedP140_P240_W50_PB(), .expected_rms = testdata.expectedP140_P240_W50_RMS(), .expected_neg_rms = testdata.expectedP140_P240_W50_NEG_RMS() },
        .{ .params = .{ .period1 = 40, .period2 = 41, .rms_window = 50 }, .expected_pb = testdata.expectedP140_P241_W50_PB(), .expected_rms = testdata.expectedP140_P241_W50_RMS(), .expected_neg_rms = testdata.expectedP140_P241_W50_NEG_RMS() },
        .{ .params = .{ .period1 = 40.5, .period2 = 60.5, .rms_window = 50 }, .expected_pb = testdata.expectedP140_5_P260_5_W50_PB(), .expected_rms = testdata.expectedP140_5_P260_5_W50_RMS(), .expected_neg_rms = testdata.expectedP140_5_P260_5_W50_NEG_RMS() },
        .{ .params = .{ .period1 = 80, .period2 = 120, .rms_window = 50 }, .expected_pb = testdata.expectedP180_P2120_W50_PB(), .expected_rms = testdata.expectedP180_P2120_W50_RMS(), .expected_neg_rms = testdata.expectedP180_P2120_W50_NEG_RMS() },
        .{ .params = .{ .period1 = 150, .period2 = 200, .rms_window = 50 }, .expected_pb = testdata.expectedP1150_P2200_W50_PB(), .expected_rms = testdata.expectedP1150_P2200_W50_RMS(), .expected_neg_rms = testdata.expectedP1150_P2200_W50_NEG_RMS() },
        .{ .params = .{ .period1 = 200, .period2 = 252, .rms_window = 50 }, .expected_pb = testdata.expectedP1200_P2252_W50_PB(), .expected_rms = testdata.expectedP1200_P2252_W50_RMS(), .expected_neg_rms = testdata.expectedP1200_P2252_W50_NEG_RMS() },
        .{ .params = .{ .period1 = 40, .period2 = 60, .rms_window = 1 }, .expected_pb = testdata.expectedP140_P260_W1_PB(), .expected_rms = testdata.expectedP140_P260_W1_RMS(), .expected_neg_rms = testdata.expectedP140_P260_W1_NEG_RMS() },
        .{ .params = .{ .period1 = 40, .period2 = 60, .rms_window = 2 }, .expected_pb = testdata.expectedP140_P260_W2_PB(), .expected_rms = testdata.expectedP140_P260_W2_RMS(), .expected_neg_rms = testdata.expectedP140_P260_W2_NEG_RMS() },
        .{ .params = .{ .period1 = 40, .period2 = 60, .rms_window = 10 }, .expected_pb = testdata.expectedP140_P260_W10_PB(), .expected_rms = testdata.expectedP140_P260_W10_RMS(), .expected_neg_rms = testdata.expectedP140_P260_W10_NEG_RMS() },
        .{ .params = .{ .period1 = 40, .period2 = 60, .rms_window = 100 }, .expected_pb = testdata.expectedP140_P260_W100_PB(), .expected_rms = testdata.expectedP140_P260_W100_RMS(), .expected_neg_rms = testdata.expectedP140_P260_W100_NEG_RMS() },
        .{ .params = .{ .period1 = 40, .period2 = 60, .rms_window = 252 }, .expected_pb = testdata.expectedP140_P260_W252_PB(), .expected_rms = testdata.expectedP140_P260_W252_RMS(), .expected_neg_rms = testdata.expectedP140_P260_W252_NEG_RMS() },
        .{ .params = .{ .period1 = 40, .period2 = 60, .rms_window = 300 }, .expected_pb = testdata.expectedP140_P260_W300_PB(), .expected_rms = testdata.expectedP140_P260_W300_RMS(), .expected_neg_rms = testdata.expectedP140_P260_W300_NEG_RMS() },
    };

    for (cases) |rc| {
        var instance = try SuperPassbandFilter.init(testing.allocator, rc.params);
        defer instance.deinit();

        const window_usize: usize = @intCast(rc.params.rms_window);
        const expected_warmup: usize = if (window_usize <= 2) 1 else window_usize - 1;
        try testing.expectEqual(@as(usize, 1), instance.passbandWarmupBars());
        try testing.expectEqual(expected_warmup, instance.warmupBars());

        for (closes, 0..) |close_price, bar_index| {
            const computed = instance.update(close_price);
            try testing.expectEqual(bar_index >= 1, instance.isPassbandPrimed());
            try testing.expectEqual(bar_index >= expected_warmup, instance.isPrimed());
            try expectCloseOrNan(computed.passband, rc.expected_pb[bar_index], fixture_tolerance);
            try expectCloseOrNan(computed.rms, rc.expected_rms[bar_index], fixture_tolerance);
            try expectCloseOrNan(computed.negative_rms, rc.expected_neg_rms[bar_index], fixture_tolerance);
        }

        try expectCloseOrNan(instance.passband(), rc.expected_pb[251], fixture_tolerance);
        try expectCloseOrNan(instance.rms(), rc.expected_rms[251], fixture_tolerance);
        try expectCloseOrNan(instance.negativeRms(), rc.expected_neg_rms[251], fixture_tolerance);
    }
}

test "super passband filter mnemonics metadata validation reset and entities" {
    var storage: [96]u8 = undefined;
    try testing.expectEqualStrings("spbf(40, 60, 50)", try mnemonic(&storage, .{}));
    try testing.expectEqualStrings("spbf-rms(40, 60, 50)", try rmsMnemonic(&storage, .{}));
    try testing.expectEqualStrings("spbf-neg-rms(40, 60, 50)", try negativeRmsMnemonic(&storage, .{}));
    try testing.expectEqualStrings("spbf-band(40, 60, 50)", try bandMnemonic(&storage, .{}));
    try testing.expectEqualStrings("spbf(40.5, 60.5, 50)", try mnemonic(&storage, .{ .period1 = 40.5, .period2 = 60.5, .rms_window = 50 }));
    try testing.expectEqualStrings("spbf(40, 60, 50, hl/2)", try mnemonic(&storage, .{ .bar_component = .median }));
    try testing.expectEqualStrings("spbf-rms(40, 60, 50, b)", try rmsMnemonic(&storage, .{ .quote_component = .bid }));
    try testing.expectEqualStrings("spbf-neg-rms(40, 60, 50, v)", try negativeRmsMnemonic(&storage, .{ .trade_component = .volume }));
    try testing.expectEqualStrings("spbf-band(40, 60, 50, hlc/3, a)", try bandMnemonic(&storage, .{ .bar_component = .typical, .quote_component = .ask }));
    try testing.expectEqualStrings("spbf(40, 60, 50, o, v)", try mnemonic(&storage, .{ .bar_component = .open, .trade_component = .volume }));
    try testing.expectEqualStrings("spbf(40, 60, 50, (bbs+aas)/(bs+as), v)", try mnemonic(&storage, .{ .quote_component = .weighted, .trade_component = .volume }));
    try testing.expectEqualStrings("spbf(40, 60, 50, ohlc/4, a, v)", try mnemonic(&storage, .{ .bar_component = .average, .quote_component = .ask, .trade_component = .volume }));

    const descriptor = descriptor_mod.descriptorOf(.super_passband_filter).?;
    try testing.expectEqualStrings("John Ehlers", descriptor.family);
    try testing.expectEqual(adaptivity_mod.Adaptivity.static_, descriptor.adaptivity);
    try testing.expectEqual(input_requirement_mod.InputRequirement.scalar_input, descriptor.input_requirement);
    try testing.expectEqual(volume_usage_mod.VolumeUsage.no_volume, descriptor.volume_usage);
    try testing.expectEqual(@as(usize, 4), descriptor.outputs.len);
    try testing.expectEqual(role_mod.Role.oscillator, descriptor.outputs[0].role);
    try testing.expectEqual(pane_mod.Pane.own, descriptor.outputs[0].pane);

    var instance = try SuperPassbandFilter.initDefault(testing.allocator);
    defer instance.deinit();

    var meta: Metadata = undefined;
    instance.getMetadata(&meta);
    try testing.expectEqual(Identifier.super_passband_filter, meta.identifier);
    try testing.expectEqualStrings("spbf(40, 60, 50)", meta.mnemonic);
    try testing.expectEqual(@as(usize, 4), meta.outputs_len);
    try testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[0].shape);
    try testing.expectEqual(shape_mod.Shape.band, meta.outputs_buf[3].shape);

    try testing.expectError(Error.InvalidPeriod1, SuperPassbandFilter.init(testing.allocator, .{ .period1 = 2.5 }));
    try testing.expectError(Error.InvalidPeriod2, SuperPassbandFilter.init(testing.allocator, .{ .period2 = 2.5 }));
    try testing.expectError(Error.InvalidRmsWindow, SuperPassbandFilter.init(testing.allocator, .{ .rms_window = 0 }));

    const closes = testdata.testInput();
    for (closes[0..55]) |price| {
        _ = instance.update(price);
    }
    const snapshot = instance.state();
    const nan_out = instance.update(math.nan(f64));
    try testing.expect(math.isNan(nan_out.passband));
    try testing.expect(math.isNan(nan_out.rms));
    try testing.expectEqual(snapshot, instance.state());
    try testing.expectError(Error.InvalidSample, instance.tryUpdate(math.inf(f64)));
    try testing.expectEqual(snapshot, instance.state());

    instance.reset();
    try testing.expect(!instance.isPrimed());
    try testing.expectEqual(@as(usize, 0), instance.samplesSeen());

    var entity_ind = try SuperPassbandFilter.init(testing.allocator, .{
        .period1 = 10,
        .period2 = 20,
        .rms_window = 3,
        .bar_component = .median,
    });
    defer entity_ind.deinit();

    const opens = testdata.testOpen();
    const highs = testdata.testHigh();
    const lows = testdata.testLow();
    const bar0 = Bar{ .time = 1000, .open = opens[0], .high = highs[0], .low = lows[0], .close = closes[0], .volume = 1000 };
    const out0 = entity_ind.updateBar(&bar0);
    try testing.expectEqual(@as(usize, 4), out0.len);
    try testing.expect(out0.values[3].band.isEmpty());

    const quote1 = Quote{ .time = 2000, .bid_price = 99.0, .ask_price = 101.0, .bid_size = 10.0, .ask_size = 10.0 };
    const out1 = entity_ind.updateQuote(&quote1);
    try testing.expect(out1.values[3].band.isEmpty());

    const trade2 = Trade{ .time = 3000, .price = 104.0, .volume = 50.0 };
    const out2 = entity_ind.updateTrade(&trade2);
    try testing.expect(!out2.values[3].band.isEmpty());
    try testing.expectEqual(out2.values[2].scalar.value, out2.values[3].band.lower);
    try testing.expectEqual(out2.values[1].scalar.value, out2.values[3].band.upper);

    const scalar3 = Scalar{ .time = 4000, .value = 106.0 };
    const out3 = entity_ind.updateScalar(&scalar3);
    try testing.expect(!out3.values[3].band.isEmpty());
}
