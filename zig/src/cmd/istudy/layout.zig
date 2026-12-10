//! Merge opaque viewer options over the automatic layout.
const std = @import("std");
const Value = std.json.Value;

fn toolOption(key: []const u8) bool {
    for ([_][]const u8{ "pricePaneHeight", "indicatorPaneHeight", "heatmapPaneHeight", "interpolation" }) |name| {
        if (std.mem.eql(u8, key, name)) return true;
    }
    return false;
}

pub fn viewerOptions(value: Value) !Value {
    var object = value.object;
    for ([_][]const u8{ "pricePane", "navigationPane" }) |key| {
        if (object.get(key)) |pane| {
            if (pane != .null and pane != .object) return error.InvalidLayoutPane;
        }
    }
    if (object.get("indicatorPanes")) |panes| {
        if (panes != .null) {
            if (panes != .array) return error.InvalidLayoutIndicatorPanes;
            for (panes.array.items) |pane| {
                if (pane != .object) return error.InvalidLayoutPane;
            }
        }
    }
    var i: usize = 0;
    while (i < object.count()) {
        if (toolOption(object.keys()[i])) {
            _ = object.orderedRemove(object.keys()[i]);
        } else i += 1;
    }
    return .{ .object = object };
}

pub const Context = enum { root, pane, other };

fn additiveArray(key: []const u8) bool {
    for ([_][]const u8{ "series", "annotations", "lines", "bands", "lineAreas", "horizontals" }) |name| {
        if (std.mem.eql(u8, key, name)) return true;
    }
    return false;
}

pub fn mergeLayout(arena: std.mem.Allocator, base: Value, patch: Value, context: Context) !Value {
    if (base != .object or patch != .object) return patch;
    var merged: std.json.ObjectMap = .empty;
    var before = base.object.iterator();
    while (before.next()) |entry| try merged.put(arena, entry.key_ptr.*, entry.value_ptr.*);
    var after = patch.object.iterator();
    while (after.next()) |entry| {
        const key = entry.key_ptr.*;
        const value = entry.value_ptr.*;
        const original = merged.get(key) orelse .null;
        if (original == .array and value == .array) {
            if (context == .root and std.mem.eql(u8, key, "indicatorPanes")) {
                var panes = std.json.Array.init(arena);
                try panes.appendSlice(original.array.items);
                for (value.array.items, 0..) |pane, i| {
                    if (i < panes.items.len) {
                        panes.items[i] = try mergeLayout(arena, panes.items[i], pane, .pane);
                    } else try panes.append(pane);
                }
                try merged.put(arena, key, .{ .array = panes });
                continue;
            }
            if (context == .pane and additiveArray(key)) {
                var items = std.json.Array.init(arena);
                try items.appendSlice(original.array.items);
                for (value.array.items) |item| {
                    var duplicate = false;
                    if (std.mem.eql(u8, key, "series") and item == .string) {
                        for (items.items) |existing| {
                            if (existing == .string and std.mem.eql(u8, existing.string, item.string)) {
                                duplicate = true;
                                break;
                            }
                        }
                    }
                    if (!duplicate) try items.append(item);
                }
                try merged.put(arena, key, .{ .array = items });
                continue;
            }
        }
        const child: Context = if (context == .root and (std.mem.eql(u8, key, "pricePane") or std.mem.eql(u8, key, "navigationPane"))) .pane else .other;
        try merged.put(arena, key, try mergeLayout(arena, original, value, child));
    }
    return .{ .object = merged };
}
