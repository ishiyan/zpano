const std = @import("std");
const indicators = @import("indicators");
const entities = @import("entities");
const Scalar = entities.Scalar;

const Io = std.Io;
const Identifier = indicators.identifier.Identifier;
const Indicator = indicators.indicator.Indicator;
const Metadata = indicators.metadata.Metadata;
const chart = @import("chart");
const frequency_response = indicators.frequency_response;
const FrequencyResponse = frequency_response.FrequencyResponse;
const Component = frequency_response.Component;

const default_length: usize = 1024;
const max_warmup: usize = 10000;
const phase_degrees_unwrapping_limit: f64 = 179.0;

fn stringField(object: std.json.Value, name: []const u8) ![]const u8 {
    const field = object.object.get(name) orelse return "";
    if (field != .string) return error.ExpectedString;
    return field.string;
}

fn finite(value: f64) ?f64 {
    return if (std.math.isFinite(value)) value else null;
}

fn writeComponent(json: *std.json.Stringify, name: []const u8, component: Component) !void {
    try json.objectField(name);
    try json.beginObject();
    try json.objectField("min");
    try json.write(finite(component.min));
    try json.objectField("max");
    try json.write(finite(component.max));
    try json.objectField("data");
    try json.beginArray();
    for (component.data) |value| try json.write(finite(value));
    try json.endArray();
    try json.endObject();
}

pub fn main(init: std.process.Init) !void {
    const allocator = init.gpa;
    const arena = init.arena.allocator();
    const io = init.io;
    var args = init.minimal.args.iterate();
    _ = args.next();
    const first = args.next() orelse {
        std.debug.print("usage: ifres <settings.json> [output-prefix-or-dir] | ifres --summary <settings.json>\n", .{});
        return error.MissingSettings;
    };
    const summary = std.mem.eql(u8, first, "--summary");
    const path = if (summary) args.next() orelse return error.MissingSettings else first;
    const output = args.next();
    if ((summary and output != null) or args.next() != null) return error.UnexpectedArgument;
    const raw = try Io.Dir.cwd().readFileAlloc(io, path, arena, .unlimited);
    const config = try std.json.parseFromSliceLeaky(std.json.Value, arena, raw, .{});
    var length: usize = default_length;
    var description: []const u8 = "";
    var layout: []const u8 = "{}";
    const list = switch (config) {
        .array => config,
        .object => |object| blk: {
            description = try stringField(config, "description");
            if (object.get("signalLength")) |size| {
                if (size != .integer or size.integer < 4 or !std.math.isPowerOfTwo(@as(usize, @intCast(size.integer)))) return error.InvalidSignalLength;
                length = @intCast(size.integer);
            }
            if (object.get("layout")) |value| {
                if (value != .object) return error.InvalidLayout;
                layout = try std.json.Stringify.valueAlloc(arena, value, .{});
            }
            break :blk object.get("indicators") orelse return error.MissingIndicators;
        },
        else => return error.InvalidSettings,
    };
    if (list != .array or list.array.items.len == 0) return error.ExpectedNonemptyIndicators;
    var stdout_buf: [8192]u8 = undefined;
    var file_writer = Io.File.Writer.init(Io.File.stdout(), io, &stdout_buf);
    const stdout = &file_writer.interface;
    var buffer: Io.Writer.Allocating = .init(arena);
    var json: std.json.Stringify = .{ .writer = &buffer.writer };
    var used: std.StringHashMapUnmanaged(void) = .empty;
    for (list.array.items, 0..) |entry, index| {
        if (entry != .object) return error.InvalidIndicator;
        const name = try stringField(entry, "identifier");
        const id = Identifier.fromStr(name) orelse {
            std.debug.print("indicators[{d}]: unknown identifier '{s}'\n", .{ index, name });
            return error.UnknownIndicator;
        };
        const descriptor = indicators.descriptorOf(id) orelse return error.UnknownIndicator;
        if (descriptor.input_requirement != .scalar_input) return error.ExpectedScalarInput;
        var params: []const u8 = "{}";
        if (entry.object.get("params")) |value| {
            if (value != .object) return error.InvalidParams;
            params = try std.json.Stringify.valueAlloc(arena, value, .{});
        }
        const probe = try indicators.factory.create(allocator, id, params);
        var metadata: Metadata = undefined;
        probe.indicator.metadata(&metadata);
        if (metadata.outputs_len == 0 or metadata.outputs_buf[0].shape != .scalar) {
            probe.deinit(allocator);
            return error.ExpectedScalarFirstOutput;
        }
        const warmup = detectWarmup(probe.indicator);
        probe.deinit(allocator);
        const result = try indicators.factory.create(allocator, id, params);
        defer result.deinit(allocator);
        var response = try frequency_response.calculate(allocator, length, result.indicator, warmup, phase_degrees_unwrapping_limit);
        defer response.deinit(allocator);
        response.label = response.label_buf[0..response.label.len];
        if (summary) {
            try printFrequencyResponse(stdout, &response, warmup);
            continue;
        }
        if (index == 0) {
            try json.beginObject();
            try json.objectField("description");
            try json.write(description);
            try json.objectField("signalLength");
            try json.write(length);
            try json.objectField("frequencies");
            try json.write(response.normalized_frequency);
            try json.objectField("series");
            try json.beginObject();
        }
        var key = std.mem.trim(u8, try stringField(entry, "key"), " \t\r\n");
        if (key.len == 0) key = try chart.slugifyIdentifier(arena, response.label);
        if (key.len == 0) key = try std.fmt.allocPrint(arena, "series-{d}", .{index + 1});
        try json.objectField(try chart.allocateUniqueKey(arena, key, &used));
        try json.beginObject();
        try json.objectField("mnemonic");
        try json.write(response.label);
        try json.objectField("warmup");
        try json.write(warmup);
        try writeComponent(&json, "powerPercent", response.power_percent);
        try writeComponent(&json, "powerDecibel", response.power_decibel);
        try writeComponent(&json, "amplitudePercent", response.amplitude_percent);
        try writeComponent(&json, "amplitudeDecibel", response.amplitude_decibel);
        try writeComponent(&json, "phaseDegrees", response.phase_degrees);
        try writeComponent(&json, "phaseDegreesUnwrapped", response.phase_degrees_unwrapped);
        try json.endObject();
    }
    if (summary) return stdout.flush();
    try json.endObject();
    try json.endObject();
    const paths = try chart.resolveOutputPathsAlloc(arena, io, "fres", output orelse "");
    if (std.fs.path.dirname(paths.data_path)) |parent| {
        try Io.Dir.cwd().createDirPath(io, parent);
    }
    try chart.writeFileAll(io, paths.data_path, buffer.written());
    try chart.writeFileAll(io, paths.layout_path, layout);
}

fn detectWarmup(ind: Indicator) usize {
    var scalar = Scalar{ .time = 0, .value = 0.0 };
    for (0..max_warmup) |i| {
        if (ind.isPrimed()) {
            return i;
        }
        _ = ind.updateScalar(&scalar);
    }
    return max_warmup;
}

fn printFrequencyResponse(stdout: *Io.Writer, fr: *const FrequencyResponse, warmup: usize) !void {
    try stdout.print("=== {s} (warmup={d}) ===\n", .{ fr.label, warmup });
    try stdout.print("  Spectrum length: {d}\n", .{fr.normalized_frequency.len});

    try printComponent(stdout, "PowerPercent", fr.power_percent);
    try printComponent(stdout, "PowerDecibel", fr.power_decibel);
    try printComponent(stdout, "AmplitudePercent", fr.amplitude_percent);
    try printComponent(stdout, "AmplitudeDecibel", fr.amplitude_decibel);
    try printComponent(stdout, "PhaseDegrees", fr.phase_degrees);
    try printComponent(stdout, "PhaseDegreesUnwrapped", fr.phase_degrees_unwrapped);

    try stdout.writeByte('\n');
}

fn printComponent(stdout: *Io.Writer, name: []const u8, c: Component) !void {
    try stdout.print("  {s:<25} min={d:10.4}  max={d:10.4}", .{ name, c.min, c.max });

    const n = c.data.len;
    if (n == 0) {
        try stdout.writeByte('\n');
        return;
    }

    // Print first 3 and last 3 values as a preview.
    const preview = 3;
    if (n <= preview * 2) {
        try stdout.writeAll("  data=[");
        for (c.data, 0..) |v, i| {
            if (i > 0) try stdout.writeByte(' ');
            try stdout.print("{d:.4}", .{v});
        }
        try stdout.writeByte(']');
    } else {
        try stdout.print("  data=[{d:.4} {d:.4} {d:.4} ... {d:.4} {d:.4} {d:.4}]", .{
            c.data[0],
            c.data[1],
            c.data[2],
            c.data[n - 3],
            c.data[n - 2],
            c.data[n - 1],
        });
    }

    try stdout.writeByte('\n');
}

test "ifres non-finite values preserve component gaps" {
    var buffer: Io.Writer.Allocating = .init(std.testing.allocator);
    defer buffer.deinit();
    var json: std.json.Stringify = .{ .writer = &buffer.writer };
    var values = [_]f64{ 0, std.math.nan(f64), 1.25 };
    try json.beginObject();
    try writeComponent(&json, "test", .{ .min = -std.math.inf(f64), .max = std.math.inf(f64), .data = &values });
    try json.endObject();
    const parsed = try std.json.parseFromSlice(std.json.Value, std.testing.allocator, buffer.written(), .{});
    defer parsed.deinit();
    const response = parsed.value.object.get("test").?.object;
    try std.testing.expect(response.get("min").? == .null and response.get("max").? == .null);
    const data = response.get("data").?.array.items;
    try std.testing.expect(data.len == 3 and data[1] == .null and data[2].float == 1.25);
}
