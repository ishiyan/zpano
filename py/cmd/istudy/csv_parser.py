from __future__ import annotations

from dataclasses import dataclass
from datetime import datetime, timedelta, timezone
from enum import IntEnum
import math
from typing import Optional

from .timezone import DataTimeZone, parse_offset
from copy import copy

from py.entities.bar import Bar
from py.entities.quote import Quote
from py.entities.scalar import Scalar
from py.entities.trade import Trade


class DataKind(IntEnum):
    OHLCV = 1
    TRADE = 2
    QUOTE = 3
    SCALAR = 4


def parse_data_kind(raw: str) -> DataKind:
    normalized = raw.strip().lower()
    if normalized in ("ohlcv", "bar"):
        return DataKind.OHLCV
    if normalized == "trade":
        return DataKind.TRADE
    if normalized == "quote":
        return DataKind.QUOTE
    if normalized == "scalar":
        return DataKind.SCALAR
    raise ValueError(f'unsupported data type "{raw}" (expected ohlcv, trade, quote, or scalar)')


def data_kind_series_type(kind: DataKind) -> str:
    if kind == DataKind.OHLCV:
        return "bar"
    if kind == DataKind.TRADE:
        return "trade"
    if kind == DataKind.QUOTE:
        return "quote"
    return "scalar"


@dataclass(frozen=True, order=True)
class UtcTimestamp:
    epoch_seconds: int
    nanosecond: int

    def to_datetime(self) -> datetime:
        epoch_origin = datetime(1970, 1, 1, tzinfo=timezone.utc)
        return epoch_origin + timedelta(
            seconds=self.epoch_seconds,
            microseconds=self.nanosecond // 1000,
        )

    def format_utc(self) -> str:
        utc_days = self.epoch_seconds // 86400
        sec_of_day = self.epoch_seconds - utc_days * 86400
        hour = sec_of_day // 3600
        rem = sec_of_day % 3600
        minute = rem // 60
        second = rem % 60
        year, month, day = _civil_from_days(utc_days)
        base = f"{year:04d}-{month:02d}-{day:02d}T{hour:02d}:{minute:02d}:{second:02d}"
        if self.nanosecond == 0:
            return base + "Z"
        frac = f"{self.nanosecond:09d}".rstrip("0")
        return f"{base}.{frac}Z"


@dataclass
class CsvRecord:
    timestamp: UtcTimestamp
    clock: Optional[UtcTimestamp] = None
    suffix: str = ""
    time_text: str = ""
    line_number: int = 0
    bar: Optional[Bar] = None
    has_bar_volume: bool = False
    trade: Optional[Trade] = None
    has_trade_volume: bool = False
    quote: Optional[Quote] = None
    has_quote_sizes: bool = False
    scalar: Optional[Scalar] = None


def _is_leap_year(year: int) -> bool:
    return year % 4 == 0 and (year % 100 != 0 or year % 400 == 0)


def _days_in_month(year: int, month: int) -> int:
    if month in (1, 3, 5, 7, 8, 10, 12):
        return 31
    if month in (4, 6, 9, 11):
        return 30
    if month == 2:
        return 29 if _is_leap_year(year) else 28
    return 0


def _days_from_civil(year: int, month: int, day: int) -> int:
    adj_year = year - (1 if month <= 2 else 0)
    era = adj_year // 400
    year_of_era = adj_year - era * 400
    month_prime = month + (9 if month <= 2 else -3)
    day_of_year = (153 * month_prime + 2) // 5 + day - 1
    day_of_era = year_of_era * 365 + year_of_era // 4 - year_of_era // 100 + day_of_year
    return era * 146097 + day_of_era - 719468


def _civil_from_days(days: int) -> tuple[int, int, int]:
    shifted = days + 719468
    era = shifted // 146097
    day_of_era = shifted - era * 146097
    year_of_era = (
        day_of_era - day_of_era // 1460 + day_of_era // 36524 - day_of_era // 146096
    ) // 365
    year_base = year_of_era + era * 400
    day_of_year = day_of_era - (365 * year_of_era + year_of_era // 4 - year_of_era // 100)
    month_prime = (5 * day_of_year + 2) // 153
    day = day_of_year - (153 * month_prime + 2) // 5 + 1
    month = month_prime + 3 if month_prime < 10 else month_prime - 9
    year = year_base + (1 if month <= 2 else 0)
    return year, month, day


def _is_ascii_digit(char: str) -> bool:
    return len(char) == 1 and "0" <= char <= "9"


def _parse_fixed_digits(segment: str) -> int:
    total = 0
    for char in segment:
        if not _is_ascii_digit(char):
            raise ValueError("non-digit character")
        total = total * 10 + (ord(char) - ord("0"))
    return total


def _parse_timezone(raw: str) -> int:
    if raw == "Z":
        return 0
    if len(raw) < 3 or raw[0] not in ("+", "-"):
        raise ValueError("invalid timezone")

    sign = -1 if raw[0] == "-" else 1
    body = raw[1:]
    tz_minute = 0

    if len(body) == 2:
        tz_hour = _parse_fixed_digits(body)
    elif len(body) == 4:
        tz_hour = _parse_fixed_digits(body[:2])
        tz_minute = _parse_fixed_digits(body[2:4])
    elif len(body) == 5:
        if body[2] != ":":
            raise ValueError("invalid timezone separator")
        tz_hour = _parse_fixed_digits(body[:2])
        tz_minute = _parse_fixed_digits(body[3:5])
    else:
        raise ValueError("invalid timezone length")

    if tz_hour > 23 or tz_minute > 59:
        raise ValueError("timezone offset out of range")
    return sign * (tz_hour * 3600 + tz_minute * 60)


def _build_validated_timestamp(
    year: int,
    month: int,
    day: int,
    hour: int,
    minute: int,
    second: int,
    nanosecond: int,
    offset_seconds: int,
) -> UtcTimestamp:
    max_day = _days_in_month(year, month)
    if max_day == 0 or day < 1 or day > max_day:
        raise ValueError("calendar date does not exist")
    days = _days_from_civil(year, month, day)
    epoch_seconds = days * 86400 + hour * 3600 + minute * 60 + second - offset_seconds
    return UtcTimestamp(epoch_seconds=epoch_seconds, nanosecond=nanosecond)


def parse_timestamp(raw: str) -> UtcTimestamp:
    rest = raw.strip()
    if len(rest) < 8:
        raise ValueError("timestamp too short")

    year = _parse_fixed_digits(rest[:4])
    sep_candidate = rest[4]
    if sep_candidate in ("/", "-"):
        if len(rest) < 10 or rest[7] != sep_candidate:
            raise ValueError("inconsistent or incomplete date format")
        month = _parse_fixed_digits(rest[5:7])
        day = _parse_fixed_digits(rest[8:10])
        rest = rest[10:]
    else:
        if not _is_ascii_digit(sep_candidate):
            raise ValueError("invalid date separator")
        month = _parse_fixed_digits(rest[4:6])
        day = _parse_fixed_digits(rest[6:8])
        rest = rest[8:]

    if month < 1 or month > 12 or day < 1 or day > 31:
        raise ValueError("date out of range")

    if len(rest) == 0:
        return _build_validated_timestamp(year, month, day, 0, 0, 0, 0, 0)

    if rest[0] not in (" ", "T"):
        raise ValueError("expected ' ' or 'T' between date and time")
    rest = rest[1:]
    if len(rest) < 4:
        raise ValueError("incomplete time component")

    hour = _parse_fixed_digits(rest[:2])
    if hour > 23:
        raise ValueError("invalid hour")
    rest = rest[2:]

    has_colon = False
    if len(rest) > 0 and rest[0] == ":":
        has_colon = True
        rest = rest[1:]
    if len(rest) < 2:
        raise ValueError("incomplete minute component")
    minute = _parse_fixed_digits(rest[:2])
    if minute > 59:
        raise ValueError("invalid minute")
    rest = rest[2:]

    second = 0
    nanosecond = 0
    offset_seconds = 0

    if len(rest) > 0:
        lead = rest[0]
        if lead in ("Z", "+", "-"):
            offset_seconds = _parse_timezone(rest)
            rest = ""
        elif lead == ".":
            raise ValueError("fractional minutes are not supported")
        else:
            if has_colon:
                if lead != ":":
                    raise ValueError("expected ':' before seconds")
                rest = rest[1:]
            elif lead == ":":
                raise ValueError("unexpected ':' before seconds")

            if len(rest) < 2:
                raise ValueError("incomplete second component")
            second = _parse_fixed_digits(rest[:2])
            if second > 59:
                raise ValueError("invalid second")
            rest = rest[2:]

            if len(rest) > 0 and rest[0] == ".":
                rest = rest[1:]
                digit_count = 0
                while digit_count < len(rest) and _is_ascii_digit(rest[digit_count]):
                    digit_count += 1
                if digit_count < 1 or digit_count > 7:
                    raise ValueError("fractional seconds must have between 1 and 7 digits")
                scale = 100_000_000
                for idx in range(digit_count):
                    nanosecond += (ord(rest[idx]) - ord("0")) * scale
                    scale //= 10
                rest = rest[digit_count:]

            if len(rest) > 0:
                offset_seconds = _parse_timezone(rest)
                rest = ""

    if len(rest) != 0:
        raise ValueError("unexpected trailing characters")

    return _build_validated_timestamp(
        year, month, day, hour, minute, second, nanosecond, offset_seconds
    )


def parse_upper_bound_timestamp(raw: str) -> UtcTimestamp:
    trimmed = raw.strip()
    parsed = parse_timestamp(trimmed)
    if " " not in trimmed and "T" not in trimmed:
        return UtcTimestamp(
            epoch_seconds=parsed.epoch_seconds + 86399,
            nanosecond=999_999_999,
        )
    return parsed


def _parse_finite_float(raw: str, field_name: str) -> float:
    if raw == "":
        raise ValueError(f'invalid {field_name} "{raw}"')
    try:
        value = float(raw)
    except ValueError as err:
        raise ValueError(f'invalid {field_name} "{raw}": {err}') from err
    if not math.isfinite(value):
        raise ValueError(f'non-finite {field_name} "{raw}"')
    return value


def _parse_csv_record(fields: list[str], kind: DataKind) -> CsvRecord:
    if len(fields) < 2:
        raise ValueError(f"expected at least 2 columns, got {len(fields)}")

    try:
        timestamp = parse_timestamp(fields[0])
    except ValueError as err:
        raise ValueError(f'invalid timestamp "{fields[0]}": {err}') from err

    clock, suffix = parse_clock(fields[0])
    dt_val = timestamp.to_datetime()

    if kind == DataKind.OHLCV:
        if len(fields) not in (5, 6):
            raise ValueError(f"ohlcv expects 5 or 6 columns, got {len(fields)}")
        open_price = _parse_finite_float(fields[1], "open")
        high_price = _parse_finite_float(fields[2], "high")
        low_price = _parse_finite_float(fields[3], "low")
        close_price = _parse_finite_float(fields[4], "close")
        volume = 0.0
        has_volume = False
        if len(fields) == 6 and fields[5] != "":
            volume = _parse_finite_float(fields[5], "volume")
            has_volume = True
        return CsvRecord(
            timestamp=timestamp,
            clock=clock,
            suffix=suffix,
            bar=Bar(dt_val, open_price, high_price, low_price, close_price, volume),
            has_bar_volume=has_volume,
        )

    if kind == DataKind.TRADE:
        if len(fields) not in (2, 3):
            raise ValueError(f"trade expects 2 or 3 columns, got {len(fields)}")
        price = _parse_finite_float(fields[1], "price")
        volume = 0.0
        has_volume = False
        if len(fields) == 3 and fields[2] != "":
            volume = _parse_finite_float(fields[2], "volume")
            has_volume = True
        return CsvRecord(
            timestamp=timestamp,
            clock=clock,
            suffix=suffix,
            trade=Trade(dt_val, price, volume),
            has_trade_volume=has_volume,
        )

    if kind == DataKind.QUOTE:
        if len(fields) not in (3, 5):
            raise ValueError(f"quote expects 3 or 5 columns, got {len(fields)}")
        ask_price = _parse_finite_float(fields[1], "askPrice")
        bid_price = _parse_finite_float(fields[2], "bidPrice")
        ask_size = 0.0
        bid_size = 0.0
        has_sizes = False
        if len(fields) == 5 and (fields[3] != "" or fields[4] != ""):
            if fields[3] == "" or fields[4] == "":
                raise ValueError("quote askSize and bidSize must both be provided or both be empty")
            ask_size = _parse_finite_float(fields[3], "askSize")
            bid_size = _parse_finite_float(fields[4], "bidSize")
            has_sizes = True
        return CsvRecord(
            timestamp=timestamp,
            clock=clock,
            suffix=suffix,
            quote=Quote(dt_val, bid_price, ask_price, bid_size, ask_size),
            has_quote_sizes=has_sizes,
        )

    if kind == DataKind.SCALAR:
        if len(fields) != 2:
            raise ValueError(f"scalar expects 2 columns, got {len(fields)}")
        value = _parse_finite_float(fields[1], "value")
        return CsvRecord(
            timestamp=timestamp,
            clock=clock,
            suffix=suffix,
            scalar=Scalar(dt_val, value),
        )

    raise ValueError(f"unsupported data kind {int(kind)}")


def parse_csv(
    content: str,
    kind: DataKind,
    delimiter: str,
    has_header: bool,
) -> list[CsvRecord]:
    records: list[CsvRecord] = []
    line_number = 0
    header_skipped = False

    for raw_line in content.splitlines():
        line = raw_line
        if line_number == 0 and line.startswith("\ufeff"):
            line = line[1:]
        line_number += 1

        trimmed = line.strip()
        if trimmed == "" or trimmed.startswith("#") or trimmed.startswith("//"):
            continue
        if has_header and not header_skipped:
            header_skipped = True
            continue

        fields = [part.strip() for part in trimmed.split(delimiter)]
        try:
            record = _parse_csv_record(fields, kind)
        except ValueError as err:
            raise ValueError(f"line {line_number}: {err}") from err
        record.line_number = line_number
        records.append(record)

    return records


def load_csv_file(
    path: str,
    kind: DataKind,
    delimiter: str,
    has_header: bool,
) -> list[CsvRecord]:
    try:
        with open(path, "r", encoding="utf-8") as handle:
            content = handle.read()
    except OSError as err:
        raise ValueError(f'open csv "{path}": {err}') from err

    try:
        return parse_csv(content, kind, delimiter, has_header)
    except ValueError as err:
        raise ValueError(f"{path}: {err}") from err


def parse_clock(raw: str) -> tuple[UtcTimestamp, str]:
    timestamp = parse_timestamp(raw)
    raw = raw.strip()
    start = next((i for i, ch in enumerate(raw) if ch in " T"), -1)
    suffix = ""
    if start >= 0:
        for i in range(start + 1, len(raw)):
            if raw[i] in "Z+-":
                suffix = raw[i:]
                break
    offset = parse_offset(suffix) if suffix else 0
    return UtcTimestamp(timestamp.epoch_seconds + offset, timestamp.nanosecond), suffix


def resolve_filter(raw: str, zone: DataTimeZone, upper: bool = False) -> UtcTimestamp:
    clock, suffix = parse_clock(raw)
    if upper and not any(ch in raw.strip() for ch in " T"):
        clock = UtcTimestamp(clock.epoch_seconds + 86399, 999_999_999)
    seconds, _ = zone.resolve(clock.epoch_seconds, suffix, True)
    return UtcTimestamp(seconds, clock.nanosecond)


def resolve_records(records: list[CsvRecord], zone: DataTimeZone) -> list[CsvRecord]:
    resolved = []
    for original in records:
        record = copy(original)
        clock = record.clock or record.timestamp
        try:
            seconds, suffix = zone.resolve(clock.epoch_seconds, record.suffix)
        except ValueError as err:
            raise ValueError(f"line {record.line_number}: {err}") from err
        record.timestamp = UtcTimestamp(seconds, clock.nanosecond)
        record.time_text = clock.format_utc()[:-1] + suffix
        for field in ("bar", "trade", "quote", "scalar"):
            entity = getattr(record, field)
            if entity is not None:
                entity = copy(entity)
                entity.time = record.timestamp.to_datetime()
                setattr(record, field, entity)
        resolved.append(record)
    return resolved
