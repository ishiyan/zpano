import { DataTimeZone, parseOffset } from './timezone.js';
import { readFileSync } from 'node:fs';
import { Bar } from '../../entities/bar.js';
import { Quote } from '../../entities/quote.js';
import { Scalar } from '../../entities/scalar.js';
import { Trade } from '../../entities/trade.js';

export enum DataKind {
    OHLCV = 1,
    TRADE = 2,
    QUOTE = 3,
    SCALAR = 4,
}

export function parseDataKind(raw: string): DataKind {
    const normalized = raw.trim().toLowerCase();
    switch (normalized) {
        case 'ohlcv':
        case 'bar':
            return DataKind.OHLCV;
        case 'trade':
            return DataKind.TRADE;
        case 'quote':
            return DataKind.QUOTE;
        case 'scalar':
            return DataKind.SCALAR;
        default:
            throw new Error(`unsupported data type "${raw}" (expected ohlcv, trade, quote, or scalar)`);
    }
}

export function dataKindSeriesType(kind: DataKind): string {
    switch (kind) {
        case DataKind.OHLCV:
            return 'bar';
        case DataKind.TRADE:
            return 'trade';
        case DataKind.QUOTE:
            return 'quote';
        case DataKind.SCALAR:
        default:
            return 'scalar';
    }
}

function floorDivBigInt(numer: bigint, denom: bigint): bigint {
    const quot = numer / denom;
    const rem = numer % denom;
    if (rem !== 0n && (rem < 0n) !== (denom < 0n)) {
        return quot - 1n;
    }
    return quot;
}

function isLeapYear(year: number): boolean {
    return year % 4 === 0 && (year % 100 !== 0 || year % 400 === 0);
}

function daysInMonth(year: number, month: number): number {
    switch (month) {
        case 1:
        case 3:
        case 5:
        case 7:
        case 8:
        case 10:
        case 12:
            return 31;
        case 4:
        case 6:
        case 9:
        case 11:
            return 30;
        case 2:
            return isLeapYear(year) ? 29 : 28;
        default:
            return 0;
    }
}

function daysFromCivil(year: number, month: number, day: number): bigint {
    const adjYear = BigInt(year - (month <= 2 ? 1 : 0));
    const era = floorDivBigInt(adjYear, 400n);
    const yearOfEra = adjYear - era * 400n;
    const monthPrime = BigInt(month + (month <= 2 ? 9 : -3));
    const dayOfYear = (153n * monthPrime + 2n) / 5n + BigInt(day - 1);
    const dayOfEra = yearOfEra * 365n + yearOfEra / 4n - yearOfEra / 100n + dayOfYear;
    return era * 146097n + dayOfEra - 719468n;
}

function civilFromDays(days: bigint): [number, number, number] {
    const shifted = days + 719468n;
    const era = floorDivBigInt(shifted, 146097n);
    const dayOfEra = shifted - era * 146097n;
    const yearOfEra =
        (dayOfEra - dayOfEra / 1460n + dayOfEra / 36524n - dayOfEra / 146096n) / 365n;
    const yearBase = yearOfEra + era * 400n;
    const dayOfYear = dayOfEra - (365n * yearOfEra + yearOfEra / 4n - yearOfEra / 100n);
    const monthPrime = (5n * dayOfYear + 2n) / 153n;
    const day = Number(dayOfYear - (153n * monthPrime + 2n) / 5n + 1n);
    const month = Number(monthPrime < 10n ? monthPrime + 3n : monthPrime - 9n);
    const year = Number(yearBase) + (month <= 2 ? 1 : 0);
    return [year, month, day];
}

function padDigits(val: number, width: number): string {
    return String(val).padStart(width, '0');
}

export class UtcTimestamp {
    public readonly epochSeconds: bigint;
    public readonly nanosecond: number;

    constructor(epochSeconds: bigint, nanosecond: number) {
        this.epochSeconds = epochSeconds;
        this.nanosecond = nanosecond;
    }

    public compare(other: UtcTimestamp): number {
        if (this.epochSeconds < other.epochSeconds) {
            return -1;
        }
        if (this.epochSeconds > other.epochSeconds) {
            return 1;
        }
        if (this.nanosecond < other.nanosecond) {
            return -1;
        }
        if (this.nanosecond > other.nanosecond) {
            return 1;
        }
        return 0;
    }

    public toDate(): Date {
        const millis = Number(this.epochSeconds) * 1000 + Math.floor(this.nanosecond / 1_000_000);
        return new Date(millis);
    }

    public formatUtc(): string {
        const utcDays = floorDivBigInt(this.epochSeconds, 86400n);
        const secOfDay = Number(this.epochSeconds - utcDays * 86400n);
        const hour = Math.floor(secOfDay / 3600);
        const rem = secOfDay % 3600;
        const minute = Math.floor(rem / 60);
        const second = rem % 60;
        const [year, month, day] = civilFromDays(utcDays);
        const base = `${padDigits(year, 4)}-${padDigits(month, 2)}-${padDigits(day, 2)}T${padDigits(hour, 2)}:${padDigits(minute, 2)}:${padDigits(second, 2)}`;
        if (this.nanosecond === 0) {
            return `${base}Z`;
        }
        const frac = padDigits(this.nanosecond, 9).replace(/0+$/, '');
        return `${base}.${frac}Z`;
    }
}

export interface CsvRecord {
    timestamp: UtcTimestamp;
    clock: UtcTimestamp;
    suffix: string;
    timeText?: string;
    lineNumber?: number;
    bar?: Bar;
    hasBarVolume: boolean;
    trade?: Trade;
    hasTradeVolume: boolean;
    quote?: Quote;
    hasQuoteSizes: boolean;
    scalar?: Scalar;
}

function isAsciiDigit(code: number): boolean {
    return code >= 48 && code <= 57;
}

function parseFixedDigits(segment: string): number {
    let total = 0;
    for (let idx = 0; idx < segment.length; idx++) {
        const code = segment.charCodeAt(idx);
        if (!isAsciiDigit(code)) {
            throw new Error('non-digit character');
        }
        total = total * 10 + (code - 48);
    }
    return total;
}

function parseTimezone(raw: string): number {
    if (raw === 'Z') {
        return 0;
    }
    if (raw.length < 3 || (raw[0] !== '+' && raw[0] !== '-')) {
        throw new Error('invalid timezone');
    }
    const sign = raw[0] === '-' ? -1 : 1;
    const body = raw.slice(1);
    let tzHour = 0;
    let tzMinute = 0;

    if (body.length === 2) {
        tzHour = parseFixedDigits(body);
    } else if (body.length === 4) {
        tzHour = parseFixedDigits(body.slice(0, 2));
        tzMinute = parseFixedDigits(body.slice(2, 4));
    } else if (body.length === 5) {
        if (body[2] !== ':') {
            throw new Error('invalid timezone separator');
        }
        tzHour = parseFixedDigits(body.slice(0, 2));
        tzMinute = parseFixedDigits(body.slice(3, 5));
    } else {
        throw new Error('invalid timezone length');
    }

    if (tzHour > 23 || tzMinute > 59) {
        throw new Error('timezone offset out of range');
    }
    return sign * (tzHour * 3600 + tzMinute * 60);
}

function buildValidatedTimestamp(
    year: number,
    month: number,
    day: number,
    hour: number,
    minute: number,
    second: number,
    nanosecond: number,
    offsetSeconds: number,
): UtcTimestamp {
    const maxDay = daysInMonth(year, month);
    if (maxDay === 0 || day < 1 || day > maxDay) {
        throw new Error('calendar date does not exist');
    }
    const days = daysFromCivil(year, month, day);
    const epochSeconds =
        days * 86400n + BigInt(hour * 3600 + minute * 60 + second - offsetSeconds);
    return new UtcTimestamp(epochSeconds, nanosecond);
}

export function parseTimestamp(raw: string): UtcTimestamp {
    let rest = raw.trim();
    if (rest.length < 8) {
        throw new Error('timestamp too short');
    }

    const year = parseFixedDigits(rest.slice(0, 4));
    let month = 0;
    let day = 0;
    const sep = rest[4];
    if (sep === '/' || sep === '-') {
        if (rest.length < 10 || rest[7] !== sep) {
            throw new Error('inconsistent or incomplete date format');
        }
        month = parseFixedDigits(rest.slice(5, 7));
        day = parseFixedDigits(rest.slice(8, 10));
        rest = rest.slice(10);
    } else {
        if (!isAsciiDigit(rest.charCodeAt(4))) {
            throw new Error('invalid date separator');
        }
        month = parseFixedDigits(rest.slice(4, 6));
        day = parseFixedDigits(rest.slice(6, 8));
        rest = rest.slice(8);
    }

    if (month < 1 || month > 12 || day < 1 || day > 31) {
        throw new Error('date out of range');
    }

    if (rest.length === 0) {
        return buildValidatedTimestamp(year, month, day, 0, 0, 0, 0, 0);
    }

    if (rest[0] !== ' ' && rest[0] !== 'T') {
        throw new Error("expected ' ' or 'T' between date and time");
    }
    rest = rest.slice(1);
    if (rest.length < 4) {
        throw new Error('incomplete time component');
    }

    const hour = parseFixedDigits(rest.slice(0, 2));
    if (hour > 23) {
        throw new Error('invalid hour');
    }
    rest = rest.slice(2);

    let hasColon = false;
    if (rest.length > 0 && rest[0] === ':') {
        hasColon = true;
        rest = rest.slice(1);
    }
    if (rest.length < 2) {
        throw new Error('incomplete minute component');
    }
    const minute = parseFixedDigits(rest.slice(0, 2));
    if (minute > 59) {
        throw new Error('invalid minute');
    }
    rest = rest.slice(2);

    let second = 0;
    let nanosecond = 0;
    let offsetSeconds = 0;

    if (rest.length > 0) {
        const lead = rest[0];
        if (lead === 'Z' || lead === '+' || lead === '-') {
            offsetSeconds = parseTimezone(rest);
            rest = '';
        } else if (lead === '.') {
            throw new Error('fractional minutes are not supported');
        } else {
            if (hasColon) {
                if (lead !== ':') {
                    throw new Error("expected ':' before seconds");
                }
                rest = rest.slice(1);
            } else if (lead === ':') {
                throw new Error("unexpected ':' before seconds");
            }

            if (rest.length < 2) {
                throw new Error('incomplete second component');
            }
            second = parseFixedDigits(rest.slice(0, 2));
            if (second > 59) {
                throw new Error('invalid second');
            }
            rest = rest.slice(2);

            if (rest.length > 0 && rest[0] === '.') {
                rest = rest.slice(1);
                let digitCount = 0;
                while (digitCount < rest.length && isAsciiDigit(rest.charCodeAt(digitCount))) {
                    digitCount++;
                }
                if (digitCount < 1 || digitCount > 7) {
                    throw new Error('fractional seconds must have between 1 and 7 digits');
                }
                let scale = 100_000_000;
                for (let idx = 0; idx < digitCount; idx++) {
                    nanosecond += (rest.charCodeAt(idx) - 48) * scale;
                    scale = Math.floor(scale / 10);
                }
                rest = rest.slice(digitCount);
            }

            if (rest.length > 0) {
                offsetSeconds = parseTimezone(rest);
                rest = '';
            }
        }
    }

    if (rest.length !== 0) {
        throw new Error('unexpected trailing characters');
    }

    return buildValidatedTimestamp(
        year,
        month,
        day,
        hour,
        minute,
        second,
        nanosecond,
        offsetSeconds,
    );
}

export function parseUpperBoundTimestamp(raw: string): UtcTimestamp {
    const trimmed = raw.trim();
    const parsed = parseTimestamp(trimmed);
    if (!trimmed.includes(' ') && !trimmed.includes('T')) {
        return new UtcTimestamp(parsed.epochSeconds + 86399n, 999_999_999);
    }
    return parsed;
}

const FLOAT_PATTERN = /^[+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?$/;

function parseFiniteFloat(raw: string, fieldName: string): number {
    if (!FLOAT_PATTERN.test(raw)) {
        throw new Error(`invalid ${fieldName} "${raw}"`);
    }
    const value = Number(raw);
    if (!Number.isFinite(value)) {
        throw new Error(`non-finite ${fieldName} "${raw}"`);
    }
    return value;
}

function parseCsvRecord(fields: string[], kind: DataKind): CsvRecord {
    if (fields.length < 2) {
        throw new Error(`expected at least 2 columns, got ${fields.length}`);
    }

    let timestamp: UtcTimestamp;
    try {
        timestamp = parseTimestamp(fields[0]);
    } catch (err) {
        const msg = err instanceof Error ? err.message : String(err);
        throw new Error(`invalid timestamp "${fields[0]}": ${msg}`);
    }
    const { clock, suffix } = parseClock(fields[0]);
    const dateObj = timestamp.toDate();

    switch (kind) {
        case DataKind.OHLCV: {
            if (fields.length !== 5 && fields.length !== 6) {
                throw new Error(`ohlcv expects 5 or 6 columns, got ${fields.length}`);
            }
            const openPrice = parseFiniteFloat(fields[1], 'open');
            const highPrice = parseFiniteFloat(fields[2], 'high');
            const lowPrice = parseFiniteFloat(fields[3], 'low');
            const closePrice = parseFiniteFloat(fields[4], 'close');
            let volume = 0;
            let hasVolume = false;
            if (fields.length === 6 && fields[5] !== '') {
                volume = parseFiniteFloat(fields[5], 'volume');
                hasVolume = true;
            }
            return {
                timestamp,
                clock,
                suffix,
                bar: new Bar({
                    time: dateObj,
                    open: openPrice,
                    high: highPrice,
                    low: lowPrice,
                    close: closePrice,
                    volume,
                }),
                hasBarVolume: hasVolume,
                hasTradeVolume: false,
                hasQuoteSizes: false,
            };
        }

        case DataKind.TRADE: {
            if (fields.length !== 2 && fields.length !== 3) {
                throw new Error(`trade expects 2 or 3 columns, got ${fields.length}`);
            }
            const price = parseFiniteFloat(fields[1], 'price');
            let volume = 0;
            let hasVolume = false;
            if (fields.length === 3 && fields[2] !== '') {
                volume = parseFiniteFloat(fields[2], 'volume');
                hasVolume = true;
            }
            return {
                timestamp,
                clock,
                suffix,
                trade: new Trade({
                    time: dateObj,
                    price,
                    volume,
                }),
                hasBarVolume: false,
                hasTradeVolume: hasVolume,
                hasQuoteSizes: false,
            };
        }

        case DataKind.QUOTE: {
            if (fields.length !== 3 && fields.length !== 5) {
                throw new Error(`quote expects 3 or 5 columns, got ${fields.length}`);
            }
            const askPrice = parseFiniteFloat(fields[1], 'askPrice');
            const bidPrice = parseFiniteFloat(fields[2], 'bidPrice');
            let askSize = 0;
            let bidSize = 0;
            let hasSizes = false;
            if (fields.length === 5 && (fields[3] !== '' || fields[4] !== '')) {
                if (fields[3] === '' || fields[4] === '') {
                    throw new Error('quote askSize and bidSize must both be provided or both be empty');
                }
                askSize = parseFiniteFloat(fields[3], 'askSize');
                bidSize = parseFiniteFloat(fields[4], 'bidSize');
                hasSizes = true;
            }
            return {
                timestamp,
                clock,
                suffix,
                quote: new Quote({
                    time: dateObj,
                    bidPrice,
                    askPrice,
                    bidSize,
                    askSize,
                }),
                hasBarVolume: false,
                hasTradeVolume: false,
                hasQuoteSizes: hasSizes,
            };
        }

        case DataKind.SCALAR: {
            if (fields.length !== 2) {
                throw new Error(`scalar expects 2 columns, got ${fields.length}`);
            }
            const value = parseFiniteFloat(fields[1], 'value');
            return {
                timestamp,
                clock,
                suffix,
                scalar: new Scalar({
                    time: dateObj,
                    value,
                }),
                hasBarVolume: false,
                hasTradeVolume: false,
                hasQuoteSizes: false,
            };
        }
    }
}

export function parseCsv(
    content: string,
    kind: DataKind,
    delimiter: string,
    hasHeader: boolean,
): CsvRecord[] {
    const records: CsvRecord[] = [];
    const lines = content.split(/\r?\n/);
    let headerSkipped = false;

    for (let idx = 0; idx < lines.length; idx++) {
        let line = lines[idx];
        if (idx === 0 && line.startsWith('\uFEFF')) {
            line = line.slice(1);
        }
        const lineNumber = idx + 1;
        const trimmed = line.trim();
        if (trimmed === '' || trimmed.startsWith('#') || trimmed.startsWith('//')) {
            continue;
        }
        if (hasHeader && !headerSkipped) {
            headerSkipped = true;
            continue;
        }

        const fields = trimmed.split(delimiter).map((part) => part.trim());
        try {
            records.push({ ...parseCsvRecord(fields, kind), lineNumber });
        } catch (err) {
            const msg = err instanceof Error ? err.message : String(err);
            throw new Error(`line ${lineNumber}: ${msg}`);
        }
    }

    return records;
}

export function loadCsvFile(
    path: string,
    kind: DataKind,
    delimiter: string,
    hasHeader: boolean,
): CsvRecord[] {
    let content: string;
    try {
        content = readFileSync(path, 'utf8');
    } catch (err) {
        const msg = err instanceof Error ? err.message : String(err);
        throw new Error(`open csv "${path}": ${msg}`);
    }
    try {
        return parseCsv(content, kind, delimiter, hasHeader);
    } catch (err) {
        const msg = err instanceof Error ? err.message : String(err);
        throw new Error(`${path}: ${msg}`);
    }
}


export function parseClock(raw: string): { clock: UtcTimestamp; suffix: string } {
    const instant = parseTimestamp(raw);
    const text = raw.trim();
    const start = text.search(/[ T]/);
    const match = start >= 0 ? /[Z+-].*$/.exec(text.slice(start + 1)) : null;
    const suffix = match?.[0] ?? '';
    return { clock: new UtcTimestamp(instant.epochSeconds + BigInt(suffix ? parseOffset(suffix) : 0), instant.nanosecond), suffix };
}

export function resolveFilter(raw: string, zone: DataTimeZone, upper = false): UtcTimestamp {
    let { clock, suffix } = parseClock(raw);
    if (upper && !/[ T]/.test(raw.trim())) clock = new UtcTimestamp(clock.epochSeconds + 86399n, 999_999_999);
    const [seconds] = zone.resolve(clock.epochSeconds, suffix, true);
    return new UtcTimestamp(seconds, clock.nanosecond);
}

export function resolveRecords(records: CsvRecord[], zone: DataTimeZone): CsvRecord[] {
    return records.map(rec => {
        try {
            const [seconds, suffix] = zone.resolve(rec.clock.epochSeconds, rec.suffix);
            const timestamp = new UtcTimestamp(seconds, rec.clock.nanosecond);
            const time = timestamp.toDate();
            return {
                ...rec, timestamp, timeText: rec.clock.formatUtc().slice(0, -1) + suffix,
                bar: rec.bar && new Bar({ ...rec.bar, time }),
                trade: rec.trade && new Trade({ ...rec.trade, time }),
                quote: rec.quote && new Quote({ ...rec.quote, time }),
                scalar: rec.scalar && new Scalar({ ...rec.scalar, time }),
            };
        } catch (err) { throw new Error(`line ${rec.lineNumber}: ${err instanceof Error ? err.message : err}`); }
    });
}
