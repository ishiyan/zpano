'use strict';

const { resolve } = require('node:path');
const { pathToFileURL } = require('node:url');
const { readFile, rename, rm } = require('node:fs/promises');

async function exportChart(browser, file) {
    if (!file.endsWith('.html')) throw new Error('Expected a local .html file');
    const output = resolve(file.slice(0, -5) + '.svg');
    const temporary = `${output}.${process.pid}.tmp`;
    const page = await browser.newPage({
        viewport: { width: 1440, height: 1100 }, deviceScaleFactor: 1,
        colorScheme: 'dark', timezoneId: 'UTC', locale: 'en-US', acceptDownloads: true,
    });
    const errors = [];
    page.setDefaultTimeout(15000);
    page.on('pageerror', error => errors.push(error.message));
    page.on('console', message => {
        if (message.type() === 'error') errors.push(message.text());
    });
    try {
        await page.route(/^https?:/, route => route.abort());
        await page.goto(pathToFileURL(resolve(file)).href);
        await page.selectOption('#theme-select', 'dark');
        await page.locator('#chart-svg svg').first().waitFor({ state: 'visible' });
        await page.evaluate(async () => {
            await document.fonts.ready;
            await new Promise(done => requestAnimationFrame(() => requestAnimationFrame(done)));
            if (document.documentElement.dataset.theme !== 'dark') throw new Error('Theme is not dark');
        });
        const [download] = await Promise.all([
            page.waitForEvent('download'), page.click('#btn-save-svg'),
        ]);
        await download.saveAs(temporary);
        const svg = await readFile(temporary, 'utf8');
        const valid = await page.evaluate(source => {
            const parsed = new DOMParser().parseFromString(source, 'image/svg+xml');
            return parsed.documentElement.localName === 'svg' && !parsed.querySelector('parsererror') &&
                !!parsed.querySelector('path,polyline,line,image') && !!parsed.querySelector('text');
        }, svg);
        if (!valid || errors.length) throw new Error('Invalid or incomplete chart export');
        await rename(temporary, output);
        console.log(output);
    } catch (error) {
        throw new Error([error.message, ...errors].join('; '));
    } finally {
        await rm(temporary, { force: true });
        await page.close();
    }
}

async function main(files) {
    if (!files.length) throw new Error('Usage: node export-svg.cjs chart.html [other.html ...]');
    const { chromium } = require('playwright');
    const browser = await chromium.launch();
    try {
        for (const file of files) {
            try {
                await exportChart(browser, file);
            } catch (error) {
                console.error(`${file}: ${error.message}`);
                process.exitCode = 1;
            }
        }
    } finally {
        await browser.close();
    }
}

main(process.argv.slice(2)).catch(error => {
    console.error(`${error.message}\nCheck Playwright and Chromium, or use Save SVG in the viewer.`);
    process.exitCode = 1;
});
