const std = @import("std");
const csv = @import("csv.zig");
const study = @import("study.zig");

const Io = std.Io;

const strip_suffixes = [_][]const u8{
    "-data.json",
    "-layout.json",
    ".data.json",
    ".layout.json",
    ".json",
};

pub const OutputPaths = struct {
    data_path: []u8,
    layout_path: []u8,

    pub fn deinit(self: OutputPaths, allocator: std.mem.Allocator) void {
        allocator.free(self.data_path);
        allocator.free(self.layout_path);
    }
};

fn pathExists(io: Io, path: []const u8) bool {
    Io.Dir.cwd().access(io, path, .{}) catch return false;
    return true;
}

fn isExistingDir(io: Io, path: []const u8) bool {
    const dir_handle = Io.Dir.cwd().openDir(io, path, .{}) catch return false;
    dir_handle.close(io);
    return true;
}

pub fn resolveInputFileAlloc(
    allocator: std.mem.Allocator,
    io: Io,
    settings_path: []const u8,
    configured_path: []const u8,
) ![]u8 {
    if (std.fs.path.isAbsolute(configured_path)) {
        return allocator.dupe(u8, configured_path);
    }
    if (std.fs.path.dirname(settings_path)) |settings_dir| {
        const from_settings_dir = try std.fs.path.join(allocator, &.{ settings_dir, configured_path });
        if (pathExists(io, from_settings_dir)) {
            return from_settings_dir;
        }
        if (pathExists(io, configured_path)) {
            allocator.free(from_settings_dir);
            return allocator.dupe(u8, configured_path);
        }
        return from_settings_dir;
    }
    return allocator.dupe(u8, configured_path);
}

pub fn resolveOutputPathsAlloc(
    allocator: std.mem.Allocator,
    io: Io,
    output_arg: []const u8,
) !OutputPaths {
    var trimmed = std.mem.trim(u8, output_arg, " \t\r\n");
    if (trimmed.len == 0) {
        const data_p = try allocator.dupe(u8, "study-data.json");
        errdefer allocator.free(data_p);
        const layout_p = try allocator.dupe(u8, "study-layout.json");
        return .{ .data_path = data_p, .layout_path = layout_p };
    }

    if (std.mem.endsWith(u8, trimmed, "/") or
        std.mem.endsWith(u8, trimmed, std.fs.path.sep_str) or
        isExistingDir(io, trimmed))
    {
        const data_p = try std.fs.path.join(allocator, &.{ trimmed, "study-data.json" });
        errdefer allocator.free(data_p);
        const layout_p = try std.fs.path.join(allocator, &.{ trimmed, "study-layout.json" });
        return .{ .data_path = data_p, .layout_path = layout_p };
    }

    for (strip_suffixes) |suffix| {
        if (std.mem.endsWith(u8, trimmed, suffix)) {
            const base = trimmed[0 .. trimmed.len - suffix.len];
            if (base.len > 0) {
                trimmed = base;
                break;
            }
        }
    }

    const data_p = try std.fmt.allocPrint(allocator, "{s}-data.json", .{trimmed});
    errdefer allocator.free(data_p);
    const layout_p = try std.fmt.allocPrint(allocator, "{s}-layout.json", .{trimmed});
    return .{ .data_path = data_p, .layout_path = layout_p };
}

fn writeFileAll(io: Io, path: []const u8, bytes: []const u8) !void {
    const file = try Io.Dir.cwd().createFile(io, path, .{});
    defer file.close(io);
    try file.writePositionalAll(io, bytes, 0);
}

pub fn runWithArgs(
    allocator: std.mem.Allocator,
    io: Io,
    args: []const []const u8,
    stdout_opt: ?*Io.Writer,
    zone_root: []const u8,
) !void {
    if (args.len < 1 or args.len > 2) {
        return error.InvalidCliUsage;
    }

    const settings_path = args[0];
    const raw_settings = try Io.Dir.cwd().readFileAlloc(io, settings_path, allocator, .unlimited);
    defer allocator.free(raw_settings);

    var cfg_arena_state = std.heap.ArenaAllocator.init(allocator);
    defer cfg_arena_state.deinit();
    const cfg = try study.parseStudyConfig(cfg_arena_state.allocator(), raw_settings);

    const delimiter = try study.resolveDelimiter(cfg.data.delimiter);
    const kind = try csv.parseDataKind(cfg.data.data_type);

    const csv_path = try resolveInputFileAlloc(allocator, io, settings_path, cfg.data.file);
    defer allocator.free(csv_path);

    const records = try csv.loadCsvFile(allocator, io, csv_path, kind, delimiter, cfg.data.has_header);
    defer allocator.free(records);

    const built = try study.buildStudyJsonAlloc(allocator, io, cfg, records, zone_root);
    defer allocator.free(built.data_json);
    defer allocator.free(built.layout_json);

    const out_arg = if (args.len == 2) args[1] else "";
    const out_paths = try resolveOutputPathsAlloc(allocator, io, out_arg);
    defer out_paths.deinit(allocator);

    if (std.fs.path.dirname(out_paths.data_path)) |parent_dir| {
        if (parent_dir.len > 0 and !std.mem.eql(u8, parent_dir, ".")) {
            try Io.Dir.cwd().createDirPath(io, parent_dir);
        }
    }

    try writeFileAll(io, out_paths.data_path, built.data_json);
    try writeFileAll(io, out_paths.layout_path, built.layout_json);

    if (stdout_opt) |stdout| {
        try stdout.print("wrote {s} and {s}\n", .{ out_paths.data_path, out_paths.layout_path });
        try stdout.flush();
    }
}

pub fn main(init: std.process.Init) !void {
    const allocator = init.gpa;
    const io = init.io;

    const raw_args = try init.minimal.args.toSlice(init.arena.allocator());
    var args_list = std.ArrayList([]const u8).empty;
    defer args_list.deinit(allocator);
    if (raw_args.len > 1) {
        for (raw_args[1..]) |arg| {
            try args_list.append(allocator, arg);
        }
    }

    var stdout_buf: [4096]u8 = undefined;
    var stdout_writer = Io.File.Writer.init(Io.File.stdout(), io, &stdout_buf);

    runWithArgs(allocator, io, args_list.items, &stdout_writer.interface, init.environ_map.get("TZDIR") orelse "/usr/share/zoneinfo") catch |err| {
        if (err == error.InvalidCliUsage) {
            std.debug.print("istudy: usage: istudy <settings.json> [output-prefix-or-dir]\n", .{});
        } else {
            std.debug.print("istudy: {}\n", .{err});
        }
        std.process.exit(1);
    };
}

const testing = std.testing;

test "istudy parseTimestamp valid and invalid cases" {
    const ValidCase = struct {
        raw: []const u8,
        expected: []const u8,
    };
    const valid_cases = [_]ValidCase{
        .{ .raw = "1999/01/04", .expected = "1999-01-04T00:00:00Z" },
        .{ .raw = "1999/01/04 00:00", .expected = "1999-01-04T00:00:00Z" },
        .{ .raw = "1999/01/04 00:00:00", .expected = "1999-01-04T00:00:00Z" },
        .{ .raw = "1999/01/04 00:00:00.0000000", .expected = "1999-01-04T00:00:00Z" },
        .{ .raw = "1999-01-04", .expected = "1999-01-04T00:00:00Z" },
        .{ .raw = "1999-01-04 00:00", .expected = "1999-01-04T00:00:00Z" },
        .{ .raw = "1999-01-04 00:00:00", .expected = "1999-01-04T00:00:00Z" },
        .{ .raw = "1999-01-04 00:00:00.0000000", .expected = "1999-01-04T00:00:00Z" },
        .{ .raw = "19990104", .expected = "1999-01-04T00:00:00Z" },
        .{ .raw = "19990104 00:00", .expected = "1999-01-04T00:00:00Z" },
        .{ .raw = "19990104 00:00:00", .expected = "1999-01-04T00:00:00Z" },
        .{ .raw = "19990104 00:00:00.0000000", .expected = "1999-01-04T00:00:00Z" },
        .{ .raw = "2020-02-29T14:35:09.5Z", .expected = "2020-02-29T14:35:09.5Z" },
        .{ .raw = "2020-06-15 09:30:01.03125", .expected = "2020-06-15T09:30:01.03125Z" },
        .{ .raw = "2020-06-15T09:30:01.1234567Z", .expected = "2020-06-15T09:30:01.1234567Z" },
        .{ .raw = "1999-01-04T0430", .expected = "1999-01-04T04:30:00Z" },
        .{ .raw = "19990104T043030.25Z", .expected = "1999-01-04T04:30:30.25Z" },
        .{ .raw = "1999-01-04T10:00+02", .expected = "1999-01-04T08:00:00Z" },
        .{ .raw = "1999-01-04 10:00:00-05:30", .expected = "1999-01-04T15:30:00Z" },
        .{ .raw = "1999-01-04T10:00:00.100+0130", .expected = "1999-01-04T08:30:00.1Z" },
    };

    for (valid_cases) |tc| {
        const parsed = try csv.parseTimestamp(tc.raw);
        const formatted = try parsed.formatUtcAlloc(testing.allocator);
        defer testing.allocator.free(formatted);
        try testing.expectEqualStrings(tc.expected, formatted);
    }

    const invalid_cases = [_][]const u8{
        "",
        "1999010",
        "1999/01-04",
        "1999-01/04",
        "1999-02-29",
        "2021-04-31",
        "2021-13-01",
        "2021-00-10",
        "1999-01-04_00:00",
        "1999-01-04 04:30.5",
        "1999-01-04 0430.5",
        "1999-01-04 0430:00",
        "1999-01-04 04:3000",
        "1999-01-04 00:00:00.",
        "1999-01-04 00:00:00.12345678",
        "1999-01-04 24:00:00",
        "1999-01-04 12:60:00",
        "1999-01-04 12:00:60",
        "1999-01-04 12:00:00+2",
        "1999-01-04 12:00:00+24:00",
        "1999-01-04 12:00:00+02:60",
        "1999-01-04 12:00:00UTC",
    };

    for (invalid_cases) |invalid_raw| {
        try testing.expectError(error.InvalidTimestamp, csv.parseTimestamp(invalid_raw));
    }
}

test "istudy csv entities, config validation, and study builder" {
    const quote_csv =
        "2024-01-01T10:00:00Z;101.0;100.0;200;300\n" ++
        "2024-01-01T10:01:00Z;102.0;101.0;250;350\n" ++
        "2024-01-01T10:02:00Z;103.0;102.0;260;360\n" ++
        "2024-01-01T10:03:00Z;104.0;103.0;270;370\n";
    const records = try csv.parseCsv(testing.allocator, quote_csv, .quote, ';', false);
    defer testing.allocator.free(records);
    try testing.expectEqual(@as(usize, 4), records.len);
    try testing.expectEqual(@as(f64, 101.0), records[0].quote.ask_price);
    try testing.expectEqual(@as(f64, 100.0), records[0].quote.bid_price);

    var arena_state = std.heap.ArenaAllocator.init(testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();

    try testing.expectError(
        error.UnknownConfigField,
        study.parseStudyConfig(arena, "{\"data\":{\"file\":\"a.csv\",\"type\":\"ohlcv\"},\"indicators\":[],\"extra\":1}"),
    );
    try testing.expectError(
        error.InvalidDataLast,
        study.parseStudyConfig(arena, "{\"data\":{\"file\":\"a.csv\",\"type\":\"ohlcv\",\"last\":0},\"indicators\":[]}"),
    );

    const config_json =
        \\{
        \\  "data": { "file": "quotes.csv", "type": "quote", "key": "book" },
        \\  "layout": { "nav": false, "linearView": "bars" },
        \\  "indicators": [
        \\    {
        \\      "identifier": "bollingerBands",
        \\      "params": { "length": 3 },
        \\      "key": "bb",
        \\      "outputs": {
        \\        "0": { "enabled": false },
        \\        "2": { "enabled": false },
        \\        "3": { "group": "shared_osc", "color": "#112233" },
        \\        "4": { "group": "shared_osc", "renderAs": "lineArea", "baseline": 0.5 }
        \\      }
        \\    }
        \\  ]
        \\}
    ;
    const cfg = try study.parseStudyConfig(arena, config_json);
    const built = try study.buildStudyJsonAlloc(testing.allocator, testing.io, cfg, records, "/usr/share/zoneinfo");
    defer testing.allocator.free(built.data_json);
    defer testing.allocator.free(built.layout_json);

    const parsed_data = try std.json.parseFromSlice(std.json.Value, arena, built.data_json, .{});
    defer parsed_data.deinit();
    const series_map = parsed_data.value.object.get("series").?.object;
    try testing.expectEqual(@as(usize, 5), series_map.count());

    const out_paths = try resolveOutputPathsAlloc(testing.allocator, testing.io, "out/my-study.json");
    defer out_paths.deinit(testing.allocator);
    try testing.expectEqualStrings("out/my-study-data.json", out_paths.data_path);
    try testing.expectEqualStrings("out/my-study-layout.json", out_paths.layout_path);
}

fn jsonNumber(value: std.json.Value) !f64 {
    return switch (value) {
        .integer => |number| @floatFromInt(number),
        .float => |number| number,
        else => error.ExpectedJsonNumber,
    };
}

test "istudy lars von Thienen heatmap data" {
    var arena_state = std.heap.ArenaAllocator.init(testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    var text: std.ArrayList(u8) = .empty;
    for (0..140) |i| {
        const price = 100.0 + @as(f64, @floatFromInt(i)) * 0.15 +
            10.0 * @sin(2.0 * std.math.pi * @as(f64, @floatFromInt(i)) / 18.0);
        const line = try std.fmt.allocPrint(arena, "2024-01-01T{d:0>2}:{d:0>2}:00Z;{d:.4};1000\n", .{ i / 60, i % 60, price });
        try text.appendSlice(arena, line);
    }
    const records = try csv.parseCsv(arena, text.items, .trade, ';', false);
    const cases = [_]struct { config: []const u8, count: usize }{
        .{ .config = "{\"data\":{\"file\":\"synthetic.csv\",\"type\":\"trade\",\"dataTimeZone\":\"UTC\"},\"indicators\":[{\"identifier\":\"goertzelCycleSpectrum\",\"params\":{\"window\":128,\"minPeriod\":5,\"maxPeriod\":48,\"step\":1,\"smoothing\":1600}}]}", .count = 3 },
        .{ .config = "{\"data\":{\"file\":\"synthetic.csv\",\"type\":\"trade\",\"dataTimeZone\":\"UTC\"},\"indicators\":[{\"identifier\":\"completeCycleScanner\",\"params\":{\"window\":128,\"minPeriod\":5,\"maxPeriod\":48,\"smoothing\":1600}}]}", .count = 2 },
    };
    for (cases) |case| {
        const cfg = try study.parseStudyConfig(arena, case.config);
        const built = try study.buildStudyJsonAlloc(testing.allocator, testing.io, cfg, records, "/usr/share/zoneinfo");
        defer testing.allocator.free(built.data_json);
        defer testing.allocator.free(built.layout_json);
        const parsed = try std.json.parseFromSlice(std.json.Value, arena, built.data_json, .{});
        defer parsed.deinit();
        var series = parsed.value.object.get("series").?.object.iterator();
        var count: usize = 0;
        while (series.next()) |entry| {
            if (!std.mem.eql(u8, entry.value_ptr.object.get("type").?.string, "heatmap")) continue;
            count += 1;
            const points = entry.value_ptr.object.get("data").?.array.items;
            try testing.expectEqual(@as(usize, 140), points.len);
            for (points, 0..) |point, i| {
                try testing.expectEqual(@as(f64, 5), try jsonNumber(point.object.get("parameterFirst").?));
                try testing.expectEqual(@as(f64, 48), try jsonNumber(point.object.get("parameterLast").?));
                try testing.expectEqual(@as(f64, 1), try jsonNumber(point.object.get("parameterResolution").?));
                const values = point.object.get("values").?.array.items;
                if (i < 127) {
                    try testing.expect(point.object.get("valueMin").? == .null);
                    try testing.expect(point.object.get("valueMax").? == .null);
                    for (values) |value| try testing.expect(value == .null);
                    continue;
                }
                try testing.expectEqual(@as(usize, 44), values.len);
                var minimum = std.math.inf(f64);
                var maximum = -std.math.inf(f64);
                for (values) |value| {
                    const number = try jsonNumber(value);
                    try testing.expect(std.math.isFinite(number));
                    minimum = @min(minimum, number);
                    maximum = @max(maximum, number);
                }
                try testing.expectEqual(minimum, try jsonNumber(point.object.get("valueMin").?));
                try testing.expectEqual(maximum, try jsonNumber(point.object.get("valueMax").?));
            }
        }
        try testing.expectEqual(case.count, count);
    }
}

test "istudy conditional rdsa study integration" {
    const settings_path = "src/cmd/istudy/settings.json";
    const rdsa_path = "../to-convert/indicator-study/input/xams_rdsa_gb00b03mlx29.csv";
    if (!pathExists(testing.io, settings_path) or !pathExists(testing.io, rdsa_path)) {
        return;
    }

    const raw_settings = try Io.Dir.cwd().readFileAlloc(testing.io, settings_path, testing.allocator, .unlimited);
    defer testing.allocator.free(raw_settings);

    var arena_state = std.heap.ArenaAllocator.init(testing.allocator);
    defer arena_state.deinit();
    const cfg = try study.parseStudyConfig(arena_state.allocator(), raw_settings);

    const raw_csv = try Io.Dir.cwd().readFileAlloc(testing.io, rdsa_path, testing.allocator, .unlimited);
    defer testing.allocator.free(raw_csv);

    const kind = try csv.parseDataKind(cfg.data.data_type);
    const delim = try study.resolveDelimiter(cfg.data.delimiter);
    const all_records = try csv.parseCsv(testing.allocator, raw_csv, kind, delim, cfg.data.has_header);
    defer testing.allocator.free(all_records);
    try testing.expectEqual(@as(usize, 5550), all_records.len);

    const built = try study.buildStudyJsonAlloc(testing.allocator, testing.io, cfg, all_records, "/usr/share/zoneinfo");
    defer testing.allocator.free(built.data_json);
    defer testing.allocator.free(built.layout_json);
    try testing.expect(built.data_json.len > 1_000_000);
    try testing.expect(built.layout_json.len > 500);
}

test "istudy shared timezone fixtures" {
    var arena_state = std.heap.ArenaAllocator.init(testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const raw = try Io.Dir.cwd().readFileAlloc(testing.io, "../testdata/istudy/timezones.json", arena, .unlimited);
    const fixtures = try std.json.parseFromSlice(std.json.Value, arena, raw, .{});
    for ([_][]const u8{ "valid", "invalid" }) |key| {
        for (fixtures.value.object.get(key).?.array.items) |case| {
            const zone = case.object.get("zone").?.string;
            const input = case.object.get("input").?.string;
            const expected = case.object.get("expected");
            const cfg_json = try std.fmt.allocPrint(arena, "{{\"data\":{{\"file\":\"input.csv\",\"type\":\"scalar\",\"dataTimeZone\":\"{s}\"}},\"indicators\":[]}}", .{zone});
            const cfg = try study.parseStudyConfig(arena, cfg_json);
            const content = try std.fmt.allocPrint(arena, "{s};1", .{input});
            const records = csv.parseCsv(arena, content, .scalar, ';', false) catch |err| {
                if (expected != null) return err;
                continue;
            };
            if (study.buildStudyJsonAlloc(arena, testing.io, cfg, records, "/usr/share/zoneinfo")) |built| {
                try testing.expect(expected != null);
                const parsed = try std.json.parseFromSlice(std.json.Value, arena, built.data_json, .{});
                const point = parsed.value.object.get("series").?.object.get("input").?.object.get("data").?.array.items[0];
                try testing.expectEqualStrings(expected.?.string, point.object.get("time").?.string);
            } else |err| {
                if (expected != null) return err;
            }
        }
    }
}

test "istudy DST filter bounds" {
    var arena_state = std.heap.ArenaAllocator.init(testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const zone = try @import("timezone.zig").DataTimeZone.load(arena, testing.io, "America/New_York", "/usr/share/zoneinfo");
    for ([_][]const u8{ "2026-03-08", "2026-11-01" }) |date| {
        const upper = try csv.resolveFilter(date, zone, true);
        const raw = try std.fmt.allocPrint(arena, "{s}T23:59:59.9999999", .{date});
        const end = try csv.resolveFilter(raw, zone, false);
        try testing.expectEqual(upper.epoch_seconds, end.epoch_seconds);
        try testing.expectEqual(@as(u32, 99), upper.nanosecond - end.nanosecond);
    }
    const explicit = try csv.resolveFilter("2026-11-01T01:30:00-04:00", zone, false);
    const formatted = try explicit.formatUtcAlloc(arena);
    try testing.expectEqualStrings("2026-11-01T05:30:00Z", formatted);
}

fn expectLayoutJson(actual: std.json.Value, expected: std.json.Value, subset: bool) !void {
    switch (expected) {
        .object => |fields| {
            try testing.expect(actual == .object);
            if (!subset) try testing.expectEqual(fields.count(), actual.object.count());
            var iter = fields.iterator();
            while (iter.next()) |entry| {
                const got = actual.object.get(entry.key_ptr.*) orelse return error.MissingLayoutField;
                try expectLayoutJson(got, entry.value_ptr.*, subset);
            }
        },
        .array => |items| {
            try testing.expect(actual == .array);
            try testing.expectEqual(items.items.len, actual.array.items.len);
            for (actual.array.items, items.items) |a, b| try expectLayoutJson(a, b, subset);
        },
        .string => |text| {
            try testing.expect(actual == .string);
            try testing.expectEqualStrings(text, actual.string);
        },
        .integer, .float => {
            const want: f64 = if (expected == .integer) @floatFromInt(expected.integer) else expected.float;
            const got: f64 = switch (actual) {
                .integer => |n| @floatFromInt(n),
                .float => |n| n,
                else => return error.InvalidLayoutNumber,
            };
            try testing.expectApproxEqAbs(want, got, 1e-13);
        },
        .bool => |flag| {
            try testing.expect(actual == .bool);
            try testing.expectEqual(flag, actual.bool);
        },
        .null => try testing.expect(actual == .null),
        .number_string => unreachable,
    }
}
fn layoutAtPath(input: std.json.Value, path: std.json.Value) std.json.Value {
    var value = input;
    for (path.array.items) |part| {
        value = if (part == .string) value.object.get(part.string).? else value.array.items[@intCast(part.integer)];
    }
    return value;
}

test "istudy layout viewer settings and annotations" {
    var arena_state = std.heap.ArenaAllocator.init(testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const raw = try Io.Dir.cwd().readFileAlloc(testing.io, "../testdata/istudy/layouts.json", arena, .unlimited);
    const fixtures = try std.json.parseFromSlice(std.json.Value, arena, raw, .{});
    for (fixtures.value.object.get("cases").?.array.items) |case| {
        var cfg_writer = Io.Writer.Allocating.init(arena);
        try std.json.Stringify.value(case.object.get("settings").?, .{}, &cfg_writer.writer);
        const cfg = try study.parseStudyConfig(arena, cfg_writer.written());
        const kind = try csv.parseDataKind(cfg.data.data_type);
        const records = try csv.parseCsv(arena, case.object.get("csv").?.string, kind, ';', false);
        var previous: ?std.json.Value = null;
        for (0..2) |_| {
            const built = try study.buildStudyJsonAlloc(arena, testing.io, cfg, records, "/usr/share/zoneinfo");
            const parsed = try std.json.parseFromSlice(std.json.Value, arena, built.layout_json, .{});
            const layout = parsed.value;
            if (previous) |before| try expectLayoutJson(layout, before, false);
            previous = layout;
            if (case.object.get("expected")) |expected| try expectLayoutJson(layout, expected, false);
            if (case.object.get("expectedSubset")) |expected| try expectLayoutJson(layout, expected, true);
            if (case.object.get("expectedCounts")) |checks| {
                for (checks.array.items) |check| {
                    const items = layoutAtPath(layout, check.object.get("path").?).array.items;
                    try testing.expectEqual(@as(usize, @intCast(check.object.get("value").?.integer)), items.len);
                }
            }
            if (case.object.get("arraySuffixes")) |checks| {
                for (checks.array.items) |check| {
                    const items = layoutAtPath(layout, check.object.get("path").?).array.items;
                    const suffix = check.object.get("value").?;
                    const got = std.json.Value{ .array = std.json.Array.init(arena) };
                    var sliced = got;
                    try sliced.array.appendSlice(items[items.len - suffix.array.items.len ..]);
                    try expectLayoutJson(sliced, suffix, false);
                }
            }
        }
    }
    for (fixtures.value.object.get("invalidSettings").?.array.items) |cfg| {
        var writer = Io.Writer.Allocating.init(arena);
        try std.json.Stringify.value(cfg, .{}, &writer.writer);
        if (study.parseStudyConfig(arena, writer.written())) |_| return error.ExpectedInvalidLayoutSettings else |_| {}
    }
}
