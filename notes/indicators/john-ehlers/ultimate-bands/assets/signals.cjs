'use strict';

const { writeFileSync } = require('node:fs');
const { join } = require('node:path');

function signal(name, count, value) {
    const rows = Array.from({ length: count }, (_, index) => {
        const date = new Date(Date.UTC(2021, 0, index + 1)).toISOString().slice(0, 10);
        return `${date};${value(index)}`;
    });
    writeFileSync(join(__dirname, `${name}.csv`), rows.join('\n') + '\n');
}

function tone(index, period, amplitude) {
    return 100 + amplitude * Math.sin(2 * Math.PI * (index % period) / period);
}

signal('impulse', 384, index => index === 128 ? 110 : 100);
signal('amplitude-change', 1024, index => tone(index, 8, index < 512 ? 1 : 4));
for (const period of [8, 64]) {
    signal(`tone-${period}`, 1024, index => tone(index, period, 2));
}
