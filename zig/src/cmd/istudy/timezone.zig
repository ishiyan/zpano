//! Dependency-free TZif lookup. Allocation belongs to the caller's study arena.
const std = @import("std");
const calendar = @import("csv.zig");
const invalid = error.InvalidTimeZoneData;

const Reader = struct {
    data: []const u8,
    pos: usize = 0,
    fn take(self: *Reader, n: usize) ![]const u8 {
        const end = std.math.add(usize, self.pos, n) catch return invalid;
        if (end > self.data.len) return invalid;
        const result = self.data[self.pos..end];
        self.pos = end;
        return result;
    }
    fn uint(self: *Reader) !u32 {
        const bytes = try self.take(4);
        return std.mem.readInt(u32, bytes[0..4], .big);
    }
    fn header(self: *Reader) !struct { version: u8, counts: [6]usize } {
        if (!std.mem.eql(u8, try self.take(4), "TZif")) return invalid;
        const version = (try self.take(16))[0];
        if (version != 0 and version != '2' and version != '3') return invalid;
        var counts: [6]usize = undefined;
        for (&counts) |*c| c.* = try self.uint();
        return .{ .version = version, .counts = counts };
    }
};
fn blockSize(c: [6]usize, width: usize) !usize {
    var total: usize = 0;
    const parts = [_]usize{
        std.math.mul(usize, c[3], width + 1) catch return invalid,
        std.math.mul(usize, c[4], 6) catch return invalid,
        c[5],
        std.math.mul(usize, c[2], width + 4) catch return invalid,
        c[0],
        c[1],
    };
    for (parts) |part| total = std.math.add(usize, total, part) catch return invalid;
    return total;
}
const Rule = struct { kind: u8 = 'N', a: i64 = 0, b: i64 = 0, c: i64 = 0, seconds: i64 = 7200 };
const Posix = struct {
    text: []const u8,
    pos: usize = 0,
    fn peek(self: Posix) ?u8 {
        return if (self.pos < self.text.len) self.text[self.pos] else null;
    }
    fn name(self: *Posix) !void {
        const start = self.pos;
        if (self.peek() == '<') {
            self.pos += 1;
            const begin = self.pos;
            while (self.peek()) |c| {
                if (c == '>') break;
                self.pos += 1;
            }
            if (self.pos == begin or self.peek() != '>') return invalid;
            self.pos += 1;
        } else {
            while (self.peek()) |c| {
                if (!std.ascii.isAlphabetic(c)) break;
                self.pos += 1;
            }
            if (self.pos - start < 3) return invalid;
        }
    }
    fn number(self: *Posix, max: i64) !i64 {
        const start = self.pos;
        var n: i64 = 0;
        while (self.peek()) |c| {
            if (!std.ascii.isDigit(c)) break;
            n = n * 10 + @as(i64, c - '0');
            self.pos += 1;
            if (n > max) return invalid;
        }
        if (self.pos == start) return invalid;
        return n;
    }
    fn seconds(self: *Posix) !i64 {
        const sign: i64 = if (self.peek() == '-') -1 else 1;
        if (self.peek() == '+' or self.peek() == '-') self.pos += 1;
        var n = (try self.number(167)) * 3600;
        if (self.peek() == ':') {
            self.pos += 1;
            n += (try self.number(59)) * 60;
            if (self.peek() == ':') {
                self.pos += 1;
                n += try self.number(59);
            }
        }
        return sign * n;
    }
    fn expect(self: *Posix, c: u8) !void {
        if (self.peek() != c) return invalid;
        self.pos += 1;
    }
    fn rule(self: *Posix) !Rule {
        try self.expect(',');
        var r = Rule{};
        if (self.peek() == 'M') {
            self.pos += 1;
            r.kind = 'M';
            r.a = try self.number(12);
            try self.expect('.');
            r.b = try self.number(5);
            try self.expect('.');
            r.c = try self.number(6);
            if (r.a < 1 or r.b < 1) return invalid;
        } else {
            if (self.peek() == 'J') {
                self.pos += 1;
                r.kind = 'J';
            }
            r.a = try self.number(365);
            if (r.kind == 'J' and r.a == 0) return invalid;
        }
        if (self.peek() == '/') {
            self.pos += 1;
            r.seconds = try self.seconds();
        }
        return r;
    }
};
const Future = struct {
    standard: i64,
    daylight: i64,
    rules: ?struct { start: Rule, end: Rule } = null,
    fn parse(text: []const u8) !?Future {
        if (text.len == 0) return null;
        var p = Posix{ .text = text };
        try p.name();
        const standard = -(try p.seconds());
        if (p.peek() == null) return .{ .standard = standard, .daylight = standard };
        try p.name();
        const daylight = if (p.peek() == ',') standard + 3600 else -(try p.seconds());
        const start = try p.rule();
        const end = try p.rule();
        if (p.peek() != null) return invalid;
        return .{ .standard = standard, .daylight = daylight, .rules = .{ .start = start, .end = end } };
    }
    fn offsetAt(self: Future, sec: i64) i64 {
        const rules = self.rules orelse return self.standard;
        const year = calendar.civilFromDays(@divFloor(sec, 86400)).year;
        const start = transition(year, rules.start, self.standard);
        const end = transition(year, rules.end, self.daylight);
        const dst = if (start < end) sec >= start and sec < end else sec >= start or sec < end;
        return if (dst) self.daylight else self.standard;
    }
};
fn transition(year: i32, r: Rule, offset: i64) i64 {
    const jan = calendar.daysFromCivil(year, 1, 1);
    var day = r.a;
    if (r.kind == 'J') {
        day -= 1;
        if (r.a >= 60 and @mod(year, 4) == 0 and (@mod(year, 100) != 0 or @mod(year, 400) == 0)) day += 1;
    } else if (r.kind == 'M') {
        const month: u32 = @intCast(r.a);
        const first = calendar.daysFromCivil(year, month, 1);
        const weekday = @mod(first + 4, 7);
        var date = 1 + @mod(r.c - weekday, 7) + (r.b - 1) * 7;
        const next = if (month == 12) calendar.daysFromCivil(year + 1, 1, 1) else calendar.daysFromCivil(year, month + 1, 1);
        if (date > next - first) date -= 7;
        day = first - jan + date - 1;
    }
    return (jan + day) * 86400 + r.seconds - offset;
}
const Tzif = struct {
    times: []i64,
    indices: []const u8,
    offsets: []i64,
    initial: usize,
    future: ?Future,
    fn parse(arena: std.mem.Allocator, data: []const u8) !Tzif {
        var reader = Reader{ .data = data };
        const h = try reader.header();
        var c = h.counts;
        var width: usize = 4;
        if (h.version != 0) {
            _ = try reader.take(try blockSize(c, 4));
            c = (try reader.header()).counts;
            width = 8;
        }
        if (c[4] == 0 or c[4] > 256 or c[5] == 0 or (try blockSize(c, width)) > data.len - reader.pos) return invalid;
        const times = try arena.alloc(i64, c[3]);
        for (times, 0..) |*sec, i| {
            sec.* = if (width == 8) blk: {
                const bytes = try reader.take(8);
                break :blk std.mem.readInt(i64, bytes[0..8], .big);
            } else @as(i32, @bitCast(try reader.uint()));
            if (i > 0 and sec.* <= times[i - 1]) return invalid;
        }
        const indices = try reader.take(c[3]);
        for (indices) |index| {
            if (index >= c[4]) return invalid;
        }
        const offsets = try arena.alloc(i64, c[4]);
        var initial: ?usize = null;
        for (offsets, 0..) |*offset, i| {
            offset.* = @as(i32, @bitCast(try reader.uint()));
            const tail = try reader.take(2);
            if (tail[0] > 1 or tail[1] >= c[5]) return invalid;
            if (tail[0] == 0 and initial == null) initial = i;
        }
        _ = try reader.take(c[5] + c[2] * (width + 4) + c[0] + c[1]);
        const footer = data[reader.pos..];
        var future: ?Future = null;
        if (width == 8) {
            if (footer.len < 2 or footer[0] != '\n' or footer[footer.len - 1] != '\n') return invalid;
            future = try Future.parse(footer[1 .. footer.len - 1]);
        }
        return .{ .times = times, .indices = indices, .offsets = offsets, .initial = initial orelse 0, .future = future };
    }
    fn offsetAt(self: Tzif, sec: i64) i64 {
        if (self.future) |f| {
            if (self.times.len == 0 or sec >= self.times[self.times.len - 1]) return f.offsetAt(sec);
        }
        var lo: usize = 0;
        var hi = self.times.len;
        while (lo < hi) {
            const mid = lo + (hi - lo) / 2;
            if (self.times[mid] <= sec) lo = mid + 1 else hi = mid;
        }
        return self.offsets[if (lo == 0) self.initial else self.indices[lo - 1]];
    }
    fn resolve(self: Tzif, wall: i64) !i64 {
        var candidates: [258]i64 = undefined;
        var count: usize = 0;
        var offsets: [258]i64 = undefined;
        @memcpy(offsets[0..self.offsets.len], self.offsets);
        var len = self.offsets.len;
        if (self.future) |f| {
            offsets[len] = f.standard;
            offsets[len + 1] = f.daylight;
            len += 2;
        }
        for (offsets[0..len]) |offset| {
            if (self.offsetAt(wall - offset) != offset) continue;
            var found = false;
            for (candidates[0..count]) |candidate| {
                if (candidate == offset) {
                    found = true;
                    break;
                }
            }
            if (!found) {
                candidates[count] = offset;
                count += 1;
            }
        }
        if (count == 0) return error.NonexistentLocalTime;
        if (count > 1) return error.AmbiguousLocalTime;
        return candidates[0];
    }
};

pub const Resolution = struct {
    seconds: i64,
    offset: ?i64,
    utc: bool,
    negative_zero: bool,
};
pub const DataTimeZone = struct {
    local: bool = false,
    fixed: ?i64 = null,
    fixed_utc: bool = false,
    negative_zero: bool = false,
    zone: ?Tzif = null,
    pub fn load(arena: std.mem.Allocator, io: std.Io, raw: []const u8, root: []const u8) !DataTimeZone {
        const name = std.mem.trim(u8, raw, " \t\r\n");
        if (name.len == 0 or std.ascii.eqlIgnoreCase(name, "local")) return .{ .local = true };
        if (std.ascii.eqlIgnoreCase(name, "UTC") or std.ascii.eqlIgnoreCase(name, "Z")) return .{ .fixed = 0, .fixed_utc = true };
        if (name[0] == '+' or name[0] == '-') {
            const offset = try calendar.parseTimezone(name);
            return .{ .fixed = offset, .negative_zero = offset == 0 and name[0] == '-' };
        }
        var parts = std.mem.splitScalar(u8, name, '/');
        while (parts.next()) |part| {
            if (part.len == 0 or std.mem.eql(u8, part, ".") or std.mem.eql(u8, part, "..") or std.mem.indexOfScalar(u8, part, '\\') != null) return error.InvalidDataTimeZone;
        }
        const path = try std.fs.path.join(arena, &.{ if (root.len > 0) root else "/usr/share/zoneinfo", name });
        const bytes = try std.Io.Dir.cwd().readFileAlloc(io, path, arena, .unlimited);
        return .{ .zone = try Tzif.parse(arena, bytes) };
    }
    pub fn resolve(self: DataTimeZone, wall: i64, source: ?i64, utc: bool, negative_zero: bool, filter: bool) !Resolution {
        var offset = source;
        var is_utc = utc;
        var neg_zero = negative_zero;
        if (!(self.local or (filter and source != null))) {
            offset = if (self.fixed) |value| value else try self.zone.?.resolve(wall);
            is_utc = self.fixed_utc;
            neg_zero = self.negative_zero;
        }
        const value = offset orelse 0;
        if (offset != null and (@mod(value, 60) != 0 or value <= -86400 or value >= 86400)) return error.UnrepresentableTimeZoneOffset;
        return .{ .seconds = wall - value, .offset = offset, .utc = is_utc, .negative_zero = neg_zero };
    }
};
