const std = @import("std");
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

fn isExistingDir(io: Io, path: []const u8) bool {
    const dir_handle = Io.Dir.cwd().openDir(io, path, .{}) catch return false;
    dir_handle.close(io);
    return true;
}

pub fn resolveOutputPathsAlloc(
    allocator: std.mem.Allocator,
    io: Io,
    comptime name: []const u8,
    output_arg: []const u8,
) !OutputPaths {
    var trimmed = std.mem.trim(u8, output_arg, " \t\r\n");
    if (trimmed.len == 0) {
        const data_p = try allocator.dupe(u8, name ++ "-data.json");
        errdefer allocator.free(data_p);
        const layout_p = try allocator.dupe(u8, name ++ "-layout.json");
        return .{ .data_path = data_p, .layout_path = layout_p };
    }

    if (std.mem.endsWith(u8, trimmed, "/") or
        std.mem.endsWith(u8, trimmed, std.fs.path.sep_str) or
        isExistingDir(io, trimmed))
    {
        const data_p = try std.fs.path.join(allocator, &.{ trimmed, name ++ "-data.json" });
        errdefer allocator.free(data_p);
        const layout_p = try std.fs.path.join(allocator, &.{ trimmed, name ++ "-layout.json" });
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

pub fn writeFileAll(io: Io, path: []const u8, bytes: []const u8) !void {
    const file = try Io.Dir.cwd().createFile(io, path, .{});
    defer file.close(io);
    try file.writePositionalAll(io, bytes, 0);
}

pub fn slugifyIdentifier(arena: std.mem.Allocator, raw: []const u8) ![]const u8 {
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

pub fn allocateUniqueKey(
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
