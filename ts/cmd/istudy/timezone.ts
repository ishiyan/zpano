import { readFileSync } from 'node:fs';
import { join } from 'node:path';

export function parseOffset(raw: string): number {
    if (raw === 'Z') return 0;
    const match = /^([+-])(\d{2})(?::?(\d{2}))?$/.exec(raw);
    if (!match || +match[2] > 23 || +(match[3] ?? 0) > 59) throw new Error('invalid timezone offset');
    return (match[1] === '-' ? -1 : 1) * (+match[2] * 3600 + +(match[3] ?? 0) * 60);
}

function offsetSuffix(offset: number, negativeZero: boolean): string {
    if (offset % 60 !== 0 || Math.abs(offset) >= 86400) {
        throw new Error('timezone offset cannot be represented as ±HH:MM');
    }
    const sign = offset < 0 || negativeZero ? '-' : '+';
    const abs = Math.abs(offset);
    return `${sign}${String(Math.floor(abs / 3600)).padStart(2, '0')}:${String(abs % 3600 / 60).padStart(2, '0')}`;
}

// POSIX footer rules extend the database beyond its last explicit transition.
interface Rule { kind: string; a: number; b: number; c: number; seconds: number }
interface Future { standard: number; daylight: number; start?: Rule; end?: Rule }

function parseFuture(text: string): Future | null {
    if (text === '') return null;
    let rest = text;
    const take = (pattern: RegExp): string => {
        const match = pattern.exec(rest);
        if (!match) throw new Error('invalid TZif future rule');
        rest = rest.slice(match[0].length);
        return match[0];
    };
    const name = () => take(/^(?:[A-Za-z]{3,}|<[^<>]+>)/);
    const seconds = (): number => {
        const s = take(/^[+-]?\d{1,3}(?::\d{1,2}(?::\d{1,2})?)?/);
        const parts = s.replace(/^[+-]/, '').split(':').map(Number);
        if (parts[0] > 167 || (parts[1] ?? 0) > 59 || (parts[2] ?? 0) > 59) throw new Error('invalid TZif future offset');
        return (s.startsWith('-') ? -1 : 1) * (parts[0] * 3600 + (parts[1] ?? 0) * 60 + (parts[2] ?? 0));
    };
    name();
    const standard = -seconds();
    if (rest === '') return { standard, daylight: standard };
    name();
    const daylight = rest.startsWith(',') ? standard + 3600 : -seconds();
    const rule = (): Rule => {
        take(/^,/);
        let kind = 'N', a = 0, b = 0, c = 0;
        if (rest.startsWith('M')) {
            const m = take(/^M\d{1,2}\.\d\.\d/).slice(1).split('.').map(Number);
            [a, b, c] = m;
            kind = 'M';
            if (a < 1 || a > 12 || b < 1 || b > 5 || c > 6) throw new Error('invalid TZif future date');
        } else {
            if (rest.startsWith('J')) { kind = 'J'; rest = rest.slice(1); }
            a = +take(/^\d{1,3}/);
            if (a > 365 || (kind === 'J' && a < 1)) throw new Error('invalid TZif future date');
        }
        let time = 7200;
        if (rest.startsWith('/')) { rest = rest.slice(1); time = seconds(); }
        return { kind, a, b, c, seconds: time };
    };
    const start = rule(), end = rule();
    if (rest !== '') throw new Error('invalid TZif future rule');
    return { standard, daylight, start, end };
}

function dayNumber(year: number, month: number, day: number): number {
    const date = new Date(0);
    date.setUTCFullYear(year, month - 1, day);
    return date.valueOf() / 86400000;
}

function transition(year: number, rule: Rule, offset: number): bigint {
    const jan = dayNumber(year, 1, 1);
    let day = rule.a;
    if (rule.kind === 'J') {
        day--;
        if (rule.a >= 60 && year % 4 === 0 && (year % 100 !== 0 || year % 400 === 0)) day++;
    } else if (rule.kind === 'M') {
        const first = dayNumber(year, rule.a, 1);
        const weekday = ((first + 4) % 7 + 7) % 7;
        let date = 1 + (rule.c - weekday + 7) % 7 + (rule.b - 1) * 7;
        const next = dayNumber(year, rule.a + 1, 1);
        if (date > next - first) date -= 7;
        day = first - jan + date - 1;
    }
    return BigInt((jan + day) * 86400 + rule.seconds - offset);
}

class Tzif {
    private readonly transitions: bigint[] = [];
    private readonly indices: number[] = [];
    private readonly offsets: number[] = [];
    private initial = 0;
    private future: Future | null;

    constructor(data: Buffer) {
        const header = (pos: number): number[] => {
            if (pos + 44 > data.length || data.toString('ascii', pos, pos + 4) !== 'TZif' || ![0, 50, 51].includes(data[pos + 4])) throw new Error('invalid TZif header');
            return Array.from({ length: 6 }, (_, i) => data.readUInt32BE(pos + 20 + i * 4));
        };
        const size = (c: number[], width: number) => c[3] * (width + 1) + c[4] * 6 + c[5] + c[2] * (width + 4) + c[0] + c[1];
        let pos = 0, width = 4, counts = header(0);
        if (data[4] !== 0) {
            pos = 44 + size(counts, 4);
            counts = header(pos);
            width = 8;
        }
        const [ut, standard, leaps, times, types, chars] = counts;
        if (types < 1 || types > 256 || chars < 1 || pos + 44 + size(counts, width) > data.length) throw new Error('invalid TZif block');
        pos += 44;
        for (let i = 0; i < times; i++, pos += width) {
            const sec = width === 8 ? data.readBigInt64BE(pos) : BigInt(data.readInt32BE(pos));
            if (i && sec <= this.transitions[i - 1]) throw new Error('invalid TZif transitions');
            this.transitions.push(sec);
        }
        for (let i = 0; i < times; i++) {
            const index = data[pos++];
            if (index >= types) throw new Error('invalid TZif type index');
            this.indices.push(index);
        }
        let foundStandard = false;
        for (let i = 0; i < types; i++, pos += 6) {
            if (data[pos + 4] > 1 || data[pos + 5] >= chars) throw new Error('invalid TZif type');
            this.offsets.push(data.readInt32BE(pos));
            if (!foundStandard && data[pos + 4] === 0) { this.initial = i; foundStandard = true; }
        }
        pos += chars + leaps * (width + 4) + ut + standard;
        let footer = '';
        if (width === 8) {
            if (data[pos] !== 10 || data[data.length - 1] !== 10) throw new Error('invalid TZif footer');
            footer = data.toString('ascii', pos + 1, data.length - 1);
        }
        this.future = parseFuture(footer);
    }

    private offsetAt(sec: bigint): number {
        const f = this.future;
        if (f && (!this.transitions.length || sec >= this.transitions[this.transitions.length - 1])) {
            if (!f.start || !f.end) return f.standard;
            const year = new Date(Number(sec) * 1000).getUTCFullYear();
            const start = transition(year, f.start, f.standard), end = transition(year, f.end, f.daylight);
            return (start < end ? sec >= start && sec < end : sec >= start || sec < end) ? f.daylight : f.standard;
        }
        let lo = 0, hi = this.transitions.length;
        while (lo < hi) { const mid = (lo + hi) >>> 1; if (this.transitions[mid] <= sec) lo = mid + 1; else hi = mid; }
        return this.offsets[lo ? this.indices[lo - 1] : this.initial];
    }

    resolve(wall: bigint): number {
        const offsets = new Set(this.offsets);
        if (this.future) { offsets.add(this.future.standard); offsets.add(this.future.daylight); }
        const candidates = [...offsets].filter(offset => this.offsetAt(wall - BigInt(offset)) === offset);
        if (!candidates.length) throw new Error('nonexistent local time');
        if (candidates.length > 1) throw new Error('ambiguous local time');
        return candidates[0];
    }
}

export class DataTimeZone {
    private readonly local: boolean;
    private readonly fixedSuffix: string;
    private readonly fixedOffset: number;
    private readonly zone?: Tzif;
    constructor(raw = 'local') {
        const name = raw.trim() || 'local';
        this.local = name.toLowerCase() === 'local';
        this.fixedSuffix = /^(?:utc|z)$/i.test(name) ? 'Z' : /^[+-]/.test(name) ? name : '';
        try {
            this.fixedOffset = this.fixedSuffix ? parseOffset(this.fixedSuffix) : 0;
        } catch (err) {
            throw new Error(`data.dataTimeZone "${name}": ${err instanceof Error ? err.message : err}`);
        }
        if (!this.local && !this.fixedSuffix) {
            try {
                if (name.split('/').some(part => !part || part === '.' || part === '..' || part.includes('\\'))) throw new Error('invalid zone name');
                this.zone = new Tzif(readFileSync(join(process.env.TZDIR || '/usr/share/zoneinfo', name)));
            } catch (err) { throw new Error(`data.dataTimeZone "${name}": ${err instanceof Error ? err.message : err}`); }
        }
    }
    resolve(wall: bigint, suffix: string, filter = false): [bigint, string] {
        let offset = 0;
        if (this.local || (filter && suffix !== '')) offset = suffix ? parseOffset(suffix) : 0;
        else if (this.fixedSuffix) { offset = this.fixedOffset; suffix = this.fixedSuffix; }
        else { offset = this.zone!.resolve(wall); suffix = '+'; }
        if (suffix && suffix !== 'Z') suffix = offsetSuffix(offset, offset === 0 && suffix.startsWith('-'));
        return [wall - BigInt(offset), suffix];
    }
}
