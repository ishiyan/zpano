"""Deterministic data-zone resolution using the selected system TZif database."""
from __future__ import annotations

from datetime import datetime, timedelta, timezone
import calendar
from io import BytesIO
import re
import struct
import os
from pathlib import Path
from zoneinfo import ZoneInfo


def offset_suffix(offset: int, negative_zero: bool = False) -> str:
    if offset % 60 or abs(offset) >= 86400:
        raise ValueError("timezone offset cannot be represented as ±HH:MM")
    sign = "-" if offset < 0 or negative_zero else "+"
    offset = abs(offset)
    return f"{sign}{offset // 3600:02d}:{offset % 3600 // 60:02d}"


def parse_offset(raw: str) -> int:
    if raw == "Z":
        return 0
    if len(raw) < 3 or raw[0] not in "+-":
        raise ValueError("invalid timezone")
    body = raw[1:]
    if len(body) == 2:
        hours, minutes = body, "00"
    elif len(body) == 4:
        hours, minutes = body[:2], body[2:]
    elif len(body) == 5 and body[2] == ":":
        hours, minutes = body[:2], body[3:]
    else:
        raise ValueError("invalid timezone")
    if not all("0" <= ch <= "9" for ch in hours + minutes):
        raise ValueError("invalid timezone")
    hour, minute = int(hours), int(minutes)
    if hour > 23 or minute > 59:
        raise ValueError("timezone offset out of range")
    return (-1 if raw[0] == "-" else 1) * (hour * 3600 + minute * 60)


class DataTimeZone:
    def __init__(self, raw: str = "local") -> None:
        self.name = raw.strip() or "local"
        self.local = self.name.lower() == "local"
        self.fixed_suffix = ""
        self.fixed_offset = 0
        self.zone: ZoneInfo | None = None
        self.future: _Future | None = None
        self.last_transition: int | None = None
        self.offsets: set[int] = set()
        if self.local:
            return
        if self.name.upper() in ("UTC", "Z"):
            self.fixed_suffix = "Z"
            return
        if self.name[0] in "+-":
            try:
                self.fixed_offset = parse_offset(self.name)
            except ValueError as err:
                raise ValueError(f"data.dataTimeZone: {err}") from err
            self.fixed_suffix = self.name
            return
        if any(part in ("", ".", "..") or "\\" in part for part in self.name.split("/")):
            raise ValueError(f'invalid data.dataTimeZone "{self.name}"')
        try:
            root = Path(os.environ.get("TZDIR") or "/usr/share/zoneinfo")
            with (root / self.name).open("rb") as handle:
                header = handle.read(5)
                if header[:4] != b"TZif" or header[4:] not in (b"\0", b"2", b"3"):
                    raise ValueError("invalid TZif header")
                handle.seek(0)
                data = handle.read()
                self.zone = ZoneInfo.from_file(BytesIO(data), key=self.name)
                self.offsets, self.last_transition, self.future = _zone_metadata(data)
        except (OSError, ValueError) as err:
            raise ValueError(f'data.dataTimeZone "{self.name}": {err}') from err

    def resolve(self, wall_seconds: int, suffix: str, filter_bound: bool = False) -> tuple[int, str]:
        offset = 0
        if self.local or (filter_bound and suffix):
            if suffix:
                offset = parse_offset(suffix)
        elif self.fixed_suffix:
            offset, suffix = self.fixed_offset, self.fixed_suffix
        else:
            candidates = {
                wall_seconds - candidate for candidate in self.offsets
                if self._offset_at(wall_seconds - candidate) == candidate
            }
            if not candidates:
                raise ValueError(f"nonexistent local time in {self.name}")
            if len(candidates) != 1:
                raise ValueError(f"ambiguous local time in {self.name}")
            offset = wall_seconds - candidates.pop()
            suffix = "+"
        if suffix and suffix != "Z":
            suffix = offset_suffix(offset, offset == 0 and suffix.startswith("-"))
        return wall_seconds - offset, suffix

    def _offset_at(self, seconds: int) -> int:
        if self.future is not None and (self.last_transition is None or seconds >= self.last_transition):
            return self.future.offset_at(seconds)
        utc = datetime(1970, 1, 1, tzinfo=timezone.utc) + timedelta(seconds=seconds)
        return int(utc.astimezone(self.zone).utcoffset().total_seconds())


class _Future:
    """POSIX future rules, with Julian days one-based and ordinary days zero-based.

    Resolve explicitly rather than depending on runtime-specific day-number
    handling in ZoneInfo. Historical transitions still use the standard API.
    """
    def __init__(self, text: str) -> None:
        rest = text

        def take(pattern: str) -> str:
            nonlocal rest
            match = re.match(pattern, rest, re.ASCII)
            if match is None:
                raise ValueError("invalid TZif future rule")
            rest = rest[len(match[0]):]
            return match[0]

        def name() -> None:
            take(r"(?:[A-Za-z]{3,}|<[^<>]+>)")

        def seconds() -> int:
            raw = take(r"[+-]?[0-9]{1,3}(?::[0-9]{1,2}(?::[0-9]{1,2})?)?")
            parts = list(map(int, raw.lstrip("+-").split(":")))
            parts += [0] * (3 - len(parts))
            if parts[0] > 167 or parts[1] > 59 or parts[2] > 59:
                raise ValueError("invalid TZif future offset")
            return (-1 if raw.startswith("-") else 1) * (parts[0] * 3600 + parts[1] * 60 + parts[2])

        name()
        self.standard = -seconds()
        self.daylight = self.standard
        self.rules = None
        if not rest:
            return
        name()
        self.daylight = self.standard + 3600 if rest.startswith(",") else -seconds()

        def rule() -> tuple[str, int, int, int, int]:
            nonlocal rest
            take(",")
            kind, a, b, c = "N", 0, 0, 0
            if rest.startswith("M"):
                kind = "M"
                a, b, c = map(int, take(r"M[0-9]{1,2}\.[0-9]\.[0-9]")[1:].split("."))
                if not (1 <= a <= 12 and 1 <= b <= 5 and 0 <= c <= 6):
                    raise ValueError("invalid TZif future date")
            else:
                if rest.startswith("J"):
                    kind, rest = "J", rest[1:]
                a = int(take(r"[0-9]{1,3}"))
                if a > 365 or (kind == "J" and a < 1):
                    raise ValueError("invalid TZif future date")
            time = 7200
            if rest.startswith("/"):
                rest = rest[1:]
                time = seconds()
            return kind, a, b, c, time

        self.rules = (rule(), rule())
        if rest:
            raise ValueError("invalid TZif future rule")

    @staticmethod
    def _transition(year: int, rule: tuple[str, int, int, int, int], offset: int) -> int:
        kind, a, b, c, seconds = rule
        jan = datetime(year, 1, 1)
        day = a
        if kind == "J":
            day = a - 1 + (1 if a >= 60 and calendar.isleap(year) else 0)
        elif kind == "M":
            first = datetime(year, a, 1)
            weekday = (first.weekday() + 1) % 7
            date = 1 + (c - weekday) % 7 + (b - 1) * 7
            if date > calendar.monthrange(year, a)[1]:
                date -= 7
            day = (first - jan).days + date - 1
        return ((jan - datetime(1970, 1, 1)).days + day) * 86400 + seconds - offset

    def offset_at(self, seconds: int) -> int:
        if self.rules is None:
            return self.standard
        year = (datetime(1970, 1, 1) + timedelta(seconds=seconds)).year
        start = self._transition(year, self.rules[0], self.standard)
        end = self._transition(year, self.rules[1], self.daylight)
        dst = start <= seconds < end if start < end else seconds >= start or seconds < end
        return self.daylight if dst else self.standard


def _zone_metadata(data: bytes) -> tuple[set[int], int | None, _Future | None]:
    """Read candidate offsets and the footer from an already validated TZif file."""
    try:
        counts = struct.unpack_from(">6I", data, 20)
        width, pos = 4, 44
        if data[4] != 0:
            ut, standard, leaps, times, types, chars = counts
            pos += times * 5 + types * 6 + chars + leaps * 8 + ut + standard
            counts = struct.unpack_from(">6I", data, pos + 20)
            pos += 44
            width = 8
        ut, standard, leaps, times, types, chars = counts
        if types < 1 or types > 256:
            raise ValueError("invalid TZif types")
        last = struct.unpack_from(">q" if width == 8 else ">i", data, pos + (times - 1) * width)[0] if times else None
        pos += times * (width + 1)
        offsets = {struct.unpack_from(">i", data, pos + i * 6)[0] for i in range(types)}
        pos += types * 6 + chars + leaps * (width + 4) + ut + standard
        future = None
        if width == 8:
            if data[pos:pos + 1] != b"\n" or data[-1:] != b"\n":
                raise ValueError("invalid TZif footer")
            text = data[pos + 1:-1].decode("ascii")
            if text:
                future = _Future(text)
                offsets.update((future.standard, future.daylight))
        return offsets, last, future
    except struct.error as err:
        raise ValueError("invalid TZif data") from err
