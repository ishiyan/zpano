import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { run } from './main.js';

describe('ifres', () => {
    it('writes ordered, complete response data and a separate layout', () => {
        const directory = mkdtempSync(join(tmpdir(), 'ifres-'));
        try {
            const input = join(directory, 'settings.json');
            const entry = { identifier: 'simpleMovingAverage', params: { length: 3 } };
            const layout = { charts: [{ yMode: 'phaseDeg' }] };
            writeFileSync(input, JSON.stringify({ indicators: [entry, entry], signalLength: 64, layout }));
            run([input, directory]);
            const data = JSON.parse(readFileSync(join(directory, 'fres-data.json'), 'utf8'));
            expect(Object.keys(data.series)).toEqual(['sma-3', 'sma-3-2']);
            expect(data.series['sma-3'].amplitudePercent.data.length).toBe(31);
            expect(JSON.parse(readFileSync(join(directory, 'fres-layout.json'), 'utf8'))).toEqual(layout);
        } finally {
            rmSync(directory, { recursive: true, force: true });
        }
    });
});
