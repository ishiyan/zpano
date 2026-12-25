const std = @import("std");
const study = @import("study.zig");

const LoadedSettings = struct {
    cfg: study.StudyConfig,
    data_settings_path: []const u8,
};

pub fn loadStudySettings(arena: std.mem.Allocator, io: std.Io, settings_path: []const u8) !LoadedSettings {
    var layers: std.ArrayList(std.json.ObjectMap) = .empty;
    var seen: std.StringHashMapUnmanaged([]const u8) = .empty;
    var data_settings_path: ?[]const u8 = null;
    var path = settings_path;
    var merged = while (true) {
        const raw = std.Io.Dir.cwd().readFileAlloc(io, path, arena, .unlimited) catch |err| {
            std.debug.print("istudy: read settings \"{s}\": {s}\n", .{ path, @errorName(err) });
            return err;
        };
        const json = std.json.parseFromSliceLeaky(std.json.Value, arena, raw, .{}) catch |err| {
            std.debug.print("istudy: {s}: decode config: {s}\n", .{ path, @errorName(err) });
            return error.InvalidConfigJson;
        };
        var layer = switch (json) {
            .object => |object| object,
            else => {
                std.debug.print("istudy: {s}: decode config: top-level JSON value must be an object\n", .{path});
                return error.InvalidConfigType;
            },
        };

        const include = layer.get("include");
        if (layers.items.len > 0 or include != null) {
            const canonical = std.Io.Dir.cwd().realPathFileAlloc(io, path, arena) catch |err| {
                std.debug.print("istudy: resolve settings \"{s}\": {s}\n", .{ path, @errorName(err) });
                return err;
            };
            const entry = try seen.getOrPut(arena, canonical);
            if (entry.found_existing) {
                std.debug.print("istudy: {s}: include cycle: \"{s}\" refers to settings already loaded as \"{s}\"\n", .{ settings_path, path, entry.value_ptr.* });
                return error.SettingsIncludeCycle;
            }
            entry.value_ptr.* = path;
        }

        if (layer.get("data")) |data| {
            if (data_settings_path == null and data == .object and data.object.contains("file")) {
                data_settings_path = path;
            }
        }
        const value = include orelse break layer;
        if (value != .string or std.mem.trim(u8, value.string, " \t\r\n").len == 0) {
            std.debug.print("istudy: {s}: include must be a nonblank path string\n", .{path});
            return error.InvalidSettingsInclude;
        }
        _ = layer.orderedRemove("include");
        try layers.append(arena, layer);
        path = if (std.fs.path.isAbsolute(value.string))
            value.string
        else if (std.fs.path.dirname(path)) |dir|
            try std.fs.path.join(arena, &.{ dir, value.string })
        else
            value.string;
    };

    while (layers.pop()) |layer| {
        try mergeSettings(arena, &merged, layer);
    }
    const cfg = study.parseStudySettings(arena, merged) catch |err| {
        std.debug.print("istudy: {s}: decode config: {s}\n", .{ settings_path, @errorName(err) });
        return err;
    };
    return .{ .cfg = cfg, .data_settings_path = data_settings_path orelse settings_path };
}

fn mergeSettings(arena: std.mem.Allocator, base: *std.json.ObjectMap, patch: std.json.ObjectMap) !void {
    var fields = patch.iterator();
    while (fields.next()) |field| {
        const entry = try base.getOrPut(arena, field.key_ptr.*);
        const value = field.value_ptr.*;
        if (entry.found_existing and entry.value_ptr.* == .object and value == .object) {
            try mergeSettings(arena, &entry.value_ptr.object, value.object);
        } else {
            entry.value_ptr.* = value;
        }
    }
}
