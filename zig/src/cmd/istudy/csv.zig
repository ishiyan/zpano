const std = @import("std");
const entities = @import("entities");
const timezone = @import("timezone.zig");

const Bar = entities.Bar;
const Quote = entities.Quote;
const Scalar = entities.Scalar;
const Trade = entities.Trade;
const Io = std.Io;

pub const DataKind = enum(u8) {
    ohlcv = 1,
    trade = 2,
    quote = 3,
    scalar = 4,

    pub fn seriesType(self: DataKind) []const u8 {
        return switch (self) {
            .ohlcv => "bar",
            .trade => "trade",
            .quote => "quote",
            .scalar => "scalar",
        };
    }
};

pub fn parseDataKind(raw: []const u8) !DataKind {
    const trimmed = std.mem.trim(u8, raw, " \t\r\n");
    if (std.ascii.eqlIgnoreCase(trimmed, "ohlcv") or std.ascii.eqlIgnoreCase(trimmed, "bar")) {
        return .ohlcv;
    }
    if (std.ascii.eqlIgnoreCase(trimmed, "trade")) {
        return .trade;
    }
    if (std.ascii.eqlIgnoreCase(trimmed, "quote")) {
        return .quote;
    }
    if (std.ascii.eqlIgnoreCase(trimmed, "scalar")) {
        return .scalar;
    }
    return error.UnsupportedDataType;
}

pub const UtcTimestamp = struct {
    epoch_seconds: i64,
    nanosecond: u32,

    pub fn compare(self: UtcTimestamp, other: UtcTimestamp) std.math.Order {
        if (self.epoch_seconds < other.epoch_seconds) return .lt;
        if (self.epoch_seconds > other.epoch_seconds) return .gt;
        if (self.nanosecond < other.nanosecond) return .lt;
        if (self.nanosecond > other.nanosecond) return .gt;
        return .eq;
    }

    pub fn formatUtcAlloc(self: UtcTimestamp, allocator: std.mem.Allocator) ![]u8 {
        const utc_days = @divFloor(self.epoch_seconds, 86400);
        const sec_of_day: u64 = @intCast(self.epoch_seconds - utc_days * 86400);
        const hour: u32 = @intCast(sec_of_day / 3600);
        const rem: u32 = @intCast(sec_of_day % 3600);
        const minute: u32 = rem / 60;
        const second: u32 = rem % 60;
        const civil = civilFromDays(utc_days);
        const abs_year: u32 = @intCast(@max(civil.year, 0));

        if (self.nanosecond == 0) {
            return std.fmt.allocPrint(
                allocator,
                "{d:0>4}-{d:0>2}-{d:0>2}T{d:0>2}:{d:0>2}:{d:0>2}Z",
                .{ abs_year, civil.month, civil.day, hour, minute, second },
            );
        }

        var frac_buf: [9]u8 = undefined;
        _ = try std.fmt.bufPrint(&frac_buf, "{d:0>9}", .{self.nanosecond});
        var frac_len: usize = 9;
        while (frac_len > 1 and frac_buf[frac_len - 1] == '0') {
            frac_len -= 1;
        }
        return std.fmt.allocPrint(
            allocator,
            "{d:0>4}-{d:0>2}-{d:0>2}T{d:0>2}:{d:0>2}:{d:0>2}.{s}Z",
            .{ abs_year, civil.month, civil.day, hour, minute, second, frac_buf[0..frac_len] },
        );
    }
};

pub const CsvRecord = struct {
    timestamp: UtcTimestamp,
    clock: Clock,
    time_text: []const u8 = "",
    line_number: usize = 0,
    bar: Bar = .{ .time = 0, .open = 0, .high = 0, .low = 0, .close = 0, .volume = 0 },
    has_bar_volume: bool = false,
    trade: Trade = .{ .time = 0, .price = 0, .volume = 0 },
    has_trade_volume: bool = false,
    quote: Quote = .{ .time = 0, .bid_price = 0, .ask_price = 0, .bid_size = 0, .ask_size = 0 },
    has_quote_sizes: bool = false,
    scalar: Scalar = .{ .time = 0, .value = 0 },
};

const CivilDate = struct {
    year: i32,
    month: u32,
    day: u32,
};

fn isLeapYear(year: i32) bool {
    return @rem(year, 4) == 0 and (@rem(year, 100) != 0 or @rem(year, 400) == 0);
}

fn daysInMonth(year: i32, month: u32) u32 {
    return switch (month) {
        1, 3, 5, 7, 8, 10, 12 => 31,
        4, 6, 9, 11 => 30,
        2 => if (isLeapYear(year)) 29 else 28,
        else => 0,
    };
}

pub fn daysFromCivil(year: i32, month: u32, day: u32) i64 {
    const adj_year: i64 = @as(i64, year) - (if (month <= 2) @as(i64, 1) else @as(i64, 0));
    const era = @divFloor(adj_year, 400);
    const year_of_era = adj_year - era * 400;
    const month_i64: i64 = @intCast(month);
    const month_prime = month_i64 + (if (month <= 2) @as(i64, 9) else @as(i64, -3));
    const day_of_year = @divFloor(153 * month_prime + 2, 5) + @as(i64, day) - 1;
    const day_of_era = year_of_era * 365 + @divFloor(year_of_era, 4) - @divFloor(year_of_era, 100) + day_of_year;
    return era * 146097 + day_of_era - 719468;
}

pub fn civilFromDays(days: i64) CivilDate {
    const shifted = days + 719468;
    const era = @divFloor(shifted, 146097);
    const day_of_era = shifted - era * 146097;
    const year_of_era = @divFloor(
        day_of_era - @divFloor(day_of_era, 1460) + @divFloor(day_of_era, 36524) - @divFloor(day_of_era, 146096),
        365,
    );
    const year_base = year_of_era + era * 400;
    const day_of_year = day_of_era - (365 * year_of_era + @divFloor(year_of_era, 4) - @divFloor(year_of_era, 100));
    const month_prime = @divFloor(5 * day_of_year + 2, 153);
    const day: u32 = @intCast(day_of_year - @divFloor(153 * month_prime + 2, 5) + 1);
    const month: u32 = @intCast(if (month_prime < 10) month_prime + 3 else month_prime - 9);
    const year: i32 = @intCast(year_base + (if (month <= 2) @as(i64, 1) else @as(i64, 0)));
    return .{ .year = year, .month = month, .day = day };
}

fn isAsciiDigit(ch: u8) bool {
    return ch >= '0' and ch <= '9';
}

fn parseFixedDigits(segment: []const u8) !u32 {
    var total: u32 = 0;
    for (segment) |ch| {
        if (!isAsciiDigit(ch)) return error.InvalidTimestamp;
        total = total * 10 + @as(u32, ch - '0');
    }
    return total;
}

pub fn parseTimezone(raw: []const u8) !i64 {
    if (std.mem.eql(u8, raw, "Z")) return 0;
    if (raw.len < 3 or (raw[0] != '+' and raw[0] != '-')) return error.InvalidTimestamp;

    const sign: i64 = if (raw[0] == '-') -1 else 1;
    const body = raw[1..];
    var tz_hour: u32 = 0;
    var tz_minute: u32 = 0;

    switch (body.len) {
        2 => {
            tz_hour = try parseFixedDigits(body);
        },
        4 => {
            tz_hour = try parseFixedDigits(body[0..2]);
            tz_minute = try parseFixedDigits(body[2..4]);
        },
        5 => {
            if (body[2] != ':') return error.InvalidTimestamp;
            tz_hour = try parseFixedDigits(body[0..2]);
            tz_minute = try parseFixedDigits(body[3..5]);
        },
        else => return error.InvalidTimestamp,
    }

    if (tz_hour > 23 or tz_minute > 59) return error.InvalidTimestamp;
    return sign * (@as(i64, tz_hour) * 3600 + @as(i64, tz_minute) * 60);
}

fn buildValidatedTimestamp(
    year: i32,
    month: u32,
    day: u32,
    hour: u32,
    minute: u32,
    second: u32,
    nanosecond: u32,
    offset_seconds: i64,
) !UtcTimestamp {
    const max_day = daysInMonth(year, month);
    if (max_day == 0 or day < 1 or day > max_day) return error.InvalidTimestamp;
    const days = daysFromCivil(year, month, day);
    const epoch_seconds = days * 86400 + @as(i64, hour) * 3600 + @as(i64, minute) * 60 + @as(i64, second) - offset_seconds;
    return .{ .epoch_seconds = epoch_seconds, .nanosecond = nanosecond };
}

pub fn parseTimestamp(raw: []const u8) !UtcTimestamp {
    var rest = std.mem.trim(u8, raw, " \t\r\n");
    if (rest.len < 8) return error.InvalidTimestamp;

    const year: i32 = @intCast(try parseFixedDigits(rest[0..4]));
    var month: u32 = 0;
    var day: u32 = 0;

    switch (rest[4]) {
        '/', '-' => |sep| {
            if (rest.len < 10 or rest[7] != sep) return error.InvalidTimestamp;
            month = try parseFixedDigits(rest[5..7]);
            day = try parseFixedDigits(rest[8..10]);
            rest = rest[10..];
        },
        else => {
            if (!isAsciiDigit(rest[4])) return error.InvalidTimestamp;
            month = try parseFixedDigits(rest[4..6]);
            day = try parseFixedDigits(rest[6..8]);
            rest = rest[8..];
        },
    }

    if (month < 1 or month > 12 or day < 1 or day > 31) return error.InvalidTimestamp;
    if (rest.len == 0) {
        return buildValidatedTimestamp(year, month, day, 0, 0, 0, 0, 0);
    }

    if (rest[0] != ' ' and rest[0] != 'T') return error.InvalidTimestamp;
    rest = rest[1..];
    if (rest.len < 4) return error.InvalidTimestamp;

    const hour = try parseFixedDigits(rest[0..2]);
    if (hour > 23) return error.InvalidTimestamp;
    rest = rest[2..];

    var has_colon = false;
    if (rest.len > 0 and rest[0] == ':') {
        has_colon = true;
        rest = rest[1..];
    }
    if (rest.len < 2) return error.InvalidTimestamp;
    const minute = try parseFixedDigits(rest[0..2]);
    if (minute > 59) return error.InvalidTimestamp;
    rest = rest[2..];

    var second: u32 = 0;
    var nanosecond: u32 = 0;
    var offset_seconds: i64 = 0;

    if (rest.len > 0) {
        switch (rest[0]) {
            'Z', '+', '-' => {
                offset_seconds = try parseTimezone(rest);
                rest = "";
            },
            '.' => return error.InvalidTimestamp,
            else => {
                if (has_colon) {
                    if (rest[0] != ':') return error.InvalidTimestamp;
                    rest = rest[1..];
                } else if (rest[0] == ':') {
                    return error.InvalidTimestamp;
                }

                if (rest.len < 2) return error.InvalidTimestamp;
                second = try parseFixedDigits(rest[0..2]);
                if (second > 59) return error.InvalidTimestamp;
                rest = rest[2..];

                if (rest.len > 0 and rest[0] == '.') {
                    rest = rest[1..];
                    var digit_count: usize = 0;
                    while (digit_count < rest.len and isAsciiDigit(rest[digit_count])) : (digit_count += 1) {}
                    if (digit_count < 1 or digit_count > 7) return error.InvalidTimestamp;
                    var scale: u32 = 100_000_000;
                    for (0..digit_count) |idx| {
                        nanosecond += @as(u32, rest[idx] - '0') * scale;
                        scale /= 10;
                    }
                    rest = rest[digit_count..];
                }

                if (rest.len > 0) {
                    offset_seconds = try parseTimezone(rest);
                    rest = "";
                }
            },
        }
    }

    if (rest.len != 0) return error.InvalidTimestamp;
    return buildValidatedTimestamp(year, month, day, hour, minute, second, nanosecond, offset_seconds);
}

pub fn parseUpperBoundTimestamp(raw: []const u8) !UtcTimestamp {
    const trimmed = std.mem.trim(u8, raw, " \t\r\n");
    const parsed = try parseTimestamp(trimmed);
    if (std.mem.indexOfAny(u8, trimmed, " T") == null) {
        return .{
            .epoch_seconds = parsed.epoch_seconds + 86399,
            .nanosecond = 999_999_999,
        };
    }
    return parsed;
}

fn parseFiniteFloat(raw: []const u8) !f64 {
    if (raw.len == 0) return error.InvalidFloat;
    const val = std.fmt.parseFloat(f64, raw) catch return error.InvalidFloat;
    if (!std.math.isFinite(val)) return error.InvalidFloat;
    return val;
}

fn parseCsvRecord(fields: []const []const u8, kind: DataKind) !CsvRecord {
    if (fields.len < 2) return error.InvalidCsvRow;
    const timestamp = try parseTimestamp(fields[0]);
    const clock = try parseClock(fields[0]);
    const entity_time = timestamp.epoch_seconds;

    switch (kind) {
        .ohlcv => {
            if (fields.len != 5 and fields.len != 6) return error.InvalidCsvRow;
            const open_price = try parseFiniteFloat(fields[1]);
            const high_price = try parseFiniteFloat(fields[2]);
            const low_price = try parseFiniteFloat(fields[3]);
            const close_price = try parseFiniteFloat(fields[4]);
            var volume: f64 = 0;
            var has_volume = false;
            if (fields.len == 6 and fields[5].len > 0) {
                volume = try parseFiniteFloat(fields[5]);
                has_volume = true;
            }
            return .{
                .timestamp = timestamp,
                .clock = clock,
                .bar = .{
                    .time = entity_time,
                    .open = open_price,
                    .high = high_price,
                    .low = low_price,
                    .close = close_price,
                    .volume = volume,
                },
                .has_bar_volume = has_volume,
            };
        },
        .trade => {
            if (fields.len != 2 and fields.len != 3) return error.InvalidCsvRow;
            const price = try parseFiniteFloat(fields[1]);
            var volume: f64 = 0;
            var has_volume = false;
            if (fields.len == 3 and fields[2].len > 0) {
                volume = try parseFiniteFloat(fields[2]);
                has_volume = true;
            }
            return .{
                .timestamp = timestamp,
                .clock = clock,
                .trade = .{
                    .time = entity_time,
                    .price = price,
                    .volume = volume,
                },
                .has_trade_volume = has_volume,
            };
        },
        .quote => {
            if (fields.len != 3 and fields.len != 5) return error.InvalidCsvRow;
            const ask_price = try parseFiniteFloat(fields[1]);
            const bid_price = try parseFiniteFloat(fields[2]);
            var ask_size: f64 = 0;
            var bid_size: f64 = 0;
            var has_sizes = false;
            if (fields.len == 5 and (fields[3].len > 0 or fields[4].len > 0)) {
                if (fields[3].len == 0 or fields[4].len == 0) return error.InvalidCsvRow;
                ask_size = try parseFiniteFloat(fields[3]);
                bid_size = try parseFiniteFloat(fields[4]);
                has_sizes = true;
            }
            return .{
                .timestamp = timestamp,
                .clock = clock,
                .quote = .{
                    .time = entity_time,
                    .bid_price = bid_price,
                    .ask_price = ask_price,
                    .bid_size = bid_size,
                    .ask_size = ask_size,
                },
                .has_quote_sizes = has_sizes,
            };
        },
        .scalar => {
            if (fields.len != 2) return error.InvalidCsvRow;
            const value = try parseFiniteFloat(fields[1]);
            return .{
                .timestamp = timestamp,
                .clock = clock,
                .scalar = .{
                    .time = entity_time,
                    .value = value,
                },
            };
        },
    }
}

pub fn parseCsv(
    allocator: std.mem.Allocator,
    content: []const u8,
    kind: DataKind,
    delimiter: u8,
    has_header: bool,
) ![]CsvRecord {
    var records = std.ArrayList(CsvRecord).empty;
    errdefer records.deinit(allocator);

    var fields_buf: [16][]const u8 = undefined;
    var line_iter = std.mem.splitScalar(u8, content, '\n');
    var line_idx: usize = 0;
    var header_skipped = false;

    while (line_iter.next()) |raw_line| {
        var line = raw_line;
        if (line_idx == 0 and std.mem.startsWith(u8, line, "\xEF\xBB\xBF")) {
            line = line[3..];
        }
        line_idx += 1;

        const trimmed = std.mem.trim(u8, line, " \t\r\n");
        if (trimmed.len == 0 or std.mem.startsWith(u8, trimmed, "#") or std.mem.startsWith(u8, trimmed, "//")) {
            continue;
        }
        if (has_header and !header_skipped) {
            header_skipped = true;
            continue;
        }

        var field_count: usize = 0;
        var col_iter = std.mem.splitScalar(u8, trimmed, delimiter);
        while (col_iter.next()) |part| {
            if (field_count >= fields_buf.len) return error.InvalidCsvRow;
            fields_buf[field_count] = std.mem.trim(u8, part, " \t\r\n");
            field_count += 1;
        }

        var rec = try parseCsvRecord(fields_buf[0..field_count], kind);
        rec.line_number = line_idx;
        try records.append(allocator, rec);
    }

    return records.toOwnedSlice(allocator);
}

pub fn loadCsvFile(
    allocator: std.mem.Allocator,
    io: Io,
    path: []const u8,
    kind: DataKind,
    delimiter: u8,
    has_header: bool,
) ![]CsvRecord {
    const content = try Io.Dir.cwd().readFileAlloc(io, path, allocator, .unlimited);
    defer allocator.free(content);
    return parseCsv(allocator, content, kind, delimiter, has_header);
}

pub const Clock = struct {
    wall: UtcTimestamp,
    offset: ?i64 = null,
    utc: bool = false,
    negative_zero: bool = false,
};

pub fn parseClock(raw: []const u8) !Clock {
    const timestamp = try parseTimestamp(raw);
    const text = std.mem.trim(u8, raw, " \t\r\n");
    var suffix: []const u8 = "";
    if (std.mem.indexOfAny(u8, text, " T")) |start| {
        if (std.mem.indexOfAny(u8, text[start + 1 ..], "Z+-")) |i| suffix = text[start + 1 + i ..];
    }
    const offset = if (suffix.len > 0) try parseTimezone(suffix) else 0;
    return .{
        .wall = .{ .epoch_seconds = timestamp.epoch_seconds + offset, .nanosecond = timestamp.nanosecond },
        .offset = if (suffix.len > 0) offset else null,
        .utc = std.mem.eql(u8, suffix, "Z"),
        .negative_zero = offset == 0 and suffix.len > 0 and suffix[0] == '-',
    };
}

pub fn resolveFilter(raw: []const u8, zone: timezone.DataTimeZone, upper: bool) !UtcTimestamp {
    var clock = try parseClock(raw);
    if (upper and std.mem.indexOfAny(u8, std.mem.trim(u8, raw, " \t\r\n"), " T") == null) {
        clock.wall.epoch_seconds += 86399;
        clock.wall.nanosecond = 999_999_999;
    }
    const result = try zone.resolve(clock.wall.epoch_seconds, clock.offset, clock.utc, clock.negative_zero, true);
    return .{ .epoch_seconds = result.seconds, .nanosecond = clock.wall.nanosecond };
}

pub fn resolveRecords(arena: std.mem.Allocator, records: []const CsvRecord, zone: timezone.DataTimeZone) ![]CsvRecord {
    const resolved = try arena.dupe(CsvRecord, records);
    for (resolved) |*rec| {
        const clock = rec.clock;
        const result = zone.resolve(clock.wall.epoch_seconds, clock.offset, clock.utc, clock.negative_zero, false) catch |err| {
            std.debug.print("istudy: CSV line {d}: {s}\n", .{ rec.line_number, @errorName(err) });
            return err;
        };
        rec.timestamp = .{ .epoch_seconds = result.seconds, .nanosecond = clock.wall.nanosecond };
        const utc_text = try clock.wall.formatUtcAlloc(arena);
        const base = utc_text[0 .. utc_text.len - 1];
        if (result.utc) {
            rec.time_text = try std.fmt.allocPrint(arena, "{s}Z", .{base});
        } else if (result.offset) |offset| {
            const abs: u64 = @intCast(if (offset < 0) -offset else offset);
            const sign: u8 = if (offset < 0 or result.negative_zero) '-' else '+';
            rec.time_text = try std.fmt.allocPrint(arena, "{s}{c}{d:0>2}:{d:0>2}", .{ base, sign, abs / 3600, abs % 3600 / 60 });
        } else rec.time_text = base;
        rec.bar.time = result.seconds;
        rec.trade.time = result.seconds;
        rec.quote.time = result.seconds;
        rec.scalar.time = result.seconds;
    }
    return resolved;
}
