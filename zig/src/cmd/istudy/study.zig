const std = @import("std");
const timezone = @import("timezone.zig");
const layout_merge = @import("layout.zig");
const indicators = @import("indicators");
const entities = @import("entities");
const csv = @import("csv.zig");

const Io = std.Io;
const Identifier = indicators.Identifier;
const Indicator = indicators.Indicator;
const OutputArray = indicators.OutputArray;
const Metadata = indicators.Metadata;
const Shape = indicators.Shape;
const Pane = indicators.Pane;
const Role = indicators.Role;
const Point = indicators.Point;
const FactoryResult = indicators.factory.FactoryResult;
const DataKind = csv.DataKind;
const CsvRecord = csv.CsvRecord;
const UtcTimestamp = csv.UtcTimestamp;

const default_line_palette = [_][]const u8{
    "#2196F3",
    "#FF9800",
    "#4CAF50",
    "#ef5350",
    "#9C27B0",
    "#00BCD4",
    "#795548",
    "#607D8B",
};

const default_band_palette = [_][]const u8{
    "rgba(33,150,243,0.12)",
    "rgba(255,152,0,0.12)",
    "rgba(76,175,80,0.12)",
    "rgba(156,39,176,0.12)",
    "rgba(0,188,212,0.12)",
};

const default_area_palette = [_][]const u8{
    "rgba(38,166,154,0.35)",
    "rgba(33,150,243,0.30)",
    "rgba(255,152,0,0.30)",
    "rgba(156,39,176,0.30)",
};

const top_keys = [_][]const u8{ "description", "data", "layout", "indicators" };
const data_keys = [_][]const u8{
    "dataTimeZone",
    "file",
    "type",
    "delimiter",
    "hasHeader",
    "key",
    "mnemonic",
    "description",
    "from",
    "to",
    "last",
    "warmup",
};
const indicator_keys = [_][]const u8{
    "identifier",
    "params",
    "key",
    "pane",
    "horizontals",
    "outputs",
};
const horizontal_keys = [_][]const u8{ "value", "color", "width", "dash" };
const output_override_keys = [_][]const u8{
    "enabled",
    "key",
    "mnemonic",
    "pane",
    "group",
    "renderAs",
    "baseline",
    "color",
    "width",
    "dash",
    "interpolation",
    "gradient",
    "invertGradient",
    "horizontals",
};

const PaneDestination = enum(u8) {
    price = 1,
    own = 2,
    none = 3,
};

pub const HorizontalSpec = struct {
    value: f64 = 0,
    color: []const u8 = "",
    width: f64 = 0,
    dash: []const u8 = "",
};

pub const OutputOverride = struct {
    enabled: ?bool = null,
    key: []const u8 = "",
    mnemonic: []const u8 = "",
    pane: []const u8 = "",
    group: []const u8 = "",
    render_as: []const u8 = "",
    baseline: ?f64 = null,
    color: []const u8 = "",
    width: ?f64 = null,
    dash: []const u8 = "",
    interpolation: []const u8 = "",
    gradient: ?std.json.Value = null,
    invert_gradient: ?bool = null,
    horizontals: []const HorizontalSpec = &.{},
};

pub const OutputOverrideEntry = struct {
    raw_key: []const u8,
    override: OutputOverride,
};

pub const IndicatorConfig = struct {
    identifier: []const u8,
    params_json: []const u8 = "{}",
    key: []const u8 = "",
    pane: []const u8 = "",
    horizontals: []const HorizontalSpec = &.{},
    outputs: []const OutputOverrideEntry = &.{},

    fn findOverride(self: IndicatorConfig, idx: usize) ?OutputOverride {
        var num_buf: [24]u8 = undefined;
        const key_str = std.fmt.bufPrint(&num_buf, "{d}", .{idx}) catch return null;
        for (self.outputs) |entry| {
            if (std.mem.eql(u8, entry.raw_key, key_str)) {
                return entry.override;
            }
        }
        return null;
    }
};

pub const DataConfig = struct {
    data_time_zone: []const u8 = "local",
    file: []const u8 = "",
    data_type: []const u8 = "",
    delimiter: []const u8 = "",
    has_header: bool = false,
    key: []const u8 = "",
    mnemonic: []const u8 = "",
    description: []const u8 = "",
    from: ?[]const u8 = null,
    to: ?[]const u8 = null,
    last: ?i64 = null,
    warmup: ?bool = null,
};

pub const LayoutOptions = struct {
    viewer_options: std.json.Value = .null,
    width: ?std.json.Value = null,
    width_min: ?i64 = null,
    width_max: ?i64 = null,
    axis_left: ?bool = null,
    axis_right: ?bool = null,
    crosshair: ?bool = null,
    volume_in_price_pane: ?bool = null,
    linear_view: []const u8 = "",
    nav: ?bool = null,
    time_ticks_format: []const u8 = "",
    time_annotation_format: []const u8 = "",
    time_ticks: ?i64 = null,
    price_pane_height: ?std.json.Value = null,
    indicator_pane_height: ?std.json.Value = null,
    heatmap_pane_height: ?std.json.Value = null,
    interpolation: []const u8 = "",
};

pub const StudyConfig = struct {
    description: []const u8 = "",
    data: DataConfig,
    layout: LayoutOptions,
    indicators: []const IndicatorConfig,
};

pub const StudyOutputBytes = struct {
    data_json: []u8,
    layout_json: []u8,
};

const PreliminaryOutput = struct {
    output_idx: usize,
    mnemonic: []const u8,
    description: []const u8,
    out_shape: Shape,
    role: ?Role,
    dest: PaneDestination,
    override: OutputOverride,
    has_override: bool,
};

const ResolvedOutputSpec = struct {
    indicator_idx: usize,
    output_idx: usize,
    series_key: []const u8,
    mnemonic: []const u8,
    description: []const u8,
    output_shape: Shape,
    role: ?Role,
    target_pane: PaneDestination,
    group_key: []const u8,
    override: OutputOverride,
    has_override: bool,
};

const BandSample = struct {
    upper: ?f64 = null,
    lower: ?f64 = null,
};

const RawHeatmapRow = struct {
    present: bool = false,
    param_first: f64 = 0,
    param_last: f64 = 0,
    param_res: f64 = 0,
    is_empty: bool = true,
    min_val: ?f64 = null,
    max_val: ?f64 = null,
    values: []const ?f64 = &.{},
};

const CollectedSeries = union(enum) {
    none: void,
    scalar: []?f64,
    band: []BandSample,
    heatmap: []RawHeatmapRow,
    levels: []const f64,
    polyline: struct {
        win_pos: ?usize = null,
        points: []const Point = &.{},
    },
};

fn isAllowedKey(key: []const u8, allowed: []const []const u8) bool {
    for (allowed) |candidate| {
        if (std.mem.eql(u8, key, candidate)) return true;
    }
    return false;
}

fn checkAllowedKeys(obj: std.json.ObjectMap, allowed: []const []const u8) !void {
    var iter = obj.iterator();
    while (iter.next()) |entry| {
        if (!isAllowedKey(entry.key_ptr.*, allowed)) {
            return error.UnknownConfigField;
        }
    }
}

fn cloneJsonValue(arena: std.mem.Allocator, val: std.json.Value) !std.json.Value {
    return switch (val) {
        .null => .null,
        .bool => |flag| .{ .bool = flag },
        .integer => |num| .{ .integer = num },
        .float => |num| .{ .float = num },
        .number_string => |txt| .{ .number_string = try arena.dupe(u8, txt) },
        .string => |txt| .{ .string = try arena.dupe(u8, txt) },
        .array => |arr| blk: {
            var cloned = std.json.Array.init(arena);
            try cloned.ensureTotalCapacity(arr.items.len);
            for (arr.items) |item| {
                try cloned.append(try cloneJsonValue(arena, item));
            }
            break :blk .{ .array = cloned };
        },
        .object => |obj| blk: {
            var cloned: std.json.ObjectMap = .empty;
            var iter = obj.iterator();
            while (iter.next()) |entry| {
                const dup_key = try arena.dupe(u8, entry.key_ptr.*);
                const dup_val = try cloneJsonValue(arena, entry.value_ptr.*);
                try cloned.put(arena, dup_key, dup_val);
            }
            break :blk .{ .object = cloned };
        },
    };
}

fn expectStrDup(arena: std.mem.Allocator, obj: std.json.ObjectMap, key: []const u8, default_val: []const u8) ![]const u8 {
    const val = obj.get(key) orelse return arena.dupe(u8, default_val);
    return switch (val) {
        .null => arena.dupe(u8, default_val),
        .string => |txt| arena.dupe(u8, txt),
        else => error.InvalidConfigType,
    };
}

fn expectOptStrDup(arena: std.mem.Allocator, obj: std.json.ObjectMap, key: []const u8) !?[]const u8 {
    const val = obj.get(key) orelse return null;
    return switch (val) {
        .null => null,
        .string => |txt| try arena.dupe(u8, txt),
        else => error.InvalidConfigType,
    };
}

fn expectBool(obj: std.json.ObjectMap, key: []const u8, default_val: bool) !bool {
    const val = obj.get(key) orelse return default_val;
    return switch (val) {
        .null => default_val,
        .bool => |flag| flag,
        else => error.InvalidConfigType,
    };
}

fn expectOptBool(obj: std.json.ObjectMap, key: []const u8) !?bool {
    const val = obj.get(key) orelse return null;
    return switch (val) {
        .null => null,
        .bool => |flag| flag,
        else => error.InvalidConfigType,
    };
}

fn expectOptInt(obj: std.json.ObjectMap, key: []const u8) !?i64 {
    const val = obj.get(key) orelse return null;
    return switch (val) {
        .null => null,
        .integer => |num| num,
        else => error.InvalidConfigType,
    };
}

fn expectNum(obj: std.json.ObjectMap, key: []const u8, default_val: f64) !f64 {
    const val = obj.get(key) orelse return default_val;
    return switch (val) {
        .null => default_val,
        .integer => |num| @floatFromInt(num),
        .float => |num| if (std.math.isFinite(num)) num else error.InvalidConfigType,
        else => error.InvalidConfigType,
    };
}

fn expectOptNum(obj: std.json.ObjectMap, key: []const u8) !?f64 {
    const val = obj.get(key) orelse return null;
    return switch (val) {
        .null => null,
        .integer => |num| @floatFromInt(num),
        .float => |num| if (std.math.isFinite(num)) num else error.InvalidConfigType,
        else => error.InvalidConfigType,
    };
}

fn expectOptClonedValue(arena: std.mem.Allocator, obj: std.json.ObjectMap, key: []const u8) !?std.json.Value {
    const val = obj.get(key) orelse return null;
    return switch (val) {
        .null => null,
        else => try cloneJsonValue(arena, val),
    };
}

fn parseHorizontals(arena: std.mem.Allocator, maybe_val: ?std.json.Value) ![]HorizontalSpec {
    const val = maybe_val orelse return &.{};
    const arr = switch (val) {
        .null => return &.{},
        .array => |list| list.items,
        else => return error.InvalidConfigType,
    };

    var specs = try arena.alloc(HorizontalSpec, arr.len);
    for (arr, 0..) |item, idx| {
        const obj = switch (item) {
            .object => |map| map,
            else => return error.InvalidConfigType,
        };
        try checkAllowedKeys(obj, &horizontal_keys);
        specs[idx] = .{
            .value = try expectNum(obj, "value", 0),
            .color = try expectStrDup(arena, obj, "color", ""),
            .width = try expectNum(obj, "width", 0),
            .dash = try expectStrDup(arena, obj, "dash", ""),
        };
    }
    return specs;
}

fn parseOutputOverride(arena: std.mem.Allocator, val: std.json.Value) !OutputOverride {
    const obj = switch (val) {
        .object => |map| map,
        else => return error.InvalidConfigType,
    };
    try checkAllowedKeys(obj, &output_override_keys);
    return .{
        .enabled = try expectOptBool(obj, "enabled"),
        .key = try expectStrDup(arena, obj, "key", ""),
        .mnemonic = try expectStrDup(arena, obj, "mnemonic", ""),
        .pane = try expectStrDup(arena, obj, "pane", ""),
        .group = try expectStrDup(arena, obj, "group", ""),
        .render_as = try expectStrDup(arena, obj, "renderAs", ""),
        .baseline = try expectOptNum(obj, "baseline"),
        .color = try expectStrDup(arena, obj, "color", ""),
        .width = try expectOptNum(obj, "width"),
        .dash = try expectStrDup(arena, obj, "dash", ""),
        .interpolation = try expectStrDup(arena, obj, "interpolation", ""),
        .gradient = try expectOptClonedValue(arena, obj, "gradient"),
        .invert_gradient = try expectOptBool(obj, "invertGradient"),
        .horizontals = try parseHorizontals(arena, obj.get("horizontals")),
    };
}

pub fn parseStudyConfig(arena: std.mem.Allocator, raw_json: []const u8) !StudyConfig {
    const parsed = std.json.parseFromSlice(std.json.Value, arena, raw_json, .{}) catch {
        return error.InvalidConfigJson;
    };
    defer parsed.deinit();

    const root = switch (parsed.value) {
        .object => |map| map,
        else => return error.InvalidConfigType,
    };
    return parseStudySettings(arena, root);
}

pub fn parseStudySettings(arena: std.mem.Allocator, root: std.json.ObjectMap) !StudyConfig {
    try checkAllowedKeys(root, &top_keys);

    const description = try expectStrDup(arena, root, "description", "");

    const empty_obj: std.json.ObjectMap = .empty;
    const data_obj = if (root.get("data")) |dv| switch (dv) {
        .null => empty_obj,
        .object => |map| map,
        else => return error.InvalidConfigType,
    } else empty_obj;
    try checkAllowedKeys(data_obj, &data_keys);

    const data_cfg = DataConfig{
        .data_time_zone = try expectStrDup(arena, data_obj, "dataTimeZone", "local"),
        .file = try expectStrDup(arena, data_obj, "file", ""),
        .data_type = try expectStrDup(arena, data_obj, "type", ""),
        .delimiter = try expectStrDup(arena, data_obj, "delimiter", ""),
        .has_header = try expectBool(data_obj, "hasHeader", false),
        .key = try expectStrDup(arena, data_obj, "key", ""),
        .mnemonic = try expectStrDup(arena, data_obj, "mnemonic", ""),
        .description = try expectStrDup(arena, data_obj, "description", ""),
        .from = try expectOptStrDup(arena, data_obj, "from"),
        .to = try expectOptStrDup(arena, data_obj, "to"),
        .last = try expectOptInt(data_obj, "last"),
        .warmup = try expectOptBool(data_obj, "warmup"),
    };

    if (std.mem.trim(u8, data_cfg.file, " \t\r\n").len == 0) return error.MissingDataFile;
    if (std.mem.trim(u8, data_cfg.data_type, " \t\r\n").len == 0) return error.MissingDataType;
    if (data_cfg.last) |last_n| {
        if (last_n <= 0) return error.InvalidDataLast;
    }

    const layout_obj = if (root.get("layout")) |lv| switch (lv) {
        .null => empty_obj,
        .object => |map| map,
        else => return error.InvalidConfigType,
    } else empty_obj;

    const layout_opts = LayoutOptions{
        .viewer_options = try layout_merge.viewerOptions(try cloneJsonValue(arena, .{ .object = layout_obj })),
        .width = try expectOptClonedValue(arena, layout_obj, "width"),
        .width_min = try expectOptInt(layout_obj, "widthMin"),
        .width_max = try expectOptInt(layout_obj, "widthMax"),
        .axis_left = try expectOptBool(layout_obj, "axisLeft"),
        .axis_right = try expectOptBool(layout_obj, "axisRight"),
        .crosshair = try expectOptBool(layout_obj, "crosshair"),
        .volume_in_price_pane = try expectOptBool(layout_obj, "volumeInPricePane"),
        .linear_view = try expectStrDup(arena, layout_obj, "linearView", ""),
        .nav = try expectOptBool(layout_obj, "nav"),
        .time_ticks_format = try expectStrDup(arena, layout_obj, "timeTicksFormat", ""),
        .time_annotation_format = try expectStrDup(arena, layout_obj, "timeAnnotationFormat", ""),
        .time_ticks = try expectOptInt(layout_obj, "timeTicks"),
        .price_pane_height = try expectOptClonedValue(arena, layout_obj, "pricePaneHeight"),
        .indicator_pane_height = try expectOptClonedValue(arena, layout_obj, "indicatorPaneHeight"),
        .heatmap_pane_height = try expectOptClonedValue(arena, layout_obj, "heatmapPaneHeight"),
        .interpolation = try expectStrDup(arena, layout_obj, "interpolation", ""),
    };

    const ind_val = root.get("indicators") orelse return error.MissingIndicators;
    const raw_inds = switch (ind_val) {
        .array => |arr| arr.items,
        else => return error.MissingIndicators,
    };

    var ind_configs = try arena.alloc(IndicatorConfig, raw_inds.len);
    for (raw_inds, 0..) |raw_ind, ind_idx| {
        const ind_obj = switch (raw_ind) {
            .object => |map| map,
            else => return error.InvalidConfigType,
        };
        try checkAllowedKeys(ind_obj, &indicator_keys);

        const params_json: []const u8 = if (ind_obj.get("params")) |pv| switch (pv) {
            .null => "{}",
            .object => blk: {
                var writer_alloc: Io.Writer.Allocating = .init(arena);
                try std.json.Stringify.value(pv, .{}, &writer_alloc.writer);
                break :blk try writer_alloc.toOwnedSlice();
            },
            else => return error.InvalidConfigType,
        } else "{}";

        var overrides_list = std.ArrayList(OutputOverrideEntry).empty;
        if (ind_obj.get("outputs")) |ov_val| {
            switch (ov_val) {
                .null => {},
                .object => |ov_map| {
                    var iter = ov_map.iterator();
                    while (iter.next()) |entry| {
                        try overrides_list.append(arena, .{
                            .raw_key = try arena.dupe(u8, entry.key_ptr.*),
                            .override = try parseOutputOverride(arena, entry.value_ptr.*),
                        });
                    }
                },
                else => return error.InvalidConfigType,
            }
        }

        ind_configs[ind_idx] = .{
            .identifier = try expectStrDup(arena, ind_obj, "identifier", ""),
            .params_json = params_json,
            .key = try expectStrDup(arena, ind_obj, "key", ""),
            .pane = try expectStrDup(arena, ind_obj, "pane", ""),
            .horizontals = try parseHorizontals(arena, ind_obj.get("horizontals")),
            .outputs = try overrides_list.toOwnedSlice(arena),
        };
    }

    return .{
        .description = description,
        .data = data_cfg,
        .layout = layout_opts,
        .indicators = ind_configs,
    };
}

pub fn resolveDelimiter(raw: []const u8) !u8 {
    if (raw.len == 0) return ';';
    if (raw.len != 1) return error.InvalidDelimiter;
    return raw[0];
}

fn parsePaneDestination(raw: []const u8, fallback: Pane) !PaneDestination {
    const trimmed = std.mem.trim(u8, raw, " \t\r\n");
    if (trimmed.len == 0) {
        return if (fallback == .price) .price else .own;
    }
    if (std.ascii.eqlIgnoreCase(trimmed, "price")) return .price;
    if (std.ascii.eqlIgnoreCase(trimmed, "own")) return .own;
    if (std.ascii.eqlIgnoreCase(trimmed, "none")) return .none;
    return error.InvalidPaneDestination;
}

const WindowSelection = struct {
    window_indices: []usize,
    feed_indices: []usize,
};

fn selectWindowIndices(
    arena: std.mem.Allocator,
    records: []const CsvRecord,
    cfg: DataConfig,
    zone: timezone.DataTimeZone,
) !WindowSelection {
    var from_time: ?UtcTimestamp = null;
    if (cfg.from) |raw_from| {
        const trimmed = std.mem.trim(u8, raw_from, " \t\r\n");
        if (trimmed.len > 0) {
            from_time = csv.resolveFilter(trimmed, zone, false) catch |err| {
                std.debug.print("istudy: data.from: {s}\n", .{@errorName(err)});
                return err;
            };
        }
    }

    var to_time: ?UtcTimestamp = null;
    if (cfg.to) |raw_to| {
        const trimmed = std.mem.trim(u8, raw_to, " \t\r\n");
        if (trimmed.len > 0) {
            to_time = csv.resolveFilter(trimmed, zone, true) catch |err| {
                std.debug.print("istudy: data.to: {s}\n", .{@errorName(err)});
                return err;
            };
        }
    }

    if (from_time != null and to_time != null) {
        if (from_time.?.compare(to_time.?) == .gt) return error.InvalidTimeRange;
    }

    var window_list = std.ArrayList(usize).empty;
    for (records, 0..) |rec, idx| {
        if (from_time) |ft| {
            if (rec.timestamp.compare(ft) == .lt) continue;
        }
        if (to_time) |tt| {
            if (rec.timestamp.compare(tt) == .gt) continue;
        }
        try window_list.append(arena, idx);
    }

    var window_slice = try window_list.toOwnedSlice(arena);
    if (cfg.last) |last_n| {
        const keep: usize = @intCast(last_n);
        if (window_slice.len > keep) {
            window_slice = window_slice[window_slice.len - keep ..];
        }
    }

    const warmup = cfg.warmup orelse true;
    if (!warmup or window_slice.len == 0) {
        return .{ .window_indices = window_slice, .feed_indices = window_slice };
    }

    const last_window_idx = window_slice[window_slice.len - 1];
    var feed_list = std.ArrayList(usize).empty;
    for (0..last_window_idx + 1) |idx| {
        if (to_time) |tt| {
            if (records[idx].timestamp.compare(tt) == .gt) continue;
        }
        try feed_list.append(arena, idx);
    }

    return .{
        .window_indices = window_slice,
        .feed_indices = try feed_list.toOwnedSlice(arena),
    };
}

fn updateIndicatorWithRecord(ind: Indicator, kind: DataKind, rec: *const CsvRecord) OutputArray {
    return switch (kind) {
        .ohlcv => blk: {
            var bar_copy = rec.bar;
            break :blk ind.updateBar(&bar_copy);
        },
        .trade => blk: {
            var trade_copy = rec.trade;
            break :blk ind.updateTrade(&trade_copy);
        },
        .quote => blk: {
            var quote_copy = rec.quote;
            break :blk ind.updateQuote(&quote_copy);
        },
        .scalar => blk: {
            var scalar_copy = rec.scalar;
            break :blk ind.updateScalar(&scalar_copy);
        },
    };
}

fn slugifyIdentifier(arena: std.mem.Allocator, raw: []const u8) ![]const u8 {
    const trimmed = std.mem.trim(u8, raw, " \t\r\n");
    var buf = std.ArrayList(u8).empty;
    var prev_dash = false;

    for (trimmed) |raw_ch| {
        const ch = std.ascii.toLower(raw_ch);
        if ((ch >= 'a' and ch <= 'z') or (ch >= '0' and ch <= '9') or ch == '_') {
            try buf.append(arena, ch);
            prev_dash = false;
        } else if (ch == '%') {
            if (buf.items.len > 0 and !prev_dash) {
                try buf.append(arena, '-');
            }
            try buf.appendSlice(arena, "pct");
            prev_dash = false;
        } else if (buf.items.len > 0 and !prev_dash) {
            try buf.append(arena, '-');
            prev_dash = true;
        }
    }

    const stripped = std.mem.trim(u8, buf.items, "-");
    return arena.dupe(u8, stripped);
}

fn derivePrimaryKey(arena: std.mem.Allocator, cfg: DataConfig) ![]const u8 {
    const trimmed = std.mem.trim(u8, cfg.key, " \t\r\n");
    if (trimmed.len > 0) return arena.dupe(u8, trimmed);

    const base = std.fs.path.basename(cfg.file);
    const ext = std.fs.path.extension(base);
    const stem = if (ext.len > 0 and base.len >= ext.len) base[0 .. base.len - ext.len] else base;
    const slug = try slugifyIdentifier(arena, stem);
    return if (slug.len > 0) slug else arena.dupe(u8, "price");
}

fn deriveOutputKey(
    arena: std.mem.Allocator,
    indicator_key: []const u8,
    indicator_mnemonic: []const u8,
    output_mnemonic: []const u8,
    output_idx: usize,
    output_count: usize,
    ov: OutputOverride,
) ![]const u8 {
    const trimmed_ov = std.mem.trim(u8, ov.key, " \t\r\n");
    if (trimmed_ov.len > 0) return arena.dupe(u8, trimmed_ov);

    const trimmed_ind = std.mem.trim(u8, indicator_key, " \t\r\n");
    if (trimmed_ind.len > 0) {
        if (output_count <= 1) return arena.dupe(u8, trimmed_ind);
        if (std.mem.startsWith(u8, output_mnemonic, indicator_mnemonic)) {
            const raw_suffix = output_mnemonic[indicator_mnemonic.len..];
            const suffix = try slugifyIdentifier(arena, raw_suffix);
            if (suffix.len > 0) {
                return std.fmt.allocPrint(arena, "{s}-{s}", .{ trimmed_ind, suffix });
            }
        }
        return std.fmt.allocPrint(arena, "{s}-{d}", .{ trimmed_ind, output_idx });
    }

    const slug = try slugifyIdentifier(arena, output_mnemonic);
    if (slug.len > 0) return slug;
    return std.fmt.allocPrint(arena, "series-{d}", .{output_idx});
}

fn allocateUniqueKey(
    arena: std.mem.Allocator,
    candidate: []const u8,
    used_keys: *std.StringHashMapUnmanaged(void),
) ![]const u8 {
    if (!used_keys.contains(candidate)) {
        const dup = try arena.dupe(u8, candidate);
        try used_keys.put(arena, dup, {});
        return dup;
    }
    var counter: usize = 2;
    while (true) : (counter += 1) {
        const suffixed = try std.fmt.allocPrint(arena, "{s}-{d}", .{ candidate, counter });
        if (!used_keys.contains(suffixed)) {
            try used_keys.put(arena, suffixed, {});
            return suffixed;
        }
    }
}

fn resolveOwnPaneGroupKey(
    arena: std.mem.Allocator,
    ind_idx: usize,
    out_idx: usize,
    out_shape: Shape,
    role: ?Role,
    explicit_group: []const u8,
    overlay_heatmap_and_lines: bool,
    has_own_oscillator: bool,
    has_own_bounded_oscillator: bool,
) ![]const u8 {
    const trimmed_group = std.mem.trim(u8, explicit_group, " \t\r\n");
    if (trimmed_group.len > 0) {
        return std.fmt.allocPrint(arena, "custom:{s}", .{trimmed_group});
    }

    if (overlay_heatmap_and_lines and (out_shape == .heatmap or out_shape == .scalar)) {
        return std.fmt.allocPrint(arena, "ind:{d}:heatmap_overlay", .{ind_idx});
    }
    if (out_shape == .heatmap) {
        return std.fmt.allocPrint(arena, "ind:{d}:heatmap:{d}", .{ ind_idx, out_idx });
    }

    var bucket: []const u8 = "other";
    if (role) |r_val| {
        bucket = switch (r_val) {
            .oscillator, .histogram => "oscillator",
            .bounded_oscillator => "bounded_oscillator",
            .signal, .envelope => if (has_own_bounded_oscillator and !has_own_oscillator)
                "bounded_oscillator"
            else if (has_own_oscillator)
                "oscillator"
            else if (has_own_bounded_oscillator)
                "bounded_oscillator"
            else
                "signal_envelope",
            .directional => "directional",
            .volatility => "volatility",
            .cycle_period => "cycle_period",
            .cycle_phase => "cycle_phase",
            .regime_flag => "regime_flag",
            .reversal => "reversal",
            .correlation => "correlation",
            .volume_flow => "volume_flow",
            .fractal_dimension => "fractal_dimension",
            .distribution, .polyline, .support_resistance => "distribution",
            else => "other",
        };
    }
    return std.fmt.allocPrint(arena, "ind:{d}:{s}", .{ ind_idx, bucket });
}

fn resolveOutputSpecs(
    arena: std.mem.Allocator,
    configs: []const IndicatorConfig,
    factory_results: []const FactoryResult,
    used_keys: *std.StringHashMapUnmanaged(void),
) ![]ResolvedOutputSpec {
    var all_specs = std.ArrayList(ResolvedOutputSpec).empty;

    for (factory_results, 0..) |res, ind_idx| {
        const cfg = configs[ind_idx];
        var meta: Metadata = undefined;
        res.indicator.metadata(&meta);
        const desc_opt = indicators.descriptorOf(meta.identifier);

        var output_count = meta.outputs_len;
        if (desc_opt) |desc| {
            if (desc.outputs.len > output_count) {
                output_count = desc.outputs.len;
            }
        }

        for (cfg.outputs) |ov_entry| {
            const parsed_idx = std.fmt.parseInt(usize, ov_entry.raw_key, 10) catch {
                return error.InvalidOutputOverrideIndex;
            };
            if (parsed_idx >= output_count) return error.InvalidOutputOverrideIndex;
        }

        const ind_mnemonic = try arena.dupe(u8, meta.mnemonic);
        const ind_description = try arena.dupe(u8, meta.description);

        var prelim = std.ArrayList(PreliminaryOutput).empty;
        var own_heatmap_count: usize = 0;
        var own_scalar_count: usize = 0;
        var has_own_oscillator = false;
        var has_own_bounded_oscillator = false;

        for (0..output_count) |out_idx| {
            var out_shape: Shape = .scalar;
            var out_role: ?Role = null;
            var out_pane: Pane = .own;
            var mnemonic = try std.fmt.allocPrint(arena, "{s}[{d}]", .{ ind_mnemonic, out_idx });
            var description = ind_description;

            if (out_idx < meta.outputs_len) {
                const out_meta = meta.outputs_buf[out_idx];
                if (out_meta.mnemonic.len > 0) {
                    mnemonic = try arena.dupe(u8, out_meta.mnemonic);
                }
                if (out_meta.description.len > 0) {
                    description = try arena.dupe(u8, out_meta.description);
                }
                out_shape = out_meta.shape;
            }
            if (desc_opt) |desc| {
                if (out_idx < desc.outputs.len) {
                    const out_desc = desc.outputs[out_idx];
                    out_shape = out_desc.shape;
                    out_role = out_desc.role;
                    out_pane = out_desc.pane;
                }
            }

            const ov_opt = cfg.findOverride(out_idx);
            const has_ov = ov_opt != null;
            const ov = ov_opt orelse OutputOverride{};
            if (has_ov and ov.enabled != null and !ov.enabled.?) {
                continue;
            }

            const pane_choice = if (has_ov and ov.pane.len > 0) ov.pane else cfg.pane;
            const dest = try parsePaneDestination(pane_choice, out_pane);

            if (has_ov and ov.render_as.len > 0 and
                !std.mem.eql(u8, ov.render_as, "line") and
                !std.mem.eql(u8, ov.render_as, "lineArea"))
            {
                return error.InvalidRenderAs;
            }

            if (dest == .own and (!has_ov or ov.group.len == 0)) {
                if (out_shape == .heatmap) own_heatmap_count += 1;
                if (out_shape == .scalar) own_scalar_count += 1;
                if (out_role == .oscillator) has_own_oscillator = true;
                if (out_role == .bounded_oscillator) has_own_bounded_oscillator = true;
            }

            try prelim.append(arena, .{
                .output_idx = out_idx,
                .mnemonic = mnemonic,
                .description = description,
                .out_shape = out_shape,
                .role = out_role,
                .dest = dest,
                .override = ov,
                .has_override = has_ov,
            });
        }

        const overlay_heatmap_and_lines = own_heatmap_count == 1 and own_scalar_count > 0;

        for (prelim.items) |item| {
            const ov_mnem = std.mem.trim(u8, item.override.mnemonic, " \t\r\n");
            const display_mnemonic = if (item.has_override and ov_mnem.len > 0)
                try arena.dupe(u8, ov_mnem)
            else
                item.mnemonic;

            const base_key = try deriveOutputKey(
                arena,
                cfg.key,
                ind_mnemonic,
                item.mnemonic,
                item.output_idx,
                output_count,
                item.override,
            );
            const series_key = try allocateUniqueKey(arena, base_key, used_keys);
            const group_key = if (item.dest == .own)
                try resolveOwnPaneGroupKey(
                    arena,
                    ind_idx,
                    item.output_idx,
                    item.out_shape,
                    item.role,
                    item.override.group,
                    overlay_heatmap_and_lines,
                    has_own_oscillator,
                    has_own_bounded_oscillator,
                )
            else
                "";

            try all_specs.append(arena, .{
                .indicator_idx = ind_idx,
                .output_idx = item.output_idx,
                .series_key = series_key,
                .mnemonic = display_mnemonic,
                .description = item.description,
                .output_shape = item.out_shape,
                .role = item.role,
                .target_pane = item.dest,
                .group_key = group_key,
                .override = item.override,
                .has_override = item.has_override,
            });
        }
    }

    return all_specs.toOwnedSlice(arena);
}

fn nullableFloat(val: f64) ?f64 {
    if (!std.math.isFinite(val)) return null;
    if (val == 0) return 0;
    return val;
}

const JVal = union(enum) {
    null_val: void,
    bool_val: bool,
    int_val: i64,
    float_val: f64,
    str_val: []const u8,
    raw_json_val: std.json.Value,
    array_val: []const JVal,
    object_val: []const JField,
};

const JField = struct {
    key: []const u8,
    val: JVal,
};

const ObjBuilder = struct {
    arena: std.mem.Allocator,
    fields: std.ArrayList(JField) = .empty,

    fn put(self: *ObjBuilder, key: []const u8, val: JVal) !void {
        try self.fields.append(self.arena, .{ .key = key, .val = val });
    }

    fn finish(self: *ObjBuilder) !JVal {
        return .{ .object_val = try self.fields.toOwnedSlice(self.arena) };
    }
};

fn writeIndent(writer: *Io.Writer, spaces: usize) !void {
    for (0..spaces) |_| {
        try writer.writeByte(' ');
    }
}

fn writeJsonEscapedString(writer: *Io.Writer, text: []const u8) !void {
    try writer.writeByte('"');
    for (text) |ch| {
        switch (ch) {
            '"' => try writer.writeAll("\\\""),
            '\\' => try writer.writeAll("\\\\"),
            '\x08' => try writer.writeAll("\\b"),
            '\x0C' => try writer.writeAll("\\f"),
            '\n' => try writer.writeAll("\\n"),
            '\r' => try writer.writeAll("\\r"),
            '\t' => try writer.writeAll("\\t"),
            0x00...0x07, 0x0B, 0x0E...0x1F => try writer.print("\\u{x:0>4}", .{ch}),
            else => try writer.writeByte(ch),
        }
    }
    try writer.writeByte('"');
}

fn writeFormattedFloat(writer: *Io.Writer, raw_val: f64) !void {
    const val: f64 = if (raw_val == 0) 0 else raw_val;
    if (@trunc(val) == val and @abs(val) <= 9007199254740991.0) {
        try writer.print("{d}", .{@as(i64, @intFromFloat(val))});
        return;
    }
    try std.json.Stringify.value(val, .{}, writer);
}

fn writeStdJsonValue(writer: *Io.Writer, val: std.json.Value, current_indent: usize) !void {
    switch (val) {
        .null => try writer.writeAll("null"),
        .bool => |flag| try writer.writeAll(if (flag) "true" else "false"),
        .integer => |num| try writer.print("{d}", .{num}),
        .float => |num| try writeFormattedFloat(writer, num),
        .number_string => |txt| try writer.writeAll(txt),
        .string => |txt| try writeJsonEscapedString(writer, txt),
        .array => |arr| {
            if (arr.items.len == 0) {
                try writer.writeAll("[]");
                return;
            }
            try writer.writeAll("[\n");
            const inner = current_indent + 2;
            for (arr.items, 0..) |item, idx| {
                try writeIndent(writer, inner);
                try writeStdJsonValue(writer, item, inner);
                if (idx + 1 < arr.items.len) try writer.writeByte(',');
                try writer.writeByte('\n');
            }
            try writeIndent(writer, current_indent);
            try writer.writeByte(']');
        },
        .object => |obj| {
            if (obj.count() == 0) {
                try writer.writeAll("{}");
                return;
            }
            try writer.writeAll("{\n");
            const inner = current_indent + 2;
            var iter = obj.iterator();
            var idx: usize = 0;
            const total = obj.count();
            while (iter.next()) |entry| : (idx += 1) {
                try writeIndent(writer, inner);
                try writeJsonEscapedString(writer, entry.key_ptr.*);
                try writer.writeAll(": ");
                try writeStdJsonValue(writer, entry.value_ptr.*, inner);
                if (idx + 1 < total) try writer.writeByte(',');
                try writer.writeByte('\n');
            }
            try writeIndent(writer, current_indent);
            try writer.writeByte('}');
        },
    }
}

fn writeJVal(writer: *Io.Writer, val: JVal, current_indent: usize) !void {
    switch (val) {
        .null_val => try writer.writeAll("null"),
        .bool_val => |flag| try writer.writeAll(if (flag) "true" else "false"),
        .int_val => |num| try writer.print("{d}", .{num}),
        .float_val => |num| try writeFormattedFloat(writer, num),
        .str_val => |txt| try writeJsonEscapedString(writer, txt),
        .raw_json_val => |raw_v| try writeStdJsonValue(writer, raw_v, current_indent),
        .array_val => |items| {
            if (items.len == 0) {
                try writer.writeAll("[]");
                return;
            }
            try writer.writeAll("[\n");
            const inner = current_indent + 2;
            for (items, 0..) |item, idx| {
                try writeIndent(writer, inner);
                try writeJVal(writer, item, inner);
                if (idx + 1 < items.len) try writer.writeByte(',');
                try writer.writeByte('\n');
            }
            try writeIndent(writer, current_indent);
            try writer.writeByte(']');
        },
        .object_val => |fields| {
            if (fields.len == 0) {
                try writer.writeAll("{}");
                return;
            }
            try writer.writeAll("{\n");
            const inner = current_indent + 2;
            for (fields, 0..) |field_entry, idx| {
                try writeIndent(writer, inner);
                try writeJsonEscapedString(writer, field_entry.key);
                try writer.writeAll(": ");
                try writeJVal(writer, field_entry.val, inner);
                if (idx + 1 < fields.len) try writer.writeByte(',');
                try writer.writeByte('\n');
            }
            try writeIndent(writer, current_indent);
            try writer.writeByte('}');
        },
    }
}

fn serializeJValAlloc(allocator: std.mem.Allocator, root: JVal) ![]u8 {
    var out_writer: Io.Writer.Allocating = .init(allocator);
    errdefer out_writer.deinit();
    try writeJVal(&out_writer.writer, root, 0);
    try out_writer.writer.writeByte('\n');
    return out_writer.toOwnedSlice();
}

fn optFloatJVal(maybe_val: ?f64) JVal {
    if (maybe_val) |val| {
        return .{ .float_val = val };
    }
    return .{ .null_val = {} };
}

fn buildSeriesEntryJVal(
    arena: std.mem.Allocator,
    series_type: []const u8,
    mnemonic: []const u8,
    description: []const u8,
    annotation_type: []const u8,
    data_items: []const JVal,
) !JVal {
    var obj = ObjBuilder{ .arena = arena };
    try obj.put("type", .{ .str_val = series_type });
    if (mnemonic.len > 0) try obj.put("mnemonic", .{ .str_val = mnemonic });
    if (description.len > 0) try obj.put("description", .{ .str_val = description });
    if (annotation_type.len > 0) try obj.put("annotationType", .{ .str_val = annotation_type });
    try obj.put("data", .{ .array_val = data_items });
    return obj.finish();
}

fn buildPrimarySeriesDataJVal(
    arena: std.mem.Allocator,
    kind: DataKind,
    records: []const CsvRecord,
    window_indices: []const usize,
    window_times: []const []const u8,
) ![]JVal {
    var items = try arena.alloc(JVal, window_indices.len);
    for (window_indices, 0..) |rec_idx, pos| {
        const rec = &records[rec_idx];
        var obj = ObjBuilder{ .arena = arena };
        try obj.put("time", .{ .str_val = window_times[pos] });

        switch (kind) {
            .ohlcv => {
                try obj.put("open", .{ .float_val = rec.bar.open });
                try obj.put("high", .{ .float_val = rec.bar.high });
                try obj.put("low", .{ .float_val = rec.bar.low });
                try obj.put("close", .{ .float_val = rec.bar.close });
                if (rec.has_bar_volume) {
                    try obj.put("volume", .{ .float_val = rec.bar.volume });
                }
            },
            .trade => {
                try obj.put("price", .{ .float_val = rec.trade.price });
                if (rec.has_trade_volume) {
                    try obj.put("volume", .{ .float_val = rec.trade.volume });
                }
            },
            .quote => {
                try obj.put("askPrice", .{ .float_val = rec.quote.ask_price });
                try obj.put("bidPrice", .{ .float_val = rec.quote.bid_price });
                if (rec.has_quote_sizes) {
                    try obj.put("askSize", .{ .float_val = rec.quote.ask_size });
                    try obj.put("bidSize", .{ .float_val = rec.quote.bid_size });
                }
            },
            .scalar => {
                try obj.put("value", .{ .float_val = rec.scalar.value });
            },
        }
        items[pos] = try obj.finish();
    }
    return items;
}

fn buildCollectedSeriesJVal(
    arena: std.mem.Allocator,
    spec: ResolvedOutputSpec,
    collected: CollectedSeries,
    window_times: []const []const u8,
) !JVal {
    switch (collected) {
        .none => return .{ .null_val = {} },
        .scalar => |vals| {
            var pts = try arena.alloc(JVal, vals.len);
            for (vals, 0..) |maybe_v, pos| {
                var obj = ObjBuilder{ .arena = arena };
                try obj.put("time", .{ .str_val = window_times[pos] });
                try obj.put("value", optFloatJVal(maybe_v));
                pts[pos] = try obj.finish();
            }
            return buildSeriesEntryJVal(arena, "scalar", spec.mnemonic, spec.description, "", pts);
        },
        .band => |bands| {
            var pts = try arena.alloc(JVal, bands.len);
            for (bands, 0..) |sample, pos| {
                var obj = ObjBuilder{ .arena = arena };
                try obj.put("time", .{ .str_val = window_times[pos] });
                try obj.put("upper", optFloatJVal(sample.upper));
                try obj.put("lower", optFloatJVal(sample.lower));
                pts[pos] = try obj.finish();
            }
            return buildSeriesEntryJVal(arena, "band", spec.mnemonic, spec.description, "", pts);
        },
        .heatmap => |rows| {
            var fallback_first: f64 = 0;
            var fallback_last: f64 = 0;
            var fallback_res: f64 = 0;
            var has_fallback = false;

            for (rows) |row| {
                if (row.present and std.math.isFinite(row.param_first) and std.math.isFinite(row.param_last)) {
                    fallback_first = row.param_first;
                    fallback_last = row.param_last;
                    if (std.math.isFinite(row.param_res) and row.param_res > 0) {
                        fallback_res = row.param_res;
                    }
                    has_fallback = true;
                    break;
                }
            }

            var pts = try arena.alloc(JVal, rows.len);
            for (rows, 0..) |row, pos| {
                var p_first = fallback_first;
                var p_last = fallback_last;
                var p_res = fallback_res;
                var min_val: ?f64 = null;
                var max_val: ?f64 = null;
                var values_jv: []JVal = &.{};

                if (row.present) {
                    if (std.math.isFinite(row.param_first)) {
                        p_first = row.param_first;
                    } else if (!has_fallback) {
                        p_first = 0;
                    }
                    if (std.math.isFinite(row.param_last)) {
                        p_last = row.param_last;
                    } else if (!has_fallback) {
                        p_last = 0;
                    }
                    if (std.math.isFinite(row.param_res) and row.param_res > 0) {
                        p_res = row.param_res;
                    }
                    if (!row.is_empty) {
                        min_val = row.min_val;
                        max_val = row.max_val;
                        values_jv = try arena.alloc(JVal, row.values.len);
                        for (row.values, 0..) |elem, elem_idx| {
                            values_jv[elem_idx] = optFloatJVal(elem);
                        }
                    }
                }

                var obj = ObjBuilder{ .arena = arena };
                try obj.put("time", .{ .str_val = window_times[pos] });
                try obj.put("parameterFirst", .{ .float_val = p_first });
                try obj.put("parameterLast", .{ .float_val = p_last });
                if (p_res != 0) {
                    try obj.put("parameterResolution", .{ .float_val = p_res });
                }
                try obj.put("valueMin", optFloatJVal(min_val));
                try obj.put("valueMax", optFloatJVal(max_val));
                try obj.put("values", .{ .array_val = values_jv });
                pts[pos] = try obj.finish();
            }
            return buildSeriesEntryJVal(arena, "heatmap", spec.mnemonic, spec.description, "", pts);
        },
        .levels => |vals| {
            var pts = try arena.alloc(JVal, vals.len);
            for (vals, 0..) |lv_val, idx| {
                var obj = ObjBuilder{ .arena = arena };
                try obj.put("value", .{ .float_val = lv_val });
                pts[idx] = try obj.finish();
            }
            return buildSeriesEntryJVal(arena, "annotation", spec.mnemonic, spec.description, "hline-multi", pts);
        },
        .polyline => |poly_data| {
            var seg_list = std.ArrayList(JVal).empty;
            if (poly_data.win_pos) |anchor_pos| {
                const anchor_isize: isize = @intCast(anchor_pos);
                const total_times: isize = @intCast(window_times.len);
                for (0..poly_data.points.len - 1) |pt_idx| {
                    const pt1 = poly_data.points[pt_idx];
                    const pt2 = poly_data.points[pt_idx + 1];
                    const win_idx1 = anchor_isize - @as(isize, pt1.offset);
                    const win_idx2 = anchor_isize - @as(isize, pt2.offset);
                    if (win_idx1 < 0 or win_idx1 >= total_times or win_idx2 < 0 or win_idx2 >= total_times) {
                        continue;
                    }
                    if (!std.math.isFinite(pt1.value) or !std.math.isFinite(pt2.value)) {
                        continue;
                    }
                    var obj = ObjBuilder{ .arena = arena };
                    try obj.put("time1", .{ .str_val = window_times[@intCast(win_idx1)] });
                    try obj.put("value1", .{ .float_val = pt1.value });
                    try obj.put("time2", .{ .str_val = window_times[@intCast(win_idx2)] });
                    try obj.put("value2", .{ .float_val = pt2.value });
                    try seg_list.append(arena, try obj.finish());
                }
            }
            const segs = try seg_list.toOwnedSlice(arena);
            return buildSeriesEntryJVal(arena, "annotation", spec.mnemonic, spec.description, "line", segs);
        },
    }
}

const PaneState = struct {
    series: []const []const u8 = &.{},
    height: JVal,
    value_format: []const u8 = ",.2f",
    value_margin_percentage_factor: f64 = 0.05,
    heatmap: ?JVal = null,
    bands: std.ArrayList(JVal) = .empty,
    line_areas: std.ArrayList(JVal) = .empty,
    horizontals: std.ArrayList(JVal) = .empty,
    lines: std.ArrayList(JVal) = .empty,
    annotations: std.ArrayList(JVal) = .empty,

    fn finalize(self: *PaneState, arena: std.mem.Allocator) !JVal {
        var obj = ObjBuilder{ .arena = arena };
        if (self.series.len > 0) {
            var ser_jv = try arena.alloc(JVal, self.series.len);
            for (self.series, 0..) |name, idx| {
                ser_jv[idx] = .{ .str_val = name };
            }
            try obj.put("series", .{ .array_val = ser_jv });
        }
        try obj.put("height", self.height);
        if (self.value_format.len > 0) {
            try obj.put("valueFormat", .{ .str_val = self.value_format });
        }
        try obj.put("valueMarginPercentageFactor", .{ .float_val = self.value_margin_percentage_factor });
        if (self.heatmap) |hm_jv| {
            try obj.put("heatmap", hm_jv);
        }
        if (self.bands.items.len > 0) {
            try obj.put("bands", .{ .array_val = try self.bands.toOwnedSlice(arena) });
        }
        if (self.line_areas.items.len > 0) {
            try obj.put("lineAreas", .{ .array_val = try self.line_areas.toOwnedSlice(arena) });
        }
        if (self.horizontals.items.len > 0) {
            try obj.put("horizontals", .{ .array_val = try self.horizontals.toOwnedSlice(arena) });
        }
        if (self.lines.items.len > 0) {
            try obj.put("lines", .{ .array_val = try self.lines.toOwnedSlice(arena) });
        }
        if (self.annotations.items.len > 0) {
            try obj.put("annotations", .{ .array_val = try self.annotations.toOwnedSlice(arena) });
        }
        return obj.finish();
    }
};

fn serializeHorizontalJVal(arena: std.mem.Allocator, horiz: HorizontalSpec) !JVal {
    var obj = ObjBuilder{ .arena = arena };
    try obj.put("value", .{ .float_val = horiz.value });
    if (horiz.color.len > 0) try obj.put("color", .{ .str_val = horiz.color });
    if (horiz.width != 0) try obj.put("width", .{ .float_val = horiz.width });
    if (horiz.dash.len > 0) try obj.put("dash", .{ .str_val = horiz.dash });
    return obj.finish();
}

fn heightOrDefaultJVal(maybe_val: ?std.json.Value, default_int: i64) JVal {
    if (maybe_val) |val| {
        return .{ .raw_json_val = val };
    }
    return .{ .int_val = default_int };
}

fn buildStudyLayoutJVal(
    arena: std.mem.Allocator,
    cfg: StudyConfig,
    primary_key: []const u8,
    specs: []const ResolvedOutputSpec,
) !JVal {
    const opts = cfg.layout;
    const trimmed_interp = std.mem.trim(u8, opts.interpolation, " \t\r\n");
    const default_interp = if (trimmed_interp.len > 0) trimmed_interp else "linear";

    const price_height = heightOrDefaultJVal(opts.price_pane_height, 300);
    const ind_height = heightOrDefaultJVal(opts.indicator_pane_height, 80);
    const hm_height = heightOrDefaultJVal(opts.heatmap_pane_height, 120);

    const primary_series_slice = try arena.dupe([]const u8, &.{primary_key});
    var price_pane = PaneState{
        .series = primary_series_slice,
        .height = price_height,
    };

    var indicator_panes = std.ArrayList(PaneState).empty;
    var pane_index_by_group = std.StringHashMapUnmanaged(usize).empty;
    var first_own_pane_by_ind = std.AutoHashMapUnmanaged(usize, usize).empty;

    var line_color_idx: usize = 0;
    var band_color_idx: usize = 0;
    var area_color_idx: usize = 0;

    const PaletteState = struct {
        line_idx: *usize,
        band_idx: *usize,
        area_idx: *usize,

        fn nextLine(self: @This(), custom: []const u8) []const u8 {
            const trimmed = std.mem.trim(u8, custom, " \t\r\n");
            if (trimmed.len > 0) return trimmed;
            const chosen = default_line_palette[self.line_idx.* % default_line_palette.len];
            self.line_idx.* += 1;
            return chosen;
        }

        fn nextBand(self: @This(), custom: []const u8) []const u8 {
            const trimmed = std.mem.trim(u8, custom, " \t\r\n");
            if (trimmed.len > 0) return trimmed;
            const chosen = default_band_palette[self.band_idx.* % default_band_palette.len];
            self.band_idx.* += 1;
            return chosen;
        }

        fn nextArea(self: @This(), custom: []const u8) []const u8 {
            const trimmed = std.mem.trim(u8, custom, " \t\r\n");
            if (trimmed.len > 0) return trimmed;
            const chosen = default_area_palette[self.area_idx.* % default_area_palette.len];
            self.area_idx.* += 1;
            return chosen;
        }
    };

    const palette = PaletteState{
        .line_idx = &line_color_idx,
        .band_idx = &band_color_idx,
        .area_idx = &area_color_idx,
    };

    for (specs) |spec| {
        if (spec.target_pane == .none) continue;

        const target_pane_ptr: *PaneState = switch (spec.target_pane) {
            .none => unreachable,
            .price => &price_pane,
            .own => blk: {
                const pane_idx = if (pane_index_by_group.get(spec.group_key)) |existing|
                    existing
                else new_blk: {
                    const created = indicator_panes.items.len;
                    try pane_index_by_group.put(arena, spec.group_key, created);
                    try indicator_panes.append(arena, .{ .height = ind_height });
                    break :new_blk created;
                };
                if (!first_own_pane_by_ind.contains(spec.indicator_idx) and spec.output_shape != .heatmap) {
                    try first_own_pane_by_ind.put(arena, spec.indicator_idx, pane_idx);
                }
                break :blk &indicator_panes.items[pane_idx];
            },
        };

        const ov_interp = std.mem.trim(u8, spec.override.interpolation, " \t\r\n");
        const interp = if (ov_interp.len > 0) ov_interp else default_interp;
        const line_width: f64 = if (spec.override.width) |w_val| (if (w_val > 0) w_val else 1.5) else 1.5;

        switch (spec.output_shape) {
            .heatmap => {
                var hm_obj = ObjBuilder{ .arena = arena };
                try hm_obj.put("series", .{ .str_val = spec.series_key });
                if (spec.override.gradient) |grad_val| {
                    const skip_empty = switch (grad_val) {
                        .string => |txt| txt.len == 0,
                        else => false,
                    };
                    if (!skip_empty) {
                        try hm_obj.put("gradient", .{ .raw_json_val = grad_val });
                    }
                } else {
                    try hm_obj.put("gradient", .{ .str_val = "viridis" });
                }
                const invert = spec.override.invert_gradient orelse false;
                try hm_obj.put("invertGradient", .{ .bool_val = invert });
                target_pane_ptr.heatmap = try hm_obj.finish();
                target_pane_ptr.height = hm_height;
                target_pane_ptr.value_format = ",.0f";
            },
            .band => {
                var band_obj = ObjBuilder{ .arena = arena };
                try band_obj.put("series", .{ .str_val = spec.series_key });
                try band_obj.put("color", .{ .str_val = palette.nextBand(spec.override.color) });
                if (interp.len > 0) try band_obj.put("interpolation", .{ .str_val = interp });
                try target_pane_ptr.bands.append(arena, try band_obj.finish());
            },
            .levels, .polyline => {
                const ann_type = if (spec.output_shape == .levels) "hline-multi" else "line";
                var ann_obj = ObjBuilder{ .arena = arena };
                try ann_obj.put("type", .{ .str_val = ann_type });
                try ann_obj.put("series", .{ .str_val = spec.series_key });
                const chosen_color = palette.nextLine(spec.override.color);
                if (chosen_color.len > 0) try ann_obj.put("color", .{ .str_val = chosen_color });
                if (line_width != 0) try ann_obj.put("width", .{ .float_val = line_width });
                if (spec.override.dash.len > 0) try ann_obj.put("dash", .{ .str_val = spec.override.dash });
                try target_pane_ptr.annotations.append(arena, try ann_obj.finish());
            },
            .scalar => {
                const render_as_area = std.mem.eql(u8, spec.override.render_as, "lineArea") or
                    (spec.override.render_as.len == 0 and spec.role == .histogram);
                if (render_as_area) {
                    const baseline = spec.override.baseline orelse 0.0;
                    var area_obj = ObjBuilder{ .arena = arena };
                    try area_obj.put("series", .{ .str_val = spec.series_key });
                    try area_obj.put("value", .{ .float_val = baseline });
                    try area_obj.put("color", .{ .str_val = palette.nextArea(spec.override.color) });
                    if (interp.len > 0) try area_obj.put("interpolation", .{ .str_val = interp });
                    try target_pane_ptr.line_areas.append(arena, try area_obj.finish());
                } else {
                    var line_obj = ObjBuilder{ .arena = arena };
                    try line_obj.put("series", .{ .str_val = spec.series_key });
                    const chosen_color = palette.nextLine(spec.override.color);
                    if (chosen_color.len > 0) try line_obj.put("color", .{ .str_val = chosen_color });
                    if (line_width != 0) try line_obj.put("width", .{ .float_val = line_width });
                    if (spec.override.dash.len > 0) try line_obj.put("dash", .{ .str_val = spec.override.dash });
                    if (interp.len > 0) try line_obj.put("interpolation", .{ .str_val = interp });
                    try target_pane_ptr.lines.append(arena, try line_obj.finish());
                }
            },
        }

        for (spec.override.horizontals) |horiz| {
            try target_pane_ptr.horizontals.append(arena, try serializeHorizontalJVal(arena, horiz));
        }

        if (spec.target_pane == .own and !first_own_pane_by_ind.contains(spec.indicator_idx)) {
            if (pane_index_by_group.get(spec.group_key)) |pane_idx| {
                try first_own_pane_by_ind.put(arena, spec.indicator_idx, pane_idx);
            }
        }
    }

    for (cfg.indicators, 0..) |ind_cfg, ind_idx| {
        if (ind_cfg.horizontals.len == 0) continue;
        if (first_own_pane_by_ind.get(ind_idx)) |own_idx| {
            for (ind_cfg.horizontals) |horiz| {
                try indicator_panes.items[own_idx].horizontals.append(
                    arena,
                    try serializeHorizontalJVal(arena, horiz),
                );
            }
        } else if (std.ascii.eqlIgnoreCase(std.mem.trim(u8, ind_cfg.pane, " \t\r\n"), "price")) {
            for (ind_cfg.horizontals) |horiz| {
                try price_pane.horizontals.append(arena, try serializeHorizontalJVal(arena, horiz));
            }
        }
    }

    const width_jv: JVal = if (opts.width) |w_val| .{ .raw_json_val = w_val } else .{ .str_val = "100%" };
    var width_min = opts.width_min;
    if (width_min == null and opts.width_max == null) {
        width_min = 600;
    }

    const axis_left = opts.axis_left orelse true;
    const axis_right = opts.axis_right orelse false;
    const crosshair = opts.crosshair orelse true;
    const volume_in_price = opts.volume_in_price_pane orelse true;
    const show_nav = opts.nav orelse true;
    const trimmed_ann_fmt = std.mem.trim(u8, opts.time_annotation_format, " \t\r\n");
    const time_ann_fmt = if (trimmed_ann_fmt.len > 0) trimmed_ann_fmt else "%Y-%m-%d";
    const trimmed_ticks_fmt = std.mem.trim(u8, opts.time_ticks_format, " \t\r\n");
    const time_ticks_fmt = if (trimmed_ticks_fmt.len > 0) trimmed_ticks_fmt else "%Y-%m-%d";

    var margin_obj = ObjBuilder{ .arena = arena };
    try margin_obj.put("left", .{ .int_val = 0 });
    try margin_obj.put("top", .{ .int_val = 5 });
    try margin_obj.put("right", .{ .int_val = 0 });
    try margin_obj.put("bottom", .{ .int_val = 5 });

    var ind_panes_jv = try arena.alloc(JVal, indicator_panes.items.len);
    for (indicator_panes.items, 0..) |*pane_state, idx| {
        ind_panes_jv[idx] = try pane_state.finalize(arena);
    }

    var doc = ObjBuilder{ .arena = arena };
    if (cfg.description.len > 0) try doc.put("description", .{ .str_val = cfg.description });
    try doc.put("width", width_jv);
    if (width_min) |wm| try doc.put("widthMin", .{ .int_val = wm });
    if (opts.width_max) |wmax| try doc.put("widthMax", .{ .int_val = wmax });
    try doc.put("margin", try margin_obj.finish());
    try doc.put("axisLeft", .{ .bool_val = axis_left });
    try doc.put("axisRight", .{ .bool_val = axis_right });
    try doc.put("crosshair", .{ .bool_val = crosshair });
    try doc.put("volumeInPricePane", .{ .bool_val = volume_in_price });
    if (opts.linear_view.len > 0) try doc.put("linearView", .{ .str_val = opts.linear_view });
    try doc.put("timeAnnotationFormat", .{ .str_val = time_ann_fmt });
    try doc.put("timeTicksFormat", .{ .str_val = time_ticks_fmt });
    if (opts.time_ticks) |tt| try doc.put("timeTicks", .{ .int_val = tt });
    if (!show_nav) try doc.put("nav", .{ .bool_val = false });
    try doc.put("pricePane", try price_pane.finalize(arena));
    try doc.put("indicatorPanes", .{ .array_val = ind_panes_jv });
    if (show_nav) {
        var nav_obj = ObjBuilder{ .arena = arena };
        try nav_obj.put("height", .{ .int_val = 30 });
        try nav_obj.put("hasLine", .{ .bool_val = false });
        try nav_obj.put("hasArea", .{ .bool_val = true });
        try nav_obj.put("hasTimeAxis", .{ .bool_val = true });
        try doc.put("navigationPane", try nav_obj.finish());
    }
    return doc.finish();
}

pub fn buildStudyJsonAlloc(
    out_allocator: std.mem.Allocator,
    io: Io,
    cfg: StudyConfig,
    input_records: []const CsvRecord,
    zone_root: []const u8,
) !StudyOutputBytes {
    var arena_state = std.heap.ArenaAllocator.init(out_allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();

    const kind = try csv.parseDataKind(cfg.data.data_type);
    const zone = timezone.DataTimeZone.load(arena, io, cfg.data.data_time_zone, zone_root) catch |err| {
        std.debug.print("istudy: data.dataTimeZone {s}: {s}\n", .{ cfg.data.data_time_zone, @errorName(err) });
        return err;
    };
    const records = try csv.resolveRecords(arena, input_records, zone);
    const selection = try selectWindowIndices(arena, records, cfg.data, zone);

    var factory_results = std.ArrayList(FactoryResult).empty;
    defer {
        for (factory_results.items) |res| res.deinit(out_allocator);
        factory_results.deinit(out_allocator);
    }

    for (cfg.indicators) |ind_cfg| {
        const ident = Identifier.fromStr(ind_cfg.identifier) orelse return error.UnknownIndicator;
        const res = try indicators.factory.create(out_allocator, ident, ind_cfg.params_json);
        try factory_results.append(out_allocator, res);
    }

    var used_keys = std.StringHashMapUnmanaged(void).empty;
    const primary_key = try allocateUniqueKey(arena, try derivePrimaryKey(arena, cfg.data), &used_keys);
    const trimmed_mnem = std.mem.trim(u8, cfg.data.mnemonic, " \t\r\n");
    const primary_mnemonic = if (trimmed_mnem.len > 0) trimmed_mnem else primary_key;

    const specs = try resolveOutputSpecs(arena, cfg.indicators, factory_results.items, &used_keys);

    var emit_pos_by_record = std.AutoHashMapUnmanaged(usize, usize).empty;
    for (selection.window_indices, 0..) |rec_idx, win_pos| {
        try emit_pos_by_record.put(arena, rec_idx, win_pos);
    }

    var collected = try arena.alloc(CollectedSeries, specs.len);
    for (specs, 0..) |spec, spec_idx| {
        if (spec.target_pane == .none) {
            collected[spec_idx] = .{ .none = {} };
            continue;
        }
        switch (spec.output_shape) {
            .scalar => {
                const arr = try arena.alloc(?f64, selection.window_indices.len);
                @memset(arr, null);
                collected[spec_idx] = .{ .scalar = arr };
            },
            .band => {
                const arr = try arena.alloc(BandSample, selection.window_indices.len);
                @memset(arr, .{});
                collected[spec_idx] = .{ .band = arr };
            },
            .heatmap => {
                const arr = try arena.alloc(RawHeatmapRow, selection.window_indices.len);
                @memset(arr, .{});
                collected[spec_idx] = .{ .heatmap = arr };
            },
            .levels => {
                collected[spec_idx] = .{ .levels = &.{} };
            },
            .polyline => {
                collected[spec_idx] = .{ .polyline = .{} };
            },
        }
    }

    var specs_by_ind = try arena.alloc(std.ArrayList(usize), factory_results.items.len);
    for (specs_by_ind) |*list| list.* = .empty;
    for (specs, 0..) |spec, spec_idx| {
        if (spec.target_pane != .none) {
            try specs_by_ind[spec.indicator_idx].append(arena, spec_idx);
        }
    }

    for (selection.feed_indices) |rec_idx| {
        const rec = &records[rec_idx];
        const maybe_win_pos = emit_pos_by_record.get(rec_idx);
        for (factory_results.items, 0..) |res, ind_idx| {
            const out_arr = updateIndicatorWithRecord(res.indicator, kind, rec);
            if (maybe_win_pos) |win_pos| {
                const out_slice = out_arr.slice();
                for (specs_by_ind[ind_idx].items) |spec_idx| {
                    const spec = specs[spec_idx];
                    if (spec.output_idx >= out_slice.len) continue;
                    const out_val = out_slice[spec.output_idx];
                    switch (collected[spec_idx]) {
                        .none => {},
                        .scalar => |vals| {
                            switch (out_val) {
                                .scalar => |sc| vals[win_pos] = nullableFloat(sc.value),
                                else => {},
                            }
                        },
                        .band => |bands| {
                            switch (out_val) {
                                .band => |bd| {
                                    if (!bd.isEmpty()) {
                                        bands[win_pos] = .{
                                            .upper = nullableFloat(bd.upper),
                                            .lower = nullableFloat(bd.lower),
                                        };
                                    }
                                },
                                else => {},
                            }
                        },
                        .heatmap => |rows| {
                            switch (out_val) {
                                .heatmap => |*hm| {
                                    const hm_vals = hm.valuesSlice();
                                    var copied_vals: []?f64 = &.{};
                                    var min_val: ?f64 = null;
                                    var max_val: ?f64 = null;
                                    if (!hm.isEmpty()) {
                                        min_val = nullableFloat(hm.value_min);
                                        max_val = nullableFloat(hm.value_max);
                                        copied_vals = try arena.alloc(?f64, hm_vals.len);
                                        for (hm_vals, 0..) |raw_v, elem_idx| {
                                            copied_vals[elem_idx] = nullableFloat(raw_v);
                                        }
                                    }
                                    rows[win_pos] = .{
                                        .present = true,
                                        .param_first = hm.parameter_first,
                                        .param_last = hm.parameter_last,
                                        .param_res = hm.parameter_resolution,
                                        .is_empty = hm.isEmpty(),
                                        .min_val = min_val,
                                        .max_val = max_val,
                                        .values = copied_vals,
                                    };
                                },
                                else => {},
                            }
                        },
                        .levels => |*latest_lv| {
                            switch (out_val) {
                                .levels => |*lvs| {
                                    if (!lvs.isEmpty()) {
                                        var finite_vals = std.ArrayList(f64).empty;
                                        for (lvs.levelsSlice()) |entry| {
                                            if (std.math.isFinite(entry.value)) {
                                                try finite_vals.append(arena, entry.value);
                                            }
                                        }
                                        latest_lv.* = try finite_vals.toOwnedSlice(arena);
                                    }
                                },
                                else => {},
                            }
                        },
                        .polyline => |*poly_slot| {
                            switch (out_val) {
                                .polyline => |*pl| {
                                    const pts_slice = pl.pointsSlice();
                                    if (pts_slice.len >= 2) {
                                        poly_slot.win_pos = win_pos;
                                        poly_slot.points = try arena.dupe(Point, pts_slice);
                                    }
                                },
                                else => {},
                            }
                        },
                    }
                }
            }
        }
    }

    var window_times = try arena.alloc([]const u8, selection.window_indices.len);
    for (selection.window_indices, 0..) |rec_idx, win_pos| {
        window_times[win_pos] = records[rec_idx].time_text;
    }

    var series_obj = ObjBuilder{ .arena = arena };
    const primary_data_jv = try buildPrimarySeriesDataJVal(
        arena,
        kind,
        records,
        selection.window_indices,
        window_times,
    );
    try series_obj.put(
        primary_key,
        try buildSeriesEntryJVal(
            arena,
            kind.seriesType(),
            primary_mnemonic,
            cfg.data.description,
            "",
            primary_data_jv,
        ),
    );

    for (specs, 0..) |spec, spec_idx| {
        if (spec.target_pane == .none) continue;
        try series_obj.put(
            spec.series_key,
            try buildCollectedSeriesJVal(arena, spec, collected[spec_idx], window_times),
        );
    }

    var data_doc = ObjBuilder{ .arena = arena };
    if (cfg.description.len > 0) {
        try data_doc.put("description", .{ .str_val = cfg.description });
    }
    try data_doc.put("series", try series_obj.finish());
    const data_root = try data_doc.finish();

    const generated_layout = try buildStudyLayoutJVal(arena, cfg, primary_key, specs);
    const layout_root: JVal = if (cfg.layout.viewer_options == .object and cfg.layout.viewer_options.object.count() > 0)
        .{ .raw_json_val = try layout_merge.mergeLayout(arena, try jvalToJson(arena, generated_layout), cfg.layout.viewer_options, .root) }
    else
        generated_layout;

    const data_bytes = try serializeJValAlloc(out_allocator, data_root);
    errdefer out_allocator.free(data_bytes);
    const layout_bytes = try serializeJValAlloc(out_allocator, layout_root);

    return .{
        .data_json = data_bytes,
        .layout_json = layout_bytes,
    };
}

fn jvalToJson(arena: std.mem.Allocator, value: JVal) !std.json.Value {
    return switch (value) {
        .null_val => .null,
        .bool_val => |flag| .{ .bool = flag },
        .int_val => |number| .{ .integer = number },
        .float_val => |number| .{ .float = number },
        .str_val => |text| .{ .string = text },
        .raw_json_val => |raw| raw,
        .array_val => |items| blk: {
            var array = std.json.Array.init(arena);
            for (items) |item| try array.append(try jvalToJson(arena, item));
            break :blk .{ .array = array };
        },
        .object_val => |fields| blk: {
            var object: std.json.ObjectMap = .empty;
            for (fields) |entry| try object.put(arena, entry.key, try jvalToJson(arena, entry.val));
            break :blk .{ .object = object };
        },
    };
}
