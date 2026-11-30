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
const preaverage_length: usize = 4;
const passthrough_count: usize = 3;
const minimum_strength: f64 = 0.01;
const mnemonic_buffer_size: usize = 64;
const description_buffer_size: usize = 128;

pub const UltimateStrengthIndexOutput = enum(u8) {
    value = 1,
};

pub const UltimateStrengthIndexParams = struct {
    length: f64 = 14.0,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = UltimateStrengthIndexParams;

pub fn defaultParams() UltimateStrengthIndexParams {
    return .{};
}

pub const Error = error{
    InvalidLength,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
};

pub const UltimateStrengthIndexState = struct {
    accepted_samples: usize,
    previous_close: f64,
    next_index: usize,
    up_history: [preaverage_length]f64,
    down_history: [preaverage_length]f64,
    up_input_1: f64,
    up_input_2: f64,
    up_output_1: f64,
    up_output_2: f64,
    down_input_1: f64,
    down_input_2: f64,
    down_output_1: f64,
    down_output_2: f64,
    last_output: f64,
};

pub const ResolvedParams = struct {
    length: f64,
};

fn normalizeZero(number: f64) f64 {
    return if (number == 0.0) 0.0 else number;
}

pub fn mnemonic(storage: []u8, params: UltimateStrengthIndexParams) Error![]const u8 {
    var triple_storage: [64]u8 = undefined;
    const suffix = component_triple_mnemonic_mod.componentTripleMnemonic(
        &triple_storage,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    return std.fmt.bufPrint(storage, "ulsi({d}{s})", .{
        normalizeZero(params.length),
        suffix,
    }) catch return error.MnemonicTooLong;
}

pub const formatMnemonic = mnemonic;

pub const UltimateStrengthIndex = struct {
    line: LineIndicator,
    resolved: ResolvedParams,
    c1: f64,
    c2: f64,
    c3: f64,

    samples_seen: usize = 0,
    previous_close: f64 = 0.0,
    next_index: usize = 0,
    up_history: [preaverage_length]f64 = @splat(0.0),
    down_history: [preaverage_length]f64 = @splat(0.0),
    up_input_1: f64 = 0.0,
    up_input_2: f64 = 0.0,
    up_output_1: f64 = 0.0,
    up_output_2: f64 = 0.0,
    down_input_1: f64 = 0.0,
    down_input_2: f64 = 0.0,
    down_output_1: f64 = 0.0,
    down_output_2: f64 = 0.0,
    last_output: f64 = 0.0,
    current_value: f64 = math.nan(f64),

    mnemonic_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [description_buffer_size]u8 = undefined,
    description_len: usize = 0,

    pub fn init(params: UltimateStrengthIndexParams) Error!UltimateStrengthIndex {
        if (!math.isFinite(params.length) or params.length < min_length) {
            return error.InvalidLength;
        }

        const angle = @sqrt(@as(f64, 2.0)) * math.pi / params.length;
        const a1 = @exp(-angle);
        const b1 = 2.0 * a1 * @cos(angle);
        const c2 = b1;
        const c3 = -a1 * a1;
        const c1 = (1.0 + c2 - c3) / 4.0;
        if (!math.isFinite(c1) or !math.isFinite(c2) or !math.isFinite(c3)) {
            return error.InvalidLength;
        }

        var mnemonic_storage: [mnemonic_buffer_size]u8 = undefined;
        const mnemonic_slice = try mnemonic(&mnemonic_storage, params);
        const mnemonic_len = mnemonic_slice.len;

        var description_storage: [description_buffer_size]u8 = undefined;
        const description_slice = std.fmt.bufPrint(
            &description_storage,
            "Ultimate Strength Index {s}",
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
            .resolved = .{ .length = params.length },
            .c1 = c1,
            .c2 = c2,
            .c3 = c3,
            .samples_seen = 0,
            .previous_close = 0.0,
            .next_index = 0,
            .up_history = @splat(0.0),
            .down_history = @splat(0.0),
            .up_input_1 = 0.0,
            .up_input_2 = 0.0,
            .up_output_1 = 0.0,
            .up_output_2 = 0.0,
            .down_input_1 = 0.0,
            .down_input_2 = 0.0,
            .down_output_1 = 0.0,
            .down_output_2 = 0.0,
            .last_output = 0.0,
            .current_value = math.nan(f64),
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = mnemonic_len,
            .description_storage = description_storage,
            .description_len = description_len,
        };
    }

    pub fn initDefault() Error!UltimateStrengthIndex {
        return init(defaultParams());
    }

    pub fn deinit(self: *UltimateStrengthIndex) void {
        _ = self;
    }

    pub fn fixSlices(self: *UltimateStrengthIndex) void {
        self.line.mnemonic = self.mnemonic_storage[0..self.mnemonic_len];
        self.line.description = self.description_storage[0..self.description_len];
    }

    pub fn reset(self: *UltimateStrengthIndex) void {
        self.samples_seen = 0;
        self.previous_close = 0.0;
        self.next_index = 0;
        self.up_history = @splat(0.0);
        self.down_history = @splat(0.0);
        self.up_input_1 = 0.0;
        self.up_input_2 = 0.0;
        self.up_output_1 = 0.0;
        self.up_output_2 = 0.0;
        self.down_input_1 = 0.0;
        self.down_input_2 = 0.0;
        self.down_output_1 = 0.0;
        self.down_output_2 = 0.0;
        self.last_output = 0.0;
        self.current_value = math.nan(f64);
    }

    pub fn mnemonicText(self: *const UltimateStrengthIndex) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    pub fn descriptionText(self: *const UltimateStrengthIndex) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn parameters(self: *const UltimateStrengthIndex) ResolvedParams {
        return self.resolved;
    }

    pub fn length(self: *const UltimateStrengthIndex) f64 {
        return self.resolved.length;
    }

    pub fn warmupBars(self: *const UltimateStrengthIndex) usize {
        _ = self;
        return 0;
    }

    pub fn samplesSeen(self: *const UltimateStrengthIndex) usize {
        return self.samples_seen;
    }

    pub fn value(self: *const UltimateStrengthIndex) f64 {
        return self.current_value;
    }

    pub fn isPrimed(self: *const UltimateStrengthIndex) bool {
        return self.samples_seen >= 1;
    }

    pub fn state(self: *const UltimateStrengthIndex) UltimateStrengthIndexState {
        return .{
            .accepted_samples = self.samples_seen,
            .previous_close = self.previous_close,
            .next_index = self.next_index,
            .up_history = self.up_history,
            .down_history = self.down_history,
            .up_input_1 = self.up_input_1,
            .up_input_2 = self.up_input_2,
            .up_output_1 = self.up_output_1,
            .up_output_2 = self.up_output_2,
            .down_input_1 = self.down_input_1,
            .down_input_2 = self.down_input_2,
            .down_output_1 = self.down_output_1,
            .down_output_2 = self.down_output_2,
            .last_output = self.last_output,
        };
    }

    pub fn getMetadata(self: *const UltimateStrengthIndex, out: *Metadata) void {
        const mnem = self.mnemonicText();
        const desc = self.descriptionText();
        build_metadata_mod.buildMetadata(
            out,
            .ultimate_strength_index,
            mnem,
            desc,
            &[_]build_metadata_mod.OutputText{
                .{ .mnemonic = mnem, .description = desc },
            },
        );
    }

    pub fn tryUpdate(self: *UltimateStrengthIndex, sample: f64) Error!f64 {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        if (math.isNan(sample)) {
            return math.nan(f64);
        }

        var up: f64 = 0.0;
        var down: f64 = 0.0;
        if (self.samples_seen > 0) {
            if (sample > self.previous_close) {
                up = sample - self.previous_close;
            } else if (sample < self.previous_close) {
                down = self.previous_close - sample;
            }
        }

        if (!math.isFinite(up) or !math.isFinite(down)) {
            return error.NumericOverflow;
        }

        const write_index = self.next_index;
        var up_total: f64 = 0.0 + up;
        var down_total: f64 = 0.0 + down;
        for (1..preaverage_length) |lag| {
            const ring_index = (write_index + preaverage_length - lag) % preaverage_length;
            up_total += self.up_history[ring_index];
            down_total += self.down_history[ring_index];
        }

        if (!math.isFinite(up_total) or !math.isFinite(down_total)) {
            return error.NumericOverflow;
        }

        const preaverage_divisor: f64 = @floatFromInt(preaverage_length);
        const averaged_up = up_total / preaverage_divisor;
        const averaged_down = down_total / preaverage_divisor;

        const smoothed_up: f64 = if (self.samples_seen < passthrough_count)
            averaged_up
        else
            (1.0 - self.c1) * averaged_up +
                (2.0 * self.c1 - self.c2) * self.up_input_1 -
                (self.c1 + self.c3) * self.up_input_2 +
                self.c2 * self.up_output_1 +
                self.c3 * self.up_output_2;

        const smoothed_down: f64 = if (self.samples_seen < passthrough_count)
            averaged_down
        else
            (1.0 - self.c1) * averaged_down +
                (2.0 * self.c1 - self.c2) * self.down_input_1 -
                (self.c1 + self.c3) * self.down_input_2 +
                self.c2 * self.down_output_1 +
                self.c3 * self.down_output_2;

        if (!math.isFinite(smoothed_up) or !math.isFinite(smoothed_down)) {
            return error.NumericOverflow;
        }

        const denominator = smoothed_up + smoothed_down;
        if (!math.isFinite(denominator)) {
            return error.NumericOverflow;
        }

        var next_output = self.last_output;
        if (denominator != 0.0 and smoothed_up > minimum_strength and smoothed_down > minimum_strength) {
            next_output = (smoothed_up - smoothed_down) / denominator;
            if (!math.isFinite(next_output)) {
                return error.NumericOverflow;
            }
        }

        self.up_history[write_index] = up;
        self.down_history[write_index] = down;
        self.next_index = (write_index + 1) % preaverage_length;
        self.up_input_2 = self.up_input_1;
        self.up_input_1 = averaged_up;
        self.up_output_2 = self.up_output_1;
        self.up_output_1 = smoothed_up;
        self.down_input_2 = self.down_input_1;
        self.down_input_1 = averaged_down;
        self.down_output_2 = self.down_output_1;
        self.down_output_1 = smoothed_down;
        self.previous_close = sample;
        self.last_output = next_output;
        self.samples_seen += 1;
        self.current_value = next_output;

        return next_output;
    }

    pub fn update(self: *UltimateStrengthIndex, sample: f64) f64 {
        return self.tryUpdate(sample) catch @panic("UltimateStrengthIndex.update: sample must be finite or NaN without overflow");
    }

    pub fn updateScalar(self: *UltimateStrengthIndex, sample: *const Scalar) OutputArray {
        const computed = self.update(sample.value);
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateBar(self: *UltimateStrengthIndex, sample: *const Bar) OutputArray {
        const computed = self.update(self.line.extractBar(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateQuote(self: *UltimateStrengthIndex, sample: *const Quote) OutputArray {
        const computed = self.update(self.line.extractQuote(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateTrade(self: *UltimateStrengthIndex, sample: *const Trade) OutputArray {
        const computed = self.update(self.line.extractTrade(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn indicator(self: *UltimateStrengthIndex) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(UltimateStrengthIndex);
};

const testing = std.testing;
const testdata = @import("testdata.zig");

const fixture_tolerance: f64 = 5e-13;
const exact_tolerance: f64 = 1e-13;

const ReferenceCase = struct {
    length_value: f64,
    expected: [252]f64,
};

fn buildReferenceCases() [12]ReferenceCase {
    return .{
        .{ .length_value = 1.0, .expected = testdata.expectedL1() },
        .{ .length_value = 2.0, .expected = testdata.expectedL2() },
        .{ .length_value = 3.0, .expected = testdata.expectedL3() },
        .{ .length_value = 4.0, .expected = testdata.expectedL4() },
        .{ .length_value = 8.0, .expected = testdata.expectedL8() },
        .{ .length_value = 14.0, .expected = testdata.expectedL14() },
        .{ .length_value = 20.0, .expected = testdata.expectedL20() },
        .{ .length_value = 28.0, .expected = testdata.expectedL28() },
        .{ .length_value = 28.5, .expected = testdata.expectedL28_5() },
        .{ .length_value = 56.0, .expected = testdata.expectedL56() },
        .{ .length_value = 112.0, .expected = testdata.expectedL112() },
        .{ .length_value = 252.0, .expected = testdata.expectedL252() },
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

test "UltimateStrengthIndex: matches all 12 reference cases across 252 bars" {
    const input_close = testdata.testInput();
    const cases = buildReferenceCases();
    const expected_bar_two: f64 = (3.315 - 0.440) / (3.315 + 0.440);

    for (cases) |case_item| {
        var instance = try UltimateStrengthIndex.init(.{ .length = case_item.length_value });
        defer instance.deinit();
        instance.fixSlices();

        try testing.expectEqual(@as(usize, 0), instance.warmupBars());
        try testing.expect(!instance.isPrimed());
        try testing.expect(math.isNan(instance.value()));

        for (input_close, 0..) |close_price, bar_index| {
            const actual = instance.update(close_price);
            try testing.expect(instance.isPrimed());
            try testing.expectEqual(bar_index + 1, instance.samplesSeen());
            try testing.expect(actual >= -1.0 and actual <= 1.0);
            if (bar_index == 0 or bar_index == 1) {
                try testing.expectEqual(@as(f64, 0.0), actual);
            } else if (bar_index == 2) {
                try expectCloseOrNan(actual, expected_bar_two, exact_tolerance);
            }
            try expectCloseOrNan(actual, case_item.expected[bar_index], fixture_tolerance);
            try expectCloseOrNan(instance.value(), case_item.expected[bar_index], fixture_tolerance);
        }
    }
}

test "UltimateStrengthIndex: mnemonic, metadata, and descriptor" {
    var storage: [64]u8 = undefined;
    try testing.expectEqualStrings("ulsi(14)", try mnemonic(&storage, .{}));
    try testing.expectEqualStrings("ulsi(28.5)", try mnemonic(&storage, .{ .length = 28.5 }));
    try testing.expectEqualStrings("ulsi(28, o)", try mnemonic(&storage, .{ .length = 28.0, .bar_component = .open }));
    try testing.expectEqualStrings("ulsi(28, b)", try mnemonic(&storage, .{ .length = 28.0, .quote_component = .bid }));
    try testing.expectEqualStrings("ulsi(28, v)", try mnemonic(&storage, .{ .length = 28.0, .trade_component = .volume }));
    try testing.expectEqualStrings(
        "ulsi(28, hl/2, b)",
        try mnemonic(&storage, .{ .length = 28.0, .bar_component = .median, .quote_component = .bid }),
    );
    try testing.expectEqualStrings(
        "ulsi(28, hlc/3, v)",
        try mnemonic(&storage, .{ .length = 28.0, .bar_component = .typical, .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "ulsi(28, a, v)",
        try mnemonic(&storage, .{ .length = 28.0, .quote_component = .ask, .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "ulsi(28, ohlc/4, a, v)",
        try mnemonic(&storage, .{ .length = 28.0, .bar_component = .average, .quote_component = .ask, .trade_component = .volume }),
    );

    var instance = try UltimateStrengthIndex.initDefault();
    defer instance.deinit();
    instance.fixSlices();

    try testing.expectEqual(@as(f64, 14.0), instance.length());

    var meta: Metadata = undefined;
    instance.getMetadata(&meta);
    try testing.expectEqual(Identifier.ultimate_strength_index, meta.identifier);
    try testing.expectEqualStrings("ulsi(14)", meta.mnemonic);
    try testing.expectEqualStrings("Ultimate Strength Index ulsi(14)", meta.description);
    try testing.expectEqual(@as(usize, 1), meta.outputs_len);
    try testing.expectEqual(@intFromEnum(UltimateStrengthIndexOutput.value), meta.outputs_buf[0].kind);
    try testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[0].shape);
    try testing.expectEqualStrings("ulsi(14)", meta.outputs_buf[0].mnemonic);

    const desc = descriptor_mod.descriptorOf(.ultimate_strength_index) orelse return error.TestUnexpectedResult;
    try testing.expectEqualStrings("John Ehlers", desc.family);
    try testing.expectEqual(adaptivity_mod.Adaptivity.static_, desc.adaptivity);
    try testing.expectEqual(input_requirement_mod.InputRequirement.scalar_input, desc.input_requirement);
    try testing.expectEqual(volume_usage_mod.VolumeUsage.no_volume, desc.volume_usage);
    try testing.expectEqual(@as(usize, 1), desc.outputs.len);
    try testing.expectEqual(role_mod.Role.bounded_oscillator, desc.outputs[0].role);
    try testing.expectEqual(pane_mod.Pane.own, desc.outputs[0].pane);
    try testing.expectEqual(shape_mod.Shape.scalar, desc.outputs[0].shape);
}

test "UltimateStrengthIndex: entity adapters and vtable match scalar stream" {
    const input_open = testdata.testOpen();
    const input_high = testdata.testHigh();
    const input_low = testdata.testLow();
    const input_close = testdata.testInput();

    var via_bar = try UltimateStrengthIndex.init(.{ .length = 14.0, .bar_component = .open });
    defer via_bar.deinit();
    via_bar.fixSlices();

    var via_scalar = try UltimateStrengthIndex.init(.{ .length = 14.0 });
    defer via_scalar.deinit();
    via_scalar.fixSlices();

    var via_quote = try UltimateStrengthIndex.init(.{ .length = 14.0, .quote_component = .mid });
    defer via_quote.deinit();
    via_quote.fixSlices();

    var via_trade = try UltimateStrengthIndex.init(.{ .length = 14.0, .trade_component = .price });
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

        const bar_out = bar_iface.updateBar(&bar_entity).values[0].scalar;
        const scalar_out = via_scalar.updateScalar(&scalar_entity).values[0].scalar;
        const quote_out = via_quote.updateQuote(&quote_entity).values[0].scalar;
        const trade_out = via_trade.updateTrade(&trade_entity).values[0].scalar;

        try expectCloseOrNan(bar_out.value, scalar_out.value, exact_tolerance);
        try expectCloseOrNan(quote_out.value, scalar_out.value, exact_tolerance);
        try expectCloseOrNan(trade_out.value, scalar_out.value, exact_tolerance);
    }
}

test "UltimateStrengthIndex: threshold, invariants, NaN, Inf, overflow, reset, and validation" {
    const input_close = testdata.testInput();
    const cases = buildReferenceCases();

    var exact_boundary = try UltimateStrengthIndex.initDefault();
    defer exact_boundary.deinit();
    try testing.expectEqual(@as(f64, 0.0), exact_boundary.update(0.0));
    try testing.expectEqual(@as(f64, 0.0), exact_boundary.update(0.04));
    try testing.expectEqual(@as(f64, 0.0), exact_boundary.update(-0.04));

    var above_boundary = try UltimateStrengthIndex.initDefault();
    defer above_boundary.deinit();
    _ = above_boundary.update(0.0);
    _ = above_boundary.update(0.0404);
    try expectCloseOrNan(above_boundary.update(-0.0396), (0.0101 - 0.02) / (0.0101 + 0.02), 1e-12);

    for (cases) |case_item| {
        var const_ind = try UltimateStrengthIndex.init(.{ .length = case_item.length_value });
        defer const_ind.deinit();
        var rising_ind = try UltimateStrengthIndex.init(.{ .length = case_item.length_value });
        defer rising_ind.deinit();
        var falling_ind = try UltimateStrengthIndex.init(.{ .length = case_item.length_value });
        defer falling_ind.deinit();

        for (0..80) |step| {
            const step_float: f64 = @floatFromInt(step);
            try testing.expectEqual(@as(f64, 0.0), const_ind.update(50.0));
            try testing.expectEqual(@as(f64, 0.0), rising_ind.update(50.0 + 1.25 * step_float));
            try testing.expectEqual(@as(f64, 0.0), falling_ind.update(500.0 - 1.25 * step_float));
        }
    }

    var base_ind = try UltimateStrengthIndex.initDefault();
    defer base_ind.deinit();
    var shifted_ind = try UltimateStrengthIndex.initDefault();
    defer shifted_ind.deinit();
    var negated_ind = try UltimateStrengthIndex.initDefault();
    defer negated_ind.deinit();
    for (input_close) |price| {
        const base_out = base_ind.update(price);
        const shifted_out = shifted_ind.update(price + 500.0);
        const negated_out = negated_ind.update(-price);
        try expectCloseOrNan(shifted_out, base_out, 1e-11);
        try expectCloseOrNan(negated_out, -base_out, exact_tolerance);
    }

    var subject = try UltimateStrengthIndex.initDefault();
    defer subject.deinit();
    var clean = try UltimateStrengthIndex.initDefault();
    defer clean.deinit();

    for (0..40) |bar_index| {
        if (bar_index == 0 or bar_index == 2 or bar_index == 12) {
            const before_state = subject.state();
            const nan_out = subject.update(math.nan(f64));
            try testing.expect(math.isNan(nan_out));
            try testing.expectEqual(before_state, subject.state());
        }
        try expectCloseOrNan(
            subject.update(input_close[bar_index]),
            clean.update(input_close[bar_index]),
            exact_tolerance,
        );
    }

    const inf_snapshot = subject.state();
    try testing.expectError(error.InvalidSample, subject.tryUpdate(math.inf(f64)));
    try testing.expectEqual(inf_snapshot, subject.state());
    try testing.expectError(error.InvalidSample, subject.tryUpdate(-math.inf(f64)));
    try testing.expectEqual(inf_snapshot, subject.state());

    var diff_overflow = try UltimateStrengthIndex.initDefault();
    defer diff_overflow.deinit();
    _ = diff_overflow.update(1e308);
    const diff_before = diff_overflow.state();
    try testing.expectError(error.NumericOverflow, diff_overflow.tryUpdate(-1e308));
    try testing.expectEqual(diff_before, diff_overflow.state());

    var sum_overflow = try UltimateStrengthIndex.initDefault();
    defer sum_overflow.deinit();
    _ = sum_overflow.update(0.0);
    _ = sum_overflow.update(1e308);
    _ = sum_overflow.update(0.0);
    const sum_before = sum_overflow.state();
    try testing.expectError(error.NumericOverflow, sum_overflow.tryUpdate(1e308));
    try testing.expectEqual(sum_before, sum_overflow.state());

    subject.reset();
    var fresh = try UltimateStrengthIndex.initDefault();
    defer fresh.deinit();
    try testing.expectEqual(fresh.state(), subject.state());
    try testing.expect(!subject.isPrimed());
    try testing.expect(math.isNan(subject.value()));
    for (0..25) |bar_index| {
        try expectCloseOrNan(
            subject.update(input_close[bar_index]),
            fresh.update(input_close[bar_index]),
            exact_tolerance,
        );
    }

    for ([_]f64{ 0.0, 0.5, 0.999999, -1.0, math.nan(f64), math.inf(f64), -math.inf(f64) }) |bad_length| {
        try testing.expectError(error.InvalidLength, UltimateStrengthIndex.init(.{ .length = bad_length }));
    }
}
