'use strict';

const { readFileSync, writeFileSync, mkdirSync } = require('node:fs');
const { dirname } = require('node:path');
const generators = require('../../../generators.js');

function generate(recipe, output) {
    const config = JSON.parse(readFileSync(recipe, 'utf8'));
    if (!generators.GENERATOR_KINDS.includes(config.generatorKind) ||
        !generators.ENTITY_KINDS.includes(config.entityKind) ||
        !Number.isInteger(config.sampleCount) || config.sampleCount < 4) {
        throw new Error('Expected a supported generatorKind, entityKind and integer sampleCount >= 4');
    }
    const dataset = generators.generateDataset(config);
    if (dataset.samples.length !== config.sampleCount || !dataset.samples.every(Number.isFinite)) {
        throw new Error('Unexpected sample count or non-finite synthetic values');
    }
    mkdirSync(dirname(output), { recursive: true });
    writeFileSync(output, generators.formatCsv(dataset));
    console.log(`${output}: ${dataset.name}, ${dataset.moniker}`);
}

try {
    const args = process.argv.slice(2);
    if (args.length !== 2 || !args[1].endsWith('.csv')) {
        throw new Error('Usage: node generate-synthetic.cjs recipe.json output.csv');
    }
    generate(...args);
} catch (error) {
    console.error(error.message);
    process.exitCode = 1;
}
